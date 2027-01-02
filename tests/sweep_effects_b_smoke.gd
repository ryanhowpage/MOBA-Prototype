extends Node3D
## Headless regression checks for Voyager effects and animation lifetimes.

var failures := 0


func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func _ready() -> void:
	Game.presentation = true
	AbilityFx.force = true
	Game.world = self
	await _redshift()
	await _gyre()
	await _launch()
	await _hidden()
	await _spent()
	await _removed()
	await _uplink()
	await _focus()
	await _giant()
	await _departures()
	get_tree().quit(int(failures > 0))


func _redshift() -> void:
	var m = ChampionModel.create(load("res://data/redshift.tres"), Color.BLUE)
	add_child(m)
	m.on_death()
	m.update_state(1.7, 0.0, 3.8, false, false)
	m.on_revive()
	m.update_state(0.1, 0.0, 3.8, false, false)
	_check(m._scarf_links.all(func(link): return is_zero_approx(link.rotation.z)), "V55 scarf untwists on revive")
	m.free()


func _gyre() -> void:
	var m = ChampionModel.create(load("res://data/gyre.tres"), Color.BLUE)
	add_child(m)
	m.on_death()
	for i in 96:
		m.update_state(1.0 / 60.0, 0.0, 3.8, false, false)
	var settled := Vector3(m._gauge.rotation.y, m._ring_parts[0].rotation.y, m._bands[0].rotation.y)
	m.update_state(0.13, 0.0, 3.8, false, false)
	_check(settled.is_equal_approx(Vector3(m._gauge.rotation.y, m._ring_parts[0].rotation.y, m._bands[0].rotation.y)), "V56 storm stays still after settling")
	m.free()


func _launch() -> void:
	var target := Node3D.new()
	add_child(target)
	target.position = Vector3(36, 0, 20)
	var start := Vector3(32, 0, 20)
	var f := SwarmFx.fly(start, target, 0, SwarmFx.bee(), Color.BLACK, Color.YELLOW, 4, 0.4, 0.45, 1.5)
	f._process(0.016)
	_check(f.global_position.distance_to(start) < 0.2, "V21 swarm starts at launch point")
	f.free()
	target.free()


class Actor extends Node3D:
	var radius := 0.55
	var team := 0
	var alive := true
	var shield := 0.0
	var is_champion := true
	var targetable := true
	var data
	var abilities := {}
	var ability_power := 0.0
	var healed := 0.0
	var grow_time := 0.0

	func counts_as_voyager() -> bool:
		return is_champion

	func heal(amount: float, _source) -> void:
		healed += amount


func _actor(x: float) -> Actor:
	var u := Actor.new()
	add_child(u)
	u.position = Vector3(x, 0, 20)
	return u


func _hidden() -> void:
	var src := _actor(30)
	var ally := _actor(36)
	src.hide()
	ally.shield = 100.0
	BivouacFx.patch_throw(src, ally, FxCatalog.recipe("bivouac:W"))
	var panel := find_child("PatchPanel", true, false)
	_check(panel == null or is_equal_approx(panel.get_parent().global_position.x, ally.position.x), "V23 hidden source stays hidden")
	await get_tree().create_timer(0.45).timeout
	_check(ally.has_node("PatchShell"), "V23 visible recipient keeps the shell")
	ally.free()
	src.free()


func _spent() -> void:
	var src := _actor(30)
	var ally := _actor(36)
	ally.shield = 100.0
	BivouacFx.patch_throw(src, ally, FxCatalog.recipe("bivouac:W"))
	ally.shield = 0.0
	await get_tree().create_timer(0.45).timeout
	_check(not ally.has_node("PatchShell"), "V17 spent Patch stays broken")
	# Online the effect precedes the snapshot, and the grant can break in flight.
	BivouacFx.patch_throw(src, ally, FxCatalog.recipe("bivouac:W"))
	await get_tree().create_timer(0.03).timeout
	ally.shield = 100.0
	await get_tree().create_timer(0.07).timeout
	ally.shield = 0.0
	await get_tree().create_timer(0.4).timeout
	_check(not ally.has_node("PatchShell"), "V17 online grant spent in flight stays broken")
	BivouacFx.patch_throw(src, ally, FxCatalog.recipe("bivouac:W"))
	await get_tree().create_timer(0.4).timeout
	ally.shield = 80.0
	await get_tree().process_frame
	await get_tree().process_frame
	var shell = ally.get_node_or_null("PatchShell")
	_check(shell != null and shell._start == 80.0, "V17 late snapshot supplies shield")
	ally.free()
	src.free()


class EffectErrors extends Logger:
	var count := 0

	func _log_error(_fn: String, _file: String, _line: int, code: String, rationale: String, _notify: bool, kind: int, _trace: Array[ScriptBacktrace]) -> void:
		if kind == ERROR_TYPE_SCRIPT or "Lambda capture" in (code + rationale):
			count += 1


func _removed() -> void:
	var errors := EffectErrors.new()
	OS.add_logger(errors)
	var src := _actor(30)
	var ally := _actor(36)
	BivouacFx.patch_throw(src, ally, FxCatalog.recipe("bivouac:W"))
	ally.free()
	await get_tree().create_timer(0.95).timeout
	OS.remove_logger(errors)
	_check(errors.count == 0 and find_child("PatchPanel", true, false) == null, "V43 removed recipient leaves no panel or capture error")
	src.free()


func _uplink() -> void:
	var src := _actor(30)
	var ally := _actor(35)
	AbilityFx.cast({"unit": src, "ak": "haste", "st": "chorus:Q", "dur": 4.0})
	AbilityFx.buff({"unit": ally, "src": src, "e": "buffed", "ak": "haste", "st": "chorus:Q", "dur": 4.0})
	_check(not _pulses(src) and _pulses(ally), "V24 only the Uplink recipient pulses")
	AbilityFx.buff({"unit": src, "src": src, "e": "buffed", "ak": "haste", "st": "chorus:Q", "dur": 4.0})
	_check(_pulses(src), "V24 self haste pulses too")
	src.free()
	ally.free()


func _pulses(u: Node) -> bool:
	for root in u.get_children():
		for child in root.get_children():
			if child is AbilityFx.StopAfter:
				return true
	return false


func _focus() -> void:
	var src := _actor(30)
	src.data = load("res://data/drone_druid.tres")
	var near := _actor(31)
	var chosen := _actor(34)
	near.team = 1
	chosen.team = 1
	Game.units = [src, near, chosen]
	var a := AbilityData.new()
	a.key = "E"
	a.brood_slot = 1
	var ev := FxDirector.describe("cast", src, src.position, {"ability": a, "point": chosen.position})
	_check(ev.get("tgt") == chosen, "V22 cast carries focus")
	# A different enemy moves closer to the aim after the decision.
	near.position = chosen.position
	chosen.position.x += 1.0
	var kit = FxKit.of("drone_druid:E1")
	kit.acted(ev, src, self, FxCatalog.recipe("drone_druid:E1"))
	var flights := get_children().filter(func(n): return n is SwarmFx.Flight)
	_check(flights.size() == 1 and flights[0].to == chosen, "V22 swarm follows original focus")
	for flight in flights:
		flight.free()
	chosen.hide()
	kit.acted(ev, src, self, FxCatalog.recipe("drone_druid:E1"))
	_check(not get_children().any(func(n): return n is SwarmFx.Flight), "V22 hidden focus has no substitute")
	Game.units.clear()
	src.free()
	chosen.free()
	near.free()


func _giant() -> void:
	var pet := _actor(30)
	pet.grow_time = 1.0
	var kit = FxKit.of("goobler:R")
	kit._giant(pet, 0.05, 1.0, 2.0)
	await get_tree().create_timer(0.6).timeout
	pet.grow_time = 8.0
	await get_tree().create_timer(1.1).timeout
	_check(_burning(pet), "V42 Accretion keeps Red Giant burning")
	pet.grow_time = 0.0
	await get_tree().create_timer(0.4).timeout
	_check(not _burning(pet), "V42 shrinking ends the corona")
	pet.free()


func _burning(pet: Node) -> bool:
	for root in pet.get_children():
		for child in root.get_children():
			if child is FlameFx.Fire and child.age < child.life:
				return true
	return false


func _departures() -> void:
	var errors := EffectErrors.new()
	OS.add_logger(errors)
	var src := _actor(30)
	var ally := _actor(35)
	var broken := AbilityRunner.watch_windup(src)
	var crate := AbilityData.new()
	crate.crate_heal = 20.0
	crate.crate_life = 4.0
	AbilityRunner.supply_drop(src, crate, src.position)
	var pickup = Pickup.owned_by(src).front()
	var zone := AreaEffect.new()
	var drop := AbilityData.new()
	drop.shockwave_radius = 4.0
	zone.setup(src, 0.0, 2.0, 2.0, drop)
	zone.fx_style = "keel:E"
	add_child(zone)
	var beam := LightBeam.new()
	beam.caster = src
	beam.delay = 0.5
	beam.start = src.position
	beam.end = ally.position
	var kit = FxKit.of("photon:R")
	kit._charge(beam, self)
	AbilityFx.buff({"unit": ally, "src": src, "e": "healed", "st": "chorus:W"})
	src.free()
	pickup.take(ally)
	zone._shockwave()
	await get_tree().create_timer(0.65).timeout
	OS.remove_logger(errors)
	_check(errors.count == 0 and broken[0] and ally.healed > 0.0, "V49 departing caster interrupts windup and leaves working effects without errors")
	beam.free()
	ally.free()
