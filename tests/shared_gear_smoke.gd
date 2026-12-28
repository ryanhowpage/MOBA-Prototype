extends Node3D
## Headless test: the gear every team shares (visuals/shared_gear.gd). Run
## from the project folder:
##   godot --headless --path . res://tests/shared_gear_smoke.tscn
## Every piece draws its sculpt within its triangle budget and shows team
## light in its team's color; the entities find the nodes they move: a ward
## sweeps, flashes and lands with its legs out, a Null Buoy's ring turns, a
## probe pulses, a Repair Node goes dark when spent and lights up again, and
## the pod's and satellite's lights pulse. Nothing is built without
## presentation (the dedicated server). Prints PASS/FAIL lines; exits 1 on any
## failure.

const RED := Color(1.0, 0.32, 0.28)
const MAX_TRIANGLES := 4000
## id -> the part that carries the team's light.
const TEAM_PARTS := {"vision_ward": "Lens", "null_buoy": "Lens", "scan_probe": "Team", "signal_beacon": "Team", "supply_pod": "Beacon"}
var _failures := 0


func _ready() -> void:
	AbilityFx.force = true
	Game.world = self
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		_failures += 1


func _run() -> void:
	_models()
	await _wards()
	await _probe()
	await _node()
	await _pulses()
	_server()
	AbilityFx.force = false
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _models() -> void:
	for id: String in SharedGear.LOOKS:
		var m := SharedGear.build(id, RED)
		add_child(m)
		_check(m.get_meta("npc_sculpt", "") == id, "%s draws its sculpt" % id)
		var tris := 0
		for p in NpcSculpt.load_set(id).get_meta("pieces"):
			for s in p[2].get_surface_count():
				tris += p[2].surface_get_array_index_len(s) / 3
		_check(tris > 0 and tris <= MAX_TRIANGLES, "%s stays within %d triangles (%d)" % [id, MAX_TRIANGLES, tris])
		if TEAM_PARTS.has(id):
			var team := SharedGear.mat(m, TEAM_PARTS[id])
			_check(team != null and team.emission.is_equal_approx(RED), "%s shows its team's light" % id)
		m.free()
	var plain := _size(SharedGear.vision_ward(RED))
	for look: String in SharedGear.WARD_SKINS:
		var id := "ward_" + look
		var m := SharedGear.vision_ward(RED, look)
		_check(m.get_meta("npc_sculpt", "") == id, "%s draws its sculpt" % id)
		var tris := 0
		var lit := {}
		for p in NpcSculpt.load_set(id).get_meta("pieces"):
			lit[p[1]] = true
			for s in p[2].get_surface_count():
				tris += p[2].surface_get_array_index_len(s) / 3
		_check(tris > 0 and tris <= MAX_TRIANGLES, "%s stays within %d triangles (%d)" % [id, MAX_TRIANGLES, tris])
		_check(lit.has("part:Lens") and lit.has("part:Tip") and SharedGear.mat(m, "Lens").emission.is_equal_approx(RED), "%s shows its team's light" % id)
		var size := _size(m)
		_check(absf(size.y - plain.y) < 0.15 and size.x < plain.x + 0.1 and size.z < plain.z + 0.1, "%s is as big as the plain ward (%s, plain %s)" % [id, size, plain])


## How much room a ward takes standing, and frees it.
func _size(ward: Node3D) -> Vector3:
	add_child(ward)
	for k in 3:
		(ward.get_node("Leg%d" % k) as Node3D).rotation.x = deg_to_rad(SharedGear.LEG_SPLAY)
	var box := AABB()
	for mi: MeshInstance3D in ward.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh != null:
			var here := mi.global_transform * mi.mesh.get_aabb()
			box = here if not box.has_volume() else box.merge(here)
	ward.queue_free()
	return box.size


func _unit(u: Unit) -> Unit:
	u.team = Game.TEAM_RED
	u.team_color = RED
	u.set_process(false)
	add_child(u)
	return u


func _wards() -> void:
	var item: ItemData = load("res://data/items/scout_ward.tres")
	var w := Ward.new()
	w.configure(Game.TEAM_RED, null, item)
	_unit(w)
	_check(w._legs.size() == 3 and w._legs[0].rotation.x < 0.2, "a new ward drops in with its legs folded")
	await get_tree().create_timer(0.6).timeout
	_check(absf(w._model.position.y) < 0.001 and absf(w._legs[0].rotation.x - deg_to_rad(SharedGear.LEG_SPLAY)) < 0.01, "it stands with its legs out")
	w._ping = 0.0
	w._process(0.01)
	var flash := w._orb_mat.emission_energy_multiplier
	var yaw := w._head.rotation.y
	w._process(1.0)
	_check(flash > w._orb_mat.emission_energy_multiplier and w._head.rotation.y > yaw, "its lens flashes and its head sweeps")
	w.queue_free()
	var b := NullBuoy.new()
	b.configure(Game.TEAM_RED, null, load("res://data/items/null_buoy.tres"))
	_unit(b)
	_check(b.get_node("Model").get_meta("npc_sculpt", "") == "null_buoy", "a Null Buoy wears its own model")
	b._process(0.5)
	_check(b.get_node("Model/NullHalo").rotation.y > 0.1, "its ring turns")
	b.queue_free()


func _probe() -> void:
	var p := ScanProbe.new()
	p.configure(Game.TEAM_RED, 8.0, 0.5, 4.0)
	_unit(p)
	p._process(0.5)
	_check(p._orb_mat != null and p.get_node("Probe/Gimbal").rotation.y > 0.1, "a scan probe's eye and ring are found")
	p.queue_free()
	await get_tree().process_frame


func _node() -> void:
	var n := RepairNode.new()
	n.ready_at = 0.0
	add_child(n)
	n._process(0.01)
	var lit := n._lamp.emission_energy_multiplier
	_check(n._core.is_visible_in_tree() and n._core.get_child_count() > 0, "a ready Repair Node shows its cross")
	n.ready_at = 9999.0
	n._process(0.01)
	_check(not n._core.is_visible_in_tree() and n._lamp.emission_energy_multiplier < lit, "a spent one hides it and dims its arms")
	n.ready_at = 0.0
	n._process(0.01)
	_check(n._core.is_visible_in_tree() and is_equal_approx(n._lamp.emission_energy_multiplier, lit), "it lights up again")
	n.queue_free()
	await get_tree().process_frame


func _pulses() -> void:
	var pod := CalldownFx.pod_model(RED)
	add_child(pod)
	var sat := CalldownFx.satellite_model()
	add_child(sat)
	var beacon := pod.get_node("Beacon") as MeshInstance3D
	var lamp := sat.get_node("Lamp") as MeshInstance3D
	var was := [beacon.scale.x, lamp.scale.x]
	await get_tree().create_timer(0.2).timeout
	_check(beacon.mesh != null and lamp.mesh != null and beacon.scale.x != was[0] and lamp.scale.x != was[1], "the pod's beacon and the satellite's light pulse")
	pod.queue_free()
	sat.queue_free()


## The dedicated server draws nothing.
func _server() -> void:
	Game.presentation = false
	var c := RelayCell.new()
	add_child(c)
	var s := SalvageDrop.new()
	s.rules = load("res://data/team_rules.tres")
	add_child(s)
	var w := Ward.new()
	w.configure(Game.TEAM_RED, null, load("res://data/items/scout_ward.tres"))
	_unit(w)
	var drawn := 0
	for n: Node in [c, s, w]:
		drawn += n.find_children("*", "MeshInstance3D", true, false).size()
	_check(drawn == 0, "a server builds none of it (%d meshes)" % drawn)
	for n: Node in [c, s, w]:
		n.free()
	Game.presentation = true
