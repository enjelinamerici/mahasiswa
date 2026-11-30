<?php
// Perantara (proxy) ke API Jadwal kelompok 2, endpoint /pengampu.
// Mengambil semua halaman lalu menyaring per kelas (?kelas=TRPL 5B).
// Hanya GET, dan hanya ke satu alamat tetap.
header('Content-Type: application/json; charset=utf-8');
header('Access-Control-Allow-Origin: *');

$base  = 'https://api.jsdwaltrpl.my.id/api/v1/pengampu';
$kelas = strtoupper(preg_replace('/[^A-Za-z0-9]/', '', (string) ($_GET['kelas'] ?? '')));

function ambilHalaman(string $url): ?array
{
    $ch = curl_init($url);
    curl_setopt_array($ch, [
        CURLOPT_RETURNTRANSFER => true,
        CURLOPT_FOLLOWLOCATION => true,
        CURLOPT_TIMEOUT        => 20,
        CURLOPT_HTTPHEADER     => ['User-Agent: Mozilla/5.0', 'Accept: application/json'],
    ]);
    $res  = curl_exec($ch);
    $kode = curl_getinfo($ch, CURLINFO_HTTP_CODE);
    curl_close($ch);
    if ($res === false || $kode >= 400) {
        return null;
    }
    $json = json_decode($res, true);
    return is_array($json) && isset($json['data']) && is_array($json['data']) ? $json : null;
}

// Coba minta halaman besar dulu; kalau ditolak, pakai ukuran halaman bawaan.
$perHalaman = '&per_page=200';
$json = ambilHalaman($base . '?page=1' . $perHalaman);
if ($json === null) {
    $perHalaman = '';
    $json = ambilHalaman($base . '?page=1');
}
if ($json === null) {
    http_response_code(502);
    echo json_encode(['status' => false, 'message' => 'Gagal menghubungi API Jadwal']);
    exit;
}

$semua = $json['data'];
$total = (int) ($json['meta']['total_pages'] ?? 1);
for ($p = 2; $p <= $total && $p <= 30; $p++) {
    $hal = ambilHalaman($base . '?page=' . $p . $perHalaman);
    if ($hal === null) {
        http_response_code(502);
        echo json_encode(['status' => false, 'message' => 'Gagal mengambil halaman ' . $p . ' dari API Jadwal']);
        exit;
    }
    $semua = array_merge($semua, $hal['data']);
}

if ($kelas !== '') {
    $semua = array_values(array_filter($semua, function ($r) use ($kelas) {
        return strtoupper(preg_replace('/[^A-Za-z0-9]/', '', (string) ($r['nama_kelas'] ?? ''))) === $kelas;
    }));
}

echo json_encode(['status' => true, 'total' => count($semua), 'data' => $semua]);