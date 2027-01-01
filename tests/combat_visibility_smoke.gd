extends Node3D
## godot --headless --path . res://tests/combat_visibility_smoke.tscn

var failures := 0


func check(ok: bool, label: String) -> void:
	if not ok:
		print("FAIL ", label)
		failures += 1


func champion(id: String, team: int) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), team)
	add_child(c)
	return c


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	var truss := champion("truss", 0)
	var foe := champion("equinox", 1)
	foe.parry_time = 1.0
	foe.parry_stun = 0.5
	TrussKit._rise_control(truss, foe, truss.abilities.W)
	check(foe.parry_time == 0 and truss.stun_time > 0 and foe.stun_time == 0, "Blast Wall triggers Parry")
	Game._walk_circles = PackedVector3Array([Vector3(14, 0, 2)])
	truss._plan_blast_path(Vector2.ZERO, Vector2.RIGHT, 30.0)
	check(not truss._blast_wait and not truss._blast_path.is_empty(), "blocked intermediate goal")
	var hawser := champion("hawser", 0)
	hawser.talent_picks[15] = 0
	hawser._refresh_ability("W")
	var shot := Skillshot.new()
	shot.setup(hawser, Vector3.RIGHT, 0, 20, 8, 0.6, hawser.abilities.W)
	check(shot.ability.max_hits == 2 and shot.hits == 1 and not shot.talent_pierce, "Double Snag is single impact")
	var astro := champion("astronaut", 0)
	shot.setup(astro, Vector3.RIGHT, 0, 20, 8, 0.6, astro.abilities.E)
	shot.visual_only = true
	add_child(shot)
	shot._pinned = foe
	shot._traveled = 8.25
	shot._pin_left = 0.35
	var server := DedicatedServer.new()
	var effect := server._shot_effect(shot)
	check(not effect.is_empty() and is_equal_approx(effect.fx.range, 0.35), "pin beyond nominal range")
	shot._pin_left = 0
	check(server._shot_effect(shot).is_empty(), "pin finished")
	shot.free()
	truss.position.x = 22
	foe.position.x = 3
	for pe in ["decoy_feedback", "route_toll", "image_pop"]:
		var ev := FxDirector.describe("passive", truss, truss.position, {"target": foe, "effect": pe})
		check(FxDirector.target_passive(ev) and ev.unit == null and ev.src == null and ev.x == 3, pe)
		server._new_fx_events.append(ev)
		var sent := server._effects_for(1, foe.team, server._collect_effects())
		check(sent.size() == 1 and sent[0].u == 0 and sent[0].s == 0 and sent[0].x == 3, "victim-only packet " + pe)
	server.free()
	var jump := {"e":"cast", "u":7, "x":5.0, "z":0.0, "px":10.0, "pz":0.0, "witnesses":1, "left":Vector3.ZERO}
	check(FxDirector.jump_for(jump, 0, false) == {"k":"ev", "e":"jump_depart", "x":0.0, "z":0.0}, "departure only")
	check(FxDirector.jump_for(jump, 1, false).is_empty(), "both hidden")
	var arrival := FxDirector.jump_for(jump, 1, true)
	check(arrival.left == Vector3(5, 0, 0) and not arrival.has("px") and not arrival.has("witnesses"), "arrival only")
	AbilityFx.force = true
	# Add the farther enemy first. A two-hit shot bursts on the nearer
	# Voyager only, skipping the minion even on its first frame.
	foe.position.x = 4
	var near := champion("glass", 1)
	near.position.x = 2
	var creep := Minion.new()
	creep.configure("melee", 1)
	add_child(creep)
	creep.position.x = 1
	var bolt := Skillshot.new()
	bolt.visual_only = true
	bolt.dir = Vector3.RIGHT
	bolt.hits = 2
	bolt.voyager_targets_only = true
	bolt.fx_style = "rime:Q"
	add_child(bolt)
	var punch := PierceFx.Punch.new()
	punch.rec = FxCatalog.recipe(bolt.fx_style)
	bolt.add_child(punch)
	bolt.position.x = 5
	punch._process(0.1)
	check(punch._through.keys() == [near.get_instance_id(), foe.get_instance_id()], "first-frame contacts in order")
	var a := ZerusFx.residue_slot(foe, truss)
	var b := ZerusFx.residue_slot(foe, astro)
	ZerusFx.pin_residue(foe, 2, a)
	ZerusFx.pin_residue(foe, 4, b)
	ZerusFx.pin_residue(foe, 0, a)
	check(a != b and foe.get_node("ZerusResidue" + b).count == 4, "independent residue")
	print("Combat effects: %d failure(s)" % failures)
	get_tree().quit(1 if failures else 0)
