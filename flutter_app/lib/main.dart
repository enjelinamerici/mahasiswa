import 'package:flutter/material.dart';

import 'api_client.dart';
import 'pages/edit_profil_page.dart';

void main() => runApp(const PortalApp());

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
    return FutureBuilder<String?>(
      future: ApiClient.token(),
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        return snap.data == null ? const LoginPage() : const BerandaPage();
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
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const BerandaPage()),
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
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'NIM', border: OutlineInputBorder()),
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
// BERANDA (Profil + Mata Kuliah)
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
          MatkulTab(kelas: p['kelas']?.toString() ?? ''),
        ];
        return Scaffold(
          appBar: AppBar(
            title: Text(_tab == 0 ? 'Profil Saya' : 'Mata Kuliah'),
            actions: [
              IconButton(icon: const Icon(Icons.logout), tooltip: 'Keluar', onPressed: _keluar),
            ],
          ),
          body: halaman[_tab],
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: const [
              NavigationDestination(icon: Icon(Icons.person), label: 'Profil'),
              NavigationDestination(icon: Icon(Icons.menu_book), label: 'Mata Kuliah'),
            ],
          ),
        );
      },
    );
  }
}

class PesanError extends StatelessWidget {
  final String pesan;
  final VoidCallback ulangi;
  const PesanError({super.key, required this.pesan, required this.ulangi});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48),
            const SizedBox(height: 12),
            Text(pesan, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(onPressed: ulangi, child: const Text('Coba lagi')),
          ],
        ),
      ),
    );
  }
}

// ---------- Tab Profil ----------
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

// ---------- Tab Mata Kuliah ----------
class MatkulTab extends StatefulWidget {
  final String kelas;
  const MatkulTab({super.key, required this.kelas});

  @override
  State<MatkulTab> createState() => _MatkulTabState();
}

class _MatkulTabState extends State<MatkulTab> {
  late Future<List<Map<String, dynamic>>> _data = _ambil();

  int? get _semester {
    final m = RegExp(r'(\d)').firstMatch(widget.kelas);
    return m == null ? null : int.parse(m.group(1)!);
  }

  Future<List<Map<String, dynamic>>> _ambil() {
    final s = _semester;
    if (s == null) {
      return Future.error(ApiException('Semester tidak bisa ditentukan dari kelas "${widget.kelas}".'));
    }
    return ApiClient.matkul(s);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _data,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return PesanError(pesan: snap.error.toString(), ulangi: () => setState(() => _data = _ambil()));
        }
        final daftar = snap.data!;
        if (daftar.isEmpty) {
          return const Center(child: Text('Belum ada data mata kuliah.'));
        }
        return RefreshIndicator(
          onRefresh: () async => setState(() => _data = _ambil()),
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: daftar.length + 1,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              if (i == 0) {
                return Text('${daftar.length} mata kuliah • Kelas ${widget.kelas} • Semester $_semester',
                    style: Theme.of(context).textTheme.titleSmall);
              }
              final mk = daftar[i - 1];
              final sks = mk['sks'];
              final dosen = mk['nama_dosen'] ?? mk['dosen'];
              return Card(
                child: ListTile(
                  title: Text(mk['nama_matkul']?.toString() ?? '-', style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text([
                    mk['kode_matkul']?.toString() ?? '',
                    if (sks != null && sks.toString().isNotEmpty) '$sks SKS',
                    if (dosen != null && dosen.toString().isNotEmpty) dosen.toString(),
                    mk['tahun_akademik']?.toString() ?? '',
                  ].where((e) => e.isNotEmpty).join(' • ')),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
