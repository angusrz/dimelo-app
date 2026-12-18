#!/bin/bash
# Compila Dímelo y deja build/Dimelo.app lista.
#   ./build.sh               compila
#   ./build.sh --instalar    además la instala en /Applications (reemplaza la anterior) y la abre
set -euo pipefail
cd "$(dirname "$0")"

APP="build/Dimelo.app"
BUNDLE_ID="local.dimelo"
DESTINO="${DIMELO_DESTINO:-/Applications}"
INSTALAR=0
for arg in "$@"; do
    case "$arg" in
        --instalar) INSTALAR=1 ;;
        *) echo "Opción desconocida: $arg (usá --instalar)"; exit 1 ;;
    esac
done

echo "▸ Compilando…"
swift build -c release --product Dimelo
BIN="$(swift build -c release --show-bin-path)/Dimelo"

echo "▸ Armando Dimelo.app…"
STAGE_DIR="$(mktemp -d "${TMPDIR:-/tmp}/dimelo-build.XXXXXX")"
trap 'rm -rf "$STAGE_DIR"' EXIT
STAGE="${STAGE_DIR}/Dimelo.app"
mkdir -p "${STAGE}/Contents/MacOS" "${STAGE}/Contents/Resources"
cp "$BIN" "${STAGE}/Contents/MacOS/Dimelo"
cp Support/Info.plist "${STAGE}/Contents/Info.plist"
if [[ -f Support/Dimelo.icns ]]; then
    cp Support/Dimelo.icns "${STAGE}/Contents/Resources/Dimelo.icns"
    /usr/libexec/PlistBuddy -c "Add :CFBundleIconFile string Dimelo" "${STAGE}/Contents/Info.plist"
fi

echo "▸ Firmando (firma local, sin cuenta de Apple)…"
xattr -cr "$STAGE"
codesign --force --sign - --timestamp=none "$STAGE"
codesign --verify "$STAGE"

rm -rf "$APP"
if [[ $INSTALAR == 0 ]]; then
    mkdir -p build
    ditto --noextattr --norsrc "$STAGE" "$APP"
    echo "✓ Listo: $(pwd)/${APP}"
    exit 0
fi

echo "▸ Instalando en ${DESTINO}…"
if pgrep -xq Dimelo; then
    osascript -e "tell application id \"$BUNDLE_ID\" to quit" >/dev/null 2>&1 || true
    for _ in $(seq 1 20); do pgrep -xq Dimelo || break; sleep 0.5; done
fi
mkdir -p "$DESTINO"
rm -rf "${DESTINO}/Dimelo.app"
ditto "$STAGE" "${DESTINO}/Dimelo.app"
codesign --verify "${DESTINO}/Dimelo.app"
[[ -z "${DIMELO_NO_ABRIR:-}" ]] && open "${DESTINO}/Dimelo.app"
echo "✓ Instalada: ${DESTINO}/Dimelo.app"
