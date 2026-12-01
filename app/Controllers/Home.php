<?php

namespace App\Controllers;

class Home extends BaseController
{
    // Halaman utama = satu pintu login untuk Web Admin dan Portal Mahasiswa
    public function index(): string
    {
        return view('masuk');
    }
}
