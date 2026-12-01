import 'package:flutter/material.dart';

import '../api_client.dart';
import '../widgets/pesan_error.dart';
import 'detail_mahasiswa_page.dart';
import 'form_mahasiswa_page.dart';

/// Halaman utama admin/operator: daftar semua mahasiswa, dimuat 20 per halaman.
class AdminPage extends StatefulWidget {
  /// Dipanggil untuk kembali ke halaman login (setelah keluar atau sesi habis).
  final void Function(BuildContext context) keLogin;
  const AdminPage({super.key, required this.keLogin});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  static const _perHalaman = 20;
  final List<Map<String, dynamic>> _data = [];
  int _halaman = 0;
  int _total = 0;
  bool _memuat = false;
  String? _error;
  String _role = '';

  bool get _masihAda => _data.length < _total;

  @override
  void initState() {
    super.initState();
    ApiClient.role().then((r) {
      if (mounted) setState(() => _role = r ?? '');
    });
    _muatUlang();
  }

  Future<void> _muatUlang() async {
    setState(() {
      _data.clear();
      _halaman = 0;
      _total = 0;
      _error = null;
    });
    await _muatBerikutnya();
  }

  Future<void> _muatBerikutnya() async {
    if (_memuat) return;
    setState(() => _memuat = true);
    try {
      final hasil = await ApiClient.daftarMahasiswa(page: _halaman + 1, limit: _perHalaman);
      final items = (hasil['items'] as List? ?? []).whereType<Map<String, dynamic>>();
      if (!mounted) return;
      setState(() {
        _data.addAll(items);
        _halaman++;
        _total = int.tryParse('${hasil['total']}') ?? _data.length;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.status == 401) {
        widget.keLogin(context);
        return;
      }
      if (_data.isEmpty) {
        setState(() => _error = e.message);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  Future<void> _keluar() async {
    await ApiClient.logout();
    if (mounted) widget.keLogin(context);
  }

  Future<void> _tambah() async {
    final tersimpan = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const FormMahasiswaPage()),
    );
    if (tersimpan == true) _muatUlang();
  }

  Future<void> _bukaDetail(String nim) async {
    final berubah = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => DetailMahasiswaPage(nim: nim, role: _role)),
    );
    if (berubah == true) _muatUlang();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_role.isEmpty ? 'Data Mahasiswa' : 'Data Mahasiswa ($_role)'),
        actions: [
          IconButton(icon: const Icon(Icons.logout), tooltip: 'Keluar', onPressed: _keluar),
        ],
      ),
      body: _isi(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _tambah,
        icon: const Icon(Icons.person_add),
        label: const Text('Tambah'),
      ),
    );
  }

  Widget _isi() {
    if (_data.isEmpty && _memuat) return const Center(child: CircularProgressIndicator());
    if (_data.isEmpty && _error != null) return PesanError(pesan: _error!, ulangi: _muatUlang);
    if (_data.isEmpty) return const Center(child: Text('Belum ada data mahasiswa.'));

    return RefreshIndicator(
      onRefresh: _muatUlang,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _data.length + 2,
        itemBuilder: (context, i) {
          // Baris pertama: ringkasan jumlah
          if (i == 0) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
              child: Text('Menampilkan ${_data.length} dari $_total mahasiswa',
                  style: Theme.of(context).textTheme.titleSmall),
            );
          }
          // Baris terakhir: tombol "Muat lagi"
          if (i == _data.length + 1) {
            if (!_masihAda) return const SizedBox(height: 24);
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Center(
                child: _memuat
                    ? const CircularProgressIndicator()
                    : OutlinedButton(onPressed: _muatBerikutnya, child: const Text('Muat lagi')),
              ),
            );
          }
          final m = _data[i - 1];
          final nama = m['nama']?.toString() ?? '-';
          return Card(
            child: ListTile(
              leading: CircleAvatar(child: Text(nama.isEmpty ? '?' : nama[0].toUpperCase())),
              title: Text(nama),
              subtitle: Text('${m['nim'] ?? '-'} • ${m['kelas'] ?? '-'} • ${m['status_akademik'] ?? '-'}'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _bukaDetail(m['nim'].toString()),
            ),
          );
        },
      ),
    );
  }
}