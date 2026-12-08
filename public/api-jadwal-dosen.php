<?php
header('Content-Type: application/json; charset=utf-8');
header('Access-Control-Allow-Origin: *');

$boleh = ['dosen', 'mata-kuliah', 'jadwal'];
$path = $_GET['path'] ?? 'dosen';
if (!in_array($path, $boleh, true)) {
    http_response_code(400);
    echo json_encode(['status' => 'error', 'message' => 'path tidak diizinkan']);
    exit;
}

$kelas       = strtoupper(preg_replace('/[^A-Za-z0-9]/', '', (string) ($_GET['kelas'] ?? '')));
$base        = 'https://api.jsdwaltrpl.my.id/api/v1/' . $path;
$berkasCache = sys_get_temp_dir() . '/k2_' . $path . '_v3.json';
$umurCache   = 300;

function ambilHalaman(string $url, int &$http): ?array
{
    $headers = ['Accept: application/json', 'User-Agent: Mozilla/5.0'];
    if (function_exists('curl_init')) {
        $ch = curl_init($url);
        curl_setopt_array($ch, [
            CURLOPT_RETURNTRANSFER => true,
            CURLOPT_FOLLOWLOCATION => true,
            CURLOPT_SSL_VERIFYPEER => false,
            CURLOPT_SSL_VERIFYHOST => 0,
            CURLOPT_IPRESOLVE      => CURL_IPRESOLVE_V4,
            CURLOPT_TIMEOUT        => 20,
            CURLOPT_HTTPHEADER     => $headers,
        ]);
        $res  = curl_exec($ch);
        $http = (int) curl_getinfo($ch, CURLINFO_HTTP_CODE);
        curl_close($ch);

        if ($res !== false && $http > 0 && $http < 400) {
            $json = json_decode($res, true);
            if (is_array($json)) {
                return $json;
            }
        }
    }

    $ctx = stream_context_create([
        'http' => [
            'method'        => 'GET',
            'header'        => implode("\r\n", $headers),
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
        if (is_array($json)) {
            $http = 200;
            return $json;
        }
    }
    return null;
}

function barisDari(array $json): array
{
    $baris = $json['data'] ?? [];
    if (isset($baris['items']) && is_array($baris['items'])) {
        $baris = $baris['items'];
    }
    return is_array($baris) ? $baris : [];
}

$semua = null;
if (is_file($berkasCache) && (time() - (int) @filemtime($berkasCache)) < $umurCache) {
    $isi = json_decode((string) @file_get_contents($berkasCache), true);
    if (is_array($isi) && !empty($isi)) {
        $semua = $isi;
    }
}

if ($semua === null) {
    $http = 0;
    $perHalaman = '&per_page=100';
    $json = ambilHalaman($base . '?page=1' . $perHalaman, $http);
    if ($json === null) {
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

if ($path === 'jadwal' && $kelas !== '') {
    $semua = array_values(array_filter($semua, function ($r) use ($kelas) {
        return strtoupper(preg_replace('/[^A-Za-z0-9]/', '', (string) ($r['nama_kelas'] ?? ''))) === $kelas;
    }));
}

echo json_encode(['status' => 'success', 'total' => count($semua), 'data' => $semua]);