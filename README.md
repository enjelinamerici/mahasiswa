# API Mahasiswa TRPL

Web API data mahasiswa D-4 TRPL Politeknik Negeri Medan untuk proyek akhir **Manajemen Database Client Server (PLMKB502)**.
Satu Web API (CodeIgniter 4) menghubungkan **2 aplikasi client** (Web dan Mobile Flutter) ke **satu database server** (PostgreSQL di Neon).
Data publiknya juga dipakai kelompok lain (API Jadwal, API Dosen, API Mata Kuliah, API Organisasi Mahasiswa).

| | |
|---|---|
| **API & Web (online)** | https://mahasiswa.onrender.com |
| **Base URL API** | `https://mahasiswa.onrender.com/api/v1` |
| **Repository** | https://github.com/enjelinamerici/mahasiswa |
| **DBMS** | PostgreSQL (Neon, server terpisah dari aplikasi), schema `akademik` |
| **Web API** | CodeIgniter 4.7, PHP 8.3, JWT |
| **App 1** | Web (Web Admin + Portal Mahasiswa) |
| **App 2** | Mobile Flutter (`flutter_app/`) |

Server Render versi gratis "tidur" saat tidak dipakai; request pertama bisa butuh ±1 menit.

## Arsitektur

```
  App 1: Web (browser)            App 2: Flutter (Android)          API kelompok lain
  / -> Web Admin / Portal         flutter_app/                      (Jadwal, Dosen, Matkul, Ormawa)
           \                          |                                  |
            \   HTTPS + JWT           |  HTTPS + JWT                     | HTTPS + JWT (akun svc_...)
             v                        v                                  v
        +-------------------------------------------------------------------+
        |          Web API CodeIgniter 4  (/api/v1, Docker di Render)         |
        |  JWT + role · rate limit login · CORS · validasi · JSON seragam    |
        +-------------------------------------------------------------------+
               | user DB: app_api                    | user DB: app_integrasi
               | (CRUD tabel aplikasi)               | (hanya SELECT view publik)
               v                                     v
        +-------------------------------------------------------------------+
        |     PostgreSQL (Neon) — schema akademik: tabel, view, function,     |
        |     procedure, trigger (version + audit log), transaksi            |
        +-------------------------------------------------------------------+
```

Kedua aplikasi **tidak pernah mengakses database langsung**; semua lewat Web API dan login lewat endpoint yang sama (`POST /api/v1/auth/login`).

## Aplikasi client

| Aplikasi | Alamat | Pengguna | Fungsi |
|---|---|---|---|
| **App 1 – Web** | `https://mahasiswa.onrender.com/` (satu halaman login, diarahkan sesuai role) | admin, operator → **Web Admin**; mahasiswa → **Portal Mahasiswa** | Web Admin: cari & filter, detail, tambah, edit, pindah kelas, hapus (admin), statistik, organisasi mahasiswa. Portal: profil, edit data diri, ganti password, teman sekelas, jadwal, mata kuliah, organisasi |
| **App 2 – Mobile Flutter** | `flutter_app/` (APK Android) | mahasiswa; admin/operator | Mahasiswa: profil, edit profil, ganti password, teman sekelas, jadwal, mata kuliah, organisasi. Admin/operator: daftar, detail, tambah, edit, hapus mahasiswa |

Alur lintas aplikasi: data yang ditambah/diubah admin di Web langsung tampil di Flutter, dan perubahan profil dari Flutter langsung tampil di Web Admin.
Konflik update ditangani dengan kolom `version` (optimistic locking): jika data sudah diubah pihak lain, API menjawab `409`.

## Instalasi (lokal)

### 1. Database
Jalankan script di folder `database/` berurutan di PostgreSQL/Neon (sebagai owner):

| Script | Isi |
|---|---|
| `01_schema.sql` | Tabel, PK/FK/UNIQUE/CHECK, indeks |
| `02_import_excel.py` | Impor data mahasiswa dari Excel |
| `03_k2_objek_database.sql` | View, function, stored procedure, trigger (version & audit log) |
| `04_k2_user_dan_hak_akses.sql` | User `app_api` dan `app_integrasi` + hak akses (ganti password contoh!) |
| `05_k2_uji_untuk_demo.sql` | Query uji untuk demo (transaksi, rollback, hak akses) |
| `06_akun_service_kelompok_lain.sql` | Akun `svc_...` untuk kelompok lain |
| `07_lengkapi_view_detail.sql` | View detail mahasiswa |
| `08_akun_mahasiswa.sql` | Akun login mahasiswa |
| `09_statistik.sql` | View statistik |

ERD: `database/erd_mahasiswa.pdf` · Normalisasi (1NF–3NF): `database/normalisasi_database.docx`

### 2. Web API
1. `composer install`
2. Buat file `.env` di folder utama (file ini **tidak** di-commit):
   ```
   CI_ENVIRONMENT = development
   JWT_SECRET = <string acak minimal 32 karakter>

   database.default.hostname = <host neon>
   database.default.database = neondb
   database.default.username = app_api
   database.default.password = <password app_api>
   database.default.DBDriver = Postgre
   database.default.port = 5432

   # endpoint /integrasi memakai user khusus (least privilege)
   database.integrasi.hostname = <host neon>
   database.integrasi.database = neondb
   database.integrasi.username = app_integrasi
   database.integrasi.password = <password app_integrasi>

   # akun API Ormawa (untuk tab Organisasi)
   ORMAWA_USERNAME = <username dari kelompok Ormawa>
   ORMAWA_PASSWORD = <password dari kelompok Ormawa>
   ```
3. `php spark serve --host 127.0.0.1 --port 8085`
4. Buka `http://127.0.0.1:8085/` (Web) atau panggil `http://127.0.0.1:8085/api/v1/...`.

Windows: jika muncul error SSL `curl error 60`, isi `curl.cainfo` dan `openssl.cafile` di `php.ini` dengan path `cacert.pem`.

### 3. App 2 – Flutter
1. Pastikan Flutter SDK terpasang (`flutter doctor`). Di Windows aktifkan **Developer Mode**.
2. Alamat API diatur di `flutter_app/lib/config.dart` (`baseUrl`, bawaan `https://mahasiswa.onrender.com`).
3. Dari folder `flutter_app/`:
   ```
   flutter pub get
   flutter test
   flutter run
   ```
4. Build APK: `flutter build apk --release` → `flutter_app/build/app/outputs/flutter-apk/app-release.apk`.

## Deploy (Render)

Web API dan App 1 di-deploy sebagai **Docker** (`Dockerfile`) di Render; setiap merge ke `main` otomatis di-deploy.
Isi variabel di **Environment** (nama memakai garis bawah, bukan titik):

`CI_ENVIRONMENT=production`, `JWT_SECRET`, `database_default_hostname`, `database_default_database`, `database_default_username`, `database_default_password`, `database_default_DBDriver=Postgre`, `database_integrasi_hostname`, `database_integrasi_database`, `database_integrasi_username`, `database_integrasi_password`, `ORMAWA_USERNAME`, `ORMAWA_PASSWORD`.

## Database server (K2)

| User database | Dipakai oleh | Hak akses |
|---|---|---|
| `app_api` | Web API utama (Web dan Flutter) | SELECT/INSERT/UPDATE/DELETE pada tabel aplikasi, view, function, procedure; **tidak bisa** DROP/ALTER |
| `app_integrasi` | Endpoint `/integrasi` untuk kelompok lain | **Hanya SELECT** pada view publik (`v_mahasiswa_publik`, `v_rekap_per_kelas`) |
| owner Neon | Admin database (membuat tabel, migrasi) | Penuh, **tidak dipakai aplikasi** |

Objek database: view (`v_mahasiswa_publik`, `v_mahasiswa_detail`, `v_rekap_per_kelas`, `v_profil_statistik`), function & stored procedure, trigger penambah `version` dan pencatat `audit_log`.
Tambah/ubah mahasiswa beserta data turunannya berjalan dalam **satu transaksi** (gagal di tengah → rollback).

## Keamanan API (K4–K5)

- Login JWT (berlaku 1 jam) + **role-based access** (`admin`, `operator`, `mahasiswa`, `service`): tanpa token `401`, role tanpa hak `403`.
- **Rate limiting** login: maksimal 5 percobaan/menit per username (`429` + `Retry-After`).
- Semua query memakai **prepared statement / query binding** (aman dari SQL injection).
- **HTTPS** di Render; **CORS** hanya mengizinkan `https://mahasiswa.onrender.com` dan `localhost` (`app/Config/Cors.php`).
- Semua input divalidasi (`422` dengan pesan per field); format response seragam `{status, message, data}`; di mode production error server tidak membocorkan detail.
- Akun kelompok lain (`service`) hanya bisa membaca data publik lewat user database `app_integrasi`.

## Integrasi dengan API kelompok lain

| Data | Sumber | Dipanggil lewat |
|---|---|---|
| Jadwal kuliah | API Jadwal | `public/api-jadwal.php`, `public/api-jadwal-dosen.php` |
| Dosen | API Dosen | `public/api-dosen.php` |
| Mata kuliah | API Mata Kuliah | `public/api-matkul.php` |
| Organisasi mahasiswa (UKM, LPM, HMPS, BEM, DPM) | API Ormawa | `GET /api/v1/ormawa/saya`, `GET /api/v1/ormawa/anggota` |

Panduan untuk kelompok lain yang memakai data kami: `docs/PANDUAN_INTEGRASI.md`.

## Dokumentasi API

Postman collection: `docs/postman/API_Mahasiswa.postman_collection.json` (Import di Postman → isi **Current value** variabel password).
Berisi skenario uji: login tiap role, CRUD, `401/403/404/409/422/429`, uji SQL injection, integrasi.

## Tim

| No | NIM | Nama | Peran utama |
|---|---|---|---|
| 1 | 2405181042 | Enjelina Merici | API + DB: Web API CI4 (JWT, role, CRUD, transaksi), objek & user database, App 1 (Web Admin, Portal, satu login), deploy Render |
| 2 | 2405181132 | Alya Hakiki | DB + App 1: ERD & normalisasi, integrasi API Ormawa di Web Admin, dokumentasi integrasi |
| 3 | 2405181112 | Hana Nabila | App 2: koneksi Flutter ke API, edit profil, mode admin (daftar, detail, hapus) |
| 4 | 2405181127 | Putri Mashita | App 2: kerangka & struktur Flutter, desain UI, halaman jadwal & organisasi |
| 5 | 2405181097 | Wafiq Syafina Raihardi | App 2 + integrasi: teman sekelas, ganti password, form tambah/edit mahasiswa, proxy API Jadwal & Dosen |