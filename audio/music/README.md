# Music

Original 8-bit (chiptune) tracks, composed and rendered by
`tools/music_gen/tracks.py` (two pulse channels, a stepped triangle bass and
noise drums, like an old console). Run `python3 tools/music_gen/tracks.py .`
to rebuild them after editing a melody (needs numpy and ffmpeg). The game
plays them on the Music bus (core/audio.gd).

| File | Track | When it plays |
| --- | --- | --- |
| `menu.ogg` | Relay Drift (A minor, 96 BPM, 80 s loop) | Main menu |
| `champ_select.ogg` | Clone Bay (D minor, 124 BPM, 62 s loop) | Champion select |
| `match.ogg` | Corridor Run (E minor, 138 BPM, 70 s loop) | During a match |
| `victory.ogg` | Short fanfare | When your team wins (once) |
| `defeat.ogg` | Short falling phrase | When your team loses (once) |

Tracks cross-fade. You can replace any file with your own (`.ogg`, `.wav`
or `.mp3`, same name). Code can play any other track with
`Audio.play_music("name")`, which looks for `audio/music/name.ogg`.
