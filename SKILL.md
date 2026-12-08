---
name: android-apk-build
description: Bangun APK Android dari source Java dan resource XML dengan aapt2, javac, d8, zipalign dan apksigner tanpa Gradle, memakai JDK dan SDK permanen di home.
---

# Build Android APK (manual, tanpa Gradle)

## Prasyarat

- Linux x64 (Debian/Ubuntu atau sejenisnya).
- `curl`, `unzip`, dan `zip` terpasang (`sudo apt install -y curl unzip zip`).
- Ruang disk kosong minimal 2 GB untuk JDK + SDK.
- Koneksi internet untuk mengunduh JDK dan paket SDK (sekali saja).

## Alat permanen dan kenapa harus di home

- Simpan JDK di `~/jdk17` dan Android SDK di `~/Android/sdk` karena folder home bertahan saat VM diganti, sedangkan `/opt` dan paket apt di `/usr/lib/jvm` ikut hilang.

- Periksa dulu sebelum memasang ulang dengan `~/jdk17/bin/java -version` dan `ls ~/Android/sdk/platforms/android-34/android.jar`.

- Pasang JDK 17 (Temurin dari Adoptium) bila `~/jdk17` hilang:

  ```bash
  cd /tmp
  curl -L -o temurin17.tar.gz \
    https://api.adoptium.net/v3/binary/latest/17/ga/linux/x64/jdk/hotspot/normal/eclipse
  mkdir -p ~/jdk17
  tar -xzf temurin17.tar.gz -C ~/jdk17 --strip-components=1
  ~/jdk17/bin/java -version
  ```

- Pasang SDK bila `~/Android/sdk` hilang. Jangan pakai `sdkmanager` untuk
  mengunduh platform dan build tools karena gagal menembus proxy egress VM
  ini dengan error `NoSuchElementException` di `HttpURLConnection.doTunneling0`,
  padahal `curl` dan `wget` lewat proxy yang sama berhasil.

- Cari dulu nama file paket terbaru di `repository2-1.xml` (nama file bisa
  berubah bila Google merilis revisi baru):

  ```bash
  cd /tmp
  curl -sL -O https://dl.google.com/android/repository/repository2-1.xml
  grep -o 'platform-34[^<]*\.zip' repository2-1.xml | head -1
  grep -o 'build-tools_r34-linux\.zip' repository2-1.xml | head -1
  grep -o 'platform-tools_r[0-9.]*-linux\.zip' repository2-1.xml | head -1
  ```

- Unduh paket SDK langsung dengan `curl`, lalu ekstrak dan petakan ke folder
  tujuan (nama file yang berlaku saat dokumen ini ditulis; periksa lagi
  dengan perintah `grep` di atas bila unduhan gagal):

  ```bash
  mkdir -p ~/Android/sdk/platforms ~/Android/sdk/build-tools
  cd /tmp

  # Platform android-34 (platform-34-ext12_r01.zip, isi: android-34-ext12)
  curl -L -O https://dl.google.com/android/repository/platform-34-ext12_r01.zip
  unzip -q platform-34-ext12_r01.zip
  mv android-34-ext12 ~/Android/sdk/platforms/android-34

  # Build-tools 34.0.0 (build-tools_r34-linux.zip, isi: android-14)
  curl -L -O https://dl.google.com/android/repository/build-tools_r34-linux.zip
  unzip -q build-tools_r34-linux.zip
  mv android-14 ~/Android/sdk/build-tools/34.0.0

  # Platform-tools (platform-tools_r37.0.4-linux.zip, isi: platform-tools)
  curl -L -O https://dl.google.com/android/repository/platform-tools_r37.0.4-linux.zip
  unzip -q platform-tools_r37.0.4-linux.zip
  mv platform-tools ~/Android/sdk/platform-tools
  ```

- Ganti nama folder hasil ekstrak bila perlu menjadi `platforms/android-34`
  dan `build-tools/34.0.0` karena nama di dalam zip bisa berbeda seperti
  `android-34-ext12` dan `android-14` — sesuaikan perintah `mv` dengan nama
  folder yang benar-benar muncul (cek dengan `ls`).

- Periksa instalasi sebelum build: `~/jdk17/bin/java -version`,
  `ls ~/Android/sdk/platforms/android-34/android.jar`, dan
  `ls ~/Android/sdk/build-tools/34.0.0/aapt2` harus berhasil tanpa error.

## Struktur proyek

- Siapkan folder proyek dengan `AndroidManifest.xml`, folder `res/` berisi layout dan values, folder `src/` berisi source Java dan folder `assets/` bila ada file yang dibundel. Untuk memulai dari nol, salin folder `template/` di repo skill ini (`cp -r template proyek-saya`) — isinya contoh proyek kosong yang bisa langsung di-build.

- Tulis aplikasi dalam Java dan hanya pakai class bawaan Android seperti `HttpURLConnection` dan `org.json` supaya tidak perlu dependensi eksternal dan tidak perlu Gradle.

- Tetapkan `minSdk 24`, `targetSdk 34` dan `compileSdk 34` kecuali ada alasan kuat untuk mengubahnya. Nilai ini ditulis di `<uses-sdk>` di `AndroidManifest.xml` (lihat contoh minimal di bawah) — `aapt2 link` membaca nilai itu saat build.

- Tambahkan `android:usesCleartextTraffic="true"` di manifest bila aplikasi memakai `http://` ke server lokal.

- Jangan pernah menulis password, token atau kunci API ke dalam source code atau resource karena isinya bisa dibaca dari APK.

## Contoh AndroidManifest.xml minimal

```xml
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android"
    package="com.example.aplikasi">

    <uses-sdk android:minSdkVersion="24" android:targetSdkVersion="34" />

    <application
        android:label="Aplikasi Saya"
        android:theme="@android:style/Theme.Material.Light">
        <activity
            android:name=".MainActivity"
            android:exported="true">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>
    </application>

</manifest>
```

Contoh lengkap yang bisa langsung di-build ada di `template/AndroidManifest.xml`.

## Folder res/ tidak ada

- Bila proyek tidak punya folder `res/`, skrip build tidak gagal diam-diam: ia mencetak peringatan `PERINGATAN: folder res/ tidak ada di <folder-proyek> — build lanjut tanpa resource` lalu membangun APK tanpa resource. Perilaku ini disengaja untuk proyek tanpa layout/string resource.

- Bila `AndroidManifest.xml` masih merujuk resource (misalnya `android:label="@string/app_name"`), build tetap gagal di tahap `aapt2 link` dengan error yang jelas (`resource string/app_name not found`). Jadi proyek tanpa `res/` harus memakai nilai literal di manifest atau menyertakan `res/` minimal seperti di `template/`.

## Build dengan skrip

- Jalankan skrip build dari root repo skill ini (path repo-relatif, bukan path absolut mesin tertentu):

  ```bash
  scripts/build-apk.sh <folder-proyek> [apk-keluaran] [keystore] [alias] [storepass] [keypass]
  ```

  Keenam argumen, berurutan: (1) `<folder-proyek>` wajib; (2) `[apk-keluaran]`
  opsional, default `<folder-proyek>/app-release.apk`; (3) `[keystore]`
  opsional, default `<folder-proyek>/keystore/app-release.keystore`;
  (4) `[alias]` opsional, default `app`; (5) `[storepass]` opsional — bila
  kosong dan keystore sudah ada, dibaca dari `keystore/README.txt`, bila
  keystore baru dibuat, dibuat acak otomatis; (6) `[keypass]` opsional,
  default sama dengan `storepass`.

- Skrip memakai `aapt2 compile` untuk resource, `aapt2 link` dengan `--auto-add-overlay` dan `--java` untuk menghasilkan `R.java`, `javac` dengan `--release 8` dan `-encoding UTF-8`, `d8` dengan `--lib android.jar` untuk dex, `zipalign` lalu `apksigner` untuk menandatangani.

- Bila keystore belum ada, skrip membuat keystore release baru di folder proyek dan menyimpan passwordnya hanya di file lokal `keystore/README.txt` di folder proyek, bukan di APK dan bukan di chat.

- Pakai keystore yang sama untuk update APK berikutnya karena Android menolak update bila tanda tangannya beda.

## Verifikasi sebelum mengirim APK

- Jalankan tiga perintah ini pada APK hasil build (sesuaikan PATH ke
  build-tools bila perlu):

  ```bash
  export PATH="$HOME/Android/sdk/build-tools/34.0.0:$PATH"
  aapt2 dump badging app-release.apk
  apksigner verify --verbose app-release.apk
  unzip -l app-release.apk
  ```

- Contoh output sukses (dari build `template/`):

  ```
  $ aapt2 dump badging app-release.apk
  package: name='com.example.template' versionCode='' versionName='' platformBuildVersionName='14' platformBuildVersionCode='34' compileSdkVersion='34' compileSdkVersionCodename='14'
  sdkVersion:'24'
  targetSdkVersion:'34'
  application-label:'Template'
  application: label='Template' icon=''
  launchable-activity: name='com.example.template.MainActivity'  label='' icon=''

  $ apksigner verify --verbose app-release.apk
  Verifies
  Verified using v1 scheme (JAR signing): false
  Verified using v2 scheme (APK Signature Scheme v2): true
  Verified using v3 scheme (APK Signature Scheme v3): true
  Verified using v3.1 scheme (APK Signature Scheme v3.1): false
  Verified using v4 scheme (APK Signature Scheme v4): false
  Verified for SourceStamp: false
  Number of signers: 1
  ```

- Cocokkan package, label, `sdkVersion` (24) dan `targetSdkVersion` (34)
  dari `aapt2 dump badging` dengan yang diminta.

- Pastikan `apksigner verify` menunjukkan v2 dan v3 `true` (v1 boleh
  `false` — skrip memang menandatangani dengan skema v2/v3; v3.1/v4 `false`
  itu normal).

- Periksa isi APK dengan `unzip -l` dan pastikan `classes.dex`,
  `AndroidManifest.xml` dan resource yang dibutuhkan ada di dalamnya.

- Pastikan tidak ada string password di dalam APK dengan memeriksa file hasil ekstrak sebelum mengirimkannya.

- Sampaikan ke pengguna bahwa APK belum diuji di HP sungguhan dan cara pasangnya adalah mengizinkan install dari sumber tidak dikenal lalu membuka file APK, serta siapkan cara cadangan berupa file HTML bila ada.

## Alternatives for better results

- Bila aplikasinya hanya halaman web tanpa widget atau servis latar, bungkus file HTML dalam WebView seperti pada Burungku supaya build lebih ringan.

- Bila butuh widget layar HP, servis latar atau akses sistem Android, bangun aplikasi native Java seperti pada skill ini karena WebView saja tidak bisa menyediakan widget.

- Mulai proyek baru dengan menyalin folder `template/` di repo skill ini supaya tidak menulis manifest dan resource dari nol.
