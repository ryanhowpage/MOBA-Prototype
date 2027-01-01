# Audio

_Sound effects, music and voice hooks._

## Audio

**Map Atmosphere** under **Settings > Video** toggles both scenery effects and ambient sound. Use SFX volume to adjust the sound level. Relay Prime mixes a humming, creaking hull with river water and a far crystal, The Delta has furnace draft, slow melt, steam vents and roof machinery, and The Spire has gusting wind, singing cables, a winch and a distant sky whale call.

Towers, lane gates and the Core each fall with their own sound, and chunks clatter on landing. The Core's shield dome is heard failing when it opens. Haulers, Salvage drones, lane gates and the Core hum quietly up close (`core/world_hums.gd`). In the live menu, the Relay gate hums and a beam sound marks each featured Voyager change. A chime marks the arrival of a new pick on the selection pedestal.

Every sound effect is synthesized from scratch by scripts in `tools/sfx_gen/` (numpy and scipy, no samples), in a neon space style: clean sine and FM tones, filtered-noise plasma, a little digital crunch and a dark echo.

- **Effects** (`audio/sfx/`): one cast sound per ability kind, an ultimate layer, hits, deaths, towers, minions, items, Salvage drones, ruins and the Relay gate come from kits such as `casts`, `status` and `structures`. `gen.py` still makes gold, level-up, pings, wards, kill alerts, win and lose, and UI clicks; `world.py` makes the menu's gate hum and swap.
- **Camps, objectives, minions, structures and maps** (made by `python3 tools/sfx_gen/build.py <kit>`; the kits are `camps`, `objectives`, `minions`, `structures` and `maps` in `tools/sfx_gen/kits/`):
  - A neutral creature's sounds are `monsters/<model id>_<event>` with the events attack, hit, aggro, death and spawn, plus pulse, frenzy and scatter where it has one. The file name is enough: `Audio.monster_sound` finds it.
  - The Relay Leviathan's and Salvage Hauler's moves have a warning, `monsters/relay_beast_<move>_wind`, as long as the marking on the ground, and a blow, `monsters/relay_beast_<move>`. If a warning's length changes in `data/`, rebuild its sound to match.
  - Lane minions use `minions/<kind>_attack`, `minions/<kind>_hit` and `minions/<kind>_death` (`walker` is the Siege Walker).
- **Voyagers** (`audio/sfx/champions/<id>_<slot>.wav` and `audio/sfx/attacks/<id>.wav`): each Voyager has its own ability and attack sounds, all in its kit `tools/sfx_gen/kits/<id>.py`. Shear's charge sound is the exception, made by `charge.py`. After a change to a Voyager's kit or visuals, edit its recipes and run `python3 tools/sfx_gen/build.py <id>`. The per-kind sounds are the fallback.
- **Attacks, recalls and deaths.** A blade stroke marks a melee swing. Ranged hits crackle for Kinetic damage and fizz for Energy damage. Recall has separate channel and departure sounds. Death plays in two beats, when the Voyager falls and when the body disappears. Zerus, Sharkbite and Strafe retain attack sounds specific to their forms or weapons.
  Hits are in the kit `hits`, recalls in `recall` and deaths in `deaths`; they write to `audio/sfx/attacks/` and `audio/sfx/moments/`.
- **Being hit** (`audio/sfx/hits/`, kit `body_hits`): a Voyager sounds like what its body is made of: hull, frame, ice, stone, glass, energy or cloth, from the table `Audio.BODY_HITS`. A Voyager not in the table wears a suit (`hit_champion`).
- **Takes.** `<name>_v2.wav`, `_v3` and so on are other takes of the same sound, and `Audio.take_of` plays them in a mixed order. The table `OFTEN` in `build.py` gives the sounds a match repeats most their number of takes; the extra ones also get a slightly different speed and tone (`studio.vary`). When a sound's recipe changes, run `build.py` for it so that every take changes with it. `build.py --new` writes only missing files.
- **Display** (`core/display.gd`, autoload `Display`): windowed or borderless fullscreen, switched with F11, Alt+Enter or the Settings panel and saved in `user://display_settings.cfg`.
- **Audio manager** (`core/audio.gd`, autoload `Audio`): buses Master, SFX, UI, Music and Voice; volumes saved in `user://audio_settings.cfg` and edited with F10 or the main menu's Settings button. World sounds play in 3D from where they happen, heard from the ground under the middle of the screen. Enemy sounds hidden in the fog of war are silent. Each sound's volume, pitch spread and how many copies can overlap is in `Audio.MIX`.
- **Events:** the simulation reports what happened through `Game.fx` (`Game.emit_fx("cast", champ, ...)`) and never waits on sound; the audio manager listens. A dedicated server runs without sound.
- **Music.** The title, match, victory and defeat tracks are orchestral and share one theme. Players hear Coin Toss during Voyager select in every mode. Online spectators hear Relay Banger during select, then join players in hearing Corridor Run when the match loads. Play Vs Bots switches directly from select music to match music during loading. Victory and defeat stingers play once, and title music resumes on return to the menu or lobby. See the [music file guide](../../audio/music/README.md) for the tracks and their loop points.
- **Voice** is a hook: drop files in `audio/voice/` (see its README) and they play.

To retune a sound, edit its recipe and run `python3 tools/sfx_gen/build.py <kit or sound name>`, or `python3 tools/sfx_gen/gen.py . <name>` for the ones `gen.py` makes. Test: `godot --headless --path . res://tests/audio_smoke.tscn`.
