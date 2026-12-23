class_name DeathRecap
extends RefCounted
## What killed a Voyager: every hit an enemy landed in the fight that ended in
## its death, grouped by who dealt it and with what. The simulation (the server
## online) notes each hit from Unit.take_damage and sums it up in
## Champion.die; ui/death_recap_panel.gd shows the result on the death screen.
##
## A hit's source is Unit.hit_from when the code that deals it says so
## (Unit.take_damage_as: passives, items, relics, burns), else
## Unit.pending_source (abilities and basic attacks).
##
## The recap is a plain Dictionary, safe to send over the network:
##   by       [name, team, Voyager file name or ""] of whoever got the kill
##   total    damage of every row, seconds the fight's length
##   kinds    [kinetic, energy, true] damage
##   rows     the killer first, then by damage: {name, team, voyager, total,
##            last (landed the final hit), sources: [[icon, name, badge,
##            damage, kind, hits], ...] by damage}

## A gap this long without damage starts a new fight.
const FIGHT_GAP := 8.0
## Nothing older than this counts, however long the fight went on.
const WINDOW := 20.0
const MAX_HITS := 600
const MAX_ROWS := 8
const MAX_SOURCES := 8

## Icon ids that are not files in art/abilities/.
const ATTACK := "attack"
const OTHER := ""
## Source name of everything a tower, minion or monster does.
const PLAIN_ATTACKS := "Attacks"

## Hits taken, oldest first: [time, who key, who, source, kind, amount].
var _hits: Array = []
## A threshold execute ended the fight after the final damage was dealt.
var executed := false


## Notes `amount` damage of type `kind` from `src` on Voyager `victim`.
func note(src, victim, amount: float, kind: int, from) -> void:
	var owner = src
	if src != null and src.is_pet and is_instance_valid(src.owner_champ):
		owner = src.owner_champ
		if from == null and not (Unit.pending_source is AbilityData):
			from = src.unit_name
	elif src is Decoy and is_instance_valid(src.maker):
		owner = src.maker
	if amount <= 0.0 or (owner != null and owner.team == victim.team):
		return
	var now := Game.match_time
	while not _hits.is_empty() and (_hits.size() >= MAX_HITS or now - float(_hits[0][0]) > WINDOW):
		_hits.pop_front()
	var who := who_of(owner)
	var key: String = "%d:%s:%s" % [who[1], who[2], who[0]]
	_hits.append([now, key, who, _source(owner, victim, from), clampi(kind, 0, 2), amount])


func clear() -> void:
	_hits.clear()
	executed = false


## The recap of the death happening now, credited to `killer` (may be null).
func build(killer) -> Dictionary:
	if _hits.is_empty():
		return {}
	var first := _hits.size() - 1
	if Game.match_time - float(_hits[first][0]) > FIGHT_GAP:
		return {}
	while first > 0 and float(_hits[first][0]) - float(_hits[first - 1][0]) <= FIGHT_GAP \
			and Game.match_time - float(_hits[first - 1][0]) <= WINDOW:
		first -= 1
	var by_who := {}
	for i in range(first, _hits.size()):
		var h: Array = _hits[i]
		if not by_who.has(h[1]):
			by_who[h[1]] = {"who": h[2], "sources": {}}
		var sources: Dictionary = by_who[h[1]].sources
		var id: String = "%s|%s|%d" % [h[3][0], h[3][1], h[4]]
		if not sources.has(id):
			sources[id] = [h[3][0], h[3][1], h[3][2], 0.0, h[4], 0]
		sources[id][3] += h[5]
		sources[id][5] += 1
	var last_key: String = _hits[-1][1]
	var by: Array = who_of(killer) if killer != null and is_instance_valid(killer) else _hits[-1][2]
	var rows: Array = []
	var kinds := [0, 0, 0]
	for key in by_who:
		var sources: Array = by_who[key].sources.values()
		var sum := 0
		for s in sources:
			# Whole numbers here, so the parts always add up to the totals shown.
			s[3] = maxi(1, roundi(s[3]))
			sum += s[3]
			kinds[s[4]] += s[3]
		sources.sort_custom(func(a, b) -> bool: return a[3] > b[3])
		var who: Array = by_who[key].who
		rows.append({"name": who[0], "team": who[1], "voyager": who[2], "total": sum,
			"last": key == last_key, "sources": _capped(sources)})
	rows.sort_custom(func(a, b) -> bool:
		var ka: bool = [a.name, a.team, a.voyager] == by
		var kb: bool = [b.name, b.team, b.voyager] == by
		return ka if ka != kb else a.total > b.total)
	if rows.size() > MAX_ROWS:
		var rest := {"name": "Others", "team": Game.TEAM_NEUTRAL, "voyager": "", "total": 0, "last": false, "sources": []}
		var overflow := []
		for r in rows.slice(MAX_ROWS - 1):
			rest.total += r.total
			rest.last = rest.last or r.last
			overflow.append_array(r.sources)
		rest.sources = _by_kind(overflow)
		rows = rows.slice(0, MAX_ROWS - 1) + [rest]
	return {"by": by, "executed": executed, "total": kinds[0] + kinds[1] + kinds[2], "kinds": kinds, "rows": rows,
		"seconds": snappedf(float(_hits[-1][0]) - float(_hits[first][0]), 0.1)}


## The smallest sources past MAX_SOURCES, added into one entry per damage type.
static func _capped(sources: Array) -> Array:
	if sources.size() <= MAX_SOURCES:
		return sources
	var out := sources.slice(0, MAX_SOURCES - 3)
	return out + _by_kind(sources.slice(MAX_SOURCES - 3))


static func _by_kind(sources: Array) -> Array:
	var rest := {}
	for s in sources:
		if not rest.has(s[4]):
			rest[s[4]] = [OTHER, "Other Effects", "", 0, s[4], 0]
		rest[s[4]][3] += s[3]
		rest[s[4]][5] += s[5]
	return rest.values()


## [name, team, Voyager file name] of `u`. Minions of a team count as one.
static func who_of(u) -> Array:
	if u == null or not is_instance_valid(u):
		return ["The Map", Game.TEAM_NEUTRAL, ""]
	if u is Pet and is_instance_valid(u.owner_champ):
		u = u.owner_champ
	elif u is Decoy and is_instance_valid(u.maker):
		u = u.maker
	if u.is_champion and u.data != null:
		return [u.data.display_name, u.team, u.data.resource_path.get_file().get_basename()]
	if u is Minion:
		return ["Minions", u.team, ""]
	return [KillFeed.title_case(u.unit_name), u.team, ""]


## What a hit by `src` came from, as [icon id, name, key badge].
static func _source(src, victim, from) -> Array:
	if from == null:
		from = Unit.pending_source
	if from is ItemData:
		return ["item:" + from.id, from.display_name, ""]
	if from is RelicData:
		return ["relic:" + from.id, from.display_name, ""]
	if from is SpellData:
		return ["spell_" + from.id, from.display_name, ""]
	if from is String:
		if from in ["attack", "double_shot"]:
			if src == null or not src.is_champion:
				return [OTHER, PLAIN_ATTACKS, ""]
			return [ATTACK, "Basic Attacks", ""]
		if from.begins_with("reactor:"):
			var option: ReactorPageOption = ReactorPage.rules().find(from.trim_prefix("reactor:"))
			return [from, option.display_name if option != null else "Reactor", ""]
		if from == "bond":
			return [OTHER, "Bond", ""]
		if from != "dot":
			return [OTHER, from, ""]
	if src == null or not src.is_champion or src.data == null:
		return [OTHER, PLAIN_ATTACKS if from == null else "Other Effects", ""]
	var d: ChampionData = src.data
	if from is AbilityData:
		for key in src.abilities:
			var mine = src.abilities[key]
			if mine != null and (mine == from or mine.display_name == from.display_name):
				return [AbilityIcons.champion_id(d, mine), mine.display_name, key]
		for key in src.base_abilities:
			var base = src.base_abilities[key]
			if base != null and base.display_name == from.display_name:
				return [AbilityIcons.champion_id(d, base), base.display_name, key]
		if src.inventory != null:
			for it in src.inventory.active_items():
				if it.active == from or (it.active != null and it.active.display_name == from.display_name):
					return ["item:" + it.id, it.display_name, ""]
		# The victim's own ability set off this hit (a shield that hits back).
		for key in victim.abilities:
			if victim.abilities[key] == from:
				return [OTHER, "Other Effects", ""]
		return [AbilityIcons.champion_id(d, from), from.display_name, from.key]
	if (from == null or from is PassiveData) and d.passive != null:
		return [AbilityIcons.champion_id(d, d.passive), d.passive.display_name, "P"]
	return [OTHER, "Other Effects", ""]
