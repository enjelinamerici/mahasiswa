<?php
// Perantara (proxy) ke API Mata Kuliah Kelompok 3 (hosting rf.gd / InfinityFree).
// - Browser tidak boleh memanggil rf.gd langsung (diblokir CORS), jadi browser
//   memanggil file ini, lalu file ini yang memanggil API-nya.
// - rf.gd memasang tantangan anti-bot (cookie "__test" dari AES). File ini
//   menyelesaikan tantangan itu otomatis dan menyimpan cookie-nya sementara.
// Letakkan di: public/api-matkul.php

header('Content-Type: application/json; charset=utf-8');

function keluarJson(int $kode, array $isi): void {
    http_response_code($kode);
    echo json_encode($isi);
    exit;
}

$semester = $_GET['semester'] ?? '';
if ($semester !== '' && !ctype_digit($semester)) {
    keluarJson(400, ['status' => false, 'message' => 'Semester harus angka']);
}

$base = 'http://siakad-matkul.rf.gd/api/matkul' . ($semester !== '' ? '/semester/' . $semester : '');
$berkasCookie = sys_get_temp_dir() . DIRECTORY_SEPARATOR . 'matkul_rfgd_cookie.txt';

function panggil(string $url, ?string $cookie): array {
    $ch = curl_init($url);
    $header = ['Accept: application/json'];
    if ($cookie) $header[] = 'Cookie: __test=' . $cookie;
    curl_setopt_array($ch, [
        CURLOPT_RETURNTRANSFER => true,
        CURLOPT_FOLLOWLOCATION => true,
        CURLOPT_TIMEOUT        => 20,
        CURLOPT_USERAGENT      => 'Mozilla/5.0 (PortalMahasiswa)',
        CURLOPT_HTTPHEADER     => $header,
    ]);
    $isi  = curl_exec($ch);
    $kode = curl_getinfo($ch, CURLINFO_HTTP_CODE);
    $err  = curl_error($ch);
    curl_close($ch);
    return [$isi, $kode, $err];
}

function adalahJson($teks): bool {
    if (!is_string($teks)) return false;
    json_decode($teks);
    return json_last_error() === JSON_ERROR_NONE;
}

// Hitung cookie __test dari halaman tantangan: AES-128-CBC tanpa padding.
function cookieDariTantangan(string $html): ?string {
    if (!preg_match_all('/toNumbers\("([0-9a-f]+)"\)/i', $html, $m) || count($m[1]) < 3) return null;
    if (!function_exists('openssl_decrypt')) return null;
    [$kunci, $iv, $cipher] = array_map('hex2bin', array_slice($m[1], 0, 3));
    $hasil = openssl_decrypt($cipher, 'AES-128-CBC', $kunci, OPENSSL_RAW_DATA | OPENSSL_ZERO_PADDING, $iv);
    return $hasil === false ? null : bin2hex($hasil);
}

$cookie = is_file($berkasCookie) ? trim((string) file_get_contents($berkasCookie)) : null;
$url = $base . '?i=1';

// Percobaan 1: dengan cookie tersimpan (kalau ada)
[$isi, $kode, $err] = panggil($url, $cookie ?: null);

// Percobaan 2: kalau dicegat tantangan, selesaikan lalu ulangi
if ($isi !== false && !adalahJson($isi)) {
    $baru = cookieDariTantangan($isi);
    if ($baru) {
        @file_put_contents($berkasCookie, $baru);
        [$isi, $kode, $err] = panggil($url, $baru);
    }
}

if ($isi === false) {
    keluarJson(502, ['status' => false, 'message' => 'Gagal menghubungi API Mata Kuliah: ' . $err]);
}
if (!adalahJson($isi)) {
    keluarJson(502, [
        'status'   => false,
        'message'  => 'API Mata Kuliah tidak mengembalikan JSON (tantangan anti-bot tidak bisa diselesaikan, atau ekstensi openssl PHP belum aktif).',
        'openssl'  => function_exists('openssl_decrypt'),
        'cuplikan' => substr(strip_tags($isi), 0, 200),
    ]);
}

http_response_code($kode ?: 200);
echo $isi;