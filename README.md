# The Relay

**Voyagers** are the playable characters you pick and control. The code still
uses `champion` in file, class and data names (`entities/champion.gd`,
`ChampionData`), so player-facing text says Voyager while code says champion.

DEV has 78 Voyagers, 159 items and 8 relics across three maps: Relay Prime (5v5), The Delta (3v3v3) and The Spire (1v1 to 5v5). LIVE (Patch 0.17) has 75 Voyagers; Stowaway, Torque and Klaxon reach it after the Delta Cup, which ends on March 20, 2027. The [Voyager Kit Reference](docs/design/kit-reference.md) lists every kit.

The [gameplay design reference](docs/design/gameplay.md) covers the latest kit, build and objective changes.

Gemini, The Twin Capsule, is a Home Fighter/Marksman on Voyager Test. The two pilots swap between Near and Far forms and can Undock to fight from both positions.
Launchpad, The Pad Crew (Engage, Home), carries nearby allies into fights with Pad Down and Go for Launch.

## Run it

1. Install **Godot 4.7 or newer** (the standard build, not .NET): https://godotengine.org/download
2. Open Godot, click **Import**, and select `project.godot` in this folder.
3. Press **F5** (or the Play button, top right).

The first import takes a few seconds while Godot indexes the scripts.

Everything else about running, testing and the optional checks is in [Running And Testing](docs/guides/running-and-testing.md).

## Documentation

The Voyager Test roster includes Airlock, a Kestrel Assassin who isolates enemies inside Outer Door. [Voyager roster and abilities](docs/design/voyagers-and-match.md)

All docs live in [`docs/`](docs/README.md), sorted by type. The tools, launcher and servers keep their READMEs next to their code; the index lists those too.

## Project layout

| Folder | Holds |
| --- | --- |
| `core/` | Game rules and registry (`game.gd`), match setup, bot AI, camera, player input, vision (`vision.gd`) and fog drawing (`fog_overlay.gd`) |
| `entities/` | Unit base class, Voyager, minion, tower, core, projectile, ward |
| `abilities/` | Ability data, the runner that executes abilities, skillshot and area effects, utility spells (`spells.gd`, `spell_runner.gd`) |
| `data/` | Voyager and match setup resource files; `data/items/` holds item and shop resource files |
| `items/` | Item data class, inventory, shop rules |
| `map/` | Lane, towers and fountains |
| `ui/` | Main menu, Voyager browser, Items And Builds, Draft Tool, Patch Notes, Voyager Select and lobby, Reactor editor, Practice Tool, HUD (Voyager panel, minimap, scoreboard, top bar, kill feed, chat), shop, spectator and referee screens, post-game screen, feedback form |
| `visuals/` | Effects: ability, item and spell effects (`ability_fx.gd`, recipes in `fx_catalog.gd`), status effects (`status_fx.gd`), the director that plays them (`fx_director.gd`), shaders, NPC models, sculpted mesh loading and particles |
| `art/` | Portraits, splash art, item and ability icons, minimap paintings, sculpted Voyager and NPC meshes, menu clips |
| `audio/` | Sound effects (`sfx/`, `sfx/champions/`), music and voice hooks; the audio manager is `core/audio.gd` and the generators are in `tools/sfx_gen/` |
| `net/` | Dedicated server and protocol (`dedicated_server.gd`, `server_main.gd`), online client scene (`client_world.gd`), the player's networked Voyager (`net_champion.gd`) |

Voyager Test also includes Sapper, The Demolitionist, a Drifter Fighter who plants timed charges.
Voyager Test also includes Flyby, The Gravity Assist, a Halcyon Engage/Fighter who kicks enemies toward her team.
