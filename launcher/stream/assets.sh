#!/bin/sh
# Copies the game's own portraits and music into overlay/, from where they are
# built into RelaySpectator.exe. Needs ffmpeg. Without this step the app still
# builds, with no portraits and no idle music.
set -e
cd "$(dirname "$0")"
rm -rf overlay/portraits
mkdir -p overlay/portraits overlay/music
# No bigger than a Stream Deck key, the largest place they show.
for p in ../../art/portraits_broadcast/*.png; do
	ffmpeg -nostdin -v error -y -i "$p" -vf scale=144:144:flags=lanczos "overlay/portraits/${p##*/}"
done
# The game's four tracks, one after the other, for the idle scenes.
# The middle two are mixed about 2 dB louder than the others.
M=../../audio/music
ffmpeg -v error -y -i $M/menu.ogg -i $M/champ_select.ogg -i $M/spectate_select.ogg -i $M/match.ogg -filter_complex \
	"[1]volume=-2dB[1q];[2]volume=-2dB[2q];[0][1q]acrossfade=d=2[a];[a][2q]acrossfade=d=2[b];[b][3]acrossfade=d=2,afade=t=in:d=0.3,areverse,afade=t=in:d=2,areverse" \
	-ar 48000 -ac 2 -c:a libvorbis -q:a 4 overlay/music/idle.ogg
