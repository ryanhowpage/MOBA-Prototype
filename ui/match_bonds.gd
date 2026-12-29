class_name MatchBonds
extends RefCounted
## The bonds that put a mark next to a player's name: the star of a squad (three
## or more of one crew on a team) and the crossed swords of two rivals on
## opposite teams. Works them out from who is playing, so the Relay Spectator can
## name them without asking the server. core/synergies.gd plays them.

const KINDS := ["rival", "squad"]

static var _marked: Array = []
static var _key := ""
static var _found: Array = []


## [{data: SynergyData, kind, members}] for `voyagers`, rivals first. A pair of
## rivals has its two players in the order of `voyagers`.
static func of(voyagers: Array) -> Array:
	var key := ",".join(voyagers.map(func(c) -> String: return "%d:%d:%s" % [c.get_instance_id(), c.team, c.data.resource_path if c.data != null else ""]))
	if key == _key:
		return _found
	if _marked.is_empty():
		_marked = Synergies.load_all().filter(func(s: SynergyData) -> bool: return s.trigger in KINDS)
		_marked.sort_custom(func(a: SynergyData, b: SynergyData) -> bool: return KINDS.find(a.trigger) < KINDS.find(b.trigger))
	_key = key
	_found = []
	for s: SynergyData in _marked:
		if s.trigger == "squad":
			for t in Game.TEAMS:
				var crew := voyagers.filter(func(c) -> bool: return c.team == t and c.data != null and Synergies.faction_of(c.data) == s.faction)
				if crew.size() >= 3:
					_found.append({"data": s, "kind": "squad", "members": crew})
			continue
		for i in voyagers.size():
			for j in range(i + 1, voyagers.size()):
				if voyagers[i].team != voyagers[j].team and s.is_pair(voyagers[i].data, voyagers[j].data):
					_found.append({"data": s, "kind": "rival", "members": [voyagers[i], voyagers[j]]})
	return _found


## Those `c` is part of.
static func with(c, voyagers: Array) -> Array:
	return of(voyagers).filter(func(b: Dictionary) -> bool: return b.members.any(func(m) -> bool: return is_same(m, c)))


static func color(kind: String) -> Color:
	return Champion.BOND_ICONS.COLORS[kind]


static func player(c) -> String:
	return c.player_name if str(c.player_name) != "" else c.unit_name


## "Wayfinder Crew", "Rivals: The Record"
static func title(b: Dictionary) -> String:
	return b.data.display_name if b.kind == "squad" else "Rivals: %s" % b.data.display_name


## "Basecamp, Nightlamp and MossyKit", "Zero_K vs Pitstop"
static func who(b: Dictionary) -> String:
	var names: Array = b.members.map(player)
	return " vs ".join(names) if b.kind == "rival" else _and(names)


## What it says about `c` alone: "Wayfinder Crew", "Rival: Pitstop"
static func short(b: Dictionary, c) -> String:
	return b.data.display_name if b.kind == "squad" else "Rival: %s" % player(_others(b, c)[0])


## "Wayfinder Crew with Nightlamp and MossyKit", "Rival: Pitstop (The Record)"
static func line(b: Dictionary, c) -> String:
	if b.kind == "squad":
		return "%s with %s" % [b.data.display_name, _and(_others(b, c).map(player))]
	return "%s (%s)" % [short(b, c), b.data.display_name]


## What it does, for somebody who has never seen one.
static func about(b: Dictionary) -> String:
	var p: Dictionary = b.data.params
	if b.kind == "squad":
		return "Their heals and shields on each other are %d%% stronger below %d%% health" % [p.heal_and_shield_bonus_pct, p.health_threshold_pct]
	var wins := ["%d gold" % p.bonus_gold]
	if p.has("move_speed_pct"):
		wins.append("%d%% move speed" % p.move_speed_pct)
	if p.has("ability_haste"):
		wins.append("%d ability haste" % p.ability_haste)
	if p.has("kinetic_and_energy_resist"):
		wins.append("%d Kinetic Resist and Energy Resist" % p.kinetic_and_energy_resist)
	return "When one takes down the other, the winner gets %s for %d s" % [" and ".join(wins), p.duration_s]


static func _others(b: Dictionary, c) -> Array:
	return b.members.filter(func(m) -> bool: return not is_same(m, c))


static func _and(names: Array) -> String:
	return str(names[0]) if names.size() == 1 else "%s and %s" % [", ".join(names.slice(0, -1)), names.back()]
