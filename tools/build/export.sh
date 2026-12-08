#!/usr/bin/env bash
# Build Tegola for itch.io: Windows, Linux and macOS zips in build/exports/.
#
#   tools/build/export.sh [version]
#
# version defaults to application/config/version in project.godot. Set
# GODOT to use a specific binary; otherwise a `godot` on PATH, then the
# Flathub Godot, is used. Needs the
# export templates matching the editor version (Editor > Manage Export
# Templates).
set -euo pipefail

root="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$root"

version="${1:-$(sed -n 's/^config\/version="\(.*\)"$/\1/p' project.godot)}"
version="${version:-$(git describe --tags --always --dirty)}"

if [[ -n "${GODOT:-}" ]]; then
	read -r -a godot <<<"$GODOT"
elif command -v godot >/dev/null; then
	godot=(godot)
elif flatpak info org.godotengine.Godot >/dev/null 2>&1; then
	godot=(flatpak run org.godotengine.Godot)
else
	echo "No Godot found: set GODOT=/path/to/godot" >&2
	exit 1
fi

if [[ ! -f export_presets.cfg ]]; then
	cp tools/build/export_presets.template.cfg export_presets.cfg
	echo "Created export_presets.cfg from the template."
fi

rm -rf build/stage
mkdir -p build/stage/{windows,linux,macos} build/exports

# Import once so a fresh clone has .godot/ before exporting.
"${godot[@]}" --headless --path "$root" --import >/dev/null

"${godot[@]}" --headless --path "$root" --export-release "Windows" build/stage/windows/Tegola.exe
"${godot[@]}" --headless --path "$root" --export-release "Linux" build/stage/linux/Tegola.x86_64
"${godot[@]}" --headless --path "$root" --export-release "macOS" build/stage/macos/Tegola.zip

out="build/exports"
rm -f "$out"/tegola-"$version"-*.zip
(cd build/stage/windows && zip -qr "$root/$out/tegola-$version-windows.zip" .)
(cd build/stage/linux && chmod +x Tegola.x86_64 && zip -qr "$root/$out/tegola-$version-linux.zip" .)
# Godot already zips the .app with its permissions intact: copy, don't rezip.
cp build/stage/macos/Tegola.zip "$out/tegola-$version-macos.zip"

ls -lh "$out"/tegola-"$version"-*.zip
