extends Node
## Headless test for visuals/offstage.gd: camps, minions and looping particles
## out of the camera's view rest. Run from the project folder:
##   godot --headless --path . res://tests/offstage_smoke.tscn
## Checks that nothing on screen counts as away at any zoom (tall bodies and
## the ground's edge included), that a camp far away stands still and catches
## up when the view reaches it, that its death still plays, that looping
## particles rest and wake while others never do, and that a view of the
## horizon or a world without the match camera rests nothing.
## Prints PASS/FAIL lines; exits 1 on any failure.

## A corner of the map, set once a match is on.
var _far := Vector3.ZERO

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	get_tree().current_scene = null
	await _run()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _look_at(p: Vector3, zoom := 1.0) -> void:
	Game.camera.locked = false
	Game.camera.zoom = zoom
	Game.camera.look_at_point(p)
	await _frames(3)


## Points up to 6 m tall that are on screen but count as away, and how many are away in all.
func _hidden_on_screen(cam: Camera3D) -> Array:
	var size := cam.get_viewport().get_visible_rect().size
	var middle: Vector3 = cam.global_position + Vector3(0, -cam.global_position.y, 0)
	var wrong := []
	var away := 0
	for x in range(-90, 91, 3):
		for z in range(-110, 71, 3):
			var ground := middle + Vector3(x, 0, z)
			if not Offstage.away(ground):
				continue
			away += 1
			for h in [0.0, 3.0, 6.0]:
				var p: Vector3 = ground + Vector3(0, h, 0)
				if not cam.is_position_behind(p) and Rect2(Vector2.ZERO, size).has_point(cam.unproject_position(p)):
					wrong.append(p)
	return [wrong, away]


func _monster(at: Vector3) -> Unit:
	var m := Monster.new()
	m.team = Game.TEAM_NEUTRAL
	m.puppet = true
	Game.world.add_child(m)
	m.global_position = at
	return m


## A Voyager nobody can see is looked at 12 times a second (its statuses are
## still heard), and in every frame once it is seen.
func _voyager_signs() -> void:
	var foe: Champion = Game.units.filter(func(u): return u is Champion and u != Game.player)[0]
	var signs: StatusFx = foe.find_children("*", "StatusFx", true, false)[0]
	foe.puppet = true
	foe.global_position = _far
	foe.slow_pct = 0.5
	foe.slow_time = 60.0
	await _frames(2)
	var looks := 0
	for i in 60:
		signs._sample = {"mine": true}
		signs._process(1.0 / 60.0)
		looks += 0 if signs._sample.has("mine") else 1
	_check(looks >= 11 and looks <= 13 and signs._on.has("slow"), "a Voyager out of view is looked at 12 times a second, not 60 (%d)" % looks)
	foe.slow_time = 0.0
	foe.stun_time = 60.0
	foe.global_position = Vector3(2, 0, 2)
	foe.visible = true
	signs._process(1.0 / 60.0)
	_check(signs._on.has("stun") and not signs._on.has("slow"), "and shows what it has in the first frame it is seen")
	foe.visible = false
	signs._process(0.02)
	foe.stun_time = 0.0
	signs._process(0.02)
	_check(signs._on.has("stun"), "hidden by the fog it rests too")
	foe.visible = true
	signs._process(0.02)
	_check(signs._on.is_empty() or not signs._on.has("stun"), "until the fog lifts")
	foe.visible = false
	signs._process(0.02)
	foe.stun_time = 60.0
	signs._process(0.02)
	foe.visible = true
	StatusFx.look_again()
	_check(signs._on.has("stun"), "and a camera that jumps to it after its turn finds the signs it has now")
	foe.stun_time = 0.0
	foe.puppet = false


## A minion out of view walks without its model, which must be back on it
## whenever the view, the unit or the code that uses the model gets there.
func _minion_models() -> void:
	print("\n== Minions' models")
	await _look_at(Vector3.ZERO)
	var m := Minion.new()
	m.configure("caster", Game.TEAM_BLUE)
	m.puppet = true
	Game.world.add_child(m)
	m.global_position = Vector3(2, 0, 2)
	await _frames(2)
	var model: Node3D = CreepAnim.of(m).get_parent()
	var own := model.transform
	var on_it := func() -> bool: return model.global_transform.is_equal_approx(m.global_transform * own) and not model.top_level
	_check(on_it.call(), "in view the model is on the minion")
	m.global_position = _far
	await _frames(2)
	var left := model.global_position
	m.global_position = _far + Vector3(-4, 0, 1)
	m.rotation.y = 1.0
	await _frames(2)
	_check(Offstage.parked.has(m) and model.global_position == left, "out of view it stays behind")
	var anim := CreepAnim.of(m)
	_check(not anim.is_processing() and not model.is_processing(), "and its animators stop")
	var t: float = anim._t
	var turned: float = model._t
	var passed := 0.0
	for i in 20:
		await _frames(1)
		passed += get_process_delta_time()
	m.unpark()
	_check(anim.is_processing() and model.is_processing(), "until it is fetched")
	_check(absf(anim._t - t - passed) < 0.15 and absf(model._t + model._missed - turned - passed) < 0.15, "with the seconds they missed (%.2f and %.2f of %.2f)" % [anim._t - t, model._t + model._missed - turned, passed])
	await _frames(2)
	m.play_strike()
	_check(on_it.call(), "a strike there happens on the minion")
	await _frames(2)
	_check(Offstage.parked.has(m), "and the model rests again afterwards")
	m.global_position = Vector3(3, 0, 3)
	await _frames(1)
	_check(on_it.call() and not Offstage.parked.has(m), "walking into view brings it back")
	m.global_position = _far
	await _frames(2)
	# The camera jumps: right before the next picture is drawn it has to fit.
	# (Headless draws nothing, so only a run with a window checks that part.)
	var fits := [true]
	var drawn := func() -> void: fits[0] = fits[0] and (on_it.call() or Offstage.away(m.global_position))
	RenderingServer.frame_pre_draw.connect(drawn)
	await _look_at(_far)
	RenderingServer.frame_pre_draw.disconnect(drawn)
	_check(on_it.call() and fits[0], "a camera that jumps to it finds it in place")
	await _look_at(Vector3.ZERO)
	await _frames(2)
	m.global_position = _far * 0.5
	Game.world.process_mode = Node.PROCESS_MODE_DISABLED
	Game.camera.process_mode = Node.PROCESS_MODE_ALWAYS
	await _look_at(_far)
	_check(model.global_position.distance_to(m.global_position) < 2.0, "also in a paused match, and nothing is left at its old spot")
	Game.camera.process_mode = Node.PROCESS_MODE_INHERIT
	Game.world.process_mode = Node.PROCESS_MODE_INHERIT
	await _look_at(Vector3.ZERO)
	m.global_position = _far
	await _frames(2)
	_check(Offstage.parked.has(m), "parked once more")
	m.show_death()
	_check(model.get_parent() == Game.world and model.global_position.distance_to(_far) < 2.0, "it dies where it stands")
	m.queue_free()
	await _frames(2)
	_check(not Offstage.parked.has(m), "a minion that is gone is forgotten")


func _run() -> void:
	AbilityFx.force = true
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(6)
	_far = Game.clamp_to_map(Vector3(400, 0, 0))
	var cam: Camera3D = Game.camera
	_check(cam != null and Game.world.get_node_or_null("Offstage") != null, "a match has a camera and an Offstage")

	print("\n== The view")
	for zoom in [0.6, 1.0, 1.5]:
		await _look_at(Vector3.ZERO, zoom)
		var seen := _hidden_on_screen(cam)
		_check(seen[0].is_empty() and seen[1] > 0, "zoom %s: nothing on screen is away (%d wrong, %d spots away)" % [zoom, seen[0].size(), seen[1]])

	print("\n== A camp")
	await _look_at(Vector3.ZERO)
	var m := _monster(_far)
	var anim := MonsterAnim.of(m)
	await _frames(3)
	var leg: Node3D = anim._parts["leg_l0"]
	var still := leg.rotation
	leg.rotation.y = 1.234
	await _frames(5)
	_check(is_equal_approx(leg.rotation.y, 1.234) and anim._missed > 0.0, "out of view it stands still")
	# In view it is posed again in the first frame, all the missed time at once.
	m.global_position = Vector3(2, 0, 2)
	await _frames(2)
	_check(anim._missed == 0.0 and not is_equal_approx(leg.rotation.y, 1.234), "in view it moves again")
	_check(absf(leg.rotation.y - still.y) < 2.0, "and its legs are where they belong")
	m.global_position = _far
	await _frames(3)
	m.hp = m.max_hp * 0.5
	await _frames(2)
	m.hp = m.max_hp * 0.6
	await _frames(2)
	_check(is_equal_approx(anim._last_hp, m.hp), "health it won back out of view shows no repair motes later")
	anim.die_in(Game.world)
	await _frames(3)
	_check(anim._dying > 0.0, "a death out of view still plays and ends")
	m.queue_free()

	print("\n== Structures, wards, bars and signs")
	var tower: Tower = Game.towers.filter(func(u): return u.team == Game.TEAM_BLUE and TowerAnim.of(u) != null)[0]
	var spot := tower.global_position
	var tower_anim := TowerAnim.of(tower)
	tower.puppet = true
	tower.global_position = Vector3(3, 0, 3)
	await _frames(2)
	tower.global_position = _far
	await _frames(2)
	tower_anim._crown.rotation.y = 1.234
	tower.hp = tower.max_hp * 0.5
	var bar := tower._bar_ratio
	await _frames(4)
	_check(is_equal_approx(tower_anim._crown.rotation.y, 1.234) and tower_anim._missed > 0.0, "a tower out of view stands still")
	_check(tower._bar_ratio == bar and bar > 0.9, "its health bar waits too")
	var t := tower_anim._t
	var missed := tower_anim._missed
	tower.global_position = Vector3(3, 0, 3)
	await _frames(2)
	_check(tower_anim._missed == 0.0 and tower_anim._t > t + missed and not is_equal_approx(tower_anim._crown.rotation.y, 1.234), "in view it moves again, as if it had never stopped")
	_check(is_equal_approx(tower._bar_ratio, 0.5), "and its health bar is right")
	tower.global_position = spot
	var gate: Unit = Game.units.filter(func(u): return StructureAnim.on(u.get_node_or_null("Model")) != null and u.is_structure)[0]
	spot = gate.global_position
	var gate_anim := StructureAnim.on(gate.get_node("Model"))
	gate.puppet = true
	gate.global_position = _far
	await _frames(2)
	gate.hp = gate.max_hp * 0.5
	gate_anim._missed = 5.0
	gate.global_position = Vector3(3, 0, 3)
	await _frames(2)
	_check(gate_anim._missed == 0.0 and gate_anim.flinch == 0.0, "a hit out of view makes nothing flinch later")
	gate.hp = gate.max_hp * 0.4
	await _frames(2)
	_check(gate_anim.flinch > 0.0, "a hit in view does")
	gate.global_position = spot
	var post := Node3D.new()
	var stand := Node3D.new()
	Game.world.add_child(post)
	post.add_child(stand)
	var wall := TrussAnim.new()
	wall.join(stand, "wall")
	wall.delay = 0.1
	post.global_position = _far
	await _frames(2)
	wall._missed = 5.0
	post.global_position = Vector3(3, 0, 3)
	await _frames(2)
	_check(wall._moves.has("rise") and wall.progress("rise") == 1.0, "a move that began out of view long ago is over, not played late")
	post.global_position = _far
	wall.set_process(true)
	await _frames(2)
	wall._missed = 5.0
	wall.play("rise", 100.0)
	post.global_position = Vector3(3, 0, 3)
	await _frames(2)
	_check(wall.progress("rise") > 0.0 and wall.progress("rise") < 0.04, "one that has just begun plays on from there")
	post.queue_free()
	var signed := _monster(_far)
	var signs := StatusFx.for_unit(signed)
	signed.add_child(signs)
	signed.slow_pct = 0.5
	signed.slow_time = 60.0
	await get_tree().create_timer(0.3).timeout
	_check(signs._on.is_empty(), "a monster out of view gets no status signs")
	# The mouse rests in a corner here, so the camera has drifted.
	await _look_at(Vector3.ZERO)
	signed.global_position = Vector3(2, 0, 2)
	await get_tree().create_timer(0.12).timeout
	await _look_at(Vector3.ZERO)
	_check(signs._on.has("slow"), "in view it does")
	signed.queue_free()
	await _voyager_signs()

	await _minion_models()

	print("\n== Turning parts")
	var rig := NpcModels.Rig.new()
	var wheel := Node3D.new()
	rig.add_child(wheel)
	Game.world.add_child(rig)
	rig.anim(wheel, "spin", 0.0, 2.0)
	rig.global_position = _far
	rig._process(0.25)
	rig._process(0.25)
	_check(wheel.rotation.y == 0.0, "a wheel out of view doesn't turn")
	rig.global_position = Vector3.ZERO
	rig._process(0.5)
	_check(is_equal_approx(wheel.rotation.y, 2.0), "in view it has turned as far as it would have (%.2f)" % wheel.rotation.y)
	rig.queue_free()

	print("\n== Particles")
	var root := Node3D.new()
	Game.world.add_child(root)
	root.global_position = _far
	var loop := NpcFx._emit(root, {})
	var once := NpcFx._emit(root, {"once": true, "life": 60.0})
	var trail := NpcFx._emit(root, {"world": true})
	await _frames(20)
	_check(not loop.is_processing_internal(), "looping particles out of view rest")
	_check(once.is_processing_internal() and trail.is_processing_internal(), "a burst and a trail in the world don't")
	root.visible = false
	root.visible = true
	await _frames(20)
	_check(not loop.is_processing_internal(), "shown again out of view they rest again")
	root.global_position = Vector3.ZERO
	await _frames(20)
	_check(loop.is_processing_internal(), "in view they run")
	root.global_position = _far
	await _frames(20)
	await _look_at(_far)
	_check(loop.is_processing_internal(), "they run as soon as the camera gets there")
	await _look_at(Vector3.ZERO)
	await _frames(20)
	loop.emitting = false
	await _frames(20)
	_check(loop.is_processing_internal(), "switched off out of view they get to fade")
	root.queue_free()

	print("\n== Nothing rests")
	var port := SubViewport.new()
	port.own_world_3d = true
	add_child(port)
	var shown := NpcModels.Rig.new()
	port.add_child(shown)
	_check(not Offstage.in_match(shown) and Offstage.in_match(Game.camera), "a model in a menu's own little world is not in the match")
	var eye := Camera3D.new()
	Game.world.add_child(eye)
	eye.global_position = Vector3(0, 10, 0)
	eye.make_current()
	Game.camera = eye
	await _frames(2)
	_check(not Offstage.away(_far), "with the horizon in view")
	Game.camera = null
	await _frames(2)
	_check(not Offstage.away(_far), "without the match camera")
