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
    final baris = <(String, String)>[
      ('NIM', _nilai('nim')),
      ('Kelas', _nilai('kelas')),
      ('Angkatan', _nilai('angkatan')),
      ('Status akademik', _nilai('status_akademik')),
      ('Email', _nilai('email')),
      ('No. telepon', _nilai('no_telepon')),
      ('Cita-cita', _nilai('cita_cita')),
      ('Alamat domisili', _nilai('alamat_domisili')),
    ];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  child: Text(_nilai('nama').substring(0, 1).toUpperCase(), style: const TextStyle(fontSize: 22)),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(_nilai('nama'),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        for (final (label, nilai) in baris)
          ListTile(title: Text(label, style: Theme.of(context).textTheme.bodySmall), subtitle: Text(nilai)),
        const SizedBox(height: 16),
        FilledButton.icon(
          icon: const Icon(Icons.edit),
          label: const Text('Edit profil'),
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
