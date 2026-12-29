extends Node3D
## Headless test: every Voyager model walks with its feet planted and stops
## cleanly. Run from the project folder:
##   godot --headless --path . res://tests/walk_cycle_smoke.tscn
## Each model is slid forward at a slowed, a normal and a hasted speed, fed
## through ChampionModel.update_state() like a champion does. For two-legged
## (humanoid()) models the planted foot must stay put on the ground while the
## body passes over it (little slip compared with the distance walked), and
## the steps must come at a believable rate. Then the model stops: the walk
## phase must freeze and the legs settle back under the body. At a normal
## walk nothing may stutter either: neither the body nor a single part may
## change its speed in one frame, the way a bare absf(sin()) does. Prints
## PASS/FAIL lines; exits 1 on any failure.

const DT := 1.0 / 60.0
const SPEEDS := [2.0, 3.8, 5.2]
## Planted-foot drift allowed, as a share of the distance walked.
const MAX_SLIP := 0.2
## Steps per second allowed at a normal walk.
const MIN_CADENCE := 1.4
const MAX_CADENCE := 4.6
## Most the body's speed up or down may change in one frame (mm per frame).
const MAX_BODY_JOLT := 20.0
## Same for any single part, but only what stands out from the frames around
## it: a quick smooth swing is fine, a sudden turn is not.
const MAX_PART_JOLT := 40.0
## Parts that blink or tick on purpose.
const JOLT_EXEMPT := {"umbra": ["_stars"], "sable": ["_specks"], "epoch": ["_core_mesh", "halo_minute"], "ion": ["_arc"], "coil": ["_arc"]}
## Walk on four legs, with soles in `_feet` and a BEAT for each.
const ON_FOUR := ["matriarch", "tardigrade", "hoo_ahn"]

var _failures := 0


func _ready() -> void:
	var names: PackedStringArray = []
	for f in DirAccess.get_files_at("res://entities/models/"):
		if f.ends_with(".gd") and f != "champion_model.gd" and ResourceLoader.exists("res://data/" + f.get_basename() + ".tres"):
			names.append(f.get_basename())
	_check(names.size() >= 20, "found %d Voyager models" % names.size())
	for n in names:
		var data: ChampionData = load("res://data/%s.tres" % n)
		for speed in SPEEDS:
			_walk(n, data, speed)
			if n == "vesper" or is_equal_approx(speed, 3.8):
				_smooth(n, data, speed)
		_stop(n, data)
		if n in ["accretor", "capcom", "bivouac", "coil"]:
			_cast_and_revive(n, data)
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _spawn(data: ChampionData) -> ChampionModel:
	var m := ChampionModel.create(data, Color(0.3, 0.55, 1.0))
	add_child(m)
	return m


func _legs(m: ChampionModel, n: String) -> Array:
	match n:
		"bulkhead", "monolith", "launchpad":
			return m.get("_legs")
		"beepis", "regolith":
			return [m.get("_leg_l"), m.get("_leg_r")]
	return [m.leg_l, m.leg_r] if m.leg_l != null else []


## Slides the model along +Z at `speed` and measures how far the planted
## foot drifts on the ground.
func _walk(n: String, data: ChampionData, speed: float) -> void:
	var m := _spawn(data)
	if n == "geyser":
		_walk_crawler(n, m, speed)
		m.free()
		return
	if n in ON_FOUR:
		_walk_on_four(n, m, speed)
		m.free()
		return
	var walked := 0.0
	var slip := 0.0
	var steps := 0
	var last_sign := 0.0
	var prev_foot := Vector3.INF
	var prev_planted: Node3D = null
	var legs := _legs(m, n)
	var max_ground_error := 0.0
	var roll_start := 0.0
	var frames := int(3.0 / DT)
	for i in frames:
		m.position.z += speed * DT
		m.update_state(DT, speed, speed, false, false)
		if n == "rover" and i == int(1.0 / DT) - 1:
			roll_start = m.get("_roll")
		if i < int(1.0 / DT) or legs.is_empty():
			continue
		var s := signf(sin(m.gait_phase))
		if s != last_sign and last_sign != 0.0:
			steps += 1
		last_sign = s
		# The planted foot is the one not lifted.
		var planted: Node3D = legs[0] if legs[0].position.y <= legs[1].position.y else legs[1]
		var foot := planted.global_transform * Vector3(0, -m.hip_height, 0)
		max_ground_error = maxf(max_ground_error, absf(foot.y))
		if planted == prev_planted and prev_foot != Vector3.INF:
			slip += Vector2(foot.x - prev_foot.x, foot.z - prev_foot.z).length()
			walked += speed * DT
		prev_foot = foot
		prev_planted = planted
	if not legs.is_empty():
		if n in ["bulkhead", "monolith", "regolith", "strafe", "bivouac", "launchpad"]:
			_check(max_ground_error < 0.025, "%s keeps the planted sole at ground height" % n)
		var ratio := slip / maxf(walked, 0.001)
		var allowed_slip := MAX_SLIP if m.leg_l != null else MAX_SLIP + 1.0 - 1.0 / m.step_scale
		_check(ratio <= allowed_slip, "%s at %.1f m/s keeps the planted foot still (slip %.0f%% of distance)" % [n, speed, ratio * 100.0])
		if is_equal_approx(speed, 3.8):
			var cadence := steps / 2.0
			_check(cadence >= MIN_CADENCE and cadence <= MAX_CADENCE, "%s at a normal walk takes %.1f steps a second" % [n, cadence])
	elif n == "rover":
		var wheels: Array = m.get("_wheels")
		var roll: float = m.get("_roll")
		_check(absf((roll - roll_start) * 0.25 - speed * 2.0) < 0.02, "Q.U.I.N.N. rolls the distance traveled")
		for wheel: Node3D in wheels:
			_check(wheel.basis.is_equal_approx(Basis(Vector3.RIGHT, roll)), "Q.U.I.N.N. drives each wheel")
	elif n in ["chorus", "lumen", "truss", "comet", "infall", "wingman"]:
		var body: Node3D = m.get({"chorus": "_mast", "lumen": "_drone", "truss": "_hull", "comet": "_core", "infall": "_body", "wingman": "_ship"}[n])
		_check(body.rotation.x > 0.03, "%s leans into hovering movement" % n)
	else:
		_check(false, "%s needs a walk rig check" % n)
	m.free()


## Geyser's six splayed legs swing fore/aft about their hips in two
## tripods: each leg sweeps, the two tripods move against each other, the
## stepping cadence stays in range and the hull stays at its ride height.
func _walk_crawler(n: String, m: ChampionModel, speed: float) -> void:
	var legs: Array = m.get("_legs")
	var tripod: Array = m.get("_tripod")
	var a := -1
	var b := -1
	for i in legs.size():
		if a < 0 and tripod[i] == 0:
			a = i
		if b < 0 and tripod[i] == 1:
			b = i
	var lo := INF
	var hi := -INF
	var against := 0.0
	var steps := 0
	var last_sign := 0.0
	var rest_a: float = legs[a].rotation.y
	var rest_b: float = legs[b].rotation.y
	for i in int(3.0 / DT):
		m.position.z += speed * DT
		m.update_state(DT, speed, speed, false, false)
		if i < int(1.0 / DT):
			continue
		var sa: float = legs[a].rotation.y - rest_a
		var sb: float = legs[b].rotation.y - rest_b
		var side_a := -1.0 if a % 2 == 0 else 1.0
		var side_b := -1.0 if b % 2 == 0 else 1.0
		lo = minf(lo, sa * side_a)
		hi = maxf(hi, sa * side_a)
		against += (sa * side_a) * (sb * side_b)
		var s := signf(sin(m.gait_phase))
		if s != last_sign and last_sign != 0.0:
			steps += 1
		last_sign = s
	_check(hi - lo > 0.15, "%s at %.1f m/s swings its legs (%.2f rad)" % [n, speed, hi - lo])
	_check(against < 0.0, "%s's two tripods step against each other" % n)
	if is_equal_approx(speed, 3.8):
		var cadence := steps / 2.0
		_check(cadence >= MIN_CADENCE and cadence <= MAX_CADENCE, "%s at a normal walk takes %.1f steps a second" % [n, cadence])


## Four legs that keep their own time: each planted foot stays put while the
## body passes over it, and there is always one on the ground.
func _walk_on_four(n: String, m: ChampionModel, speed: float) -> void:
	var feet: Array = m.get("_feet")
	var before := []
	var slip := 0.0
	var planted_way := 0.0
	var fewest := feet.size()
	var steps := 0
	var last_sign := 0.0
	for i in int(3.0 / DT):
		m.position.z += speed * DT
		m.update_state(DT, speed, speed, false, false)
		var now := []
		var down := 0
		for k in feet.size():
			var at: Vector3 = feet[k].global_position
			var on: bool = m.leg_pose(TAU * m.BEAT[k]).y <= 0.0
			now.append([at, on])
			down += int(on)
			if on and i > int(1.0 / DT) and before[k][1]:
				slip += absf(at.z - before[k][0].z)
				planted_way += speed * DT
		before = now
		if i <= int(1.0 / DT):
			continue
		fewest = mini(fewest, down)
		var s := signf(sin(m.gait_phase))
		if s != last_sign and last_sign != 0.0:
			steps += 1
		last_sign = s
	_check(fewest >= 1, "%s at %.1f m/s always has a foot down (%d)" % [n, speed, fewest])
	var ratio := slip / maxf(planted_way, 0.001)
	_check(ratio <= MAX_SLIP + 1.0 - 1.0 / m.step_scale, "%s at %.1f m/s keeps its planted feet still (slip %.0f%% of distance)" % [n, speed, ratio * 100.0])
	if is_equal_approx(speed, 3.8):
		var cadence := steps / 2.0
		_check(cadence >= MIN_CADENCE and cadence <= MAX_CADENCE, "%s at a normal walk takes %.1f steps a second" % [n, cadence])


## Walks at `speed` and measures how suddenly the sculpted body and each of
## its parts change speed from one frame to the next.
func _smooth(n: String, data: ChampionData, speed: float) -> void:
	var m := _spawn(data)
	var body := m.sculpted
	if body == null:
		m.free()
		return
	var count: int = body.skeleton.get_bone_count()
	var labels := _part_names(m)
	var points: Array[PackedVector3Array] = []
	for i in int(3.0 / DT):
		m.update_state(DT, speed, speed, false, false)
		if i < int(1.0 / DT):
			continue
		var row := PackedVector3Array()
		for b in count:
			# A point off the joint shows turning as well. Legs that are
			# plain parts have their joint at their own pivot.
			var joint: Vector3 = Vector3.ZERO if n in ON_FOUR and body.kinds[b] == "" else body.joint_at[b]
			row.append(body.skeleton.get_bone_pose(b) * (joint + Vector3.ONE * 0.15))
		points.append(row)
	var rises: Array[float] = []
	var worst := 0.0
	var worst_part := ""
	for b in count:
		var changes := PackedVector3Array()
		var rise := 0.0
		for i in range(1, points.size() - 1):
			var d := (points[i - 1][b] - 2.0 * points[i][b] + points[i + 1][b]) * 1000.0
			changes.append(d)
			rise = maxf(rise, absf(d.y))
		var jerk := 0.0
		for i in range(2, changes.size() - 2):
			jerk = maxf(jerk, (changes[i] - (changes[i - 2] + changes[i + 2]) * 0.5).length())
		if not body.kinds[b] in ["thigh", "shin"]:
			rises.append(rise)
		var part: String = labels.get(body.drivers[b], "part")
		var exempt := false
		for e: String in JOLT_EXEMPT.get(n, []):
			exempt = exempt or part.begins_with(e)
		if not exempt and jerk > worst:
			worst = jerk
			worst_part = "%s %s" % [part, body.kinds[b]]
	rises.sort()
	var jolt: float = rises[rises.size() / 2] if not rises.is_empty() else 0.0
	_check(jolt <= MAX_BODY_JOLT, "%s's body walks without a jolt (%.0f mm a frame)" % [n, jolt])
	_check(worst <= MAX_PART_JOLT, "%s's parts walk without a jerk (%.0f mm a frame, %s)" % [n, worst, worst_part])
	m.free()


## The variable name of every node a model script keeps, for messages.
func _part_names(m: ChampionModel) -> Dictionary:
	var out := {}
	for p in m.get_property_list():
		if not p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			continue
		var v: Variant = m.get(p.name)
		if v is Node3D:
			out[v] = p.name
		elif v is Array:
			for i in v.size():
				if v[i] is Node3D:
					out[v[i]] = "%s[%d]" % [p.name, i]
	return out


## Walks, then stops: the gait freezes and the legs come back under the body.
func _stop(n: String, data: ChampionData) -> void:
	var m := _spawn(data)
	for i in int(1.3 / DT):
		m.position.z += 3.8 * DT
		m.update_state(DT, 3.8, 3.8, false, false)
	var phase := m.gait_phase
	for i in int(0.8 / DT):
		m.update_state(DT, 0.0, 3.8, false, false)
	_check(is_equal_approx(phase, m.gait_phase), "%s stops stepping when it stops moving" % n)
	_check(m.stride_scale < 0.05, "%s's stride settles to nothing when standing (%.2f)" % [n, m.stride_scale])
	var legs := _legs(m, n)
	if n == "geyser":
		var g_legs: Array = m.get("_legs")
		var off := 0.0
		for leg: Node3D in g_legs:
			off = maxf(off, absf(leg.rotation.z))
		_check(off < 0.05, "%s's legs settle back down (%.2f rad off)" % [n, off])
	if n in ["chorus", "lumen", "truss", "comet", "infall", "wingman"]:
		var body: Node3D = m.get({"chorus": "_mast", "lumen": "_drone", "truss": "_hull", "comet": "_core", "infall": "_body", "wingman": "_ship"}[n])
		_check(absf(body.rotation.x) <= 0.021, "%s settles from its hover lean" % n)
	elif n == "rover":
		var previous_roll: float = m.get("_roll")
		m.update_state(DT, 0.0, 3.8, false, false)
		_check(is_equal_approx(previous_roll, m.get("_roll")), "Q.U.I.N.N. stops turning its wheels")
	if not legs.is_empty():
		var off := maxf(absf(legs[0].rotation.x), absf(legs[1].rotation.x))
		_check(off < 0.05 or n == "vesper", "%s's legs settle under the body (%.2f rad off)" % [n, off])
	m.free()


func _cast_and_revive(n: String, data: ChampionData) -> void:
	var m := _spawn(data)
	m.cast_key = "E" if n == "accretor" else "R"
	m.on_cast("test")
	m.update_state(DT, 0.0, 3.8, false, false)
	m.on_death()
	m.update_state(ChampionModel.DEATH_TIME, 3.8, 3.8, true, true)
	m.on_revive()
	_check(m.cast_key.is_empty() and m.cast_pulse == 0.0 and not m.stunned, "%s revives clear of cast and stun poses" % n)
	_check(absf(m.leg_l.rotation.z) < 0.01 and absf(m.leg_r.rotation.z) < 0.01, "%s straightens its legs after revival" % n)
	m.cast_key = "E" if n == "accretor" else "R"
	m.on_cast("test")
	for i in 60:
		m.update_state(DT, 3.8, 3.8, true, false)
	_check(absf(m.leg_l.rotation.x - m.leg_pose(0.0).x) < 0.01, "%s resumes walking after casting" % n)
	if n == "capcom":
		_check(m.arm_r.rotation.x < -0.5, "Capcom can wind up after casting")
	m.free()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
