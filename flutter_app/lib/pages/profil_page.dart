import 'package:flutter/material.dart';

import 'edit_profil_page.dart';

/// Tab Profil: menampilkan data mahasiswa yang sedang login dan tombol Edit profil.
/// [onTersimpan] dipanggil setelah profil berhasil diubah, supaya data dimuat ulang.
class ProfilTab extends StatelessWidget {
  final Map<String, dynamic> profil;
  final VoidCallback onTersimpan;
  const ProfilTab({super.key, required this.profil, required this.onTersimpan});

  String _nilai(String kunci) {
    final v = profil[kunci];
    return (v == null || v.toString().isEmpty) ? '-' : v.toString();
  }

  @override
  Widget build(BuildContext context) {
    final nama = _nilai('nama');
    final inisial = nama.isNotEmpty ? nama.substring(0, 1).toUpperCase() : '?';

    final akademik = <(IconData, String, String)>[
      (Icons.badge_outlined, 'NIM', _nilai('nim')),
      (Icons.class_outlined, 'Kelas', _nilai('kelas')),
      (Icons.calendar_today_outlined, 'Angkatan', _nilai('angkatan')),
      (Icons.verified_outlined, 'Status Akademik', _nilai('status_akademik')),
    ];

    final biodata = <(IconData, String, String)>[
      (Icons.email_outlined, 'Email', _nilai('email')),
      (Icons.phone_outlined, 'No. Telepon', _nilai('no_telepon')),
      (Icons.rocket_launch_outlined, 'Cita-cita', _nilai('cita_cita')),
      (Icons.location_on_outlined, 'Alamat Domisili', _nilai('alamat_domisili')),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        // Kartu Header Gradien
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1E3A8A), Color(0xFF2563EB)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(
                color: Color(0x291E3A8A),
                blurRadius: 16,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0x80FFFFFF), width: 2),
                ),
                child: CircleAvatar(
                  radius: 30,
                  backgroundColor: const Color(0xFFDBEAFE),
                  child: Text(
                    inisial,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E3A8A),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nama,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'NIM • ${_nilai('nim')}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFFBFDBFE),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _BadgeHeader(teks: 'Kelas ${_nilai('kelas')}'),
                        _BadgeHeader(teks: _nilai('status_akademik')),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Bagian 1: Informasi Akademik
        const _JudulBagian(teks: 'INFORMASI AKADEMIK'),
        const SizedBox(height: 8),
        _KartuInfo(items: akademik),
        const SizedBox(height: 20),

        // Bagian 2: Kontak & Biodata
        const _JudulBagian(teks: 'KONTAK & BIODATA'),
        const SizedBox(height: 8),
        _KartuInfo(items: biodata),
        const SizedBox(height: 24),

        FilledButton.icon(
          icon: const Icon(Icons.edit_outlined),
          label: const Text('Edit Profil'),
          onPressed: () async {
            final tersimpan = await Navigator.of(context).push<bool>(
              MaterialPageRoute(builder: (_) => EditProfilPage(profil: profil)),
            );
            if (tersimpan == true) onTersimpan();
          },
        ),
      ],
    );
  }
}

class _BadgeHeader extends StatelessWidget {
  final String teks;
  const _BadgeHeader({required this.teks});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0x2EFFFFFF),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        teks,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _JudulBagian extends StatelessWidget {
  final String teks;
  const _JudulBagian({required this.teks});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        teks,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
          color: Color(0xFF64748B),
        ),
      ),
    );
  }
}

class _KartuInfo extends StatelessWidget {
  final List<(IconData, String, String)> items;
  const _KartuInfo({required this.items});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          for (int i = 0; i < items.length; i++) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(items[i].$1, size: 20, color: const Color(0xFF1E3A8A)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          items[i].$2,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          items[i].$3,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (i < items.length - 1)
              const Divider(height: 1, indent: 68, color: Color(0xFFF1F5F9)),
          ],
        ],
      ),
    );
  }
}