import 'package:flutter/material.dart';

import '../api_client.dart';
import '../widgets/pesan_error.dart';
import 'form_mahasiswa_page.dart';

/// Detail lengkap satu mahasiswa (GET /mahasiswa/{nim}).
/// Tombol Hapus hanya muncul untuk admin. Mengembalikan `true` kalau data dihapus.
class DetailMahasiswaPage extends StatefulWidget {
  final String nim;
  final String role;
  const DetailMahasiswaPage({super.key, required this.nim, required this.role});

  @override
  State<DetailMahasiswaPage> createState() => _DetailMahasiswaPageState();
}

class _DetailMahasiswaPageState extends State<DetailMahasiswaPage> {
  late Future<Map<String, dynamic>> _data = ApiClient.detailMahasiswa(widget.nim);
  bool _menghapus = false;

  static const _kolom = <(String, String)>[
    ('NIM', 'nim'),
    ('Nama', 'nama'),
    ('Jenis kelamin', 'jenis_kelamin'),
    ('Kelas', 'kelas'),
    ('Angkatan', 'angkatan'),
    ('Status akademik', 'status_akademik'),
    ('Email', 'email'),
    ('No. telepon', 'no_telepon'),
    ('Tempat lahir', 'tempat_lahir'),
    ('Tanggal lahir', 'tanggal_lahir'),
    ('Agama', 'agama'),
    ('Suku', 'suku'),
    ('Cita-cita', 'cita_cita'),
    ('Alamat KTP', 'alamat_ktp'),
    ('Alamat domisili', 'alamat_domisili'),
    ('Nama orang tua', 'nama_orang_tua'),
    ('Telepon orang tua', 'no_telepon_orang_tua'),
    ('Hobi', 'hobi'),
    ('Keahlian', 'keahlian'),
    ('Bahasa', 'bahasa'),
  ];

  String _nilai(Map<String, dynamic> d, String kunci) {
    final v = d[kunci];
    return (v == null || v.toString().isEmpty) ? '-' : v.toString();
  }

  Future<void> _edit(Map<String, dynamic> d) async {
    final tersimpan = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => FormMahasiswaPage(awal: d)),
    );
    // Setelah disimpan, kembali ke daftar supaya data dimuat ulang
    if (tersimpan == true && mounted) Navigator.of(context).pop(true);
  }

  Future<void> _hapus(String nama) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus mahasiswa?'),
        content: Text('Data $nama (${widget.nim}) akan dihapus permanen dan akun login-nya dinonaktifkan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Theme.of(ctx).colorScheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (yakin != true) return;

    setState(() => _menghapus = true);
    try {
      await ApiClient.hapusMahasiswa(widget.nim);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Mahasiswa berhasil dihapus')),
      );
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      // Misalnya 403 kalau yang login operator
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _menghapus = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Mahasiswa')),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _data,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return PesanError(
              pesan: snap.error.toString(),
              ulangi: () => setState(() => _data = ApiClient.detailMahasiswa(widget.nim)),
            );
          }
          final d = snap.data!;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final (label, kunci) in _kolom)
                ListTile(
                  dense: true,
                  title: Text(label, style: Theme.of(context).textTheme.bodySmall),
                  subtitle: Text(_nilai(d, kunci), style: Theme.of(context).textTheme.bodyLarge),
                ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => _edit(d),
                icon: const Icon(Icons.edit),
                label: const Text('Edit data'),
              ),
              const SizedBox(height: 8),
              if (widget.role == 'admin')
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
                  onPressed: _menghapus ? null : () => _hapus(_nilai(d, 'nama')),
                  icon: const Icon(Icons.delete),
                  label: Text(_menghapus ? 'Menghapus...' : 'Hapus mahasiswa'),
                )
              else
                const Text('Menghapus data hanya bisa dilakukan oleh admin.', textAlign: TextAlign.center),
            ],
          );
        },
      ),
    );
  }
}