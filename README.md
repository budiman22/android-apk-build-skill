# android-apk-build-skill

Skill untuk membangun APK Android secara manual (tanpa Gradle) dengan `aapt2`, `javac`, `d8`, `zipalign`, dan `apksigner`. Dibuat untuk Muse (AI assistant) supaya bisa membangun APK berulang kali tanpa memasang ulang alat setiap kali.

## Isi repo

- `SKILL.md` — panduan lengkap membangun APK manual (alat permanen, struktur proyek, build, verifikasi).
- `skill.yaml` — metadata skill untuk Muse.
- `scripts/build-apk.sh` — skrip build yang bisa dipakai ulang untuk proyek Android apa pun.
- `README.md` — file ini.

## Cara pakai (untuk AI assistant)

1. Pastikan JDK 17 dan Android SDK tersedia. Simpan keduanya di folder home supaya bertahan saat VM diganti:
   - JDK: `~/jdk17` (unduh Temurin 17 dari Adoptium).
   - SDK: `~/Android/sdk` (platform `android-34`, build-tools `34.0.0`).
2. Siapkan folder proyek berisi `AndroidManifest.xml`, `res/`, dan `src/` (source Java).
3. Jalankan skrip build:
   ```bash
   scripts/build-apk.sh <folder-proyek> [apk-keluaran] [keystore] [alias]
   ```
4. Verifikasi hasil dengan `aapt2 dump badging` dan `apksigner verify --verbose`.

Detail lengkap ada di `SKILL.md`.

## Catatan

- `sdkmanager` gagal menembus proxy tertentu (error `NoSuchElementException` di `HttpURLConnection`); unduh paket SDK langsung dengan `curl` dari `repository2-1.xml`. Caranya ada di `SKILL.md`.
- Jangan pernah menulis password, token, atau kunci API ke dalam source code — isinya bisa dibaca dari APK.
- Keystore release dibuat sekali dan dipakai untuk semua update APK berikutnya; simpan passwordnya hanya di file lokal, bukan di repo ini.

## Lisensi

Bebas dipakai dan dibagikan.
