import 'package:flutter/material.dart';

import '../api_client.dart';
import '../widgets/pesan_error.dart';

/// Halaman Mata Kuliah (sudah digabung dengan Roster/API Dosen K4 & SKS dari K2).
class MatkulTab extends StatefulWidget {
  final String kelas;
  const MatkulTab({super.key, required this.kelas});

  @override
  State<MatkulTab> createState() => _MatkulTabState();
}

class _MatkulTabState extends State<MatkulTab> {
  late var _data = ApiClient.matkulTerintegrasi(widget.kelas);

  int? get _semester {
    final m = RegExp(r'(\d)').firstMatch(widget.kelas);
    return m == null ? null : int.parse(m.group(1)!);
  }

  void _muatUlang() => setState(() => _data = ApiClient.matkulTerintegrasi(widget.kelas));

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _data,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return PesanError(pesan: snap.error.toString(), ulangi: _muatUlang);
        }

        final daftar = snap.data ?? [];
        if (daftar.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: const BoxDecoration(
                      color: Color(0xFFEFF6FF),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.menu_book_outlined, size: 40, color: Color(0xFF1E3A8A)),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Belum ada data mata kuliah.',
                    style: TextStyle(color: Color(0xFF475569), fontSize: 15),
                  ),
                ],
              ),
            ),
          );
        }

        int totalSks = 0;
        for (final mk in daftar) {
          totalSks += int.tryParse('${mk['sks'] ?? 0}') ?? 0;
        }

        return RefreshIndicator(
          onRefresh: () async => _muatUlang(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              // Kartu Ringkasan Semester & Total SKS
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1E3A8A), Color(0xFF2563EB)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0x26FFFFFF),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.menu_book_rounded, color: Colors.white, size: 22),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Semester $_semester • ${widget.kelas}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${daftar.length} mata kuliah${totalSks > 0 ? ' • Total $totalSks SKS' : ''}',
                            style: const TextStyle(color: Color(0xFFDBEAFE), fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Daftar Kartu Mata Kuliah
              for (final mk in daftar)
                _KartuMatkul(
                  kode: (mk['kode_matkul'] ?? '').toString(),
                  nama: (mk['nama_matkul'] ?? '-').toString(),
                  sks: (mk['sks'] ?? '').toString(),
                  dosen: (mk['nama_dosen'] ?? mk['dosen'] ?? '').toString(),
                  tahun: (mk['tahun_akademik'] ?? '').toString(),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _KartuMatkul extends StatelessWidget {
  final String kode;
  final String nama;
  final String sks;
  final String dosen;
  final String tahun;

  const _KartuMatkul({
    required this.kode,
    required this.nama,
    required this.sks,
    required this.dosen,
    required this.tahun,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (kode.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    kode,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1E3A8A),
                    ),
                  ),
                ),
              const Spacer(),
              if (sks.isNotEmpty && sks != '0')
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FDF4),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFBBF7D0)),
                  ),
                  child: Text(
                    '$sks SKS',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF15803D),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            nama,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
          ),
          if (dosen.isNotEmpty || tahun.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Divider(height: 1, color: Color(0xFFF1F5F9)),
            const SizedBox(height: 10),
            Row(
              children: [
                if (dosen.isNotEmpty) ...[
                  const Icon(Icons.person_outline_rounded, size: 16, color: Color(0xFF64748B)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      dosen,
                      style: const TextStyle(fontSize: 13, color: Color(0xFF475569)),
                    ),
                  ),
                ] else
                  const Spacer(),
                if (tahun.isNotEmpty)
                  Text(
                    tahun,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}