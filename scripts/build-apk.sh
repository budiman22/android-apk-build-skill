#!/usr/bin/env bash
# build-apk.sh — bangun APK Android secara manual (tanpa Gradle).
# Pemakaian:
#   build-apk.sh <folder-proyek> [apk-keluaran] [keystore] [alias] [storepass] [keypass]
# Folder proyek berisi: AndroidManifest.xml, res/, src/ (source .java), assets/ (opsional).
# Bila keystore tidak diberikan, dipakai/dibuat <folder-proyek>/keystore/app-release.keystore
# dan passwordnya disimpan hanya di <folder-proyek>/keystore/README.txt (lokal saja).
# Keluar 0 bila APK berhasil dibuat dan lolos apksigner verify, selain itu bukan nol.
set -euo pipefail

export JAVA_HOME="${JAVA_HOME:-$HOME/jdk17}"
export ANDROID_HOME="${ANDROID_HOME:-$HOME/Android/sdk}"
export PATH="$JAVA_HOME/bin:$ANDROID_HOME/build-tools/34.0.0:$ANDROID_HOME/platform-tools:$PATH"

PROJ="${1:?pakai: build-apk.sh <folder-proyek> [apk-keluaran] [keystore] [alias] [storepass] [keypass]}"
OUT="${2:-$PROJ/app-release.apk}"
KEYSTORE="${3:-$PROJ/keystore/app-release.keystore}"
ALIAS="${4:-app}"
STOREPASS="${5:-}"
KEYPASS="${6:-}"

MANIFEST="$PROJ/AndroidManifest.xml"
ANDROID_JAR="$ANDROID_HOME/platforms/android-34/android.jar"
BUILD_DIR="$(mktemp -d)"
trap 'rm -rf "$BUILD_DIR"' EXIT

[ -f "$MANIFEST" ] || { echo "MANIFEST tidak ditemukan: $MANIFEST" >&2; exit 1; }
[ -f "$ANDROID_JAR" ] || { echo "android.jar tidak ditemukan: $ANDROID_JAR" >&2; exit 1; }
command -v aapt2 >/dev/null || { echo "aapt2 tidak ditemukan di PATH" >&2; exit 1; }
command -v d8 >/dev/null || { echo "d8 tidak ditemukan di PATH" >&2; exit 1; }

# Keystore: buat bila belum ada, simpan password hanya di file lokal proyek.
if [ ! -f "$KEYSTORE" ]; then
  mkdir -p "$(dirname "$KEYSTORE")"
  if [ -z "$STOREPASS" ]; then
    STOREPASS="$(head -c 24 /dev/urandom | base64 | tr -d '/+=' | head -c 20)"
  fi
  KEYPASS="${KEYPASS:-$STOREPASS}"
  keytool -genkeypair -v -keystore "$KEYSTORE" -alias "$ALIAS" \
    -keyalg RSA -keysize 2048 -validity 9125 \
    -storepass "$STOREPASS" -keypass "$KEYPASS" \
    -dname "CN=Android, OU=Mobile, O=Local, C=ID" >/dev/null 2>&1
  {
    echo "Keystore APK (JANGAN dibagikan, JANGAN dimasukkan ke APK atau Drive publik)"
    echo "File: $KEYSTORE"
    echo "Alias: $ALIAS"
    echo "Storepass: $STOREPASS"
    echo "Keypass: $KEYPASS"
  } > "$(dirname "$KEYSTORE")/README.txt"
  chmod 600 "$KEYSTORE" "$(dirname "$KEYSTORE")/README.txt"
  echo "Keystore baru dibuat: $KEYSTORE (password di $(dirname "$KEYSTORE")/README.txt)"
else
  if [ -z "$STOREPASS" ]; then
    README="$(dirname "$KEYSTORE")/README.txt"
    if [ -f "$README" ]; then
      STOREPASS="$(grep -iE '^(Storepass|Password)[[:space:]]*:' "$README" | head -1 | sed 's/^[^:]*: *//' || true)"
      KEYPASS="$(grep -iE '^Keypass[[:space:]]*:' "$README" | head -1 | sed 's/^[^:]*: *//' || true)"
      KEYPASS="${KEYPASS:-$STOREPASS}"
    fi
  fi
  KEYPASS="${KEYPASS:-$STOREPASS}"
  [ -n "$STOREPASS" ] || { echo "Password keystore tidak ditemukan, isi argumen ke-5 atau README.txt" >&2; exit 1; }
fi

# 1. Compile resource.
# Bila folder res/ tidak ada, aapt2 compile dilewati dan APK dibangun tanpa
# resource. Itu disengaja (proyek boleh tanpa resource), bukan error senyap:
# skrip memberi tahu lewat pesan di bawah supaya tidak membingungkan.
COMPILED="$BUILD_DIR/compiled.zip"
if [ -d "$PROJ/res" ]; then
  aapt2 compile --dir "$PROJ/res" -o "$COMPILED"
else
  echo "PERINGATAN: folder res/ tidak ada di $PROJ — build lanjut tanpa resource (layout/values tidak ikut dibundel)."
fi

# 2. Link menjadi APK unsigned. Hasilkan juga R.java untuk kode yang memakai R.*.
UNSIGNED="$BUILD_DIR/app-unsigned.apk"
mkdir -p "$BUILD_DIR/gen"
LINK_ARGS=(link -o "$UNSIGNED" --manifest "$MANIFEST" -I "$ANDROID_JAR" --auto-add-overlay --java "$BUILD_DIR/gen")
[ -f "$COMPILED" ] && LINK_ARGS+=("$COMPILED")
[ -d "$PROJ/assets" ] && LINK_ARGS+=(-A "$PROJ/assets")
aapt2 "${LINK_ARGS[@]}"

# 3. Compile Java (termasuk R.java hasil aapt2) dengan UTF-8.
mkdir -p "$BUILD_DIR/classes"
mapfile -t JAVA_FILES < <(find "$PROJ/src" "$BUILD_DIR/gen" -name '*.java' 2>/dev/null || true)
[ "${#JAVA_FILES[@]}" -gt 0 ] || { echo "Tidak ada source .java di $PROJ/src" >&2; exit 1; }
javac --release 8 -encoding UTF-8 -cp "$ANDROID_JAR" -d "$BUILD_DIR/classes" "${JAVA_FILES[@]}"

# 4. Dex.
mkdir -p "$BUILD_DIR/dex"
(cd "$BUILD_DIR/classes" && jar cf "$BUILD_DIR/classes.jar" .)
d8 --lib "$ANDROID_JAR" --output "$BUILD_DIR/dex" "$BUILD_DIR/classes.jar"

# 5. Masukkan dex ke APK.
cp "$UNSIGNED" "$BUILD_DIR/app-dex.apk"
(cd "$BUILD_DIR/dex" && zip -q -r "$BUILD_DIR/app-dex.apk" classes.dex)

# 6. Align dan sign.
ALIGNED="$BUILD_DIR/app-aligned.apk"
zipalign -f -p 4 "$BUILD_DIR/app-dex.apk" "$ALIGNED"
apksigner sign --ks "$KEYSTORE" --ks-key-alias "$ALIAS" \
  --ks-pass "pass:$STOREPASS" --key-pass "pass:$KEYPASS" \
  --out "$OUT" "$ALIGNED"

# 7. Verifikasi.
echo "--- aapt2 dump badging ---"
aapt2 dump badging "$OUT" | head -8
echo "--- apksigner verify ---"
apksigner verify --verbose "$OUT"
echo "--- ukuran ---"
du -h "$OUT"
echo "APK jadi: $OUT"
