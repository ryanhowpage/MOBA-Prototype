extends Node
## Headless test for the weight of movement (MoveWeight, MoveWeightPose). Run
## from the project folder:
##   godot --headless --path . res://tests/move_weight_smoke.tscn
## 1. Every Voyager starts, turns, doubles back, stops and aims past its legs:
##    the body shows it, no joint goes too far or jumps, boots stay near the
##    floor, and at the end it stands exactly as one that never had any. With
##    `-- skins` every skin that moves in its own way is checked too.
## 2. In a match: the unit itself walks, turns and fights exactly as with the
##    weight switched off; the body comes round in time, whatever leaves it
##    leaves the right way; stuns, dashes, recalls and deaths end it.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const DT := 1.0 / 60.0
## Most any joint may turn (radians) away from a body without weight, besides
## the aim, and the hips may move (m).
const MOST_TURN := 0.9
const MOST_MOVE := 0.25
## Most the boots may go under the floor or hover compared with the plain walk (m).
const MOST_LIFT := 0.08
## Most a joint's turn may change its speed in one frame (radians per frame).
const MOST_JOLT := 0.14

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	# The match replaces the current scene; keep running after that.
	reparent(get_tree().root)
	_test_bodies()
	await _test_match()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
	print("%s  %s" % ["PASS" if ok else "FAIL", what])


# ------------------------------------------------------------------ bodies

## [seconds, facing, speed, what happens at its start]
const PATH := [
	[0.2, 0.0, 0.0, ""], [0.7, 0.0, 3.8, ""], [0.5, PI * 0.5, 3.8, ""], [0.5, -PI * 0.5, 3.8, ""],
	[0.4, -PI * 0.5, 0.0, ""], [0.5, 0.0, 5.0, "attack"], [0.5, PI * 0.9, 3.8, ""], [0.6, PI * 0.9, 3.8, "aim"],
	[0.5, PI * 0.9, 2.0, ""], [1.6, PI * 0.9, 0.0, ""],
]


func _test_bodies() -> void:
	print("== Every Voyager")
	var bad := {"plain": {}, "wild": {}, "jolt": {}, "boots": {}, "left": {}}
	var count := 0
	var looks: Array = []
	for f in DirAccess.get_files_at("res://entities/models/"):
		if f.ends_with(".gd") and ResourceLoader.exists("res://data/%s.tres" % f.get_basename()):
			looks.append([f.get_basename(), ""])
	if "skins" in OS.get_cmdline_user_args():
		for f in DirAccess.get_files_at(ChampionModel.SKIN_DIR):
			var skin := f.get_basename()
			if f.ends_with(".gd") and VoyagerSkins.every().has(skin):
				looks.append([VoyagerSkins.every()[skin]["voyager"], skin])
	for look in looks:
		var id: String = look[1] if look[1] != "" else look[0]
		var m := _spawn(look[0], look[1])
		var calm := _spawn(look[0], look[1])
		if m == null:
			continue
		count += 1
		m.weight = MoveWeight.new()
		var at := Vector3.ZERO
		var lean := 0.0
		var aimed := 0.0
		var was := {}
		var speed_was := {}
		for leg in PATH:
			var yaw: float = leg[1]
			match leg[3]:
				"attack":
					m.on_attack()
					calm.on_attack()
				"aim":
					# The aim alone: a cast pose of its own would hide it.
					m.weight.attacked()
					m.weight._aim_yaw = 0.0
			for i in roundi(leg[0] / DT):
				at += Vector3(sin(yaw), 0, cos(yaw)) * float(leg[2]) * DT
				m.weight.step(at, yaw, m, DT, true)
				m.update_state(DT, leg[2], 3.8, false, false)
				calm.update_state(DT, leg[2], 3.8, false, false)
				lean = maxf(lean, m.weight.push.length())
				aimed = maxf(aimed, absf(m.weight.aim))
				var allowed := MOST_TURN + absf(m.weight.aim)
				for n in _joints(m):
					var a: Transform3D = m.get(n).transform.orthonormalized()
					var b: Transform3D = calm.get(n).transform.orthonormalized()
					var off := (a.basis * b.basis.inverse()).get_euler()
					var turn := a.basis.get_rotation_quaternion().angle_to(b.basis.get_rotation_quaternion())
					if turn > allowed or a.origin.distance_to(b.origin) > MOST_MOVE:
						bad.wild[id] = "%s %.2f %.2f" % [n, turn, a.origin.distance_to(b.origin)]
					# Only what the weight adds may not jump.
					if was.has(n):
						var v: Vector3 = off - was[n]
						if m.weight.aim != 0.0:
							v.y = 0.0  # holding still on a target while the body comes round
						if speed_was.has(n) and (v - speed_was[n]).length() > MOST_JOLT:
							bad.jolt[id] = "%s %.2f" % [n, (v - speed_was[n]).length()]
						speed_was[n] = v
					was[n] = off
				if m.leg_l != null:
					for n in ["leg_l", "leg_r"]:
						var foot := (BlendedBody.model_xform(m, m.get(n)) * Vector3(0, -m.hip_height, 0)).y
						var usual := (BlendedBody.model_xform(calm, calm.get(n)) * Vector3(0, -calm.hip_height, 0)).y
						if absf(foot - usual) > MOST_LIFT:
							bad.boots[id] = "%.2f" % (foot - usual)
		if lean < 0.4 or aimed < 1.0:
			bad.plain[id] = "%.2f %.2f" % [lean, aimed]
		for n in _joints(m):
			if not m.get(n).transform.is_equal_approx(calm.get(n).transform):
				bad.left[id] = n
		if not m.transform.is_equal_approx(calm.transform) or m.weight.active():
			bad.left[id] = "root"
		m.get_parent().free()
		calm.get_parent().free()
	_check(count >= 78, "%d looks checked" % count)
	_check(bad.plain.is_empty(), "every one feels the start and the turns, and aims past its legs %s" % bad.plain)
	_check(bad.wild.is_empty(), "no joint goes too far %s" % bad.wild)
	_check(bad.jolt.is_empty(), "nothing jumps %s" % bad.jolt)
	_check(bad.boots.is_empty(), "boots stay as near the floor as in the plain walk %s" % bad.boots)
	_check(bad.left.is_empty(), "each ends where it would have stood %s" % bad.left)


func _spawn(id: String, skin := "") -> ChampionModel:
	var m := ChampionModel.create(load("res://data/%s.tres" % id), Color(0.3, 0.55, 1.0), skin)
	if m == null:
		return null
	var holder := Node3D.new()
	add_child(holder)
	holder.add_child(m)
	return m


func _joints(m: ChampionModel) -> Array:
	return ["hips", "torso", "head", "leg_l", "leg_r", "motion_body"].filter(func(n: String) -> bool: return m.get(n) != null)


# ------------------------------------------------------------------- match

func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _test_match() -> void:
	print("\n== In a match")
	var setup: MatchSetup = load("res://data/match_setup.tres")
	var old_blue := setup.blue_team.duplicate()
	var old_red := setup.red_team.duplicate()
	var vd: ChampionData = load("res://data/vela.tres")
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
	var me: Champion = null
	var foe: Champion = null
	for u in Game.units:
		if is_instance_valid(u) and u is Champion:
			if u.team == Game.TEAM_BLUE:
				me = u
			else:
				foe = u
	_check(me != null and foe != null and me.model != null, "Voyagers spawned with models")
	if me == null or foe == null or me.model == null:
		return
	# Stepped by hand from here on.
	for u in Game.units:
		if is_instance_valid(u):
			u.set_process(false)
	while me.level < 18:
		me.gain_xp(me.xp_to_next())
	me.skill_points = 20
	for k in me.ability_order:
		while me.order_level_ability(k):
			pass
	foe.visible = true
	foe.max_hp = 90000.0
	foe.hp = foe.max_hp
	var home := me.global_position
	foe.global_position = home + Vector3(0, 0, 5)
	await _frames(10)  # until it is seen; nothing looks again after that

	MoveWeight.enabled = false
	var plain := _orders(me, foe, home)
	MoveWeight.enabled = true
	var heavy := _orders(me, foe, home)
	_check(plain.any(func(s: Array) -> bool: return s[4]) and plain.back()[5] > 0.0, "it attacked and cast on its rounds")
	_check(plain == heavy, "it walks, turns, attacks and casts exactly as without the weight (%d steps)" % plain.size())

	var w := me.model.weight
	_fresh(me, home)
	me.move_target = home + Vector3(0, 0, 20)
	_run(me, 30)
	_check(w.lag == 0.0 and w.start_t < 0.6 and absf(w.push.x) < 0.01, "running straight on, nothing trails")
	me.move_target = me.global_position + Vector3(12, 0, 0)
	_run(me, 1)
	_check(me.rotation.y > 0.8 and w.lag < -0.6 * me.rotation.y, "the unit turns at once, its body follows (%.2f of %.2f)" % [w.lag, me.rotation.y])
	_check(w.push.length() > 0.2, "and it leans")
	_run(me, 12)
	_check(absf(w.lag) < 0.15, "the body is round within 0.2 s (%.2f)" % w.lag)

	# Casting to the side on the run.
	_run(me, 40)
	_ready_again(me)
	me.mana = me.max_mana
	foe.global_position = me.global_position + Vector3(0, 0, 6)
	_check(me.cast("Q", foe.global_position), "it casts on the run")
	_run(me, 6)
	_check(w.aim < -1.0 and w.legs > 0.9 and me.model.stride_scale > 0.9, "the upper body turns to the cast, the legs run on (%.2f)" % w.aim)
	_run(me, 50)
	_check(w.aim == 0.0 and w.legs == 0.0, "and comes back after it")

	# Attack, then away from the target.
	_fresh(me, home)
	foe.global_position = home + Vector3(0, 0, 5)
	me.move_target = home + Vector3(8, 0, 0)
	_run(me, 20)
	me.attack_target = foe
	var released := false
	var late := 0.0
	for i in 200:
		_run(me, 1)
		if me.model.attack_kick >= 0.85:
			released = true
			late = absf(w.lag)
			break
	_check(released and late == 0.0, "the body faces its target when the attack leaves (%.2f)" % late)
	me.attack_target = null
	me.move_target = home + Vector3(8, 0, -8)
	_run(me, 7)
	var toward := wrapf(me.rotation.y + w.lag + w.aim, -PI, PI)
	_check(absf(toward) < 0.9, "running off, the upper body is still on it (%.2f)" % toward)
	_run(me, 40)
	_check(w.aim == 0.0 and w.lag == 0.0, "and lets go")

	# A copy made on the run mustn't push off where its Voyager runs on.
	_fresh(me, home)
	me.move_target = home + Vector3(0, 0, 20)
	_run(me, 30)
	var copy := Decoy.spawn(me, me.team, 5.0, Vector3(1.4, 0, 0), true)
	copy.set_process(false)
	var apart := 0.0
	for i in 50:
		_run(me, 1)
		copy._process(DT)
		apart = maxf(apart, copy.model.weight.push.distance_to(w.push) + absf(copy.model.weight.lag - w.lag))
	_check(apart < 0.03 and copy.model.move_blend > 0.9, "a copy made on the run shows no push-off of its own (%.2f)" % apart)
	copy.die(null)
	_fresh(me, home)
	var image := Afterimage.spawn(me, 2.0)
	image.set_process(false)
	image.run_off(Vector3(0, 0, 1), me.current_move_speed(), 2.0, 0.4)
	me.move_target = home + Vector3(0, 0, 20)
	apart = 0.0
	var most := 0.0
	for i in 30:
		_run(me, 1)
		image._process(DT)
		if i > 1:
			apart = maxf(apart, image.model.weight.push.distance_to(w.push))
		most = maxf(most, image.model.weight.push.length())
	_check(most > 0.2 and apart < 0.15, "an afterimage sets off with the same weight (%.2f of %.2f)" % [apart, most])
	image.die(null)

	# What else has the body comes first.
	_fresh(me, home)
	me.move_target = home + Vector3(0, 0, 20)
	_run(me, 30)
	me.move_target = me.global_position + Vector3(-12, 0, 0)
	_run(me, 1)
	me.stun_time = 1.0
	_run(me, 4)
	_check(w.lag == 0.0 and w.push.length() < 0.2, "a stun brings the body round and stops the lean")
	_fresh(me, home)
	me.global_position = home + Vector3(0, 0, 9)
	_run(me, 1)
	_check(w.push == Vector2.ZERO and w.lag == 0.0, "a jump to another place shows nothing")
	_fresh(me, home)
	me.move_target = home + Vector3(0, 0, 20)
	_run(me, 30)
	me.visible = false
	_run(me, 1)
	_check(not w.active(), "nor does anything in the fog")
	me.visible = true
	_run(me, 20)
	me.move_target = me.global_position + Vector3(-12, 0, 0)
	_run(me, 2)
	me.model.on_death()
	_check(me.model.rotation.y == 0.0 and me.model.ahead == 0.0 and not w.active(), "a death starts from the unit's own facing")
	me.model.on_revive()


func _fresh(u: Champion, at: Vector3) -> void:
	u.stun_time = 0.0
	u.move_target = null
	u.attack_target = null
	u._attack_cooldown = 0.0
	u._windup_left = -1.0
	u.hp = u.max_hp
	u.mana = u.max_mana
	_ready_again(u)
	u.global_position = at
	u.rotation.y = 0.0
	u.model.cast_pulse = 0.0
	u.model.attack_kick = 0.0
	if u.model.weight != null:
		u.model.weight.clear()
	u.reset_model_motion()
	_run(u, 30)


func _ready_again(u: Champion) -> void:
	for k in u.cooldowns:
		u.cooldowns[k] = 0.0


func _run(u: Champion, n: int) -> void:
	for i in n:
		u._process(DT)


## The same orders every time; gives back everything the unit did.
func _orders(u: Champion, foe: Champion, home: Vector3) -> Array:
	_fresh(u, home)
	foe.hp = foe.max_hp
	var out := []
	for i in 300:
		match i:
			0: u.move_target = home + Vector3(0, 0, 9)
			40: u.move_target = home + Vector3(-9, 0, 2)
			70: u.move_target = home + Vector3(9, 0, 0)
			90: u.attack_target = foe
			200:
				u.attack_target = null
				u.move_target = home + Vector3(-9, 0, -3)
			215: u.cast("Q", foe.global_position)
			260: u.move_target = null
		u._process(DT)
		out.append([u.global_position, u.rotation.y, u._windup_left, u._attack_cooldown, u.is_winding_up(), u.cooldowns.Q])
	return out
