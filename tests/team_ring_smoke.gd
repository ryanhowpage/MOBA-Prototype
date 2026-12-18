extends Node
## Headless test for the Lit Hull team ring. Run from the project folder:
##   godot --headless --path . res://tests/team_ring_smoke.tscn
## 1. A Voyager's lit team ring hides while it is airborne (long jumps, Drop,
##    carried passengers) and comes back when it lands.
## 2. Mirage's Decoy and an afterimage wear the same ring as the real Voyager,
##    so the ring never tells enemies which one is the copy.
## 3. Rounded boxes never produce NaN vertices (a vertex a hair past the face
##    used to make the whole mesh vanish).
## Prints PASS/FAIL lines; exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	get_tree().create_timer(90.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	_rounded_boxes()
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.CLASSIC
	Game.picked_champion = load("res://data/mirage.tres")
	Game.picked_bot_champions = [[], [], []]
	Game.picked_bot_lanes = [[], [], []]
	Game.picked_team_size = 1
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	for n in get_tree().root.find_children("*", "", true, false):
		if n is BotAI or n is JungleAI:
			n.queue_free()
	await _frames(1)
	await _airborne()
	await _copies()
	_finish()


func _finish() -> void:
	Game.picked_team_size = 0
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _ring(u: Node) -> Node3D:
	return u.find_child("TeamRing", false, false) as Node3D


func _rounded_boxes() -> void:
	var bad := 0
	for size in [Vector3(0.45, 0.3, 0.4), Vector3(0.12, 0.9, 0.07), Vector3(1.3, 0.21, 0.33)]:
		for frac in [0.1, 0.25, 0.4]:
			var arrays: Array = ArtDirection.rounded_box(size, frac).surface_get_arrays(0)
			for v in arrays[Mesh.ARRAY_VERTEX]:
				if is_nan(v.x) or is_nan(v.y) or is_nan(v.z):
					bad += 1
	_check(bad == 0, "rounded boxes have no NaN vertices (%d bad)" % bad)


func _airborne() -> void:
	var me = Game.player
	var ring := _ring(me)
	_check(ring != null, "the player Voyager has a team ring")
	if ring == null:
		return
	await _frames(2)
	_check(ring.visible, "the ring shows on the ground")
	me.jump_dest = me.global_position
	me.jump_time = 5.0
	await _frames(2)
	_check(not ring.visible, "the ring hides while the Voyager is airborne")
	me.jump_time = 0.0
	await _frames(2)
	_check(ring.visible, "the ring comes back after landing")


func _copies() -> void:
	var me = Game.player
	var d := Decoy.spawn(me, me.team, 5.0, Vector3(1.4, 0, 0), false)
	await _frames(2)
	_check(d != null and _ring(d) != null and _ring(d).visible, "Mirage's decoy wears the team ring")
	var puppet := Decoy.new()
	puppet.setup_puppet(me.team, me.data, 500.0)
	Game.world.add_child(puppet)
	await _frames(2)
	var real_size: float = _ring(me).get_aabb().size.x if _ring(me) is MeshInstance3D else -1.0
	var copy_size: float = _ring(puppet).get_aabb().size.x if _ring(puppet) is MeshInstance3D else -2.0
	_check(is_equal_approx(real_size, copy_size), "an online decoy's ring is the same size as the Voyager's (%.2f vs %.2f)" % [copy_size, real_size])
	puppet.queue_free()
	var img := Afterimage.spawn(me, 2.0)
	await _frames(2)
	_check(img != null and _ring(img) != null, "an afterimage wears the team ring")
