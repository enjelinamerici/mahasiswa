import 'package:flutter/material.dart';

import 'admin_page.dart';
import 'organisasi_admin_page.dart';
import 'statistik_page.dart';

/// Kerangka halaman admin/operator dengan menu bawah:
/// Mahasiswa (CRUD) • Statistik • Organisasi — sama dengan tab di Web Admin.
class AdminShellPage extends StatefulWidget {
  /// Dipanggil untuk kembali ke halaman login (keluar / sesi habis).
  final void Function(BuildContext context) keLogin;
  const AdminShellPage({super.key, required this.keLogin});

  @override
  State<AdminShellPage> createState() => _AdminShellPageState();
}

class _AdminShellPageState extends State<AdminShellPage> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    // IndexedStack: setiap tab menyimpan keadaannya (daftar/filter tidak hilang saat pindah tab)
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          AdminPage(keLogin: widget.keLogin),
          StatistikPage(keLogin: widget.keLogin),
          OrganisasiAdminPage(keLogin: widget.keLogin),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.people), label: 'Mahasiswa'),
          NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Statistik'),
          NavigationDestination(icon: Icon(Icons.groups), label: 'Organisasi'),
        ],
      ),
    );
  }
}
