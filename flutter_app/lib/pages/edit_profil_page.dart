import 'package:flutter/material.dart';

import '../api_client.dart';

/// Form edit profil mahasiswa.
/// Hanya field yang boleh diubah mahasiswa (NIM, nama, kelas tidak bisa diubah).
/// Mengembalikan `true` ke halaman sebelumnya kalau berhasil disimpan.
class EditProfilPage extends StatefulWidget {
  final Map<String, dynamic> profil;
  const EditProfilPage({super.key, required this.profil});

  @override
  State<EditProfilPage> createState() => _EditProfilPageState();
}

class _EditProfilPageState extends State<EditProfilPage> {
  final _form = GlobalKey<FormState>();
  late final _telepon = TextEditingController(text: _awal('no_telepon'));
  late final _citaCita = TextEditingController(text: _awal('cita_cita'));
  late final _domisili = TextEditingController(text: _awal('alamat_domisili'));
  bool _menyimpan = false;

  String _awal(String kunci) => widget.profil[kunci]?.toString() ?? '';

  // Kosong dikirim sebagai null supaya tidak ditolak database
  String? _isi(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  Future<void> _simpan() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _menyimpan = true);
    try {
      await ApiClient.ubahProfil({
        'version': widget.profil['version'], // wajib, untuk cek konflik (409)
        'no_telepon': _isi(_telepon),
        'cita_cita': _isi(_citaCita),
        'alamat_domisili': _isi(_domisili),
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil berhasil disimpan')),
      );
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      // 409: data sudah berubah di tempat lain -> tutup form supaya profil dimuat ulang
      if (e.status == 409) Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _menyimpan = false);
    }
  }

  @override
  void dispose() {
    _telepon.dispose();
    _citaCita.dispose();
    _domisili.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profil')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _telepon,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'No. telepon', border: OutlineInputBorder()),
              validator: (v) {
                final t = (v ?? '').trim();
                if (t.isEmpty) return null;
                return RegExp(r'^\d{10,14}$').hasMatch(t) ? null : 'Nomor harus 10-14 digit angka';
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _citaCita,
              maxLength: 100,
              decoration: const InputDecoration(labelText: 'Cita-cita', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _domisili,
              maxLines: 3,
              maxLength: 500,
              decoration: const InputDecoration(labelText: 'Alamat domisili', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _menyimpan ? null : _simpan,
              icon: _menyimpan
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.save),
              label: Text(_menyimpan ? 'Menyimpan...' : 'Simpan'),
            ),
          ],
        ),
      ),
    );
  }
}