import 'package:flutter/material.dart';

import '../api_client.dart';
import '../widgets/pesan_error.dart';

/// Halaman Mata Kuliah. Butuh kelas mahasiswa (misalnya "TRPL 5B") untuk
/// menentukan semester, lalu memanggil ApiClient.matkul(semester).
class MatkulTab extends StatefulWidget {
  final String kelas;
  const MatkulTab({super.key, required this.kelas});

  @override
  State<MatkulTab> createState() => _MatkulTabState();
}

class _MatkulTabState extends State<MatkulTab> {
  late Future<List<Map<String, dynamic>>> _data = _ambil();

  int? get _semester {
    final m = RegExp(r'(\d)').firstMatch(widget.kelas);
    return m == null ? null : int.parse(m.group(1)!);
  }

  Future<List<Map<String, dynamic>>> _ambil() {
    final s = _semester;
    if (s == null) {
      return Future.error(ApiException('Semester tidak bisa ditentukan dari kelas "${widget.kelas}".'));
    }
    return ApiClient.matkul(s);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _data,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return PesanError(pesan: snap.error.toString(), ulangi: () => setState(() => _data = _ambil()));
        }
        final daftar = snap.data!;
        if (daftar.isEmpty) {
          return const Center(child: Text('Belum ada data mata kuliah.'));
        }
        return RefreshIndicator(
          onRefresh: () async => setState(() => _data = _ambil()),
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: daftar.length + 1,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              if (i == 0) {
                return Text('${daftar.length} mata kuliah • Kelas ${widget.kelas} • Semester $_semester',
                    style: Theme.of(context).textTheme.titleSmall);
              }
              final mk = daftar[i - 1];
              final sks = mk['sks'];
              final dosen = mk['nama_dosen'] ?? mk['dosen'];
              return Card(
                child: ListTile(
                  title: Text(mk['nama_matkul']?.toString() ?? '-', style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text([
                    mk['kode_matkul']?.toString() ?? '',
                    if (sks != null && sks.toString().isNotEmpty) '$sks SKS',
                    if (dosen != null && dosen.toString().isNotEmpty) dosen.toString(),
                    mk['tahun_akademik']?.toString() ?? '',
                  ].where((e) => e.isNotEmpty).join(' • ')),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
