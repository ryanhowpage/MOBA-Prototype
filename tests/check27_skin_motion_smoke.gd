extends Node3D

const Held := preload("res://tests/held.gd")

var failures := 0


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func _ready() -> void:
	run.call_deferred()


func run() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	VoyagerSkins.show_unfinished()
	wraps()
	recalls()
	transitions()
	if not Held.out("torque"):
		dragon_recall()
	print("RESULT failures ", failures)
	get_tree().quit(int(failures > 0))


func dragon_recall() -> void:
	var dragon := make("torque_drill_dragon")
	var bit: Node3D = dragon.get("_bit")
	var peak := 0.0
	for i in 630:
		var t := i * 0.01
		dragon.set_recall(t >= 5.9, 13.9 - t, 8.0)
		var old := bit.quaternion
		dragon.update_state(0.01, 0, 4, false, false)
		if t >= 5.9:
			peak = maxf(peak, rad_to_deg(old.angle_to(bit.quaternion)))
	check(peak < 42.0, "E118 Drill Dragon recall through idle brake (%.1f degrees)" % peak)
	dragon.free()


func make(id: String, form := 1) -> ChampionModel:
	var data = load("res://data/%s.tres" % VoyagerSkins.every()[id].voyager)
	var m := ChampionModel.create(data, Game.team_color(0), id)
	add_child(m)
	m.set_form(form)
	check(m.sculpted != null and m.form == form, "%s form %d" % [id,form])
	return m


const DT := 1.0 / 144.0


func angle(a: Basis, b: Basis) -> float:
	return rad_to_deg(a.orthonormalized().get_rotation_quaternion().angle_to(b.orthonormalized().get_rotation_quaternion()))


func wraps() -> void:
	for id in ["coupler_transcontinental", "corvid_murder_of_crows"]:
		for form in [1,2,3]:
			var m := make(id, form)
			var nodes := ["arm_l", "_wheel_r"] if id.begins_with("coupler") else ["_cloak_low_l"]
			var worst := {}
			for i in 460:
				var old := {}
				for key in nodes:
					old[key] = m.get(key).basis
				m.update_state(DT, 3.8, 3.8, false, false)
				if i > 50:
					for key in nodes:
						worst[key] = maxf(worst.get(key,0.0), angle(old[key], m.get(key).basis))
			print("MEASURE D135 ", id, " f",form," deg ",worst)
			check(worst.values().max() < (12.0 if id.begins_with("coupler") else 4.0), "D135 smooth cycle")
			m.free()


func recalls() -> void:
	# Skin, joint, clock at recall, duration to sample, forms. Use local
	# rotations for joints and world distance for loose parts and hands.
	for row in [
		["equinox_twin_blades", "_blade_r", 1.0, 0.36, [1,2,3]],
		["flashpoint_core_breach", "_ring_c", 1.0, 0.5, [1,2,3]],
		["flashpoint_core_breach", "_beacon", 1.0, 0.5, [1]],
		["capcom_mission_zero", "arm_r", 3.5, 0.44, [1]],
		["zerus_smoke_and_mirrors", "_cane", 1.0, 1.1, [1,2,3]],
		["zerus_smoke_and_mirrors", "hand_r", 1.0, 3.2, [2]],
		["solstice_longest_day", "_sleeve_l", 3.5, 7.1, [1,2,3]],
		["monolith_city_that_walks", "_debris", 3.5, 1.1, [2,3]],
		["tachyon_clockwork_racer", "_key", 3.5, 0.38, [1]],
	]:
		for form in row[4]:
			var m := make(row[0],form)
			var name_key: String = row[1]
			var part: Node3D = m.get(name_key)[3] if name_key == "_debris" else m.get(name_key)
			var distance := name_key in ["_debris","_cane","hand_r"]
			var offset := Vector3.DOWN * 0.75 if name_key == "_cane" else Vector3.ZERO
			var peak := 0.0
			var when := 0.0
			m.time = row[2] - DT
			m.update_state(DT,0,0,false,false)
			for i in ceili(row[3] / DT) + (42 if row[0] == "flashpoint_core_breach" else 0):
				var t := i * DT
				var before := part.global_transform * offset
				var basis := part.basis
				m.set_recall(t <= row[3], 8.0 - t, 8.0)
				m.update_state(DT,0,0,false,false)
				var change := before.distance_to(part.global_transform * offset) if distance else angle(basis, part.basis)
				if change > peak:
					peak = change
					when = t
			print("MEASURE ",row[0]," f",form," ",name_key," ",peak," m" if distance else " deg"," at ",when)
			check(peak < (0.3 if distance else 36.0), "D136/D141 smooth " + name_key)
			m.free()


func transitions() -> void:
	# Include the fade back from canceled recalls, when angles can cross a half turn.
	for row in [
		["zerus_smoke_and_mirrors", 1, "arm_r", -1],
		["zerus_smoke_and_mirrors", 2, "arm_r", -1],
		["zerus_smoke_and_mirrors", 3, "arm_r", -1],
		["payload_orbital_strike", 1, "arm_l", -1],
		["payload_orbital_strike", 3, "arm_l", -1],
		["tachyon_clockwork_racer", 1, "_guns", 0],
		["orrery_music_box", 1, "_planets", 2],
		["rivet_hammer_of_stars", 3, "_hammer", -1],
		["lumen_lucky_goldfish", 1, "_drone", -1],
		["torque_drill_dragon", 1, "_bit", -1],
		["lagrange_still_point", 1, "_gyro", -1],
		["monolith_city_that_walks", 1, "_debris", 2],
		["monolith_city_that_walks", 1, "_debris", 3],
		["truss_master_builder", 3, "_castle_top", -1],
		["truss_master_builder", 3, "_towers", 0],
	]:
		if row[0] == "torque_drill_dragon" and Held.out("torque"):
			continue
		var m := make(row[0], row[1])
		var part: Node3D = m.get(row[2]) if row[3] < 0 else m.get(row[2])[row[3]]
		var peak := 0.0
		var jump := 0.0
		var when := 0.0
		# The castle folds 4.2 s into recall, before it is packed away.
		for i in (2520 if row[0] == "truss_master_builder" else 2860):
			var t := i * 0.01
			var start := -1.0
			for span in [[2.0, 3.5], [6.4, 10.4], [12.3, 18.3], [20.6, 28.6]]:
				if t >= span[0] and t < span[1]:
					start = span[0]
			m.set_recall(start >= 0, 8.0 + start - t, 8.0)
			var old := part.quaternion
			var height := part.scale.y
			m.update_state(0.01, 0, 4, false, false)
			if i > 1:
				var turn := rad_to_deg(old.angle_to(part.quaternion))
				if turn > peak:
					peak = turn
					when = t
				jump = maxf(jump, absf(height - part.scale.y))
		print("TURN ", row, " ", peak, " at ", when, " height ", jump)
		check(peak < 42.0 and (row[0] != "truss_master_builder" or jump < 0.4), "smooth " + str(row))
		m.free()
