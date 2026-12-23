extends Node
## Team calldown looks (visuals/calldown_fx.gd): every effect spawns in a
## live match and frees itself, the models build with their named parts, the
## walker steps without errors, and the calldown sounds and icons exist.

var failed := 0


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failed += 1


func _run() -> void:
	AbilityFx.force = true
	get_tree().current_scene = null
	reparent(get_tree().root)
	Game.picked_champion = load("res://data/beepis.tres")
	Game.picked_team_size = 2
	get_tree().change_scene_to_file("res://main.tscn")
	for i in 6:
		await get_tree().process_frame
	var me = Game.player
	var p: Vector3 = me.global_position + Vector3(4, 0, 4)
	var roots := {
		"recon_sweep": CalldownFx.recon_sweep(p, p + Vector3(60, 0, 60), 0.6),
		"reveal_mark": CalldownFx.reveal_mark(me, 0.6),
		"rail_warn": CalldownFx.rail_warn(p, 5.0, 0.6),
		"rail_hit": CalldownFx.rail_hit(p, 5.0, 0.6),
		"pod_fall": CalldownFx.pod_fall(p, 0.6),
		"pod_land": CalldownFx.pod_land(p),
		"walker_drop": CalldownFx.walker_drop(p, 0.8, Color.RED),
	}
	for k in roots:
		_check(roots[k] != null and is_instance_valid(roots[k]) and roots[k].is_inside_tree(), "%s spawns in the world" % k)
	var walker := CalldownFx.walker_model(Color.BLUE)
	Game.world.add_child(walker)
	walker.global_position = p
	_check(walker.get_node_or_null("LegL") != null and walker.get_node_or_null("LegR") != null and walker.get_node_or_null("Body") != null, "walker model has legs and body")
	for i in 3:
		CalldownFx.walker_step(walker)
		await get_tree().create_timer(0.35).timeout
	_check(walker.get_meta("last_left", null) != null, "walker steps alternate legs")
	var pod := CalldownFx.pod_model()
	Game.world.add_child(pod)
	pod.global_position = p
	_check(pod.get_child_count() > 4, "pod model builds")
	CalldownFx.pod_open(pod)
	var before := get_tree().get_nodes_in_group("ability_fx").size()
	CalldownFx.pod_break(p)
	_check(get_tree().get_nodes_in_group("ability_fx").size() == before + 1, "a spent pod comes apart")
	var ship := DropshipModel.build(Color.BLUE)
	_check(ship.get_node("Engines").get_child_count() == 4 and ship.get_node_or_null("Winch") != null, "dropship builds with four engines and a winch")
	ship.free()
	var sat := CalldownFx.satellite_model()
	_check(sat.get_child_count() > 4, "satellite model builds")
	sat.free()
	await get_tree().create_timer(3.5).timeout
	var left := 0
	for k in roots:
		if is_instance_valid(roots[k]):
			left += 1
	_check(left == 0, "every calldown effect freed itself (%d left)" % left)
	walker.queue_free()
	pod.queue_free()
	for s in ["calldown_recon_ping", "calldown_pod_whistle", "calldown_pod_land", "calldown_rail_charge",
			"calldown_rail_hit", "calldown_walker_drop", "calldown_walker_step", "calldowns_unlocked"]:
		_check(ResourceLoader.exists("res://audio/sfx/%s.wav" % s), "sound %s exists" % s)
	for n in ["recon_satellite", "supply_pod", "rail_strike", "siege_walker"]:
		_check(ResourceLoader.exists("res://art/calldowns/%s.png" % n), "icon %s exists" % n)
	AbilityFx.force = false
	print("Calldown fx: %d failure(s)" % failed)
	get_tree().quit(1 if failed else 0)
