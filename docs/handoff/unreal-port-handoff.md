# Unreal Engine port: handoff

> **Shelved (Ryan, 2026-12-18): the game stays on Godot.** Kept as a record. Numbers here match DEV protocol 80 (2026-12-03); DEV is now protocol 133.

Relay Prime needs two distinct river objectives. Replicate the public spawn timers, Hauler captures and allied lane push. Start the Leviathan's 90-second fight on the first hit at its gate position from 18:00 onward. Preserve main-map movement and camera bounds throughout the fight. See [the gameplay reference](../design/gameplay.md) for combat and reward values.

For the agent starting the port of **Ryan's Relay** from Godot to Unreal Engine.
This is a starting map, not a spec: the Godot code on the DEV branch
(`beta/nebula-touched`, protocol 80, which main matches as of 2026-12-03) is the
source of truth for every rule and number. Read the file named in each section
before you port that system.

**Ground rules that still apply in the port** (from `CLAUDE.md`, read it first):

- Player-facing text says *Voyager*, *Kinetic/KIN*, *Energy/NRG*, *Kinetic
  Resist/K.Res*, *Energy Resist/E.Res*. Code and data keys keep `champion`,
  `attack_damage`, `ability_power`, `armor`, `energy_resist`.
- Positionless: classes exist, roles do not. No role-locked anything.
- Data-driven: numbers live in data assets, never in code.
- Server-authoritative: the simulation is separate from input and presentation.
- Title Case on every button label. Team colors and the neon nebula look come
  from `core/dark_relay.gd`.
- Balance is Ryan's call only. Port numbers 1:1; do not "fix" them.
- Don't touch the Godot project's live pipeline (main, DEV, LIVE/DEV servers,
  launcher channels) while porting. Work in a separate Unreal repo or folder.

## 1. What the game is

A positionless MOBA. Top-down 3D, right-click to move, Q/W/E/R abilities with
ranks, D/F utility spells, items from a shop, minion waves, towers, cores,
jungle camps and neutral objectives. Offline matches against bots, and online
matches on a dedicated authoritative server with a lobby, draft and spectators.

| Fact | Value |
| --- | --- |
| Engine today | Godot 4.7.1, GDScript, Forward+ renderer, standard build (no C#) |
| Code size | ~550 `.gd` files, ~132k lines (about 40% is tests) |
| Voyagers | 63 playable (one `ChampionData` `.tres` each in `data/`) |
| Ability kinds | ~110 distinct `kind` values (see `abilities/ability_data.gd`) |
| Items | ~150 (`data/items/*.tres`) |
| Utility spells | 10 (`data/spells/`) |
| Maps | Relay Prime (5v5, three lanes), The Delta (3v3v3 triangle), The Spire (one lane, 1v1 to 4v4) |
| Online | ENet over UDP, Godot RPCs, `PROTOCOL_VERSION = 80`, 60 Hz server tick |
| Assets | All 3D models and VFX are built from primitives **in code**. No .glb/.fbx files exist. SFX are synthesized `.wav`, icons are generated `.png` |

## 2. Where the docs and data live

| What | Where |
| --- | --- |
| Contributor rules (read first) | `CLAUDE.md` |
| Player-facing feature guide, every system and its test command | `docs/` (index `docs/README.md`; one file per system, split out of `README.md` on 2026-12-12) |
| Design document | In Claude ("MOBA Game Design Document", MOBA Project folder). Ask Ryan for a copy |
| Lore, Voyager bios, world bible | `docs/lore/` (`VOYAGERS.md`, `WORLD_BIBLE.md`, `CONSISTENCY.md`) |
| Voyager stats and kits | `data/<voyager>.tres` (`ChampionData`, schema in `data/champion_data.gd`; abilities are `AbilityData` from `abilities/ability_data.gd`, passives `abilities/passive_data.gd`) |
| Items, spells, relics, team buffs, synergies | `data/items/`, `data/spells/`, `data/relics/`, `data/team_buffs/`, `data/synergies/` |
| Rules (tower, leveling, bounty, crits, draft, MVP, pings, reactor, stat points, forge, shop) | `data/*_rules.tres` with schemas in matching `data/*_rules.gd` |
| Maps and camps | `data/map/three_lane.tres`, `data/map/triangle.tres`, `data/map/*_camp.tres`, `data/map_layout.gd`, `data/modes/{delta,spire}.tres` |
| Bot tuning and draft weights | `data/bot_tuning.tres`, `data/bot_draft_weights.json` |
| Match setup and rosters | `data/match_setup.tres` |
| Patch notes | `data/patch_notes.json` (Main), `data/patch_notes_beta.json` (DEV) |
| Server ops | `deploy/server/README.md` |
| Launcher and update server | `launcher/README.md` |
| Discord bot | `tools/relay_bot/README.md` |

`.tres` files are plain text (`[resource]` blocks of `key = value`). Write a
converter (Python is fine) from `.tres` to JSON, then import JSON into Unreal
`UDataTable`/`UPrimaryDataAsset`s. Do this once, early, and keep it re-runnable
so balance changes on the Godot side can be re-imported until cut-over.

## 3. Architecture

Godot autoloads (`project.godot`): `Game` (`core/game.gd`), `Audio`
(`core/audio.gd`), `Display` (`core/display.gd`).

| Godot | Role | Unreal home |
| --- | --- | --- |
| `core/game.gd` | Global registry of units (`Game.units`), teams (`Game.teams()`, blue 0 / red 1 / green 2 / neutral 3), rewards (gold, XP), passive gold, `can_see`, `flat_dist`, input action setup, `emit_fx` event bus | `AGameStateBase`/`AGameModeBase` subclasses plus a `UWorldSubsystem` for the unit registry |
| `core/main.gd` | Match setup, wave spawning | `AGameMode` |
| `entities/unit.gd` | Base for anything with health: HP, resists, shields, CC, auto-attack cycle (wind-up, release, cooldown), movement | `AUnitBase : ACharacter` (or `APawn` + custom movement) |
| `entities/champion.gd` (4.2k lines) | Voyager: stats, leveling, abilities, talents, items, orders (`order_move`, `order_attack`, `order_cast`...) | `AVoyagerCharacter` + components |
| `entities/` (minion, tower, core_structure, monster, jungle_camp, projectile, pet, decoy, wards...) | Other simulated entities | One actor class each |
| `abilities/ability_runner.gd` (2.1k lines) | Turns an `AbilityData` into world effects, switching on `kind` | Gameplay Ability System (see 4.2) |
| `abilities/*_effect.gd`, `skillshot.gd`, `*_kit.gd` | Effect nodes (zones, beams, cones, walls) and Voyager-specific kit logic | Replicated effect actors / GAS abilities |
| `items/` | Inventory (6 slots + ward), shop, forge, build suggestions | `UInventoryComponent`, shop subsystem |
| `core/vision.gd`, `core/sight_blockers.gd` | Fog of war (simulation) | Server-side visibility + net relevancy |
| `core/fog_overlay.gd`, `ui/minimap_fog.gd` | Fog rendering (shader) | Post-process/material + render target |
| `core/bot_ai.gd` (3.7k lines), `bot_team_plan.gd`, `jungle_ai.gd`, `entities/monster_brains.gd` | Bots | `AAIController` + StateTree or Behavior Tree |
| `core/player_controller.gd`, `camera_rig.gd`, `keybinds.gd` | Input to orders, camera | `APlayerController` + Enhanced Input |
| `map/` | Procedural map builders (lanes, terrain, walls, triangle map) | Hand-built levels or a builder `UEditorUtility` (see 4.6) |
| `net/` | Dedicated server, client world (puppets), draft, competition, replays | See section 5 |
| `ui/`, `visuals/` | HUD, menus, VFX, status visuals, models' animation | UMG/CommonUI, Niagara, Anim Blueprints |

Key invariants:

- **Simulation ticks in `_process` via `Unit._simulate`**, not physics.
  Distances use the ground plane (`Game.flat_dist`, ignores Y). Movement is
  not physics-driven. In Unreal, keep a deterministic server tick and avoid
  relying on Chaos physics for gameplay.
- On Relay Prime, spawn ordinary jungle camps at 30 seconds. Replicate both Prism Koi river camps, their independent respawns, dart state, and the territorial River Current and Wake Beacon timers. See `entities/prism_koi_camp.gd` and `entities/prism_koi_brain.gd`.
- For paid tower rebuilds, apply Truss’s Dug In cost and channel multipliers from the passive asset. Round the discounted gold cost to the nearest integer and base the kill reward on what was paid. Power Cells keep their ordinary free recapture.
- **Units on clients are puppets** (`Unit.puppet`): they never simulate.
- **`Game.emit_fx(kind, unit, pos, info)`** is how the simulation tells
  audio/VFX something happened. The simulation never waits on presentation.
  Mirror this with a gameplay-cue style event bus (GAS Gameplay Cues fit).
- **`Game.headless`** (true on the server) skips all presentation.
- **Units** are found by scanning `Game.units`. Fine at this scale; in Unreal a
  registry subsystem with per-team lists is enough.

## 4. Key systems

### 4.1 Combat

Read `entities/unit.gd` header. Damage types: kinetic (reduced by `armor`),
energy (reduced by `energy_resist`), true (neither). Multiplier
`100 / (100 + R)` after percent pen, then flat pen (floor 0). Auto-attack has
wind-up (`windup_fraction`), release, cooldown; ranged attacks fire
`entities/projectile.gd`. Crits: `core/crits.gd` + `data/crit_rules.tres`.
Shields, healing cuts (wounds), lifesteal and omnivamp live in `unit.gd` and
`items/inventory.gd`. Rewards and kill credit: `Game` (`destroyer_team`).
Combat text: `visuals/combat_text.gd`.

### 4.2 Abilities and status effects

- `AbilityData` (~110 `kind`s): cooldown, mana, damage + `ad_ratio`/`ap_ratio`/
  `bonus_ad_ratio`/`resist_ratio`, range, speed, width, radius, delay,
  duration, CC fields, and many kind-specific fields. Ranks scale per field.
- Talents (`data/talent_*`), stat points (`data/stat_point_*`), passives
  (`abilities/passive_data.gd`, `crew_passives.gd`), Bonds (`ui/bond_bar.gd`,
  synergies).
- Status effects: stun, slow, silence, root, airborne, stasis, shield, burn,
  wounds, jammed, haste, revealed, empowered, amplified, guarded, CC immunity,
  heal over time, leashed, plus pet statuses. Logic is in `unit.gd`/
  `champion.gd`; visuals in `visuals/status_fx.gd`; on the wire they're bits in
  snapshot `flags`/`flags2` (`StatusFx.FLAGS2`).
- Player-facing ability text is generated: `abilities/ability_text.gd`.
- **Recommendation:** use Unreal's **Gameplay Ability System**. Attributes map
  to `UAttributeSet` (HP, mana, KIN, NRG, K.Res, E.Res, AS, MS, pen, crit...),
  statuses to `GameplayEffect`s + tags, `kind`s to a set of reusable
  `UGameplayAbility` classes driven by data rows (not one class per Voyager
  ability). Group the 110 kinds into ~15 families (skillshot, dash/blink,
  area/field, cone/wave, beam/channel, shield/heal (self/ally/team), empower,
  hook/pull/grapple, wall/terrain, summon/pet, mark/stack, stance/transform,
  global, Voyager-unique) and port family by family.

### 4.3 Voyagers and kits

70 Voyagers, each = `data/<name>.tres` (stats, abilities, passive, pet,
talents, lore, `color_tint`, `color_mark`) + `entities/models/<name>.gd`
(procedural body + animation) + optional `abilities/<name>_kit.gd` and
`visuals/<name>_fx.gd` for unique mechanics (Zerus, Strafe, Epoch, Bivouac,
Summit and others) + `visuals/fx_catalog.gd` recipe line + SFX in
`audio/sfx/`. The "New Voyager standard" in project instructions (unique model,
per-ability animation/SFX/icon, bot support, online sync) applies to each
ported Voyager. Port 3 to 5 representative Voyagers first (one simple
marksman, one mage with zones, one with a pet, one with a stance or transform,
Zerus or Epoch for the hardest kit), then the rest.

### 4.4 Items and economy

`items/inventory.gd` (6 slots, ward slot, stacks, actives, item passives),
`items/shop.gd` + `data/items/shop_rules.tres` (buy at fountain, sell, undo),
`items/forge_rules.gd` (forge picks), `items/champion_builds.gd` +
`saved_builds.gd` (suggested and saved builds), relics, team buffs, bounties
(`data/bounty_rules.tres`), passive gold and XP (`Game`, `data/leveling*.tres`).
Base and item income accrue continuously in a shared fractional balance per Voyager. Credit the wallet and earned-gold stats as each whole coin accrues, including while the Voyager is dead. Nothing persists between matches.

### 4.5 Bot AI

`core/bot_ai.gd`: farms with last hits, stands behind its wave, avoids enemy
towers, weighs fights by odds (`_odds_at`), uses abilities and D/F spells on
triggers, recalls, shops along class builds, answers pings. `bot_team_plan.gd`
groups for objectives; `jungle_ai.gd` for junglers; `net/draft.gd` +
`learned_draft.gd` + `bot_draft_weights.json` for bot drafting. Numbers are in
`data/bot_tuning.tres`. Port the structure as a utility-scoring controller;
behavior trees fit less well than StateTree or a straight port of the scoring.

### 4.6 Maps

Maps are **built procedurally in code** from layout data:
`map/three_lane_map.gd` (Relay Prime), `map/triangle_map.gd` (The Delta, with an
ASCII diagram in its header), `map/lane_map.gd` (The Spire), plus
`terrain.gd`, `lane_walls.gd`, `base_walls.gd`, `lane_ribbon.gd`. Layout data
in `data/map/*.tres`. Lanes run along X; `Game.map_bounds` clamps everyone.
Unreal options: (a) port the builders as an editor utility that generates
static levels, then let artists dress them; (b) build the levels by hand from
screenshots and the layout data. Prefer (a) so positions stay exact. Navigation
today is custom waypoints (with a waypoint cache on the server); Unreal's
NavMesh can replace it.

### 4.7 Fog of war

Simulation: `core/vision.gd`. Each team sees enemies within `sight_radius` of
any of its units with a clear line; walls, jungle blocks and rocks block sight
(`core/sight_blockers.gd`); brush/static clouds hide units from enemies outside
unless touching. Wards and reveals add sight. The server sends each client
only what its team sees (`Game.can_see`), so fog can't be read off the wire.
Rendering: `core/fog_overlay.gd` shader ray-marches a top-down mask texture.
In Unreal: compute visibility on the server, drive replication with
`IsNetRelevantFor`/Replication Graph or Iris filtering per team, and render fog
with a render-target mask + post-process material.

### 4.8 HUD and menus

`ui/` (~45 screens): main menu, champion select and browser, lobby, draft,
HUD (`hud.gd`, top bar, inventory bar, ally portraits, minimap, kill feed,
scoreboard, team buff bar, objective timers, ping wheel, talent/stat/relic
pickers), shop and items screen, build tree, spectator HUD, post-game, patch
notes, keybinds, settings, feedback form. Style: chamfered neon panels from
`core/dark_relay.gd`. Use UMG + CommonUI. Keep the Title Case rule and the
`tests/button_title_case_smoke` intent.

## 5. Online multiplayer

### 5.1 Today (Godot)

- `net/dedicated_server.gd` (3.5k lines) holds **both** server and client RPC
  ends (Godot needs matching node paths). Server is authoritative at 60 Hz.
  Phases: lobby -> draft -> match -> results -> lobby. Header comment documents
  every phase, spectators (with delay), competition mode, and each protocol
  version's change.
- Client -> server orders: `rpc_move`, `rpc_attack`, `rpc_attack_move`,
  `rpc_cast`, `rpc_charge_aim`, `rpc_release_charge`, `rpc_use_active`,
  `rpc_level_ability`, `rpc_pick_talent`, `rpc_buy`, `rpc_sell`, `rpc_recall`,
  `rpc_ping`, `rpc_use_spell`, lobby/draft calls and more (~40). Orders are rate
  limited by a token bucket (20/s, burst 30) and validated, then call the same
  `Champion.order_*` that offline input and bots use.
- Server -> client: `_snapshot` (packed delta rows: net id, x, z, facing, hp,
  max hp, flags, shield, level, mana, flags2; 1/32 m positions; full every 15
  ticks; ≤1000 bytes per packet), `_private`/`_private_full` (gold, cooldowns,
  your own state), `_effects` (effect nodes in `visual_only` mode), `_props`,
  `_roster`, `_died`, `_combat_text_rpc`, `_match_over`, `_lobby`, `_draft`.
  New entity kinds need `_describe` on the server and `ClientWorld._make_unit`.
- Client: `net/client_world.gd` interpolates puppets (60 ms delay), predicts
  the local Voyager's movement and reconciles with a deadband.
- Also: `net/competition.gd` (tournament draft, series, pauses, referees),
  `net/replay*.gd` (replays), `tests/lag_proxy.tscn` and `latency_probe.tscn`.

### 5.2 In Unreal

The Godot wire protocol does **not** carry over: Unreal clients cannot join
Godot servers. The port gets its own protocol and its own server line; LIVE and
DEV keep running the Godot build until cut-over.

- Use Unreal's dedicated server + replication (`AGameState`/`APlayerState`,
  replicated actors, server RPCs for orders). GAS handles ability prediction.
  Order RPCs map 1:1 to `Server_*` RPCs with the same validation and rate limit.
- Per-team fog relevancy (4.7) replaces the "send only visible units" logic.
- Lobby/draft/results can be a `AGameMode` state machine on the same server
  process, like today, or move to a separate lobby service later. Start with
  the same single-process design.
- Keep a version gate equivalent to `PROTOCOL_VERSION` (Unreal's network
  version / `FNetworkVersion` override) so mismatched builds are refused.
- **A dedicated server build needs a source-built Unreal Engine** (the
  Launcher build can't target servers). Budget for it.

### 5.3 Servers

| Server | Host | Built from | Deployed by |
| --- | --- | --- | --- |
| LIVE | Vultr, Chicago, 1 vCPU / 2 GB, UDP 7777 (address in `deploy/server/live-host.txt`) | `main` | `.github/workflows/deploy-server.yml` publishes release `server-main`; the box's `moba-update@main.timer` pulls it, waits out live matches, restarts, rolls back on failure |
| DEV | Separate Vultr box, UDP 7778 (`deploy/server/beta-host.txt`) | `beta/nebula-touched` | `.github/workflows/deploy-beta-server.yml` |

Systemd units, cloud-init and update scripts are in `deploy/server/`. The
pull-based deploy (server fetches a GitHub release, checks a checksum, waits
for empty matches, rolls back) is engine-agnostic and worth keeping. **Risk:**
an Unreal server will likely need more than 1 vCPU / 2 GB; benchmark early
(`tests/bench_server.tscn` gives today's per-tick numbers to compare against).

## 6. Assets

| Kind | Today | Port path |
| --- | --- | --- |
| Voyager models | `entities/models/<name>.gd`: primitives (boxes, capsules, cylinders) assembled in `_build()`, animated procedurally in `_pose()` from state (move blend, wind-up, attack kick, cast pulse, cast key). No meshes or skeletons exist | Export each built model's rest pose with Godot's `GLTFDocument` from an editor script to get a reference `.glb`, then rebuild as skeletal meshes (Blender) with real idle/walk/attack/cast/death animations. Procedural `_pose()` code is the animation reference |
| Minions, monsters, towers, props | `visuals/npc_models.gd`, `creep_anim.gd`, `monster_anim.gd`, map builders | Same as above |
| VFX | Procedural particles/meshes: `visuals/ability_fx.gd` (3.3k lines), `fx_catalog.gd` (one recipe per ability: colors, particle motif, ground pattern, cast flash, projectile shape), `fx_director.gd`, `status_fx.gd`, per-Voyager `*_fx.gd` | Niagara systems. `fx_catalog.gd` is the spec sheet. Keep the zone rules (team band thin/thick, rim pattern by effect) |
| Shaders | Fog, map ground, glow, outlines (`visuals/shader_aa.gd`, `hover_outline.gd`, map shaders) | Rewrite as materials |
| SFX | `audio/sfx/` `.wav`, synthesized by `tools/sfx_gen/*.py`; voice in `audio/voice/`; playback and mixing rules in `core/audio.gd` | Import `.wav` directly; MetaSounds or Sound Cues for variation; port `core/audio.gd` routing |
| Music | `audio/music/` (`.ogg`), from `tools/music_gen/` | Import directly |
| Icons, portraits, menu art | `art/abilities`, `art/items`, `art/portraits`, `art/menu`, `art/ui` (`.png`), generated by `tools/ability_icons`, `tools/item_icons`, `tools/champion_portraits`; the menu clips in `art/menu/loops` are recorded by `tests/teamfight_capture.gd` | Import directly as textures |
| Video | 5 `.ogv` files (menu) | Re-encode to `.mp4` for Unreal Media Framework |

## 7. Build, launcher, patching and tests

- **Exports** (`export_presets.cfg`): Windows and Linux, each with a DEV
  variant. Exe names must not include "5v5-3v3v3". Build stamps come from
  `addons/build_info` and `core/build_info.gd`; channel logic in
  `core/build_channel.gd`.
- **Launcher** (`launcher/`, Go, Windows): reads a channel manifest (version,
  patch notes, every file's size + SHA-256) from Vultr object storage
  (`relay-updates` bucket), downloads only changed files, verifies, swaps when
  the game isn't running, self-updates. Main and DEV install side by side; DEV
  needs the tester code. **It is engine-agnostic**: an Unreal packaged build
  can ship through it unchanged (add a new channel, e.g. `unreal`, so it never
  collides with Main or DEV). Unreal builds are much larger than today's;
  per-file hashing still works but consider pak chunking so patches stay small.
- **Publishing**: `.github/workflows/publish-launcher.yml` (DEV on every DEV
  merge, main on every main update) and `tools/launcher_publish.py`.
- **Patch notes**: `data/patch_notes*.json`, helper `tools/patch_notes_from_git.py`.
  Every bug fix, feature and balance change gets a standalone line. Within each channel, the menu combines entries from the same day into one list.
- **Discord**: Relay Keeper bot (`tools/relay_bot/`, `deploy/relay-bot/`),
  fed by the `relay-mailbox` repo outbox. No change needed for the port.
- **Tests**: ~246 headless scene tests in `tests/` (`godot --headless --path .
  res://tests/<name>.tscn`, PASS/FAIL lines, exit 1 on failure); README lists
  them per system. The big ones: `champion_smoke` (every Voyager casts every
  ability), `talents_smoke`, `bot_roster_smoke`, `bot_sim` (balance sims,
  driven by `tools/bot_sim_batch.py`), `client_smoke` and `server_smoke`
  (real client against a real server), `ability_fx_smoke`,
  `voyager_colors_smoke`, `resist_names_smoke`, `button_title_case_smoke`,
  `bench_match`/`bench_server`. Port their intent to Unreal Automation Tests
  (Functional Tests for in-world checks, Gauntlet for client/server). They are
  also the best executable spec of how each system should behave.

## 8. Suggested port order and milestones

Each milestone ends playable and with tests. Keep a parity checklist per
system against the Godot build.

| # | Milestone | Done when |
| --- | --- | --- |
| M0 | Setup | Source-built UE 5.x (current stable) with dedicated server target; C++ project with GAS, Enhanced Input, CommonUI; repo + CI that builds Win client and Linux server; `.tres` -> JSON -> DataTable importer for Voyagers, abilities, items, rules |
| M1 | Core sim offline | The Spire (one lane) graybox; units, minion waves, towers, core, win/lose; one Voyager moving and auto-attacking; damage formula, gold, XP, leveling match Godot numbers |
| M2 | Abilities | GAS attribute set and status effects; ability families covering the first 5 Voyagers; talents, stat points, D/F spells; HUD v1 (abilities, health/mana, gold, shop button) |
| M3 | Items and shop | Inventory, shop, actives, item passives, forge, suggested builds |
| M4 | Bots | Laning bot, recall/shop, spells, odds-based fighting; bot draft for empty seats |
| M5 | Online | Dedicated server, lobby -> draft -> match -> results, order RPCs with validation and rate limit, prediction for own movement, fog relevancy, spectators, version gate; benchmark on a box like LIVE |
| M6 | Maps | Relay Prime (5v5, jungle, objectives, Salvage drones, Relay gate) and The Delta (3v3v3, last team standing) |
| M7 | Content | Remaining Voyagers in batches; Niagara VFX from `fx_catalog`; SFX hookup; models and animations |
| M8 | Presentation and meta | All menus, browser, patch notes, keybinds, settings, post-game/MVP, replays, competition mode, pings |
| M9 | Ship | Launcher channel for the Unreal build, server deploy line, test parity, Ryan's playtest sign-off before any LIVE change |

Port C++ for the simulation and networking (GAS needs it); Blueprints are
fine for UI and VFX glue.

## 9. Risks of moving from Godot to Unreal

- **No assets to import for models and VFX.** Everything visual is code. This
  is the largest content cost (70 Voyagers, NPCs, maps, ~300 ability VFX).
- **Ability breadth.** ~110 kinds with many special fields and per-Voyager
  kit scripts; easy to lose edge cases. Use `champion_smoke`/`talents_smoke`
  as acceptance criteria.
- **Number drift.** Formulas depend on GDScript order of operations and
  float/int rounding. Port with parity tests that compare outputs for fixed
  inputs.
- **Networking model change.** Hand-tuned ENet snapshots (≤1000 B, delta
  rows) become Unreal replication; bandwidth and the 1-vCPU server budget need
  measuring. Replication of ~hundreds of minions needs Replication Graph/Iris
  and dormancy.
- **Server hardware and build.** Source engine build, larger Linux server
  binary and memory; may need a bigger VPS (cost decision is Ryan's).
- **Build size and patching.** Unreal packages are hundreds of MB to GBs;
  the launcher's 3-at-a-time file downloads and object storage transfer
  (1 TB/month included) need a check.
- **Fog of war.** Godot's per-unit `can_see` filtering must become per-team
  relevancy without leaking hidden units through other replicated state
  (effects, combat text, pings, sounds).
- **Two codebases during the port.** Balance and bug fixes keep landing on
  DEV in Godot. Keep the data importer re-runnable and track gameplay code
  changes after the port's starting commit (`040fab8` on `beta/nebula-touched`).
- **Godot features with no direct twin:** procedural `_pose()` animation,
  `@export` resources, scene-per-test harness, `user://` saves (keybinds,
  saved builds, settings) which become `USaveGame`/config files.
- **Licensing.** Unreal's royalty terms apply once the game earns revenue;
  Ryan should confirm before shipping.

## 10. First steps for the receiving agent

1. Read `CLAUDE.md`, then `docs/README.md` and the guides it lists, then this file.
2. Read `entities/unit.gd`, `entities/champion.gd` (orders and stats),
   `abilities/ability_data.gd`, `abilities/ability_runner.gd` and
   `data/champion_data.gd`.
3. Write the `.tres` -> JSON converter and check it against 3 Voyagers and 5
   items by hand.
4. Propose the Unreal project layout and the ability-family grouping to Ryan
   (and the Claude reviewer) before writing gameplay code.
5. Start M0/M1. Don't change the Godot repo's main or DEV pipeline.
