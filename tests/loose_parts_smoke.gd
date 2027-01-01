extends Node
## Headless test for swinging capes, straps, cables and antennas (LooseParts).
## Run from the project folder:
##   godot --headless --path . res://tests/loose_parts_smoke.tscn
## Every Voyager runs, turns and stops: its loose parts swing, never past their
## limits, settle again, and leave the rest of the body exactly as it was. With
## `-- skins` every skin and form is checked too.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const DT := 1.0 / 60.0

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	_test_looks()
	_test_rules()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
	print("%s  %s" % ["PASS" if ok else "FAIL", what])


func _spawn(id: String, skin := "", form := 1) -> ChampionModel:
	var m := ChampionModel.create(load("res://data/%s.tres" % id), Color(0.3, 0.55, 1.0), skin)
	add_child(m)
	if form > 1:
		m.set_form(form)
	return m


## Moves `m` on for one frame at `speed` toward `yaw`.
func _go(m: ChampionModel, yaw: float, speed: float) -> void:
	m.rotation.y = yaw
	m.global_position += Vector3(sin(yaw), 0, cos(yaw)) * speed * DT
	m.update_state(DT, speed, 3.8, false, false)


## How far the swing turned a part. Some are squashed, so their own turn can't
## be read off: what was added to it can.
func _turn(a: Transform3D, b: Transform3D) -> float:
	return (a.basis.inverse() * b.basis).get_rotation_quaternion().get_angle()


func _test_looks() -> void:
	print("== Every Voyager")
	var rows: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LooseParts.ROWS))
	var looks: Array = []
	for f in DirAccess.get_files_at(ChampionModel.MODEL_DIR):
		if f.ends_with(".gd") and ResourceLoader.exists("res://data/%s.tres" % f.get_basename()):
			looks.append([f.get_basename(), "", 1])
	if "skins" in OS.get_cmdline_user_args():
		for s in VoyagerSkins.every():
			var kit := SkinKit.of(s)
			for form in range(1, (kit.forms if kit != null else 1) + 1):
				looks.append([VoyagerSkins.every()[s]["voyager"], s, form])
	var bad := {"list": {}, "still": {}, "far": {}, "left": {}, "body": {}}
	var swinging := 0
	for look in looks:
		var called := VoyagerSkins.mesh_of(look[0], look[1], look[2])
		var m := _spawn(look[0], look[1], look[2])
		var calm := _spawn(look[0], look[1], look[2])
		calm.loose = null
		# The short ones swing in menus only.
		m.close_view = true
		var listed: int = rows.get(called, []).size()
		if (m.loose._parts.size() if m.loose != null else 0) != listed:
			bad.list[called] = listed
		if m.loose != null:
			swinging += 1
			var most := 0.0
			var loose: Array = m.loose._parts.map(func(p) -> Node3D: return p.node)
			var mine := _joints(m)
			var theirs := _joints(calm)
			for i in 200:
				var yaw := 0.0 if i < 50 else 2.2
				var speed := 3.8 if i > 5 and i < 90 else 0.0
				_go(m, yaw, speed)
				_go(calm, yaw, speed)
				for p in m.loose._parts:
					if p.worn:
						var by := _turn(p.base, p.written)
						most = maxf(most, by)
						if by > LooseParts.KINDS[p.kind][3] + 0.01 or not p.written.is_finite():
							bad.far[called] = "%s %.2f" % [p.kind, by]
				for j in mine.size():
					if not mine[j].transform.is_equal_approx(theirs[j].transform):
						bad.body[called] = mine[j].name
			if most < 0.05:
				bad.still[called] = most
			# The body itself held still: an idle one goes on breathing.
			for i in 240:
				m.loose.undo()
				m.loose.swing(DT)
			for p in m.loose._parts:
				if p.off.length() > 0.01:
					bad.left[called] = "%s %.3f" % [p.kind, p.off.length()]
			m.loose.undo()
			if loose.any(func(n: Node3D) -> bool: return not n.transform.is_finite()):
				bad.left[called] = "broken"
		m.free()
		calm.free()
	_check(swinging > looks.size() * 0.8, "%d of %d looks have loose parts" % [swinging, looks.size()])
	_check(bad.list.is_empty(), "every listed pivot is there (run tools/loose_parts/bake.tscn) %s" % bad.list)
	_check(bad.still.is_empty(), "they swing on a run, a turn and a stop %s" % bad.still)
	_check(bad.far.is_empty(), "never past their limits %s" % bad.far)
	_check(bad.left.is_empty(), "and settle %s" % bad.left)
	_check(bad.body.is_empty(), "the rest of the body moves as without them %s" % bad.body)


func _joints(m: ChampionModel) -> Array:
	return JOINTS.map(func(n: String) -> Node3D: return m.get(n)).filter(func(n: Node3D) -> bool: return n != null)


const JOINTS := ["hips", "torso", "head", "leg_l", "leg_r", "arm_l", "arm_r", "hand_l", "hand_r", "motion_body"]


func _test_rules() -> void:
	print("\n== The rules")
	var m := _spawn("photon")
	var cape: LooseParts.Part = m.loose._parts.filter(func(p) -> bool: return p.node == m.get("_cape"))[0]
	for i in 20:
		_go(m, 0.0, 3.8)
	_check(cape.worn and cape.off.z < -0.05, "a cape trails behind a start")
	# A frame rate of a third draws the same swing.
	var slow := _spawn("photon")
	var slow_cape: LooseParts.Part = slow.loose._parts.filter(func(p) -> bool: return p.node == slow.get("_cape"))[0]
	slow.update_state(DT, 0.0, 3.8, false, false)
	var fast := _spawn("photon")
	var fast_cape: LooseParts.Part = fast.loose._parts.filter(func(p) -> bool: return p.node == fast.get("_cape"))[0]
	fast.update_state(DT, 0.0, 3.8, false, false)
	for i in 10:
		slow.global_position.z += 3.8 * DT * 3.0
		slow.loose.swing(DT * 3.0)
		for j in 3:
			fast.global_position.z += 3.8 * DT
			fast.loose.undo()
			fast.loose.swing(DT)
		slow.loose.undo()
	_check(slow_cape.off.distance_to(fast_cape.off) < 0.1, "the same at 20 and 60 frames a second (%.3f m apart)" % slow_cape.off.distance_to(fast_cape.off))
	# A copy takes the swing over.
	var copy := _spawn("photon")
	copy.global_position = m.global_position + Vector3(1.0, 0, 0)
	copy.loose.take_after(m.loose)
	copy.update_state(DT, 3.8, 3.8, false, false)
	var copied: LooseParts.Part = copy.loose._parts.filter(func(p) -> bool: return p.node == copy.get("_cape"))[0]
	_check(copied.off.is_equal_approx(cape.off), "a copy swings as its Voyager does")
	# A hook turned past a right angle keeps the angles its script gave it.
	var truss := _spawn("truss")
	var still := _spawn("truss")
	still.loose = null
	var flipped := false
	for i in 44:
		if i == 20:
			for t in [truss, still]:
				t.cast_key = "Q"
				t.on_cast("self_buff")
		for t in [truss, still]:
			_go(t, 0.0, 3.8 if i < 32 else 0.0)
		truss.loose.undo()
		flipped = flipped or not truss.get("_hook").basis.is_equal_approx(still.get("_hook").basis)
	_check(not flipped, "a part its script turns past a right angle doesn't flip")
	# A blink is no push.
	m.global_position += Vector3(8, 0, 0)
	m.update_state(DT, 3.8, 3.8, false, false)
	_check(cape.off == Vector3.ZERO, "a blink starts over")
	for i in 20:
		_go(m, 0.0, 3.8)
	m.paced(DT)
	m.global_position.z += 3.8 * DT
	var before := cape.off
	m.update_state(0.0, 3.8, 3.8, false, false)
	_check(cape.off != before and cape.off.distance_to(before) < 0.1, "a body held by an ultimate's impact swings on in real time")
	Display.effects_off["loose_parts"] = true
	_go(m, 0.0, 3.8)
	_check(not cape.worn and cape.off == Vector3.ZERO, "the switch hangs it still")
	Display.effects_off.erase("loose_parts")
	for i in 20:
		_go(m, 0.0, 3.8)
	m.visible = false
	_go(m, 0.0, 3.8)
	_check(not cape.worn, "no work for a Voyager nobody sees")
	m.visible = true
	m.update_state(DT, 0.0, 3.8, false, false)
	_check(m.loose._parts.any(func(p) -> bool: return p.tiny and p.at == Vector3.INF), "a match leaves out what is too short to see")
	for i in 20:
		_go(m, 0.0, 3.8)
	m.on_death()
	for i in 40:
		_go(m, 0.0, 0.0)
	_check(not cape.worn, "a fallen body lies still")
	m.on_revive()
	_go(m, 0.0, 0.0)
	_check(cape.off == Vector3.ZERO and not cape.worn, "and stands up with everything hanging still")
	for x in [m, slow, fast, copy, truss, still]:
		x.free()
