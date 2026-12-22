extends Node
## Headless test: structures, objectives, Truss's builds, the Siege Walker and
## the shared gear move their pivots (visuals/structure_anim.gd and the
## animators built on it). Run from the project folder:
##   godot --headless --path . res://tests/structure_anim_smoke.tscn
## Every pivot an animator names must exist and move, no pivot may jump
## between two frames or stray far from its place, and each animator must
## follow what its host does. Prints PASS/FAIL lines and exits with code 1 if
## anything failed.

const DT := 1.0 / 60.0
const BLUE := Color(0.3, 0.55, 1.0)

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _start() -> void:
	Game.presentation = true
	Game.world = Node3D.new()
	add_child(Game.world)
	_pivots()
	_core()
	_fountain_turret()
	_capture()
	_jammer()
	_truss()
	_walker()
	_gear()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _anim(model: Node3D) -> StructureAnim:
	var a := StructureAnim.on(model)
	if a != null:
		a.set_process(false)
	return a


func _run(a: StructureAnim, secs: float) -> void:
	for i in roundi(secs / DT):
		a.step(DT)


func _held(model: Node3D) -> Node3D:
	add_child(model)
	return model


## Every model with an animator: all its pivots are there, and three seconds
## of idling turn none of them far in a frame or carry them away.
func _pivots() -> void:
	var models := {
		"tower's neighbor, the core": _finished(StructureModels.core(BLUE), "core"),
		"lane gate": _finished(StructureModels.lane_gate(BLUE, LaneGate.PYLON_SIZE, LaneGate.PYLON_OFFSET), "lane_gate"),
		"fountain turret": _finished(StructureModels.fountain_turret(BLUE), "fountain_turret"),
		"delta reactor": ReactorModel.build("delta_reactor", 6.0),
		"spire beacon": ReactorModel.build("spire_beacon", 5.0),
		"jammer": JammerModel.build(BLUE),
		"relay gate": NpcModels.relay_gate(),
		"siege walker": CalldownFx.walker_model(BLUE),
	}
	for id in SharedGear.MOVING:
		models[id.replace("_", " ")] = SharedGear.build(id, BLUE)
	var truss := {"turret": TrussModel.turret(BLUE), "pylon": TrussModel.pylon(BLUE), "tripwire": TrussModel.tripwire(BLUE),
		"wall": TrussModel.wall_panel(BLUE, Color.WHITE, Color.WHITE)}
	for k in truss:
		TrussAnim.attach(truss[k], k)
		models["truss " + k] = truss[k]
	for id in models:
		var model: Node3D = _held(models[id])
		var a := _anim(model)
		_check(a != null, "%s: has an animator" % id)
		if a == null:
			continue
		a.step(DT)
		var gone := a._parts.keys().filter(func(p): return a._parts[p] == null)
		_check(gone.is_empty() and not a._parts.is_empty(), "%s: all %d pivots exist %s" % [id, a._parts.size(), gone])
		var was := _places(a)
		var worst := 0.0
		var far := 0.0
		for i in 180:
			a.step(DT)
			var now := _places(a)
			for p in now:
				worst = maxf(worst, (now[p] as Transform3D).origin.distance_to((was[p] as Transform3D).origin))
				far = maxf(far, (now[p] as Transform3D).origin.distance_to((a._rest[p] as Transform3D).origin))
			was = now
		_check(worst < 0.1 and far < 1.3, "%s: idles smoothly (%.3f m a frame, %.2f m from rest)" % [id, worst, far])
		model.free()


func _finished(model: Node3D, id: String) -> Node3D:
	StructureModels.finish(model, id, BLUE)
	return model


func _places(a: StructureAnim) -> Dictionary:
	var out := {}
	for p in a._parts:
		if a._parts[p] != null:
			out[p] = a._parts[p].transform
	return out


## How far the pivot at `path` is turned from its rest (radians).
func _turned(a: StructureAnim, path: String) -> float:
	var rest: Transform3D = a._rest[path]
	return rest.basis.orthonormalized().get_rotation_quaternion().angle_to(a.part(path).transform.basis.orthonormalized().get_rotation_quaternion())


func _core() -> void:
	var core := CoreStructure.new()
	core.configure(Game.TEAM_BLUE)
	add_child(core)
	core.set_process(false)
	var a := _anim(core.get_node("Model"))
	core.targetable = false
	_run(a, 2.0)
	_check(_turned(a, "Petal0") < 0.05, "a protected Core keeps its petals shut")
	core.targetable = true
	_run(a, 2.0)
	_check(_turned(a, "Petal0") > 0.3, "they open once it can be hit")
	var outward := a.part("Petal0").transform.basis.y
	var side := (a._rest["Petal0"] as Transform3D).basis.z
	_check(outward.dot(side) > 0.0, "and they open outward")
	core.hp -= 100.0
	a.step(DT)
	_check(a.flinch > 0.9, "losing health makes it flinch")
	core.free()


func _fountain_turret() -> void:
	var u := _turret(false)
	var a := _anim(u.get_node("Model")) as BaseAnim
	var target := _turret(false, Game.TEAM_RED)
	u._release_attack(target)
	_check(a.progress("strike") == 0.0, "the fountain turret's own shot makes it kick")
	var p := _turret(true)
	var b := _anim(p.get_node("Model")) as BaseAnim
	FxDirector.play({"e": "attack", "unit": p, "tgt": null})
	_check(b.progress("strike") == 0.0, "online, the server's shot makes it kick")
	# The server sends no attack event for it: the bolt's visual copy does it.
	var q := _turret(true)
	var c := _anim(q.get_node("Model")) as BaseAnim
	var bolt := Projectile.new()
	bolt.visual_only = true
	bolt.source = q
	add_child(bolt)
	_check(c.progress("strike") == 0.0, "online, the turret's own bolt makes it kick")
	bolt.free()
	# The same goes for a tower.
	var tower := Tower.new()
	tower.puppet = true
	add_child(tower)
	var kicks := TowerAnim.of(tower)
	var tower_bolt := Projectile.new()
	tower_bolt.visual_only = true
	tower_bolt.source = tower
	add_child(tower_bolt)
	_check(kicks != null and kicks._strike == 1.0, "online, the tower's own bolt makes it kick")
	tower_bolt.free()
	for n in [u, target, p, q, tower]:
		n.free()


func _turret(puppet: bool, team := Game.TEAM_BLUE) -> FountainTurret:
	var u := FountainTurret.new()
	u.configure(team)
	u.puppet = puppet
	add_child(u)
	u.set_process(false)
	return u


func _capture() -> void:
	for path in ["res://data/reactor_rules.tres", "res://data/spire_beacon.tres"]:
		var r := CaptureReactor.new()
		r.visual_only = true
		r.setup(load(path))
		add_child(r)
		var a := _anim(r.get_node("Model")) as ObjectiveAnim
		var id := a.kind
		_run(a, 0.5)
		_check(a.open == 0.0, "%s: shut before it opens" % id)
		r.apply_state({"s": "ready", "c": [4.0, 0.0, 0.0], "p": [0], "at": 0.0, "last": -1})
		_run(a, 0.1)
		_check(a.progress("opened") < 0.2, "%s: coming online plays its moment" % id)
		_run(a, 1.5)
		_check(a.open == 1.0 and a.fill > 0.0 and a.busy == 1.0, "%s: follows the charge" % id)
		r.apply_state({"s": "reforming", "c": [0.0, 0.0, 0.0], "p": [], "at": 9999.0, "last": 0})
		_run(a, 0.1)
		_check(a.progress("captured") < 0.2, "%s: a capture plays its moment" % id)
		_run(a, 1.5)
		_check(a.open == 0.0 and a.held == 1.0, "%s: shuts for the holder" % id)
		r.free()


func _jammer() -> void:
	var m := JammerModel.build(BLUE)
	add_child(m)
	m.set_process(false)
	var a := _anim(m)
	_run(a, 1.5)
	_check(_turned(a, "Body/Flap0") < 0.05, "a Jammer that is off keeps its flaps shut")
	m.set_state(true, 0.0, BLUE, false)
	_run(a, 1.5)
	_check(_turned(a, "Body/Flap0") > 0.25, "they lift while it jams")
	m.play_captured()
	_run(a, 1.5)
	_check(_turned(a, "Body/ForkL") > 0.4, "its fork droops once it is taken")
	m.free()


func _truss() -> void:
	var root := TrussModel.turret(BLUE)
	add_child(root)
	var a := TrussAnim.attach(root, "turret")
	a.set_process(false)
	a.built = false
	_run(a, 0.5)
	var low := a.part("Head").position.y
	a.built = true
	_run(a, 1.0)
	_check(a.part("Head").position.y > low + 0.3, "an Arc Turret stands up when it is built")
	a.part("Head").rotation.y = 1.0
	a.fire()
	_run(a, 0.05)
	_check(a.part("Head/Barrel").position.z < (a._rest["Head/Barrel"] as Transform3D).origin.z - 0.05, "its barrel kicks back on a bolt")
	_check(is_equal_approx(a.part("Head").rotation.y, 1.0), "and its aim stays put")
	root.free()


func _walker() -> void:
	AbilityFx.force = true  # Its moves come with effects, which are off headless.
	var m := CalldownFx.walker_model(BLUE)
	add_child(m)
	var a := _anim(m) as WalkerAnim
	_run(a, 0.2)
	CalldownFx.walker_step(m)
	_run(a, WalkerAnim.STEP_TIME * 0.5)
	_check(_turned(a, "LegL") > 0.2 and _turned(a, "LegR") < 0.05, "a stomp lifts one leg")
	_run(a, 0.5)
	CalldownFx.walker_step(m)
	_run(a, WalkerAnim.STEP_TIME * 0.5)
	_check(_turned(a, "LegR") > 0.2 and _turned(a, "LegL") < 0.05, "the next one the other")
	_run(a, 0.5)
	CalldownFx.walker_fire(m)
	_run(a, 0.06)
	_check(a.part("Body/Cannon/Barrel").position.z < -0.1, "a shot slides the barrel back")
	CalldownFx.walker_death(m, self)
	_run(a, 1.0)
	_check(a.part("Body").position.y < 1.4, "its body drops when it dies")
	m.free()
	AbilityFx.force = false


func _gear() -> void:
	var probe := _held(SharedGear.scan_probe(BLUE))
	var a := _anim(probe)
	a.step(DT)
	var left := a.part("FanL/BladesL")
	var right := a.part("FanR/BladesR")
	var duct := a.part("FanL").transform
	var was := [left.rotation.y, right.rotation.y]
	a.step(DT)
	_check(angle_difference(was[0], left.rotation.y) > 0.1 and angle_difference(was[1], right.rotation.y) > 0.1, "the scan probe's blades spin the same way")
	_check(a.part("FanL").transform.is_equal_approx(duct), "its ducts hold still round them")
	probe.free()
	var node := _held(SharedGear.repair_node(BLUE))
	a = _anim(node)
	_run(a, 1.0)
	_check(_turned(a, "Arm0") < 0.1, "a lit Repair Node holds its arms over the cross")
	(node.get_node("Core") as Node3D).visible = false
	_run(a, 1.0)
	_check(_turned(a, "Arm0") > 0.2, "they fold back once it is spent")
	node.free()
	var pod := _held(CalldownFx.pod_model(BLUE))
	var g := _anim(pod) as GearAnim
	g.landed = false
	_run(g, 0.5)
	_check(_turned(g, "Leg0") > 0.3, "a falling Supply Pod keeps its legs folded")
	g.landed = true
	_run(g, 0.5)
	_check(_turned(g, "Leg0") < 0.05, "it stands on them on the ground")
	pod.free()
