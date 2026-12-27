#!/bin/bash
# Run on macOS with Godot 4.8 stable and its macOS export template.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
engine="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
if [[ ! -x "$engine" ]]; then engine="$(command -v godot || true)"; fi
if [[ ! -x "$engine" ]]; then echo '请用 GODOT 指定 Godot 4.8 可执行文件' >&2; exit 1; fi
if [[ ! $("$engine" --version) == 4.8.stable* ]]; then echo "需要 Godot 4.8 stable。" >&2; exit 1; fi
mkdir -p dist/checks .downloads
if [[ ! -d game/assets ]]; then
    archive="${ASSETS:-$root/.downloads/NorthHaidian-v1.1.0-assets.zip}"
    if [[ ! -f "$archive" ]]; then
        curl --fail --location 'https://github.com/Senrian/NorthHaidian/releases/download/v1.1.0/NorthHaidian-v1.1.0-assets.zip' -o "$archive"
    fi
    echo "0ae2d1940cd4b92c0630de7213098b85f04d8a536645ca6e863179afc6ee35a4  $archive" | shasum -a 256 -c -
    unzip -q "$archive" 'assets/*' -d game
fi
for part in streets.scn west_land.bin scenery/115.bin; do
    [[ -s "game/assets/$part" ]] || { echo "资源缺失 $part" >&2; exit 1; }
done
stage="$(mktemp -d "$root/dist/macos.XXXXXX")"
app="$stage/NorthHaidian.app"
log="$root/dist/checks"
run_check() {
    local file="$log/$1.log"
    shift
    if ! "$@" >"$file" 2>&1 || grep -Eq '^((SCRIPT |SHADER )?ERROR:|\[FAIL\])' "$file"; then
        grep -E -A2 '^((SCRIPT |SHADER )?ERROR:|\[FAIL\])' "$file" | head -50 || true
        tail -10 "$file"
        echo "$file" >&2
        return 1
    fi
    echo "通过 $file"
}
run_check import-mac "$engine" --headless --path "$root/game" --import
run_check export-mac "$engine" --headless --path "$root/game" --export-release macOS "$app"
plist="$app/Contents/Info.plist"
bin="$(plutil -extract CFBundleExecutable raw -o - "$plist")"
exe="$app/Contents/MacOS/$bin"
ver="$(plutil -extract CFBundleShortVersionString raw -o - "$plist")"
archive="NorthHaidian-v$ver-macOS-Universal.zip"
plutil -replace CFBundleDisplayName -string '海淀北部漫游 · 园林与山谷' "$plist"
plutil -replace CFBundleName -string 'NorthHaidian' "$plist"
# Scope Metal's deferred pipeline loading to this app when launched from Finder.
plutil -insert LSEnvironment -xml '<dict><key>GODOT_MTL_SHADER_LOAD_STRATEGY</key><string>lazy</string></dict>' "$plist"
lipo "$exe" -verify_arch arm64 x86_64
codesign --force --sign - --timestamp=none "$app"
codesign --verify --deep --strict "$app"
run_check mac-lake "$exe" --headless --fixed-fps 60 -- --shots="$log/mac-lake" --lake --lake-test --drive
grep -q 'LakeCheck.*errors \[\]' "$log/mac-lake.log"
for name in map ferry west; do
    run_check "mac-$name" "$exe" --headless --fixed-fps 60 -- --shots="$log/mac-$name" "--$name-test"
done
cp -R docs/credits "$stage/"
cp docs/map-data.md docs/controls.txt "$stage/"
ditto -c -k --norsrc --noextattr "$stage" "$root/dist/$archive"
unzip -tq "$root/dist/$archive"
(cd dist && shasum -a 256 "$archive" | tee "$archive.sha256")
echo "$app"
