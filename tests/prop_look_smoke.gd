extends Node3D
## Headless test: objectives, map props and calldowns wear the Lit Hull look
## (visuals/prop_look.gd). Run from the project folder:
##   godot --headless --path . res://tests/prop_look_smoke.tscn
## For every prop it builds (Reactor, Spire Beacon, Repair Node, Signal
## beacon, relay cells, Mooring, Null Buoy, field sample, scan probe,
## salvage, training dummies, Siege Walker, Supply Pod, Recon Satellite, the
## fallback unit body): no glowing team edge is left (the old style), no
## glowing torus ring, glow stays at or under ArtDirection.GLOW_CAP (team
## lights up to TEAM_ENERGY), and painted bodies carry an ink outline (small
## "Detail" marks of a sculpt may go without). Every
## neutral accent color keeps PropLook.ACCENT_GAP_DEG of hue from the team
## colors. The Reactor plays its open and capture moments, and the walker
## fires and falls without errors (also from an online death event).
## Prints PASS/FAIL lines; exits 1 on any failure.

const BLUE := Color(0.3, 0.55, 1.0)
const RED := Color(1.0, 0.32, 0.28)

var _failures := 0


func _ready() -> void:
	AbilityFx.force = true
	Game.world = self
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		_failures += 1


func _unit_visual(u) -> Node3D:
	u._build_visual()
	var holder := Node3D.new()
	for ch in u.get_children():
		if ch is Node3D:
			u.remove_child(ch)
			holder.add_child(ch)
	u.free()
	return holder


func _held(n: Node) -> Node3D:
	var h := Node3D.new()
	h.add_child(n)
	return h


func _props() -> Dictionary:
	var tr: TeamRules = load("res://data/team_rules.tres")
	var out := {}
	var reactor := CaptureReactor.new()
	reactor.setup(load("res://data/reactor_rules.tres"))
	reactor.visual_only = true
	out["reactor"] = _held(reactor)
	var beacon := CaptureReactor.new()
	beacon.setup(load("res://data/spire_beacon.tres"))
	beacon.visual_only = true
	out["spire beacon"] = _held(beacon)
	out["repair node"] = _held(RepairNode.new())
	var sb := SignalBeacon.new()
	sb.team_color = BLUE
	out["signal beacon"] = _unit_visual(sb)
	for k in ["power", "signal"]:
		var c := RelayCell.new()
		c.kind = k
		out["%s cell" % k] = _held(c)
	var mb := MooringBuoy.new()
	mb.team_color = BLUE
	out["mooring"] = _unit_visual(mb)
	var nb := NullBuoy.new()
	nb.team_color = RED
	nb.team = 1
	out["null buoy"] = _unit_visual(nb)
	var fs := FieldSample.new()
	fs.visual_only = true
	out["field sample"] = _held(fs)
	var sp := ScanProbe.new()
	sp.team_color = BLUE
	out["scan probe"] = _unit_visual(sp)
	var sd := SalvageDrop.new()
	sd.rules = tr
	out["salvage"] = _held(sd)
	for k in TrainingDummy.TINTS.size():
		var d := TrainingDummy.new()
		d.kind = k
		d.team = 1
		d.team_color = RED
		out["dummy %d" % k] = _unit_visual(d)
	out["siege walker"] = CalldownFx.walker_model(RED)
	out["supply pod"] = CalldownFx.pod_model(BLUE)
	out["satellite"] = CalldownFx.satellite_model()
	var u := Unit.new()
	u.team_color = BLUE
	out["fallback unit"] = _unit_visual(u)
	return out


func _run() -> void:
	var props := _props()
	for name in props:
		var root: Node3D = props[name]
		add_child(root)
	await get_tree().process_frame
	for name in props:
		_check_look(name, props[name])
	_check_accents()
	await _check_moments()
	for name in props:
		props[name].queue_free()
	await get_tree().create_timer(3.5).timeout
	AbilityFx.force = false
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check_look(name: String, root: Node3D) -> void:
	if name == "null buoy":
		# Its body is checked by tests/shared_gear_smoke.gd; this is the halo.
		root = root.find_child("NullHalo", true, false)
	var old_edges := 0
	var glow_rings := 0
	var too_bright := []
	var bodies := 0
	var inked := 0
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m = mi.material_override
		if not (m is StandardMaterial3D):
			continue
		var sm: StandardMaterial3D = m
		var nxt = sm.next_pass
		if nxt is StandardMaterial3D and nxt.grow and nxt.emission_enabled:
			old_edges += 1
		if mi.mesh is TorusMesh and sm.emission_enabled:
			glow_rings += 1
		if sm.emission_enabled:
			var team := _near_team(sm.emission)
			var cap := ArtDirection.TEAM_ENERGY if team else ArtDirection.GLOW_CAP
			if sm.emission_energy_multiplier > cap + 0.001:
				too_bright.append("%s %.1f" % [mi.name, sm.emission_energy_multiplier])
		elif sm.resource_name != "Detail" and sm.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and sm.shading_mode == BaseMaterial3D.SHADING_MODE_PER_PIXEL \
				and sm.cull_mode == BaseMaterial3D.CULL_BACK and not mi.mesh is PlaneMesh and mi.name != "TeamRing":
			bodies += 1
			if nxt is StandardMaterial3D and nxt.grow and not nxt.emission_enabled:
				inked += 1
	_check(old_edges == 0, "%s: no glowing team edge left (%d)" % [name, old_edges])
	_check(glow_rings == 0, "%s: no glowing torus rings (%d)" % [name, glow_rings])
	_check(too_bright.is_empty(), "%s: glow under the cap %s" % [name, too_bright])
	_check(bodies > 0 and inked == bodies, "%s: painted and trim parts have ink outlines (%d of %d)" % [name, inked, bodies])


func _near_team(c: Color) -> bool:
	for t in Game.TEAMS:
		var tc := Game.team_color(t)
		if absf(c.r - tc.r) + absf(c.g - tc.g) + absf(c.b - tc.b) < 0.25:
			return true
	return false


func _check_accents() -> void:
	var accents := {
		"recon": CalldownFx.RECON, "supply": CalldownFx.POD, "rail": CalldownFx.RAIL, "walker": CalldownFx.WALKER,
		"repair": RepairNode.PAD_COL, "power cell": TeamCells.COL_POWER, "signal cell": TeamCells.COL_SIGNAL,
		"mooring": MooringBuoy.AMBER, "salvage": SalvageDrop.GOLD, "relay violet": DarkRelay.NEBULA,
		"relay pit": ThreeLaneMap.PIT_GLOW,
	}
	for k in TrainingDummy.TINTS.size():
		accents["dummy %d" % k] = TrainingDummy.TINTS[k]
	for k in accents:
		var c: Color = accents[k]
		_check(_clear_of_teams(c), "%s color keeps %d deg from the team colors" % [k, int(PropLook.ACCENT_GAP_DEG)])


## True when `c` keeps ACCENT_GAP_DEG of hue from every team color (or is too
## pale to read as a hue).
func _clear_of_teams(c: Color) -> bool:
	if c.s < 0.35:
		return true
	for t in Game.TEAMS:
		var d := absf(c.h - Game.team_color(t).h) * 360.0
		if minf(d, 360.0 - d) < PropLook.ACCENT_GAP_DEG:
			return false
	return true


## Effect roots spawned into the world (AbilityFx.spawn_root): its nodes.
func _fx_count() -> int:
	return get_child_count()


func _check_moments() -> void:
	var holder := Node3D.new()
	add_child(holder)
	var r := CaptureReactor.new()
	r.setup(load("res://data/reactor_rules.tres"))
	r.visual_only = true
	holder.add_child(r)
	r.apply_state({"s": "closed", "c": [0.0, 0.0, 0.0], "p": [], "at": 9999.0, "last": -1})
	var before := _fx_count()
	r.apply_state({"s": "ready", "c": [0.0, 0.0, 0.0], "p": [], "at": 0.0, "last": -1})
	_check(_fx_count() > before, "reactor opening plays its moment")
	_check(r._meter.visible and not r._marker.visible, "open reactor shows its charge meter")
	r.apply_state({"s": "ready", "c": [6.0, 0.0, 0.0], "p": [0], "at": 0.0, "last": -1})
	var mat := r._meter.material_override as ShaderMaterial
	_check(float(mat.get_shader_parameter("progress")) > 0.05, "charge meter fills as a team charges")
	before = _fx_count()
	r.apply_state({"s": "reforming", "c": [0.0, 0.0, 0.0], "p": [], "at": 9999.0, "last": 1})
	_check(_fx_count() > before, "reactor capture plays its moment")
	_check(r._marker.visible and r._core_mat.emission.is_equal_approx(Game.team_color(1)), "held reactor shows the holder's light")
	before = _fx_count()
	r.apply_state({"s": "reforming", "c": [0.0, 0.0, 0.0], "p": [], "at": 9999.0, "last": 1})
	_check(_fx_count() == before, "no moment replays without a state change")
	holder.queue_free()
	# Siege Walker: a shot, then its death leaves the model in the world.
	var w := CalldownFx.walker_model(BLUE)
	add_child(w)
	CalldownFx.walker_fire(w)
	await get_tree().create_timer(0.2).timeout
	_check(w.get_node_or_null("Body/Cannon/Muzzle") != null, "walker cannon has a muzzle")
	var host := Node3D.new()
	add_child(host)
	w.reparent(host)
	CalldownFx.walker_death(w, self)
	_check(w.get_parent() == self, "walker wreck is left in the world")
	host.queue_free()
	await get_tree().create_timer(3.0).timeout
	_check(not is_instance_valid(w), "walker wreck sinks away")
	# Online: the walker's death event arrives after its puppet is gone.
	FxDirector._creep_died({"mk": "walker", "tm": 0, "r": 0.6, "x": 3.0, "z": 3.0, "ry": 0.5})
	var wrecks := find_children("SiegeWalker", "Node3D", false, false)
	_check(wrecks.size() == 1, "a Siege Walker death without its puppet still shows the walker falling")
	_check(find_children("*", "CreepAnim", true, false).is_empty(), "and no cannon minion wreck")
