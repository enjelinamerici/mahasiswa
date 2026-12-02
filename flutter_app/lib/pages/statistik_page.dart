import 'package:flutter/material.dart';

import '../api_client.dart';
import '../widgets/pesan_error.dart';

/// Statistik mahasiswa untuk admin/operator (GET /api/v1/statistik), sama seperti tab Statistik di Web Admin.
/// Ketuk salah satu baris diagram untuk melihat daftar mahasiswanya.
class StatistikPage extends StatefulWidget {
  /// Dipanggil untuk kembali ke halaman login kalau sesi habis.
  final void Function(BuildContext context) keLogin;
  const StatistikPage({super.key, required this.keLogin});

  @override
  State<StatistikPage> createState() => _StatistikPageState();
}

class _StatistikPageState extends State<StatistikPage> {
  String? _kelas; // null = semua kelas
  List<String> _daftarKelas = [];
  late Future<JsonMap> _data = ApiClient.statistik(kelas: _kelas);

  // Bagian diagram: [kunci di jawaban API, judul]
  static const _bagian = [
    ('kelas', 'Per kelas'),
    ('angkatan', 'Per angkatan'),
    ('status_akademik', 'Status akademik'),
    ('agama', 'Agama'),
    ('suku', 'Suku'),
    ('kota_asal', 'Kota/kabupaten asal (10 teratas)'),
    ('kota_domisili', 'Kota domisili'),
    ('cita_cita', 'Cita-cita (10 teratas)'),
    ('hobi', 'Hobi'),
    ('keahlian', 'Keahlian'),
  ];

  @override
  void initState() {
    super.initState();
    _muatKelas();
  }

  Future<void> _muatKelas() async {
    try {
      final daftar = await ApiClient.referensi('kelas');
      if (!mounted) return;
      setState(() => _daftarKelas = daftar.map((k) => '${k['kode'] ?? ''}').where((k) => k.isNotEmpty).toList());
    } on ApiException {
      // Tidak fatal: filter hanya berisi "Semua kelas"
    }
  }

  void _muatUlang() => setState(() => _data = ApiClient.statistik(kelas: _kelas));

  static num _angka(dynamic v) => v is num ? v : (num.tryParse('$v') ?? 0);

  static String _labelJk(String v) => v == 'L' ? 'Laki-laki' : (v == 'P' ? 'Perempuan' : v);

  /// Daftar mahasiswa di balik satu angka (GET /api/v1/statistik/mahasiswa)
  void _bukaDaftar(String kategori, String nilai, String judul) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        builder: (context, gulir) => FutureBuilder<JsonList>(
          future: ApiClient.statistikMahasiswa(kategori, nilai, kelas: _kelas),
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) return Center(child: Text(snap.error.toString()));
            final daftar = snap.data!;
            return ListView(
              controller: gulir,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                Text('$judul (${daftar.length} mahasiswa)', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                for (final m in daftar)
                  ListTile(
                    dense: true,
                    title: Text('${m['nama'] ?? '-'}'),
                    subtitle: Text('${m['nim'] ?? '-'} • ${m['kelas'] ?? '-'}'),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Statistik Mahasiswa')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: DropdownButtonFormField<String?>(
              value: _kelas,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Filter kelas', isDense: true, border: OutlineInputBorder()),
              items: [
                const DropdownMenuItem<String?>(value: null, child: Text('Semua kelas')),
                for (final k in _daftarKelas) DropdownMenuItem<String?>(value: k, child: Text(k)),
              ],
              onChanged: (v) {
                _kelas = v;
                _muatUlang();
              },
            ),
          ),
          Expanded(
            child: FutureBuilder<JsonMap>(
              future: _data,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  final e = snap.error;
                  if (e is ApiException && e.status == 401) {
                    WidgetsBinding.instance.addPostFrameCallback((_) => widget.keLogin(context));
                  }
                  return PesanError(pesan: e.toString(), ulangi: _muatUlang);
                }
                return RefreshIndicator(onRefresh: () async => _muatUlang(), child: _isi(snap.data!));
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _isi(JsonMap s) {
    final total = _angka(s['total']).toInt();
    final jk = (s['jenis_kelamin']?['data'] as List? ?? []).whereType<JsonMap>();
    num jumlahJk(String kode) => jk.where((r) => r['label'] == kode).map((r) => _angka(r['jumlah'])).fold<num>(0, (a, b) => a + b);
    final merantau = s['merantau'] is JsonMap ? s['merantau'] as JsonMap : <String, dynamic>{};
    final ortu = s['tinggal_bersama_ortu'] is JsonMap ? s['tinggal_bersama_ortu'] as JsonMap : <String, dynamic>{};

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        // Kartu ringkasan
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 1.9,
          children: [
            _kartu('Total mahasiswa', '$total', Icons.groups),
            _kartu('Laki-laki / Perempuan', '${jumlahJk('L')} / ${jumlahJk('P')}', Icons.wc),
            _kartu('Merantau', '${merantau['ya'] ?? 0} (${merantau['persen_ya'] ?? 0}%)', Icons.flight,
                ketuk: () => _bukaDaftar('merantau', 'ya', 'Mahasiswa merantau')),
            _kartu('Tidak tinggal dengan ortu', '${ortu['tidak'] ?? 0}', Icons.house_outlined,
                ketuk: () => _bukaDaftar('tinggal_bersama_ortu', 'tidak', 'Tidak tinggal bersama orang tua')),
          ],
        ),
        const SizedBox(height: 8),
        _diagram('jenis_kelamin', 'Jenis kelamin', s, labelTampil: _labelJk),
        for (final (kunci, judul) in _bagian) _diagram(kunci, judul, s),
      ],
    );
  }

  Widget _kartu(String judul, String nilai, IconData ikon, {VoidCallback? ketuk}) {
    final warna = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        onTap: ketuk,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(children: [
                Icon(ikon, size: 18, color: warna.primary),
                const SizedBox(width: 6),
                Expanded(child: Text(judul, style: Theme.of(context).textTheme.bodySmall, overflow: TextOverflow.ellipsis)),
              ]),
              const SizedBox(height: 6),
              Text(nilai, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }

  /// Satu kelompok diagram batang horizontal: label, batang persen, jumlah
  Widget _diagram(String kunci, String judul, JsonMap s, {String Function(String)? labelTampil}) {
    final isi = s[kunci];
    final baris = (isi is JsonMap ? isi['data'] as List? ?? [] : []).whereType<JsonMap>().toList();
    if (baris.isEmpty) return const SizedBox.shrink();
    final warna = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(judul, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            for (final r in baris)
              InkWell(
                onTap: () => _bukaDaftar(kunci, '${r['label']}', '$judul: ${labelTampil?.call('${r['label']}') ?? r['label']}'),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Expanded(child: Text(labelTampil?.call('${r['label']}') ?? '${r['label']}', overflow: TextOverflow.ellipsis)),
                        Text('${r['jumlah']} (${r['persen']}%)', style: Theme.of(context).textTheme.bodySmall),
                      ]),
                      const SizedBox(height: 3),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: (_angka(r['persen']) / 100).clamp(0, 1).toDouble(),
                          minHeight: 8,
                          backgroundColor: warna.surfaceContainerHighest,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
