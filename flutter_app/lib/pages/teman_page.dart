import 'package:flutter/material.dart';

import '../api_client.dart';
import '../widgets/pesan_error.dart';

/// Tab Teman Sekelas. API otomatis hanya mengirim mahasiswa dari kelas yang sama.
class TemanTab extends StatefulWidget {
  const TemanTab({super.key});

  @override
  State<TemanTab> createState() => _TemanTabState();
}

class _TemanTabState extends State<TemanTab> {
  late Future<List<Map<String, dynamic>>> _data = ApiClient.temanSekelas();

  void _muatUlang() => setState(() => _data = ApiClient.temanSekelas());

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
        final teman = snap.data!;
        if (teman.isEmpty) {
          return const Center(child: Text('Belum ada data teman sekelas.'));
        }
        return RefreshIndicator(
          onRefresh: () async => _muatUlang(),
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: teman.length + 1,
            separatorBuilder: (_, __) => const SizedBox(height: 4),
            itemBuilder: (context, i) {
              if (i == 0) {
                return Text('${teman.length} mahasiswa • ${teman.first['kelas'] ?? ''}',
                    style: Theme.of(context).textTheme.titleSmall);
              }
              final t = teman[i - 1];
              final nama = t['nama']?.toString() ?? '-';
              return Card(
                child: ListTile(
                  leading: CircleAvatar(child: Text(nama.isEmpty ? '?' : nama[0].toUpperCase())),
                  title: Text(nama),
                  subtitle: Text('${t['nim'] ?? '-'} • ${t['email'] ?? '-'}'),
                ),
              );
            },
          ),
        );
      },
    );
  }
}