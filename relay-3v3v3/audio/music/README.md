# Music

Drop music files here and the game plays them (core/audio.gd, Music bus).
Any of `.ogg`, `.wav` or `.mp3` works; `.ogg` is best. Missing files are
skipped quietly.

| File | When it plays |
| --- | --- |
| `menu.ogg` | Main menu and champion select (loops) |
| `match.ogg` | During a match (loops) |
| `victory.ogg` | When your team wins (once) |
| `defeat.ogg` | When your team loses (once) |

Tracks cross-fade. Code can play any other track with
`Audio.play_music("name")`, which looks for `audio/music/name.ogg`.
