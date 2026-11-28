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
| P | Open / close the shop (Esc also closes it) |

**Shop:** left-click an item for its stats, recipe and what it builds into; right-click it (or press Buy) to buy. Buying, selling and undo work only inside your fountain, but you can browse anywhere. Prices show what you'd pay now, after components you own. "Suggested next" points at the next item on your class's suggested build; it's only a suggestion.

**Item bar** (bottom centre): your six item slots plus the ward slot. Hover a slot for its stats. Left-click opens it in the shop, where you can sell it; right-click sells it straight away while the shop is open. Pathfinder's Pouch shows its quest progress as a gold strip.

The last-hit helper (H) turns a minion's health bar **white** when your next auto-attack will kill it. It's off by default; use it only for practice.
Enemy ability cooldowns appear under their health bar once you've seen the ability used.

## What's in the match

- **You:** Dart (marksman). Q Piercing Shot (skillshot), W Quickstep (dash), E Loaded Round (empowered next attack, resets your attack timer).
- **Bot:** Ember (mage). Q Flare (delayed circle), W Cinder Bolt (skillshot), E Ash Veil (shield).
- Waves every 30 s (first at 0:05): 3 melee, 3 casters, plus a cannon every third wave.
- Two towers and a core per side. Inner tower and core can't be hit until the structure in front falls.
- Towers and minions switch to you if you hit the enemy champion near them.
- Gold only for last hits. XP is shared between enemy champions within range of a dying minion.
- Both champions start with 500 gold. You can only shop inside your own fountain. The bot buys its suggested build whenever it is there, and recalls to shop once it can afford its next item.

## Items

Six item slots plus one ward slot. Recipes use the components you own, so you pay only the difference. Selling returns 70% of the total cost. Nothing is locked to a class: the suggested builds in `data/items/shop_rules.tres` are just what the bot follows and what the shop's "Suggested next" button points at.

| Item | Tier | Cost | Built from | Stats | What it's for |
| --- | --- | --- | --- | --- | --- |
| Duelist's Blade | Starter | 450 | | +8 AD, +60 health, +3% lifesteal | Win early auto-attack trades |
| Apprentice Tome | Starter | 450 | | +15 AP, +60 health, +0.8 mana/s | Early spell poke and mana |
| Iron Buckler | Starter | 450 | | +100 health, +6 armor, +1.2 health/s | Survive the early lane |
| Pathfinder's Pouch | Starter (quest) | 400 | | +50 health, +0.5 health/s | Share a lane, still earn |
| Scout Ward | Starter (ward slot) | 0 | | none: **not functional until Phase 2** | Vision (Phase 2, inactive) |
| Iron Edge | Component | 350 | | +10 AD | Attack damage |
| Quick Gloves | Component | 300 | | +12% attack speed | Attack speed |
| Amplifying Shard | Component | 400 | | +20 AP | Ability power |
| Focus Crystal | Component | 300 | | +10 ability haste | Ability haste |
| Cloth Vest | Component | 300 | | +15 armor | Armor |
| Ruby Shard | Component | 400 | | +150 health | Health |
| Storm Bow | Completed | 1800 | Quick Gloves x2, Iron Edge | +50% attack speed, +15 AD | Attack much faster |
| Armor Breaker | Completed | 2000 | Iron Edge x2 | +30 AD, ignore 30% armor | Pierce through enemy armor |
| Rending Edge | Completed | 1700 | Iron Edge, Ruby Shard | +25 AD, +150 health; your damage to champions cuts their healing 40% for 3 s | Cut enemy healing |
| Blazing Codex | Completed | 1800 | Amplifying Shard x2 | +75 AP | Make spells hit harder |
| Chrono Charm | Completed | 1600 | Focus Crystal, Amplifying Shard | +25 ability haste, +30 AP, +1.0 mana/s | Cast spells more often |
| Bulwark Plate | Completed | 1800 | Cloth Vest x2, Ruby Shard | +55 armor, +200 health | Shrug off incoming damage |
| Last Stand Aegis | Completed | 1700 | Ruby Shard x2, Cloth Vest | +300 health, +15 armor; below 30% health gain a 150 (+15/level) shield for 3 s, 60 s cooldown | Shield when nearly dead |
| Scout's Lantern | Quest reward (ward slot) | not sold | Pathfinder's Pouch | +75 health, +1.0 health/s; free wards **not functional until Phase 2** | Free wards (Phase 2) |

**Pathfinder's Pouch quest:** earn 12 gold when you damage an enemy champion (at most once every 8 s), and 4 gold when an enemy minion dies within 12 m of you without your last hit. After 500 quest gold the pouch leaves its slot and becomes Scout's Lantern in your ward slot.

Stat notes: ability power adds to abilities through each ability's `ap_ratio` (Ember's abilities use it; Dart's don't). Ability haste 25 means cooldowns are divided by 1.25. Armor still reduces all damage, abilities included: there is no magic resist yet.

## Tuning

Everything balance-related lives in data, not code:

- `data/dart.tres`, `data/ember.tres`: champion stats and abilities. Open in Godot's inspector or any text editor.
- `data/items/*.tres`: one file per item (cost, recipe, stats, effect numbers). Drop a new `.tres` there to add an item.
- `data/items/shop_rules.tres`: starting gold, sell-back share, suggested builds per class.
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
| `data/` | Champion resource files; `data/items/` holds item and shop resource files |
| `items/` | Item data class, inventory, shop rules |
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
