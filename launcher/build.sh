#!/bin/sh
# Builds RelayLauncher.exe (Windows, no console window) into launcher/build/.
# Needs Go 1.26+ and ffmpeg (stream/assets.sh); llvm-windres (or windres) only to refresh the icon/manifest.
set -e
cd "$(dirname "$0")"
if command -v llvm-windres-18 >/dev/null 2>&1; then WINDRES=llvm-windres-18; else WINDRES=${WINDRES:-windres}; fi
if command -v "$WINDRES" >/dev/null 2>&1; then
	"$WINDRES" --target=pe-x86-64 -O coff launcher.rc -o rsrc_windows_amd64.syso
fi
mkdir -p build
GOOS=windows GOARCH=amd64 CGO_ENABLED=0 go build -trimpath -ldflags "-H windowsgui -s -w" -o build/RelayLauncher.exe .
ls -l build/RelayLauncher.exe
# RelaySpectator.exe: the same app for casters (flavor.go), with the streaming
# half (stream/) that only this one carries.
stream/assets.sh
GOOS=windows GOARCH=amd64 CGO_ENABLED=0 go build -trimpath -tags studio -ldflags "-H windowsgui -s -w -X main.flavor=spectator" -o build/RelaySpectator.exe .
ls -l build/RelaySpectator.exe
# RelayPublish.exe: the publish tool for PCs without Python.
GOOS=windows GOARCH=amd64 CGO_ENABLED=0 go build -trimpath -ldflags "-s -w" -o build/RelayPublish.exe ./cmd/relaypublish
ls -l build/RelayPublish.exe
