# MOBA Prototype: Phase 1

One lane, played offline against a bot. The goal is to find out whether
laning feels good: auto-attacks, last-hitting, trading and wave control.

## Run it

1. Install **Godot 4.3 or newer** (the standard build, not .NET): https://godotengine.org/download
2. Open Godot, click **Import**, and select `project.godot` in this folder.
3. Press **F5** (or the Play button, top right).

The first import takes a few seconds while Godot indexes the scripts.

## Controls

| Input | Action |
| --- | --- |
| Right-click ground | Move (hold to keep steering) |
| Right-click enemy | Attack it |
| A, then left-click | Attack-move (nearest enemy to the cursor) |
| S | Stop |
| Q / W / E | Cast at the cursor |
| B | Recall (8 s, cancelled by moving, casting or taking damage) |
| C | Show your attack range |
| H | Last-hit helper on/off (off by default) |
| Space (hold) | Centre camera on your champion |
| Y | Lock / unlock camera (unlocked: pan at screen edges) |
| Mouse wheel | Zoom |
| R | Play again after the match ends |

The last-hit helper (H) turns a minion's health bar **white** when your next auto-attack will kill it. It's off by default; use it only for practice.
Enemy ability cooldowns appear under their health bar once you've seen the ability used.

## What's in the match

- **You:** Dart (marksman). Q Piercing Shot (skillshot), W Quickstep (dash), E Loaded Round (empowered next attack, resets your attack timer).
- **Bot:** Ember (mage). Q Flare (delayed circle), W Cinder Bolt (skillshot), E Ash Veil (shield).
- Waves every 30 s (first at 0:05): 3 melee, 3 casters, plus a cannon every third wave.
- Two towers and a core per side. Inner tower and core can't be hit until the structure in front falls.
- Towers and minions switch to you if you hit the enemy champion near them.
- Gold only for last hits. XP is shared between enemy champions within range of a dying minion.

## Tuning

Everything balance-related lives in data, not code:

- `data/dart.tres`, `data/ember.tres`: champion stats and abilities. Open in Godot's inspector or any text editor.
- `entities/minion.gd` (`configure`): minion stats.
- `entities/tower.gd` (`configure`): tower stats.
- `core/main.gd`: wave timing. `core/bot_ai.gd`: `miss_last_hit_chance` makes the bot easier or harder.

To swap who you play, change `PLAYER_CHAMPION` / `BOT_CHAMPION` at the top of `core/main.gd`.

## Project layout

| Folder | Holds |
| --- | --- |
| `core/` | Game rules and registry (`game.gd`), match setup, bot AI, camera, player input |
| `entities/` | Unit base class, champion, minion, tower, core, projectile |
| `abilities/` | Ability data, the runner that executes abilities, skillshot and area effects |
| `data/` | Champion resource files |
| `map/` | Lane, towers and fountains |
| `ui/` | HUD |

`net/` comes in Phase 3, when the game moves to a dedicated server.

## Phase 1 gate: what to tell me after playing

- Does the auto-attack wind-up feel right? Too slow or too snappy?
- Is last-hitting readable without the helper?
- Do trades feel fair? Do tower and minion aggro punish you the way you expect?
- Is the bot too easy or too hard?
- Is movement speed, attack range or the camera angle off?

Specific numbers help most ("wind-up feels about half as long as it should").
