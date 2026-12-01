import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'config.dart';

class ApiException implements Exception {
  final String message;
  final int? status;
  ApiException(this.message, [this.status]);

  @override
  String toString() => message;
}

class ApiClient {
  static const _kunciToken = 'portal_token';
  static const _kunciRole = 'portal_role';
  static const _batasWaktu = Duration(seconds: 60);

  // ---------- Token ----------
  static Future<String?> token() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kunciToken);
  }

  static Future<String?> role() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kunciRole);
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kunciToken);
    await prefs.remove(_kunciRole);
  }

  // ---------- Pembantu ----------
  static Map<String, dynamic> _decode(http.Response res) {
    try {
      final hasil = jsonDecode(res.body);
      if (hasil is Map<String, dynamic>) return hasil;
    } catch (_) {}
    return {};
  }

  static Future<http.Response> _kirim(Future<http.Response> Function() aksi) async {
    try {
      return await aksi().timeout(_batasWaktu);
    } on TimeoutException {
      throw ApiException('Server tidak merespons. Cek koneksi dan alamat server.');
    } on SocketException {
      throw ApiException('Tidak bisa terhubung ke server. Pastikan server menyala dan HP satu Wi-Fi dengan laptop.');
    } on http.ClientException {
      throw ApiException('Tidak bisa terhubung ke server.');
    }
  }

  // ---------- Login ----------
  static Future<String> login(String username, String password) async {
    final res = await _kirim(() => http.post(
          Uri.parse('$baseUrl/api/v1/auth/login'),
          headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
          body: jsonEncode({'username': username, 'password': password}),
        ));
    final json = _decode(res);
    if (res.statusCode != 200) {
      throw ApiException(json['message']?.toString() ?? 'Login gagal', res.statusCode);
    }
    final data = json['data'];
    final token = data is Map ? data['token']?.toString() : null;
    if (token == null || token.isEmpty) {
      throw ApiException('Respons login tidak berisi token.');
    }
    final role = data is Map ? data['role']?.toString() ?? '' : '';
    if (role == 'service') {
      throw ApiException('Akun ini khusus untuk API kelompok lain, tidak bisa dipakai di aplikasi.', 403);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kunciToken, token);
    await prefs.setString(_kunciRole, role);
    return role;
  }

  // ---------- Profil ----------
  static Future<Map<String, dynamic>> profil() async {
    final token = await ApiClient.token();
    if (token == null) throw ApiException('Belum login.', 401);

    final res = await _kirim(() => http.get(
          Uri.parse('$baseUrl/api/v1/profil'),
          headers: {'Authorization': 'Bearer $token', 'Accept': 'application/json'},
        ));
    if (res.statusCode == 401) {
      await logout();
      throw ApiException('Sesi berakhir, silakan login lagi.', 401);
    }
    final json = _decode(res);
    if (res.statusCode != 200) {
      throw ApiException(json['message']?.toString() ?? 'Gagal memuat profil', res.statusCode);
    }
    final data = json['data'];
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }

  // ---------- Ubah profil ----------
  // Mengirim PUT /api/v1/profil. Data WAJIB berisi 'version' dari profil terakhir.
  static Future<Map<String, dynamic>> ubahProfil(Map<String, dynamic> data) async {
    final token = await ApiClient.token();
    if (token == null) throw ApiException('Belum login.', 401);

    final res = await _kirim(() => http.put(
          Uri.parse('$baseUrl/api/v1/profil'),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode(data),
        ));
    if (res.statusCode == 401) {
      await logout();
      throw ApiException('Sesi berakhir, silakan login lagi.', 401);
    }
    final json = _decode(res);
    if (res.statusCode == 409) {
      throw ApiException('Data sudah diubah di tempat lain. Muat ulang lalu coba lagi.', 409);
    }
    if (res.statusCode != 200) {
      // 422: tampilkan pesan per kolom kalau ada
      final errors = json['errors'];
      final rincian = errors is Map ? errors.values.join('\n') : '';
      throw ApiException(
        [json['message']?.toString() ?? 'Gagal menyimpan', rincian].where((s) => s.isNotEmpty).join('\n'),
        res.statusCode,
      );
    }
    final hasil = json['data'];
    return hasil is Map<String, dynamic> ? hasil : <String, dynamic>{};
  }

  // ---------- Admin / operator: data mahasiswa ----------
  // GET /api/v1/mahasiswa?page=&limit= -> {items, total, page, limit}
  static Future<Map<String, dynamic>> daftarMahasiswa({int page = 1, int limit = 20}) async {
    final token = await ApiClient.token();
    if (token == null) throw ApiException('Belum login.', 401);

    final res = await _kirim(() => http.get(
          Uri.parse('$baseUrl/api/v1/mahasiswa?page=$page&limit=$limit'),
          headers: {'Authorization': 'Bearer $token', 'Accept': 'application/json'},
        ));
    if (res.statusCode == 401) {
      await logout();
      throw ApiException('Sesi berakhir, silakan login lagi.', 401);
    }
    final json = _decode(res);
    if (res.statusCode != 200) {
      throw ApiException(json['message']?.toString() ?? 'Gagal memuat data mahasiswa', res.statusCode);
    }
    final data = json['data'];
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }

  // GET /api/v1/mahasiswa/{nim} -> data lengkap satu mahasiswa
  static Future<Map<String, dynamic>> detailMahasiswa(String nim) async {
    final token = await ApiClient.token();
    if (token == null) throw ApiException('Belum login.', 401);

    final res = await _kirim(() => http.get(
          Uri.parse('$baseUrl/api/v1/mahasiswa/$nim'),
          headers: {'Authorization': 'Bearer $token', 'Accept': 'application/json'},
        ));
    if (res.statusCode == 401) {
      await logout();
      throw ApiException('Sesi berakhir, silakan login lagi.', 401);
    }
    final json = _decode(res);
    if (res.statusCode != 200) {
      throw ApiException(json['message']?.toString() ?? 'Gagal memuat detail', res.statusCode);
    }
    final data = json['data'];
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }

  // DELETE /api/v1/mahasiswa/{nim} -> khusus admin (operator dapat 403)
  static Future<void> hapusMahasiswa(String nim) async {
    final token = await ApiClient.token();
    if (token == null) throw ApiException('Belum login.', 401);

    final res = await _kirim(() => http.delete(
          Uri.parse('$baseUrl/api/v1/mahasiswa/$nim'),
          headers: {'Authorization': 'Bearer $token', 'Accept': 'application/json'},
        ));
    if (res.statusCode == 401) {
      await logout();
      throw ApiException('Sesi berakhir, silakan login lagi.', 401);
    }
    if (res.statusCode != 200) {
      final json = _decode(res);
      throw ApiException(json['message']?.toString() ?? 'Gagal menghapus', res.statusCode);
    }
  }

  // ---------- Referensi (kelas, agama, suku) untuk pilihan di form ----------
  // jenis: 'kelas' -> [{id, kode, tingkat, golongan}], 'agama' / 'suku' -> [{id, nama}]
  static Future<List<Map<String, dynamic>>> referensi(String jenis) async {
    final token = await ApiClient.token();
    if (token == null) throw ApiException('Belum login.', 401);

    final res = await _kirim(() => http.get(
          Uri.parse('$baseUrl/api/v1/$jenis'),
          headers: {'Authorization': 'Bearer $token', 'Accept': 'application/json'},
        ));
    if (res.statusCode == 401) {
      await logout();
      throw ApiException('Sesi berakhir, silakan login lagi.', 401);
    }
    final json = _decode(res);
    if (res.statusCode != 200) {
      throw ApiException(json['message']?.toString() ?? 'Gagal memuat data $jenis', res.statusCode);
    }
    final data = json['data'];
    return data is List ? data.whereType<Map<String, dynamic>>().toList() : [];
  }

  // ---------- Tambah / ubah mahasiswa (admin & operator) ----------
  // nim == null -> POST /api/v1/mahasiswa (tambah, jawaban 201)
  // nim != null -> PUT  /api/v1/mahasiswa/{nim} (ubah, WAJIB kirim 'version')
  static Future<Map<String, dynamic>> simpanMahasiswa(Map<String, dynamic> data, {String? nim}) async {
    final token = await ApiClient.token();
    if (token == null) throw ApiException('Belum login.', 401);

    final uri = Uri.parse(nim == null ? '$baseUrl/api/v1/mahasiswa' : '$baseUrl/api/v1/mahasiswa/$nim');
    final headers = {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    final body = jsonEncode(data);
    final res = await _kirim(() => nim == null
        ? http.post(uri, headers: headers, body: body)
        : http.put(uri, headers: headers, body: body));

    if (res.statusCode == 401) {
      await logout();
      throw ApiException('Sesi berakhir, silakan login lagi.', 401);
    }
    final json = _decode(res);
    if (res.statusCode == 409) {
      // NIM/email sudah dipakai, atau data sudah diubah orang lain (version)
      throw ApiException(json['message']?.toString() ?? 'Data bentrok dengan data lain.', 409);
    }
    if (res.statusCode != 200 && res.statusCode != 201) {
      final errors = json['errors'];
      final rincian = errors is Map ? errors.values.join('\n') : '';
      throw ApiException(
        [json['message']?.toString() ?? 'Gagal menyimpan', rincian].where((s) => s.isNotEmpty).join('\n'),
        res.statusCode,
      );
    }
    final hasil = json['data'];
    return hasil is Map<String, dynamic> ? hasil : <String, dynamic>{};
  }
    // ---------- Jadwal kuliah (lewat perantara api-jadwal-dosen.php, sama seperti Portal web) ----------
  // Sumber: API Jadwal Kelompok 2, sudah disaring per kelas oleh server kita.
  static Future<List<Map<String, dynamic>>> jadwal(String kelas) async {
    final res = await _kirim(() => http.get(
          Uri.parse('$baseUrl/api-jadwal-dosen.php?path=jadwal&kelas=${Uri.encodeQueryComponent(kelas)}'),
          headers: {'Accept': 'application/json'},
        ));
    final json = _decode(res);
    if (res.statusCode != 200) {
      throw ApiException(json['message']?.toString() ?? 'Gagal memuat jadwal', res.statusCode);
    }
    final data = json['data'];
    if (data is! List) return [];
    return data.whereType<Map<String, dynamic>>().toList();
  }

  // ---------- Organisasi saya (lewat Web API kita: GET /api/v1/ormawa/saya) ----------
  // Sumber: API Ormawa Kelompok 1 (UKM & LPM). NIM diambil server dari token.
  static Future<List<Map<String, dynamic>>> organisasiSaya() async {
    final token = await ApiClient.token();
    if (token == null) throw ApiException('Belum login.', 401);

    final res = await _kirim(() => http.get(
          Uri.parse('$baseUrl/api/v1/ormawa/saya'),
          headers: {'Authorization': 'Bearer $token', 'Accept': 'application/json'},
        ));
    if (res.statusCode == 401) {
      await logout();
      throw ApiException('Sesi berakhir, silakan login lagi.', 401);
    }
    final json = _decode(res);
    if (res.statusCode != 200) {
      throw ApiException(json['message']?.toString() ?? 'Gagal memuat organisasi', res.statusCode);
    }
    final data = json['data'];
    if (data is! List) return [];
    return data.whereType<Map<String, dynamic>>().toList();
  }



  // ---------- Mata kuliah (lewat perantara api-matkul.php) ----------
  static Future<List<Map<String, dynamic>>> matkul(int semester) async {
    final res = await _kirim(() => http.get(
          Uri.parse('$baseUrl/api-matkul.php?semester=$semester'),
          headers: {'Accept': 'application/json'},
        ));
    if (res.statusCode == 404) return [];
    final json = _decode(res);
    if (res.statusCode != 200) {
      throw ApiException(json['message']?.toString() ?? 'Gagal memuat mata kuliah', res.statusCode);
    }
    final data = json['data'];
    if (data is! List) return [];
    return data.whereType<Map<String, dynamic>>().toList();
  }

  // ---------- Teman sekelas ----------
  // GET /api/v1/mahasiswa. Untuk role mahasiswa, server hanya mengirim teman satu kelas.
  static Future<List<Map<String, dynamic>>> temanSekelas() async {
    final token = await ApiClient.token();
    if (token == null) throw ApiException('Belum login.', 401);

    final res = await _kirim(() => http.get(
          Uri.parse('$baseUrl/api/v1/mahasiswa?limit=100'),
          headers: {'Authorization': 'Bearer $token', 'Accept': 'application/json'},
        ));
    if (res.statusCode == 401) {
      await logout();
      throw ApiException('Sesi berakhir, silakan login lagi.', 401);
    }
    final json = _decode(res);
    if (res.statusCode != 200) {
      throw ApiException(json['message']?.toString() ?? 'Gagal memuat teman sekelas', res.statusCode);
    }
    var data = json['data'];
    if (data is Map) {
      // jaga-jaga kalau datanya dibungkus (misalnya paginasi)
      data = data['items'] ?? data['data'] ?? data['mahasiswa'];
    }
    if (data is! List) return [];
    return data.whereType<Map<String, dynamic>>().toList();
  }

  // ---------- Ganti password ----------
  // PUT /api/v1/akun/password
  static Future<void> gantiPassword(String lama, String baru, String konfirmasi) async {
    final token = await ApiClient.token();
    if (token == null) throw ApiException('Belum login.', 401);

    final res = await _kirim(() => http.put(
          Uri.parse('$baseUrl/api/v1/akun/password'),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode({
            'password_lama': lama,
            'password_baru': baru,
            'konfirmasi_password': konfirmasi,
          }),
        ));
    if (res.statusCode == 401) {
      await logout();
      throw ApiException('Sesi berakhir, silakan login lagi.', 401);
    }
    if (res.statusCode != 200) {
      final json = _decode(res);
      final errors = json['errors'];
      final rincian = errors is Map ? errors.values.join('\n') : '';
      throw ApiException(
        [json['message']?.toString() ?? 'Gagal mengganti password', rincian].where((s) => s.isNotEmpty).join('\n'),
        res.statusCode,
      );
    }
  }
}