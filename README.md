<div align="center">
  <img src="public/favicon.png" alt="Kleio Logo" width="96" height="96" />
  <h1>Kleio</h1>
  <p><strong>Pemutar musik desktop Windows yang ringan, tenang, dan dilengkapi Dynamic Island.</strong></p>

  <p>
    <a href="https://github.com/Kleireez/Kleio/releases/latest/download/Kleio_0.1.0_x64-setup.exe">
      <img src="https://img.shields.io/badge/Download-Windows%20x64%20(.exe)-6E2639?style=for-the-badge&logo=windows&logoColor=white" alt="Download Kleio untuk Windows x64" />
    </a>
    <a href="https://github.com/Kleireez/Kleio/releases/latest">
      <img src="https://img.shields.io/badge/Release-v0.1.0-23131A?style=for-the-badge" alt="Versi v0.1.0" />
    </a>
  </p>
</div>

---

## Tentang Kleio

**Kleio** adalah pemutar musik desktop untuk Windows berbasis **Tauri v2 (Rust)** dan **React**. Dirancang ringan di latar belakang tanpa membawa browser Chromium terpisah, Kleio menggabungkan pustaka lokal, playlist Spotify publik & CSV (>100 lagu), pencarian Katalog Musik & YouTube, lirik tersinkronisasi, dan **Dynamic Island** yang selalu mudah dijangkau di atas layar.

---

## Unduh & Instal

1. Klik langsung [**Download Kleio v0.1.0 (`Kleio_0.1.0_x64-setup.exe`)**](https://github.com/Kleireez/Kleio/releases/latest/download/Kleio_0.1.0_x64-setup.exe) untuk Windows 10 / 11 64-bit *(atau buka halaman [**GitHub Releases**](https://github.com/Kleireez/Kleio/releases/latest))*.
2. Jalankan installer dan ikuti langkah hingga selesai. Semua komponen pendukung (`yt-dlp` dan `deno`) sudah terpaket otomatis — tidak perlu menginstal dependensi tambahan.

> **Catatan Windows SmartScreen:** Karena installer ini dirilis secara independen tanpa sertifikat code-signing komersial, Windows mungkin menampilkan peringatan *"Windows protected your PC"* saat pertama kali dijalankan. Klik **More info** lalu pilih **Run anyway**. Setelah terpasang, Kleio berjalan normal tanpa peringatan lagi.

---

## Fitur Utama

### Dynamic Island Interaktif
- **5 gaya tampilan:** Kapsul, Top Notch, Kartu Kaca, Vinyl Mini, dan Aura Glow.
- **5 gaya gelombang audio:** Batang Klasik, Cermin Simetris, Gelombang Halus, Titik Pulse, dan Pita Ganda.
- Menampilkan lirik aktif secara real-time, kontrol cepat saat diarahkan kursor, scroll roda mouse untuk volume, dan **auto-hide otomatis** saat aplikasi lain masuk mode fullscreen.
- Mendukung pengaturan **posisi (Kiri / Tengah / Kanan)**, pemilihan **multi-monitor**, dan **toggle Efek Glow**.

### Mesin Audio & Efek Suara
- **Dual-deck gapless playback** berbasis Web Audio API dengan prapemuatan track berikutnya.
- **Equalizer 5-Band** (`60 Hz`, `230 Hz`, `910 Hz`, `3.6 kHz`, `14 kHz`) dengan preset (*Flat*, *Bass Boost*, *Vokal*, *Treble*, *Malam*, *Kustom*).
- **Crossfade antar lagu** (`0–12 detik`) dan **Normalisasi Volume**.
- **Kecepatan Putar, Mode Slowed & Reverb** (`0.5x–2.0x`, toggle *Pertahankan Pitch*, serta reverb ruangan sintetis) — termasuk akses cepat lewat tombol **Efek** di layar Now Playing.
- **Sleep Timer** (`15 / 30 / 60 menit` atau *Akhir Lagu*) dengan fade-out halus.

### Pustaka, Impor & Offline
- **Impor playlist** dari tautan publik **Spotify** & **YouTube**, serta pemindaian folder musik lokal (`MP3`, `FLAC`, `M4A`, `OGG`, `WAV`).
- **Match Fixer** untuk memilih sumber audio YouTube secara manual jika pencocokan otomatis kurang pas.
- **Simpan Offline:** unduh lagu satuan dari Now Playing atau unduh satu playlist sekaligus di Pustaka untuk diputar tanpa internet.
- **Pencarian Global (`Ctrl+K`)** berbasis SQLite FTS5 untuk pustaka lokal maupun pencarian langsung YouTube.
- **Auto-Radio** di panel Antrean untuk melanjutkan lagu terkait otomatis saat antrean habis, plus **drag-and-drop** antrean & **Acak Playlist**.
- **Backup & Restore Pustaka (JSON)** untuk memindahkan playlist, lagu disukai, dan match manual ke komputer lain.

### Lirik & Tampilan
- **Lirik tersinkronisasi (LRC)** dari LRCLIB atau impor file `.lrc` lokal, dengan baris aktif yang selalu terkunci di tengah layar dan pengatur offset waktu (`±0.5s`).
- **Mode Gelap (Velvet Plum)** dan **Mode Terang (Blush Sand)** yang ikut sinkron ke Dynamic Island.

### Integrasi Windows & Discord
- **Discord Rich Presence** otomatis menampilkan judul, artis, durasi, dan sampul album di profil Discord Desktop.
- **Windows Media Controls** (flyout volume & tombol media keyboard global).
- **System Tray** untuk tetap memutar musik di latar belakang, serta tombol **Power** / **`Ctrl+Q`** untuk menutup aplikasi sepenuhnya.

---

## Pintasan Keyboard

| Pintasan | Fungsi |
| :--- | :--- |
| `Space` | Putar / Jeda |
| `Ctrl + K` | Fokus pencarian global |
| `Ctrl + Q` | Keluar aplikasi sepenuhnya |
| `Esc` | Tutup Now Playing / Antrean |
| Tombol Media Keyboard | Play/Pause, Next, Previous (global) |

---

## Teknologi

- **Desktop & Backend:** Tauri v2, Rust, SQLite (SQLx + FTS5)
- **Frontend:** React 19, TypeScript, Tailwind CSS v4, Zustand, Framer Motion
- **Audio & Media:** Web Audio API, `yt-dlp`, `deno`, LRCLIB
