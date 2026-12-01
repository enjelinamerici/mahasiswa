import 'package:flutter/material.dart';

import '../api_client.dart';
import '../widgets/pesan_error.dart';

/// Form tambah / edit mahasiswa untuk admin & operator.
/// - [awal] == null  -> mode TAMBAH (POST /mahasiswa)
/// - [awal] != null  -> mode EDIT   (PUT /mahasiswa/{nim}, kirim 'version')
/// Mengembalikan `true` kalau data berhasil disimpan.
class FormMahasiswaPage extends StatefulWidget {
  final Map<String, dynamic>? awal;
  const FormMahasiswaPage({super.key, this.awal});

  @override
  State<FormMahasiswaPage> createState() => _FormMahasiswaPageState();
}

class _FormMahasiswaPageState extends State<FormMahasiswaPage> {
  static const _daftarStatus = ['Aktif', 'Tidak Aktif', 'Cuti', 'Lulus'];

  final _form = GlobalKey<FormState>();
  late final _nim = TextEditingController(text: _teks('nim'));
  late final _nama = TextEditingController(text: _teks('nama'));
  late final _email = TextEditingController(text: _teks('email'));
  late final _tempatLahir = TextEditingController(text: _teks('tempat_lahir'));
  late final _tanggalLahir = TextEditingController(text: _teks('tanggal_lahir'));
  late final _telepon = TextEditingController(text: _teks('no_telepon'));
  late final _citaCita = TextEditingController(text: _teks('cita_cita'));

  late String? _jenisKelamin = _isiAtauNull('jenis_kelamin');
  late String _status = _isiAtauNull('status_akademik') ?? 'Aktif';
  late int? _kelasId = _angka('kelas_id');
  late int? _agamaId = _angka('agama_id');
  late int? _sukuId = _angka('suku_id');

  late final Future<List<List<Map<String, dynamic>>>> _referensi = Future.wait([
    ApiClient.referensi('kelas'),
    ApiClient.referensi('agama'),
    ApiClient.referensi('suku'),
  ]);
  bool _menyimpan = false;

  bool get _modeEdit => widget.awal != null;

  /// Id dari API bisa berupa teks ("1") atau angka (1), jadi diubah ke int dulu.
  static int _id(Map<String, dynamic> m) => int.parse('${m['id']}');

  String _teks(String k) => widget.awal?[k]?.toString() ?? '';
  String? _isiAtauNull(String k) => _teks(k).isEmpty ? null : _teks(k);
  int? _angka(String k) => int.tryParse(_teks(k));
  String? _kosongJadiNull(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  /// Angkatan diambil dari 2 digit awal NIM (aturan database: 26xxxxxxxx -> 2026).
  int? get _angkatan {
    final nim = _nim.text.trim();
    return RegExp(r'^\d{10}$').hasMatch(nim) ? 2000 + int.parse(nim.substring(0, 2)) : null;
  }

  Future<void> _pilihTanggal() async {
    final awal = DateTime.tryParse(_tanggalLahir.text) ?? DateTime(2006, 1, 1);
    final hasil = await showDatePicker(
      context: context,
      initialDate: awal,
      firstDate: DateTime(1970),
      lastDate: DateTime.now().subtract(const Duration(days: 1)),
    );
    if (hasil != null) {
      final b = hasil.month.toString().padLeft(2, '0');
      final h = hasil.day.toString().padLeft(2, '0');
      setState(() => _tanggalLahir.text = '${hasil.year}-$b-$h');
    }
  }

  Future<void> _simpan() async {
    if (!_form.currentState!.validate()) return;
    final data = <String, dynamic>{
      'nama': _nama.text.trim(),
      'jenis_kelamin': _jenisKelamin,
      'email': _email.text.trim().toLowerCase(),
      'kelas_id': _kelasId,
      'angkatan': _angkatan,
      'status_akademik': _status,
      'tempat_lahir': _tempatLahir.text.trim(),
      'tanggal_lahir': _tanggalLahir.text.trim(),
      'agama_id': _agamaId,
      'suku_id': _sukuId,
      'no_telepon': _kosongJadiNull(_telepon),
      'cita_cita': _kosongJadiNull(_citaCita),
    };
    if (_modeEdit) {
      data['version'] = widget.awal!['version']; // untuk cek konflik (409)
    } else {
      data['nim'] = _nim.text.trim();
    }

    setState(() => _menyimpan = true);
    try {
      await ApiClient.simpanMahasiswa(data, nim: _modeEdit ? _teks('nim') : null);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_modeEdit ? 'Data mahasiswa berhasil diubah' : 'Mahasiswa berhasil ditambahkan'),
      ));
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _menyimpan = false);
    }
  }

  @override
  void dispose() {
    for (final c in [_nim, _nama, _email, _tempatLahir, _tanggalLahir, _telepon, _citaCita]) {
      c.dispose();
    }
    super.dispose();
  }

  InputDecoration _gaya(String label, {String? bantuan}) =>
      InputDecoration(labelText: label, helperText: bantuan, border: const OutlineInputBorder());

  String? _wajib(String? v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_modeEdit ? 'Edit Mahasiswa' : 'Tambah Mahasiswa')),
      body: FutureBuilder<List<List<Map<String, dynamic>>>>(
        future: _referensi,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return PesanError(pesan: snap.error.toString(), ulangi: () => Navigator.of(context).pop());
          }
          final kelas = snap.data![0];
          final agama = snap.data![1];
          final suku = snap.data![2];
          const jarak = SizedBox(height: 14);

          return Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                TextFormField(
                  controller: _nim,
                  enabled: !_modeEdit, // NIM tidak bisa diubah
                  keyboardType: TextInputType.number,
                  maxLength: 10,
                  decoration: _gaya('NIM', bantuan: _modeEdit ? 'NIM tidak bisa diubah' : 'Angkatan diambil dari 2 digit awal'),
                  onChanged: (_) => setState(() {}),
                  validator: (v) => RegExp(r'^\d{10}$').hasMatch((v ?? '').trim()) ? null : 'NIM harus 10 digit angka',
                ),
                if (_angkatan != null) ...[
                  Text('Angkatan: $_angkatan', style: Theme.of(context).textTheme.bodySmall),
                  jarak,
                ],
                TextFormField(controller: _nama, maxLength: 100, decoration: _gaya('Nama lengkap'), validator: _wajib),
                DropdownButtonFormField<String>(
                  value: _jenisKelamin,
                  decoration: _gaya('Jenis kelamin'),
                  items: const [
                    DropdownMenuItem(value: 'L', child: Text('Laki-laki')),
                    DropdownMenuItem(value: 'P', child: Text('Perempuan')),
                  ],
                  onChanged: (v) => setState(() => _jenisKelamin = v),
                  validator: (v) => v == null ? 'Pilih jenis kelamin' : null,
                ),
                jarak,
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: _gaya('Email', bantuan: 'contoh: nama@students.polmed.ac.id'),
                  validator: (v) => RegExp(r'^[a-z0-9._-]+@students\.polmed\.ac\.id$')
                          .hasMatch((v ?? '').trim().toLowerCase())
                      ? null
                      : 'Harus email @students.polmed.ac.id',
                ),
                jarak,
                DropdownButtonFormField<int>(
                  value: kelas.any((k) => _id(k) == _kelasId) ? _kelasId : null,
                  decoration: _gaya('Kelas'),
                  items: [
                    for (final k in kelas)
                      DropdownMenuItem(value: _id(k), child: Text(k['kode'].toString())),
                  ],
                  onChanged: (v) => setState(() => _kelasId = v),
                  validator: (v) => v == null ? 'Pilih kelas' : null,
                ),
                jarak,
                DropdownButtonFormField<String>(
                  value: _status,
                  decoration: _gaya('Status akademik'),
                  items: [for (final s in _daftarStatus) DropdownMenuItem(value: s, child: Text(s))],
                  onChanged: (v) => setState(() => _status = v ?? 'Aktif'),
                ),
                jarak,
                TextFormField(controller: _tempatLahir, maxLength: 100, decoration: _gaya('Tempat lahir'), validator: _wajib),
                TextFormField(
                  controller: _tanggalLahir,
                  readOnly: true,
                  onTap: _pilihTanggal,
                  decoration: _gaya('Tanggal lahir', bantuan: 'Ketuk untuk memilih tanggal'),
                  validator: _wajib,
                ),
                jarak,
                DropdownButtonFormField<int>(
                  value: agama.any((a) => _id(a) == _agamaId) ? _agamaId : null,
                  decoration: _gaya('Agama'),
                  items: [
                    for (final a in agama)
                      DropdownMenuItem(value: _id(a), child: Text(a['nama'].toString())),
                  ],
                  onChanged: (v) => setState(() => _agamaId = v),
                  validator: (v) => v == null ? 'Pilih agama' : null,
                ),
                jarak,
                DropdownButtonFormField<int?>(
                  value: suku.any((s) => _id(s) == _sukuId) ? _sukuId : null,
                  decoration: _gaya('Suku (opsional)'),
                  items: [
                    const DropdownMenuItem<int?>(value: null, child: Text('-')),
                    for (final s in suku)
                      DropdownMenuItem<int?>(value: _id(s), child: Text(s['nama'].toString())),
                  ],
                  onChanged: (v) => setState(() => _sukuId = v),
                ),
                jarak,
                TextFormField(
                  controller: _telepon,
                  keyboardType: TextInputType.phone,
                  decoration: _gaya('No. telepon (opsional)'),
                  validator: (v) {
                    final t = (v ?? '').trim();
                    if (t.isEmpty) return null;
                    return RegExp(r'^\d{10,14}$').hasMatch(t) ? null : 'Harus 10-14 digit angka';
                  },
                ),
                jarak,
                TextFormField(controller: _citaCita, maxLength: 100, decoration: _gaya('Cita-cita (opsional)')),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: _menyimpan ? null : _simpan,
                  icon: const Icon(Icons.save),
                  label: Text(_menyimpan ? 'Menyimpan...' : 'Simpan'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}