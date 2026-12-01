# Tilawah

Aplikasi Al-Quran digital berbasis Flutter untuk dibaca kapan saja.
Dibuat untuk UTS mata kuliah Pemrograman Mobile 2, Universitas Teknologi Bandung.

- **Versi:** 1.0.0
- **Pengembang:** Rayhan Muhammad Ramdan (24552011015), TIF RM 24 A
- **Dosen:** Nova Agustina, S.T., M.Kom.

## Fitur

- **Akun lokal:** daftar dan masuk. Password disimpan sebagai hash SHA-256 di perangkat.
- **Daftar surah:** 114 surah dengan nama Latin versi Kemenag. Bisa dicari (nama, ejaan lain, arti, nomor) dan disaring Makkiyah/Madaniyah.
- **Daftar juz:** 30 juz dalam grid. Setiap ayat masuk tepat satu juz.
- **Halaman baca:** teks Arab, terjemahan Indonesia, info juz/halaman, dan penanda ayat sajdah.
- **Lompat ke ayat:** di halaman surah, dan di halaman juz dengan pilihan surah.
- **Murottal:** 9 qari, per ayat atau satu surah/juz berurutan. Ada mini player (jeda, lanjut, sebelumnya, berikutnya, stop), dan layar ikut bergulir ke ayat yang sedang dibaca.
- **Pencarian di seluruh 6.236 ayat:**
  - terjemahan Indonesia
  - teks Arab (tanpa harakat juga bisa)
  - nama surah
  - rujukan seperti `2:255` atau `baqarah 255`

  Ejaan seperti "sholat", "Al-Quran", atau "taqwa" ikut dikenali. Hasil diurutkan dari frasa persis, dan kata kunci ditandai di hasil pencarian maupun di halaman surah.
- **Bookmark per akun:** hapus dengan geser, bisa diurungkan.
- **Terakhir dibaca:** tersimpan otomatis saat keluar dari halaman baca (bisa dimatikan), atau ditandai manual.
- **Pengaturan:** tema terang/gelap/sistem, ukuran teks Arab, tampilkan terjemahan, qari, dan simpan posisi baca otomatis.

## Menjalankan

```bash
flutter pub get
flutter run                  # Android / Chrome
flutter test                 # semua test
flutter analyze              # cek kode
flutter build apk --release  # APK rilis
```

Murottal butuh koneksi internet (audio dari CDN islamic.network). Fitur lainnya bisa dipakai offline.

## Struktur

```
lib/
  core/       warna, tema, info aplikasi, validasi, normalisasi teks pencarian
  data/       nama surah versi Kemenag dan ejaan lainnya
  models/     Ayah, Surah, Juz, VerseRange, AppUser
  services/   data Al-Quran, pencarian, bookmark, akun, pengaturan, murottal
  pages/      splash, login/daftar, tab utama, halaman baca, cari, pengaturan
  widgets/    kartu ayat, mini player, dialog lompat ayat, teks bertanda
test/         test unit dan widget
tool/         generator ikon aplikasi
```

## Catatan data

Teks dan terjemahan berasal dari package [`quran`](https://pub.dev/packages/quran). Beberapa hal dirapikan di `QuranService`:

- Nomor catatan kaki yang menempel di terjemahan (contoh: "menginfakkan6)") dan soft hyphen dibuang.
- Data juz di package tumpang tindih di At-Taubah 92 (tercatat di juz 10 dan 11), jadi ayat itu hanya dimasukkan ke juz 10.
- Fungsi package yang menyisir semua ayat di setiap panggilan diganti tabel yang disusun sekali saat aplikasi dibuka.
- Audio satu surah utuh di CDN hanya ada untuk qari Alafasy, jadi murottal surah/juz diputar ayat demi ayat agar bisa dipakai semua qari.

## Ikon aplikasi

Ikon Android (termasuk ikon adaptif) dan web dibuat dari desain `AppLogo` dengan:

```bash
flutter test tool/generate_icons_test.dart
```

## Lisensi font

Poppins dan Amiri memakai SIL Open Font License (lihat `assets/fonts/`).

---

Copyright © 2026 by Rayhan Muhammad Ramdan_24552011015
