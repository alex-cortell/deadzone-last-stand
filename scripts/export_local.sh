#!/bin/sh
set -eu

if [ "$#" -lt 1 ] || [ "$#" -gt 2 ] || { [ "$#" -eq 2 ] && [ "$2" != "--archives" ]; }; then
	printf '%s\n' "Usage: sh scripts/export_local.sh /path/to/godot [--archives]" >&2
	exit 2
fi

godot=$1
project=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
build_root="$project/build"
mkdir -p "$build_root"
touch "$build_root/.gdignore"
output=$(mktemp -d "$build_root/local.XXXXXX")
mkdir -p "$output/windows" "$output/linux"

printf 'Build output: %s\n' "$output"
if ! "$godot" --headless --path "$project" --editor --import >"$output/import.log" 2>&1 ||
	grep -Eq 'SCRIPT ERROR|Parse Error' "$output/import.log"; then
	cat "$output/import.log"
	exit 1
fi

export_build() {
	preset=$1
	destination=$2
	log=$3
	if ! "$godot" --headless --path "$project" --export-release "$preset" "$destination" >"$log" 2>&1 ||
		grep -q 'ERROR:' "$log"; then
		cat "$log"
		return 1
	fi
	printf 'Exported %s\n' "$destination"
}

result=0
export_build 'macOS Local' "$output/Deadzone.app" "$output/macos-export.log" || result=1
export_build 'Windows x64 Local' "$output/windows/Deadzone.exe" "$output/windows-export.log" || result=1
export_build 'Linux x64 Local' "$output/linux/Deadzone.x86_64" "$output/linux-export.log" || result=1
if [ "$result" -eq 0 ] && [ "${2:-}" = "--archives" ]; then
	mkdir -p "$output/server-linux" "$output/server-macos"
	export_build 'Linux x64 Dedicado' "$output/server-linux/DeadzoneServer.x86_64" "$output/server-linux-export.log"
	export_build 'macOS Dedicado' "$output/server-macos/DeadzoneServer.app" "$output/server-macos-export.log"
	(
		cd "$output"
		# The official template is universal. Keep its original bundle and
		# make architecture-specific downloads from signed sibling copies.
		staging=$(mktemp -d "${TMPDIR:-/tmp}/deadzone-slices.XXXXXX")
		trap 'rm -rf "$staging"' EXIT
		for arch in arm64 x86_64; do
			slice="$staging/$arch/Deadzone.app"
			mkdir -p "$staging/$arch"
			ditto Deadzone.app "$slice"
			executable=$(find "$slice/Contents/MacOS" -type f -print)
			lipo "$executable" -thin "$arch" -output "$executable.thin"
			chmod +x "$executable.thin"
			mv "$executable.thin" "$executable"
			codesign --force --deep --sign - "$slice"
			codesign --verify --deep --strict "$slice"
			ditto -c -k --sequesterRsrc --keepParent "$slice" "DEADZONE-macOS-$arch.zip"
		done
		zip -q -9 -r DEADZONE-Windows-x86_64.zip windows
		zip -q -9 -r DEADZONE-Linux-x86_64.zip linux
		zip -q -9 -r DEADZONE-Servidor-Linux-x86_64.zip server-linux
		ditto -c -k --sequesterRsrc --keepParent server-macos/DeadzoneServer.app DEADZONE-Servidor-macOS.zip
	)
fi
exit "$result"
