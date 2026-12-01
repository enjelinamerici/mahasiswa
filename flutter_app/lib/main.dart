import 'package:flutter/material.dart';
import 'pages/admin_page.dart';
import 'pages/jadwal_page.dart';
import 'pages/organisasi_page.dart';
import 'api_client.dart';
import 'pages/ganti_password_page.dart';
import 'pages/matkul_page.dart';
import 'pages/profil_page.dart';
import 'pages/teman_page.dart';
import 'widgets/pesan_error.dart';

void main() => runApp(const PortalApp());
/// Kembali ke halaman login dan hapus semua halaman sebelumnya.
void keHalamanLogin(BuildContext context) {
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => const LoginPage()),
    (_) => false,
  );
}

/// Halaman pertama setelah login, sesuai role.
Widget halamanSesuaiRole(String? role) => (role == 'admin' || role == 'operator')
    ? const AdminPage(keLogin: keHalamanLogin)
    : const BerandaPage();

class PortalApp extends StatelessWidget {
  const PortalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Portal Mahasiswa TRPL',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6D28D9)),
        useMaterial3: true,
      ),
      home: const GerbangAwal(),
    );
  }
}

/// Cek apakah sudah ada token tersimpan, lalu arahkan ke Login atau Beranda.
class GerbangAwal extends StatelessWidget {
  const GerbangAwal({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<String?>>(
      future: Future.wait([ApiClient.token(), ApiClient.role()]),
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final token = snap.data?[0];
        return token == null ? const LoginPage() : halamanSesuaiRole(snap.data?[1]);
      },
    );
  }
}

// =====================================================================
// LOGIN
// =====================================================================
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _nim = TextEditingController();
  final _password = TextEditingController();
  bool _memuat = false;
  bool _sembunyi = true;
  String? _error;

  @override
  void dispose() {
    _nim.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _masuk() async {
    if (_nim.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _error = 'NIM dan password wajib diisi.');
      return;
    }
    setState(() {
      _memuat = true;
      _error = null;
    });
    try {
      await ApiClient.login(_nim.text.trim(), _password.text);
      final role = await ApiClient.login(_nim.text.trim(), _password.text);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => halamanSesuaiRole(role)),
      );
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(Icons.school, size: 64, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(height: 12),
                  Text('Portal Mahasiswa',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                  const Text('Teknologi Rekayasa Perangkat Lunak', textAlign: TextAlign.center),
                  const SizedBox(height: 32),
                  TextField(
                    controller: _nim,
                    keyboardType: TextInputType.text,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'NIM/ Username', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _password,
                    obscureText: _sembunyi,
                    onSubmitted: (_) => _masuk(),
                    decoration: InputDecoration(
                      labelText: 'Password',
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: Icon(_sembunyi ? Icons.visibility : Icons.visibility_off),
                        onPressed: () => setState(() => _sembunyi = !_sembunyi),
                      ),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  ],
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _memuat ? null : _masuk,
                    child: _memuat
                        ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('Masuk'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// =====================================================================
// BERANDA (Profil + Mata Kuliah + Teman)
// =====================================================================
class BerandaPage extends StatefulWidget {
  const BerandaPage({super.key});

  @override
  State<BerandaPage> createState() => _BerandaPageState();
}

class _BerandaPageState extends State<BerandaPage> {
  int _tab = 0;
  late Future<Map<String, dynamic>> _profil = ApiClient.profil();

  void _muatUlang() => setState(() => _profil = ApiClient.profil());

  Future<void> _keluar() async {
    await ApiClient.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _profil,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (snap.hasError) {
          final e = snap.error;
          // Sesi berakhir: kembali ke Login
          if (e is ApiException && e.status == 401) {
            WidgetsBinding.instance.addPostFrameCallback((_) => _keluar());
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          return Scaffold(
            appBar: AppBar(title: const Text('Portal Mahasiswa')),
            body: PesanError(pesan: e.toString(), ulangi: _muatUlang),
          );
        }

        final p = snap.data!;
        final halaman = [
          ProfilTab(profil: p, onTersimpan: _muatUlang),
          JadwalTab(kelas: p['kelas']?.toString() ?? ''),
          MatkulTab(kelas: p['kelas']?.toString() ?? ''),
          const TemanTab(),
          const OrganisasiTab(),
        ];
        return Scaffold(
          appBar: AppBar(
           title: Text(const ['Profil Saya', 'Jadwal Kuliah', 'Mata Kuliah', 'Teman Sekelas', 'Organisasi'][_tab]),
            actions: [
              IconButton(
                icon: const Icon(Icons.lock_reset),
                tooltip: 'Ganti password',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const GantiPasswordPage()),
                ),
              ),
              IconButton(icon: const Icon(Icons.logout), tooltip: 'Keluar', onPressed: _keluar),
            ],
          ),
          body: halaman[_tab],
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: const [
              NavigationDestination(icon: Icon(Icons.person), label: 'Profil'),
              NavigationDestination(icon: Icon(Icons.calendar_month), label: 'Jadwal'),
              NavigationDestination(icon: Icon(Icons.menu_book), label: 'Matkul'),
              NavigationDestination(icon: Icon(Icons.group), label: 'Teman'),
              NavigationDestination(icon: Icon(Icons.groups), label: 'Organisasi'),
            ],
          ),
        );
      },
    );
  }
}