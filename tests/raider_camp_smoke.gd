extends Node
## Headless test for the Raider pack camp. Run from the project folder:
##   godot --headless --path . res://tests/raider_camp_smoke.tscn
## Checks the camp data, that the camp spawns a captain and two raiders with
## their own model and animations (and that every other jungle model gets
## the generic MonsterAnim), that the raiders fight back, strike, frenzy
## when a pack-mate falls and calm down at home, that deaths, spawns, aggro
## and frenzy are sent online with the model id, and that a puppet built
## from the server's snapshot gets the Raider model.
## Prints PASS/FAIL lines; exits 1 on any failure.

const CAMP_PATH := "res://data/map/raider_pack_camp.tres"

var _failures := 0
var _events: Array = []


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	await _run()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _on_fx(kind: String, unit, _pos: Vector3, info: Dictionary) -> void:
	if kind.begins_with("monster_") or (kind == "attack" and unit is Monster):
		_events.append([kind, unit, info])


func _count(kind: String) -> int:
	return _events.filter(func(e): return e[0] == kind).size()


func _run() -> void:
	print("\n== Camp data")
	var d: CampData = load(CAMP_PATH)
	_check(d != null, "raider_pack_camp.tres loads")
	if d == null:
		return
	_check(d.model_id == "raider" and d.display_name == "Raider pack", "it is the Raider pack (model %s)" % d.model_id)
	_check(d.count == 3 and d.lead_scale > 1.0, "three raiders, the first one a bigger captain")
	var minor: CampData = load("res://data/map/minor_camp.tres")
	var pack_gold := d.gold * (d.count - 1 + d.lead_scale)
	var minor_gold := minor.gold * (minor.count - 1 + minor.lead_scale)
	_check(pack_gold >= minor_gold and pack_gold <= minor_gold * 1.4, "pays in line with a minor camp (%d vs %d gold)" % [pack_gold, minor_gold])

	print("\n== Models")
	for id in ["minor_a", "minor_b", "minor_c", "major", "raider"]:
		var m := NpcModels.jungle(id, id != "major")
		var a = m.get_node_or_null("MonsterAnim")
		_check(a is MonsterAnim, "%s has a MonsterAnim" % id)
		_check(m.find_children("*", "MonsterAnim", true, false).size() <= 1, "%s has only one" % id)
		m.free()
	var r := NpcModels.jungle("raider", true)
	_check(r.get_node_or_null("MonsterAnim") is RaiderAnim, "the Raider uses its own RaiderAnim")
	for key in ["body", "head", "arm_r", "arm_l", "leg_r", "leg_l", "visor", "banner"]:
		_check(r.parts.has(key), "the captain model has its %s" % key)
	r.free()
	var grunt := NpcModels.jungle("raider", false)
	_check(not grunt.parts.has("banner"), "a plain raider has no banner")
	grunt.free()

	print("\n== Camp in a match world")
	Game.fx.connect(_on_fx)
	var world := Node3D.new()
	add_child(world)
	Game.world = world
	var camp := JungleCamp.new()
	camp.setup(d, false)
	world.add_child(camp)
	camp.global_position = Vector3(-26, 0, 60)
	camp._spawn()
	await get_tree().process_frame
	_check(camp.monsters.size() == 3, "the camp spawns 3 raiders")
	_check(_count("monster_spawn") == 3, "each spawn sends monster_spawn (%d)" % _count("monster_spawn"))
	var captain: Monster = camp.monsters[0]
	var r1: Monster = camp.monsters[1]
	var r2: Monster = camp.monsters[2]
	_check(captain.is_lead() and captain.max_hp > r1.max_hp, "the first is the captain (%d vs %d hp)" % [captain.max_hp, r1.max_hp])
	_check(captain.model_id() == "raider" and captain.brain is RaiderBrain, "raiders have the raider model and brain")
	_check(MonsterAnim.of(captain) is RaiderAnim, "the spawned captain has a RaiderAnim")

	# A dummy champion-like attacker.
	var foe := Unit.new()
	foe.team = Game.TEAM_BLUE
	foe.max_hp = 99999.0
	foe.hp = foe.max_hp
	world.add_child(foe)
	foe.global_position = camp.global_position + Vector3(1.5, 0, 0)
	r1.take_damage(10.0, foe, Unit.DMG_KINETIC)
	await get_tree().process_frame
	_check(captain.attack_target == foe and r2.attack_target == foe, "hitting one raider turns the whole pack")
	_check(_count("monster_aggro") >= 1, "aggro sends monster_aggro")
	var t := 0.0
	while t < 3.0 and _count("attack") == 0:
		await get_tree().process_frame
		t += get_process_delta_time()
	_check(_count("attack") > 0, "the raiders attack back")

	var base_as := captain.attack_speed
	var base_ms := captain.move_speed
	r1.take_damage(99999.0, foe, Unit.DMG_TRUE)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(_count("monster_died") == 1, "a raider's death sends monster_died")
	var died = _events.filter(func(e): return e[0] == "monster_died")
	_check(not died.is_empty() and died[0][2].get("model") == "raider", "with its model id")
	_check(captain.attack_speed > base_as * 1.25 and captain.move_speed > base_ms * 1.05, "Pack Frenzy: the survivors attack and move faster (%.2f -> %.2f AS)" % [base_as, captain.attack_speed])
	_check(_count("monster_frenzy") == 2, "each survivor sends monster_frenzy (%d)" % _count("monster_frenzy"))
	r2.take_damage(99999.0, foe, Unit.DMG_TRUE)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(captain.attack_speed > base_as * 1.55, "a second fallen raider stacks the frenzy (%.2f AS)" % captain.attack_speed)
	# Pulled away: it leashes home and calms down.
	foe.global_position = camp.global_position + Vector3(40, 0, 0)
	t = 0.0
	while t < 12.0 and captain.attack_target != null:
		await get_tree().process_frame
		t += get_process_delta_time()
	for i in 3:
		await get_tree().process_frame
	_check(captain.attack_target == null and absf(captain.attack_speed - base_as) < 0.001, "leashing home ends the frenzy (%.2f AS)" % captain.attack_speed)
	# Both pack-mates falling on the same frame: the brain sees two new dead
	# at once and must stack twice, not once.
	var brain: RaiderBrain = captain.brain
	brain._known_dead = 0
	brain.think(captain, 0.0)
	_check(brain.stacks == 2 and captain.attack_speed > base_as * 1.55, "two raiders falling together give two frenzy stacks (%d)" % brain.stacks)
	brain._set_stacks(captain, 0)

	print("\n== Online")
	for k in ["monster_died", "monster_spawn", "monster_aggro", "monster_frenzy"]:
		_check(k in FxDirector.NET_KINDS, "%s is sent to clients" % k)
	var ev := FxDirector.describe("monster_died", captain, captain.global_position, {"model": "raider", "lead": true, "radius": captain.radius})
	_check(ev.get("mid") == "raider" and ev.get("ld") == true, "the event carries the model id and lead flag")
	var server := DedicatedServer.new()
	captain.set_meta("net_id", 4242)
	var snap: Dictionary = server._describe(captain)
	_check(snap.get("kind") == "monster" and snap.get("model") == "raider" and snap.get("lead") == true, "the snapshot sends model and lead (%s)" % str(snap))
	server.free()
	var cw := preload("res://tests/client_world_fixture.gd").new()
	add_child(cw)
	var p = cw._make_unit({"kind": "monster", "team": Game.TEAM_NEUTRAL, "radius": captain.radius, "max_hp": captain.max_hp,
		"name": "Raider pack", "model": "raider", "lead": true, "x": 0.0, "z": 0.0, "id": 1})
	_check(p is Monster and p.model_id() == "raider" and p.is_lead(), "a client puppet takes the Raider model")
	if p is Node:
		p.free()
	cw.free()
	# Online death with the puppet gone: a fresh model collapses.
	var before := world.get_child_count()
	FxDirector._monster_died({"e": "monster_died", "unit": null, "x": 1.0, "z": 2.0, "mid": "raider", "ld": false, "r": 0.55})
	_check(world.get_child_count() > before, "an online death draws a collapsing Raider where it fell")
	captain.take_damage(999999.0, foe, Unit.DMG_TRUE)
	await get_tree().create_timer(1.0).timeout
	_check(not camp.is_alive(), "the camp is cleared")
	Game.fx.disconnect(_on_fx)
