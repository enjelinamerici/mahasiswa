# Panduan Integrasi API Mahasiswa TRPL

Panduan untuk kelompok lain (Jadwal, Dosen, Mata Kuliah, Ormawa) yang ingin mengambil data mahasiswa dari API kami.

- **Base URL:** `https://mahasiswa.onrender.com/api/v1`
- **Format jawaban:** selalu JSON `{ "status": ..., "message": ..., "data": ... }`
- **Akses:** wajib login. Setiap kelompok mendapat satu akun `svc_...` (username + password dikirim lewat chat pribadi, **bukan** di grup).
- **Data yang tersedia:** hanya data publik (NIM, nama, jenis kelamin, email kampus, kelas, angkatan, status akademik). Alamat, nomor HP, tanggal lahir, agama, suku, dan data orang tua **tidak** bisa diakses.

---

## Alur singkat

```
1. POST /auth/login   (username + password)  -> dapat token
2. GET  /integrasi/... (header: Authorization: Bearer <token>) -> dapat data
3. Token berlaku 1 jam. Kalau dapat 401, login lagi (langkah 1).
```

---

## Langkah 1: Login untuk mendapatkan token

**Request**

```
POST https://mahasiswa.onrender.com/api/v1/auth/login
Content-Type: application/json

{
  "username": "svc_namakelompok",
  "password": "password_dari_kami"
}
```

**Jawaban (200)**

```json
{
  "status": "success",
  "message": "Login berhasil",
  "data": {
    "token": "eyJ0eXAiOiJKV1QiLCJhbGciOiJIUzI1NiJ9....",
    "token_type": "Bearer",
    "expires_in": 3600,
    "role": "service",
    "password_awal": false
  }
}
```

Ambil `data.token`. Nilai `expires_in: 3600` artinya token berlaku 3600 detik (1 jam).

### Di Postman

1. Method **POST**, URL `https://mahasiswa.onrender.com/api/v1/auth/login`
2. Tab **Body**, pilih **raw**, lalu **JSON**. Isi username dan password.
3. **Send**, lalu copy isi `token` (tanpa tanda kutip).

---

## Langkah 2: Minta data dengan token

Setiap request ke `/integrasi/...` wajib membawa header:

```
Authorization: Bearer <token>
```

### Di Postman

1. Buat request baru, method **GET**, isi URL endpoint (lihat tabel di bawah).
2. Tab **Authorization**, Auth Type **Bearer Token**, lalu paste token.
3. Tab **Body**: pilih **none** (GET tidak memakai body).
4. **Send**.

---

## Daftar endpoint

| Method | Endpoint | Kegunaan |
|---|---|---|
| GET | `/integrasi/mahasiswa/{nim}` | Cek satu mahasiswa berdasarkan NIM (cocok untuk validasi pendaftaran) |
| GET | `/integrasi/mahasiswa` | Daftar mahasiswa, bisa difilter |
| GET | `/integrasi/kelas` | Daftar kelas dan jumlah mahasiswa aktif |
| GET | `/integrasi/rekap` | Rekap per kelas (jumlah total, aktif, laki-laki, perempuan) |

### `GET /integrasi/mahasiswa/{nim}`

Contoh: `GET /integrasi/mahasiswa/2405181127`

```json
{
  "status": "success",
  "message": "OK",
  "data": {
    "nim": "2405181127",
    "nama": "Nama Mahasiswa",
    "jenis_kelamin": "P",
    "email": "nama@students.polmed.ac.id",
    "kelas": "TRPL 3A",
    "angkatan": 2024,
    "status_akademik": "Aktif"
  }
}
```

- NIM tidak terdaftar: **404** `"Mahasiswa tidak ditemukan"`
- NIM bukan 10 digit angka: **422** `"NIM harus 10 digit angka"`

### `GET /integrasi/mahasiswa`

Parameter (semua opsional):

| Parameter | Contoh | Keterangan |
|---|---|---|
| `kelas` | `TRPL 1A` | Kode kelas persis |
| `nama` | `sari` | Cari nama (sebagian, tidak peduli huruf besar/kecil) |
| `angkatan` | `2026` | Tahun angkatan |
| `status` | `Aktif` | `Aktif`, `Tidak Aktif`, `Cuti`, atau `Lulus` |
| `page` | `1` | Halaman, mulai dari 1 |
| `limit` | `50` | Jumlah per halaman (maks. 200, bawaan 50) |

Contoh: `GET /integrasi/mahasiswa?kelas=TRPL 1A&angkatan=2026&page=1&limit=50`

```json
{
  "status": "success",
  "message": "OK",
  "data": {
    "items": [ { "nim": "...", "nama": "...", "kelas": "TRPL 1A", "...": "..." } ],
    "total": 32,
    "page": 1,
    "limit": 50
  }
}
```

Untuk mengambil semua data, naikkan `page` sampai jumlah item yang diterima sudah sama dengan `total`.

### `GET /integrasi/kelas`

```json
{
  "status": "success",
  "message": "OK",
  "data": [
    { "kelas_id": 1, "kelas": "TRPL 1A", "jumlah_aktif": 32 }
  ]
}
```

### `GET /integrasi/rekap`

```json
{
  "status": "success",
  "message": "OK",
  "data": [
    { "kelas_id": 1, "kelas": "TRPL 1A", "jumlah_mahasiswa": 32, "jumlah_aktif": 32, "laki_laki": 15, "perempuan": 17 }
  ]
}
```

---

## Kode status yang mungkin muncul

| Kode | Arti | Yang harus dilakukan |
|---|---|---|
| 200 | Berhasil | |
| 401 | Token tidak ada, salah, atau kedaluwarsa | Login ulang, pakai token baru |
| 403 | Akun tidak berhak (misalnya akun service memanggil endpoint selain `/integrasi`) | Pakai endpoint `/integrasi/...` |
| 404 | Data atau endpoint tidak ditemukan | Cek NIM atau URL |
| 422 | Parameter tidak valid | Baca `message` dan `errors` |
| 429 | Terlalu banyak percobaan login (maks. 5 per menit) | Tunggu sesuai header `Retry-After` |

---

## Contoh kode

Simpan username dan password di `.env` aplikasi kalian, **jangan** ditulis langsung di kode dan **jangan** di-commit ke GitHub.

```
MHS_API_URL=https://mahasiswa.onrender.com/api/v1
MHS_API_USER=svc_namakelompok
MHS_API_PASS=password_dari_kami
```

### PHP (CodeIgniter 4)

```php
$client = \Config\Services::curlrequest(['timeout' => 60, 'http_errors' => false]);
$base   = env('MHS_API_URL');

// 1. Login
$res   = $client->post("$base/auth/login", ['json' => [
    'username' => env('MHS_API_USER'),
    'password' => env('MHS_API_PASS'),
]]);
$token = json_decode($res->getBody(), true)['data']['token'] ?? null;

// 2. Ambil data
$res  = $client->get("$base/integrasi/mahasiswa/2405181127", [
    'headers' => ['Authorization' => "Bearer $token"],
]);
$json = json_decode($res->getBody(), true);

if ($res->getStatusCode() === 200) {
    $mahasiswa = $json['data'];
} elseif ($res->getStatusCode() === 404) {
    // NIM tidak terdaftar
}
```

### PHP (Laravel)

```php
use Illuminate\Support\Facades\Http;

$base  = env('MHS_API_URL');
$token = Http::timeout(60)->post("$base/auth/login", [
    'username' => env('MHS_API_USER'),
    'password' => env('MHS_API_PASS'),
])->json('data.token');

$res = Http::withToken($token)->timeout(60)->get("$base/integrasi/mahasiswa/2405181127");
$mahasiswa = $res->successful() ? $res->json('data') : null;
```

Tips: simpan token di cache selama ±55 menit supaya tidak login setiap request, misalnya `Cache::remember('mhs_token', 3300, fn () => ...)`.

### Flutter (Dart)

```dart
import 'dart:convert';
import 'package:http/http.dart' as http;

const base = 'https://mahasiswa.onrender.com/api/v1';

Future<String> login(String user, String pass) async {
  final res = await http.post(Uri.parse('$base/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'username': user, 'password': pass}));
  return jsonDecode(res.body)['data']['token'];
}

Future<Map<String, dynamic>?> cekNim(String token, String nim) async {
  final res = await http.get(Uri.parse('$base/integrasi/mahasiswa/$nim'),
      headers: {'Authorization': 'Bearer $token'});
  if (res.statusCode == 200) return jsonDecode(res.body)['data'];
  return null; // 404 = NIM tidak terdaftar
}
```

Untuk aplikasi Flutter, sebaiknya password service **tidak** disimpan di dalam aplikasi (APK bisa dibongkar). Lebih aman jika aplikasi Flutter memanggil backend kalian sendiri, lalu backend itu yang memanggil API kami.

---

## Catatan

- Server kami memakai paket gratis Render: kalau tidak dipakai ±15 menit, server "tidur". Request pertama setelahnya bisa butuh **30–50 detik**. Pakai timeout minimal 60 detik.
- Jangan memanggil API kami langsung dari JavaScript di browser dengan password service, karena password akan terlihat oleh siapa pun yang membuka halaman. Panggil dari backend kalian.
- Kalau ada kendala, hubungi Kelompok API Mahasiswa.
