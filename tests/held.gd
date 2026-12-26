extends RefCounted
## Voyagers held off LIVE ("held" in tools/accounts/progression.json) keep their
## data on DEV and lose it on the LIVE promotion (tools/release/promote.py).
## Tests that need one ask here first, so the same test runs on both.


## True when `id` is held and this build doesn't have it. A Voyager that is
## missing without being held is a bug, so its tests still run and fail.
static func out(id: String) -> bool:
	if ResourceLoader.exists("res://data/%s.tres" % id) or not id in ids():
		return false
	print("SKIP  %s is held off this build" % id)
	return true


## True when either side of the bond `id` is out: the bond left with it.
static func bond_out(id: String) -> bool:
	if ResourceLoader.exists("res://data/synergies/%s.tres" % id) or not id in BONDS:
		return false
	return BONDS[id].any(out)


static func ids() -> Array:
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/accounts/progression.json"))
	return catalog.voyagers.filter(func(v) -> bool: return v.get("held", false)).map(func(v) -> String: return v.id)


const BONDS := {
	"deep_bore": ["torque"], "doors_shut": ["klaxon"], "everyone_out": ["klaxon", "torque"],
	"nobody_saw_her": ["klaxon", "stowaway"], "stowed_in_the_hold": ["stowaway"],
}
