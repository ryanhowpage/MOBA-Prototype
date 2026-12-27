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
# The game's own four tracks, one after the other, for the idle scenes. Needs ffmpeg.
# The middle two are mixed about 2 dB louder than the others.
mkdir -p overlay/music
M=../../audio/music
ffmpeg -v error -y -i $M/menu.ogg -i $M/champ_select.ogg -i $M/spectate_select.ogg -i $M/match.ogg -filter_complex \
	"[1]volume=-2dB[1q];[2]volume=-2dB[2q];[0][1q]acrossfade=d=2[a];[a][2q]acrossfade=d=2[b];[b][3]acrossfade=d=2,afade=t=in:d=0.3,areverse,afade=t=in:d=2,areverse" \
	-ar 48000 -ac 2 -c:a libvorbis -q:a 4 overlay/music/idle.ogg
GOOS=windows GOARCH=amd64 CGO_ENABLED=0 go build -trimpath -ldflags "-H windowsgui -s -w" -o build/RelayStream.exe .
ls -l build/RelayStream.exe
