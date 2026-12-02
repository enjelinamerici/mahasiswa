<?php

namespace App\Controllers\Api;

/**
 * Perantara (proxy) ke API Ormawa Kelompok 1.
 *
 * Akun API Ormawa disimpan di server (.env / Render Environment), TIDAK pernah dikirim ke browser:
 *   ORMAWA_BASE_URL = https://mdcs-kelompok1-api-ormawa.onrender.com/api/v1
 *   ORMAWA_USERNAME = ...
 *   ORMAWA_PASSWORD = ...
 *
 * API Ormawa tidak punya endpoint "organisasi milik NIM tertentu", jadi di sini diambil
 * daftar UKM (GET /ukm), lalu anggota tiap UKM (GET /ukm/{id}/anggota), kemudian digabung.
 * Hasil gabungan disimpan di cache 5 menit supaya API Ormawa tidak dipanggil terus-menerus.
 */
class Ormawa extends BaseApi
{
    private const CACHE_TOKEN   = 'ormawa_token';
    private const CACHE_ANGGOTA = 'ormawa_anggota';

    // GET /api/v1/ormawa/saya  (role mahasiswa)
    // Organisasi milik mahasiswa yang sedang login (NIM diambil dari token, bukan dari URL).
    public function saya()
    {
        $u   = $this->pengguna();
        $nim = (string) ($u->nim ?? '');
        if ($nim === '') {
            return $this->gagal('Akun ini tidak terhubung ke data mahasiswa', 403);
        }

        try {
            $semua = $this->semuaAnggota();
        } catch (\Throwable $e) {
            log_message('error', 'Integrasi Ormawa: ' . $e->getMessage());
            return $this->gagal('Data organisasi dari API Ormawa sedang tidak bisa diambil', 502);
        }

        $milik = array_values(array_filter(
            $semua,
            static fn (array $a): bool => $a['nim'] === $nim && strtolower((string) $a['status']) !== 'keluar'
        ));

        return $this->sukses($milik);
    }

    // GET /api/v1/ormawa/anggota?page=1&limit=100  (role admin, operator)
    // Semua keanggotaan semua organisasi, untuk tab Organisasi Mahasiswa di Web Admin.
    // Tambahkan &trpl=1 untuk hanya mengambil anggota yang NIM-nya ada di data mahasiswa kita
    // (sekalian diberi nama & kelas dari database kita), dipakai aplikasi Flutter.
    public function anggota()
    {
        try {
            $semua = $this->semuaAnggota();
        } catch (\Throwable $e) {
            log_message('error', 'Integrasi Ormawa: ' . $e->getMessage());
            return $this->gagal('Data organisasi dari API Ormawa sedang tidak bisa diambil', 502);
        }

        if ($this->request->getGet('trpl') === '1') {
            $semua = $this->hanyaMahasiswaKita($semua);
        }

        $limit = min(max((int) ($this->request->getGet('limit') ?? 100), 1), 200);
        $page  = max((int) ($this->request->getGet('page') ?? 1), 1);

        return $this->sukses([
            'items' => array_slice($semua, ($page - 1) * $limit, $limit),
            'total' => count($semua),
            'page'  => $page,
            'limit' => $limit,
        ]);
    }

    /** Saring anggota yang NIM-nya terdaftar di database kita, lalu lengkapi nama & kelas dari database kita. */
    private function hanyaMahasiswaKita(array $semua): array
    {
        $nims = array_values(array_unique(array_filter(array_column($semua, 'nim'))));
        if ($nims === []) {
            return [];
        }

        $lokal = [];
        // Binding array untuk IN (...) diisi aman oleh CodeIgniter
        $rows  = \Config\Database::connect()->query(
            'SELECT nim, nama, kelas FROM akademik.v_mahasiswa_publik WHERE nim IN ?',
            [$nims]
        )->getResultArray();
        foreach ($rows as $r) {
            $lokal[trim((string) $r['nim'])] = $r;
        }

        $hasil = [];
        foreach ($semua as $a) {
            $m = $lokal[$a['nim']] ?? null;
            if ($m === null) {
                continue;
            }
            $a['nama']  = $m['nama'];
            $a['kelas'] = $m['kelas'];
            $hasil[]    = $a;
        }
        return $hasil;
    }

    /** Gabungan anggota semua UKM dalam format yang rapi. */
    private function semuaAnggota(): array
    {
        $tersimpan = cache(self::CACHE_ANGGOTA);
        if (is_array($tersimpan)) {
            return $tersimpan;
        }

        $hasil = [];
        foreach ($this->semuaHalaman('/ukm') as $ukm) {
            $idUkm = (int) ($ukm['id_ukm'] ?? 0);
            if ($idUkm <= 0) {
                continue;
            }
            foreach ($this->semuaHalaman("/ukm/{$idUkm}/anggota") as $a) {
                $hasil[] = [
                    'nim'               => (string) ($a['nim'] ?? ''),
                    'nama'              => $a['nama'] ?? null,
                    'organisasi'        => $ukm['nama_ukm'] ?? null,
                    'jenis'             => $ukm['jenis'] ?? null,
                    'kategori'          => $ukm['nama_kategori'] ?? null,
                    'jabatan'           => $a['nama_jabatan'] ?? 'Anggota',
                    'divisi'            => $a['nama_divisi'] ?? null,
                    'status'            => $a['status'] ?? null,
                    'tanggal_bergabung' => $a['tanggal_bergabung'] ?? null,
                ];
            }
        }

        cache()->save(self::CACHE_ANGGOTA, $hasil, 300);
        return $hasil;
    }

    /** Ambil semua halaman dari satu endpoint API Ormawa (format: data + meta.total_pages). */
    private function semuaHalaman(string $path): array
    {
        $rows    = [];
        $halaman = 1;
        do {
            $json = $this->panggil($path . '?per_page=100&page=' . $halaman);
            $data = $json['data'] ?? [];
            if (! is_array($data)) {
                break;
            }
            $rows       = array_merge($rows, $data);
            $totalHal   = (int) ($json['meta']['total_pages'] ?? 1);
            $halaman++;
        } while ($halaman <= $totalHal && $halaman <= 20);

        return $rows;
    }

    /** GET ke API Ormawa dengan token. Kalau token kedaluwarsa (401), login ulang sekali. */
    private function panggil(string $path, bool $bolehUlang = true): array
    {
        $res = $this->klien()->get($this->alamat() . $path, [
            'headers' => [
                'Authorization' => 'Bearer ' . $this->token(),
                'Accept'        => 'application/json',
            ],
        ]);
        $kode = $res->getStatusCode();

        if ($kode === 401 && $bolehUlang) {
            cache()->delete(self::CACHE_TOKEN);
            return $this->panggil($path, false);
        }
        if ($kode !== 200) {
            throw new \RuntimeException("API Ormawa {$path} menjawab HTTP {$kode}");
        }

        $json = json_decode((string) $res->getBody(), true);
        if (! is_array($json)) {
            throw new \RuntimeException("Jawaban API Ormawa {$path} bukan JSON");
        }
        return $json;
    }

    /** Token API Ormawa, disimpan di cache 50 menit (token mereka berlaku 1 jam). */
    private function token(): string
    {
        $t = cache(self::CACHE_TOKEN);
        if (is_string($t) && $t !== '') {
            return $t;
        }

        $user = env('ORMAWA_USERNAME');
        $pass = env('ORMAWA_PASSWORD');
        if (! $user || ! $pass) {
            throw new \RuntimeException('ORMAWA_USERNAME / ORMAWA_PASSWORD belum diatur');
        }

        $res  = $this->klien()->post($this->alamat() . '/auth/login', [
            'json'    => ['username' => $user, 'password' => $pass],
            'headers' => ['Accept' => 'application/json'],
        ]);
        $json = json_decode((string) $res->getBody(), true);
        $t    = $json['data']['token'] ?? null;
        if ($res->getStatusCode() !== 200 || ! is_string($t) || $t === '') {
            throw new \RuntimeException('Login ke API Ormawa gagal (HTTP ' . $res->getStatusCode() . ')');
        }

        cache()->save(self::CACHE_TOKEN, $t, 50 * 60);
        return $t;
    }

    private function alamat(): string
    {
        return rtrim((string) (env('ORMAWA_BASE_URL') ?: 'https://mdcs-kelompok1-api-ormawa.onrender.com/api/v1'), '/');
    }

    private function klien()
    {
        // Instance baru setiap kali (getShared = false) supaya header tidak terbawa ke request lain.
        // Timeout 60 detik: server Render gratis milik Ormawa bisa "tidur" dulu.
        return \Config\Services::curlrequest(['timeout' => 60, 'http_errors' => false], null, null, false);
    }
}