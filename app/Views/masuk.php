<!DOCTYPE html>
<html lang="id">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Masuk — Sistem Informasi Mahasiswa TRPL</title>
  <link rel="preconnect" href="https://fonts.googleapis.com">
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
  <link href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@400;500;600;700&display=swap" rel="stylesheet">
  <link rel="stylesheet" href="/portal/portal.css">
</head>
<body class="login-body">
  <div class="login-kartu">
    <div class="logo-ikon">SI</div>
    <h1>Sistem Informasi Mahasiswa</h1>
    <p class="sub">Teknologi Rekayasa Perangkat Lunak</p>
    <form id="formLogin" novalidate>
      <div class="group">
        <label class="lbl" for="username">NIM / Username</label>
        <input class="input" id="username" placeholder="Mahasiswa: NIM · Admin: username" autocomplete="username" required>
      </div>
      <div class="group">
        <label class="lbl" for="password">Password</label>
        <input class="input" id="password" type="password" placeholder="••••••••" autocomplete="current-password" required>
      </div>
      <button class="btn btn-utama" id="btnMasuk" type="submit">Masuk</button>
    </form>
    <div id="pesanLogin"></div>
    <p class="login-catatan">Mahasiswa: login pertama memakai NIM dan tanggal lahir (DDMMYYYY), contoh lahir 15 Mei 2005 → <b>15052005</b>.</p>
  </div>
  <script>
    // Satu pintu masuk: setelah login, pengguna diarahkan sesuai role.
    //   admin / operator -> Web Admin (/web/mahasiswa.html)
    //   mahasiswa        -> Portal Mahasiswa (/portal/index.html)
    //   service          -> ditolak (akun khusus API kelompok lain)
    const TUJUAN = {
      admin: '/web/mahasiswa.html',
      operator: '/web/mahasiswa.html',
      mahasiswa: '/portal/index.html',
    };

    // Sudah login sebelumnya? langsung lanjutkan.
    if (localStorage.getItem('token')) location.replace(TUJUAN.admin);
    else if (localStorage.getItem('portal_token')) location.replace(TUJUAN.mahasiswa);

    // Pesan dari aplikasi (misalnya sesi berakhir)
    const pesanAwal = new URLSearchParams(location.search).get('pesan');
    if (pesanAwal) document.getElementById('pesanLogin').textContent = pesanAwal;

    document.getElementById('formLogin').addEventListener('submit', async (e) => {
      e.preventDefault();
      const pesan = document.getElementById('pesanLogin');
      const btn = document.getElementById('btnMasuk');
      const username = document.getElementById('username').value.trim();
      const password = document.getElementById('password').value;
      if (!username || !password) { pesan.textContent = 'Username/NIM dan password wajib diisi.'; return; }

      btn.disabled = true; btn.textContent = 'Memeriksa...'; pesan.textContent = '';
      try {
        const res = await fetch('/api/v1/auth/login', {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({ username, password }),
        });
        const json = await res.json().catch(() => ({}));

        if (res.ok && json.data && json.data.token) {
          const role = json.data.role;
          if (role === 'admin' || role === 'operator') {
            localStorage.setItem('token', json.data.token);
            location.replace(TUJUAN[role]);
            return;
          }
          if (role === 'mahasiswa') {
            localStorage.setItem('portal_token', json.data.token);
            localStorage.setItem('portal_password_awal', json.data.password_awal ? '1' : '0');
            location.replace(TUJUAN.mahasiswa);
            return;
          }
          pesan.textContent = 'Akun ini khusus untuk akses API kelompok lain, tidak bisa dipakai di sini.';
        } else if (res.status === 429) {
          pesan.textContent = json.message || 'Terlalu banyak percobaan. Coba lagi sebentar lagi.';
        } else {
          pesan.textContent = json.message || 'Username/NIM atau password salah.';
        }
      } catch (err) {
        pesan.textContent = 'Tidak dapat terhubung ke server.';
      }
      btn.disabled = false; btn.textContent = 'Masuk';
    });
  </script>
</body>
</html>
