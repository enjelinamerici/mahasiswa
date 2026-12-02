import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'config.dart';

typedef JsonMap = Map<String, dynamic>;
typedef JsonList = List<JsonMap>;
typedef StringMap = Map<String, String>;
typedef StringMapList = List<StringMap>;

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
  static JsonMap _decode(http.Response res) {
    try {
      final hasil = jsonDecode(res.body);
      if (hasil is JsonMap) return hasil;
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
  static Future<JsonMap> profil() async {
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
    return data is JsonMap ? data : <String, dynamic>{};
  }

  // ---------- Ubah profil ----------
  static Future<JsonMap> ubahProfil(JsonMap data) async {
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
      final errors = json['errors'];
      final rincian = errors is Map ? errors.values.join('\n') : '';
      throw ApiException(
        [json['message']?.toString() ?? 'Gagal menyimpan', rincian].where((s) => s.isNotEmpty).join('\n'),
        res.statusCode,
      );
    }
    final hasil = json['data'];
    return hasil is JsonMap ? hasil : <String, dynamic>{};
  }

  // ---------- Admin / operator: data mahasiswa ----------
  // GET /api/v1/mahasiswa?page=&limit=&kelas=&cari=  -> {items, total, page, limit}
  static Future<JsonMap> daftarMahasiswa({int page = 1, int limit = 20, String? kelas, String? cari}) async {
    final token = await ApiClient.token();
    if (token == null) throw ApiException('Belum login.', 401);

    final query = <String, String>{
      'page': '$page',
      'limit': '$limit',
      if (kelas != null && kelas.isNotEmpty) 'kelas': kelas,
      if (cari != null && cari.trim().isNotEmpty) 'cari': cari.trim(),
    };
    final res = await _kirim(() => http.get(
          Uri.parse('$baseUrl/api/v1/mahasiswa').replace(queryParameters: query),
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
    return data is JsonMap ? data : <String, dynamic>{};
  }

  static Future<JsonMap> detailMahasiswa(String nim) async {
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
    return data is JsonMap ? data : <String, dynamic>{};
  }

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

  // ---------- Referensi (kelas, agama, suku) ----------
  static Future<JsonList> referensi(String jenis) async {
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
    return data is List ? data.whereType<JsonMap>().toList() : [];
  }

  // ---------- Tambah / ubah mahasiswa ----------
  static Future<JsonMap> simpanMahasiswa(JsonMap data, {String? nim}) async {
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
    return hasil is JsonMap ? hasil : <String, dynamic>{};
  }

  // ---------- Jadwal kuliah ----------
  static Future<JsonList> jadwal(String kelas) async {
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
    return data.whereType<JsonMap>().toList();
  }

  // ---------- Organisasi saya ----------
  static Future<JsonList> organisasiSaya() async {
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
    return data.whereType<JsonMap>().toList();
  }

  // ---------- Organisasi mahasiswa TRPL (admin / operator) ----------
  // GET /api/v1/ormawa/anggota?trpl=1 -> anggota UKM/LPM/HMPS/BEM/DPM yang NIM-nya ada di data kita
  // (diambil semua halaman sekaligus)
  static Future<JsonList> ormawaAnggotaTrpl() async {
    final token = await ApiClient.token();
    if (token == null) throw ApiException('Belum login.', 401);

    final semua = <JsonMap>[];
    for (var page = 1; page <= 20; page++) {
      final res = await _kirim(() => http.get(
            Uri.parse('$baseUrl/api/v1/ormawa/anggota?trpl=1&limit=200&page=$page'),
            headers: {'Authorization': 'Bearer $token', 'Accept': 'application/json'},
          ));
      if (res.statusCode == 401) {
        await logout();
        throw ApiException('Sesi berakhir, silakan login lagi.', 401);
      }
      final json = _decode(res);
      if (res.statusCode != 200) {
        throw ApiException(json['message']?.toString() ?? 'Gagal memuat data organisasi', res.statusCode);
      }
      final data = json['data'];
      final items = (data is JsonMap && data['items'] is List) ? (data['items'] as List).whereType<JsonMap>().toList() : <JsonMap>[];
      semua.addAll(items);
      final total = data is JsonMap ? int.tryParse('${data['total']}') ?? 0 : 0;
      if (items.isEmpty || semua.length >= total) break;
    }
    return semua;
  }

  // ---------- Mata kuliah ----------
  static Future<JsonList> matkul(int semester) async {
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
    return data.whereType<JsonMap>().toList();
  }

  // ---------- Teman sekelas ----------
  static Future<JsonList> temanSekelas() async {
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
      data = data['items'] ?? data['data'] ?? data['mahasiswa'];
    }
    if (data is! List) return [];
    return data.whereType<JsonMap>().toList();
  }

  // ---------- Statistik (admin / operator) ----------
  // GET /api/v1/statistik?kelas=   -> {total, jenis_kelamin:{data:[{label,jumlah,persen}]}, merantau:{ya,tidak,persen_ya}, ...}
  static Future<JsonMap> statistik({String? kelas}) async {
    final data = await _getStatistik('/api/v1/statistik', {if (kelas != null && kelas.isNotEmpty) 'kelas': kelas});
    return data is JsonMap ? data : <String, dynamic>{};
  }

  // GET /api/v1/statistik/mahasiswa?kategori=&nilai=&kelas=  -> {jumlah, items:[{nim,nama,kelas,...}]}
  static Future<JsonList> statistikMahasiswa(String kategori, String nilai, {String? kelas}) async {
    final data = await _getStatistik('/api/v1/statistik/mahasiswa', {
      'kategori': kategori,
      'nilai': nilai,
      if (kelas != null && kelas.isNotEmpty) 'kelas': kelas,
    });
    final items = data is JsonMap ? data['items'] : null;
    return items is List ? items.whereType<JsonMap>().toList() : [];
  }

  static Future<dynamic> _getStatistik(String path, Map<String, String> query) async {
    final token = await ApiClient.token();
    if (token == null) throw ApiException('Belum login.', 401);

    final res = await _kirim(() => http.get(
          Uri.parse('$baseUrl$path').replace(queryParameters: query.isEmpty ? null : query),
          headers: {'Authorization': 'Bearer $token', 'Accept': 'application/json'},
        ));
    if (res.statusCode == 401) {
      await logout();
      throw ApiException('Sesi berakhir, silakan login lagi.', 401);
    }
    final json = _decode(res);
    if (res.statusCode != 200) {
      throw ApiException(json['message']?.toString() ?? 'Gagal memuat statistik', res.statusCode);
    }
    return json['data'];
  }

  // ---------- Ganti password ----------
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

  // ---------- Integrasi Multi-API (samakan Matkul & Jadwal dengan Portal Web) ----------
  static Future<JsonList> _ambilListEksternal(String pathAndQuery) async {
    try {
      final res = await _kirim(() => http.get(
            Uri.parse('$baseUrl$pathAndQuery'),
            headers: {'Accept': 'application/json'},
          ));
      if (res.statusCode != 200) return [];
      final raw = jsonDecode(res.body);
      final isi = raw is Map ? (raw.containsKey('data') ? raw['data'] : raw) : raw;
      if (isi is List) return isi.whereType<JsonMap>().toList();
      if (isi is Map) {
        final sub = isi['items'] ?? isi['data'];
        if (sub is List) return sub.whereType<JsonMap>().toList();
      }
    } catch (_) {}
    return [];
  }

  static String _kunciNama(dynamic t) =>
      (t ?? '').toString().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

  static String _kunciMatkul(dynamic t) => _kunciNama(t)
      .replaceAll('praktikum', 'praktik')
      .replaceAll('database', 'basisdata');

  static List<String> _kataNama(dynamic t) => (t ?? '')
      .toString()
      .toLowerCase()
      .split(RegExp(r'[^a-z0-9]+'))
      .where((e) => e.isNotEmpty)
      .toList();

  static bool _dosenKosong(dynamic t) {
    final k = _kunciNama(t);
    return k.isEmpty || const {'null', 'undefined', 'na', 'nan'}.contains(k);
  }

  static bool _adaGelar(dynamic n) => RegExp(r'[,.]').hasMatch((n ?? '').toString());

  static String _rapikanNama(dynamic n) => (n ?? '')
      .toString()
      .replaceAll(RegExp(r'\s*,\s*'), ', ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  static bool _namaCocok(String nama, List<String> kunci) {
    final kata = _kataNama(nama);
    return kunci.every((k) => kata.contains(k));
  }

  static const _matkulSem5 = [
    'Praktik Grafika Komputer',
    'Rekayasa Perangkat Lunak',
    'Aplikasi Mobile',
    'Praktik Aplikasi Mobile',
    'Interaksi Manusia dan Komputer',
    'Data Mining',
    'Manajemen Basis Data Client Server',
    'Praktik Manajemen Basis Data Client Server',
  ];

  static const _dosenResmiSem5 = <String, List<String>>{
    'TRPL 5A': ['MFJ', 'CTU', 'GUN', 'GUN', 'AHN', 'PWP', 'DNS', 'DNS'],
    'TRPL 5B': ['MFJ', 'CTU', 'ISL', 'ISL', 'VDT', 'LIA', 'DNS', 'DNS'],
    'TRPL 5C': ['MFJ', 'CTU', 'GUN', 'GUN', 'VDT', 'STI', 'DAT', 'DAT'],
    'TRPL 5D': ['MFJ', 'CTU', 'GUN', 'GUN', 'AHN', 'PWP', 'DAT', 'DAT'],
    'TRPL 5E': ['MFJ', 'CTU', 'GUN', 'GUN', 'AHN', 'PWP', 'DAT', 'DAT'],
  };

  static const _kodeRoster = <String, JsonMap>{
    'MFJ': {'kodeApi': 'D016', 'kunci': ['miftahul']},
    'CTU': {'kodeApi': '', 'kunci': ['utari']},
    'GUN': {'kodeApi': 'D010', 'kunci': ['gunawan']},
    'ISL': {'kodeApi': 'D014', 'kunci': ['ismael']},
    'VDT': {'kodeApi': 'D022', 'kunci': ['tasril']},
    'AHN': {'kodeApi': 'D004', 'kunci': ['arif', 'nababan']},
    'PWP': {'kodeApi': 'D018', 'kunci': ['purwa']},
    'DNS': {'kodeApi': 'D007', 'kunci': ['sanjaya']},
    'DAT': {'kodeApi': 'D026', 'kunci': ['devanta']},
    'STI': {'kodeApi': 'D019', 'kunci': ['prayudani']},
    'LIA': {'kodeApi': 'D024', 'kunci': ['yulia']},
  };

  static Future<String> _selesaikanKodeRoster(
    String kode,
    JsonList dosenK4,
    Future<StringMapList> Function() ambilK2,
  ) async {
    final info = _kodeRoster[kode];
    if (info == null) return kode;
    final hint = (info['kodeApi'] ?? '').toString().toUpperCase();
    final kunci = List<String>.from(info['kunci'] as List);

    String namaDari(JsonMap d) => (d['nama'] ?? d['nama_dosen'] ?? '').toString().trim();
    String kodeDari(JsonMap d) => (d['kode_dosen'] ?? d['kode'] ?? '').toString().toUpperCase();

    JsonMap? k4;
    if (hint.isNotEmpty) {
      for (final d in dosenK4) {
        if (kodeDari(d) == hint && _namaCocok(namaDari(d), kunci)) {
          k4 = d;
          break;
        }
      }
    }
    if (k4 == null) {
      final hits = dosenK4.where((d) => _namaCocok(namaDari(d), kunci)).toList();
      if (hits.length == 1) k4 = hits.first;
    }
    if (k4 != null && _adaGelar(namaDari(k4))) {
      return _rapikanNama(namaDari(k4));
    }

    final k2 = await ambilK2();
    StringMap? r2;
    if (hint.isNotEmpty) {
      for (final d in k2) {
        if (d['kode'] == hint && _namaCocok(d['nama'] ?? '', kunci)) {
          r2 = d;
          break;
        }
      }
    }
    if (r2 == null) {
      for (final d in k2) {
        if (_namaCocok(d['nama'] ?? '', kunci) && _adaGelar(d['nama'])) {
          r2 = d;
          break;
        }
      }
    }
    if (r2 != null && _adaGelar(r2['nama'])) {
      return _rapikanNama(r2['nama']);
    }

    if (k4 != null) return _rapikanNama(namaDari(k4));
    return '$kode (belum ada di API Dosen)';
  }

  static Map<String, int> _hitungSksDariJadwal(JsonList rows) {
    final peta = <String, int>{};
    for (final r in rows) {
      final status = (r['status_jadwal'] ?? r['status'] ?? 'aktif').toString().toLowerCase();
      if (status != 'aktif') continue;
      final kunci = _kunciMatkul(r['nama_matkul'] ?? r['matkul']);
      final slot = num.tryParse('${r['jumlah_slot'] ?? r['slot'] ?? 0}')?.toInt() ?? 0;
      if (kunci.isEmpty || slot <= 0) continue;
      peta[kunci] = (peta[kunci] ?? 0) + slot;
    }
    return peta;
  }

  /// Mata kuliah terintegrasi (API Matkul K3 + Roster/Dosen K4 + SKS dari K2), sama seperti Portal Web.
  static Future<JsonList> matkulTerintegrasi(String kelas) async {
    final m = RegExp(r'(\d)').firstMatch(kelas);
    if (m == null) {
      throw ApiException('Semester tidak bisa ditentukan dari kelas "$kelas".');
    }
    final semester = int.parse(m.group(1)!);

    final hasilAwal = await Future.wait([
      matkul(semester),
      _ambilListEksternal('/api-jadwal-dosen.php?path=jadwal&kelas=${Uri.encodeQueryComponent(kelas)}'),
      _ambilListEksternal('/api-dosen.php'),
      _ambilListEksternal('/api-jadwal-dosen.php?path=mata-kuliah'),
    ]);

    final daftar = hasilAwal[0].map((e) => JsonMap.from(e)).toList();
    final jadwalKelasK2 = hasilAwal[1];
    final dosenK4 = hasilAwal[2];
    final mkK2 = hasilAwal[3];

    // 1. Lengkapi Dosen Pengampu
    List<String>? rosterKode;
    for (final entry in _dosenResmiSem5.entries) {
      if (_kunciNama(entry.key) == _kunciNama(kelas)) {
        rosterKode = entry.value;
        break;
      }
    }

    if (rosterKode != null) {
      final tabelRoster = <String, String>{};
      for (var i = 0; i < _matkulSem5.length && i < rosterKode.length; i++) {
        tabelRoster[_kunciNama(_matkulSem5[i])] = rosterKode[i];
      }

      StringMapList? cacheK2;
      Future<StringMapList> ambilK2() async {
        if (cacheK2 != null) return cacheK2!;
        final unik = <String, String>{};
        void tambah(dynamic k, dynamic n) {
          final ks = (k ?? '').toString().toUpperCase().trim();
          final ns = (n ?? '').toString().trim();
          if (ks.isNotEmpty && ns.isNotEmpty && !unik.containsKey(ks)) unik[ks] = ns;
        }

        final rows = await _ambilListEksternal('/api-jadwal-dosen.php');
        for (final r in rows) {
          tambah(r['kode_dosen'] ?? r['kode'], r['nama_dosen'] ?? r['nama']);
        }
        if (unik.isEmpty && kelas.isNotEmpty) {
          final pg = await _ambilListEksternal('/api-jadwal.php?kelas=${Uri.encodeQueryComponent(kelas)}');
          for (final r in pg) {
            tambah(r['kode_dosen'], r['nama_dosen']);
          }
        }
        cacheK2 = unik.entries.map((e) => {'kode': e.key, 'nama': e.value}).toList();
        return cacheK2!;
      }

      final cacheNama = <String, String>{};
      for (final mk in daftar) {
        final kode = tabelRoster[_kunciNama(mk['nama_matkul'])];
        if (kode == null) continue;
        cacheNama[kode] ??= await _selesaikanKodeRoster(kode, dosenK4, ambilK2);
        mk['nama_dosen'] = cacheNama[kode];
        mk['dosen'] = cacheNama[kode];
      }
    } else if (kelas.isNotEmpty) {
      final pg = await _ambilListEksternal('/api-jadwal.php?kelas=${Uri.encodeQueryComponent(kelas)}');
      final petaK4 = <String, String>{};
      for (final d in dosenK4) {
        final kd = (d['kode_dosen'] ?? d['kode'] ?? '').toString().toUpperCase();
        final nm = (d['nama'] ?? d['nama_dosen'] ?? '').toString().trim();
        if (kd.isNotEmpty && nm.isNotEmpty) petaK4[kd] = nm;
      }
      final petaPg = <String, List<String>>{};
      for (final r in pg) {
        final k = _kunciNama(r['nama_matkul']);
        final kd = (r['kode_dosen'] ?? '').toString().toUpperCase();
        final nm = _rapikanNama(petaK4[kd] ?? r['nama_dosen']);
        if (k.isEmpty || nm.isEmpty) continue;
        final list = petaPg.putIfAbsent(k, () => []);
        if (!list.contains(nm)) list.add(nm);
      }
      for (final mk in daftar) {
        if (!_dosenKosong(mk['nama_dosen'] ?? mk['dosen'])) continue;
        final hits = petaPg[_kunciNama(mk['nama_matkul'])];
        if (hits != null && hits.isNotEmpty) {
          mk['nama_dosen'] = hits.join(', ');
          mk['dosen'] = mk['nama_dosen'];
        }
      }
    }

    // 2. Lengkapi SKS dari K2 (/mata-kuliah lalu cadangan jumlah_slot jadwal kelas)
    final daftarK2 = mkK2.map((o) {
      int? angka(List<String> keys) {
        for (final k in keys) {
          final v = o[k];
          if (v != null && '$v'.isNotEmpty) {
            final parsed = num.tryParse('$v');
            if (parsed != null) return parsed.toInt();
          }
        }
        return null;
      }

      var sks = angka(['sks', 'jumlah_sks', 'sks_total', 'total_sks']);
      if (sks == null) {
        final t = angka(['sks_teori', 'teori']);
        final p = angka(['sks_praktik', 'sks_praktikum', 'praktik', 'praktikum']);
        if (t != null || p != null) sks = (t ?? 0) + (p ?? 0);
      }
      return <String, dynamic>{
        'kode': (o['kode_matkul'] ?? o['kode_mk'] ?? o['kode'] ?? '').toString(),
        'nama': (o['nama_matkul'] ?? o['nama_mk'] ?? o['nama'] ?? '').toString(),
        'semester': angka(['semester', 'semester_kuliah']),
        'sks': sks,
      };
    }).toList();

    for (final mk in daftar) {
      final kode = _kunciNama(mk['kode_matkul']);
      final nama = _kunciMatkul(mk['nama_matkul']);
      JsonMap? cocok;
      if (kode.isNotEmpty) {
        for (final r in daftarK2) {
          if (r['sks'] != null && _kunciNama(r['kode']) == kode) {
            cocok = r;
            break;
          }
        }
      }
      if (cocok == null) {
        for (final r in daftarK2) {
          if (r['sks'] != null && _kunciMatkul(r['nama']) == nama) {
            cocok = r;
            break;
          }
        }
      }
      if (cocok != null) mk['sks'] = cocok['sks'];
    }

    final petaSlot = _hitungSksDariJadwal(jadwalKelasK2);
    for (final mk in daftar) {
      final sksSekarang = int.tryParse('${mk['sks'] ?? 0}') ?? 0;
      if (sksSekarang <= 0) {
        final slot = petaSlot[_kunciMatkul(mk['nama_matkul'])];
        if (slot != null && slot > 0) mk['sks'] = slot;
      }
    }

    return daftar;
  }

  /// Jadwal kuliah yang dosen, kode, dan SKS-nya sudah disamakan dengan tab Mata Kuliah.
  static Future<JsonList> jadwalTerintegrasi(String kelas) async {
    final rowsFuture = jadwal(kelas);
    if (kelas.isEmpty) return rowsFuture;

    final mkFuture = matkulTerintegrasi(kelas).catchError((_) => <JsonMap>[]);
    final hasil = await Future.wait([rowsFuture, mkFuture]);

    final rows = hasil[0].map((e) => JsonMap.from(e)).toList();
    final daftarMk = hasil[1];
    if (daftarMk.isEmpty) return rows;

    final peta = <String, JsonMap>{};
    for (final mk in daftarMk) {
      peta[_kunciMatkul(mk['nama_matkul'])] = mk;
    }

    for (final s in rows) {
      final mk = peta[_kunciMatkul(s['nama_matkul'] ?? s['matkul'])];
      if (mk == null) continue;
      final kode = (mk['kode_matkul'] ?? '').toString();
      final sks = int.tryParse('${mk['sks'] ?? 0}') ?? 0;
      final dosen = (mk['nama_dosen'] ?? mk['dosen'] ?? '').toString();

      if (kode.isNotEmpty) s['kode_matkul'] = kode;
      if (sks > 0) s['sks'] = sks;
      if (!_dosenKosong(dosen)) {
        s['nama_dosen'] = dosen;
        s['dosen'] = dosen;
      }
    }
    return rows;
  }
}