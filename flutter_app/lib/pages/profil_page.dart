import 'package:flutter/material.dart';

/// Halaman Profil. Menerima data profil yang sudah dimuat oleh halaman induk
/// (hasil ApiClient.profil()).
class ProfilTab extends StatelessWidget {
  final Map<String, dynamic> profil;
  const ProfilTab({super.key, required this.profil});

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
    ];
    final nama = _nilai('nama');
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
                  child: Text(nama.substring(0, 1).toUpperCase(), style: const TextStyle(fontSize: 22)),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(nama,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        for (final (label, nilai) in baris)
          ListTile(title: Text(label, style: Theme.of(context).textTheme.bodySmall), subtitle: Text(nilai)),
      ],
    );
  }
}
