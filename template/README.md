# Template proyek kosong

Salin folder ini untuk memulai proyek baru, lalu ubah `package` di
`AndroidManifest.xml` dan nama package di `src/` sesuai aplikasi Anda.

```bash
cp -r template proyek-saya
scripts/build-apk.sh proyek-saya
```

Isi template:

- `AndroidManifest.xml` — satu activity launcher, `minSdkVersion 24`,
  `targetSdkVersion 34`.
- `res/values/strings.xml` — string `app_name` dan `hello`.
- `res/layout/activity_main.xml` — satu `TextView`.
- `src/com/example/template/MainActivity.java` — activity yang menampilkan
  layout di atas.

Bila proyek Anda tidak butuh resource sama sekali, folder `res/` boleh
dihapus — skrip build akan lanjut tanpa resource dan memberi peringatan
di output (lihat "Folder res/ tidak ada" di `SKILL.md`).
