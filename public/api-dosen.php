<?php
header('Content-Type: application/json; charset=utf-8');
header('Access-Control-Allow-Origin: *');
header('Cache-Control: no-store, no-cache, must-revalidate, max-age=0');
header('Pragma: no-cache');

function fetchJsonUrl(string $url, array $headers = []): ?array
{
    $allHeaders = array_merge(['User-Agent: Mozilla/5.0', 'Accept: application/json'], $headers);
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
        curl_close($ch);

        if ($res !== false && $kode > 0 && $kode < 400) {
            $json = json_decode($res, true);
            if (is_array($json) && isset($json['data']) && is_array($json['data'])) {
                return $json;
            }
        }
    }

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

$daftarDosen = [];
$sumber      = '';

$tokenK4 = trim((string) (getenv('DOSEN_API_TOKEN') ?: ''));
if ($tokenK4 !== '') {
    $resK4 = fetchJsonUrl(
        'https://api-data-dosen-trpl-kelompok-4.hostless.app/api/dosen',
        ['Authorization: Bearer ' . $tokenK4]
    );
    if ($resK4 !== null) {
        $daftarDosen = $resK4['data'];
        $sumber      = 'kelompok-4';
    }
}

if (empty($daftarDosen)) {
    $baseK2     = 'https://api.jsdwaltrpl.my.id/api/v1/dosen';
    $perHalaman = '&per_page=200';
    $resK2      = fetchJsonUrl($baseK2 . '?page=1' . $perHalaman);
    if ($resK2 === null) {
        $perHalaman = '';
        $resK2      = fetchJsonUrl($baseK2 . '?page=1');
    }
    if ($resK2 === null) {
        http_response_code(502);
        echo json_encode(['status' => false, 'message' => 'Gagal menghubungi API Dosen']);
        exit;
    }

    $daftarDosen = $resK2['data'];
    $totalHal    = (int) ($resK2['meta']['total_pages'] ?? $resK2['meta']['last_page'] ?? 1);
    for ($p = 2; $p <= $totalHal && $p <= 15; $p++) {
        $hal = fetchJsonUrl($baseK2 . '?page=' . $p . $perHalaman);
        if ($hal !== null) {
            $daftarDosen = array_merge($daftarDosen, $hal['data']);
        }
    }
    $sumber = 'api-jadwal-dosen';
}

$byKode = [];
$hasil  = [];
foreach ($daftarDosen as $d) {
    $nama = trim((string) ($d['nama'] ?? $d['nama_dosen'] ?? ''));
    $kode = strtoupper(trim((string) ($d['kode_dosen'] ?? '')));
    if ($nama === '') {
        continue;
    }
    $d['nama']       = $nama;
    $d['nama_dosen'] = $nama;
    $hasil[]         = $d;
    if ($kode !== '') {
        $byKode[$kode] = $d;
    }
}

$aliasInisial = [
    'ACY' => 'D001', 'AYN' => 'D001',
    'ADR' => 'D002', 'APA' => 'D003', 'AHN' => 'D004', 'ARD' => 'D005',
    'CTU' => 'D006', 'DNS' => 'D007', 'ARL' => 'D008', 'BBN' => 'D009',
    'GNW' => 'D010', 'GAH' => 'D011', 'HAA' => 'D012', 'ISL' => 'D013',
    'ISM' => 'D014', 'ISK' => 'D015', 'MFJ' => 'D016', 'RSL' => 'D017',
    'PHP' => 'D018', 'SNP' => 'D019', 'SHF' => 'D020', 'SNS' => 'D021',
    'VDT' => 'D022', 'WDS' => 'D023', 'YAD' => 'D024', 'YYL' => 'D025',
    'DAT' => 'D026', 'LIA' => 'D027', 'AFH' => 'D028', 'ARI' => 'D029',
    'DKS' => 'D030', 'RVL' => 'D031', 'YKM' => 'D032',
];

foreach ($aliasInisial as $inisial => $kodeD) {
    if (isset($byKode[$kodeD])) {
        $salinan = $byKode[$kodeD];
        $salinan['kode_dosen'] = $inisial;
        $hasil[] = $salinan;
    }
}

echo json_encode([
    'status' => true,
    'source' => $sumber,
    'total'  => count($hasil),
    'data'   => $hasil,
]);