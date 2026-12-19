# Aplikasi Flutter SIMS Scitech

Client **SIMS — Sistem Inventory Management Scitech** untuk inventaris dan peminjaman internal. Android memakai Supabase Auth dan fungsi PostgreSQL langsung; Flutter Web tetap memakai API Next.js. Keduanya memakai data yang sama.

Lihat [overview, screenshot terbaru, tech stack, dan app flow](../README.md), [spesifikasi desain](../DESIGN.md), serta [riwayat perubahan dan batas verifikasi](docs/ui-redesign.md).

## Menjalankan aplikasi

### Web

Jalankan API web dari root repository dengan konfigurasi `.env.local` sesuai `.env.example`:

```sh
npm ci
npm run dev
```

Kemudian dari `app_inventory`:

```sh
flutter pub get
flutter run -d chrome --web-port=5173 --no-web-resources-cdn
```

Web lokal memakai API port 3000. Web rilis memakai origin yang sama; override dengan `--dart-define=API_URL=...`.

Untuk web di `/app/`:

```sh
flutter build web --release --base-href=/app/ --no-web-resources-cdn
```

Bundling dan distribusi APK dijelaskan di [README utama](../README.md). CanvasKit dibundel lokal; Poppins dan Roboto Mono juga tersedia sebagai aset lokal.

### Android langsung ke Supabase

1. Jika proyek Supabase belum punya skema SIMS, ikuti [setup database utama](../README.md#menghubungkan-proyek-supabase). Setelah skema dasar tersedia, jalankan [`sims-android.sql`](../supabase/sims-android.sql) di **Supabase → SQL Editor**.
2. Di **Authentication → Sign In / Providers → Email**, aktifkan pendaftaran dan konfirmasi email, atur panjang OTP menjadi enam digit, serta aktifkan verifikasi kata sandi saat ini untuk ganti sandi. Pada template **Confirm signup** dan **Reset password**, tampilkan kode dengan `{{ .Token }}`. Konfigurasikan **Custom SMTP** di Supabase untuk mengirim OTP ke pengguna di luar tim proyek.
3. Dari `app_inventory`, pakai URL proyek dan **Publishable Key** (`sb_publishable_…`) saja:

   ```sh
   flutter run -d <ID_ANDROID> \
     --dart-define=SUPABASE_URL=https://YOUR-PROJECT.supabase.co \
     --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY
   ```

   Untuk APK distribusi, ganti `flutter run -d <ID_ANDROID>` dengan `flutter build apk --release`. Next.js, `API_URL`, dan secret key Supabase tidak dibutuhkan untuk Android. Akun lama memakai email dan sandi yang sama, tetapi perlu masuk lagi setelah mengganti APK.

APK dan `android.json` untuk pembaruan diterbitkan ke bucket Storage publik `sims-releases`. Bucket ini hanya untuk artefak rilis; foto barang dan bukti pengembalian tetap memakai akses terautentikasi.

## Struktur aplikasi

| Lokasi | Tanggung jawab |
|---|---|
| `lib/core/` | API client, state sesi/data, token vault, preferensi tampilan, pembaruan aplikasi |
| `lib/models.dart` | Model profil, barang, pinjaman, dan data workspace |
| `lib/production/auth/` | Masuk email/sandi, pendaftaran + OTP, pemulihan sandi |
| `lib/production/home/` | Beranda peminjam, hero stok/pinjaman, peti kategori interaktif |
| `lib/production/catalog/` | Daftar barang, detail, status stok, aktivitas rekan |
| `lib/production/request/` | Jumlah, jadwal, keperluan, ringkasan pengajuan |
| `lib/production/workspace/` | Navigasi per peran, persetujuan, serah terima, pengembalian, barang, pengadaan, pengguna, akun |
| `lib/production/stats/` | Statistik dan grafik custom dari data workspace |
| `lib/ui/` | Tema, palet, komponen, bentuk, pegas, motion, dan penanganan keyboard Android |
| `assets/brand/` | Logo Rack S · Squish (flat + glow), lockup, ikon platform, dan panduan merek; versi lama di `archive/` |
| `test/` | Regresi alur pengguna, input, media, tema/gerak, dan pembaruan |

## UI terkini: Material 3 Expressive

- **Identitas:** logo SIMS Rack S · Squish — huruf S dari tiga rak gemuk dengan ujung membulat; versi glow (gradien biru bercahaya) di ubin SIMS Night `#0B1220` untuk ikon aplikasi dan splash, versi flat di tempat lain. Navy Scitech `#0F2C59`, kanvas slate `#F5F7FB`, kontainer biru langit. Tujuh palet: Navy Scitech, Kobalt, Zamrud, Koral, Amber, Violet, Magenta.
- **Tipografi:** Poppins 400–800; Roboto Mono untuk kode/ID. ID pendek berasal dari record, bukan kode inventaris buatan.
- **Navigasi:** peminjam memakai Beranda · Katalog · Pinjaman · Akun; admin memakai Ringkasan · Barang · Pinjaman · Lainnya. Lebar ≥900 px beralih ke rail.
- **Auth:** masuk hanya email dan sandi. OTP enam digit untuk verifikasi daftar dan pemulihan sandi, bukan pilihan login. Hero interaktif menyesuaikan langkah; isian tonal, tombol tampil sibuk saat request berjalan.
- **Komponen:** `HeroCard`, `GroupCard`, `LinkGroup`/`LinkTile`, `StatusPill`, `ExpressiveTextField`, `ExpressiveSearchBar`, `ExpressiveFilterChip`, `ExpressiveButtonGroup`, dan `ExpressiveNavBar`.
- **Interaksi:** tombol morph dan memantul, feedback haptic, transisi tab, reveal judul, indikator bergelombang, ilustrasi kategori, serta semburan bentuk setelah aksi berhasil.
- **Preferensi lokal:** mode sistem/terang/gelap, palet, kontras, ukuran teks, kurangi gerak, pesan WhatsApp, dan foto/avatar per akun disimpan lewat `shared_preferences`. Token sesi memakai `flutter_secure_storage`. Warna dinamis bergantung dukungan Android 12+.

### Gerak dan aksesibilitas

`lib/ui/springs.dart` menyediakan pegas spasial untuk perpindahan/ukuran/bentuk dan pegas efek untuk warna/opasitas. `MorphBorder` menangani perubahan bentuk tombol; `PressSpring` menangani respons tekan. Preferensi **Kurangi gerak** mematikan gerak spasial tanpa mematikan aksi.

Target sentuh minimum 48 dp; status dilengkapi teks/ikon, bukan hanya warna. Form menggulir saat keyboard muncul. Android <30 memakai inset IME native saat metrik Flutter nol; metrik tidak dijumlahkan. Klaim ini bukan hasil audit aksesibilitas menyeluruh.

## Pemeriksaan

```sh
flutter test
flutter analyze --no-pub
```

`flutter test` pada 2026-11-15: **44 tes lulus**. Detail verifikasi native dan keterbatasan perangkat ada di [catatan UI](docs/ui-redesign.md). Hasil tersebut tidak membuktikan layanan produksi, pengiriman email nyata, kamera fisik, atau instalasi APK rilis sudah diuji.

Transport Android diverifikasi terhadap Supabase lokal nyata tanpa Next.js: login, rotasi sesi, pemulihan melalui OTP, inventaris, akses foto, dan transaksi stok. Pengiriman email produksi dan login dari APK terhadap proyek cloud perlu diuji setelah migrasi dan pengaturan Auth dipasang di sana.
