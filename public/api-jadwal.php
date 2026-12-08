<?php
header('Content-Type: application/json; charset=utf-8');
header('Access-Control-Allow-Origin: *');
header('Cache-Control: no-store, no-cache, must-revalidate, max-age=0');
header('Pragma: no-cache');

$base  = 'https://api.jsdwaltrpl.my.id/api/v1/pengampu';
$kelas = strtoupper(preg_replace('/[^A-Za-z0-9]/', '', (string) ($_GET['kelas'] ?? '')));

function ambilHalaman(string $url, array $headers = [], string &$errOut = ''): ?array
{
    $allHeaders = array_merge(['Accept: application/json'], $headers);

    if (function_exists('curl_init')) {
        $ch = curl_init($url);
        curl_setopt_array($ch, [
            CURLOPT_RETURNTRANSFER => true,
            CURLOPT_FOLLOWLOCATION => true,
            CURLOPT_SSL_VERIFYPEER => false,
            CURLOPT_SSL_VERIFYHOST => 0,
            CURLOPT_IPRESOLVE      => CURL_IPRESOLVE_V4,
            CURLOPT_TIMEOUT        => 20,
            CURLOPT_HTTPHEADER     => $allHeaders,
        ]);
        $res  = curl_exec($ch);
        $kode = (int) curl_getinfo($ch, CURLINFO_HTTP_CODE);
        $err  = (string) curl_error($ch);
        curl_close($ch);

        if ($res !== false && $kode > 0 && $kode < 400) {
            $json = json_decode($res, true);
            if (is_array($json) && isset($json['data']) && is_array($json['data'])) {
                return $json;
            }
        }
        $errOut = $err !== '' ? $err : "HTTP $kode";
    }

    // Cadangan jika cURL CLI Windows bermasalah
    $ctx = stream_context_create([
        'http' => [
            'method'        => 'GET',
            'header'        => implode("\r\n", $allHeaders),
            'timeout'       => 20,
            'ignore_errors' => true,
        ],
        'ssl' => [
            'verify_peer'      => false,
            'verify_peer_name' => false,
        ],
    ]);
    $res = @file_get_contents($url, false, $ctx);
    if ($res !== false) {
        $json = json_decode($res, true);
        if (is_array($json) && isset($json['data']) && is_array($json['data'])) {
            return $json;
        }
    }
    return null;
}

$err = '';
$perHalaman = '&per_page=200';
$json = ambilHalaman($base . '?page=1' . $perHalaman, [], $err);
if ($json === null) {
    $perHalaman = '';
    $json = ambilHalaman($base . '?page=1', [], $err);
}
if ($json === null) {
    http_response_code(502);
    echo json_encode([
        'status'  => false,
        'message' => 'Gagal menghubungi API Jadwal: ' . $err,
    ]);
    exit;
}

$semua = $json['data'];
$total = (int) ($json['meta']['total_pages'] ?? $json['meta']['last_page'] ?? 1);
for ($p = 2; $p <= $total && $p <= 30; $p++) {
    $hal = ambilHalaman($base . '?page=' . $p . $perHalaman, [], $err);
    if ($hal === null) {
        http_response_code(502);
        echo json_encode([
            'status'  => false,
            'message' => 'Gagal mengambil halaman ' . $p . ': ' . $err,
        ]);
        exit;
    }
    $semua = array_merge($semua, $hal['data']);
}

// Sinkronkan nama_dosen dari master dosen terbaru
$dosenJson = null;
$tokenK4   = trim((string) (getenv('DOSEN_API_TOKEN') ?: ''));
if ($tokenK4 !== '') {
    $dosenJson = ambilHalaman(
        'https://api-data-dosen-trpl-kelompok-4.hostless.app/api/dosen',
        ['Authorization: Bearer ' . $tokenK4]
    );
}
if ($dosenJson === null) {
    $dosenJson = ambilHalaman('https://api.jsdwaltrpl.my.id/api/v1/dosen?page=1&per_page=200')
        ?? ambilHalaman('https://api.jsdwaltrpl.my.id/api/v1/dosen?page=1');
}

if ($dosenJson !== null) {
    $mapDosen = [];
    foreach ($dosenJson['data'] as $d) {
        $kd   = strtoupper(trim((string) ($d['kode_dosen'] ?? '')));
        $nama = trim((string) ($d['nama'] ?? $d['nama_dosen'] ?? ''));
        if ($kd !== '' && $nama !== '') {
            $mapDosen[$kd] = $nama;
        }
    }
    foreach ($semua as &$row) {
        $kd = strtoupper(trim((string) ($row['kode_dosen'] ?? '')));
        if ($kd !== '' && isset($mapDosen[$kd])) {
            $row['nama_dosen'] = $mapDosen[$kd];
        }
    }
    unset($row);
}

if ($kelas !== '') {
    $semua = array_values(array_filter($semua, function ($r) use ($kelas) {
        return strtoupper(preg_replace('/[^A-Za-z0-9]/', '', (string) ($r['nama_kelas'] ?? ''))) === $kelas;
    }));
}

echo json_encode(['status' => true, 'total' => count($semua), 'data' => $semua]);