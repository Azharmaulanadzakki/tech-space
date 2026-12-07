# TechSpace
TechSpace adalah aplikasi **Flutter LMS** untuk pembelajaran teknologi di SMK TKJ. Aplikasi ini menggabungkan course materi, pre-test/post-test, pelacakan progres, simulasi Smart Home berbasis game, AR, dan **Circuit Designer** dengan simulasi ESP32.

> Repository GitHub: [`tech-space`](https://github.com/Azharmaulanadzakki/tech-space)<br>
> Nama paket Dart tetap: `smk_tkj_lms`<br>
> Bahasa default aplikasi: **Bahasa Indonesia**. Bahasa Inggris dapat diaktifkan dari halaman **Profil**. Panel admin sengaja tetap dalam Bahasa Indonesia.

---

## Fitur

### Untuk siswa

- **Autentikasi** — masuk, daftar, dan reset password melalui Firebase Auth.
- **Profil** — edit nama dan foto profil; foto disimpan di penyimpanan aset aplikasi.
- **Course & materi** — daftar course, detail course, penampil materi teks, PDF, video, dan YouTube. Materi video punya kolom deskripsi/poin yang perlu dipelajari.
- **Pencarian** — cari course berdasarkan judul/deskripsi dan cari materi di dalam detail course.
- **Rating & ulasan** — siswa dapat memberi bintang 1–5 dan komentar pada course; rata-rata rating tampil di detail course.
- **Pre-test & post-test** — soal acak, timer opsional, pembahasan, dan perbandingan nilai pre/post.
- **Progres belajar** — bobot aktivitas yang dapat diatur admin, riwayat aktivitas, dan kartu peningkatan nilai.
- **Export nilai (guru)** — unduh rekap nilai per course atau gabungan semua course dalam format Excel (.xlsx) atau PDF melalui menu berbagi perangkat.
- **Game Smart Home (IoT)** — misi pemasangan perangkat, kabel, dan blok logika `JIKA / MAKA / LAINNYA`, lengkap dengan panggung 3D A-Frame dan mode 2D sebagai fallback.
- **Circuit Designer** — menggambar rangkaian dan mensimulasikannya langsung di perangkat:
  - tahap 1: baterai, resistor, LED, saklar, lampu;
  - tahap 2: dioda, potensiometer, kapasitor, dan simulasi waktu dengan backward Euler;
  - tahap 3: latar breadboard, papan ESP32 (3V3, GND, VIN, GPIO), dan editor program blok (`Atur pin`, `Tunggu`, `Pengulangan`, `Jika`).
  - Proyek rangkaian disimpan lokal di perangkat, sehingga tetap bisa dipakai tanpa internet.
- **AR** — penampil model 3D/marker menggunakan A-Frame dan MindAR.
- **Lokalisasi** — Bahasa Indonesia sebagai fallback, Bahasa Inggris melalui katalog terjemahan. Pilihan bahasa tersimpan di `SharedPreferences`.

### Untuk admin

- Manajemen course, materi, soal, dan test.
- Upload gambar sampul course langsung dari form course.
- Export rekap nilai per course atau seluruh course ke Excel/PDF untuk guru.
- Manajemen pengguna dan peran (`student`, `teacher`, `admin`, `superadmin`).
- Hapus pengguna permanen: akun Firebase Auth, profil, progres, attempt test, hasil game, dan ulasan dihapus melalui Supabase Edge Function `delete-user`.
- Pengaturan bobot progres dan status aktif pre-test/post-test.
- Branding aplikasi dan pengelolaan aset AR.

---

## Teknologi

| Area | Stack |
|---|---|
| UI | Flutter, Material 3, font Poppins |
| State management | `flutter_bloc`, `equatable` |
| Routing | `go_router` |
| Backend | Firebase Auth, Cloud Firestore, Firebase Storage, Firebase Hosting, Supabase Edge Functions |
| Dependency injection | `get_it` |
| Penyimpanan lokal | `shared_preferences`, `path_provider` |
| 3D / AR | WebView, A-Frame, MindAR, model-viewer |
| Export | `pdf`, `archive` (XLSX), `share_plus` |
| Lokalisasi | `flutter_localizations` + katalog internal |
| Testing | `flutter_test` |

---

## Prasyarat

- Flutter SDK dengan Dart **^3.13.5** (lihat `pubspec.yaml`).
- Android Studio / Xcode sesuai target build.
- Akun Firebase dengan project yang sudah aktif.
- Firebase CLI untuk deploy rules dan hosting.
- Supabase CLI untuk deploy Edge Function `delete-user`.
- Node.js jika ingin menjalankan skrip seed Firestore.

---

## Menjalankan proyek

```bash
git clone https://github.com/Azharmaulanadzakki/tech-space.git
cd tech-space
flutter pub get
```

Konfigurasi Firebase sudah ada di repository untuk project `smk-tkj-lms`:

- `android/app/google-services.json`
- `lib/firebase_options.dart`
- `firebase.json`
- `firestore.rules`

Jika memakai project Firebase sendiri, regenerate konfigurasi:

```bash
flutterfire configure --project=<project-id-baru> --platforms=android,web
```

Lalu jalankan aplikasi:

```bash
flutter run
```

---

## Firestore dan data awal

Aturan keamanan Firestore ada di `firestore.rules`. Deploy dengan:

```bash
firebase deploy --only firestore:rules
```

Skrip seed ada di folder `seed/` dan memakai `firebase-admin`:

```bash
cd seed
npm install
```

Letakkan file kunci layanan `serviceAccountKey.json` dari Firebase Console di folder `seed/`. File ini **sudah diabaikan oleh Git** dan jangan pernah di-commit.

Skrip yang tersedia:

| Skrip | Fungsi |
|---|---|
| `node seed.js` | Course, materi, dan data dasar |
| `node seed_tests.js` | Soal pre-test |
| `node seed_posttests.js` | Soal post-test |
| `node seed_objectives.js` | Objektif misi game |
| `node seed_media.js` | Media dan aset pendukung |
| `node seed_settings.js` | Pengaturan aplikasi |
| `node set_role.js` | Mengubah peran pengguna |
| `node delete_user.js` | Cleanup manual pengguna/Auth dari terminal |
| `node reset_content.js` | Mereset konten uji |

---

## Akses web guru/admin

Panel guru, admin, dan super admin dapat dibuka dari browser desktop:

- URL: https://smk-tkj-lms.web.app
- Login memakai akun dengan role `teacher`, `admin`, atau `superadmin`.
- URL langsung panel: https://smk-tkj-lms.web.app/#/admin

Setelah login, aplikasi otomatis membuka `AdminShell` dengan sidebar desktop. Akun siswa tetap diarahkan ke aplikasi belajar.

---

## Build dan deploy

```bash
# Android
flutter build apk --release

# Web
flutter build web

# Firebase Hosting + Firestore Rules
firebase deploy --only hosting,firestore:rules
```

Konfigurasi hosting di `firebase.json` memakai `build/web` sebagai direktori publik dengan rewrite SPA ke `index.html`.

### Edge Function hapus pengguna

Fitur hapus permanen memakai `supabase/functions/delete-user`. Atur secret service account Firebase di Supabase (jangan commit nilainya), lalu deploy:

```bash
npx supabase secrets set \
  FIREBASE_PROJECT_ID=smk-tkj-lms \
  FIREBASE_CLIENT_EMAIL=firebase-adminsdk-...@smk-tkj-lms.iam.gserviceaccount.com \
  FIREBASE_PRIVATE_KEY="-----BEGIN PRIVATE KEY-----\n...\n-----END PRIVATE KEY-----\n" \
  FIREBASE_WEB_API_KEY=... \
  --remote=<project-ref>

npx supabase functions deploy delete-user \
  --remote=<project-ref> \
  --no-verify-jwt \
  --use-api
```

Edge Function memverifikasi Firebase ID token pemanggil, memastikan role `superadmin`, lalu menghapus Auth user + data terkait memakai Admin REST API.

---

## Pengujian

```bash
flutter analyze
flutter test
```

Status terakhir: **210 test lulus** dan analyzer tidak menemukan error pada area yang diubah. Pengujian mencakup solver rangkaian, program blok ESP32, penyimpanan proyek, kalkulasi bobot progres, sinkronisasi game, export Excel/PDF, dan sakelar bahasa.

---

## Struktur direktori

```text
lib/
├── core/
│   ├── l10n/              # katalog Bahasa Inggris dan delegate lokalisasi
│   ├── router/            # GoRouter dan kontrol akses per peran
│   └── theme/             # warna, tipografi, dan tema
├── data/                  # datasource Firebase dan penyimpanan lokal
├── domain/
│   ├── circuit/           # model, solver, simulator, program ESP32
│   └── game/              # mesin simulasi Smart Home dan misi
├── injection_container.dart
└── presentation/
    ├── blocs/             # Auth, Course, Progress, Test, Game, Circuit, Language
    ├── pages/
    │   ├── admin/
    │   ├── auth/
    │   ├── landing/
    │   └── student/
    │       ├── circuit/
    │       ├── game/
    │       ├── progress/
    │       └── test/
    └── widgets/

test/                       # seluruh pengujian unit dan widget
seed/                       # skrip Node.js untuk Firestore
assets/ar/                  # A-Frame, MindAR, model-viewer
android/                    # konfigurasi Android dan ikon launcher
web/                        # ikon PWA dan manifest
```

---

## Menambah terjemahan

Teks sumber adalah kalimat Bahasa Indonesia apa adanya. Kuncinya bukan ID terpisah.

```dart
Text(context.tr('Materi'));
Text(context.tr('Soal {a} dari {b}', {'a': 1, 'b': 10}));
```

Tambahkan padanan Inggrisnya ke `lib/core/l10n/catalog_en.dart`:

```dart
'Soal {a} dari {b}': 'Question {a} of {b}',
```

Jika belum ada entri, aplikasi menampilkan teks Indonesia sebagai fallback. Untuk kalimat panjang yang lebih enak ditulis berpasangan, gunakan `context.trRaw('Teks Indonesia', 'English text')`.

---

## Catatan

- Nama repository GitHub adalah `tech-space`, hasil rename dari project `flutter_lms_app`.
- Kunci publishable/anon yang bersifat publik tidak lagi disimpan di README; gunakan konfigurasi Firebase resmi pada file yang sudah disebutkan di atas.
- Panel admin tidak diterjemahkan ke Bahasa Inggris sesuai keputusan produk.
- Build APK sengaja tidak dibuat otomatis oleh asisten; jalankan sendiri sesuai kebutuhan.

---

## Lisensi

Belum ditentukan.
