# Utility Spells

_The utility spells and their numbers. Moved out of the top-level README on 2026-12-12; see [the docs index](../README.md)._

## Utility spells

Every player takes two utility spells, on **D** and **F**, from a pool of ten open to every Voyager. Pick them on Voyager select (single player) or in the online draft, any time until the match starts; teammates see your picks in the draft, and everyone sees them on the scoreboard. If you don't choose, you get your class's pair, which is also what bots take and what the pick screen suggests. Positionless: a class pair is only a default.

| Spell | What it does | Cooldown |
| --- | --- | --- |
| Jump Drive | Instant 5 m teleport toward the cursor | 300 s |
| Sprint Jets | +45% move speed, fading over 3 s (units never block you) | 180 s |
| Field Medkit | Heals you and the most hurt allied Voyager within 8 m for 90 + 15 per level after 1; both get +25% move speed for 2 s | 210 s |
| Barrier Pulse | Shields you and every allied Voyager within 8 m for 70 + 10 per level after 1, for 2.5 s | 210 s |
| Thermite Tag | The enemy Voyager nearest the cursor within 6 m burns for 70 + 14 per level after 1 energy damage over 5 s, is revealed and heals 40% less | 180 s |
| Jammer | The enemy Voyager nearest the cursor within 6 m is slowed 30%, deals 20% less damage and takes 12% more for 2.5 s | 210 s |
| System Purge | Removes stuns, slows and silences on you, then 1 s of immunity to new ones. Works while stunned | 210 s |
| Salvage Claw | 400 + 30 per level after 1 kinetic damage to the monster, Salvage drone or enemy minion nearest the cursor within 5 m (never a Voyager); heals you 10% of max health. Passive while equipped: +3 health and +2 mana regen a second in the jungle (off the lanes, outside the bases) | 70 s |
| Relay Transit | 4 s channel, then you arrive at the allied tower (recaptured ruins too), lane minion or ward nearest the cursor at the start of the channel. You land at the marker even if the minion moves. Taking damage or losing the target cancels the channel without spending the cooldown. The cooldown starts on landing. Usable from 6:00. Channels on a sigil relay pad with a marker at the landing (your team, and enemies who can see the spot) | 300 s |
| Revive | Only while dead: respawn at once in your fountain | 360 s |

**Rules.** Ability haste leaves utility spell cooldowns unchanged. [Reactor](reactor-pages.md) choices can shorten them with Spell Battery or extend them with Slow Spool. Spells start ready, except Relay Transit, which unlocks at 6:00. Spells aren't abilities: they cost no mana and work while silenced, but not while stunned (except System Purge). A spell that finds no target (Thermite Tag, Jammer, Salvage Claw, Relay Transit) does nothing and costs nothing; the HUD says why. The bottom panel shows D and F beside R with their cooldowns (hover for numbers). Once an enemy uses a spell, its cooldown shows on the scoreboard (and under its health bar if the 1v1 practice option is on).

**Bots** use theirs on simple triggers: heal, shield or escape when low with an enemy close, Field Medkit or Barrier Pulse for a hurt teammate, Thermite Tag on a hurt enemy, Jammer on an enemy hitting their team, System Purge out of a stun, Jump Drive or Sprint Jets to finish a kill, Salvage Claw to finish a monster or big minion, Relay Transit from the fountain toward a far lane, and Revive when the respawn wait is over 12 s.

**Tuning:** `data/spells/<id>.tres` (one file per spell; a `SpellData`, which is an `AbilityData` with a few spell fields) and `data/spell_rules.tres` (which spells are in the pool, in what order, and each class's pair). Test: `godot --headless --path . res://tests/utility_spells_smoke.tscn`.
