#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

VERSION="$(
  sed -n 's/^version:[[:space:]]*\([^+[:space:]]*\).*/\1/p' pubspec.yaml |
    head -n 1
)"
VERSION="${VERSION:-0.0.0}"

ARCH="x86_64"
OUTPUT_DIR=""
DEST_DIR=""
COPY_TO_DESKTOP=1
SKIP_BUILD=0
SKIP_ANDROID=0
SKIP_APPIMAGE=0

usage() {
  cat <<'EOF'
Uso: ./tool/build_release.sh [opções]

Gera o APK Android release e a AppImage Linux x86_64 do Detium, reúne os
artefatos em build/dist e copia ambos para a pasta build da Área de trabalho.

Opções:
  --skip-build         Reaproveita os builds já existentes (não roda Flutter)
  --skip-android       Não gera/copia o APK Android
  --skip-appimage      Não gera/copia a AppImage Linux
  -o, --output-dir DIR Pasta local dos artefatos (padrão: build/dist)
  -d, --dest DIR       Diretório de cópia (padrão: <Área de trabalho>/build)
  --no-copy            Não copia os artefatos para a Área de trabalho
  -h, --help           Mostra esta ajuda

Variáveis de ambiente:
  FLUTTER_BIN          Caminho do executável do Flutter
  APPIMAGETOOL         Caminho de um appimagetool já baixado
EOF
}

while (($# > 0)); do
  case "$1" in
    --skip-build)
      SKIP_BUILD=1
      shift
      ;;
    --skip-android)
      SKIP_ANDROID=1
      shift
      ;;
    --skip-appimage)
      SKIP_APPIMAGE=1
      shift
      ;;
    -o | --output-dir)
      if (($# < 2)); then
        echo "Erro: faltou o diretório após $1." >&2
        usage >&2
        exit 2
      fi
      OUTPUT_DIR="$2"
      shift 2
      ;;
    -d | --dest)
      if (($# < 2)); then
        echo "Erro: faltou o diretório após $1." >&2
        usage >&2
        exit 2
      fi
      DEST_DIR="$2"
      COPY_TO_DESKTOP=1
      shift 2
      ;;
    --no-copy)
      COPY_TO_DESKTOP=0
      shift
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

if ((SKIP_ANDROID == 1 && SKIP_APPIMAGE == 1)); then
  echo "Erro: não há nada para gerar com --skip-android e --skip-appimage juntos." >&2
  exit 2
fi

OUTPUT_DIR="${OUTPUT_DIR:-build/dist}"
mkdir -p "$OUTPUT_DIR"
OUTPUT_DIR="$(cd -- "$OUTPUT_DIR" && pwd)"

FLUTTER_BIN="${FLUTTER_BIN:-}"
if [[ -z "$FLUTTER_BIN" ]]; then
  if command -v flutter >/dev/null 2>&1; then
    FLUTTER_BIN="$(command -v flutter)"
  elif [[ -x "${HOME}/development/flutter/bin/flutter" ]]; then
    FLUTTER_BIN="${HOME}/development/flutter/bin/flutter"
  else
    FLUTTER_BIN=""
  fi
fi

ARTIFACTS=()

if ((SKIP_ANDROID == 0)); then
  if ((SKIP_BUILD == 0)); then
    if [[ -z "$FLUTTER_BIN" ]]; then
      echo "Erro: Flutter não encontrado no PATH nem em ~/development/flutter/bin/flutter." >&2
      exit 1
    fi
    "$FLUTTER_BIN" build apk --release
  fi

  APK_SOURCE="build/app/outputs/flutter-apk/app-release.apk"
  if [[ ! -f "$APK_SOURCE" ]]; then
    echo "Erro: APK release ausente em $APK_SOURCE. Rode sem --skip-build." >&2
    exit 1
  fi
  APK_ARTIFACT="$OUTPUT_DIR/Detium-${VERSION}.apk"
  install -m 0644 "$APK_SOURCE" "$APK_ARTIFACT"
  ARTIFACTS+=("$APK_ARTIFACT")
  echo "APK gerado: $APK_ARTIFACT ($(du -h "$APK_ARTIFACT" | cut -f1))"
fi

if ((SKIP_APPIMAGE == 0)); then
  APPIMAGE_ARGS=(
    --output "build/Detium-${VERSION}-${ARCH}.AppImage"
  )
  if ((SKIP_BUILD == 1)); then
    APPIMAGE_ARGS+=(--skip-build)
  fi
  "$ROOT_DIR/tool/build_appimage.sh" "${APPIMAGE_ARGS[@]}"

  APPIMAGE_SOURCE="build/Detium-${VERSION}-${ARCH}.AppImage"
  if [[ ! -f "$APPIMAGE_SOURCE" ]]; then
    echo "Erro: AppImage ausente em $APPIMAGE_SOURCE." >&2
    exit 1
  fi
  APPIMAGE_ARTIFACT="$OUTPUT_DIR/$(basename -- "$APPIMAGE_SOURCE")"
  install -m 0755 "$APPIMAGE_SOURCE" "$APPIMAGE_ARTIFACT"
  ARTIFACTS+=("$APPIMAGE_ARTIFACT")
fi

if ((COPY_TO_DESKTOP == 1)); then
  if [[ -z "$DEST_DIR" ]] && command -v xdg-user-dir >/dev/null 2>&1; then
    CANDIDATE="$(xdg-user-dir DESKTOP 2>/dev/null || true)"
    if [[ -n "$CANDIDATE" && "$CANDIDATE" != "$HOME" && -d "$CANDIDATE" ]]; then
      DEST_DIR="$CANDIDATE/build"
    fi
  fi

  if [[ -z "$DEST_DIR" ]]; then
    for CANDIDATE in \
      "$HOME/Área de trabalho" \
      "$HOME/Área de Trabalho" \
      "$HOME/Desktop"; do
      if [[ -d "$CANDIDATE" ]]; then
        DEST_DIR="$CANDIDATE/build"
        break
      fi
    done
  fi

  if [[ -z "$DEST_DIR" ]]; then
    echo "Erro: Área de trabalho não encontrada. Use --dest DIR ou --no-copy." >&2
    exit 1
  fi

  mkdir -p "$DEST_DIR"
  for ARTIFACT in "${ARTIFACTS[@]}"; do
    install -m 0755 "$ARTIFACT" "$DEST_DIR/$(basename -- "$ARTIFACT")"
    echo "Artefato copiado para: $DEST_DIR/$(basename -- "$ARTIFACT")"
  done
fi
