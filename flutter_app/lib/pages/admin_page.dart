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

  // Pencarian & filter kelas
  final _cari = TextEditingController();
  String? _kelas; // null = semua kelas
  List<String> _daftarKelas = [];

  bool get _masihAda => _data.length < _total;

  @override
  void initState() {
    super.initState();
    ApiClient.role().then((r) {
      if (mounted) setState(() => _role = r ?? '');
    });
    _muatKelas();
    _muatUlang();
  }

  /// Pilihan kelas untuk dropdown (GET /api/v1/kelas)
  Future<void> _muatKelas() async {
    try {
      final daftar = await ApiClient.referensi('kelas');
      if (!mounted) return;
      setState(() => _daftarKelas = daftar.map((k) => '${k['kode'] ?? ''}').where((k) => k.isNotEmpty).toList());
    } on ApiException {
      // Tidak fatal: dropdown hanya berisi "Semua kelas"
    }
  }

  @override
  void dispose() {
    _cari.dispose();
    super.dispose();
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
      final hasil = await ApiClient.daftarMahasiswa(
        page: _halaman + 1,
        limit: _perHalaman,
        kelas: _kelas,
        cari: _cari.text,
      );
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
      body: Column(
        children: [
          _penyaring(),
          Expanded(child: _isi()),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _tambah,
        icon: const Icon(Icons.person_add),
        label: const Text('Tambah'),
      ),
    );
  }

  /// Kotak cari (nama/NIM) + dropdown kelas, di atas daftar
  Widget _penyaring() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: TextField(
              controller: _cari,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _muatUlang(),
              decoration: InputDecoration(
                hintText: 'Cari nama atau NIM',
                isDense: true,
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _cari.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _cari.clear();
                          _muatUlang();
                        },
                      ),
              ),
              onChanged: (_) => setState(() {}), // supaya tombol hapus muncul/hilang
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: DropdownButtonFormField<String?>(
              value: _kelas,
              isExpanded: true,
              decoration: const InputDecoration(isDense: true, border: OutlineInputBorder()),
              items: [
                const DropdownMenuItem<String?>(value: null, child: Text('Semua kelas')),
                for (final k in _daftarKelas) DropdownMenuItem<String?>(value: k, child: Text(k)),
              ],
              onChanged: (v) {
                setState(() => _kelas = v);
                _muatUlang();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _isi() {
    if (_data.isEmpty && _memuat) return const Center(child: CircularProgressIndicator());
    if (_data.isEmpty && _error != null) return PesanError(pesan: _error!, ulangi: _muatUlang);
    if (_data.isEmpty) {
      return const Center(child: Text('Tidak ada mahasiswa yang cocok dengan pencarian/filter.'));
    }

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