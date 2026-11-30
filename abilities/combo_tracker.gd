class_name ComboTracker
extends RefCounted
## Combo buffs: remembers which of a source's abilities touched a unit and
## when, so a passive can reward landing two *different* ones inside a window
## (Cadence's Harmony: two Cadence abilities on an ally within 4 s). Any Voyager can
## reuse it: call note() each time one of its abilities lands on a unit and
## act when it returns true.
##
## The record lives on the target as metadata ("combo": {source id: {key:
## match time}}), so nothing needs cleaning up when either side dies.

const META := "combo"


## Records ability `key` from `source` landing on `target` now. True when a
## different key from the same source landed within `window` seconds before
## it; the record is then cleared, so the next combo needs two fresh hits.
static func note(source, target, key: String, window: float) -> bool:
	if source == null or target == null or not is_instance_valid(source) or not is_instance_valid(target) or key == "":
		return false
	var now: float = Game.match_time
	var all: Dictionary = target.get_meta(META, {}) if target.has_meta(META) else {}
	var sid: int = source.get_instance_id()
	var mine: Dictionary = all.get(sid, {})
	var combo := false
	for k in mine.keys():
		if now - float(mine[k]) > window:
			mine.erase(k)
		elif k != key:
			combo = true
	if combo:
		mine.clear()
	else:
		mine[key] = now
	all[sid] = mine
	target.set_meta(META, all)
	return combo


## The keys from `source` still inside `window` on `target` (for tests and
## the HUD).
static func pending(source, target, window: float) -> PackedStringArray:
	var out := PackedStringArray()
	if source == null or target == null or not is_instance_valid(target) or not target.has_meta(META):
		return out
	var mine: Dictionary = target.get_meta(META).get(source.get_instance_id(), {})
	for k in mine:
		if Game.match_time - float(mine[k]) <= window:
			out.append(k)
	return out
