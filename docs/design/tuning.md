# Tuning

_Where balance numbers live and how to change them. Moved out of the top-level README on 2026-12-12; see [the docs index](../README.md)._

## Reactor pages

The [page reference](reactor-pages.md) follows `data/reactor_page.tres` for options, effects and class defaults. `data/reactor_page_rules.gd` defines the budget, row caps, Module gate and saved page limit. `core/reactor_page.gd` checks eligibility and dispatches gameplay events.

## Reading the review sheet

The [Design Tools review sheet](../../tools/design_app/pages/review/index.html) compares simulated win rates. **Today** combines random lineups from several DEV builds. Check its date range before interpreting changes. **Change** compares Today with **Previous Patch** in win-rate points. To compare consecutive GitHub simulation runs, use the earlier GitHub Loops column instead. A difference between runs can reflect several changes, including the addition of Reactor loadouts.

## Evaluating lane bots

The [lane evaluator](../../tools/rl/README.md#evaluate-a-format-2-export) compares an exported policy against the rule bot and a copy of itself using Payload and Rivet on both sides. It runs separately from training and normal matches.

The farming table pools last hits and elapsed minutes against the rule bot. Compare the overall rate with each Voyager's rate. The minion count at the time limit only includes games that lasted that long. If no game reached the limit, the ceiling is unavailable. The no-effect table separates failed last-hit and ability orders from deliberate waits for a predicted last hit.

Use `eval.md` to compare the same Voyager across sides and opponents. Check the game count before interpreting the timed results. Games that end early appear in the terminal table only. The intervals describe how often the policy had a strict advantage across seeds. Ties do not count as leads, and fewer deaths are better. Use `eval.json` to inspect individual games and the policy hash.

## Tuning

Everything balance-related lives in data, not code:

- Bot drafts use [bot_draft_weights.json](../../data/bot_draft_weights.json) to score each Voyager by individual strength, synergy with teammates and matchups against enemy picks. The December 13 DEV refresh uses 446 simulated games.
- `data/match_setup.tres`: `team_size` (1 to 5; 1 is the old 1v1, 3 is 3v3) and a roster per team. The first blue Voyager is you unless you pick another on the select screen; everyone else is a bot. On The Delta, single player ignores the rosters and gives every bot you didn't pick a random Voyager; tests and sims started without the select screen still use them. The select screen's team sizes go up to the shorter roster's length, and any `ChampionData` `.tres` in `data/` appears there automatically.
- `data/<champion>.tres`: Voyager stats, sight radius, abilities (damage, cooldowns, stun and slow durations, and the `*_per_rank` values each rank adds), the ultimate (the ability with key R), the passive (`passive`: a trigger, an effect and its numbers; see `abilities/passive_data.gd`), the bot's `skill_priority` and the Voyager's `talents` (four TalentTier resources, two TalentOption each: a name, a description, `ability_mods` such as `{"Q": {"slow_pct": 0.3, "slow_duration": 1.5}}` or `{"E": {"charges": 1}}`, and a `bot_weight`; see `data/talent_option.gd`, and the "Talent effects" fields in `abilities/ability_data.gd` for charges, drain, burn, healing cut, cooldown refunds, buffs, self shields and cleanses). Open in Godot's inspector or any text editor. Each file is named after its Voyager (`beepis.tres` is Beepis).
- `data/mvp_rules.tres`: MVP score weights and the winners' bonus (see [Post-game stats and MVP](post-game-stats.md#post-game-stats-and-mvp)).
- `data/leveling.tres`: level cap, XP per level, the levels at which ranks unlock, kill XP and the default stat talents (used only by a Voyager with no talents of its own).
- `data/stat_points.tres`: what a leftover skill point buys (each option's flat `stats` and percent `stats_pct` per point) and an optional cap per option.
- `data/spells/*.tres` and `data/spell_rules.tres`: utility spells and each class's default pair (see [Utility spells](utility-spells.md#utility-spells)).
- `data/items/*.tres`: one file per item (cost, recipe, stats, effect numbers, ward charges and durations). Drop a new `.tres` there to add an item.
- `data/items/shop_rules.tres`: starting gold, passive and kill gold, sell-back share, fallback builds per class.
- `data/items/champion_builds.tres`: recommended build paths per Voyager, shown in the shop and followed by bots (each path's `bot_weight` sets how often).
- `entities/minion.gd` (`configure`): minion stats.
- `data/tower_rules.tres`: tower health, damage and range per tier, the shot ramp, and tower and gate gold.
- `core/main.gd`: wave timing. `core/bot_ai.gd`: `miss_last_hit_chance` makes the bot easier or harder.

### Bot last hits

In `data/bot_tuning.tres`, `ability_last_hits` is on by default. Bots consider damaging skillshots, areas and fields with a cooldown of at most 10 seconds (`ability_last_hit_max_cd`). They wait at least 4 seconds between these casts (`ability_last_hit_gap`). Before casting they need at least 50% mana (`ability_last_hit_mana`), and afterwards they must still have enough for every learned basic ability, including those on cooldown.

### Bot lane presence

The following settings are in `data/bot_tuning.tres`.

- `objective_leave_margin` adds 4 seconds to estimated travel time when deciding when to leave for an uncontested objective. A healthy bot can spend up to 10 seconds finishing a nearby wave (`objective_wave_seconds`).
- `squad_wave_bias` gives bots already farming a wave a selection penalty of 25 when forming an objective squad. Push and defense calls skip that penalty.
- `shop_wave_wait` lets a healthy bot farm for up to 15 seconds when minions block a shopping recall and no enemy Voyager is nearby.
- `push_side_farmer` enables a side-lane farmer during an uncontested group push.

In `tests/bot_sim.gd` reports, compare `lane_minions_unattended` with `lane_minions_died` for the same team and time bucket. The first counts enemy lane minions that died outside XP range of every living allied Voyager. The second counts all enemy lane minion deaths. Both exclude Haulers and Siege Walkers.

### Match setup

To swap who you play, put a different Voyager first in `blue_team` in `data/match_setup.tres`. To make the fog lighter or darker, change `fog_alpha` in `core/fog_overlay.gd`.
