# Voice lines

Drop voice files here and the game plays them (core/audio.gd, Voice bus).
Any of `.ogg`, `.wav` or `.mp3` works. Missing files are skipped quietly.

## Voyagers

One folder per Voyager, named after its data file (`data/beepis.tres` ->
`audio/voice/beepis/`), so renaming a Voyager doesn't move its lines. Lines
play from the Voyager's position, and a Voyager waits 4 s between lines.

| File | When it plays |
| --- | --- |
| `pick.ogg` | Your Voyager, when the match starts |
| `ultimate.ogg` | Casting R |
| `kill.ogg` | Getting a Voyager kill |
| `death.ogg` | Dying |
| `respawn.ogg` | Your Voyager, on respawn |

## Announcer

`audio/voice/announcer/<line>.ogg`, heard the same everywhere. A new line
cuts off the one before.

`match_start`, `enemy_slain`, `ally_slain`, `tower_destroyed`, `tower_lost`,
`salvage_spawn`, `salvage_taken`, `salvage_lost`, `pool_unlocked`,
`relay_gate_spawn`, `relay_gate_taken`, `relay_gate_lost`, `victory`, `defeat`.
