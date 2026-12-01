class_name PracticeLog
extends RefCounted
## The Practice Range's meter (core/practice_range.gd): every hit, heal and
## shield the tracked Voyager (the player) lands, split by what it came from,
## plus a DPS meter. MatchStats forwards each record_damage, record_heal and
## record_shield here while Game.practice is set; Unit.pending_source says
## which ability, item active or basic attack is landing at that moment.
##
## Rows are keyed by label: "Q: Breach Charge", "Basic attacks", "Item:
## Grapnel Launcher", "Spell: Medkit", "Pet", or "Passive, items and other" for everything
## that lands outside an ability (passives, burns, on-hit procs from items
## while no attack is landing, zones left behind).

## Seconds of damage the "now" DPS reading averages over.
const WINDOW := 5.0
const OTHER := "Passive, items and other"
const ATTACKS := "Basic attacks"

## The champion whose output is measured.
var tracked = null
## label -> {"damage", "heal", "shield", "hits", "biggest"}
var rows := {}
## [match_time, amount] for each damage event, oldest first (the last WINDOW s).
var _recent: Array = []
var total_damage := 0.0
var total_heal := 0.0
var total_shield := 0.0
## Match time of the first and the latest damage since the last reset (-1: none).
var first_at := -1.0
var last_at := -1.0


func reset() -> void:
	rows.clear()
	_recent.clear()
	total_damage = 0.0
	total_heal = 0.0
	total_shield = 0.0
	first_at = -1.0
	last_at = -1.0


## Damage `amount` (after resists, overkill removed) from `src` on `target`.
func note_damage(src, target, amount: float) -> void:
	if amount <= 0.0 or not _is_ours(src) or target == null or target.team == tracked.team:
		return
	var row := _row(_label(src))
	row["damage"] += amount
	row["hits"] += 1
	row["biggest"] = maxf(row["biggest"], amount)
	total_damage += amount
	var now := Game.match_time
	if first_at < 0.0:
		first_at = now
	last_at = now
	_recent.append([now, amount])
	_trim(now)


func note_heal(src, _target, amount: float) -> void:
	if amount <= 0.0 or not _is_ours(src):
		return
	_row(_label(src))["heal"] += amount
	total_heal += amount


func note_shield(src, _target, amount: float) -> void:
	if amount <= 0.0 or not _is_ours(src):
		return
	_row(_label(src))["shield"] += amount
	total_shield += amount


## Damage per second over the last WINDOW seconds (or since the first hit,
## when that was more recent).
func dps_now() -> float:
	if first_at < 0.0:
		return 0.0
	var now := Game.match_time
	_trim(now)
	var sum := 0.0
	for e in _recent:
		sum += e[1]
	return sum / clampf(now - first_at, 1.0, WINDOW)


## Average damage per second from the first hit to the latest one (at least
## one second, so a single burst reads as its damage).
func dps_total() -> float:
	if first_at < 0.0:
		return 0.0
	return total_damage / maxf(1.0, last_at - first_at)


## Seconds from the first hit to the latest one.
func fight_seconds() -> float:
	return 0.0 if first_at < 0.0 else last_at - first_at


## The rows as [label, row] pairs: abilities in slot order (Q, W, E, R),
## then basic attacks, item actives, pet, and the rest.
func sorted_rows() -> Array:
	var out := []
	for label in rows:
		out.append([label, rows[label]])
	out.sort_custom(func(a, b) -> bool: return _order(a[0]) < _order(b[0]) or (_order(a[0]) == _order(b[0]) and a[0] < b[0]))
	return out


func _order(label: String) -> int:
	for i in ["Q:", "W:", "E:", "R:", "D:", "F:"].size():
		if label.begins_with(["Q:", "W:", "E:", "R:", "D:", "F:"][i]):
			return i
	if label == ATTACKS:
		return 10
	if label.begins_with("Item:"):
		return 11
	if label.begins_with("Spell:"):
		return 11
	if label == "Pet":
		return 12
	return 20


func _row(label: String) -> Dictionary:
	if not rows.has(label):
		rows[label] = {"damage": 0.0, "heal": 0.0, "shield": 0.0, "hits": 0, "biggest": 0.0}
	return rows[label]


func _trim(now: float) -> void:
	while not _recent.is_empty() and now - _recent[0][0] > WINDOW:
		_recent.pop_front()


## True if `src` is the tracked champion or its pet.
func _is_ours(src) -> bool:
	if tracked == null or not is_instance_valid(tracked) or src == null or not is_instance_valid(src):
		return false
	if src == tracked:
		return true
	return src.is_pet and src.owner_champ == tracked


## What is landing now, as a row label (see the class comment).
func _label(src) -> String:
	if src != tracked:
		return "Pet"
	var from = Unit.pending_source
	if from is String and from == "attack":
		return ATTACKS
	if from is AbilityData:
		var a: AbilityData = from
		# An ability in one of the tracked champion's slots: "Q: name".
		for key in tracked.abilities:
			var mine = tracked.abilities[key]
			if mine != null and (mine == a or mine.display_name == a.display_name):
				return "%s: %s" % [key, a.display_name]
		for key in tracked.base_abilities:
			var base = tracked.base_abilities[key]
			if base != null and base.display_name == a.display_name:
				return "%s: %s" % [key, a.display_name]
		if tracked.inventory != null:
			for it in tracked.inventory.active_items():
				if it.active == a or (it.active != null and it.active.display_name == a.display_name):
					return "Item: %s" % it.display_name
		return a.display_name
	if from is SpellData:
		return "Spell: %s" % from.display_name
	return OTHER
