/* =====================================================================
 * INTEGRASI API KELOMPOK LAIN (Portal Mahasiswa)
 *
 * Jadwal kuliah (beserta mata kuliah & dosen pengampu) dan organisasi
 * BUKAN milik API Mahasiswa, melainkan milik API kelompok lain.
 *
 * mode 'simulasi' : memakai data contoh di bawah (ditandai jelas di layar)
 * mode 'live'     : memanggil API kelompok lain (isi url, dan token jika perlu)
 *
 * Ganti ke 'live' hanya jika API mereka sudah bisa diakses dari aplikasi
 * dan mengizinkan CORS. Fungsi normalisasi di bawah menerima beberapa
 * kemungkinan nama field, jadi format JSON mereka tidak harus sama persis.
 * ===================================================================== */

const INTEGRASI = {
  jadwal: {
    mode: 'live',
    nama: 'API Jadwal Kelompok 2',
    // Lewat perantara PHP (public/api-jadwal-dosen.php?path=jadwal): GET /api/v1/jadwal milik Kelompok 2,
    // semua halaman, disaring per kelas (&kelas=TRPL 5B). Rapikan lewat normalisasiJadwalK2().
    url: '/api-jadwal-dosen.php?path=jadwal',
    token: '',
  },
  ormawa: {
    mode: 'live',
    nama: 'API Ormawa Kelompok 1',
    // Lewat Web API kami sendiri: GET /api/v1/ormawa/saya (lihat app/Controllers/Api/Ormawa.php).
    // Akun API Ormawa disimpan di server (.env), browser hanya memakai token portal.
    url: '/api/v1/ormawa/saya',
    token: '',
  },
  matkul: {
    mode: 'live',
    nama: 'API Mata Kuliah Kelompok 3',
    // Lewat perantara PHP (public/api-matkul.php) karena API aslinya tidak mengizinkan CORS
    url: '/api-matkul.php',
    token: '',
  },
  pengampu: {
    mode: 'live',
    nama: 'API Jadwal Kelompok 2',
    // Lewat perantara PHP (public/api-jadwal.php): ambil semua halaman /pengampu, disaring per kelas
    url: '/api-jadwal.php',
    token: '',
  },
  dosen: {
    mode: 'live',
    nama: 'API Dosen Kelompok 4',
    // Lewat perantara PHP (public/api-dosen.php) karena API aslinya tidak mengizinkan CORS
    url: '/api-dosen.php',
    token: '',
  },
  dosenK2: {
    mode: 'live',
    nama: 'API Jadwal Kelompok 2 (daftar dosen)',
    // Lewat perantara PHP (public/api-jadwal-dosen.php): GET /api/v1/dosen milik Kelompok 2 (34 dosen)
    url: '/api-jadwal-dosen.php',
    token: '',
  },
  matkulK2: {
    mode: 'live',
    nama: 'API Jadwal Kelompok 2 (mata kuliah)',
    // Perantara yang sama dengan daftar dosen, dengan ?path=mata-kuliah (GET /api/v1/mata-kuliah milik Kelompok 2)
    url: '/api-jadwal-dosen.php?path=mata-kuliah',
    token: '',
  },
  jadwalK2: {
    mode: 'live',
    nama: 'API Jadwal Kelompok 2 (jadwal kelas)',
    // Perantara yang sama, dengan ?path=jadwal (GET /api/v1/jadwal milik Kelompok 2, semua halaman).
    // Dipakai untuk menghitung SKS dari jumlah_slot; kelas ditambahkan otomatis (&kelas=TRPL 5B).
    url: '/api-jadwal-dosen.php?path=jadwal',
    token: '',
  },
};


const HARI = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat'];

// ---------- Pemanggil API kelompok lain ----------
async function ambilEksternal(cfg, query) {
  const qs = new URLSearchParams(query).toString();
  const url = qs ? cfg.url + (cfg.url.includes('?') ? '&' : '?') + qs : cfg.url;
  const res = await fetch(url, { headers: cfg.token ? { Authorization: 'Bearer ' + cfg.token } : {} });
  if (!res.ok) throw new Error(cfg.nama + ' menjawab HTTP ' + res.status);
  const json = await res.json();
  const isi = json.data !== undefined ? json.data : json;
  return Array.isArray(isi) ? isi : (isi.items || isi.data || []);
}

const pilih = (o, ...kunci) => {
  for (const k of kunci) if (o[k] !== undefined && o[k] !== null && o[k] !== '') return o[k];
  return '';
};

function normalisasiSesi(o) {
  const mk = typeof o.mata_kuliah === 'object' && o.mata_kuliah ? o.mata_kuliah : {};
  const ds = typeof o.dosen === 'object' && o.dosen ? o.dosen : {};
  return {
    hari: String(pilih(o, 'hari', 'day')),
    mulai: String(pilih(o, 'jam_mulai', 'mulai', 'jamMulai', 'start')).slice(0, 5),
    selesai: String(pilih(o, 'jam_selesai', 'selesai', 'jamSelesai', 'end')).slice(0, 5),
    kode: String(pilih(o, 'kode_matkul', 'kode_mk', 'id_matkul') || pilih(mk, 'kode', 'kode_matkul', 'id')),
    matkul: String(pilih(o, 'nama_matkul', 'matkul', 'nama_mk') || pilih(mk, 'nama', 'nama_matkul') || (typeof o.mata_kuliah === 'string' ? o.mata_kuliah : '')),
    sks: Number(pilih(o, 'sks') || pilih(mk, 'sks')) || 0,
    dosen: String(pilih(o, 'nama_dosen', 'dosen_pengampu') || pilih(ds, 'nama', 'nama_dosen') || (typeof o.dosen === 'string' ? o.dosen : '')),
    ruang: String(pilih(o, 'ruang', 'nama_ruang', 'kode_ruang')),
  };
}

function normalisasiOrganisasi(o) {
  return {
    organisasi: String(pilih(o, 'nama_organisasi', 'organisasi', 'nama_ormawa', 'nama_ukm', 'ukm', 'nama')),
    jabatan: String(pilih(o, 'jabatan', 'posisi', 'divisi', 'role') || 'Anggota')
      + (o.divisi && o.jabatan ? ' – ' + o.divisi : ''),
    periode: String(pilih(o, 'periode', 'tahun', 'angkatan') || (o.tanggal_bergabung ? 'Sejak ' + String(o.tanggal_bergabung).slice(0, 10) : '')),
  };
}

// ---------- Data simulasi (contoh, BUKAN data asli) ----------
const MATKUL_SIMULASI = {
  1: [['TRPL101', 'Algoritma dan Pemrograman', 3], ['TRPL102', 'Matematika Diskrit', 2], ['TRPL103', 'Pengantar Teknologi Informasi', 2], ['TRPL104', 'Bahasa Inggris I', 2], ['TRPL105', 'Basis Data Dasar', 3], ['TRPL106', 'Desain Web', 3]],
  3: [['TRPL301', 'Pemrograman Berorientasi Objek', 3], ['TRPL302', 'Struktur Data', 3], ['TRPL303', 'Sistem Operasi', 2], ['TRPL304', 'Analisis dan Desain Sistem', 3], ['TRPL305', 'Statistika', 2], ['TRPL306', 'Pemrograman Web Lanjut', 3]],
  5: [['PLMKB502', 'Manajemen Database Client Server', 3], ['TRPL502', 'Interaksi Manusia dan Komputer', 3], ['TRPL503', 'Rekayasa Perangkat Lunak', 3], ['TRPL504', 'Pemrograman Mobile', 3], ['TRPL505', 'Keamanan Perangkat Lunak', 2], ['TRPL506', 'Metodologi Penelitian', 2]],
  7: [['TRPL701', 'Proyek Perangkat Lunak', 4], ['TRPL702', 'Manajemen Proyek TI', 2], ['TRPL703', 'Kecerdasan Buatan Terapan', 3], ['TRPL704', 'Pengujian Perangkat Lunak', 3], ['TRPL705', 'Etika Profesi', 2]],
};
const DOSEN_SIMULASI = ['Rina Hutapea, M.Kom', 'Andi Saragih, M.T.', 'Maya Lubis, M.Kom', 'Joko Purba, M.Kom', 'Dewi Sinaga, M.Pd', 'Fajar Nasution, M.Kom'];
const SLOT = [['08:00', '10:30'], ['10:40', '12:20'], ['13:30', '15:10']];
const RUANG = ['Lab Komputer 1', 'Lab Komputer 2', 'R. TRPL 3.1', 'R. TRPL 3.2'];

function semesterDariKelas(kelas) {
  const m = String(kelas || '').match(/(\d)/);
  return m ? Number(m[1]) : null;
}

function jadwalSimulasi(kelas) {
  const sem = semesterDariKelas(kelas);
  const daftar = MATKUL_SIMULASI[sem] || MATKUL_SIMULASI[5];
  const geser = String(kelas || '').charCodeAt(String(kelas || '').length - 1) || 0; // A/B/C... beda urutan
  return daftar.map(([kode, matkul, sks], i) => {
    // sebar ke 5 hari; kelas berbeda (A/B/C...) mendapat urutan hari berbeda
    const slot = SLOT[(Math.floor(i / HARI.length) + geser) % SLOT.length];
    return {
      hari: HARI[(i + geser) % HARI.length],
      mulai: slot[0], selesai: slot[1],
      kode, matkul, sks,
      dosen: DOSEN_SIMULASI[(i + geser) % DOSEN_SIMULASI.length],
      ruang: RUANG[(i + geser) % RUANG.length],
    };
  });
}

function organisasiSimulasi(nim) {
  const n = Number(String(nim).slice(-2)) || 0;
  const pilihan = [
    { organisasi: 'HIMA TRPL', jabatan: 'Anggota Divisi Kominfo', periode: '2026/2027' },
    { organisasi: 'UKM Paduan Suara', jabatan: 'Anggota', periode: '2026/2027' },
    { organisasi: 'UKM Robotika', jabatan: 'Sekretaris', periode: '2026/2027' },
  ];
  return n % 3 === 0 ? [] : pilihan.slice(0, (n % 2) + 1);
}

// ---------- Jadwal dari API Jadwal Kelompok 2 ----------
// Format K2 (/jadwal): hari, jam_mulai "14:45:00", jam_selesai, nama_matkul, nama_dosen, kode_ruang,
// jumlah_slot, status_jadwal. Diubah ke format yang dipakai portal (lihat normalisasiSesi).
//   - Hanya sesi berstatus "aktif".
//   - SKS = total jumlah_slot matkul itu di kelas ini (sama dengan tab Mata Kuliah), bukan slot per sesi.
//   - kode dikosongkan kalau K2 belum punya kode_matkul (id_matkul bukan kode, jadi tidak dipakai).
//   - Diurutkan menurut hari lalu jam mulai.
function normalisasiJadwalK2(rows) {
  const aktif = rows.filter((r) => String(pilih(r, 'status_jadwal', 'status') || 'aktif').toLowerCase() === 'aktif');
  const sksPerMatkul = hitungSksDariJadwal(aktif);
  const urutHari = (r) => Number(r.urutan_hari) || (HARI.indexOf(r.hari) + 1) || 99;
  return aktif
    .slice()
    .sort((a, b) => urutHari(a) - urutHari(b) || String(a.jam_mulai).localeCompare(String(b.jam_mulai)))
    .map((r) => {
      const nama = String(pilih(r, 'nama_matkul', 'matkul')).trim();
      return {
        hari: String(pilih(r, 'hari')),
        mulai: String(pilih(r, 'jam_mulai')).slice(0, 5),
        selesai: String(pilih(r, 'jam_selesai')).slice(0, 5),
        kode: String(pilih(r, 'kode_matkul')),
        matkul: nama,
        sks: sksPerMatkul.get(kunciMatkul(nama)) || Number(pilih(r, 'jumlah_slot')) || 0,
        dosen: rapikanNama(pilih(r, 'nama_dosen', 'dosen')),
        ruang: String(pilih(r, 'kode_ruang', 'ruang', 'nama_ruang')),
      };
    });
}

// Samakan jadwal dengan tab Mata Kuliah. Waktu dan ruang tetap dari API Jadwal K2, tetapi kode, SKS,
// dan dosen diambil dari hasil ambilMatkul() (K3 + roster + API Dosen K4 + SKS K2), jadi kedua tab
// selalu menampilkan data yang sama. Dosen dari jadwal K2 hanya dipakai kalau kelasnya tidak punya
// roster (kelas di luar semester 5) atau matkul itu tidak ada di hasil Mata Kuliah.
// Kalau API Mata Kuliah / Dosen gagal, jadwal tetap tampil apa adanya dari K2.
async function samakanDenganMatkul(hasil, kelas) {
  const semester = semesterDariKelas(kelas);
  if (!kelas || !semester) return hasil;

  let mkHasil;
  try {
    mkHasil = await ambilMatkul(semester, kelas);
  } catch (e) {
    console.warn('Jadwal tampil dari API Jadwal K2 saja; data mata kuliah/dosen tidak bisa digabung:', e.message);
    return hasil;
  }

  const peta = new Map(mkHasil.data.map((mk) => [kunciMatkul(mk.nama), mk]));
  const diganti = new Set();
  const tanpaPasangan = new Set();
  hasil.data.forEach((s) => {
    const mk = peta.get(kunciMatkul(s.matkul));
    if (!mk) { tanpaPasangan.add(s.matkul); return; }
    if (mk.kode) s.kode = String(mk.kode);
    if (mk.sks > 0) s.sks = mk.sks;
    if (mk.sumberDosen && !dosenKosong(mk.dosen)) {
      // roster menang, sama seperti di tab Mata Kuliah
      if (!dosenKosong(s.dosen) && kunciNama(s.dosen) !== kunciNama(mk.dosen)) {
        diganti.add(s.matkul + ': "' + s.dosen + '" -> "' + mk.dosen + '"');
      }
      s.dosen = mk.dosen;
      s.kodeDosen = mk.kodeDosen;
      s.sumberDosen = mk.sumberDosen;
    } else if (dosenKosong(s.dosen) && !dosenKosong(mk.dosen)) {
      s.dosen = mk.dosen;
    }
  });
  if (diganti.size) console.info('Dosen dari jadwal K2 diganti sesuai roster (sama dengan tab Mata Kuliah):', [...diganti]);
  if (tanpaPasangan.size) console.info('Matkul di jadwal K2 yang tidak ada di hasil Mata Kuliah:', [...tanpaPasangan]);

  // Label: API Jadwal K2 dulu, lalu API lain yang dipakai tab Mata Kuliah
  hasil.nama = [...new Set(['API Jadwal Kelompok 2', ...String(mkHasil.nama).split(' + ')])].join(' + ');
  return hasil;
}

// ---------- Fungsi yang dipakai portal ----------
async function ambilJadwal(kelas) {
  const cfg = INTEGRASI.jadwal;
  if (cfg.mode === 'live' && cfg.url) {
    const rows = await ambilEksternal(cfg, { kelas });
    return samakanDenganMatkul({ sumber: 'live', nama: cfg.nama, data: normalisasiJadwalK2(rows) }, kelas);
  }
  return { sumber: 'simulasi', nama: cfg.nama, data: jadwalSimulasi(kelas) };
}

async function ambilOrganisasi(nim) {
  const cfg = INTEGRASI.ormawa;
  if (cfg.mode === 'live' && cfg.url) {
    // NIM diambil server dari token, jadi tidak perlu dikirim lewat URL
    const rows = await ambilEksternal({ ...cfg, token: localStorage.getItem('portal_token') || '' }, {});
    return { sumber: 'live', nama: cfg.nama, data: rows.map(normalisasiOrganisasi) };
  }
  return { sumber: 'simulasi', nama: cfg.nama, data: organisasiSimulasi(nim) };
}

// ---------- Integrasi API Dosen Kelompok 4 ----------
function normalisasiDosen(o) {
  return {
    id: String(pilih(o, 'id_dosen', 'id')),
    kode: String(pilih(o, 'kode_dosen', 'kode')),
    nama: String(pilih(o, 'nama', 'nama_dosen')).trim(),
  };
}

async function ambilDosen() {
  const cfg = INTEGRASI.dosen;
  try {
    const rows = await ambilEksternal(cfg, {});
    return { sumber: 'live', nama: cfg.nama, data: rows.map(normalisasiDosen) };
  } catch (e) {
    return { sumber: 'error', nama: cfg.nama, data: [], pesan: e.message };
  }
}

// ---------- Alat bantu nama ----------
const kunciNama = (t) => String(t || '').toLowerCase().replace(/[^a-z0-9]/g, '');
const kataNama = (t) => String(t || '').toLowerCase().split(/[^a-z0-9]+/).filter(Boolean);

// Anggap kosong: '', '-', '–', 'null', 'undefined', 'n/a'. Supaya "-" dari API tidak dianggap nama dosen.
const dosenKosong = (t) => {
  const k = kunciNama(t);
  return !k || ['null', 'undefined', 'na', 'nan'].includes(k);
};

// Dianggap punya gelar kalau ada koma/titik. "Yulia" polos = tanpa gelar.
const adaGelar = (n) => /[,.]/.test(String(n || ''));

// "Miftahul Jannah,S.T., M.Kom" -> "Miftahul Jannah, S.T., M.Kom" (hanya merapikan spasi, isi tidak diubah)
const rapikanNama = (n) => String(n || '').replace(/\s*,\s*/g, ', ').replace(/\s+/g, ' ').trim();

// Semua kata kunci harus ada sebagai KATA utuh di nama (bukan potongan huruf).
const namaCocok = (nama, kunci) => {
  const kata = kataNama(nama);
  return kunci.every((k) => kata.includes(k));
};

/* =====================================================================
 * ROSTER SEMESTER 5
 * Sumber: PDF "Jadwal Kuliah Semester A TA 2026/2027 TRPL" (Medan, 27 Agustus 2026, Revisi I).
 *
 * Pasangan matkul -> dosen ditulis pakai KODE DOSEN DI PDF (MFJ, CTU, GUN, ...),
 * supaya gampang dicocokkan mata-ke-mata dengan PDF. Nama dosen yang tampil di portal
 * TIDAK ditulis di sini, tapi diambil live dari API (lihat selesaikanKodeRoster).
 *
 * Roster SELALU menang: kalau API Mata Kuliah (K3) mengirim nama dosen sendiri, diganti
 * dengan yang sesuai roster.
 *
 *            PGK  RPL  AM   PAM  IMK  DM   MBDCS PMBDCS
 *   TRPL 5A  MFJ  CTU  GUN  GUN  AHN  PWP  DNS   DNS
 *   TRPL 5B  MFJ  CTU  ISL  ISL  VDT  LIA  DNS   DNS
 *   TRPL 5C  MFJ  CTU  GUN  GUN  VDT  STI  DAT   DAT
 *   TRPL 5D  MFJ  CTU  GUN  GUN  AHN  PWP  DAT   DAT
 *   TRPL 5E  MFJ  CTU  GUN  GUN  AHN  PWP  DAT   DAT
 *
 * Catatan transkripsi: di 5E hari Selasa tertulis "CUT" untuk Rekayasa Perangkat Lunak,
 * dianggap salah ketik CTU (hari Jumat 5E tertulis CTU). Cocokkan dengan PDF asli.
 * ===================================================================== */
const MATKUL_SEM5 = [
  'Praktik Grafika Komputer',                    // PGK
  'Rekayasa Perangkat Lunak',                    // RPL
  'Aplikasi Mobile',                             // AM
  'Praktik Aplikasi Mobile',                     // PAM
  'Interaksi Manusia dan Komputer',              // IMK
  'Data Mining',                                 // DM
  'Manajemen Basis Data Client Server',          // MBDCS
  'Praktik Manajemen Basis Data Client Server',  // PMBDCS
];

const bikinKelasRoster = (...kode) => {
  if (kode.length !== MATKUL_SEM5.length) {
    console.error('Roster salah: harus ' + MATKUL_SEM5.length + ' kode per kelas, ini ' + kode.length);
  }
  return Object.fromEntries(MATKUL_SEM5.map((m, i) => [m, [kode[i]].filter(Boolean)]));
};

const DOSEN_RESMI = {
  'TRPL 5A': bikinKelasRoster('MFJ', 'CTU', 'GUN', 'GUN', 'AHN', 'PWP', 'DNS', 'DNS'),
  'TRPL 5B': bikinKelasRoster('MFJ', 'CTU', 'ISL', 'ISL', 'VDT', 'LIA', 'DNS', 'DNS'),
  'TRPL 5C': bikinKelasRoster('MFJ', 'CTU', 'GUN', 'GUN', 'VDT', 'STI', 'DAT', 'DAT'),
  'TRPL 5D': bikinKelasRoster('MFJ', 'CTU', 'GUN', 'GUN', 'AHN', 'PWP', 'DAT', 'DAT'),
  'TRPL 5E': bikinKelasRoster('MFJ', 'CTU', 'GUN', 'GUN', 'AHN', 'PWP', 'DAT', 'DAT'),
};

// Kode PDF -> cara mengenali orangnya di API.
//   kodeApi : kode di API Dosen K4 / API Jadwal K2 (tebakan awal; dikoreksi otomatis kalau salah orang)
//   kunci   : kata yang WAJIB ada di nama hasil API. Ini pengaman: kalau kodeApi ternyata
//             menunjuk orang lain, hasilnya ditolak dan dicari lewat nama.
//   namaPdf : nama di PDF. HANYA pembanding di cekDosenResmi(), tidak pernah ditampilkan di portal.
//             Nama di portal 100% dari API.
const KODE_ROSTER = {
  MFJ: { kodeApi: 'D016', kunci: ['miftahul'],        namaPdf: 'Miftahul Jannah, S.Kom., M.Kom.' },
  CTU: { kodeApi: '',     kunci: ['utari'],           namaPdf: 'Cut Try Utari, S.T., M.Kom.' },
  GUN: { kodeApi: 'D010', kunci: ['gunawan'],         namaPdf: 'Dr. Ir. Gunawan, S.T., M.Kom.' },
  ISL: { kodeApi: 'D014', kunci: ['ismael'],          namaPdf: 'Ismael, S.Kom., M.Kom.' },
  VDT: { kodeApi: 'D022', kunci: ['tasril'],          namaPdf: 'Virdya Tasril, S.Kom., M.Kom.' },
  AHN: { kodeApi: 'D004', kunci: ['arif', 'nababan'], namaPdf: 'Arif Hamied Nababan, S.Kom., M.T.I.' },
  PWP: { kodeApi: 'D018', kunci: ['purwa'],           namaPdf: 'Purwa Hasan Putra, S.Kom., M.Kom.' },
  DNS: { kodeApi: 'D007', kunci: ['sanjaya'],         namaPdf: 'Donny Sanjaya, S.Kom., M.Kom.' },
  DAT: { kodeApi: 'D026', kunci: ['devanta'],         namaPdf: 'Devanta Abraham Tarigan, S.Kom.' },
  STI: { kodeApi: 'D019', kunci: ['prayudani'],       namaPdf: 'Santi Prayudani, S.Kom., M.Kom.' },
  // LIA tidak ada di legenda yang ditranskripsi. ASUMSI: LIA = Yulia Agustina Dalimunthe (D024 di API Jadwal K2).
  // Cocokkan dengan legenda PDF asli. Kalau salah, cukup ganti baris ini.
  LIA: { kodeApi: 'D024', kunci: ['yulia'],           namaPdf: 'Yulia Agustina Dalimunthe, S.Si., M.Kom' },
};

const cariKelasResmi = (kelas) => {
  const e = Object.entries(DOSEN_RESMI).find(([k]) => kunciNama(k) === kunciNama(kelas));
  return e ? e[1] : null;
};

// ---------- Integrasi API Jadwal Kelompok 2 (pengampu per kelas) ----------
async function ambilPengampu(kelas) {
  const cfg = INTEGRASI.pengampu;
  try {
    const rows = await ambilEksternal(cfg, { kelas });
    return { sumber: 'live', nama: cfg.nama, data: rows };
  } catch (e) {
    return { sumber: 'error', nama: cfg.nama, data: [], pesan: e.message };
  }
}

const kelasSaatIni = () => (typeof cache !== 'undefined' && cache.profil ? cache.profil.kelas : '');

// Kumpulan (kode, nama) dosen dari API Jadwal K2, dipakai sebagai sumber live kedua.
// Urutan: (a) daftar semua dosen K2 lewat /api-jadwal-dosen.php; (b) kalau itu gagal/kosong,
// baris pengampu kelas ini dari /api-jadwal.php. Dipanggil paling banyak sekali per pemuatan tabel.
function bikinAmbilK2(kelas) {
  let janji = null;
  return () => {
    if (!janji) {
      janji = (async () => {
        const unik = new Map();
        const tambah = (kode, nama) => {
          const k = String(kode || '').toUpperCase();
          const n = String(nama || '').trim();
          if (k && n && !unik.has(k)) unik.set(k, n);
        };
        try {
          const rows = await ambilEksternal(INTEGRASI.dosenK2, {});
          rows.forEach((r) => tambah(pilih(r, 'kode_dosen', 'kode'), pilih(r, 'nama_dosen', 'nama')));
        } catch (e) {
          console.warn('Daftar dosen API Jadwal K2 gagal:', e.message);
        }
        if (!unik.size && kelas) {
          const pg = await ambilPengampu(kelas);
          if (pg.sumber === 'live') pg.data.forEach((r) => tambah(r.kode_dosen, r.nama_dosen));
          else console.warn('Pengampu API Jadwal K2 juga gagal:', pg.pesan);
        }
        return [...unik].map(([kode, nama]) => ({ kode, nama }));
      })();
    }
    return janji;
  };
}

// Ubah kode PDF (cth. 'LIA') menjadi nama dosen live. Urutan sumber:
//   1. API Dosen K4      (diterima kalau orangnya cocok DAN namanya punya gelar)
//   2. API Jadwal K2     (sama: cocok dan punya gelar)
//   3. Kalau orangnya ada di K4 tapi tanpa gelar: nama dari K4 apa adanya (tetap live).
//   4. Kalau tidak ada di mana pun: ditandai "belum ada di API", TIDAK ditulis dari PDF/ingatan.
// Return { kode, nama, sumber } atau null kalau kodenya tidak dikenal.
async function selesaikanKodeRoster(kode, dosenK4, ambilK2) {
  const info = KODE_ROSTER[kode];
  if (!info) {
    console.error('Kode roster tidak ada di KODE_ROSTER:', kode);
    return null;
  }
  const hint = String(info.kodeApi || '').toUpperCase();

  // 1) API Dosen Kelompok 4
  let k4 = null;
  const byHint = hint ? dosenK4.find((d) => d.kode.toUpperCase() === hint) : null;
  if (byHint && namaCocok(byHint.nama, info.kunci)) {
    k4 = byHint;
  } else {
    if (byHint) {
      console.warn('Kode ' + hint + ' di API Dosen adalah "' + byHint.nama + '", bukan ' + kode + '. Dicari lewat nama.');
    }
    const hits = dosenK4.filter((d) => namaCocok(d.nama, info.kunci));
    if (hits.length === 1) k4 = hits[0];
    else if (hits.length > 1) {
      console.warn('Roster ' + kode + ' cocok dengan lebih dari satu dosen di API Dosen, perjelas kunci:', hits.map((x) => x.nama));
    }
  }
  if (k4 && adaGelar(k4.nama)) {
    return { kode, nama: rapikanNama(k4.nama), sumber: 'API Dosen K4' };
  }

  // 2) API Jadwal Kelompok 2 (live juga)
  const k2 = await ambilK2();
  const byHint2 = hint ? k2.find((d) => d.kode === hint && namaCocok(d.nama, info.kunci)) : null;
  const r2 = byHint2 || k2.find((d) => namaCocok(d.nama, info.kunci) && adaGelar(d.nama));
  if (r2 && adaGelar(r2.nama)) {
    return { kode, nama: rapikanNama(r2.nama), sumber: 'API Jadwal K2' };
  }

  // 3) Ada di K4 tapi tanpa gelar: tetap pakai nama dari K4 (live)
  if (k4) {
    console.warn(kode + ': nama di API Dosen tanpa gelar ("' + k4.nama + '"), dan tidak ada versi lengkapnya di API Jadwal K2.');
    return { kode, nama: rapikanNama(k4.nama), sumber: 'API Dosen K4 (tanpa gelar)' };
  }

  // 4) Tidak ada di API mana pun
  console.error(kode + ' (' + info.namaPdf + ') TIDAK ADA di API Dosen K4 maupun API Jadwal K2. Minta salah satu kelompok menambahkannya.');
  return { kode, nama: kode + ' (belum ada di API Dosen)', sumber: 'BELUM ADA DI API' };
}

// Alat cek manual: buka Console (F12) di portal, ketik  cekDosenResmi()
// Tabel 1: isi API Dosen K4.
// Tabel 2: tiap kode roster -> nama di portal, sumbernya, dan kecocokan dengan nama di PDF.
//          Perhatikan baris "BELUM ADA DI API" dan "EJAAN NAMA BEDA". Semua nama di portal 100% dari API.
// Lalu: cocokkan daftar matkul K3 semester 5 dengan roster.
async function cekDosenResmi() {
  const dr = await ambilDosen();
  const dosenK4 = dr.sumber === 'live' ? dr.data : [];
  if (dr.sumber === 'live') {
    console.log('Isi API Dosen K4 (' + dr.data.length + ' dosen):');
    console.table(dr.data);
  } else {
    console.error('API Dosen K4 gagal:', dr.pesan);
  }

  const ambilK2 = bikinAmbilK2(kelasSaatIni());
  const kodeDipakai = [...new Set(Object.values(DOSEN_RESMI).flatMap((t) => Object.values(t).flat()))];
  const bagianNama = (n) => kunciNama(String(n).split(',')[0]);
  const baris = [];
  for (const kode of kodeDipakai) {
    const info = KODE_ROSTER[kode];
    const h = await selesaikanKodeRoster(kode, dosenK4, ambilK2);
    let cocok = '-';
    if (h && info) {
      if (kunciNama(h.nama) === kunciNama(info.namaPdf)) cocok = 'persis';
      else if (bagianNama(h.nama) === bagianNama(info.namaPdf)) cocok = 'nama sama, gelar beda';
      else cocok = 'EJAAN NAMA BEDA';
    }
    baris.push({
      kode_roster: kode,
      nama_di_portal: h ? h.nama : '>>> TIDAK KETEMU <<<',
      sumber: h ? h.sumber : '-',
      nama_di_PDF: info ? info.namaPdf : '?',
      cocok_dgn_PDF: cocok,
    });
  }
  console.table(baris);

  try {
    const res = await fetch(INTEGRASI.matkul.url + '?semester=5');
    const json = await res.json();
    const namaK3 = (json.data || []).map((m) => m.nama_matkul);
    const namaRoster = Object.keys(Object.values(DOSEN_RESMI)[0]);
    const sama = (a, b) => kunciNama(a) === kunciNama(b);
    console.log('Matkul K3 sem 5 yang TIDAK ada di roster:', namaK3.filter((n) => !namaRoster.some((m) => sama(m, n))));
    console.log('Matkul roster yang TIDAK ada di K3 sem 5:', namaRoster.filter((m) => !namaK3.some((n) => sama(m, n))));
  } catch (e) {
    console.warn('Tidak bisa membandingkan daftar matkul K3:', e.message);
  }
}

// ---------- Mengisi dosen pengampu ----------
// Kelas yang ada di DOSEN_RESMI (sem 5): pasangan dari roster, nama dari API (live).
// Kelas lain: pasangan dari API Jadwal Kelompok 2 apa adanya.
async function lengkapiDosenMatkul(hasil, kelas) {
  if (!kelas) return hasil;
  const roster = cariKelasResmi(kelas);
  if (roster) return isiDosenDariRoster(hasil, roster, kelas);
  return isiDosenDariApiJadwal(hasil, kelas);
}

async function isiDosenDariRoster(hasil, tabelKelas, kelas) {
  const dr = await ambilDosen();
  if (dr.sumber !== 'live') {
    console.warn('API Dosen K4 gagal (' + dr.pesan + '). Nama diambil dari API Jadwal K2.');
  }
  const dosenK4 = dr.sumber === 'live' ? dr.data : [];
  const ambilK2 = bikinAmbilK2(kelas);
  const tabel = new Map(Object.entries(tabelKelas).map(([m, kode]) => [kunciNama(m), kode]));

  const cache = new Map(); // kode roster -> janji hasil, supaya tiap kode hanya dicari sekali
  const cari = (kode) => {
    if (!cache.has(kode)) cache.set(kode, selesaikanKodeRoster(kode, dosenK4, ambilK2));
    return cache.get(kode);
  };

  const dipakai = new Set();
  for (const mk of hasil.data) {
    const daftarKode = tabel.get(kunciNama(mk.nama));
    if (!daftarKode) {
      console.warn('Matkul ini tidak ada di roster (nama tidak cocok?):', JSON.stringify(mk.nama));
      continue;
    }
    const ketemu = (await Promise.all(daftarKode.map(cari))).filter(Boolean);
    if (!ketemu.length) {
      console.warn('Dosen roster tidak bisa ditentukan untuk:', mk.nama, daftarKode);
      continue;
    }
    const nama = ketemu.map((h) => h.nama).join(', ');
    if (!dosenKosong(mk.dosen) && kunciNama(mk.dosen) !== kunciNama(nama)) {
      console.info('Dosen dari API Mata Kuliah diganti sesuai roster:', mk.nama, '"' + mk.dosen + '" -> "' + nama + '"');
    }
    mk.dosen = nama;                                     // roster selalu menang
    mk.kodeDosen = daftarKode.join(', ');                // kode PDF, cth. "MFJ"
    mk.sumberDosen = ketemu.map((h) => h.sumber).join(', ');
    ketemu.forEach((h) => dipakai.add(h.sumber));
  }

  // Label singkat; K2 hanya disebut kalau memang ada nama yang diambil dari sana
  const bagian = ['API Mata Kuliah Kelompok 3'];
  if ([...dipakai].some((x) => x.startsWith('API Dosen K4'))) bagian.push('API Dosen Kelompok 4');
  if (dipakai.has('API Jadwal K2')) bagian.push('API Jadwal Kelompok 2');
  const label = bagian.join(' + ');
  hasil.nama = label;
  return hasil;
}

// Kelas non-roster. Pasangan matkul-dosen dari API Jadwal K2 (/pengampu), dicocokkan lewat NAMA matkul.
// Nama dosen disamakan dengan API Dosen K4 lewat kode dosen (cth. D013); kalau kodenya tidak ada
// di API Dosen, dipakai nama dari API Jadwal. Kalau API Mata Kuliah sudah mengirim dosen sendiri,
// itu yang dipakai. Kalau salah satu API gagal, tabel matkul tetap tampil tanpa dosen.
async function isiDosenDariApiJadwal(hasil, kelas) {
  const [pg, d] = await Promise.all([ambilPengampu(kelas), ambilDosen()]);
  if (pg.sumber !== 'live') {
    console.warn('Dosen matkul tidak bisa diisi:', pg.pesan);
    return hasil;
  }

  const namaDosen = new Map();
  if (d.sumber === 'live') {
    d.data.forEach((x) => { if (x.kode) namaDosen.set(x.kode.toUpperCase(), x.nama); });
  }

  const peta = new Map(); // kunci nama matkul -> daftar nama dosen
  pg.data.forEach((r) => {
    const kunci = kunciNama(r.nama_matkul);
    const nama = rapikanNama(namaDosen.get(String(r.kode_dosen || '').toUpperCase()) || String(r.nama_dosen || '').trim());
    if (!kunci || !nama) return;
    const daftar = peta.get(kunci) || [];
    if (!daftar.includes(nama)) daftar.push(nama);
    peta.set(kunci, daftar);
  });

  const tanpaDosen = [];
  hasil.data.forEach((mk) => {
    if (!dosenKosong(mk.dosen)) return;
    const daftar = peta.get(kunciNama(mk.nama));
    if (daftar && daftar.length) mk.dosen = daftar.join(', ');
    else tanpaDosen.push(mk.nama);
  });
  if (tanpaDosen.length) console.info('Matkul yang namanya tidak cocok di API Jadwal:', tanpaDosen);
  return hasil;
}

// ---------- SKS dari API Jadwal Kelompok 2 ----------
// K3 tidak mengirim SKS, jadi SKS diambil dari K2 dengan dua tingkat:
//   1. /mata-kuliah K2, kalau suatu saat ada field sks (dicocokkan lewat KODE matkul, lalu NAMA).
//   2. Cadangan: dihitung dari /jadwal K2 untuk kelas mahasiswa = jumlah "jumlah_slot" semua sesi
//      matkul itu (1 slot = 50 menit = 1 SKS). Saat ini /mata-kuliah K2 belum punya field sks,
//      jadi tingkat 2 yang terpakai.
// Nama dinormalkan: "Praktikum" = "Praktik", "Database" = "Basis Data".
const kunciMatkul = (t) => kunciNama(t).replace(/praktikum/g, 'praktik').replace(/database/g, 'basisdata');

function normalisasiMatkulK2(o) {
  const angka = (v) => (v !== undefined && v !== null && v !== '' && !isNaN(Number(v)) ? Number(v) : null);
  let sks = angka(pilih(o, 'sks', 'jumlah_sks', 'sks_total', 'total_sks'));
  if (sks === null) {
    // kalau K2 memisahkan teori & praktik, jumlahkan
    const teori = angka(pilih(o, 'sks_teori', 'teori'));
    const praktik = angka(pilih(o, 'sks_praktik', 'sks_praktikum', 'praktik', 'praktikum'));
    if (teori !== null || praktik !== null) sks = (teori || 0) + (praktik || 0);
  }
  return {
    kode: String(pilih(o, 'kode_matkul', 'kode_mk', 'kode')),
    nama: String(pilih(o, 'nama_matkul', 'nama_mk', 'nama')),
    semester: angka(pilih(o, 'semester', 'semester_kuliah')),
    sks,
  };
}

async function ambilMatkulK2() {
  const rows = await ambilEksternal(INTEGRASI.matkulK2, {});
  return rows.map(normalisasiMatkulK2);
}

// Cari baris K2 untuk satu matkul K3. Return { baris, via } atau null.
function cocokkanMatkulK2(mk, daftarK2) {
  const adaSks = (r) => r.sks !== null;
  const prioritas = (hit) => hit.find((r) => adaSks(r) && Number(r.semester) === Number(mk.semester)) || hit.find(adaSks) || null;

  if (mk.kode) {
    const hit = prioritas(daftarK2.filter((r) => r.kode && kunciNama(r.kode) === kunciNama(mk.kode)));
    if (hit) return { baris: hit, via: 'kode' };
  }
  const hit = prioritas(daftarK2.filter((r) => kunciMatkul(r.nama) === kunciMatkul(mk.nama)));
  return hit ? { baris: hit, via: 'nama' } : null;
}

// Semua sesi kuliah satu kelas dari API Jadwal K2 (disaring di sisi PHP: &kelas=TRPL 5B).
async function ambilJadwalKelasK2(kelas) {
  if (!kelas) throw new Error('kelas mahasiswa belum diketahui');
  return ambilEksternal(INTEGRASI.jadwalK2, { kelas });
}

// Jumlahkan jumlah_slot per matkul. Matkul yang jadwalnya terpecah jadi dua sesi dijumlahkan
// (cth. 1 slot + 1 slot = 2). Sesi yang statusnya bukan "aktif" dilewati.
// Return Map: kunciMatkul(nama) -> total slot.
function hitungSksDariJadwal(rows) {
  const peta = new Map();
  rows.forEach((r) => {
    const status = String(pilih(r, 'status_jadwal', 'status') || 'aktif').toLowerCase();
    if (status !== 'aktif') return;
    const kunci = kunciMatkul(pilih(r, 'nama_matkul', 'matkul'));
    const slot = Number(pilih(r, 'jumlah_slot', 'slot'));
    if (!kunci || !(slot > 0)) return;
    peta.set(kunci, (peta.get(kunci) || 0) + slot);
  });
  return peta;
}

// Mengisi mk.sks dari K2. Tingkat 1: field sks di /mata-kuliah K2 (menang kalau ada).
// Tingkat 2: jumlah slot jadwal kelas ini, hanya untuk matkul yang masih belum punya SKS.
// Kalau tidak ketemu, SKS dibiarkan apa adanya (portal menampilkan "-").
async function isiSksDariK2(hasil, kelas) {
  const punyaSks = (mk) => mk.sks > 0;

  // Tingkat 1: /mata-kuliah K2
  try {
    const daftarK2 = await ambilMatkulK2();
    hasil.data.forEach((mk) => {
      const h = cocokkanMatkulK2(mk, daftarK2);
      if (h) { mk.sks = h.baris.sks; mk.sumberSks = 'API Jadwal K2 (mata kuliah)'; }
    });
  } catch (e) {
    console.warn('SKS tidak bisa diambil dari API Jadwal K2 /mata-kuliah:', e.message);
  }

  // Tingkat 2: jumlah slot di jadwal kelas
  const belum = hasil.data.filter((mk) => !punyaSks(mk));
  if (belum.length && kelas) {
    try {
      const peta = hitungSksDariJadwal(await ambilJadwalKelasK2(kelas));
      belum.forEach((mk) => {
        const slot = peta.get(kunciMatkul(mk.nama));
        if (slot > 0) { mk.sks = slot; mk.sumberSks = 'API Jadwal K2 (jumlah slot jadwal)'; }
      });
    } catch (e) {
      console.warn('SKS tidak bisa dihitung dari jadwal K2:', e.message);
    }
  }

  const tidakKetemu = hasil.data.filter((mk) => !punyaSks(mk)).map((mk) => mk.nama);
  if (tidakKetemu.length) console.warn('SKS tidak ketemu di API Jadwal K2 untuk:', tidakKetemu, '(jalankan cekSksMatkul() di Console)');
  if (hasil.data.some((mk) => mk.sumberSks) && !String(hasil.nama).includes('API Jadwal Kelompok 2')) {
    hasil.nama += ' + API Jadwal Kelompok 2';
  }
  return hasil;
}

// Alat cek manual: buka Console (F12) di portal, ketik  cekSksMatkul()
// Menampilkan: (1) apakah /mata-kuliah K2 punya field sks, (2) sesi jadwal kelas ini dari K2,
// (3) per matkul K3 semester 5: SKS dari /mata-kuliah K2 dan SKS hasil hitung slot jadwal.
// Bandingkan kolom terakhir dengan kurikulum; kalau ada yang beda, SKS resmi harus ditambahkan di K2.
async function cekSksMatkul() {
  let daftarK2 = [];
  try {
    const mentah = await ambilEksternal(INTEGRASI.matkulK2, {});
    console.log('Nama field mentah di API Jadwal K2 /mata-kuliah:', mentah[0] ? Object.keys(mentah[0]) : '(kosong)');
    console.log('Contoh satu baris mentah:', mentah[0]);
    daftarK2 = mentah.map(normalisasiMatkulK2);
    console.log(daftarK2.some((r) => r.sks !== null)
      ? '/mata-kuliah K2 SUDAH punya SKS (dipakai sebagai sumber utama).'
      : '/mata-kuliah K2 BELUM punya SKS, SKS dihitung dari jumlah_slot jadwal.');
  } catch (e) {
    console.error('API Jadwal K2 /mata-kuliah gagal:', e.message);
  }

  const kelas = kelasSaatIni();
  let petaSlot = new Map();
  try {
    const jadwal = await ambilJadwalKelasK2(kelas);
    petaSlot = hitungSksDariJadwal(jadwal);
    console.log('Jadwal K2 kelas "' + kelas + '": ' + jadwal.length + ' sesi');
    console.table(jadwal.map((r) => ({
      matkul: r.nama_matkul, hari: r.hari,
      mulai: String(r.jam_mulai || '').slice(0, 5), selesai: String(r.jam_selesai || '').slice(0, 5),
      slot: r.jumlah_slot, status: r.status_jadwal,
    })));
  } catch (e) {
    console.error('Jadwal kelas dari API Jadwal K2 gagal:', e.message);
  }

  try {
    const res = await fetch(INTEGRASI.matkul.url + '?semester=5');
    const json = await res.json();
    const baris = (json.data || []).map((m) => {
      const mk = { kode: m.kode_matkul, nama: m.nama_matkul, semester: m.semester };
      const h = cocokkanMatkulK2(mk, daftarK2);
      const slot = petaSlot.get(kunciMatkul(mk.nama));
      return {
        matkul_K3: mk.nama,
        sks_dari_mata_kuliah_K2: h ? h.baris.sks : '-',
        sks_dari_slot_jadwal: slot || '>>> TIDAK KETEMU <<<',
      };
    });
    console.table(baris);
  } catch (e) {
    console.warn('Tidak bisa membandingkan dengan matkul K3:', e.message);
  }
}

// ---------- Integrasi API Mata Kuliah Kelompok 3 ----------
// kelas dipakai untuk mencari dosen pengampu; kalau tidak diberikan, diambil dari profil
// yang sudah dimuat portal (cache.profil di portal.js).
async function ambilMatkul(semester = null, kelas = (typeof cache !== 'undefined' && cache.profil ? cache.profil.kelas : '')) {
  const cfg = INTEGRASI.matkul;

  if (cfg.mode !== 'live' || !cfg.url) {
    throw new Error('API Mata Kuliah belum dikonfigurasi');
  }

  // cfg.url = '/api-matkul.php' (perantara PHP), bukan alamat rf.gd langsung
  const url = semester ? `${cfg.url}?semester=${semester}` : cfg.url;

  const response = await fetch(url);
  if (!response.ok) {
    throw new Error('API Mata Kuliah HTTP ' + response.status);
  }

  const hasil = await response.json();
  if (hasil.status !== true) {
    throw new Error('Data Mata Kuliah gagal diambil');
  }

  const daftar = (hasil.data || []).map((mk) => ({
      id: mk.id,
      kode: mk.kode_matkul,
      nama: mk.nama_matkul,
      semester: mk.semester,
      tahunAkademik: mk.tahun_akademik,
      sks: mk.sks != null && mk.sks !== '' ? Number(mk.sks) : null,
      kodeDosen: String(pilih(mk, 'kode_dosen', 'id_dosen')),
      dosen: String(pilih(mk, 'nama_dosen', 'dosen_pengampu', 'dosen')),
  }));

  const lengkap = await lengkapiDosenMatkul({ sumber: 'live', nama: cfg.nama, data: daftar }, kelas);
  return isiSksDariK2(lengkap, kelas);
}