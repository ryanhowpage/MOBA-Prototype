class_name MatchPrefetch
extends RefCounted
## Reads what a match is about to need on background threads while the loading
## screen builds the map and the teams: each Voyager's effect kit (its script
## and shader), sculpted body and portrait, and the structures, minions and
## camp monsters. The build then finds them in the resource cache instead of
## reading and compiling them one after another.
##
## The map's color grade and the plain hull surface, both worked out in code,
## are started here too.
##
## It only warms the cache. Every load() elsewhere stays as it is: it takes
## the finished resource, waits for one still being read, or reads its own.

const STRUCTURES := ["tower", "lane_gate", "core", "fountain_turret"]
const CREATURES := ["minion_melee", "minion_caster", "minion_cannon",
	"minion_melee_armored", "minion_caster_armored", "minion_cannon_armored",
	"minion_melee_heavy", "minion_caster_heavy", "minion_cannon_heavy",
	"minion_melee_super", "minion_caster_super", "minion_cannon_super", "major",
	"minor_a", "minor_a_leader", "minor_b", "minor_b_leader", "minor_c", "minor_c_leader"]
## Creatures and structures only some maps have.
const BY_MAP := {
	MatchSetup.MAP_PRIME: ["jammer", "sentinel", "prism_koi", "raider", "raider_leader", "scrap_scout", "scrap_scout_leader"],
	MatchSetup.MAP_DELTA: ["delta_reactor"],
}

## Paths asked for and not yet collected.
static var _asked := PackedStringArray()
## Keeps the collected resources in the cache until the next match loads.
static var _kept: Array[Resource] = []


## Starts reading for the Voyagers in `rows` (teams of ChampionData) and the
## map `map_id`. Asking again for the same things costs nothing.
static func start(rows: Array, map_id: String) -> void:
	PostFx.prepare(map_id)
	for path in paths(rows, map_id):
		if path in _asked or ResourceLoader.has_cached(path) or not ResourceLoader.exists(path):
			continue
		if ResourceLoader.load_threaded_request(path) == OK:
			_asked.append(path)


## What a match needs, soonest first.
static func paths(rows: Array, map_id: String) -> PackedStringArray:
	var out := PackedStringArray()
	for id in STRUCTURES + BY_MAP.get(map_id, []):
		out.append(NpcSculpt.DIR + id + ".res")
	var ids := PackedStringArray()
	for row in rows:
		for data in row:
			if data is ChampionData and data.resource_path != "":
				var id: String = data.resource_path.get_file().get_basename()
				if not id in ids:
					ids.append(id)
	for id in ids:
		out.append(SculptedBody.DIR + id + ".res")
	out.append("res://visuals/fx_kits/spell.gd")
	out.append("res://visuals/fx_kits/item.gd")
	for id in ids:
		out.append("res://visuals/fx_kits/%s.gd" % id)
	for id in CREATURES:
		out.append(NpcSculpt.DIR + id + ".res")
	return out


## Takes over everything asked for, waiting for what is still being read.
## Called once the loading screen has used it all.
static func collect() -> void:
	_kept.clear()
	for path in _asked:
		var res := ResourceLoader.load_threaded_get(path)
		if res != null:
			_kept.append(res)
	_asked.clear()
