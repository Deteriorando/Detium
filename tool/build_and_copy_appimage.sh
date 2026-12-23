#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

DEST_DIR=""
OUTPUT=""
BUILD_ARGS=()

usage() {
  cat <<'EOF'
Uso: ./tool/build_and_copy_appimage.sh [opções]

Gera a AppImage x86_64 do Detium e copia o arquivo para a pasta build da
Área de trabalho (detectada por xdg-user-dir ou pelas pastas usuais
~/Área de trabalho, ~/Área de Trabalho e ~/Desktop).

Opções:
  --skip-build       Reaproveita o último `flutter build linux --release`
  -o, --output PATH  Caminho do arquivo .AppImage gerado em build/
  -d, --dest DIR     Diretório de destino (padrão: <Área de trabalho>/build)
  -h, --help         Mostra esta ajuda
EOF
}

while (($# > 0)); do
  case "$1" in
    --skip-build)
      BUILD_ARGS+=("--skip-build")
      shift
      ;;
    -o | --output)
      if (($# < 2)); then
        echo "Erro: faltou o caminho após $1." >&2
        usage >&2
        exit 2
      fi
      OUTPUT="$2"
      BUILD_ARGS+=("-o" "$2")
      shift 2
      ;;
    -d | --dest)
      if (($# < 2)); then
        echo "Erro: faltou o diretório após $1." >&2
        usage >&2
        exit 2
      fi
      DEST_DIR="$2"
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

"$ROOT_DIR/tool/build_appimage.sh" "${BUILD_ARGS[@]}"

VERSION="$(
  sed -n 's/^version:[[:space:]]*\([^+[:space:]]*\).*/\1/p' pubspec.yaml |
    head -n 1
)"
VERSION="${VERSION:-0.0.0}"
ARTIFACT="${OUTPUT:-build/Detium-${VERSION}-x86_64.AppImage}"
if [[ ! -f "$ARTIFACT" ]]; then
  echo "Erro: AppImage não encontrada em $ARTIFACT." >&2
  exit 1
fi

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
  echo "Erro: Área de trabalho não encontrada. Use --dest DIR." >&2
  exit 1
fi

mkdir -p "$DEST_DIR"
DEST_FILE="$DEST_DIR/$(basename -- "$ARTIFACT")"
install -m 0755 "$ARTIFACT" "$DEST_FILE"
echo "AppImage copiada para: $DEST_FILE"
