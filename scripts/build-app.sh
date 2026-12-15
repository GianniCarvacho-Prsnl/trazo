#!/bin/bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$PROJECT_DIR"
export CLANG_MODULE_CACHE_PATH="$PROJECT_DIR/.build/module-cache"
export SWIFTPM_MODULECACHE_OVERRIDE="$PROJECT_DIR/.build/module-cache"

if [[ $# -gt 1 || ( $# -eq 1 && "$1" != "--universal" ) ]]; then
    echo "Uso: bash scripts/build-app.sh [--universal]" >&2
    exit 1
fi

output="$PROJECT_DIR/build"
architectures=("$(uname -m)")
if [[ "${1:-}" == "--universal" ]]; then
    output="$output/universal"
    architectures=(arm64 x86_64)
fi

mkdir -p "$output"
stage=$(mktemp -d "$output/.trazo-build.XXXXXXXX")
destination="$output/Trazo.app"
cleanup() {
    if [[ -e "$stage/previous.app" && ! -e "$destination" ]]; then
        mv "$stage/previous.app" "$destination" || return 1
    fi
    rm -rf "$stage"
}
trap cleanup EXIT
app="$stage/Trazo.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
plutil -lint Resources/Info.plist
cp Resources/Info.plist "$app/Contents/"
cp Resources/Trazo.icns LICENSE "$app/Contents/Resources/"

# Build each slice separately so SwiftPM uses the same build system on both Macs.
flags=(-c release --disable-sandbox --cache-path .build/cache --config-path .build/configuration
       --security-path .build/security --manifest-cache local)
binaries=()
for arch in "${architectures[@]}"; do
    swift build "${flags[@]}" --arch "$arch" --product Trazo
    bin_path=$(swift build "${flags[@]}" --arch "$arch" --show-bin-path)
    binaries+=("$bin_path/Trazo")
done
executable="$app/Contents/MacOS/Trazo"
if [[ ${#binaries[@]} -eq 1 ]]; then
    cp "${binaries[0]}" "$executable"
else
    lipo -create "${binaries[@]}" -output "$executable"
fi
lipo "$executable" -verify_arch "${architectures[@]}"

sign_args=(--sign -)
if [[ -n "${TRAZO_SIGN_IDENTITY:-}" ]]; then
    sign_args=(--sign "$TRAZO_SIGN_IDENTITY" --timestamp)
fi
codesign --force --options runtime "${sign_args[@]}" "$app"
codesign --verify --strict --all-architectures "$app"

# Replace the complete bundle only after the new one passes verification.
if [[ -e "$destination" ]]; then
    mv "$destination" "$stage/previous.app"
fi
mv "$app" "$destination"
printf '\nAplicación creada: %s\n' "$destination"
