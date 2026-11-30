<?php
// Perantara (proxy) ke API Jadwal Kelompok 2. Taruh di folder yang sama dengan api-dosen.php (public/).
//   /api-jadwal-dosen.php                             -> GET /api/v1/dosen        (daftar semua dosen)
//   /api-jadwal-dosen.php?path=mata-kuliah            -> GET /api/v1/mata-kuliah  (daftar mata kuliah)
//   /api-jadwal-dosen.php?path=jadwal&kelas=TRPL 5B   -> GET /api/v1/jadwal       (semua halaman, disaring per kelas;
//                                                        dipakai untuk menghitung SKS dari jumlah_slot)
// Hanya GET, dan hanya ke tiga alamat tetap di atas. Hasil semua halaman disimpan 5 menit
// (cache) supaya API Kelompok 2 tidak dipanggil 10+ halaman setiap kali tab Mata Kuliah dibuka.
// Dipanggil dari integrasi.js lewat INTEGRASI.dosenK2, INTEGRASI.matkulK2, dan INTEGRASI.jadwalK2.
header('Content-Type: application/json; charset=utf-8');

$boleh = ['dosen', 'mata-kuliah', 'jadwal'];
$path = $_GET['path'] ?? 'dosen';
if (!in_array($path, $boleh, true)) {
    http_response_code(400);
    echo json_encode(['status' => 'error', 'message' => 'path tidak diizinkan']);
    exit;
}

$kelas       = strtoupper(preg_replace('/[^A-Za-z0-9]/', '', (string) ($_GET['kelas'] ?? '')));
$base        = 'https://api.jsdwaltrpl.my.id/api/v1/' . $path;
$berkasCache = sys_get_temp_dir() . '/k2_' . $path . '.json';
$umurCache   = 300; // detik

function ambilHalaman(string $url, int &$http): ?array
{
    $ch = curl_init($url);
    curl_setopt_array($ch, [
        CURLOPT_RETURNTRANSFER => true,
        CURLOPT_FOLLOWLOCATION => true,
        CURLOPT_TIMEOUT        => 20,
        CURLOPT_HTTPHEADER     => ['Accept: application/json', 'User-Agent: Mozilla/5.0'],
    ]);
    $res  = curl_exec($ch);
    $http = (int) curl_getinfo($ch, CURLINFO_HTTP_CODE);
    curl_close($ch);

    if ($res === false || $http >= 400) {
        return null;
    }
    $json = json_decode($res, true);
    return is_array($json) ? $json : null;
}

function barisDari(array $json): array
{
    $baris = $json['data'] ?? [];
    if (isset($baris['items']) && is_array($baris['items'])) {
        $baris = $baris['items'];
    }
    return is_array($baris) ? $baris : [];
}

// 1) Pakai cache kalau masih segar
$semua = null;
if (is_file($berkasCache) && (time() - (int) @filemtime($berkasCache)) < $umurCache) {
    $isi = json_decode((string) @file_get_contents($berkasCache), true);
    if (is_array($isi)) {
        $semua = $isi;
    }
}

// 2) Kalau tidak ada, ambil semua halaman dari API Kelompok 2
if ($semua === null) {
    $http = 0;
    $perHalaman = '&per_page=100';
    $json = ambilHalaman($base . '?page=1' . $perHalaman, $http);
    if ($json === null) {
        // Coba lagi tanpa per_page, kalau API menolak parameter itu
        $perHalaman = '';
        $json = ambilHalaman($base . '?page=1', $http);
    }
    if ($json === null) {
        http_response_code(502);
        echo json_encode(['status' => 'error', 'message' => 'API Jadwal K2 /' . $path . ' gagal, HTTP ' . $http]);
        exit;
    }

    $semua = barisDari($json);
    $total = (int) ($json['meta']['total_pages'] ?? 1);
    for ($p = 2; $p <= $total && $p <= 30; $p++) {
        $hal = ambilHalaman($base . '?page=' . $p . $perHalaman, $http);
        if ($hal === null) {
            http_response_code(502);
            echo json_encode(['status' => 'error', 'message' => 'API Jadwal K2 /' . $path . ' halaman ' . $p . ' gagal, HTTP ' . $http]);
            exit;
        }
        $semua = array_merge($semua, barisDari($hal));
    }
    @file_put_contents($berkasCache, json_encode($semua), LOCK_EX);
}

// 3) Saring per kelas (khusus jadwal): "TRPL 5B" cocok dengan "TRPL-5B"
if ($path === 'jadwal' && $kelas !== '') {
    $semua = array_values(array_filter($semua, function ($r) use ($kelas) {
        return strtoupper(preg_replace('/[^A-Za-z0-9]/', '', (string) ($r['nama_kelas'] ?? ''))) === $kelas;
    }));
}

echo json_encode(['status' => 'success', 'total' => count($semua), 'data' => $semua]);