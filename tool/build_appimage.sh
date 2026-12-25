#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

ARCH="x86_64"
HOST_ARCH="$(uname -m)"
if [[ "$HOST_ARCH" != "x86_64" ]]; then
  echo "Erro: o build de AppImage deste projeto exige host x86_64 (atual: $HOST_ARCH)." >&2
  exit 1
fi

SKIP_BUILD=0
OUTPUT=""

usage() {
  cat <<'EOF'
Uso: ./tool/build_appimage.sh [opções]

Gera uma AppImage x86_64 do Detium a partir do bundle Linux release.

Opções:
  --skip-build       Reaproveita o último `flutter build linux --release`
  -o, --output PATH  Caminho do arquivo .AppImage de saída
  -h, --help         Mostra esta ajuda

Variáveis de ambiente:
  FLUTTER_BIN        Caminho do executável do Flutter
  APPIMAGETOOL       Caminho de um appimagetool já baixado
EOF
}

while (($# > 0)); do
  case "$1" in
    --skip-build)
      SKIP_BUILD=1
      shift
      ;;
    -o | --output)
      if (($# < 2)); then
        echo "Erro: faltou o caminho após $1." >&2
        usage >&2
        exit 2
      fi
      OUTPUT="$2"
      shift 2
      ;;
    -h | --help)
      usage
      exit 0
      ;;
    *)
      echo "Erro: opção desconhecida: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

VERSION="$(
  sed -n 's/^version:[[:space:]]*\([^+[:space:]]*\).*/\1/p' pubspec.yaml |
    head -n 1
)"
VERSION="${VERSION:-0.0.0}"
OUTPUT="${OUTPUT:-build/Detium-${VERSION}-${ARCH}.AppImage}"
mkdir -p "$(dirname -- "$OUTPUT")"
OUTPUT="$(cd -- "$(dirname -- "$OUTPUT")" && pwd)/$(basename -- "$OUTPUT")"

if ((SKIP_BUILD == 0)); then
  FLUTTER_BIN="${FLUTTER_BIN:-}"
  if [[ -z "$FLUTTER_BIN" ]]; then
    if command -v flutter >/dev/null 2>&1; then
      FLUTTER_BIN="$(command -v flutter)"
    elif [[ -x "${HOME}/development/flutter/bin/flutter" ]]; then
      FLUTTER_BIN="${HOME}/development/flutter/bin/flutter"
    else
      echo "Erro: Flutter não encontrado no PATH nem em ~/development/flutter/bin/flutter." >&2
      exit 1
    fi
  fi
  "$FLUTTER_BIN" build linux --release
fi

BUNDLE="$ROOT_DIR/build/linux/x64/release/bundle"
if [[ ! -x "$BUNDLE/detium" || ! -d "$BUNDLE/lib" || ! -d "$BUNDLE/data" ]]; then
  echo "Erro: bundle Linux ausente em $BUNDLE. Rode sem --skip-build." >&2
  exit 1
fi

PACKAGING_DIR="$ROOT_DIR/packaging/linux"
APPDIR="$ROOT_DIR/build/appimage/Detium.AppDir"
rm -rf "$APPDIR"
mkdir -p \
  "$APPDIR/usr/bin" \
  "$APPDIR/usr/share/applications" \
  "$APPDIR/usr/share/icons/hicolor/512x512/apps"

cp -a "$BUNDLE/." "$APPDIR/usr/bin/"

find_libnotify() {
  local path libdir
  if command -v pkg-config >/dev/null 2>&1; then
    libdir="$(pkg-config --variable=libdir libnotify 2>/dev/null || true)"
    if [[ -n "$libdir" && -e "$libdir/libnotify.so.4" ]]; then
      readlink -f "$libdir/libnotify.so.4"
      return 0
    fi
  fi
  if command -v ldconfig >/dev/null 2>&1; then
    path="$(
      ldconfig -p 2>/dev/null |
        awk '/libnotify\.so\.4[[:space:]]/ && /x86-64/ { print $NF; exit }'
    )"
    if [[ -n "$path" && -e "$path" ]]; then
      readlink -f "$path"
      return 0
    fi
  fi
  for path in \
    /usr/lib/x86_64-linux-gnu/libnotify.so.4 \
    /usr/lib64/libnotify.so.4 \
    /usr/lib/libnotify.so.4; do
    if [[ -e "$path" ]]; then
      readlink -f "$path"
      return 0
    fi
  done
  return 1
}

if ! LIBNOTIFY_PATH="$(find_libnotify)"; then
  echo "Erro: libnotify.so.4 não encontrada. Instale libnotify-dev/libnotify4." >&2
  exit 1
fi
install -m 0644 "$LIBNOTIFY_PATH" "$APPDIR/usr/bin/lib/libnotify.so.4"

install -m 0755 "$PACKAGING_DIR/AppRun" "$APPDIR/AppRun"
install -m 0644 "$PACKAGING_DIR/detium.desktop" "$APPDIR/detium.desktop"
install -m 0644 "$PACKAGING_DIR/detium.desktop" \
  "$APPDIR/usr/share/applications/detium.desktop"
install -m 0644 "$PACKAGING_DIR/detium.png" "$APPDIR/detium.png"
install -m 0644 "$PACKAGING_DIR/detium.png" \
  "$APPDIR/usr/share/icons/hicolor/512x512/apps/detium.png"

download_file() {
  local url="$1"
  local dest="$2"
  local tmp
  mkdir -p "$(dirname -- "$dest")"
  tmp="$(mktemp "$dest.XXXXXX")"
  if command -v curl >/dev/null 2>&1; then
    if ! curl -fL --retry 3 -o "$tmp" "$url"; then
      rm -f "$tmp"
      return 1
    fi
  elif command -v wget >/dev/null 2>&1; then
    if ! wget -qO "$tmp" "$url"; then
      rm -f "$tmp"
      return 1
    fi
  else
    rm -f "$tmp"
    echo "Erro: instale curl ou wget para baixar as ferramentas da AppImage." >&2
    exit 1
  fi
  mv -f "$tmp" "$dest"
}

TOOLS_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/detium"
APPIMAGETOOL="${APPIMAGETOOL:-$TOOLS_DIR/appimagetool-${ARCH}.AppImage}"
if [[ ! -x "$APPIMAGETOOL" ]]; then
  echo "Baixando appimagetool em $APPIMAGETOOL..."
  download_file \
    "https://github.com/AppImage/appimagetool/releases/download/continuous/appimagetool-${ARCH}.AppImage" \
    "$APPIMAGETOOL"
  chmod 0755 "$APPIMAGETOOL"
fi

RUNTIME_FILE="${APPIMAGE_RUNTIME_FILE:-$TOOLS_DIR/runtime-${ARCH}}"
if [[ ! -s "$RUNTIME_FILE" ]]; then
  echo "Baixando runtime type2 em $RUNTIME_FILE..."
  download_file \
    "https://github.com/AppImage/type2-runtime/releases/download/continuous/runtime-${ARCH}" \
    "$RUNTIME_FILE"
  chmod 0644 "$RUNTIME_FILE"
fi

rm -f "$OUTPUT"
echo "Gerando $OUTPUT..."
ARCH="$ARCH" APPIMAGE_EXTRACT_AND_RUN=1 \
  "$APPIMAGETOOL" --no-appstream --runtime-file "$RUNTIME_FILE" "$APPDIR" "$OUTPUT"
chmod +x "$OUTPUT"
echo "AppImage gerada: $OUTPUT ($(du -h "$OUTPUT" | cut -f1))"
