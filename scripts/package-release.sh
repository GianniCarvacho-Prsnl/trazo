#!/bin/bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$PROJECT_DIR"

if [[ $# -gt 1 || ( $# -eq 1 && "$1" != "--skip-build" ) ]]; then
    printf 'Uso: bash scripts/package-release.sh [--skip-build]\n' >&2
    exit 1
fi
if [[ "${1:-}" == "--skip-build" ]]; then
    APP_DIR="$PROJECT_DIR/build/Trazo.app"
else
    bash scripts/build-app.sh --universal
    APP_DIR="$PROJECT_DIR/build/universal/Trazo.app"
fi

VERSION=$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' Resources/Info.plist)
if ! cmp -s Resources/Info.plist "$APP_DIR/Contents/Info.plist"; then
    echo "Falta la app o sus metadatos están desactualizados. Ejecuta bash scripts/package-release.sh." >&2
    exit 1
fi
ARCHITECTURES=$(lipo -archs "$APP_DIR/Contents/MacOS/Trazo")
case "$ARCHITECTURES" in
    arm64) ARCHITECTURE=arm64 ;;
    x86_64) ARCHITECTURE=x86_64 ;;
    "arm64 x86_64"|"x86_64 arm64") ARCHITECTURE=universal ;;
    *) printf 'Arquitectura no reconocida: %s\n' "$ARCHITECTURES" >&2; exit 1 ;;
esac

codesign --verify --all-architectures --strict "$APP_DIR"
RELEASE_DIR="$PROJECT_DIR/build/releases"
mkdir -p "$RELEASE_DIR"
STAGE=$(mktemp -d "$RELEASE_DIR/.package.XXXXXXXX")
trap 'rm -rf "$STAGE"' EXIT
cd "$STAGE"
NAME="Trazo-v${VERSION}-macos-${ARCHITECTURE}"
mkdir volume
ditto --norsrc "$APP_DIR" volume/Trazo.app
ln -s /Applications volume/Applications
ditto -c -k --norsrc --keepParent volume/Trazo.app "$NAME.zip"
hdiutil create -volname Trazo -srcfolder volume -fs HFS+ -format UDZO "$NAME.dmg"
if [[ -n "${TRAZO_SIGN_IDENTITY:-}" ]]; then
    codesign --verify -R 'anchor apple generic and certificate leaf[field.1.2.840.113635.100.6.1.13] exists' volume/Trazo.app
    codesign --sign "$TRAZO_SIGN_IDENTITY" --timestamp "$NAME.dmg"
    codesign --verify "$NAME.dmg"
fi
hdiutil verify -quiet "$NAME.dmg"
ditto -x -k "$NAME.zip" extracted
codesign --verify --all-architectures --strict extracted/Trazo.app
diff -qr volume/Trazo.app extracted/Trazo.app
for file in "$NAME.dmg" "$NAME.zip"; do
    shasum -a 256 "$file" > "$file.sha256"
done
mv "$NAME.dmg" "$NAME.dmg.sha256" "$NAME.zip" "$NAME.zip.sha256" "$RELEASE_DIR/"
printf '\nPaquetes preparados en %s\n' "$RELEASE_DIR"
