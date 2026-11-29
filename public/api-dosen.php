<?php
// Perantara (proxy) ke API Dosen Kelompok 4.
// Letakkan di: public/api-dosen.php (sejajar dengan api-matkul.php)

header('Content-Type: application/json; charset=utf-8');

$url = 'https://api-data-dosen-trpl-kelompok-4.hostless.app/api/dosen';

function panggilDosen(string $url, bool $verifikasiSsl): array {
    $ch = curl_init($url);
    curl_setopt_array($ch, [
        CURLOPT_RETURNTRANSFER => true,
        CURLOPT_FOLLOWLOCATION => true,
        CURLOPT_TIMEOUT        => 20,
        CURLOPT_USERAGENT      => 'Mozilla/5.0 (PortalMahasiswa)',
        CURLOPT_HTTPHEADER     => ['Accept: application/json'],
        CURLOPT_SSL_VERIFYPEER => $verifikasiSsl,
        CURLOPT_SSL_VERIFYHOST => $verifikasiSsl ? 2 : 0,
    ]);
    $isi  = curl_exec($ch);
    $kode = curl_getinfo($ch, CURLINFO_HTTP_CODE);
    $err  = curl_error($ch);
    curl_close($ch);
    return [$isi, $kode, $err];
}

[$isi, $kode, $err] = panggilDosen($url, true);

// PHP di Windows sering belum punya bundel sertifikat (cacert.pem).
// Untuk data publik read-only ini, ulangi tanpa verifikasi hanya jika gagal karena SSL.
if ($isi === false && stripos($err, 'SSL') !== false) {
    [$isi, $kode, $err] = panggilDosen($url, false);
}

if ($isi === false) {
    http_response_code(502);
    echo json_encode(['status' => false, 'message' => 'Gagal menghubungi API Dosen: ' . $err]);
    exit;
}

json_decode($isi);
if (json_last_error() !== JSON_ERROR_NONE) {
    http_response_code(502);
    echo json_encode(['status' => false, 'message' => 'API Dosen tidak mengembalikan JSON.', 'cuplikan' => substr(strip_tags($isi), 0, 200)]);
    exit;
}

http_response_code($kode ?: 200);
echo $isi;