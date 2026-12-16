# Music

`menu.ogg`, `champ_select.ogg` and `spectate_select.ogg` are Ryan's own tracks, cut to loop
seamlessly (see the table). The rest are original 8-bit (chiptune) tracks,
composed and rendered by `tools/music_gen/tracks.py` (two pulse channels, a stepped triangle bass and
noise drums, like an old console). Run `python3 tools/music_gen/tracks.py .`
to rebuild them after editing a melody (needs numpy and ffmpeg). The old
chiptune menu and Voyager select tracks ("Relay Drift", "Clone Bay") now
render as `menu_chip.ogg` and `champ_select_chip.ogg`, so a rebuild never
overwrites Ryan's tracks. The game
plays them on the Music bus (core/audio.gd).

| File | Track | When it plays |
| --- | --- | --- |
| `menu.ogg` | Ryan's title track (150 BPM): 32 s intro, then loops 32 s to 96 s (`loop_offset=32.0` in its .import) | Main menu (title screen) |
| `champ_select.ogg` | Ryan's "Coin Toss": plays from the top, then loops 15.9 s to 84.9 s (the whole track after the intro) with a 0.5 s beat-aligned crossfade (`loop_offset=15.92`) | Voyager select for players, every mode, online and offline |
| `spectate_select.ogg` | Relay Banger (about 141 BPM): plays from the top, then loops its last 41 s with a 0.35 s crossfade at the seam (`loop_offset=23.116`) | Voyager select while spectating online |
| `match.ogg` | Corridor Run (E minor, 138 BPM, 70 s loop) | During a match (players and spectators) |
| `victory.ogg` | Short fanfare | When your team wins (once) |
| `defeat.ogg` | Short falling phrase | When your team loses (once) |

Tracks cross-fade. You can replace any file with your own (`.ogg`, `.wav`
or `.mp3`, same name). Code can play any other track with
`Audio.play_music("name")`, which looks for `audio/music/name.ogg`.

A track with an intro loops back to its `loop_offset` (seconds) instead of
the start: set it in the file's `.import` (Godot's Import dock, Loop Offset).
