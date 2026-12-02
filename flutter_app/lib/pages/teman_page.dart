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
  late var _data = ApiClient.temanSekelas();
  final _cariCtrl = TextEditingController();
  String _kataKunci = '';

  void _muatUlang() => setState(() => _data = ApiClient.temanSekelas());

  @override
  void dispose() {
    _cariCtrl.dispose();
    super.dispose();
  }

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

        final semuaTeman = snap.data ?? [];
        if (semuaTeman.isEmpty) {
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
                    child: const Icon(Icons.group_outlined, size: 40, color: Color(0xFF1E3A8A)),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Belum ada data teman sekelas.',
                    style: TextStyle(color: Color(0xFF475569), fontSize: 15),
                  ),
                ],
              ),
            ),
          );
        }

        final q = _kataKunci.trim().toLowerCase();
        final hasil = q.isEmpty
            ? semuaTeman
            : semuaTeman.where((t) {
                final nama = (t['nama'] ?? '').toString().toLowerCase();
                final nim = (t['nim'] ?? '').toString().toLowerCase();
                return nama.contains(q) || nim.contains(q);
              }).toList();

        final namaKelas = (semuaTeman.first['kelas'] ?? '').toString();

        return RefreshIndicator(
          onRefresh: () async => _muatUlang(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              // Kartu Ringkasan Kelas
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
                      child: const Icon(Icons.people_alt_rounded, color: Colors.white, size: 22),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            namaKelas.isNotEmpty ? 'Kelas $namaKelas' : 'Teman Sekelas',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${semuaTeman.length} mahasiswa terdaftar',
                            style: const TextStyle(color: Color(0xFFDBEAFE), fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Kolom Pencarian Cepat
              TextField(
                controller: _cariCtrl,
                onChanged: (v) => setState(() => _kataKunci = v),
                decoration: InputDecoration(
                  hintText: 'Cari nama atau NIM teman...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  suffixIcon: _kataKunci.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded, size: 20),
                          onPressed: () {
                            _cariCtrl.clear();
                            setState(() => _kataKunci = '');
                          },
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 14),

              if (hasil.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Center(
                    child: Text(
                      'Tidak ada teman yang cocok dengan pencarian.',
                      style: TextStyle(color: Color(0xFF64748B), fontSize: 14),
                    ),
                  ),
                )
              else
                for (int i = 0; i < hasil.length; i++)
                  _KartuTeman(
                    nama: (hasil[i]['nama'] ?? '-').toString(),
                    nim: (hasil[i]['nim'] ?? '-').toString(),
                    email: (hasil[i]['email'] ?? '').toString(),
                    indeksWarna: i,
                  ),
            ],
          ),
        );
      },
    );
  }
}

class _KartuTeman extends StatelessWidget {
  final String nama;
  final String nim;
  final String email;
  final int indeksWarna;

  const _KartuTeman({
    required this.nama,
    required this.nim,
    required this.email,
    required this.indeksWarna,
  });

  static const _paletAvatar = [
    (Color(0xFFDBEAFE), Color(0xFF1E3A8A)),
    (Color(0xFFDCFCE7), Color(0xFF166534)),
    (Color(0xFFFEF3C7), Color(0xFF92400E)),
    (Color(0xFFF3E8FF), Color(0xFF6B21A8)),
    (Color(0xFFFFE4E6), Color(0xFF9F1239)),
    (Color(0xFFCCFBF1), Color(0xFF115E59)),
  ];

  String _buatInisial(String teks) {
    final kata = teks.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (kata.isEmpty) return '?';
    if (kata.length == 1) return kata[0][0].toUpperCase();
    return '${kata[0][0]}${kata[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final warna = _paletAvatar[indeksWarna % _paletAvatar.length];
    final adaEmail = email.isNotEmpty && email != '-';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 23,
            backgroundColor: warna.$1,
            child: Text(
              _buatInisial(nama),
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: warna.$2,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nama,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 5),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    nim,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF475569),
                    ),
                  ),
                ),
                if (adaEmail) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.email_outlined, size: 14, color: Color(0xFF64748B)),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          email,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}