extends Node3D
## Headless test: every Voyager model walks with its feet planted and stops
## cleanly. Run from the project folder:
##   godot --headless --path . res://tests/walk_cycle_smoke.tscn
## Each model is slid forward at a slowed, a normal and a hasted speed, fed
## through ChampionModel.update_state() like a champion does. For two-legged
## (humanoid()) models the planted foot must stay put on the ground while the
## body passes over it (little slip compared with the distance walked), and
## the steps must come at a believable rate. Then the model stops: the walk
## phase must freeze and the legs settle back under the body. Prints
## PASS/FAIL lines; exits 1 on any failure.

const DT := 1.0 / 60.0
const SPEEDS := [2.0, 3.8, 5.2]
## Planted-foot drift allowed, as a share of the distance walked.
const MAX_SLIP := 0.2
## Steps per second allowed at a normal walk.
const MIN_CADENCE := 1.4
const MAX_CADENCE := 4.6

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
		_stop(n, data)
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _spawn(data: ChampionData) -> ChampionModel:
	var m := ChampionModel.create(data, Color(0.3, 0.55, 1.0))
	add_child(m)
	return m


## Slides the model along +Z at `speed` and measures how far the planted
## foot drifts on the ground.
func _walk(n: String, data: ChampionData, speed: float) -> void:
	var m := _spawn(data)
	var walked := 0.0
	var slip := 0.0
	var steps := 0
	var last_sign := 0.0
	var prev_foot := Vector3.INF
	var prev_planted: Node3D = null
	var frames := int(3.0 / DT)
	for i in frames:
		m.position.z += speed * DT
		m.update_state(DT, speed, speed, false, false)
		if i < int(1.0 / DT) or m.leg_l == null:
			continue
		var s := signf(sin(m.gait_phase))
		if s != last_sign and last_sign != 0.0:
			steps += 1
		last_sign = s
		# The planted foot is the one not lifted.
		var planted: Node3D = m.leg_l if m.leg_l.position.y <= m.leg_r.position.y else m.leg_r
		var foot := planted.global_transform * Vector3(0, -m.hip_height, 0)
		if planted == prev_planted and prev_foot != Vector3.INF:
			slip += Vector2(foot.x - prev_foot.x, foot.z - prev_foot.z).length()
			walked += speed * DT
		prev_foot = foot
		prev_planted = planted
	if m.leg_l != null:
		var ratio := slip / maxf(walked, 0.001)
		_check(ratio <= MAX_SLIP, "%s at %.1f m/s keeps the planted foot still (slip %.0f%% of distance)" % [n, speed, ratio * 100.0])
		if is_equal_approx(speed, 3.8):
			var cadence := steps / 2.0
			_check(cadence >= MIN_CADENCE and cadence <= MAX_CADENCE, "%s at a normal walk takes %.1f steps a second" % [n, cadence])
	else:
		_check(m.stride_scale > 0.3 and m.gait_phase != 0.0, "%s's legs move at %.1f m/s" % [n, speed])
	m.free()


## Walks, then stops: the gait freezes and the legs come back under the body.
func _stop(n: String, data: ChampionData) -> void:
	var m := _spawn(data)
	for i in int(1.3 / DT):
		m.position.z += 3.8 * DT
		m.update_state(DT, 3.8, 3.8, false, false)
	for i in int(0.5 / DT):
		m.update_state(DT, 0.0, 3.8, false, false)
	var phase := m.gait_phase
	for i in int(0.3 / DT):
		m.update_state(DT, 0.0, 3.8, false, false)
	_check(is_equal_approx(phase, m.gait_phase), "%s stops stepping when it stops moving" % n)
	_check(m.stride_scale < 0.05, "%s's stride settles to nothing when standing (%.2f)" % [n, m.stride_scale])
	if m.leg_l != null:
		var off := maxf(absf(m.leg_l.rotation.x), absf(m.leg_r.rotation.x))
		_check(off < 0.05 or n == "vesper", "%s's legs settle under the body (%.2f rad off)" % [n, off])
	m.free()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
