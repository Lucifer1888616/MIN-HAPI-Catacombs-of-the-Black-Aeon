#!/usr/bin/env bash
# Exports the Linux release and packs a portable archive.
#   tools/build.sh              (or GODOT=/path/to/godot tools/build.sh)
set -euo pipefail
cd "$(dirname "$0")/.."

GODOT="${GODOT:-$(command -v godot4 || command -v godot || true)}"
if [ -z "$GODOT" ]; then
	echo "Godot 4 not found. Install it or set GODOT=/path/to/Godot_v4.x_linux.x86_64" >&2
	exit 1
fi
VERSION="$("$GODOT" --version | cut -d. -f1-3 | sed 's/\.official.*//')"
TEMPLATES="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates"
if ! ls "$TEMPLATES"/"${VERSION%.official}"*/linux_release.x86_64 >/dev/null 2>&1; then
	echo "Linux export templates for Godot $VERSION are missing under $TEMPLATES." >&2
	echo "In the editor: Editor > Manage Export Templates > Download and Install." >&2
	exit 1
fi

OUT=builds/linux
rm -rf "$OUT"
mkdir -p "$OUT"
"$GODOT" --headless --path . --import
"$GODOT" --headless --path . --export-release "Linux" "$OUT/MinHapi.x86_64"
test -s "$OUT/MinHapi.x86_64" && test -s "$OUT/MinHapi.pck" || { echo "Export failed." >&2; exit 1; }
chmod +x "$OUT/MinHapi.x86_64"

# The check runs from an empty folder, so it can only see what is inside the package.
SMOKE="$(mktemp -d)"
cp tools/smoke_packed.gd "$SMOKE/smoke.gd"
(cd "$SMOKE" && HOME="$SMOKE" XDG_DATA_HOME="$SMOKE" timeout 120 "$GODOT" --headless --fixed-fps 60 \
	--main-pack "$OLDPWD/$OUT/MinHapi.pck" -s "$SMOKE/smoke.gd") || { echo "The packaged game failed its check." >&2; exit 1; }
rm -rf "$SMOKE"

cp tools/MinHapi.sh README.md LICENSES.md CREDITS.md CHANGELOG.md "$OUT/"
mkdir -p "$OUT/licenses"
cp assets/fonts/OFL-*.txt "$OUT/licenses/"
"$GODOT" --headless --path . --script res://tools/licenses.gd -- "$PWD/$OUT/licenses/Godot.txt"
chmod +x "$OUT/MinHapi.sh"

tar -czf builds/MinHapi-linux-x86_64.tar.gz -C builds --transform 's,^linux,MinHapi,' linux
echo "Built builds/MinHapi-linux-x86_64.tar.gz"

# Optional single-file AppImage. Set APPIMAGETOOL (and APPIMAGE_RUNTIME to build offline).
APPIMAGETOOL="${APPIMAGETOOL:-$(command -v appimagetool || true)}"
if [ -z "$APPIMAGETOOL" ]; then
	echo "appimagetool not found: skipping the AppImage (see https://github.com/AppImage/appimagetool)."
	exit 0
fi
APPDIR="$(mktemp -d)/MinHapi.AppDir"
mkdir -p "$APPDIR/usr/bin" "$APPDIR/usr/share/licenses/min-hapi"
cp "$OUT/MinHapi.x86_64" "$OUT/MinHapi.pck" "$APPDIR/usr/bin/"
cp "$OUT/README.md" "$OUT/LICENSES.md" "$OUT/CREDITS.md" "$OUT"/licenses/* "$APPDIR/usr/share/licenses/min-hapi/"
cp assets/religious/icon.png "$APPDIR/min-hapi.png"
cp assets/religious/icon.png "$APPDIR/.DirIcon"
cat > "$APPDIR/min-hapi.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=MIN-HAPI: Catacombs of the Black Aeon
Exec=MinHapi.x86_64
Icon=min-hapi
Categories=Game;RolePlaying;
Terminal=false
DESKTOP
cat > "$APPDIR/AppRun" <<'APPRUN'
#!/bin/sh
exec "$(dirname "$(readlink -f "$0")")/usr/bin/MinHapi.x86_64" "$@"
APPRUN
chmod +x "$APPDIR/AppRun" "$APPDIR/usr/bin/MinHapi.x86_64"
rm -f builds/MinHapi-x86_64.AppImage
ARCH=x86_64 APPIMAGE_EXTRACT_AND_RUN=1 "$APPIMAGETOOL" --no-appstream \
	${APPIMAGE_RUNTIME:+--runtime-file "$APPIMAGE_RUNTIME"} "$APPDIR" builds/MinHapi-x86_64.AppImage >/dev/null
rm -rf "$(dirname "$APPDIR")"
echo "Built builds/MinHapi-x86_64.AppImage"
