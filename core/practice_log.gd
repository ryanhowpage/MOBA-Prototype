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

const COMBO_GAP := 3.0
const RECENT := 10.0
# Match time accumulates fractional frames. Keep exact boundaries inclusive.
const TIME_EPSILON := 0.00000001
const MAX_EVENTS := 4000
const TYPES := ["kinetic", "energy", "true"]


# Snapshot names while the units still exist. Never retain a despawned unit.
class Event:
	var time := Game.match_time
	var amount: float
	var kind: int
	var label: String
	var target_name: String
	var crit: bool
	var stat: String
	var taken: bool


class Summary:
	var rows := {}
	var targets := {}
	var split := {"kinetic": 0.0, "energy": 0.0, "true": 0.0}
	var damage := 0.0
	var support := 0.0
	var first := -1.0
	var last := -1.0
	var top := ""

	func add(e: Event) -> void:
		if not rows.has(e.label):
			rows[e.label] = {"damage": 0.0, "kinetic": 0.0, "energy": 0.0, "true": 0.0,
				"hits": 0, "crits": 0, "heal": 0.0, "shield": 0.0, "biggest": 0.0}
		var row: Dictionary = rows[e.label]
		row[e.stat] += e.amount
		if e.stat != "damage":
			support += e.amount
			return
		if first < 0.0:
			first = e.time
		last = e.time
		damage += e.amount
		row.hits += 1
		row.crits += int(e.crit)
		row.biggest = maxf(row.biggest, e.amount)
		if e.kind >= 0 and e.kind < TYPES.size():
			var key: String = TYPES[e.kind]
			row[key] += e.amount
			split[key] += e.amount
		targets[e.target_name] = targets.get(e.target_name, 0.0) + e.amount
		if top.is_empty() or targets[e.target_name] > targets[top]:
			top = e.target_name


var _session := Summary.new()
var _taken := Summary.new()
var _combo := Summary.new()
var _events: Array[Event] = []
var _recent := Summary.new()
var _recent_at := -1.0

## The champion whose output is measured.
var tracked = null
## Original panel fields share the session's running totals.
var rows: Dictionary = _session.rows
var total_damage := 0.0
var total_heal := 0.0
var total_shield := 0.0
## Match time of the first and the latest damage since the last reset (-1: none).
var first_at := -1.0
var last_at := -1.0


func reset() -> void:
	rows.clear()
	_session = Summary.new()
	_session.rows = rows
	_taken = Summary.new()
	_combo = Summary.new()
	_events.clear()
	_recent = Summary.new()
	_recent_at = -1.0
	total_damage = 0.0
	total_heal = 0.0
	total_shield = 0.0
	first_at = -1.0
	last_at = -1.0


## Damage `amount` (after resists, overkill removed) from `src` on `target`.
func note_damage(src, target, amount: float, kind := -1) -> void:
	if amount <= 0.0 or not _is_ours(src) or target == null or target.team == tracked.team:
		return
	var now := Game.match_time
	if last_at < 0.0 or now - last_at > COMBO_GAP + TIME_EPSILON:
		_combo = Summary.new()
	if first_at < 0.0:
		first_at = now
	last_at = now
	_record(_label(src), target, amount, "damage", kind)
	total_damage = _session.damage


## Record incoming damage separately from the player's output.
func note_taken(src, target, amount: float, kind: int) -> void:
	if amount <= 0.0 or not is_instance_valid(tracked) or target != tracked:
		return
	var label := "Environment"
	if src is Minion:
		label = "Minion"
	elif src is Tower:
		label = "Turret"
	elif is_instance_valid(src):
		label = src.unit_name
		if src is TrainingDummy and Unit.pending_source is AbilityData:
			label += " - " + Unit.pending_source.display_name
		elif src is Champion:
			label += " - " + _source_label(src)
	# For incoming damage the "target" column names who hit us, so the
	# meter legend reads "From: <attacker>".
	_record(label, src, amount, "damage", kind, true)


## Record effective healing by the player or their pet.
func note_heal(src, target, amount: float) -> void:
	if amount <= 0.0 or not _is_ours(src):
		return
	_record(_label(src), target, amount, "heal")
	total_heal += amount


## Record effective shielding by the player or their pet.
func note_shield(src, target, amount: float) -> void:
	if amount <= 0.0 or not _is_ours(src):
		return
	_record(_label(src), target, amount, "shield")
	total_shield += amount


func _record(label: String, target, amount: float, stat: String, kind := -1, taken := false) -> void:
	var e := Event.new()
	e.label = label
	e.target_name = target.unit_name if is_instance_valid(target) else ""
	e.amount = amount
	e.kind = kind
	e.stat = stat
	e.crit = stat == "damage" and Unit.pending_crit != Crits.NONE
	e.taken = taken
	if _events.size() == MAX_EVENTS:
		_events.pop_front()
	_events.append(e)
	_recent_at = -1.0
	if taken:
		_taken.add(e)
	else:
		_session.add(e)
		if last_at >= 0.0 and e.time - last_at <= COMBO_GAP + TIME_EPSILON:
			_combo.add(e)


func _summary(view: String) -> Summary:
	match view:
		"combo":
			return _combo
		"taken":
			return _taken
		"recent":
			# All readouts in the same frame share one traversal.
			if _recent_at != Game.match_time:
				_recent_at = Game.match_time
				_recent = Summary.new()
				for e in _events:
					if not e.taken and _recent_at - e.time <= RECENT + TIME_EPSILON:
						_recent.add(e)
			return _recent
	return _session


## Source rows in descending damage order, with ties sorted by label.
func view_rows(view: String) -> Array:
	var out := []
	var data := _summary(view).rows
	for label in data:
		out.append([label, data[label].duplicate()])
	out.sort_custom(func(a, b):
		if a[1].damage == b[1].damage:
			return a[0] < b[0]
		return a[1].damage > b[1].damage)
	return out


## Total damage in this view.
func view_total(view: String) -> float:
	return _summary(view).damage


## Time between first and last damage events, with a one-second minimum.
func view_seconds(view: String) -> float:
	var data := _summary(view)
	return maxf(1.0, data.last - data.first)


## Average damage per second across the view.
func view_dps(view: String) -> float:
	return view_total(view) / view_seconds(view)


## Amounts dealt as kinetic, energy and true damage.
func view_split(view: String) -> Dictionary:
	return _summary(view).split.duplicate()


## Healing and shielding combined.
func view_heal_shield(view: String) -> float:
	return _summary(view).support


## DPS in equal intervals. Multiply each rate by bucket width to recover damage.
func view_series(view: String, buckets: int) -> PackedFloat32Array:
	var series := PackedFloat32Array()
	if buckets <= 0:
		return series
	series.resize(buckets)
	var data := _summary(view)
	if data.damage <= 0.0 or data.first < 0.0:
		return series
	var width := view_seconds(view) / buckets
	var retained := 0.0
	for e in _events:
		if e.taken != (view == "taken") or e.stat != "damage":
			continue
		if e.time < data.first or e.time > data.last + TIME_EPSILON:
			continue
		var index := mini(int((e.time - data.first + TIME_EPSILON) / width), buckets - 1)
		series[index] += e.amount / width
		retained += e.amount
	# Evicted damage has no exact timestamp. Include it at the graph's left edge.
	series[0] += maxf(0.0, data.damage - retained) / width
	return series


## Display name of the target that took the most damage.
func view_target(view: String) -> String:
	return _summary(view).top


## Damage per second over the last WINDOW seconds (or since the first hit,
## when that was more recent).
func dps_now() -> float:
	if first_at < 0.0:
		return 0.0
	var now := Game.match_time
	var sum := 0.0
	for i in range(_events.size() - 1, -1, -1):
		var e := _events[i]
		if now - e.time > WINDOW + TIME_EPSILON:
			break
		if not e.taken and e.stat == "damage":
			sum += e.amount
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
	return _source_label(src)


func _source_label(src) -> String:
	var from = Unit.pending_source
	if from is String and from == "attack":
		return ATTACKS
	if from is AbilityData:
		var a: AbilityData = from
		# An ability in one of the source champion's slots: "Q: name".
		for key in src.abilities:
			var mine = src.abilities[key]
			if mine != null and (mine == a or mine.display_name == a.display_name):
				return "%s: %s" % [key, a.display_name]
		for key in src.base_abilities:
			var base = src.base_abilities[key]
			if base != null and base.display_name == a.display_name:
				return "%s: %s" % [key, a.display_name]
		if src.inventory != null:
			for it in src.inventory.active_items():
				if it.active == a or (it.active != null and it.active.display_name == a.display_name):
					return "Item: %s" % it.display_name
		return a.display_name
	if from is SpellData:
		return "Spell: %s" % from.display_name
	return OTHER
