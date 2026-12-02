import 'package:flutter/material.dart';

import '../api_client.dart';
import '../widgets/pesan_error.dart';

/// Tab Jadwal Kuliah: jadwal kelas mahasiswa dari API Jadwal Kelompok 2
/// yang sudah disinkronkan dosen, kode, dan SKS-nya dengan tab Mata Kuliah.
class JadwalTab extends StatefulWidget {
  final String kelas;
  const JadwalTab({super.key, required this.kelas});

  @override
  State<JadwalTab> createState() => _JadwalTabState();
}

class _JadwalTabState extends State<JadwalTab> {
  static const _hari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu'];
  late var _data = ApiClient.jadwalTerintegrasi(widget.kelas);
  String? _filterHari; // null = tampilkan semua hari

  void _muatUlang() => setState(() => _data = ApiClient.jadwalTerintegrasi(widget.kelas));

  String _jam(dynamic v) =>
      (v ?? '').toString().length >= 5 ? v.toString().substring(0, 5) : (v ?? '-').toString();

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

        // Hanya jadwal aktif, urut hari lalu jam mulai
        final aktif = snap.data!
            .where((j) => (j['status_jadwal'] ?? 'aktif').toString().toLowerCase() == 'aktif')
            .toList()
          ..sort((a, b) {
            final h = _hari.indexOf('${a['hari']}').compareTo(_hari.indexOf('${b['hari']}'));
            return h != 0 ? h : '${a['jam_mulai']}'.compareTo('${b['jam_mulai']}');
          });

        if (aktif.isEmpty) {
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
                    child: const Icon(Icons.event_busy, size: 40, color: Color(0xFF1E3A8A)),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Belum ada jadwal untuk kelas ${widget.kelas}.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xFF475569), fontSize: 15),
                  ),
                ],
              ),
            ),
          );
        }

        final hariTersedia = _hari.where((h) => aktif.any((j) => j['hari'] == h)).toList();
        final hariDitampilkan = _filterHari != null && hariTersedia.contains(_filterHari)
            ? [_filterHari!]
            : hariTersedia;

        return RefreshIndicator(
          onRefresh: () async => _muatUlang(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              // Kartu Ringkasan Atas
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
                      child: const Icon(Icons.calendar_today, color: Colors.white, size: 22),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Kelas ${widget.kelas}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${aktif.length} mata kuliah aktif minggu ini',
                            style: const TextStyle(color: Color(0xFFDBEAFE), fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Filter Chip Hari
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _ChipHari(
                      label: 'Semua',
                      aktif: _filterHari == null,
                      onTap: () => setState(() => _filterHari = null),
                    ),
                    for (final h in hariTersedia) ...[
                      const SizedBox(width: 8),
                      _ChipHari(
                        label: h,
                        aktif: _filterHari == h,
                        onTap: () => setState(() => _filterHari = h),
                      ),
                    ],
                  ],
                ),
              ),

              // Daftar Jadwal per Hari
              for (final hari in hariDitampilkan) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(2, 18, 2, 10),
                  child: Row(
                    children: [
                      Container(
                        width: 4,
                        height: 18,
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E3A8A),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        hari,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE2E8F0),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${aktif.where((j) => j['hari'] == hari).length} sesi',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF475569),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                for (final j in aktif.where((j) => j['hari'] == hari))
                  _KartuJadwal(
                    jamMulai: _jam(j['jam_mulai']),
                    jamSelesai: _jam(j['jam_selesai']),
                    matkul: (j['nama_matkul'] ?? '-').toString(),
                    dosen: (j['nama_dosen'] ?? '').toString(),
                    ruang: (j['kode_ruang'] ?? '').toString(),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _ChipHari extends StatelessWidget {
  final String label;
  final bool aktif;
  final VoidCallback onTap;
  const _ChipHari({required this.label, required this.aktif, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: aktif ? const Color(0xFF1E3A8A) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: aktif ? const Color(0xFF1E3A8A) : const Color(0xFFCBD5E1),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: aktif ? Colors.white : const Color(0xFF475569),
          ),
        ),
      ),
    );
  }
}

class _KartuJadwal extends StatelessWidget {
  final String jamMulai;
  final String jamSelesai;
  final String matkul;
  final String dosen;
  final String ruang;

  const _KartuJadwal({
    required this.jamMulai,
    required this.jamSelesai,
    required this.matkul,
    required this.dosen,
    required this.ruang,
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
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.access_time_rounded, size: 14, color: Color(0xFF1E3A8A)),
                    const SizedBox(width: 5),
                    Text(
                      '$jamMulai - $jamSelesai',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E3A8A),
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              if (ruang.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.location_on_outlined, size: 14, color: Color(0xFF475569)),
                      const SizedBox(width: 4),
                      Text(
                        'Ruang $ruang',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF334155),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            matkul,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
          ),
          if (dosen.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.person_outline_rounded, size: 16, color: Color(0xFF64748B)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    dosen,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF475569),
                    ),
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