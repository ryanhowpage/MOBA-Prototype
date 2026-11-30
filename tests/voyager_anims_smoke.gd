extends Node
## Headless test for Voyager ability and death animations. Run from the
## project folder:
##   godot --headless --path . res://tests/voyager_anims_smoke.tscn
## 1. Models: every Voyager listed in ANIMATED has a move for each of Q, W,
##    E and R (ChampionModel.ability_anims), four different moves, and each
##    cast visibly moves the body away from its idle pose and from the other
##    three casts. Its death animation drops the body to the floor and fades
##    its glow, and on_revive() puts it back.
## 2. In a match: a Voyager that dies stays drawn while it falls (bars
##    hidden), hides when the fall ends, and stands up straight on respawn.
##    A puppet (online) falls when the death message arrives.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

## Voyagers with per-ability and death animations so far.
const ANIMATED := ["wane", "vigil", "hush", "spall", "crucible", "goobler", "lodestar", "corvid", "drydock"]
const DT := 1.0 / 60.0

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	for n in ANIMATED:
		_test_model(n)
	await _test_match()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _spawn(n: String) -> ChampionModel:
	var data: ChampionData = load("res://data/%s.tres" % n)
	var m := ChampionModel.create(data, Color(0.3, 0.55, 1.0))
	var holder := Node3D.new()
	add_child(holder)
	holder.add_child(m)
	return m


## Every joint's rotation and position, flattened, to compare poses.
func _pose_of(m: ChampionModel) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for j in [m.hips, m.torso, m.head, m.arm_l, m.arm_r, m.leg_l, m.leg_r, m]:
		if j == null:
			continue
		var n: Node3D = j
		for v in [n.rotation, n.position]:
			out.append(v.x)
			out.append(v.y)
			out.append(v.z)
	return out


static func _diff(a: PackedFloat32Array, b: PackedFloat32Array) -> float:
	var d := 0.0
	for i in mini(a.size(), b.size()):
		d += absf(a[i] - b[i])
	return d


## The pose `secs` into a cast of `key` ("" for no cast at all).
func _cast_pose(n: String, key: String, secs: float) -> PackedFloat32Array:
	var m := _spawn(n)
	for i in 20:
		m.update_state(DT, 0.0, 3.8, false, false)
	if key != "":
		m.cast_key = key
		m.on_cast("")
	for i in int(secs / DT):
		m.update_state(DT, 0.0, 3.8, false, false)
	var p := _pose_of(m)
	m.get_parent().queue_free()
	return p


func _test_model(n: String) -> void:
	print("\n== %s" % n)
	var m := _spawn(n)
	var anims: Dictionary = m.ability_anims
	var moves := {}
	for k in ["Q", "W", "E", "R"]:
		if anims.has(k):
			moves[str(anims[k]).get_slice(":", 0)] = true
	_check(anims.has("Q") and anims.has("W") and anims.has("E") and anims.has("R"), "%s has a move for Q, W, E and R (%s)" % [n, anims])
	_check(moves.size() == 4, "%s's four abilities use four different moves" % n)
	m.get_parent().queue_free()
	var idle := _cast_pose(n, "", 0.2)
	var poses := {}
	for k in ["Q", "W", "E", "R"]:
		# Two moments of the move, so a wind-up and a strike both count.
		var p := _cast_pose(n, k, 0.12)
		p.append_array(_cast_pose(n, k, 0.24))
		poses[k] = p
		var still := idle.duplicate()
		still.append_array(idle)
		_check(_diff(p, still) > 0.6, "%s's %s cast moves the body (%.2f from idle)" % [n, k, _diff(p, still)])
	var keys := ["Q", "W", "E", "R"]
	var closest := INF
	for i in keys.size():
		for j in range(i + 1, keys.size()):
			closest = minf(closest, _diff(poses[keys[i]], poses[keys[j]]))
	_check(closest > 0.6, "%s's four casts look different from each other (closest pair %.2f apart)" % [n, closest])

	# Death.
	m = _spawn(n)
	for i in 10:
		m.update_state(DT, 0.0, 3.8, false, false)
	var glow_before := m.mat_core.emission_energy_multiplier
	var head_before: float = m.head.global_position.y if m.head != null else 1.5
	m.on_death()
	for i in int(ChampionModel.DEATH_TIME / DT) + 5:
		m.update_state(DT, 0.0, 3.8, false, false)
	var head_after: float = m.head.global_position.y if m.head != null else 0.0
	_check(head_after < head_before * 0.6, "%s falls (%s): head %.2f m -> %.2f m" % [n, m.death_style, head_before, head_after])
	_check(m.mat_core.emission_energy_multiplier < glow_before * 0.5, "%s's glow fades as it dies" % n)
	m.on_cast("")
	_check(m.cast_pulse == 0.0, "%s can't start a cast pose while dead" % n)
	m.on_revive()
	m.update_state(DT, 0.0, 3.8, false, false)
	_check(m.rotation.length() < 0.001 and m.position.length() < 0.001 and is_equal_approx(m.mat_core.emission_energy_multiplier, glow_before) and not m.dying,
		"%s stands back up with its glow on revive" % n)
	m.get_parent().queue_free()


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _test_match() -> void:
	print("\n== In a match")
	var setup: MatchSetup = load("res://data/match_setup.tres")
	var old_blue := setup.blue_team.duplicate()
	var old_red := setup.red_team.duplicate()
	var vd: ChampionData = load("res://data/vigil.tres")
	setup.blue_team = [vd]
	setup.red_team = [load("res://data/corvid.tres")]
	Game.picked_champion = vd
	Game.picked_team_size = 1
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	setup.blue_team = old_blue
	setup.red_team = old_red
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	await _frames()
	var me = null
	var foe = null
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion:
			if u.team == Game.TEAM_BLUE:
				me = u
			else:
				foe = u
	_check(me != null and foe != null and me.model != null, "Voyagers spawned with models")
	if me == null or foe == null:
		return
	me.take_damage(me.max_hp * 10.0 + me.shield + 10000.0, foe, Unit.DMG_TRUE)
	await _frames(3)
	_check(not me.alive and me.visible and me.is_dying() and me.model.dying, "a dead Voyager stays drawn while it falls")
	var bars_hidden := true
	for c in me.get_children():
		if c != me.model and c is Node3D and c.visible:
			bars_hidden = false
	_check(bars_hidden, "its health bar, name and status looks hide while it falls")
	await get_tree().create_timer(ChampionModel.DEATH_TIME + 0.4).timeout
	_check(not me.visible and not me.is_dying(), "the body hides once the fall ends")
	me.respawn_left = 0.01
	await get_tree().create_timer(0.3).timeout
	_check(me.alive and me.visible and not me.model.dying and me.model.rotation.length() < 0.001, "on respawn it stands up straight")

	# Online: a puppet falls when the death message arrives.
	foe.puppet = true
	foe.alive = false
	Game.unit_died.emit(foe, me)
	await _frames(3)
	_check(foe.is_dying() and foe.model.dying, "a puppet plays its fall from the death message")
	foe.alive = true
	await _frames(3)
	_check(not foe.model.dying and foe.model.rotation.length() < 0.001, "a puppet that comes back alive stands up")
