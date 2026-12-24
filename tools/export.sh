#!/bin/sh
# Exports the game for web, Windows, Linux, macOS and Android into build/ and
# prepares a zip per desktop/web platform and an APK for Android. Needs the export
# templates of Godot installed, and for Android the SDK and a release keystore
# (see docs/publishing.md).
# Usage: tools/export.sh [Web|Windows|Linux|macOS|Android ...]
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT:-godot}"
PRESETS="${*:-Web Windows Linux macOS Android}"
cd "$ROOT/game"
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
for preset in $PRESETS; do
	case "$preset" in
		Web) dir=web ;;
		Windows) dir=windows ;;
		Linux) dir=linux ;;
		macOS) dir=macos ;;
		Android) dir=android ;;
		*) echo "Unknown platform: $preset" >&2; exit 1 ;;
	esac
	rm -rf "$ROOT/build/$dir"
	mkdir -p "$ROOT/build/$dir"
	echo "== $preset"
	"$GODOT" --headless --path . --export-release "$preset"
	# The licence and credit texts travel with every version.
	if [ "$dir" = android ]; then
		cp "$ROOT/build/android/ProtocoloKeter.apk" "$ROOT/build/protocolo-keter-android.apk"
		echo "   build/protocolo-keter-android.apk"
		continue
	fi
	if [ "$dir" != macos ]; then
		cp "$ROOT/LICENSE" "$ROOT/LICENSE-CONTENT" "$ROOT/CREDITS.md" "$ROOT/build/$dir/" 2>/dev/null || true
		cp "$ROOT/game/assets/typeface/OFL.txt" "$ROOT/build/$dir/OFL-GoogleSansFlex.txt" 2>/dev/null || true
	fi
	if [ "$dir" = macos ]; then
		cp "$ROOT/build/macos/ProtocoloKeter.zip" "$ROOT/build/protocolo-keter-macos.zip"
		python3 -c 'import sys, zipfile; z = zipfile.ZipFile(sys.argv[1], "a"); [z.write(f, f.rsplit("/", 1)[-1]) for f in sys.argv[2:]]' \
			"$ROOT/build/protocolo-keter-macos.zip" "$ROOT/LICENSE" "$ROOT/LICENSE-CONTENT" "$ROOT/CREDITS.md" "$ROOT/game/assets/typeface/OFL.txt"
	else
		python3 -c 'import shutil, sys; shutil.make_archive(sys.argv[1], "zip", sys.argv[2])' \
			"$ROOT/build/protocolo-keter-$dir" "$ROOT/build/$dir"
	fi
	echo "   build/protocolo-keter-$dir.zip"
done
