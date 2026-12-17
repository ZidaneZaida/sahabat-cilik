#!/usr/bin/env bash
set -euo pipefail

FLUTTER_VERSION="${FLUTTER_VERSION:-3.47.8}"
FLUTTER_DIR="${FLUTTER_DIR:-$HOME/flutter}"

# Tingkatkan batas file descriptor bila diizinkan lingkungan
ulimit -n 65536 2>/dev/null || true

if ! command -v flutter >/dev/null 2>&1; then
  if [ ! -d "$FLUTTER_DIR" ]; then
    echo "==> Mengunduh Flutter SDK ${FLUTTER_VERSION}..."
    git clone --depth 1 --branch "$FLUTTER_VERSION" https://github.com/flutter/flutter.git "$FLUTTER_DIR" \
      || git clone --depth 1 --branch stable https://github.com/flutter/flutter.git "$FLUTTER_DIR"
  fi
  export PATH="$FLUTTER_DIR/bin:$PATH"
  git config --global --add safe.directory "$FLUTTER_DIR" || true
fi

export CI=true

echo "==> Versi Flutter:"
flutter --version

echo "==> Mengaktifkan target Web & mengambil dependensi..."
flutter config --no-analytics --enable-web
flutter pub get

echo "==> Membangun Flutter Web (release, bundel lokal tanpa CDN)..."
flutter build web --release --no-web-resources-cdn

echo "==> Build Web selesai di build/web"
