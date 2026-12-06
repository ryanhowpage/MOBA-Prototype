extends Node
## Truss in the real Practice Range (practice.tscn): an Arc Turret built
## next to the dummies shoots them. Run:
##   godot --headless --path . res://tests/truss_practice_smoke.tscn

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	get_tree().current_scene = null
	await _run()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	PracticeRange.no_cooldowns = true
	PracticeRange.infinite_mana = true
	PracticeRange.level = 18
	PracticeRange.carried_items = []
	PracticeRange.carried_bots = []
	Game.picked_champion = load("res://data/truss.tres")
	get_tree().change_scene_to_file("res://practice.tscn")
	await _frames(10)
	var r := get_tree().current_scene as PracticeRange
	_check(r != null and r.player != null and r.player.data.display_name == "Truss", "range opens with Truss")
	var t: Champion = r.player
	for k in t.ability_order:
		t.ranks[k] = t.max_rank(k)
		t._refresh_ability(k)
	var d: TrainingDummy = null
	for x in r.dummies:
		if x.kind == TrainingDummy.Kind.STATIONARY:
			d = x
	print("player team %d at %s; dummy team %d at %s; Q rank %d" % [t.team, t.global_position, d.team, d.global_position, t.ability_rank("Q")])
	# Walk Truss next to the dummy and build a turret 3 m from it.
	t.global_position = d.global_position + Vector3(-5, 0, 0)
	var at := d.global_position + Vector3(-3, 0, 0)
	_check(t.cast("Q", at), "Truss casts Arc Turret")
	await get_tree().create_timer(0.3).timeout
	var tur: Array = TrussBuild.of(t, "turret")
	_check(tur.size() == 1, "the turret stands (%d)" % tur.size())
	if tur.is_empty():
		return
	print("turret team %d sight %.1f target %s can_see %s" % [tur[0].team, tur[0].sight_radius, TrussKit.bolt_target(tur[0]), Game.can_see(tur[0].team, d)])
	# The bolt is drawn between the turret and the dummy, not at the map center.
	AbilityFx.force = true
	var before_nodes := {}
	for n in get_tree().root.find_children("*", "MeshInstance3D", true, false):
		before_nodes[n] = true
	TrussFx.bolt(tur[0].global_position, d.global_position)
	var segs := 0
	var stray := 0
	var lo := Vector2(minf(tur[0].global_position.x, d.global_position.x) - 1.0, minf(tur[0].global_position.z, d.global_position.z) - 1.0)
	var hi := Vector2(maxf(tur[0].global_position.x, d.global_position.x) + 1.0, maxf(tur[0].global_position.z, d.global_position.z) + 1.0)
	for n in get_tree().root.find_children("*", "MeshInstance3D", true, false):
		if before_nodes.has(n):
			continue
		segs += 1
		var gp: Vector3 = n.global_position
		if gp.x < lo.x or gp.x > hi.x or gp.z < lo.y or gp.z > hi.y:
			stray += 1
	AbilityFx.force = false
	_check(segs > 0 and stray == 0, "the bolt is drawn from the turret to the dummy (%d segments, %d elsewhere)" % [segs, stray])
	var hp0 := d.hp
	var taken0 := d.kills_taken
	await get_tree().create_timer(3.0).timeout
	_check(d.hp < hp0 or d.kills_taken > taken0, "the turret's bolts hit the dummy (%.0f -> %.0f)" % [hp0, d.hp])
