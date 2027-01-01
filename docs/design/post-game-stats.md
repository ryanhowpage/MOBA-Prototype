# Post-Game Stats And MVP

_The post-game screen, stats and MVP rules._

## Post-game stats and MVP

When a match ends, single player or online, the post-game screen shows the
result, the map and match length, the MVP and a table of every Voyager
grouped by team. Hold Tab to swap to the classic scoreboard (items and
spells); hover a row for its full breakdown. In single player, R plays again,
F1 goes back to Voyager select and Esc to the main menu. Online, the screen
stays up for `results_time` (30 s, in `data/draft_rules.tres`) before
everyone goes back to the lobby.

**Top Plays:** after an online match the server recorded (`--record`, as the
DEV and LIVE servers do), the screen opens on the Top Plays tab, with the
table one tab away. The server follows the match for its best moments (runs of
kills, comebacks, won fights: the points are in `net/top_plays.gd`), cuts up to
three out of the recording at the end and sends them, about 80 KB each
(`net/top_plays_reel.gd`). The player's own game plays them behind the results
(`net/clip_player.gd`), seen as a spectator sees the match, so what shows is
the real scene and not a video. Without any plays the table takes over. Tests:
`top_plays_smoke`, and `top_plays_online` in `tools/ci/run_tests.py`.

**Columns:** level, K/D/A, KDA ((kills + assists) / deaths, deaths counted as
at least 1), CS (minions and jungle monsters), gold earned (during the match,
not what's left), damage to Voyagers with a bar split by type (orange
kinetic, violet energy, white true), damage taken, damage mitigated (what
Kinetic Resist and Energy Resist stopped), healing, shielding, crowd control (seconds
of stun and slow on enemy Voyagers), tower and gate takedowns, objective
takedowns (Relay Leviathan, the Salvage drone that drops the reward), wards
(placed plus enemy wards destroyed) and MVP score. The best value in each
column is gold. The hover breakdown adds kinetic, energy and true damage
taken, total damage and damage to structures, healing and shielding on allies,
largest killing spree, largest multi-kill (kills less than 10 s apart), time
dead and first blood.

**How stats count:** damage is what landed, overkill left out, and a hit a
shield soaks up still counts. Healing counts health actually restored by your
abilities, spells, items (potions too) and lifesteal, on anyone; regeneration
and the fountain don't count. Shielding counts how much a shield went up by,
so a small shield over a bigger one adds nothing. A takedown goes to the
Voyager who landed the last hit and to every Voyager whose damage landed on
the tower or objective in the last 10 seconds, so a minion's last hit still
credits the Voyagers who were pushing.

**MVP formula** (weights in `data/mvp_rules.tres`): for each metric, a
player's value is divided by the best value anyone reached that match, so the
leader gets 1.0 and everyone else a share. Each share is multiplied by its
weight and the results are added. Kill participation is already a share
((kills + assists) / the team's kills, capped at 1), so it isn't divided
again. Winners get +10% on top. The MVP is the winning team's highest score;
the highest score on a losing team gets the silver **ACE** badge (named on
the MVP card and in the table). Ties go to the better KDA, then more damage
to Voyagers.

| Metric | Weight | What it measures |
| --- | --- | --- |
| KDA | 25 | (kills + assists) / max(1, deaths) |
| Kill participation | 10 | (kills + assists) / team kills |
| Damage | 15 | damage to enemy Voyagers, all types |
| Frontline | 10 | damage taken from enemies + damage mitigated |
| Support | 10 | healing and shielding on allied Voyagers (not yourself) |
| Objectives | 10 | tower and gate takedowns + 2 x objective takedowns |
| Gold | 8 | gold earned |
| Farm | 5 | minions + jungle monsters |
| Crowd control | 5 | seconds of stun and slow on enemy Voyagers |
| Vision | 2 | wards placed + enemy wards destroyed |

The weights add up to 100, so leading every metric on the losing team scores
100, and on the winning team 110. KDA carries the most weight, but a player
can't win MVP on KDA alone: a 3/0/0 who did nothing else scores well below a
support who kept the team alive, soaked damage and took the objectives. The
MVP card lists the three metrics that gave the MVP the most points.

**The Summary:** the results open on a full-window scene
(`ui/results_summary.gd`, filmed by `visuals/results_stage.gd`): the MVP
stands in front of its core after a win, your own Voyager after a loss. The
numbers count up, the level, mastery and season bars fill, and a skin the
match opened has a button to its reveal (`ui/unlock_reveal.gd`). Everyone
stands along the bottom, and Scoreboard, Gold and Top Plays are tabs. The Top
Plays load when their tab opens. New players' first matches keep their own
short summary.

**Online:** the server tracks every stat (`core/match_stats.gd`, one
`MatchStats` per Voyager), scores the MVP once, and sends the rows with the
match result (protocol 14), so every client shows the same numbers.

Tests: `godot --headless --path . res://tests/post_game_smoke.tscn` (stats,
the formula and the screen, on The Spire and Relay Prime);
`tests/restart_smoke.tscn` with `tests/quick_end_server.tscn` checks the
online screen gets the server's stats. `godot --path . --resolution 1280x720
res://tests/post_game_screenshot.tscn -- /tmp/shots 5 90` screenshots it
after a 90-second bot match (needs a window; a last argument `1` shows a loss).
