---
name: android-apk-build
description: Bangun APK Android dari source Java dan resource XML dengan aapt2, javac, d8, zipalign dan apksigner tanpa Gradle, memakai JDK dan SDK permanen di home.
---

# Build Android APK (manual, tanpa Gradle)

## Alat permanen dan kenapa harus di home

- Simpan JDK di `~/jdk17` dan Android SDK di `~/Android/sdk` karena folder home bertahan saat VM diganti, sedangkan `/opt` dan paket apt di `/usr/lib/jvm` ikut hilang.

- Periksa dulu sebelum memasang ulang dengan `~/jdk17/bin/java -version` dan `ls ~/Android/sdk/platforms/android-34/android.jar`.

- Pasang JDK dari Adoptium bila `~/jdk17` hilang dengan mengunduh `https://api.adoptium.net/v3/binary/latest/17/ga/linux/x64/jdk/hotspot/normal/eclipse` lalu mengekstraknya ke `~/jdk17` dengan `--strip-components=1`.

- Pasang SDK bila `~/Android/sdk` hilang dengan mengunduh `commandlinetools-linux-13114758_latest.zip` dari `https://dl.google.com/android/repository/` lalu mengekstraknya ke `~/Android/sdk/cmdline-tools/latest`.

- Jangan pakai `sdkmanager` untuk mengunduh platform dan build tools karena gagal menembus proxy egress VM ini dengan error `NoSuchElementException` di `HttpURLConnection.doTunneling0`, padahal `curl` dan `wget` lewat proxy yang sama berhasil.

- Unduh paket SDK langsung dengan `curl` dari `https://dl.google.com/android/repository/repository2-1.xml` untuk menemukan nama file terbaru, lalu unduh dan ekstrak `platform-tools`, `platforms;android-34` dan `build-tools;34.0.0` ke tempatnya.

- Ganti nama folder hasil ekstrak bila perlu menjadi `platforms/android-34` dan `build-tools/34.0.0` karena nama di dalam zip bisa berbeda seperti `android-34-ext12` dan `android-14`.

## Struktur proyek

- Siapkan folder proyek dengan `AndroidManifest.xml`, folder `res/` berisi layout dan values, folder `src/` berisi source Java dan folder `assets/` bila ada file yang dibundel.

- Tulis aplikasi dalam Java dan hanya pakai class bawaan Android seperti `HttpURLConnection` dan `org.json` supaya tidak perlu dependensi eksternal dan tidak perlu Gradle.

- Tetapkan `minSdk 24`, `targetSdk 34` dan `compileSdk 34` kecuali ada alasan kuat untuk mengubahnya.

- Tambahkan `android:usesCleartextTraffic="true"` di manifest bila aplikasi memakai `http://` ke server lokal.

- Jangan pernah menulis password, token atau kunci API ke dalam source code atau resource karena isinya bisa dibaca dari APK.

## Build dengan skrip

- Jalankan `~/workspace/custom-skills/android-apk-build/scripts/build-apk.sh <folder-proyek> [apk-keluaran] [keystore]` dari shell dan baca keluarannya sampai selesai.

- Skrip memakai `aapt2 compile` untuk resource, `aapt2 link` dengan `--auto-add-overlay` dan `--java` untuk menghasilkan `R.java`, `javac` dengan `--release 8` dan `-encoding UTF-8`, `d8` dengan `--lib android.jar` untuk dex, `zipalign` lalu `apksigner` untuk menandatangani.

- Bila keystore belum ada, skrip membuat keystore release baru di folder proyek dan menyimpan passwordnya hanya di file lokal `keystore/README.txt` di folder proyek, bukan di APK dan bukan di chat.

- Pakai keystore yang sama untuk update APK berikutnya karena Android menolak update bila tanda tangannya beda.

## Verifikasi sebelum mengirim APK

- Jalankan `aapt2 dump badging` pada APK dan cocokkan package, label, `sdkVersion` dan `targetSdkVersion` dengan yang diminta.

- Jalankan `apksigner verify --verbose` dan pastikan hasil v1, v2 dan v3 lolos.

- Periksa isi APK dengan `unzip -l` dan pastikan `classes.dex`, `AndroidManifest.xml` dan resource yang dibutuhkan ada di dalamnya.

- Pastikan tidak ada string password di dalam APK dengan memeriksa file hasil ekstrak sebelum mengirimkannya.

- Sampaikan ke pengguna bahwa APK belum diuji di HP sungguhan dan cara pasangnya adalah mengizinkan install dari sumber tidak dikenal lalu membuka file APK, serta siapkan cara cadangan berupa file HTML bila ada.

## Available connectors

- Use `muse.connector_search` to find other connectors and `muse.skill_search` to find related skills.

- If nothing here fits, look on the web for a maintained API or MCP server and set it up with [Custom Connectors and MCPs](/opt/muse/skills/custom-connector-setup/SKILL.md), or build a custom connector.

## Alternatives for better results

- Bila aplikasinya hanya halaman web tanpa widget atau servis latar, bungkus file HTML dalam WebView seperti pada Burungku supaya build lebih ringan.

- Bila butuh widget layar HP, servis latar atau akses sistem Android, bangun aplikasi native Java seperti pada skill ini karena WebView saja tidak bisa menyediakan widget.

- Simpan template proyek kosong di folder skill ini supaya proyek baru bisa dimulai dengan menyalin template, bukan menulis manifest dan resource dari nol.
