# SIMS — Sistem Inventory Management Scitech

Aplikasi inventaris dan peminjaman internal Scitech: staf mencari perlengkapan, mengajukan pinjaman, dan mengirim bukti pengembalian; admin mengelola stok, persetujuan, serah terima, pengguna, dan pengadaan.

**Versi aplikasi:** `1.0.0+3` · **UI terkini:** V12, Material 3 Expressive · **Dokumentasi:** 15 November 2026.

Client **Flutter** memakai Supabase/PostgreSQL yang sama: Android terhubung langsung melalui Supabase Auth dan fungsi database, sedangkan browser memakai API Next.js.

## Screenshot UI terbaru

Tangkapan **Flutter Web** dari build sumber terkini, 15 November 2026, dalam **mode gelap**: viewport ponsel 390×844 dan desktop 1440×1000. Preview memakai **fixture lokal/data contoh**, bukan data operasional dan bukan bukti koneksi ke layanan produksi. Screenshot lama di `app_inventory/docs/screenshots/ui-redesign/after-*` berasal dari iterasi sebelumnya; tidak mewakili UI V11.2.

### Peminjam · tampilan ponsel

<p>
  <img src="app_inventory/docs/screenshots/ui-redesign/current-login-mobile.png" alt="SIMS V11.2 — masuk dengan email dan kata sandi" width="250">
  <img src="app_inventory/docs/screenshots/ui-redesign/current-home-mobile.png" alt="SIMS V11.2 — Beranda peminjam" width="250">
  <img src="app_inventory/docs/screenshots/ui-redesign/current-catalog-mobile.png" alt="SIMS V11.2 — Katalog barang" width="250">
</p>

### Admin · tampilan desktop

![SIMS V11.2 — Ringkasan admin dengan navigasi rail](app_inventory/docs/screenshots/ui-redesign/current-admin-desktop.png)

## Fitur aplikasi

| Area | Kemampuan |
|---|---|
| Autentikasi | Masuk email + sandi, ingat perangkat, daftar akun dengan verifikasi OTP, pemulihan sandi melalui OTP |
| Beranda peminjam | Sapaan pengguna, stok tersedia, ringkasan pinjaman, peti kategori interaktif |
| Katalog | Pencarian, filter kategori, foto sampul, carousel foto deskripsi (maks. 8) dengan penampil layar penuh, ID pendek, jumlah tersedia, aktivitas rekan dengan data terbatas |
| Pengajuan | Pilih barang, jumlah, jadwal pinjam/kembali, keperluan, lalu lihat ringkasan pengajuan |
| Pinjaman | Status permintaan, serah terima, pengembalian dengan foto kondisi/catatan, tindak lanjut WhatsApp |
| Ringkasan admin | Antrean permintaan, persetujuan/penolakan, pemantauan pinjaman dan pengembalian |
| Pengelolaan | Barang, foto sampul dan galeri foto deskripsi, ketersediaan stok, pengadaan, pengguna, riwayat, serta statistik |
| Akun | Edit profil, avatar/foto lokal per akun, ganti sandi, tema, ukuran teks, kurangi gerak, pengaturan aplikasi |
| Pembaruan | Pemberitahuan versi, pemeriksaan APK Android, dan pembaruan browser; memerlukan artefak rilis yang benar-benar dipublikasikan |

### Desain dan interaksi

- **Merek:** logo SIMS Rack S · Squish (S tiga rak yang gemuk dengan ujung membulat) — glow di ubin SIMS Night `#0B1220` untuk ikon aplikasi/splash, flat di UI; Navy Scitech `#0F2C59`, latar slate sejuk, Poppins 400–800, Roboto Mono untuk ID.
- **Material 3 Expressive:** hero berwarna, bentuk kategori, grup baris tersambung, input tonal, indikator progres bergelombang, morph tombol, dan animasi pegas.
- **Tema:** tujuh palet, mode sistem/terang/gelap, kontras, warna dinamis Android 12+ bila didukung.
- **Adaptif:** dock pada ponsel, rail mulai lebar 900 px, daftar–detail admin pada layar lebar.
- **Feedback:** respons tekan/haptic, transisi tab, ilustrasi interaktif; animasi sukses hanya setelah operasi berhasil.
- **Keyboard:** form dapat digulir; fallback inset IME native untuk Android <30 ketika metrik Flutter nol. Preferensi kurangi gerak tetap mempertahankan fungsi kontrol.

Detail komponen dan struktur Flutter ada di [README aplikasi](app_inventory/README.md). [Spesifikasi desain](DESIGN.md), [panduan logo](app_inventory/assets/brand/kit/sims-logo-guidelines.md), dan [riwayat perubahan UI](app_inventory/docs/ui-redesign.md) tersedia terpisah.

## Tech stack

Versi berikut berasal dari manifest repository, bukan klaim versi terbaru upstream.

| Lapisan | Teknologi | Peran |
|---|---|---|
| Client | Flutter, Dart SDK `^3.11.0`, Material | UI Android/web dan lokalisasi |
| State & jaringan | `AppState`, `http` | State aplikasi dan request ke API |
| Penyimpanan perangkat | `flutter_secure_storage`, `shared_preferences` | Token sesi dan preferensi lokal |
| Media & integrasi | `image_picker`, `image`, `url_launcher`, `dynamic_color` | Foto/kompresi, WhatsApp, warna sistem |
| API | Next.js `16.4.2`, TypeScript `5.9.3`, Node.js `24.x` | Route handlers, autentikasi, aturan bisnis, akses data |
| Runtime web server | React / React DOM `19.2.5` | Dependensi Next.js; UI utama tetap Flutter |
| Data | Supabase, PostgreSQL, `@supabase/supabase-js` `2.118.0` | Penyimpanan data melalui backend |
| Email | Brevo | Pengiriman kode verifikasi/pemulihan dari server |
| Validasi | Zod `4.6.7` | Validasi input API |
| Pengujian | Flutter Test, Vitest `5.0.5`, PGlite, ESLint | Regresi client/server dan pemeriksaan sumber |

### Arsitektur

```mermaid
flowchart LR
    Android["Flutter Android"] -->|"HTTPS · publishable key + sesi pengguna"| DB
    Web["Flutter Web"] -->|"HTTPS API + sesi"| API["Next.js API"]
    API -->|"Akses data server-side"| DB["Supabase / PostgreSQL"]
    API -->|"Kode verifikasi"| Mail["Brevo Email"]
    DB -->|"OTP Android via SMTP"| Mail
    Android --> Local["Token vault + preferensi lokal"]
    Web --> Local
```

Android hanya memuat publishable key, bukan secret key. Tabel bisnis tetap tertutup untuk akses langsung; fungsi database Android memeriksa akun aktif, peran, kepemilikan, dan transisi stok. Aktivitas rekan tidak menyertakan kontak privat, catatan, atau foto kondisi.

## App flow

### Masuk dan akses per peran

```mermaid
flowchart TD
    Start["Buka SIMS / splash"] --> Session{"Sesi dapat dipulihkan?"}
    Session -->|"Ya"| Role{"Peran akun"}
    Session -->|"Tidak"| Login["Masuk: email + sandi"]
    Login -->|"Berhasil"| Role
    Login --> Register["Daftar akun"]
    Register --> Verify["Verifikasi OTP email"]
    Login --> Forgot["Lupa sandi"]
    Forgot --> Code["Verifikasi OTP pemulihan"]
    Code --> Reset["Simpan sandi baru"]
    Reset --> Login
    Role -->|"Peminjam"| Borrower["Beranda · Katalog · Pinjaman · Akun"]
    Role -->|"Admin"| Admin["Ringkasan · Barang · Pinjaman · Lainnya"]
```

OTP bukan metode masuk alternatif. Admin mengakses Statistik, Pengadaan, Pengguna, Riwayat, dan Akun melalui navigasi workspace; ponsel mengelompokkan tujuan tambahan di **Lainnya**.

### Siklus peminjaman

```mermaid
flowchart TD
    Catalog["Katalog → detail barang"] --> Form["Jumlah + jadwal + keperluan"]
    Form --> Pending["Pengajuan: pending"]
    Pending --> Decision{"Keputusan admin"}
    Decision -->|"Tolak"| Rejected["rejected"]
    Decision -->|"Setujui, stok cukup"| Approved["approved · siap diambil"]
    Approved --> Handover["Serah terima"]
    Handover --> Borrowed["borrowed"]
    Borrowed --> Return["Peminjam unggah foto + catatan kondisi"]
    Return --> Returning["returning · menunggu pemeriksaan"]
    Returning --> Check{"Pemeriksaan admin"}
    Check -->|"Perlu ditinjau"| Review["needs_review"]
    Review --> Return
    Check -->|"Konfirmasi kembali"| Returned["returned · stok dikembalikan"]
```

Stok dikurangi saat persetujuan dan dikembalikan saat admin mengonfirmasi pengembalian. Server tetap menentukan validitas transisi dan kecukupan stok. Status terlambat serta pembatalan tersedia di jalur yang diizinkan API; diagram menampilkan jalur utama.

## Menjalankan lokal

Prasyarat: Node.js 24, npm ≥10, Flutter dengan Dart sesuai `pubspec.yaml`, dan konfigurasi Supabase/Brevo.

Dari root repository:

```sh
npm ci
# Konfigurasi .env.local berdasarkan .env.example; jangan commit credential.
npm run dev
```

Ikuti [setup database](#menghubungkan-proyek-supabase) sebelum menjalankan API. Jika query statis berubah, jalankan `npm run db:prepare`, tinjau allowlist yang dihasilkan, lalu terapkan sebelum merilis API.

**Migrasi V12 (galeri foto deskripsi):** proyek yang sudah berjalan wajib menjalankan ulang seluruh `supabase/transition_setup.sql` (aman diulang). File itu menambah kolom `items.gallery_image_ids` (`jsonb`, default `[]`, maks. 8) dan allowlist query barang yang baru. Sebelum file itu dijalankan, API baru gagal saat membuat atau mengubah barang.

**Migrasi kode barang & kategori:** jalankan ulang seluruh `supabase/transition_setup.sql` (aman diulang). File itu menambah kolom opsional `items.code` (huruf besar, `^[A-Z0-9][A-Z0-9-]{0,15}$`, unik tanpa membedakan huruf besar/kecil), tabel `item_categories (name, icon)` dengan ikon dari daftar preset, serta allowlist query baru untuk `GET`/`PUT /api/categories`. Sebelum file itu dijalankan, API baru gagal saat membuat atau mengubah barang.

Dari `app_inventory`:

```sh
flutter pub get
flutter run -d chrome --web-port=5173 --no-web-resources-cdn
```

API lokal web memakai port 3000; web rilis memakai origin yang sama kecuali `API_URL` ditetapkan. Untuk Android, lihat [setup langsung ke Supabase](app_inventory/README.md#android-langsung-ke-supabase).

### Menghubungkan proyek Supabase

1. Gunakan proyek Supabase khusus SIMS. Untuk proyek baru, jalankan `supabase/bootstrap_sams.sql` lalu `supabase/transition_setup.sql` di SQL Editor. Untuk proyek SIMS yang sudah berisi data, cadangkan database dan terapkan hanya `supabase/transition_setup.sql`.
2. Untuk API **web**, isi `.env.local` di server Next.js: masukkan URL proyek dan kunci publishable/anon ke `NEXT_PUBLIC_SUPABASE_URL` dan `NEXT_PUBLIC_SUPABASE_ANON_KEY`. Masukkan secret key server (`sb_secret_...` atau legacy `service_role`) ke `SUPABASE_SERVICE_ROLE_KEY`. Buat `APP_SESSION_SECRET` dengan `openssl rand -hex 32` dan pertahankan nilainya antar-restart. Jangan kirim secret key ke Flutter.
3. Atur kunci dan pengirim Brevo yang sudah terverifikasi untuk OTP pendaftaran dan pemulihan. Tanpa Brevo, akun yang sudah dikonfirmasi tetap bisa masuk dengan sandi, tetapi email OTP tidak dikirim.
4. Jalankan `npm run check:services` untuk memeriksa skema dan konfigurasi Brevo tanpa menulis data atau mengirim email. Uji login dan satu perubahan inventaris di lingkungan yang dituju sebelum mendistribusikan APK.

**Admin pertama:** buat akun dengan email dan sandi di **Authentication → Users**, lalu konfirmasi email pemilik akun. Untuk akun baru yang belum punya profil SIMS, buat profil admin berdasarkan UUID akun tersebut:

```sql
INSERT INTO public.profiles (user_id, full_name, email, role)
SELECT id, 'Nama Admin', email, 'admin'
FROM auth.users
WHERE id = 'UUID_AKUN_ADMIN'::uuid AND email_confirmed_at IS NOT NULL
RETURNING user_id, role;
```

Perintah harus mengembalikan satu baris berperan `admin`. Gunakan hanya di proyek SIMS yang dituju.

### Supabase lokal dengan PostgreSQL

Untuk menguji database tanpa proyek cloud, siapkan [Supabase CLI dan Docker](https://supabase.com/docs/guides/local-development/cli/getting-started). Jalankan dari root repositori:

```sh
workdir="$HOME/.local/share/sims-scitech-local"
mkdir -p "$workdir"
npx --yes supabase@2.118.0 init --workdir "$workdir" --agent no
docker network create --driver bridge \
  --opt com.docker.network.bridge.host_binding_ipv4=127.0.0.1 sims-scitech-local-loopback
npx --yes supabase@2.118.0 start --workdir "$workdir" \
  --network-id sims-scitech-local-loopback \
  -x realtime,imgproxy,studio,postgres-meta,edge-runtime,logflare,vector,supavisor
```

`init` dan `docker network create` cukup sekali. Untuk database lokal baru, pasang skema:

```sh
docker exec -i supabase_db_sims-scitech-local \
  psql -U postgres -d postgres -v ON_ERROR_STOP=1 --single-transaction \
  < supabase/bootstrap_sams.sql
docker exec -i supabase_db_sims-scitech-local \
  psql -U postgres -d postgres -v ON_ERROR_STOP=1 --single-transaction \
  < supabase/transition_setup.sql
```

Ambil API URL (`http://127.0.0.1:54321`), kunci `anon`, dan kunci `service_role` lokal lewat `npx --yes supabase@2.118.0 status --workdir "$workdir" -o env`. Masukkan ke `.env.local` seperti di atas dan jalankan `npm run dev -- --hostname 127.0.0.1`. Jangan gunakan kunci development di produksi; perangkat di luar komputer ini tidak bisa mengakses layanan loopback.

Untuk membuka Studio dan membuat akun lokal lewat UI, hentikan stack dengan `npx --yes supabase@2.118.0 stop --workdir "$workdir"`, lalu jalankan perintah `start` di atas tanpa `studio` dan `postgres-meta` dalam daftar `-x`. Jangan tambahkan `--no-backup`: opsi itu menghapus data lokal. Setelah membuat akun lokal yang sudah dikonfirmasi, buat profilnya dengan SQL di atas.

### Build web satu origin

Dari `app_inventory`:

```sh
flutter build web --release --base-href=/app/ --no-web-resources-cdn
```

Kemudian dari root:

```sh
node scripts/bundle-flutter.mjs
npm run check:release
npm run build
npm run start
```

Kontak dukungan berada di `lib/backend/admin-contacts.ts`. Pengguna memilih penerima sebelum WhatsApp dibuka; membuka WhatsApp tidak berarti pesan otomatis terkirim.

## Distribusi dan pembaruan APK

Pertahankan application ID dan signing key privat yang sama sejak APK pertama didistribusikan. Salin `app_inventory/android/key.properties.example` menjadi `key.properties` secara lokal dan konfigurasi keystore. Jangan commit keduanya. Build rilis menolak debug signing; APK bertanda tangan debug tidak dapat diperbarui memakai signer rilis yang berbeda.

Setiap pembaruan memerlukan build number lebih tinggi. Contoh untuk rilis berikutnya:

    node scripts/set-app-version.mjs 1.0.1+4

Build APK bertanda tangan dari `app_inventory`, setelah [migrasi dan Auth Supabase Android](app_inventory/README.md#android-langsung-ke-supabase) siap:

    flutter build apk --release --dart-define=SUPABASE_URL=https://YOUR-PROJECT.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY

Dari root repository, siapkan distribusi memakai `aapt` dan `lib/apksigner.jar` dari Android build-tools:

    node scripts/prepare-android-release.mjs app_inventory/build/app/outputs/flutter-apk/app-release.apk /path/to/aapt /path/to/lib/apksigner.jar

Unggah APK dan `android.json` dari `public/releases` ke root bucket Supabase Storage publik `sims-releases`. Jika APK lama masih memakai Next.js untuk pembaruan, publikasikan artefak yang sama ke API lama agar pengguna bisa menerima APK baru. Artefak rilis tidak masuk Git.

Aplikasi menampilkan pemberitahuan versi dan menu **Akun > Pembaruan aplikasi**. APK diunduh ke cache privat; origin HTTPS, ukuran, SHA-256, package ID, version code lebih tinggi, dan sertifikat signing diperiksa sebelum membuka installer sistem Android. Pengguna tetap memberi izin instalasi dan mengonfirmasi pemasangan. Aplikasi tidak melewati keamanan Android atau menghapus aplikasi lama. Pembaruan browser memuat ulang aplikasi tanpa menghapus penyimpanan akun.

## Verifikasi dan batas rilis

Verifikasi pada 15 November 2026: **`flutter test` — 44 tes lulus**; **`npm test` — 70 tes lulus** (PGlite, termasuk galeri), `npm run typecheck` dan `npm run lint` bersih. Hasil ini bukan pengujian end-to-end terhadap Supabase/Brevo produksi.

Perintah pemeriksaan tambahan berikut tersedia; bukan klaim bahwa semuanya dijalankan ulang pada pembaruan dokumentasi ini:

```sh
npm test
npm run typecheck
npm run lint
npm run check:services
cd app_inventory
flutter analyze --no-pub
flutter test
```

Catatan UI mencatat pengujian APK debug di Redroid Android 8.1, termasuk keyboard native. Perangkat fisik, kamera, warna dinamis, dan instalasi APK rilis tetap memerlukan pemeriksaan sesuai lingkungan distribusi.

Push repository **tidak** men-deploy web, memasang migrasi Supabase, atau menerbitkan APK. Distribusi memerlukan signing key yang konsisten serta APK dan metadata yang diunggah ke bucket rilis. ENV, keystore, artefak APK, dan build lokal tidak boleh masuk Git.
