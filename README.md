# android-apk-build-skill

Skill untuk membangun APK Android secara manual (tanpa Gradle) dengan `aapt2`, `javac`, `d8`, `zipalign`, dan `apksigner`. Dibuat supaya APK bisa dibangun berulang kali tanpa memasang ulang alat setiap kali.

Lisensi: MIT (lihat `LICENSE`).

## Prasyarat

- Linux x64 (Debian/Ubuntu atau sejenisnya).
- `curl`, `unzip`, dan `zip` terpasang. Bila belum ada:
  ```bash
  sudo apt update && sudo apt install -y curl unzip zip
  ```
- Ruang disk kosong minimal 2 GB untuk JDK + SDK (JDK ~300 MB, SDK
  platform + build-tools ~500 MB, ditambah ruang kerja build).
- Koneksi internet untuk mengunduh JDK dan paket SDK (sekali saja saat
  pemasangan awal).

## Isi repo

- `SKILL.md` — panduan lengkap membangun APK manual (alat permanen, struktur proyek, build, verifikasi).
- `skill.yaml` — metadata skill.
- `scripts/build-apk.sh` — skrip build yang bisa dipakai ulang untuk proyek Android apa pun.
- `template/` — contoh proyek kosong yang bisa langsung di-build (lihat `template/README.md`).
- `LICENSE` — lisensi MIT.
- `.gitignore` — mengabaikan hasil build (`*.apk`) dan keystore.
- `README.md` — file ini.

## Instalasi JDK 17 + Android SDK

Simpan keduanya di folder home supaya bertahan saat VM diganti:

- JDK: `~/jdk17`
- SDK: `~/Android/sdk` (platform `android-34`, build-tools `34.0.0`)

### 1. JDK 17 (Temurin dari Adoptium)

```bash
cd /tmp
curl -L -o temurin17.tar.gz \
  https://api.adoptium.net/v3/binary/latest/17/ga/linux/x64/jdk/hotspot/normal/eclipse
mkdir -p ~/jdk17
tar -xzf temurin17.tar.gz -C ~/jdk17 --strip-components=1
~/jdk17/bin/java -version
```

### 2. Android SDK — cari nama file paket terbaru dulu

`sdkmanager` gagal menembus proxy tertentu (error `NoSuchElementException`
di `HttpURLConnection`); unduh paket SDK langsung dengan `curl` dari
`repository2-1.xml`. Nama file bisa berubah bila Google merilis revisi baru,
jadi ambil nama yang sedang berlaku dengan cara ini:

```bash
cd /tmp
curl -sL -O https://dl.google.com/android/repository/repository2-1.xml
grep -o 'platform-34[^<]*\.zip' repository2-1.xml | head -1
grep -o 'build-tools_r34-linux\.zip' repository2-1.xml | head -1
grep -o 'commandlinetools-linux-[0-9]*_latest\.zip' repository2-1.xml | head -1
grep -o 'platform-tools_r[0-9.]*-linux\.zip' repository2-1.xml | head -1
```

Nama file yang berlaku saat dokumen ini ditulis (periksa lagi dengan perintah
di atas bila unduhan gagal karena nama file berubah):

| Paket | Nama file | Isi zip / folder tujuan |
|---|---|---|
| Platform android-34 | `platform-34-ext12_r01.zip` | folder `android-34-ext12` → ganti nama jadi `~/Android/sdk/platforms/android-34` |
| Build-tools 34.0.0 | `build-tools_r34-linux.zip` | folder `android-14` → ganti nama jadi `~/Android/sdk/build-tools/34.0.0` |
| Platform-tools | `platform-tools_r37.0.4-linux.zip` | folder `platform-tools` → `~/Android/sdk/platform-tools` |
| Command line tools | `commandlinetools-linux-17093898_latest.zip` | folder `cmdline-tools` → `~/Android/sdk/cmdline-tools/latest` |

### 3. Unduh dan pasang paket SDK

```bash
mkdir -p ~/Android/sdk/platforms ~/Android/sdk/build-tools
cd /tmp

# Platform android-34
curl -L -O https://dl.google.com/android/repository/platform-34-ext12_r01.zip
unzip -q platform-34-ext12_r01.zip
mv android-34-ext12 ~/Android/sdk/platforms/android-34

# Build-tools 34.0.0
curl -L -O https://dl.google.com/android/repository/build-tools_r34-linux.zip
unzip -q build-tools_r34-linux.zip
mv android-14 ~/Android/sdk/build-tools/34.0.0

# Platform-tools (opsional, untuk adb)
curl -L -O https://dl.google.com/android/repository/platform-tools_r37.0.4-linux.zip
unzip -q platform-tools_r37.0.4-linux.zip
mv platform-tools ~/Android/sdk/platform-tools
```

Bila nama folder hasil ekstrak berbeda dari tabel di atas, sesuaikan perintah
`mv` dengan nama folder yang benar-benar muncul (cek dengan `ls`).

### 4. Periksa instalasi

```bash
~/jdk17/bin/java -version
ls ~/Android/sdk/platforms/android-34/android.jar
ls ~/Android/sdk/build-tools/34.0.0/aapt2
```

Ketiga perintah di atas harus berhasil tanpa error sebelum lanjut ke build.

## Cara pakai

1. Siapkan folder proyek berisi `AndroidManifest.xml`, `res/`, dan `src/`
   (source Java). Atau salin `template/` sebagai titik awal:
   ```bash
   cp -r template proyek-saya
   ```
2. Jalankan skrip build dari root repo ini (path repo-relatif):
   ```bash
   scripts/build-apk.sh <folder-proyek> [apk-keluaran] [keystore] [alias] [storepass] [keypass]
   ```
   Keenam argumen, berurutan:
   1. `<folder-proyek>` — wajib. Folder proyek Android.
   2. `[apk-keluaran]` — opsional, default `<folder-proyek>/app-release.apk`.
   3. `[keystore]` — opsional, default `<folder-proyek>/keystore/app-release.keystore`.
      Bila belum ada, skrip membuat keystore baru dan menyimpan passwordnya
      hanya di `<folder-proyek>/keystore/README.txt` (file lokal, jangan
      di-commit — sudah masuk `.gitignore`).
   4. `[alias]` — opsional, default `app`.
   5. `[storepass]` — opsional. Bila kosong dan keystore sudah ada, password
      dibaca dari `keystore/README.txt`; bila keystore baru dibuat, password
      dibuat acak otomatis.
   6. `[keypass]` — opsional, default sama dengan `storepass`.
3. Verifikasi hasil (lihat bagian Verifikasi di bawah).

## Contoh AndroidManifest.xml minimal

`minSdk` dan `targetSdk` ditulis di `<uses-sdk>` — `aapt2 link` membaca nilai
ini saat build, jadi ubah di sini bila target SDK berubah:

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

## Verifikasi

Jalankan tiga perintah ini pada APK hasil build (ganti `app-release.apk`
dengan nama file APK Anda; sesuaikan PATH ke build-tools bila perlu):

```bash
export PATH="$HOME/Android/sdk/build-tools/34.0.0:$PATH"
aapt2 dump badging app-release.apk
apksigner verify --verbose app-release.apk
unzip -l app-release.apk
```

Contoh output sukses (dari build `template/`):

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

$ unzip -l app-release.apk
Archive:  app-release.apk
  Length      Date    Time    Name
---------  ---------- -----   ----
     1708  1980-01-01 00:00   AndroidManifest.xml
      592  1980-01-01 00:00   res/layout/activity_main.xml
      828  1980-01-01 00:00   resources.arsc
     1700  2026-12-08 23:46   classes.dex
      512  2026-12-08 23:46   META-INF/APP.SF
     1250  2026-12-08 23:46   META-INF/APP.RSA
      385  2026-12-08 23:46   META-INF/MANIFEST.MF
---------                     -------
     6975                     7 files
```

Yang harus cocok:

- `aapt2 dump badging`: `package name`, `sdkVersion` (24), dan
  `targetSdkVersion` (34) sama dengan yang diminta.
- `apksigner verify`: v2 dan v3 `true` (v1 boleh `false` — skrip memang
  menandatangani dengan skema v2/v3; v3.1/v4 `false` itu normal).
- `unzip -l`: `classes.dex`, `AndroidManifest.xml`, dan resource yang
  dibutuhkan ada di dalam APK.

Pastikan juga tidak ada string password di dalam APK dengan memeriksa file
hasil ekstrak sebelum mengirimkannya.

## Folder res/ tidak ada

Bila proyek tidak punya folder `res/` (misalnya aplikasi tanpa layout atau
string resource), skrip build **tidak gagal diam-diam**: ia mencetak
peringatan ke output dan lanjut membangun APK tanpa resource:

```
PERINGATAN: folder res/ tidak ada di <folder-proyek> — build lanjut tanpa resource (layout/values tidak ikut dibundel).
```

Catatan: bila `AndroidManifest.xml` masih merujuk resource (misalnya
`android:label="@string/app_name"`), build tetap gagal di tahap `aapt2 link`
dengan error yang jelas (`resource string/app_name not found`). Jadi proyek
tanpa `res/` harus memakai nilai literal di manifest (misalnya
`android:label="Nama Aplikasi"`) atau menyertakan `res/` minimal seperti di
`template/`.

## Catatan

- Jangan pernah menulis password, token, atau kunci API ke dalam source code — isinya bisa dibaca dari APK.
- Keystore release dibuat sekali dan dipakai untuk semua update APK berikutnya; simpan passwordnya hanya di file lokal, bukan di repo ini.
- APK hasil build belum diuji di HP sungguhan sampai Anda memasangnya sendiri: izinkan install dari sumber tidak dikenal, lalu buka file APK.

## Lisensi

MIT — lihat `LICENSE`. Bebas dipakai, diubah, dan dibagikan.
