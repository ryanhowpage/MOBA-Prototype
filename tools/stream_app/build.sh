#!/bin/sh
# Builds RelayStream.exe (Windows, no console window) into tools/stream_app/build/.
# Needs Go 1.26+; llvm-windres (or windres) only to refresh the icon and version.
set -e
cd "$(dirname "$0")"
for w in llvm-windres llvm-windres-18; do
	if command -v $w >/dev/null 2>&1; then $w --target=pe-x86-64 -O coff app.rc -o rsrc_windows_amd64.syso; break; fi
done
# The Voyager portraits for the overlay come from the game's own art.
rm -rf overlay/portraits
mkdir -p overlay/portraits build
cp ../../art/portraits_broadcast/*.png overlay/portraits/
GOOS=windows GOARCH=amd64 CGO_ENABLED=0 go build -trimpath -ldflags "-H windowsgui -s -w" -o build/RelayStream.exe .
ls -l build/RelayStream.exe
