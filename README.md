# 📍 Absensi Karyawan — Aplikasi Web Absensi Berbasis Lokasi & Selfie

![HTML5](https://img.shields.io/badge/HTML5-E34F26?logo=html5&logoColor=white)
![Tailwind CSS](https://img.shields.io/badge/Tailwind_CSS-06B6D4?logo=tailwindcss&logoColor=white)
![JavaScript](https://img.shields.io/badge/Vanilla_JS-F7DF1E?logo=javascript&logoColor=black)
![Supabase](https://img.shields.io/badge/Supabase-3ECF8E?logo=supabase&logoColor=white)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-4169E1?logo=postgresql&logoColor=white)
![GitHub Pages](https://img.shields.io/badge/Hosted_on-GitHub_Pages-181717?logo=github)

Aplikasi web absensi karyawan yang **mobile-first** dan dapat dihosting **gratis di GitHub Pages**. Karyawan mencatat kehadiran dari browser HP dengan **validasi radius lokasi (geofencing)** dan **selfie langsung dari kamera**. Admin memantau kehadiran, mengelola jadwal, menyetujui izin/cuti, dan mencetak laporan resmi. Seluruh backend berjalan di **Supabase** (Auth, PostgreSQL, Storage) tanpa server sendiri.

> 🇬🇧 **In short:** a mobile-first employee attendance web app (static frontend + Supabase) featuring GPS geofencing with the Haversine formula, camera-only selfie capture, role-based access with Row Level Security, per-position work schedules, business-trip locations, national-holiday calendar, leave management, and printable A4 reports.

🔗 **Demo:** https://mfarhansdq.github.io/absensi_karyawan/

---

## ✨ Fitur Utama

### 👤 Sisi Karyawan
- **Absen masuk & pulang** dengan waktu yang dihitung di **server** (zona Asia/Jakarta), sehingga tidak bisa dimanipulasi dari perangkat.
- **Geofencing (Rumus Haversine):** jarak ke kantor dihitung real-time dari GPS. Tombol absen terkunci otomatis bila di luar radius, lengkap dengan petunjuk langkah berikutnya dan indikator akurasi GPS.
- **Selfie wajib dari kamera depan** (`getUserMedia`), tanpa opsi upload galeri. Foto dikompres di sisi klien dengan Canvas API sebelum diunggah.
- **Hitung keterlambatan otomatis** (dalam menit) berdasarkan jadwal jabatan dan toleransi. Mencegah absen ganda dan absen pulang sebelum masuk.
- **Jadwal sesuai jabatan**, kartu "Jam Kerja Hari Ini" dengan bilah progres, serta penanda hari libur.
- **Kehadiran bulanan:** filter bulan/tahun, ringkasan Hadir/Izin/Cuti, rincian per hari dengan foto selfie dan tautan peta, serta tombol cetak laporan.
- **Pengajuan izin & cuti** dengan bukti pendukung (opsional), riwayat, dan status persetujuan.
- **Profil lengkap:** foto, nomor HP, email, alamat, tempat/tanggal lahir, jenis kelamin, nomor pegawai, dan ubah password.
- **Notifikasi penugasan dinas** di beranda (aktif maupun yang akan datang).

### 🛠️ Sisi Admin
- **Dashboard ringkasan:** Sudah Hadir, Terlambat, Izin/Cuti, dan daftar nama yang **belum absen** (memperhitungkan hari kerja jabatan dan hari libur).
- **Monitoring log absensi:** filter cepat (hari ini, kemarin, 7 hari, bulan ini) dan rentang tanggal, pencarian nama, detail selfie + titik koordinat di Google Maps, serta **ekspor CSV**.
- **Persetujuan izin & cuti** dengan lencana jumlah pengajuan yang menunggu.
- **Manajemen karyawan:** ubah data profil dan jabatan karyawan.
- **Jadwal kerja per jabatan:** jam masuk/pulang, toleransi, dan hari kerja. Daftar jabatan dapat ditambah, diganti nama, dan dihapus langsung dari UI.
- **Penugasan dinas:** beri lokasi tambahan berbatas waktu ke satu atau banyak karyawan. Koordinat dapat ditempel dari Google Maps, dengan pratinjau peta dan (opsional) peta interaktif via Google Maps API.
- **Kalender hari libur nasional & cuti bersama** (terisi awal untuk 2027 sesuai SKB 3 Menteri). Absen otomatis ditutup pada tanggal libur.
- **Laporan cetak resmi** (A4 landscape) dengan kop surat, logo, judul, dan penandatangan yang **dapat diedit langsung oleh admin** dari UI.
- **Pengaturan kantor dinamis:** titik koordinat, radius, dan jam default tanpa mengubah kode.

---

## 🔐 Keamanan & Arsitektur

- **Row Level Security (RLS)** pada semua tabel: karyawan hanya melihat datanya sendiri, admin mengakses seluruh data.
- **Logika kritis di database**, bukan di browser: fungsi `SECURITY DEFINER` (`clock_in`, `clock_out`, `allowed_location`) memvalidasi radius, hari kerja, hari libur, absen ganda, dan menghitung keterlambatan.
- **Trigger pengaman profil:** karyawan tidak dapat mengubah `role`, `email` (langsung), atau `jabatan` setelah dipilih. Hanya admin yang bisa.
- **Snapshot jadwal per absensi:** jam kerja, toleransi, dan lokasi tersimpan pada setiap catatan, sehingga laporan lama tidak berubah saat jadwal diperbarui.
- **Integritas data:** foreign key dengan `ON UPDATE CASCADE` untuk ganti nama jabatan, indeks unik untuk mencegah pengajuan izin ganda, dan penghapusan jabatan yang masih dipakai ditolak.
- Frontend hanya memakai **anon/publishable key** (aman dipublikasikan karena data dilindungi RLS).

```
Browser (HTML + Tailwind + Vanilla JS, GitHub Pages)
        │  supabase-js
        ▼
Supabase ── Auth (email/password)
         ├─ PostgreSQL (RLS, trigger, RPC function)
         └─ Storage (selfie, bukti, logo, foto profil)
```

## 🧰 Teknologi
| Lapisan | Teknologi |
|---|---|
| Frontend | HTML5, Tailwind CSS (CDN), Vanilla JavaScript (ES6+) |
| Backend | Supabase: Auth, PostgreSQL, Storage |
| API browser | Geolocation, MediaDevices (kamera), Canvas, Print |
| Hosting | GitHub Pages (statis, gratis) |

## 🗄️ Skema Database
`profiles` · `attendances` · `leaves` · `office_settings` · `job_schedules` · `positions` · `dinas_assignments` · `holidays` · `report_settings`

## 📁 Struktur Proyek
```
├── index.html        # Login & registrasi (pilih jabatan)
├── user.html         # Dashboard karyawan (Beranda, Kehadiran, Izin, Profil)
├── admin.html        # Dashboard admin (Ringkasan, Absensi, Pengajuan, Karyawan, Atur)
├── jadwal.html       # Jam kerja jabatan, penugasan dinas, hari libur
├── laporan.html      # Laporan cetak resmi (kop dapat diedit admin)
├── js/common.js      # Konfigurasi Supabase & helper (Haversine, kamera, guard role)
├── css/style.css     # Tema tambahan
└── supabase/         # Skrip SQL (skema + migrasi)
```

## 🚀 Menjalankan Sendiri

1. **Buat project Supabase**, lalu jalankan skrip di folder `supabase/` pada SQL Editor **secara berurutan**:
   `schema.sql` → `migrasi_profil.sql` → `migrasi_laporan.sql` → `migrasi_jadwal_dinas.sql` → `migrasi_jabatan.sql` → `migrasi_libur.sql`
2. Isi `SUPABASE_URL` dan `SUPABASE_ANON_KEY` di bagian atas `js/common.js` (**jangan** pernah memakai kunci `service_role`).
3. Daftar akun lewat aplikasi, lalu jadikan admin:
   ```sql
   update public.profiles set role = 'admin' where email = 'email-anda@contoh.com';
   ```
4. Unggah ke repository GitHub, aktifkan **Settings → Pages → Deploy from branch**, dan isi **Site URL** di Supabase (Authentication → URL Configuration).
5. *(Opsional)* Isi `GMAPS_KEY` di `jadwal.html` untuk peta interaktif pada penugasan dinas.

> Kamera dan GPS hanya berfungsi lewat **HTTPS** (otomatis pada GitHub Pages).

## 🖼️ Tangkapan Layar
<!-- Tambahkan gambar di folder docs/screenshots lalu hapus tanda komentar -->
<!--
| Beranda Karyawan | Kehadiran | Dashboard Admin | Laporan Cetak |
|---|---|---|---|
| ![](docs/screenshots/beranda.png) | ![](docs/screenshots/kehadiran.png) | ![](docs/screenshots/admin.png) | ![](docs/screenshots/laporan.png) |
-->

## 🗺️ Pengembangan Selanjutnya
- Notifikasi push / WhatsApp / email saat penugasan dinas atau persetujuan izin.
- Pembatalan pengajuan izin oleh karyawan dan kuota cuti tahunan.
- Bucket foto privat dengan signed URL.
- Ekspor laporan ke `.xlsx` dan grafik statistik kehadiran.
- Impor daftar libur nasional sekaligus.

## 📄 Lisensi
Dibuat untuk keperluan pembelajaran dan portofolio. Silakan sesuaikan lisensi sesuai kebutuhan Anda.
