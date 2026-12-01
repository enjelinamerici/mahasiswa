import 'package:flutter/material.dart';

import '../api_client.dart';
import '../widgets/pesan_error.dart';

/// Tab Organisasi: UKM / LPM yang diikuti mahasiswa yang login.
/// Data dari API Ormawa Kelompok 1, lewat Web API kita (GET /api/v1/ormawa/saya).
class OrganisasiTab extends StatefulWidget {
  const OrganisasiTab({super.key});

  @override
  State<OrganisasiTab> createState() => _OrganisasiTabState();
}

class _OrganisasiTabState extends State<OrganisasiTab> {
  late Future<List<Map<String, dynamic>>> _data = ApiClient.organisasiSaya();

  void _muatUlang() => setState(() => _data = ApiClient.organisasiSaya());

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
        final daftar = snap.data!;

        return RefreshIndicator(
          onRefresh: () async => _muatUlang(),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Sumber: API Ormawa Kelompok 1 (UKM & LPM)', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 12),
              if (daftar.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 48),
                  child: Text('Anda belum tercatat sebagai anggota UKM / LPM mana pun.', textAlign: TextAlign.center),
                ),
              for (final o in daftar)
                Card(
                  child: ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.groups)),
                    title: Text('${o['organisasi'] ?? '-'}', style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text([
                      [o['jabatan'] ?? 'Anggota', o['divisi']].where((x) => x != null && '$x'.isNotEmpty).join(' – '),
                      if (o['tanggal_bergabung'] != null) 'Sejak ${'${o['tanggal_bergabung']}'.split(' ').first}',
                    ].join('\n')),
                    trailing: Text('${o['status'] ?? ''}'),
                    isThreeLine: o['tanggal_bergabung'] != null,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
