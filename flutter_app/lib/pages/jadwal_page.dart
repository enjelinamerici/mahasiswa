import 'package:flutter/material.dart';

import '../api_client.dart';
import '../widgets/pesan_error.dart';

/// Tab Jadwal Kuliah: jadwal kelas mahasiswa dari API Jadwal Kelompok 2,
/// dikelompokkan per hari (Senin–Jumat).
class JadwalTab extends StatefulWidget {
  final String kelas;
  const JadwalTab({super.key, required this.kelas});

  @override
  State<JadwalTab> createState() => _JadwalTabState();
}

class _JadwalTabState extends State<JadwalTab> {
  static const _hari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu'];
  late Future<List<Map<String, dynamic>>> _data = ApiClient.jadwal(widget.kelas);

  void _muatUlang() => setState(() => _data = ApiClient.jadwal(widget.kelas));

  String _jam(dynamic v) => (v ?? '').toString().length >= 5 ? v.toString().substring(0, 5) : (v ?? '-').toString();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _data,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return PesanError(pesan: snap.error.toString(), ulangi: _muatUlang);
        }

        // Hanya jadwal aktif, urut hari lalu jam mulai
        final aktif = snap.data!
            .where((j) => (j['status_jadwal'] ?? 'aktif').toString().toLowerCase() == 'aktif')
            .toList()
          ..sort((a, b) {
            final h = _hari.indexOf('${a['hari']}').compareTo(_hari.indexOf('${b['hari']}'));
            return h != 0 ? h : '${a['jam_mulai']}'.compareTo('${b['jam_mulai']}');
          });

        if (aktif.isEmpty) {
          return Center(child: Text('Belum ada jadwal untuk kelas ${widget.kelas}.'));
        }

        return RefreshIndicator(
          onRefresh: () async => _muatUlang(),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('${aktif.length} sesi • Kelas ${widget.kelas} • API Jadwal Kelompok 2',
                  style: Theme.of(context).textTheme.titleSmall),
              for (final hari in _hari)
                if (aktif.any((j) => j['hari'] == hari)) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 16, 4, 6),
                    child: Text(hari,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                  ),
                  for (final j in aktif.where((j) => j['hari'] == hari))
                    Card(
                      child: ListTile(
                        leading: Text('${_jam(j['jam_mulai'])}\n${_jam(j['jam_selesai'])}',
                            textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600)),
                        title: Text('${j['nama_matkul'] ?? '-'}', style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text([
                          if ((j['nama_dosen'] ?? '').toString().isNotEmpty) j['nama_dosen'].toString(),
                          if ((j['kode_ruang'] ?? '').toString().isNotEmpty) 'Ruang ${j['kode_ruang']}',
                        ].join(' • ')),
                      ),
                    ),
                ],
            ],
          ),
        );
      },
    );
  }
}
