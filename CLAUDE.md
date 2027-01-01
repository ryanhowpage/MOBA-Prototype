# MOBA Prototype: project guide

A positionless MOBA (5v5, 3v3v3 and The Spire) built in Godot 4.7 with GDScript. The design document
lives in Claude ("MOBA Game Design Document" in the MOBA Project folder). This
file holds the rules every contributor, human or agent, follows in the code.

## Design rules that code must respect

- **Voyagers, not champions.** Playable characters are called *Voyagers* (capital V, even mid-sentence) in
  every player-facing string (UI, tooltips, ability and item text, README).
  Code identifiers, file names, data keys and the network protocol still say
  `champion` (`Champion`, `ChampionData`, `kind = "champion"`); keep them so
  saved data, open branches and old clients stay compatible.
- **Kinetic and Energy, not AD and AP.** The two offensive stats are *Kinetic*
  (short form **KIN**) and *Energy* (short form **NRG**) in every player-facing
  string: "+10 KIN", "+20 NRG", "50% NRG" for ratios, "Kinetic and health" in
  prose. Never write AD, AP, attack damage or ability power. The code keeps
  `attack_damage`, `ability_power`, `ad_ratio` and `ap_ratio` so data and the
  network protocol stay compatible. (Kinetic and energy *damage types* stay
  lowercase: "kinetic damage", "energy damage", "kinetic pen".)
- **Kinetic Resist and Energy Resist, not armor and magic resist.** The two
  defensive stats are *Kinetic Resist* (short **K.Res**) and *Energy Resist*
  (short **E.Res**), capitalized, in every player-facing string: "+15 Kinetic
  Resist", "Energy Resist and health". Armor penetration is "kinetic pen".
  Never write armor or magic resist for the stat (item names such as Hullplate
  Armor and Armored Thrusters stay). The code keeps `armor`, `armor_pen`,
  `flat_armor_pen` and `energy_resist`; `tests/resist_names_smoke.gd` checks
  data and docs.
- **Title Case buttons.** Every word on every button label starts with a
  capital letter, short words included: "Quit To Desktop", "Open The Replays
  Folder", "Add To Build". This covers Button, CheckBox, CheckButton and
  dropdown (OptionButton) text, labels set in code or scenes, and data names
  that show on buttons (talents, stat choices, build names). Headings, captions,
  stat names and stat lines ("+20% Attack Speed"), counts ("3 Of 10 Ready"),
  unit and camp names, Voyager titles, key hints and the few-word reasons beside a
  button ("Not Enough Gold") follow the same rule. Units
  (s, m, g) and "vs" stay lowercase. Full sentences (tooltip and ability text,
  status lines, instructions) stay in normal sentence case. Announcements in
  the feed and chat use `KillFeed.title_case`, which keeps short words lowercase. The main
  menu goes further: everything on it is Title Case (captions, tooltips, text
  box hints, status and error lines, key art captions, the version line).
  `tests/button_title_case_smoke.tscn` scans the code and opens the menus to
  check it; run it when you add or rename a button or main menu text, and
  `tests/label_title_case_smoke.tscn` for any other label.
- **Positionless.** No role select, no role-locked items, spells or economy. Never
  write code that assumes a champion is a "support", "jungler" or "carry".
  Champion *classes* (engage, warden, enchanter, mage, marksman, fighter, tank,
  assassin) exist; positions do not.
- **Data-driven.** Champion, ability and item numbers live in resource files under
  `data/`, not in code. Balance changes should never need a code change.
- **Readable combat.** Wind-ups, cooldowns and wave state should be visible. No
  last-hit marker by default (an optional practice helper exists, toggled with H).
- **No persistent power.** Gold, XP and items reset every match.
- **Server-ready.** Game state changes go through the simulation in `entities/`
  and `core/game.gd`, never directly from UI or input code. The dedicated server runs that
  simulation headless, so keep presentation and input separate from it.

## Who does what

- **Claude** threads (Opus 5.6) make everything that isn't an animation or a bug
  fix: features, Voyager kits, 3D models, icons, effects, maps, UI, sound and docs.
  Claude also does the final review and merge.
- **Astra** (6.3) makes the animations and fixes bugs.
- **Review:** another Claude thread reads every change for bugs before it merges, and
  Astra is a second reader on large or risky ones. A finding on an open pull request
  is fixed by whoever wrote it.
- **Balance** is decided only by Ryan and Claude. Astra never changes it.

A new Voyager model goes through Ryan's approval, then Astra's animation pass,
then a review. An animation pass changes `_pose`, `_death_extra`,
`death_style`, the walk settings, `motion_style` and, for minions, `visuals/creep_anim.gd`.
Parts, pivots and rest transforms belong to the model: changing them breaks the
sculpted mesh's fingerprint, so the mesh has to be rebuilt.

## Layout and ownership

| Folder | Holds | Owner |
| --- | --- | --- |
| `core/game.gd` | Registry, rewards, match rules, input actions | Shared: change with care |
| `core/main.gd` | Match setup, wave spawning | Shared |
| `core/camera_rig.gd`, `core/player_controller.gd` | Camera, input to orders | game-client agent |
| `core/bot_ai.gd` | Bot opponent | Shared |
| `entities/` | Unit, champion, minion, tower, core, projectile | Simulation (shared). Visual-only methods belong to game-client |
| `abilities/` | Ability data, runner, skillshot, area effect | Shared |
| `data/` | Voyager (champion), match rule, item and relic resources (`data/items/`, `data/relics/`) | items agent owns item resources |
| `items/` | Item data class, effects, inventory, shop logic | items agent |
| `ui/` | HUD, shop panel, scoreboard, menus | ui agent |
| `map/` | Lane, towers, fountains | Shared |
| `net/` | Dedicated server, protocol, online client (puppets of server units) | game-client agent |
| `visuals/`, `audio/`, `art/` | Effects, sounds, icons, portraits and meshes | game-client agent |
| `tests/` | Headless smoke scenes; add or extend one with each change | Shared |
| `tools/`, `deploy/`, `launcher/` | Asset pipelines, bots, servers, launcher (each has its own README) | Shared |
| `docs/` | Guides and references, indexed in `docs/README.md` | Shared |

Work outside your area only when the task needs it, keep those edits minimal, and
say which shared files you touched and why.

## Conventions

- GDScript with tabs. Typed variables where the type is known; untyped for values
  that come from other units (duck typing through `Game.units`).
- New classes get `class_name` and a `##` doc comment explaining what they do.
- Use `Game.flat_dist` for distances on the ground plane; the lane runs along X.
- Per-frame simulation runs in `_process` (via `Unit._simulate`), not `_physics_process`.
- Colors: teams are blue, red and green (3v3v3) in the Classic set, and players can
  pick a colorblind-friendly set (`core/team_colors.gd`). Always read
  `Game.team_color(t)`, `Game.neutral_color()` and `Game.team_name(t)` or
  `Game.side_name(t)`; never write a team's color or color name in code. Anything
  cached by team needs the color in its key.
- Teams: `Game.TEAMS` is every team (blue 0, red 1, green 2; neutral is 3).
  Loop over `Game.teams()` (the teams in play) instead of `[TEAM_BLUE, TEAM_RED]`,
  size per-team arrays for three teams, and credit kills with
  `Game.destroyer_team(u, killer)`, never "the other team".
- Look: Lit Hull. Painted, clearly lit bodies with panel seams and a dark outline;
  only energy parts (cores, strips, sparks) glow, and the ring underfoot shows the
  team. Voyager paint and surfaces live in `core/art_direction.gd`, sculpted meshes in
  `art/voyager_meshes/` and `art/npc_meshes/` (pipelines in `tools/voyager_meshes/`
  and `tools/npc_meshes/`). UI palette and material helpers live in
  `core/dark_relay.gd`; use them instead of new hard-coded colors.
  The class is still named `DarkRelay` (the game's old working title) so open
  branches keep compiling; rename it once they have merged.
- Input actions are registered at runtime in `Game._setup_input()`. Add new ones there.
- Online, every unit on a client is a puppet (`Unit.puppet`): it never simulates,
  and its state comes from the server. New entity kinds need a line in
  `DedicatedServer._describe` and `ClientWorld._make_unit`; new effect nodes
  (shots, zones) need a `visual_only` mode and a line in
  `DedicatedServer._collect_effects` / `ClientWorld._on_effects`. Bump
  `DedicatedServer.PROTOCOL_VERSION` whenever messages change.
- Effects: every champion ability and passive, item active and utility spell
  has a recipe line in `visuals/fx_catalog.gd` (its colors, particle motif,
  ground pattern, cast flash and projectile shape). Add one for anything new;
  `tests/ability_fx_smoke.gd` fails without it and checks no two match. Keep
  each champion's colors in its own hue. Ground zones get a team band from
  `AbilityFx.mark_zone` (thin for allies, thick with teeth for enemies) and
  a rim for what they do (hazard dashes for hard crowd control, dots for
  slows, solid for damage, thin green with pluses for healing); skillshots get a wake in the team's color and a ground streak. A
  Voyager's card color (`color_tint`) matches its spell hue, and its
  `color_mark` pattern must differ from every other Voyager in the same hue
  family; `tests/voyager_colors_smoke.gd` checks both. Status
  effects live in `visuals/status_fx.gd`; a new status needs a look there and,
  if the snapshot doesn't carry it yet, a flag bit.

## Testing

Godot may not be installed where an agent runs. If you cannot run the project:
check the code carefully by reading it, say plainly that it is untested, and list
what the user should try in-game. Never claim something works without running it.

## Commits

One logical change per commit, with a message that says what changed for the
player ("Shop opens with P at the fountain"), not just which files moved.
