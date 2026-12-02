import 'package:flutter/material.dart';
import 'pages/admin_shell_page.dart';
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
    ? const AdminShellPage(keLogin: keHalamanLogin)
    : const BerandaPage();

class PortalApp extends StatelessWidget {
  const PortalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Portal Mahasiswa TRPL',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1E3A8A),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF3F6FB),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1E3A8A),
          foregroundColor: Colors.white,
          centerTitle: true,
          elevation: 0,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFD0D7E2)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFD0D7E2)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF1E3A8A), width: 2),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF1E3A8A),
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
      ),
      builder: (context, child) {
        return Container(
          color: const Color(0xFFCBD5E1),
          alignment: Alignment.center,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 480),
            decoration: const BoxDecoration(
              boxShadow: [
                BoxShadow(
                  color: Color(0x1F0F172A),
                  blurRadius: 24,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: child,
          ),
        );
      },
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
    final primary = Theme.of(context).colorScheme.primary;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: const BoxDecoration(
                      color: Color(0xFFE0E7FF),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.school, size: 52, color: primary),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Portal Mahasiswa',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF0F172A),
                      ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Teknologi Rekayasa Perangkat Lunak',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 28),
                Card(
                  elevation: 0,
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _nim,
                          keyboardType: TextInputType.text,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'NIM / Username',
                            prefixIcon: Icon(Icons.badge_outlined),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _password,
                          obscureText: _sembunyi,
                          onSubmitted: (_) => _masuk(),
                          decoration: InputDecoration(
                            labelText: 'Password',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              icon: Icon(_sembunyi ? Icons.visibility : Icons.visibility_off),
                              onPressed: () => setState(() => _sembunyi = !_sembunyi),
                            ),
                          ),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF2F2),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: const Color(0xFFFECACA)),
                            ),
                            child: Text(
                              _error!,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        FilledButton(
                          onPressed: _memuat ? null : _masuk,
                          child: _memuat
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('Masuk'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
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
          bottomNavigationBar: Container(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
            ),
            child: NavigationBar(
              height: 68,
              backgroundColor: Colors.white,
              indicatorColor: const Color(0xFFDBEAFE),
              selectedIndex: _tab,
              onDestinationSelected: (i) => setState(() => _tab = i),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.person_outline),
                  selectedIcon: Icon(Icons.person, color: Color(0xFF1E3A8A)),
                  label: 'Profil',
                ),
                NavigationDestination(
                  icon: Icon(Icons.calendar_month_outlined),
                  selectedIcon: Icon(Icons.calendar_month, color: Color(0xFF1E3A8A)),
                  label: 'Jadwal',
                ),
                NavigationDestination(
                  icon: Icon(Icons.menu_book_outlined),
                  selectedIcon: Icon(Icons.menu_book, color: Color(0xFF1E3A8A)),
                  label: 'Matkul',
                ),
                NavigationDestination(
                  icon: Icon(Icons.group_outlined),
                  selectedIcon: Icon(Icons.group, color: Color(0xFF1E3A8A)),
                  label: 'Teman',
                ),
                NavigationDestination(
                  icon: Icon(Icons.groups_outlined),
                  selectedIcon: Icon(Icons.groups, color: Color(0xFF1E3A8A)),
                  label: 'Organisasi',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}