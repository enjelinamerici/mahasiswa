import 'package:flutter/material.dart';

import '../api_client.dart';

/// Form ganti password: password lama, password baru, konfirmasi.
class GantiPasswordPage extends StatefulWidget {
  const GantiPasswordPage({super.key});

  @override
  State<GantiPasswordPage> createState() => _GantiPasswordPageState();
}

class _GantiPasswordPageState extends State<GantiPasswordPage> {
  final _form = GlobalKey<FormState>();
  final _lama = TextEditingController();
  final _baru = TextEditingController();
  final _konfirmasi = TextEditingController();
  bool _menyimpan = false;

  Future<void> _simpan() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _menyimpan = true);
    try {
      await ApiClient.gantiPassword(_lama.text, _baru.text, _konfirmasi.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password berhasil diganti')),
      );
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _menyimpan = false);
    }
  }

  @override
  void dispose() {
    _lama.dispose();
    _baru.dispose();
    _konfirmasi.dispose();
    super.dispose();
  }

  InputDecoration _gaya(String label) => InputDecoration(labelText: label, border: const OutlineInputBorder());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ganti Password')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _lama,
              obscureText: true,
              decoration: _gaya('Password lama'),
              validator: (v) => (v ?? '').isEmpty ? 'Wajib diisi' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _baru,
              obscureText: true,
              decoration: _gaya('Password baru (minimal 8 karakter)'),
              validator: (v) {
                final t = v ?? '';
                if (t.length < 8) return 'Minimal 8 karakter';
                if (t == _lama.text) return 'Harus berbeda dari password lama';
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _konfirmasi,
              obscureText: true,
              decoration: _gaya('Ulangi password baru'),
              validator: (v) => v == _baru.text ? null : 'Tidak sama dengan password baru',
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _menyimpan ? null : _simpan,
              child: Text(_menyimpan ? 'Menyimpan...' : 'Simpan'),
            ),
          ],
        ),
      ),
    );
  }
}