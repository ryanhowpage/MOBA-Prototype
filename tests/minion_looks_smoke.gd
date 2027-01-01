extends Node
## Headless test for the armor looks of lane minions (Minion.look): later
## waves come out Armored, then Heavy, super minions in their own look, and
## nothing but the model changes.
##   godot --headless --path . res://tests/minion_looks_smoke.tscn
## 1. Every kind has a sculpted set for every look, drawn in as many nodes as
##    the first look and on the same posed parts.
## 2. A wave's look follows ModeRules.minion_look_seconds, on each mode's own
##    times, and its numbers stay those of the first wave.
## 3. Online, the look travels with the minion and with its death; a message
##    without one (an older server or replay) draws the first look.
## Prints PASS/FAIL lines; exits 1 on any failure.

const STATS := ["max_hp", "attack_damage", "attack_range", "attack_speed", "move_speed", "radius", "armor",
	"energy_resist", "gold_value", "xp_value", "sight_radius", "bar_width", "bar_height_offset"]
var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	_models()
	_times()
	await _waves()
	_online()
	print("\nminion_looks_smoke: %s" % ("PASS" if _failures == 0 else "FAIL (%d)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _drawn(m: Node) -> int:
	return m.find_children("*", "MeshInstance3D", true, false).filter(func(mi): return mi.mesh != null).size()


func _models() -> void:
	for kind in ["melee", "caster", "cannon"]:
		var first := NpcModels.lane_creep(kind, Color.BLUE)
		for look in NpcModels.CREEP_LOOKS.size():
			var m := NpcModels.lane_creep(kind, Color.BLUE, look)
			var id: String = "minion_" + kind + NpcModels.CREEP_LOOKS[look]
			_check(m.get_meta("npc_sculpt", "") == id, "%s look %d draws %s" % [kind, look, id])
			_check(_drawn(m) == _drawn(first), "%s: %d draw nodes, like the first look (%d)" % [id, _drawn(m), _drawn(first)])
			_check(m.parts.keys() == first.parts.keys(), "%s: the same posed parts" % id)
			m.free()
		first.free()


func _times() -> void:
	var rules := [ModeRules.new()]
	for f in DirAccess.get_files_at("res://data/modes"):
		rules.append(load("res://data/modes/" + f.trim_suffix(".remap")))
	for r in rules:
		if not r is ModeRules:
			continue
		var at: PackedFloat32Array = r.minion_look_seconds
		_check(at.size() == 2 and at[0] > 0.0 and at[1] > at[0], "%s: two later looks, in order (%s)" % [r.resource_path, at])
		_check(r.overtime_seconds == 0.0 or at[1] < r.overtime_seconds, "%s: Heavy waves come before overtime" % r.resource_path)


func _waves() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.CLASSIC
	Game.picked_champion = setup.blue_team[0]
	Game.picked_bot_champions = [[], [], []]
	Game.picked_bot_lanes = [[], [], []]
	Game.picked_team_size = 1
	get_tree().change_scene_to_file("res://main.tscn")
	for i in 5:
		await get_tree().process_frame
	var at: PackedFloat32Array = Game.mode_rules().minion_look_seconds
	var times := [0.0, at[0] - 1.0, at[0], at[1] - 1.0, at[1]]
	var looks := [0, 0, 1, 1, 2]
	var world = Game.world
	for i in times.size():
		_check(Minion.look_at_time(times[i]) == looks[i], "at %.0f s a wave wears look %d" % [times[i], looks[i]])
	var numbers := {}
	for i in [0, 2, 4]:
		world._wave_look = Minion.look_at_time(times[i])
		for kind in ["melee", "caster", "cannon"]:
			world._spawn_minion(kind, Game.TEAM_BLUE)
			var m: Minion = world.get_child(-1)
			_check(m.look == looks[i], "%s minion spawns in look %d" % [kind, looks[i]])
			var row := STATS.map(func(s): return m.get(s))
			if not numbers.has(kind):
				numbers[kind] = row
			_check(numbers[kind] == row, "%s look %d has the first wave's numbers" % [kind, looks[i]])
			m.free()
	# A whole wave takes its look from the match clock as it sets out.
	Game.match_time = at[0]
	world._wave_look = 0
	world._spawn_wave()
	_check(world._wave_look == 1, "the wave at %.0f s sets out Armored" % at[0])
	var sup := Minion.new()
	sup.configure("melee", Game.TEAM_RED)
	sup.make_super(2.0, 2.0)
	_check(sup.look == Minion.SUPER_LOOK and NpcModels.CREEP_LOOKS[sup.look] == "_super", "a super minion wears its own look")
	sup.free()


func _online() -> void:
	var server := DedicatedServer.new()
	var client := preload("res://tests/client_world_fixture.gd").new()
	add_child(client)
	for look in NpcModels.CREEP_LOOKS.size():
		var m := Minion.new()
		m.configure("caster", Game.TEAM_RED)
		m.look = look
		m.set_meta("net_id", 9000 + look)
		add_child(m)
		var d: Dictionary = server._describe(m)
		_check(int(d.get("look", 0)) == look and d.has("look") == (look > 0), "the server sends look %d (%s)" % [look, d.get("look", "left out")])
		var p = client._make_unit(d)
		_check(p is Minion and p.look == look, "the client's minion wears look %d" % look)
		p.free()
		var ev := FxDirector.describe("creep_died", m, m.global_position, {"kind": m.kind, "radius": m.radius, "look": m.look})
		_check(int(ev.get("lk", 0)) == look, "its death carries look %d" % look)
		# The puppet is gone: a fresh wreck falls in the same look.
		ev["unit"] = null
		FxDirector._creep_died(ev)
		var want: String = "minion_caster" + NpcModels.CREEP_LOOKS[look]
		var fell: bool = Game.world.get_children().any(func(n): return n.get_meta("npc_sculpt", "") == want)
		_check(fell, "the wreck is %s" % want)
		m.free()
	client.free()
	server.free()
