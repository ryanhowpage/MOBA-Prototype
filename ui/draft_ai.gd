class_name DraftAI
extends RefCounted
## The Draft Tool's mock-draft opponent (ui/draft_tool.gd). Client-only: it
## never runs in a real match. Its priorities come from a tier list
## (DraftToolStore): higher rows first, and left to right inside a row.
##
## Styles:
##   "follow"  takes the best free Voyager on its list, nudged only away from
##             a third copy of a class.
##   "balanced" (default) adds team needs (a class it lacks, ranged damage,
##             energy vs kinetic mix) and the bot-sim synergy and counter
##             numbers (net/learned_draft.gd).
##   "counter" weighs counters to the enemy's picks most.
## Bans take what its list rates highest, plus (balanced/counter) what hurts
## its own picks most and pairs best with the enemy's.
##
## rank() returns every candidate scored with a short reason, best first, so
## the screen can show "why it wants this pick".

const STYLES := ["follow", "balanced", "counter"]
const STYLE_LABELS := {"follow": "Follow Tier List", "balanced": "Balanced", "counter": "Counter-Pick"}
## Per style: weight of tier rank, team needs, sim synergy, sim counter.
const WEIGHTS := {
	"follow": [1.0, 0.25, 0.0, 0.0],
	"balanced": [1.0, 1.0, 1.0, 1.0],
	"counter": [0.7, 0.6, 0.5, 3.0],
}
const RANGED_CLASSES := ["Marksman", "Mage"]

var style := "balanced"
## Random spread added to every score so two mocks don't go the same way.
var jitter := 0.015
var _rng := RandomNumberGenerator.new()


func _init(seed_value := 0) -> void:
	if seed_value != 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()


## How much `list` wants `id`: 1.0 for the first Voyager of the top row,
## down to just above 0 for the last of the bottom row; 0 when unranked.
static func tier_score(list: Dictionary, id: String) -> float:
	var rows: Array = list.get("rows", [])
	if rows.is_empty():
		return 0.0
	var at := DraftToolStore.tier_of(list, id)
	if at.x < 0:
		return 0.0
	var n: int = rows[at.x].ids.size()
	var in_row := 1.0 - 0.8 * float(at.y) / float(maxi(n, 1))
	return (float(rows.size() - at.x - 1) + in_row) / float(rows.size())


## Every id in `free` scored for a pick (or ban when `ban`) by a team
## holding `mine` (ids) against `theirs` (ids of every other team's picks),
## best first: [{id, score, reason}]. `by_id` maps ids to ChampionData.
func rank(free: Array, mine: Array, theirs: Array, list: Dictionary, by_id: Dictionary,
		learned: LearnedDraft, ban := false) -> Array:
	var w: Array = WEIGHTS.get(style, WEIGHTS["balanced"])
	var out: Array = []
	var my_classes := {}
	var has_ranged := false
	var energy := 0
	for id in mine:
		var d = by_id.get(id)
		if d == null:
			continue
		my_classes[d.champion_class] = my_classes.get(d.champion_class, 0) + 1
		has_ranged = has_ranged or d.champion_class in RANGED_CLASSES
		if ChampionBrowser.damage_profile(d) == "Energy":
			energy += 1
	for id in free:
		var d = by_id.get(id)
		if d == null:
			continue
		var parts := {}
		var t := tier_score(list, id)
		parts["tier"] = t * w[0]
		if ban:
			if learned != null and w[3] > 0.0:
				# How hard this Voyager counters what we already hold.
				parts["counter"] = _mean(mine.map(func(m): return float(learned.counter.get(id + "|" + m, 0.0)))) * w[3]
			if learned != null and w[2] > 0.0:
				parts["synergy"] = _mean(theirs.map(func(e): return _syn(learned, id, e))) * w[2]
		else:
			var need := 0.0
			var cls: String = d.champion_class
			var count: int = my_classes.get(cls, 0)
			if count == 0 and not mine.is_empty():
				need += 0.06
			elif count >= 2:
				need -= 0.15
			if not has_ranged and mine.size() >= 2 and cls in RANGED_CLASSES:
				need += 0.1
			if mine.size() >= 2 and energy == 0 and ChampionBrowser.damage_profile(d) == "Energy":
				need += 0.06
			parts["need"] = need * w[1]
			if learned != null:
				parts["synergy"] = _mean(mine.map(func(m): return _syn(learned, id, m))) * w[2]
				parts["counter"] = _mean(theirs.map(func(e): return float(learned.counter.get(id + "|" + e, 0.0)))) * w[3]
		var score := 0.0
		for k in parts:
			score += parts[k]
		score += _rng.randf_range(-jitter, jitter)
		out.append({"id": id, "score": score, "reason": _reason(parts, list, id, d, ban, mine, theirs, has_ranged, energy, by_id)})
	out.sort_custom(func(a, b) -> bool: return a.score > b.score)
	return out


## The id to lock in, or "" when nothing is free.
func choose(free: Array, mine: Array, theirs: Array, list: Dictionary, by_id: Dictionary,
		learned: LearnedDraft, ban := false) -> String:
	var r := rank(free, mine, theirs, list, by_id, learned, ban)
	return r[0].id if not r.is_empty() else ""


static func _syn(learned: LearnedDraft, a: String, b: String) -> float:
	return float(learned.synergy.get(a + "|" + b if a < b else b + "|" + a, 0.0))


static func _mean(values: Array) -> float:
	if values.is_empty():
		return 0.0
	var s := 0.0
	for v in values:
		s += float(v)
	return s / values.size()


## One plain sentence on what drives this score most.
func _reason(parts: Dictionary, list: Dictionary, id: String, d, ban: bool, mine: Array,
		theirs: Array, has_ranged: bool, energy: int, by_id: Dictionary) -> String:
	var at := DraftToolStore.tier_of(list, id)
	var row_label := ""
	if at.x >= 0:
		row_label = str(list.rows[at.x].label)
	var best := "tier"
	var best_v := -INF
	for k in parts:
		if k != "tier" and parts[k] > best_v:
			best_v = parts[k]
			best = k
	if best_v < 0.03:
		best = "tier"
	if ban:
		match best:
			"counter":
				return "Strong into %s in bot sims" % _names(mine, by_id)
			"synergy":
				return "Pairs well with %s in bot sims" % _names(theirs, by_id)
		return "Rated %s on its list, ban it before it's taken" % row_label if row_label != "" else "Not on its list"
	match best:
		"need":
			if not has_ranged and d.champion_class in RANGED_CLASSES:
				return "Its team has no ranged damage yet"
			if energy == 0 and ChampionBrowser.damage_profile(d) == "Energy":
				return "Adds energy damage: its team is all kinetic so far"
			return "Its team has no %s yet" % d.champion_class
		"synergy":
			return "Pairs well with %s in bot sims" % _names(mine, by_id)
		"counter":
			return "Strong into %s in bot sims" % _names(theirs, by_id)
	if at.x < 0:
		return "Not on its list, best of what's left"
	if at.y == 0 and at.x == 0:
		return "Top of its list and still free"
	return "Rated %s on its list" % row_label


static func _names(ids: Array, by_id: Dictionary) -> String:
	var names: Array = []
	for id in ids.slice(0, 2):
		var d = by_id.get(id)
		if d != null:
			names.append(d.display_name)
	if ids.size() > 2:
		names.append("others")
	return " and ".join(names) if not names.is_empty() else "its picks"
