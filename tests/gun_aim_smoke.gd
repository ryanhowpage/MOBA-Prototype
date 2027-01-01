extends Node
## Headless test: every gun in GunAim.ROWS points along the shot (within
## LIMIT degrees of straight ahead) from the end of the wind-up, or the
## cast's firing moment, until the shot has left. Also checks that the kick
## still plays afterward, that a gun held in both hands stays in them, and
## that nothing GunAim turns is left over in the next frame's pose, after a
## respawn or through a stun, and that no arm or chest jumps in one frame.
##   godot --headless --path . res://tests/gun_aim_smoke.tscn [-- names=vela,photon]
## Prints PASS/FAIL lines; exits 1 on any failure.
const LIMIT := 5.0
const DT := 1.0 / 60.0
## Farthest (m) the other hand may be from its grip on a two-handed gun.
const SLIP := 0.04
## Most (degrees) GunAim may add to how far a joint turns in one frame. A
## full turn of the body (Payload E, Tachyon R) comes near it; a whip passes it.
const JUMP := 70.0


## Stands in for the champion above a model.
class Unit3:
	extends Node3D
	var loop_time := 0.0


var _failures := 0


func _ready() -> void:
	_freed_part()
	var ids: Array = GunAim.ROWS.keys()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("names="):
			ids = Array(a.substr(6).split(","))
	for id in ids:
		var m := ChampionModel.create(load("res://data/%s.tres" % id), Color(0.3, 0.55, 1.0))
		add_child(m)
		_check(m.gun_aim != null, "%s has its gun aim" % id)
		# A form that puts the gun away (Gemini's Near) has no aim to check.
		if GunAim.ROWS[id].has("when"):
			m.set(GunAim.ROWS[id].when, true)
		if m.gun_aim != null:
			_run(m, id)
			_down(m, id)
			_jumps(m, id)
			_twins(m, id)
		m.free()
	if "strafe" in ids:
		_hot_mags()
	print("DONE: %d failures" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _freed_part() -> void:
	var aim := GunAim.new()
	aim._model = ChampionModel.new()
	var removed := Node3D.new()
	var kept := Node3D.new()
	aim._keep(removed)
	aim._keep(kept)
	kept.position = Vector3.UP
	removed.free()
	aim.undo()
	_check(kept.position == Vector3.ZERO and aim._turned.is_empty(), "undo restores surviving parts after a part is freed")
	kept.free()
	aim._model.free()


func _hot_mags() -> void:
	Game.reset()
	var arena := Node3D.new()
	add_child(arena)
	Game.world = arena
	for degrees in [0, 45, 90, 135, 180, -135]:
		var c := Champion.new()
		c.apply_data(load("res://data/strafe.tres"), Game.TEAM_BLUE)
		arena.add_child(c)
		var enemy := Champion.new()
		enemy.apply_data(load("res://data/keel.tres"), Game.TEAM_RED)
		arena.add_child(enemy)
		enemy.max_hp = 1e6
		enemy.hp = enemy.max_hp
		for key in c.ability_order:
			c.ranks[key] = 4
			c._refresh_ability(key)
		c.mana = 300
		var way := Vector3.BACK.rotated(Vector3.UP, deg_to_rad(degrees))
		_check(c.cast("W", c.position), "Hot Mags activates")
		var seen := {}
		var worst := 0.0
		var recovery := 0.0
		var previous := {}
		var age := 99
		for frame in 180:
			Game.match_time += DT
			if frame == 95:
				_check(c.cast("Q", c.position + Vector3.BACK * 2.0), "Slide Step activates")
				c._tick_dash(1.0)
			enemy.position = c.position + way * 3.0
			c.order_move(c.position + Vector3.BACK * 3.0)
			c._simulate(DT)
			var aim := c.model.gun_aim
			if aim._since == 0.0:
				age = 0
				seen[c.strafe_gun] = true
			c._update_model(DT)
			var shown := _facings(c.model)
			if age > 0 and age < 18:
				for joint in shown:
					var facing: Quaternion = shown[joint]
					recovery = maxf(recovery, rad_to_deg(facing.angle_to(previous[joint])))
			previous = shown
			if age < 3:
				for i in 2:
					if aim._fires(i, false):
						var barrel := c.model.global_basis * (aim.drawn(i).basis * Vector3.DOWN)
						worst = maxf(worst, rad_to_deg(barrel.angle_to(way)))
				worst = maxf(worst, rad_to_deg(c.global_basis.z.angle_to(Vector3.BACK)))
			age += 1
		_check(recovery <= JUMP, "Hot Mags recovery at %d degrees: %.2f degrees per frame" % [degrees, recovery])
		_check(seen.has_all(["L", "R", "both"]) and worst <= LIMIT,
			"Hot Mags at %d degrees: %s, worst %.2f degrees" % [degrees, seen.keys(), worst])
		for child in arena.get_children():
			child.free()
	# Decode the same event for the shooter and a spectator. The target
	# despawns before the next pose, leaving only the release direction.
	var world := ClientWorld.new()
	for own in [true, false]:
		var puppet := NetChampion.new()
		puppet.apply_data(load("res://data/strafe.tres"), Game.TEAM_BLUE)
		arena.add_child(puppet)
		var target := Node3D.new()
		arena.add_child(target)
		target.position = Vector3.FORWARD * 3.0
		world.player = puppet if own else null
		world._units[1] = puppet
		world._units[2] = target
		world._on_effects([{"k":"ev", "e":"attack", "u":1, "t":2, "gun":"both", "team":0}])
		target.free()
		var m := puppet.model
		m.update_state(DT, 4.0, 4.0, false, false)
		for i in 2:
			_check(rad_to_deg((m.gun_aim.drawn(i).basis * Vector3.DOWN).angle_to(Vector3.FORWARD)) <= LIMIT,
				"Hot Mags event aims gun %d after despawn (own %s)" % [i, own])
		m.update_state(DT, 0.0, 4.0, false, true)
		_check(m.gun_aim.shot_direction == Vector3.ZERO, "Stun clears Hot Mags aim")
		m.update_state(DT, 4.0, 4.0, false, false)
		m.on_attack()
		m.gun_aim.moving_shot(Vector3.LEFT)
		m.on_death()
		m.update_state(DT, 0.0, 4.0, false, false)
		_check(m.gun_aim.shot_direction == Vector3.ZERO, "Death clears Hot Mags aim")
		m.on_revive()
		_check(m.gun_aim.shot_direction == Vector3.ZERO, "Revive keeps Hot Mags aim clear")
		puppet.free()
	world.free()
	arena.free()


func _run(m: ChampionModel, id: String) -> void:
	var row: Dictionary = GunAim.ROWS[id]
	_step(m, 40)
	if row.has("stance"):
		_grip(m, id, row, "standing")
		_step(m, 30, 3.8)
		_grip(m, id, row, "walking")
		_step(m, 40)
	if row.get("attack", true):
		# Twin guns take turns, so shoot twice.
		for shot in 2:
			for i in 12:
				m.update_state(DT, 0.0, 3.8, true, false)
			var off := _off(m, true)
			m.on_attack()
			for i in 3:
				_step(m, 1)
				off = maxf(off, _off(m, false))
			_check(off <= LIMIT, "%s attack %d points along the shot (%.1f degrees off)" % [id, shot + 1, off])
			_step(m, 60)
	for key in row.casts:
		var times: Array = row.casts[key]
		m.cast_key = key
		m.on_cast(_kind(id, key))
		var t := 0.0
		var off := 0.0
		while t < times[1] - DT:
			_step(m, 1)
			t += DT
			if t >= times[0] + DT:
				off = maxf(off, _off_all(m))
		_check(off <= LIMIT, "%s %s points along the shot (%.1f degrees off)" % [id, key, off])
		if row.has("stance"):
			_grip(m, id, row, "casting " + key)
		_step(m, 120)
	# Undone at the start of every frame: posing over and over must not creep.
	var a: Dictionary = {}
	m.gun_aim.undo()
	for n: Node3D in [m.torso, m.arm_l, m.arm_r]:
		if n != null:
			a[n] = n.transform
	_step(m, 1)
	m.gun_aim.undo()
	for n: Node3D in a:
		_check(n.transform.origin.distance_to(a[n].origin) < 0.02 and n.transform.basis.get_rotation_quaternion().angle_to(a[n].basis.get_rotation_quaternion()) < 0.1,
			"%s %s goes back to its pose" % [id, n.name])


## A death in the middle of a wind-up leaves nothing for the respawn, and a stun
## lets go of the aim.
func _down(m: ChampionModel, id: String) -> void:
	for i in 12:
		m.update_state(DT, 0.0, 3.8, true, false)
	m.on_death()
	_step(m, 90)
	m.on_revive()
	_step(m, 1)
	_check(is_zero_approx(_aimed(m)), "%s respawns without aiming" % id)
	_step(m, 40)
	for i in 12:
		m.update_state(DT, 0.0, 3.8, true, false)
	# Back up at once, with no frame in between.
	m.on_death()
	m.on_revive()
	_check(is_zero_approx(_aimed(m)), "%s gets up at once without aiming" % id)
	_step(m, 60)
	for i in 12:
		m.update_state(DT, 0.0, 3.8, true, false)
	for i in 8:
		m.update_state(DT, 0.0, 3.8, false, true)
	_check(is_zero_approx(m.gun_aim._awake), "%s lets go of the aim when stunned" % id)
	_step(m, 60)


## Winds up in the middle of every ability, and casts every ability from rest:
## no joint may turn much farther in a frame than its pose does on its own.
func _jumps(m: ChampionModel, id: String) -> void:
	var worst := 0.0
	var where := ""
	for key in ["", "Q", "W", "E", "R"]:
		for begin in [0, 6, 12, 18, 24, 30, 36]:
			_step(m, 70)
			var seen := {}
			m.cast_key = key
			if key != "":
				m.on_cast(_kind(id, key))
			for i in 60:
				m.update_state(DT, 0.0, 3.8, i >= begin and i < begin + 14, false)
				if i == begin + 14:
					m.on_attack()
				# As drawn, then the pose alone.
				var shown_at := _facings(m)
				var turned := {}
				for n: Node3D in m.gun_aim._turned:
					turned[n] = n.transform
					n.transform = m.gun_aim._turned[n]
				var pose_at := _facings(m)
				for n: Node3D in turned:
					n.transform = turned[n]
				for n: Node3D in shown_at:
					var pose: Quaternion = pose_at[n]
					var shown: Quaternion = shown_at[n]
					if seen.has(n):
						var extra := rad_to_deg(shown.angle_to(seen[n][1]) - pose.angle_to(seen[n][0]))
						if extra > worst:
							worst = extra
							where = "%s, wind-up at %d, frame %d, %s" % [key, begin, i, _joint_name(m, n)]
					seen[n] = [pose, shown]
	_check(worst <= JUMP, "%s never jumps while it aims (%.0f degrees in a frame: %s)" % [id, worst, where])


## Both guns come up when the next attack fires both.
func _twins(m: ChampionModel, id: String) -> void:
	if not id in ["strafe", "tachyon"]:
		return
	_step(m, 60)
	var unit := Unit3.new()
	add_child(unit)
	if id == "strafe":
		m._twin = 5.0
	else:
		remove_child(m)
		unit.add_child(m)
		unit.loop_time = 5.0
	for i in 12:
		m.update_state(DT, 0.0, 3.8, true, false)
	_check(_off_all(m) <= LIMIT, "%s brings both guns up for a double shot (%.1f degrees off)" % [id, _off_all(m)])
	if id == "tachyon":
		unit.remove_child(m)
		add_child(m)
	unit.free()


func _joints(m: ChampionModel) -> Array:
	var out := []
	for n in [m.torso, m.head, m.arm_l, m.arm_r] + m.gun_aim._guns:
		if n != null and not n in out:
			out.append(n)
	return out


## Which way every joint faces, in model space.
func _facings(m: ChampionModel) -> Dictionary:
	var out := {}
	for n: Node3D in _joints(m):
		out[n] = BlendedBody.model_xform(m, n).basis.get_rotation_quaternion()
	return out


func _joint_name(m: ChampionModel, n: Node3D) -> String:
	for k in ["torso", "head", "arm_l", "arm_r"]:
		if m.get(k) == n:
			return k
	return "gun"


func _aimed(m: ChampionModel) -> float:
	var most := 0.0
	for i in m.gun_aim._guns.size():
		most = maxf(most, m.gun_aim._weight(i))
	return most


func _kind(id: String, key: String) -> String:
	for ab in load("res://data/%s.tres" % id).abilities:
		if ab != null and ab.key == key:
			return ab.kind
	return ""


func _step(m: ChampionModel, frames: int, speed := 0.0) -> void:
	for i in frames:
		m.update_state(DT, speed, 3.8, false, false)


## Degrees off straight ahead of the worst gun that fires the basic attack.
func _off(m: ChampionModel, next: bool) -> float:
	var worst := 0.0
	for i in m.gun_aim._guns.size():
		if m.gun_aim._fires(i, next):
			worst = maxf(worst, _angle(m, i))
	return worst


func _off_all(m: ChampionModel) -> float:
	var worst := 0.0
	for i in m.gun_aim._guns.size():
		worst = maxf(worst, _angle(m, i))
	return worst


func _angle(m: ChampionModel, i: int) -> float:
	var barrel: Vector3 = GunAim.ROWS[m.voyager_id].guns[i].barrel
	return rad_to_deg((m.gun_aim.drawn(i).basis * barrel).angle_to(Vector3(0, 0, 1)))


func _grip(m: ChampionModel, id: String, row: Dictionary, when: String) -> void:
	var other: Node3D = m.get(row.guns[0].other)
	var hand: Node3D = m.hand_l if other == m.arm_l else m.hand_r
	var at := m.sculpted.drawn(hand) if m.sculpted != null else BlendedBody.model_xform(m, hand)
	var gap := at.origin.distance_to(m.gun_aim.drawn(0) * (row.stance.grip as Vector3))
	_check(gap <= SLIP, "%s holds the gun in both hands %s (%.3f m off)" % [id, when, gap])


func _check(ok: bool, what: String) -> void:
	print("PASS: " if ok else "FAIL: ", what)
	if not ok:
		_failures += 1
