# Sahabat Cilik — Buku Cerita Interaktif Anti-Bullying Anak SD

**Sahabat Cilik** adalah aplikasi buku cerita interaktif edukasi anti-bullying untuk anak Sekolah Dasar kelas **1–6 SD** di Indonesia, dirancang **100% offline** tanpa akun, tanpa iklan, dan tanpa pelacakan jaringan. Aplikasi membantu anak mengenali perbedaan candaan sehat dan perilaku menyakiti, melatih empati (*perspective-taking*), serta mempraktikkan langkah aman sebagai *Upstander* dan meminta bantuan orang dewasa tepercaya.

> **Disclaimer Akademik & Status Konten:** Aplikasi ini dirancang berdasarkan prinsip psikologi pendidikan yang didukung literatur (empati/*perspective-taking*, regulasi emosi, dan peran *Upstander*), namun **efektivitasnya belum diuji secara ilmiah di lapangan**. Episode 02 & Episode 03 berstatus `approvalStatus: "draft"` (dan Episode 01 berstatus `"review"`) sehingga **wajib ditinjau terlebih dahulu oleh guru/psikolog** sebelum digunakan di kelas atau lapangan. Aplikasi ini bukan layanan klinis, diagnosis psikologis, maupun layanan darurat.

---

## Fitur Utama

- **3 Episode Interaktif (2 Jalur Kelas 1–3 & 4–6 SD):**
  1. **Episode 01 — Gambar Lala / Sepatu Baru Bima:** pengenalan ejekan, *Tempel Stiker Emosi* (1–3 SD) / *Cari 3 Petunjuk Detektif Sosial* (4–6 SD), *Putar Ulang Momen* non-hukuman, dan *Rakit Kalimat Berani*.
  2. **Episode 02 — Taman Bermain (`schemaVersion: 2`):** berbagi giliran & menghadapi pengucilan tim, emosi multi-pilih + opsi *"Aku belum tahu"*, varian teks berbasis flag sesi in-memory.
  3. **Episode 03 — Perpustakaan Sekolah (`schemaVersion: 2`):** menghargai kecepatan membaca teman (1–3 SD) dan memeriksa fakta sebelum mempercayai tuduhan (4–6 SD).
- **6 Profil Kelas Adaptif (`GradeUiConfig`):** menyesuaikan kerapatan teks, batas pilihan emosi, penundaan narasi otomatis, petunjuk diam (*idle hint*), serta penonjolan refleksi dan pemicu *Upstander* untuk tiap nomor kelas 1–6 SD.
- **Narasi Suara Offline & TTS (`id-ID`):** dukungan klip narasi lokal untuk Episode 01 serta *fallback* Text-to-Speech (`flutter_tts`) otomatis untuk Episode 02–03 agar ramah bagi anak kelas 1–2 yang belum lancar membaca.
- **Alat Pendukung Psikologi & Koleksi Non-Kompetitif:**
  - *Kacamata Empati*, *Napas Balon 3 Detik* saat Cuaca Hati negatif, dan *Jurus Upstander*.
  - **Taman Sahabatku (`/child/garden`):** 7 stiker koleksi resmi yang terbuka bertahap tanpa hukuman/pengurangan bintang.
  - **Progres & Lencana Hidup (`/child/progress`):** *Jejak Ceritamu* (Ep01–Ep03) dan lencana interaktif tanpa skor maupun peringkat.
  - **Ruang Pendamping (`/parent` & `/teacher`):** gerbang perkalian dewasa, panduan fasilitasi, serta kartu **Jejak Aktivitas (di perangkat ini)** yang murni deskriptif dan non-evaluatif.
- **Aksesibilitas Ramah Anak:** target sentuh `>= 64 dp`, kontras warna WCAG AA, dukungan `Reduced Motion`, pengatur ukuran teks, serta *Reset 2 Langkah* di Pengaturan.

---

## Cara Menjalankan & Build Rilis

Prasyarat: Flutter SDK terpasang (terverifikasi pada **Flutter 3.47.8 / Dart 3.13.7**).

```powershell
# 1. Unduh dependensi proyek
flutter pub get

# 2. Jalankan aplikasi (Android / Chrome offline)
flutter run
flutter run -d chrome --no-web-resources-cdn

# 3. Build APK Release (Android)
flutter build apk --release

# 4. Build Web Release 100% offline (bundel CanvasKit lokal)
flutter build web --release --no-web-resources-cdn
```

### Pengujian & Analisis Statis

```powershell
flutter analyze --no-pub
flutter test --no-pub -r compact
```

Status terverifikasi terkini: `flutter analyze --no-pub` **0 issues**, `flutter test --no-pub -r compact` **285/285 lulus**.

---

## Arsitektur Ringkas

- **Framework & State:** Flutter + Riverpod (`lib/app/providers/app_providers.dart`).
- **Navigasi:** GoRouter deklaratif (`lib/app/router.dart`) dengan transisi ramah anak.
- **Engine Cerita:** Parser allowlist ketat & validator graf cerita (`lib/game_engine/`) mendukung Schema v1 & v2 (`shortText`, `maxSelect`, `notSure`, `responses`, `setFlags`, `variants`/`showIf`).
- **Penyimpanan Lokal (`SharedPreferences`, 6 kunci `sc_v1_*`):**
  1. `sc_v1_local_profile`
  2. `sc_v1_episode_progress`
  3. `sc_v1_story_session`
  4. `sc_v1_reward_ledger`
  5. `sc_v1_app_settings`
  6. `sc_v1_garden_state`

---

## Privasi & Keamanan Anak

- **100% offline & tanpa akun:** 0 panggilan jaringan pihak ketiga, 0 iklan, 0 analitik/telemetri.
- **Minimalisasi data ketat:** aplikasi **tidak** menyimpan gender, foto, lokasi, NIK, nama sekolah, maupun akun.
- **Pilihan emosi & flag sesi hanya in-memory:** pilihan stiker emosi anak dan `sessionFlags` hanya hidup di memori selama sesi berlangsung dan tidak pernah disimpan ke perangkat, dicetak ke log, maupun dikirim ke mana pun.
- **Jejak Aktivitas deskriptif (non-evaluatif):** kartu ringkasan di Ruang Orang Tua & Guru hanya membaca data persisten yang sudah ada dan menyajikan fakta kegiatan tanpa skor, peringkat, maupun kesimpulan sifat anak.

---

## Catatan Build & Pra-Rilis

- **100% bundel lokal:** font variabel **Fredoka** & **Nunito** (`assets/fonts/`), seluruh ilustrasi/stiker (`assets/images/`), audio (`assets/audio/`), konten JSON (`assets/content/episodes/`), serta `canvaskit` Web (`--no-web-resources-cdn`, `"useLocalCanvasKit": true`) disajikan lokal tanpa CDN.
- **Kesiapan distribusi publik Android (`android/app/build.gradle.kts`):** sebelum publikasi ke Play Store, ganti placeholder `namespace`/`applicationId` (`com.example.sahabat_cilik`) dan konfigurasi `signingConfig` rilis dengan *keystore* produksi.
