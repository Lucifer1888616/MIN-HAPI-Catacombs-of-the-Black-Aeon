#!/usr/bin/env bash
# Builds the Linux, Windows and macOS downloads into downloads/.
# Needs Godot's official export templates for all three, and everything tools/build.sh needs.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-$(command -v godot4 || command -v godot)}"

tools/build.sh
test -s builds/MinHapi-x86_64.AppImage || { echo "No AppImage: set APPIMAGETOOL." >&2; exit 1; }

rm -rf builds/windows builds/macos
mkdir -p builds/windows/licenses builds/macos/MinHapi/licenses downloads
touch downloads/.gdignore
"$GODOT" --headless --path . --export-release "Windows" builds/windows/MinHapi.exe
"$GODOT" --headless --path . --export-release "macOS" builds/macos/MinHapi.zip
test -s builds/windows/MinHapi.exe && test -s builds/macos/MinHapi.zip || { echo "Export failed." >&2; exit 1; }

# The licences travel with every copy.
"$GODOT" --headless --path . --script res://tools/licenses.gd -- "$PWD/builds/windows/licenses/Godot.txt"
cp assets/fonts/OFL-*.txt builds/windows/licenses/
cp README.md LICENSES.md CREDITS.md builds/windows/
cp builds/windows/licenses/* builds/macos/MinHapi/licenses/
cp LICENSES.md CREDITS.md builds/macos/MinHapi/

(cd builds/windows && rm -f ../../downloads/MinHapi-windows-x86_64.zip && zip -qr -9 ../../downloads/MinHapi-windows-x86_64.zip .)
# Add to Godot's own zip, which already holds the app with its permissions.
cp builds/macos/MinHapi.zip downloads/MinHapi-macos-universal.zip
(cd builds/macos && zip -qr -9 ../../downloads/MinHapi-macos-universal.zip MinHapi)
cp builds/MinHapi-x86_64.AppImage downloads/MinHapi-linux-x86_64.AppImage
chmod +x downloads/MinHapi-linux-x86_64.AppImage
(cd downloads && sha256sum MinHapi-* > SHA256SUMS.txt)
ls -l downloads
