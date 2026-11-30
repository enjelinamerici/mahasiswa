<?php
header('Content-Type: application/json; charset=utf-8');
header('Access-Control-Allow-Origin: *');

$ch = curl_init('https://api-data-dosen-trpl-kelompok-4.hostless.app/api/dosen');
curl_setopt_array($ch, [
    CURLOPT_RETURNTRANSFER => true,
    CURLOPT_FOLLOWLOCATION => true,
    CURLOPT_TIMEOUT        => 15,
    CURLOPT_HTTPHEADER     => ['User-Agent: Mozilla/5.0'],
]);
$res = curl_exec($ch);
$err = curl_error($ch);
curl_close($ch);

if ($res === false) {
    http_response_code(502);
    echo json_encode(['status' => false, 'message' => 'Gagal: ' . $err]);
    exit;
}
echo $res;