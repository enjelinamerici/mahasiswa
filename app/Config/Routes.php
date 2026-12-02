<?php

use CodeIgniter\Router\RouteCollection;

/** @var RouteCollection $routes */
$routes->get('/', 'Home::index');

$routes->group('api/v1', ['namespace' => 'App\Controllers\Api'], static function ($routes) {
       $routes->post('auth/login', 'Auth::login', ['filter' => 'batasLogin']); 
           // Preflight CORS: browser mengirim OPTIONS dulu sebelum request asli
    $routes->options('(:any)', static function () {});

    // admin, operator, mahasiswa (role service TIDAK boleh membaca data lengkap)
    $routes->group('', ['filter' => 'jwt:admin,operator,mahasiswa'], static function ($routes) {
        $routes->get('mahasiswa', 'Mahasiswa::index');
        $routes->get('mahasiswa/(:segment)', 'Mahasiswa::show/$1');
        $routes->get('kelas', 'Kelas::index');
        $routes->get('kelas/(:num)/mahasiswa', 'Kelas::mahasiswa/$1');
        $routes->get('agama', 'Referensi::agama');
        $routes->get('suku', 'Referensi::suku');
        $routes->put('akun/password', 'Akun::gantiPassword');
    });

    // mahasiswa: profil milik sendiri (Portal Mahasiswa / App 2)
    $routes->group('', ['filter' => 'jwt:mahasiswa'], static function ($routes) {
        $routes->get('profil', 'Profil::saya');
        $routes->put('profil', 'Profil::ubah');
        $routes->get('ormawa/saya', 'Ormawa::saya');           // organisasi milik sendiri (dari API Ormawa)
    });

    // admin dan operator
    $routes->group('', ['filter' => 'jwt:admin,operator'], static function ($routes) {
        $routes->get('statistik', 'Statistik::index');
        $routes->get('statistik/mahasiswa', 'Statistik::mahasiswa');
        $routes->post('mahasiswa', 'Mahasiswa::create');
        $routes->put('mahasiswa/(:segment)', 'Mahasiswa::update/$1');
        $routes->patch('mahasiswa/(:segment)/kelas', 'Mahasiswa::pindahKelas/$1');
        $routes->get('ormawa/anggota', 'Ormawa::anggota');     // semua keanggotaan UKM (dari API Ormawa)
    });

    // admin saja
    $routes->group('', ['filter' => 'jwt:admin'], static function ($routes) {
        $routes->delete('mahasiswa/(:segment)', 'Mahasiswa::delete/$1');
    });

       // untuk kelompok lain: hanya data publik
    $routes->group('', ['filter' => 'jwt:service,admin'], static function ($routes) {
        $routes->get('integrasi/kelas', 'Integrasi::kelas');
        $routes->get('integrasi/mahasiswa', 'Integrasi::mahasiswa');
        $routes->get('integrasi/mahasiswa/(:segment)', 'Integrasi::show/$1');
        $routes->get('integrasi/rekap', 'Integrasi::rekap');
    });
});