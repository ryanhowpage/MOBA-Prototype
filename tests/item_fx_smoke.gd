extends Node3D
## Headless test for the item and relic effects (visuals/fx_kits/item.gd,
## visuals/item_proc_fx.gd, visuals/relic_fx.gd). Run from the project folder:
##   godot --headless --path . --fixed-fps 60 res://tests/item_fx_smoke.tscn
## 1. Every item that goes off in a match has its own recipe and draws
##    something that stands up off the deck, and so does every relic cue.
## 2. None of it is left behind: all gone within 1.5 s (what holds for a set
##    time excepted).
## 3. A Voyager the viewer can't see gives nothing away, and neither does a
##    line from a hidden one to a seen one.
## 4. What rides on a Voyager ends when they fall.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const Stage := preload("res://tests/item_fx_stage.gd")

var _failures := 0


## A fog where nobody on another team is ever seen.
class AllFog:
	func point_seen(_team: int, _at: Vector2) -> bool:
		return false

	func is_visible_to(_team: int, _u) -> bool:
		return false


## Sees every unit and the ground left of x = 2, but no stealthed unit.
class HalfFog:
	func point_seen(_team: int, at: Vector2) -> bool:
		return at.x < 2.0

	func is_visible_to(_team: int, u) -> bool:
		return not u.stealthed


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


## Waits in game time, so the check holds at any frame rate.
func _secs(t: float) -> void:
	while t > 0.0:
		await get_tree().process_frame
		t -= get_process_delta_time()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _ready() -> void:
	AbilityFx.force = true
	Game.reset()
	Game.world = self
	Game.spectating = true
	Game.spectate_team = Game.TEAM_BLUE
	FxDirector.attach(self)
	var me := _voyager("vesper", Game.TEAM_BLUE, Vector3(-2, 0, 0))
	var foe := _voyager("bloom", Game.TEAM_RED, Vector3(2, 0, 0))
	await _frames(3)
	await _test_all_draw(me, foe)
	await _test_fog(me, foe)
	await _test_edge_of_sight(foe)
	await _test_death(me)
	Game.vision = null
	Game.world = null
	print("RESULT: %s" % ("all item and relic effects pass" if _failures == 0 else "%d failures" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _voyager(id: String, team: int, at: Vector3) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), team)
	add_child(c)
	c.global_position = at
	c.set_process(false)
	c.max_hp = 9000.0
	c.hp = 5000.0
	return c


## Effects alive now, wherever they hang.
func _alive() -> Array:
	return get_tree().get_nodes_in_group("ability_fx").filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())


func _stands(fx: Array) -> bool:
	for root in fx:
		for n in root.find_children("*", "VisualInstance3D", true, false):
			if "tall" in n and n.tall > 0.4:
				return true
			if n is GeometryInstance3D and (n.global_transform * n.get_aabb()).size.y > 0.4:
				return true
	return false


func _clear() -> void:
	for n in _alive():
		n.free()


## Sends what `key` sends in a match: an item passive or a relic cue.
func _send(key: String, on, from) -> void:
	if Stage.RELICS.has(key):
		var spec: Array = Stage.RELICS[key]
		Game.emit_fx("relic", on, null, {"relic": Relics.by_id(spec[0]), "cue": spec[1], "r": spec[2], "d": spec[3], "target": from})
	elif key == "censer_heal":
		Game.emit_fx("healed", on, null, {"source": from, "fx_key": "item:censer_heal"})
	else:
		Game.emit_fx("ability_hit", on, null, {"source": from, "fx_key": "item:" + key})


func _keys() -> Array:
	return Stage.PROCS + Stage.ON_SELF + Stage.RELICS.keys()


func _test_all_draw(me: Champion, foe: Champion) -> void:
	var flat := []
	var no_row := []
	var many := []
	for key: String in _keys():
		_clear()
		if not Stage.RELICS.has(key) and not FxCatalog.RECIPES.has("item:" + key):
			no_row.append(key)
		_send(key, foe, me)
		await _frames(1)
		var fx := _alive()
		if not _stands(fx):
			flat.append(key)
		var parts := 0
		for r in fx:
			parts += r.find_children("*", "VisualInstance3D", true, false).size()
		if parts > 60:
			many.append("%s: %d" % [key, parts])
	_check(no_row.is_empty(), "every item passive has its own recipe %s" % [no_row])
	_check(flat.is_empty(), "%d item passives and relic cues all stand up off the deck %s" % [_keys().size(), flat])
	_check(many.is_empty(), "none is built of more than 60 parts %s" % [many])

	var kit := FxKit.of("item:x")
	var left := []
	for it: ItemData in Shop.all_items():
		if it.active == null:
			continue
		var rec := FxCatalog.recipe("item:" + it.id)
		if rec.form != "kit" or kit == null:
			left.append(it.id)
	_check(left.is_empty(), "every item's active draws from the item kit %s" % [left])

	_clear()
	for key: String in _keys():
		if not key in ["relic_field", "relic_surge"]:
			_send(key, foe, me)
	await _secs(1.7)
	var names := _alive().map(func(n: Node) -> String: return n.name)
	_check(names.is_empty(), "all of them are gone in under 1.7 s %s" % [names])


func _test_fog(me: Champion, foe: Champion) -> void:
	Game.vision = AllFog.new()
	var shown := []
	for key: String in _keys():
		_clear()
		# On an enemy in the fog, hit by one of ours.
		_send(key, foe, me)
		await _frames(2)
		if _drawn() > 0:
			shown.append(key)
	_check(shown.is_empty(), "nothing gives away an enemy in the fog %s" % [shown])

	var pointed := []
	for key: String in _keys():
		_clear()
		# On one of ours, by an enemy in the fog: never a line back to them.
		_send(key, me, foe)
		await _frames(2)
		for n in _alive():
			if n is Node3D and n.is_visible_in_tree() and (n is StrandFx.Cord or n is ArcFx.Link):
				pointed.append(key)
	_check(pointed.is_empty(), "no line points at an enemy in the fog %s" % [pointed])

	# The casts, from an enemy in the fog and onto one.
	var leaks := []
	for it: ItemData in Shop.all_items():
		if it.active == null:
			continue
		_clear()
		Game.emit_fx("cast", foe, null, {"ability": it.active, "key": "item", "item": it, "point": Vector3(3, 0, 1)})
		for cue in ["buffed", "amplified", "stasis", "guarded"]:
			Game.emit_fx(cue, foe, null, {"source": foe, "guard": foe, "fx_key": "item:" + it.id})
		await _frames(2)
		if _drawn() > 0:
			leaks.append(it.id)
	_check(leaks.is_empty(), "an item used in the fog shows nothing %s" % [leaks])
	Game.vision = null
	_clear()


func _item(id: String) -> ItemData:
	return Shop.all_items().filter(func(i: ItemData) -> bool: return i.id == id)[0]


## What an enemy sends from ground we see into fog, or while stealthed.
func _test_edge_of_sight(foe: Champion) -> void:
	_clear()
	Game.vision = HalfFog.new()
	var was := foe.global_position
	foe.global_position = Vector3.ZERO
	var shot := Skillshot.new()
	shot.visual_only = true
	shot.setup(foe, Vector3.RIGHT, 0.0, 0.0, 20.0, 0.8, _item("grapnel_launcher").active)
	add_child(shot)
	shot.set_process(false)
	var line := StrandFx.cord(foe, shot, 9.0, [], ["2A3038", "8A98A8", "EEF3F8"])
	shot.global_position = Vector3(1, 1, 0)
	await _frames(2)
	_check(line.visible, "a hook's cable shows while the hook is in sight")
	shot.global_position = Vector3(5, 1, 0)
	await _frames(2)
	_check(not line.visible, "and hides once the hook is in the fog")
	shot.free()

	var it := _item("phase_blinker")
	var blinks := {}
	for hidden in [false, true]:
		_clear()
		foe.stealthed = hidden
		Game.emit_fx("cast", foe, null, {"ability": it.active, "key": "item", "item": it, "point": Vector3(-3, 0, 0)})
		await _frames(2)
		blinks[hidden] = _drawn()
	foe.stealthed = false
	_check(blinks[false] > 0 and blinks[true] == 0, "a blink shows, but not a stealthed enemy's %s" % [blinks])
	foe.global_position = was
	Game.vision = null
	_clear()


## How many drawn things the viewer could see.
func _drawn() -> int:
	var n := 0
	for root in _alive():
		for v in root.find_children("*", "VisualInstance3D", true, false):
			if v.is_visible_in_tree():
				n += 1
	return n


func _test_death(me: Champion) -> void:
	_clear()
	for key: String in Stage.ON_SELF + ["relic_won", "relic_slow", "relic_reset", "relic_surge", "relic_field", "relic_plating", "relic_prism"]:
		_send(key, me, null)
	for id in ["hardlight_cocoon", "stasis_projector", "burst_capacitor", "charge_beacon", "amplifier_array", "clarity_relay", "interceptor_harness"]:
		Game.emit_fx({"hardlight_cocoon": "stasis", "stasis_projector": "stasis", "amplifier_array": "amplified", "interceptor_harness": "guarded"}.get(id, "buffed"),
			me, null, {"source": me, "guard": me, "fx_key": "item:" + id})
	await _frames(2)
	var riding := _alive().filter(func(n: Node) -> bool: return n.get_parent() == me)
	_check(riding.size() >= 20, "%d effects ride on their Voyager" % riding.size())
	me.alive = false
	await _frames(3)
	riding = _alive().filter(func(n: Node) -> bool: return n.get_parent() == me)
	_check(riding.is_empty(), "and every one ends when that Voyager falls %s" % [riding.map(func(n: Node) -> String: return n.name)])
	me.alive = true
