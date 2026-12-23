# Music

`menu.ogg`, `match.ogg`, `victory.ogg` and `defeat.ogg` are original orchestral tracks, composed and
rendered by `tools/music_gen/orchestra.py`. They share one theme, "The Handoff" (D minor).
`champ_select.ogg` and `spectate_select.ogg` are Ryan's own tracks, cut to loop seamlessly. The game
plays them all on the Music bus (core/audio.gd).

To change an orchestral track, edit its notes and run
`python3 tools/music_gen/orchestra.py . menu` (or `match`, `victory`, `defeat`). It needs:

- Python packages: numpy, scipy, numba, soundfile, mido, pyloudnorm; and ffmpeg.
- Recorded strings, brass, harp and drums: [VSCO 2 Community Edition](https://github.com/sgossner/VSCO-2-CE)
  (public domain, CC0, 2.3 GB) in `~/VSCO-2-CE`, or set `VSCO` to its folder.
- Choir: the MuseScore General soundfont (MIT) and FluidSynth (`apt install fluidsynth musescore-general-soundfont`),
  or set `SOUNDFONT`.

The old 8-bit tracks are kept in `tools/music_gen/tracks.py`, which renders them as `*_chip.ogg`.

| File | Track | When it plays |
| --- | --- | --- |
| `menu.ogg` | The Handoff (D minor, 84 BPM, 91 s loop): harp and strings, then solo horn, then the full orchestra and choir | Main menu (title screen) |
| `champ_select.ogg` | Ryan's "Coin Toss": plays from the top, then loops 15.9 s to 84.9 s (the whole track after the intro) with a 0.5 s beat-aligned crossfade (`loop_offset=15.92`) | Voyager select for players, every mode, online and offline |
| `spectate_select.ogg` | Relay Banger (about 141 BPM): plays from the top, then loops its last 41 s with a 0.35 s crossfade at the seam (`loop_offset=23.116`) | Voyager select while spectating online |
| `match.ogg` | Corridor Run (D minor, 124 BPM, 2:04 loop): driving strings and war drums, with a quiet stretch in the middle | During a match (players and spectators) |
| `victory.ogg` | Brass and choir fanfare (11 s) | When your team wins (once) |
| `defeat.ogg` | The theme turned downward, horn and cello (14 s) | When your team loses (once) |

Tracks cross-fade. You can replace any file with your own (`.ogg`, `.wav`
or `.mp3`, same name). Code can play any other track with
`Audio.play_music("name")`, which looks for `audio/music/name.ogg`.

A track with an intro loops back to its `loop_offset` (seconds) instead of
the start: set it in the file's `.import` (Godot's Import dock, Loop Offset).
