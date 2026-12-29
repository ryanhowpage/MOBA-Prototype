class_name MatchStats
extends RefCounted
## One champion's numbers for the current match, kept by the simulation (the
## server online) and shown on the post-game screen. Kills, deaths, assists,
## CS and gold stay on Champion as before; this holds everything else.
##
## Recorded from: Unit.take_damage (damage dealt, taken and mitigated),
## Champion.heal and Unit.grant_shield (healing and shielding, credited to the
## champion who gave them), Unit.mark_cc (crowd control), Game.award_gold
## (gold earned) and Game._on_unit_died (farm, takedowns, sprees, wards).
##
## summary_rows() turns every champion into a plain Dictionary row (safe to
## send over the network) and scores the MVP with data/mvp_rules.tres.

## Seconds between kills that still count toward one multi-kill.
const MULTI_KILL_WINDOW := 10.0
## Seconds a champion's damage on a tower or objective counts toward its takedown.
const TAKEDOWN_WINDOW := 10.0
## Every source gold is recorded under (Game.award_gold), and what it covers.
const GOLD_SOURCES := {
	"passive": "Income every Voyager gets over time",
	"minion": "Minion last hits",
	"camp": "Jungle monsters and the Prism Koi",
	"kill": "Voyager kills",
	"bounty": "Ending a kill streak",
	"assist": "Assists, with their share of a bounty",
	"structure": "Towers and gates destroyed",
	"ruin": "Destroying a recaptured tower: a share of its price",
	"drone": "Salvage drones and what they drop",
	"hauler": "The Salvage Hauler",
	"jammer": "Captured Jammers",
	"leviathan": "Relay Leviathan and gate fights won",
	"siege_walker": "Destroying a Siege Walker",
	"reactor": "Capturing and holding the Delta's Reactor",
	"elimination": "Knocking out a team",
	"ward": "Wards destroyed",
	"pet": "Pets killed",
	"item": "Items that pay gold",
	"ability": "Voyager passives that pay gold",
	"bond": "Bonds that pay gold",
	"reactor_page": "Reactor Modules that pay gold by themselves",
	"other": "Anything not listed",
}
## The groups screens show the sources in, always in this order. The server
## sends spectators each team's gold by group (WatchFeed.stats).
const GOLD_GROUPS := {
	"Minions": ["minion"],
	"Towers": ["structure", "ruin"],
	"Jungle": ["camp"],
	"Fights": ["kill", "bounty", "assist"],
	"Objectives": ["drone", "hauler", "jammer", "leviathan", "siege_walker", "reactor", "elimination"],
	"Income": ["passive", "item", "ability", "ward", "pet", "bond", "reactor_page", "other"],
}

## Damage dealt to enemy champions, by type: [kinetic, energy, true].
var damage_to_champions := [0.0, 0.0, 0.0]
## Damage dealt to anything (champions, minions, monsters, structures).
var damage_total := 0.0
## Damage dealt to towers, gates and the core.
var damage_to_structures := 0.0
## Damage taken from enemies, by type: [kinetic, energy, true]. Shields count:
## a hit a shield soaks up is still damage taken.
var damage_taken := [0.0, 0.0, 0.0]
## Damage armor and energy resist stopped (before it reached shields or health).
var damage_mitigated := 0.0
## Health restored by this champion's abilities, spells, items and lifesteal,
## on anyone (itself included). Regeneration and the fountain don't count.
var healing := 0.0
## The part of `healing` given to allied champions other than itself.
var healing_allies := 0.0
## Shield granted (the amount a shield went up by), on anyone.
var shielding := 0.0
## The part of `shielding` given to allied champions other than itself.
var shielding_allies := 0.0
## Seconds of stun and slow put on enemy champions.
var cc_seconds := 0.0
## Gold earned during the match, whatever was spent since.
var gold_earned := 0.0
## Where `gold_earned` came from: source (GOLD_SOURCES) -> gold. Adds up to it.
var gold_by_source := {}
## Jungle monsters and objective creatures killed (last hits).
var monsters := 0
## Towers and lane gates destroyed: last hit, or damage in the last TAKEDOWN_WINDOW.
var towers := 0
## Relay creature kills and final salvage drone kills, counted the same way.
var objectives := 0
var wards_placed := 0
var wards_destroyed := 0
var first_blood := false
var largest_spree := 0
var largest_multi_kill := 0
var time_dead := 0.0
## Critical hits landed on enemies: basic attacks and abilities.
var attack_crits := 0
var spell_crits := 0

var _spree := 0
var _multi := 0
var _last_kill_at := -INF


## Adds `amount` earned from `source` (a key of GOLD_SOURCES).
func note_gold(source: String, amount: float) -> void:
	if source == "champion":
		source = "kill"
	gold_earned += amount
	gold_by_source[source] = gold_by_source.get(source, 0.0) + amount


## Records `amount` already noted under `from` as earned from `to` instead.
func move_gold(from: String, to: String, amount: float) -> void:
	gold_by_source[from] = gold_by_source.get(from, 0.0) - amount
	gold_by_source[to] = gold_by_source.get(to, 0.0) + amount


## `sources` with any this version doesn't know (from a newer server) counted
## under "other".
static func known_gold(sources: Dictionary) -> Dictionary:
	var out := {}
	for key in sources:
		var known: String = key if GOLD_SOURCES.has(key) else "other"
		out[known] = out.get(known, 0) + sources[key]
	return out


## Gold per group (GOLD_GROUPS order) in `sources`.
static func gold_groups(sources: Dictionary) -> Array:
	sources = known_gold(sources)
	return GOLD_GROUPS.values().map(func(keys: Array) -> float:
		return _sum(keys.map(func(key: String) -> float: return float(sources.get(key, 0)))))


## `sources` in whole gold, for match records. Empty sources are left out.
static func whole_gold(sources: Dictionary) -> Dictionary:
	var out := {}
	for key in sources:
		if roundi(sources[key]) > 0:
			out[key] = roundi(sources[key])
	return out


## A champion kill landed by this champion at match time `now`.
func note_kill(now: float) -> void:
	_spree += 1
	largest_spree = maxi(largest_spree, _spree)
	_multi = _multi + 1 if now - _last_kill_at <= MULTI_KILL_WINDOW else 1
	largest_multi_kill = maxi(largest_multi_kill, _multi)
	_last_kill_at = now


## Kills in a row since this champion last died (sets its bounty).
func spree() -> int:
	return _spree


## This champion died: its spree ends.
func note_death() -> void:
	_spree = 0


func damage_to_champions_total() -> float:
	return damage_to_champions[0] + damage_to_champions[1] + damage_to_champions[2]


# ------------------------------------------------------------ recording

## Credits `amount` of damage of type `kind` from `src` landing on `target`
## (overkill removed); `mitigated` is what armor or energy resist stopped.
## Called by Unit.take_damage.
static func record_damage(src, target, amount: float, mitigated: float, kind: int) -> void:
	if amount <= 0.0 and mitigated <= 0.0:
		return
	if Game.practice != null:
		Game.practice.meter.note_damage(src, target, amount, kind)
		Game.practice.meter.note_taken(src, target, amount, kind)
	# A pet's damage counts for its owner, and a Mirage decoy's for Mirage.
	if src != null and src.is_pet and src.owner_champ != null and is_instance_valid(src.owner_champ):
		src = src.owner_champ
	elif src is Decoy and src.maker != null and is_instance_valid(src.maker):
		src = src.maker
	var k := clampi(kind, 0, 2)
	if src != null and src.is_champion and src.stats != null and src.team != target.team:
		var s: MatchStats = src.stats
		s.damage_total += amount
		if target.is_champion:
			s.damage_to_champions[k] += amount
		elif target.is_structure:
			s.damage_to_structures += amount
	if target.is_champion and target.stats != null and (src == null or src.team != target.team):
		target.stats.damage_taken[k] += amount
		target.stats.damage_mitigated += mitigated


## Counts a critical hit (Crits.ATTACK or Crits.SPELL) landed by `src`.
static func record_crit(src, crit_kind: int) -> void:
	if src == null or not is_instance_valid(src) or not src.is_champion or src.stats == null:
		return
	if crit_kind == Crits.SPELL:
		src.stats.spell_crits += 1
	else:
		src.stats.attack_crits += 1


## Credits a heal of `amount` (what health actually went up by) from `src` on `target`.
static func record_heal(src, target, amount: float) -> void:
	if Game.practice != null and amount > 0.0:
		Game.practice.meter.note_heal(src, target, amount)
	if amount <= 0.0 or src == null or not is_instance_valid(src) or not src.is_champion or src.stats == null:
		return
	src.stats.healing += amount
	if target != src and target.is_champion and target.team == src.team:
		src.stats.healing_allies += amount


## Credits a shield of `amount` (what the shield went up by) from `src` on `target`.
static func record_shield(src, target, amount: float) -> void:
	if Game.practice != null and amount > 0.0:
		Game.practice.meter.note_shield(src, target, amount)
	if amount <= 0.0 or src == null or not is_instance_valid(src) or not src.is_champion or src.stats == null:
		return
	src.stats.shielding += amount
	if target != src and target.is_champion and target.team == src.team:
		src.stats.shielding_allies += amount


## Credits `seconds` of crowd control from `src` on enemy champion `target`.
static func record_cc(src, target, seconds: float) -> void:
	if seconds <= 0.0 or src == null or not is_instance_valid(src) or not src.is_champion or src.stats == null:
		return
	if target.is_champion and target.team != src.team:
		src.stats.cc_seconds += seconds


## The champions credited with destroying `u` (a tower, gate or objective):
## the killer if a champion, plus champions whose damage on it landed in the
## last TAKEDOWN_WINDOW seconds (Unit.stat_hitters). Only champions not on
## `owner_team` count, and with `only_team` >= 0 only champions on that team.
static func takedown_champions(u, killer_champ, owner_team: int, only_team := -1) -> Array:
	var out := []
	var since := Game.match_time - TAKEDOWN_WINDOW
	var cands := [killer_champ] if killer_champ != null else []
	for c in u.stat_hitters.keys():
		if is_instance_valid(c) and u.stat_hitters[c] >= since:
			cands.append(c)
	for c in cands:
		if c.team != owner_team and (only_team < 0 or c.team == only_team) and not out.has(c):
			out.append(c)
	return out


# ------------------------------------------------------------ summary

## Every champion in the match as a row for the post-game screen, MVP scored.
## `winner_team` is -1 while the match is still running. Row keys:
##   id, team, name, champion (resource path), class, level, kills, deaths,
##   assists, cs, monsters, gold, gold_earned, gold_by_source (GOLD_SOURCES ->
##   gold), items (ids), damage_to_champions
##   ([kinetic, energy, true]), damage_total, damage_to_structures,
##   damage_taken ([kinetic, energy, true]), damage_mitigated, healing,
##   healing_allies, shielding, shielding_allies, cc_seconds, towers,
##   objectives, wards_placed, wards_destroyed, first_blood, largest_spree,
##   largest_multi_kill, time_dead, score, parts (metric -> points), mvp.
static func summary_rows(winner_team: int) -> Array:
	var rows := []
	for u in Game.voyagers:
		if is_instance_valid(u) and u.is_champion and u.stats != null:
			rows.append(row_of(u))
	score_rows(rows, winner_team)
	return rows


static func row_of(c) -> Dictionary:
	var s: MatchStats = c.stats
	var items := []
	if c.inventory != null:
		for idx in Inventory.ITEM_SLOTS + 1:
			var slot := idx if idx < Inventory.ITEM_SLOTS else Inventory.WARD_SLOT
			var it: ItemData = c.inventory.get_slot(slot)
			items.append(it.id if it != null else "")
	return {
		"id": c.get_meta("net_id") if c.has_meta("net_id") else c.get_instance_id(),
		"team": c.team, "name": c.unit_name,
		"champion": c.data.resource_path if c.data != null else "",
		"skin": str(c.get_meta("skin", "")),
		"class": c.data.champion_class if c.data != null else "",
		"level": c.level, "kills": c.kills, "deaths": c.deaths, "assists": c.assists,
		"cs": c.cs, "monsters": s.monsters, "gold": c.gold, "gold_earned": int(s.gold_earned),
		"gold_by_source": whole_gold(s.gold_by_source),
		"items": items,
		"damage_to_champions": s.damage_to_champions.map(func(v): return roundf(v)),
		"damage_total": roundf(s.damage_total), "damage_to_structures": roundf(s.damage_to_structures),
		"damage_taken": s.damage_taken.map(func(v): return roundf(v)),
		"damage_mitigated": roundf(s.damage_mitigated),
		"healing": roundf(s.healing), "healing_allies": roundf(s.healing_allies),
		"shielding": roundf(s.shielding), "shielding_allies": roundf(s.shielding_allies),
		"cc_seconds": snappedf(s.cc_seconds, 0.1), "towers": s.towers, "objectives": s.objectives,
		"wards_placed": s.wards_placed, "wards_destroyed": s.wards_destroyed,
		"first_blood": s.first_blood, "largest_spree": s.largest_spree,
		"largest_multi_kill": s.largest_multi_kill, "time_dead": roundf(s.time_dead),
		"card": c.get_meta("card", []),
		"attack_crits": s.attack_crits, "spell_crits": s.spell_crits,
	}


## The raw value of each MVP metric for one row (see MvpRules).
static func metric_values(r: Dictionary, team_kills: int) -> Dictionary:
	var takedowns: int = r.kills + r.assists
	return {
		"kda": float(takedowns) / maxf(1.0, r.deaths),
		"kill_participation": minf(1.0, float(takedowns) / team_kills) if team_kills > 0 else 0.0,
		"damage": _sum(r.damage_to_champions),
		"frontline": _sum(r.damage_taken) + r.damage_mitigated,
		"support": r.healing_allies + r.shielding_allies,
		"objectives": r.towers + 2.0 * r.objectives,
		"gold": float(r.gold_earned),
		"farm": float(r.cs + r.monsters),
		"crowd_control": r.cc_seconds,
		"vision": float(r.wards_placed + r.wards_destroyed),
	}


## Adds "score", "parts" (metric -> points), "mvp" and "ace" to every row.
## See MvpRules for the formula. Exactly one row gets mvp = true (none if
## empty). Once the match has a winner, the MVP is the winning team's best
## player, and the best player on a losing team gets ace = true (the second
## badge); while it's still running, the best player overall is MVP.
static func score_rows(rows: Array, winner_team: int, rules: MvpRules = null) -> void:
	if rows.is_empty():
		return
	if rules == null:
		rules = MvpRules.get_rules()
	var w := rules.weights()
	var team_kills := {}
	for r in rows:
		team_kills[r.team] = team_kills.get(r.team, 0) + int(r.kills)
	var values := []
	var best := {}
	for r in rows:
		var v := metric_values(r, team_kills[r.team])
		values.append(v)
		for m in v:
			best[m] = maxf(best.get(m, 0.0), v[m])
	for i in rows.size():
		var r: Dictionary = rows[i]
		var parts := {}
		var total := 0.0
		for m in w:
			var share: float = values[i][m]
			if m != "kill_participation":
				share = values[i][m] / best[m] if best[m] > 0.0 else 0.0
			var pts: float = w[m] * share
			if winner_team >= 0 and r.team == winner_team:
				pts *= 1.0 + rules.win_bonus
			parts[m] = snappedf(pts, 0.1)
			total += pts
		r["score"] = snappedf(total, 0.1)
		r["parts"] = parts
		r["mvp"] = false
		r["ace"] = false
	var winners := rows.filter(func(r) -> bool: return int(r.team) == winner_team)
	if winner_team < 0 or winners.is_empty():
		_best_of(rows, rows, values)["mvp"] = true
		return
	_best_of(winners, rows, values)["mvp"] = true
	var losers := rows.filter(func(r) -> bool: return int(r.team) != winner_team)
	if not losers.is_empty():
		_best_of(losers, rows, values)["ace"] = true


## The best-scoring row of `pick` (a subset of `rows`; `values` lines up with
## `rows`).
static func _best_of(pick: Array, rows: Array, values: Array) -> Dictionary:
	var top: Dictionary = pick[0]
	for r in pick:
		if _beats(r, top, values[rows.find(r)], values[rows.find(top)]):
			top = r
	return top


static func _beats(a: Dictionary, b: Dictionary, va: Dictionary, vb: Dictionary) -> bool:
	if not is_equal_approx(a.score, b.score):
		return a.score > b.score
	if not is_equal_approx(va.kda, vb.kda):
		return va.kda > vb.kda
	return va.damage > vb.damage


## The MVP row, or an empty Dictionary.
static func mvp_of(rows: Array) -> Dictionary:
	for r in rows:
		if r.get("mvp", false):
			return r
	return {}


## The metrics that gave a row the most points, best first, as names.
static func top_reasons(r: Dictionary, count := 3) -> Array:
	var parts: Dictionary = r.get("parts", {})
	var keys := parts.keys()
	keys.sort_custom(func(a, b) -> bool: return parts[a] > parts[b])
	return keys.slice(0, count).filter(func(k) -> bool: return parts[k] > 0.0)


static func _sum(a: Array) -> float:
	var t := 0.0
	for v in a:
		t += float(v)
	return t
