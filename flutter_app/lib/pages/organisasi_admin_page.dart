import 'package:flutter/material.dart';

import '../api_client.dart';
import '../widgets/pesan_error.dart';
import 'detail_mahasiswa_page.dart';

/// Organisasi mahasiswa untuk admin/operator: mahasiswa TRPL yang tercatat di
/// UKM / LPM / HMPS / BEM / DPM, dari API Ormawa Kelompok 1 (lewat GET /api/v1/ormawa/anggota?trpl=1).
/// Sama seperti tab "Organisasi Mahasiswa" di Web Admin.
class OrganisasiAdminPage extends StatefulWidget {
  /// Dipanggil untuk kembali ke halaman login kalau sesi habis.
  final void Function(BuildContext context) keLogin;
  const OrganisasiAdminPage({super.key, required this.keLogin});

  @override
  State<OrganisasiAdminPage> createState() => _OrganisasiAdminPageState();
}

class _OrganisasiAdminPageState extends State<OrganisasiAdminPage> {
  late Future<JsonList> _data = ApiClient.ormawaAnggotaTrpl();
  final _cari = TextEditingController();
  String? _organisasi; // null = semua organisasi
  String _role = '';

  @override
  void initState() {
    super.initState();
    ApiClient.role().then((r) {
      if (mounted) setState(() => _role = r ?? '');
    });
  }

  @override
  void dispose() {
    _cari.dispose();
    super.dispose();
  }

  void _muatUlang() => setState(() => _data = ApiClient.ormawaAnggotaTrpl());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Organisasi Mahasiswa')),
      body: FutureBuilder<JsonList>(
        future: _data,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: Padding(
              padding: EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                CircularProgressIndicator(),
                SizedBox(height: 12),
                Text('Mengambil data dari API Ormawa… (bisa ±1 menit kalau server mereka sedang tidur)',
                    textAlign: TextAlign.center),
              ]),
            ));
          }
          if (snap.hasError) {
            final e = snap.error;
            if (e is ApiException && e.status == 401) {
              WidgetsBinding.instance.addPostFrameCallback((_) => widget.keLogin(context));
            }
            return PesanError(pesan: e.toString(), ulangi: _muatUlang);
          }

          final semua = snap.data!;
          final daftarOrg = semua.map((a) => '${a['organisasi'] ?? ''}').where((o) => o.isNotEmpty).toSet().toList()..sort();
          final kata = _cari.text.trim().toLowerCase();
          final tampil = semua.where((a) {
            if (_organisasi != null && a['organisasi'] != _organisasi) return false;
            if (kata.isEmpty) return true;
            return '${a['nama']}'.toLowerCase().contains(kata) || '${a['nim']}'.contains(kata);
          }).toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: _cari,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          hintText: 'Cari nama atau NIM',
                          isDense: true,
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.search),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<String?>(
                        value: daftarOrg.contains(_organisasi) ? _organisasi : null,
                        isExpanded: true,
                        decoration: const InputDecoration(isDense: true, border: OutlineInputBorder()),
                        items: [
                          const DropdownMenuItem<String?>(value: null, child: Text('Semua organisasi')),
                          for (final o in daftarOrg) DropdownMenuItem<String?>(value: o, child: Text(o)),
                        ],
                        onChanged: (v) => setState(() => _organisasi = v),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                child: Row(children: [
                  Expanded(
                    child: Text('${tampil.length} mahasiswa TRPL • Sumber: API Ormawa Kelompok 1',
                        style: Theme.of(context).textTheme.titleSmall),
                  ),
                ]),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async => _muatUlang(),
                  child: tampil.isEmpty
                      ? ListView(children: const [
                          Padding(
                            padding: EdgeInsets.all(32),
                            child: Text(
                              'Belum ada mahasiswa TRPL yang cocok (atau NIM-nya belum diisi di API Ormawa).',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ])
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                          itemCount: tampil.length,
                          itemBuilder: (context, i) {
                            final a = tampil[i];
                            final nama = '${a['nama'] ?? '-'}';
                            final jabatan = [a['jabatan'] ?? 'Anggota', a['divisi']]
                                .where((x) => x != null && '$x'.isNotEmpty)
                                .join(' – ');
                            return Card(
                              child: ListTile(
                                leading: CircleAvatar(child: Text(nama.isEmpty ? '?' : nama[0].toUpperCase())),
                                title: Text(nama),
                                subtitle: Text('${a['nim']} • ${a['kelas'] ?? '-'}\n${a['organisasi']} • $jabatan'),
                                isThreeLine: true,
                                trailing: Text('${a['status'] ?? ''}', style: Theme.of(context).textTheme.bodySmall),
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(builder: (_) => DetailMahasiswaPage(nim: '${a['nim']}', role: _role)),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
