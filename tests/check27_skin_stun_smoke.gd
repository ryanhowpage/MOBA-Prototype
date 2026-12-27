extends Node3D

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
	stuns()
	print("RESULT failures ", failures)
	get_tree().quit(int(failures > 0))


func make(id: String, form := 1) -> ChampionModel:
	var data = load("res://data/%s.tres" % VoyagerSkins.every()[id].voyager)
	var m := ChampionModel.create(data, Game.team_color(0), id)
	add_child(m)
	m.set_form(form)
	check(m.form == form, "%s form %d" % [id,form])
	return m


func pivots(parent: Node, dest: Array[Node3D]) -> void:
	for node in parent.get_children():
		if node is Node3D and not (node is VisualInstance3D or node is Skeleton3D or node is ModelFx):
			dest.append(node)
			pivots(node,dest)


func stuns() -> void:
	const DT := 1.0 / 60.0
	for id in ["monolith_city_that_walks","monolith_jungle_idol","mirage_desert_fox","magnetar_black_heart",
			"lumen_guardian_angel","rime_last_winter","meridian_edge_of_the_map","perihelion_icarus",
			"perihelion_sun_lion","parsec_moon_rabbit","salvor_kraken_hook","sharkbite_deep_king",
			"bloom_venus_trap", "drone_druid_clockwork_swarm", "ion_plasma_peacock",
			"corona_sun_king", "torque_drill_dragon", "vigil_grave_guard",
			"wane_lunar_moth", "strafe_quick_draw", "sable_jackal_of_the_dead",
			"summit_snow_leopard"]:
		var m := make(id)
		var joints: Array[Node3D] = []
		pivots(m,joints)
		var visible_before := {}
		var offsets := {}
		if id.begins_with("monolith"):
			for j in 4:
				offsets[m.get("_debris")[j]] = Vector3.RIGHT * (0.9 + 0.15 * (j % 2))
		if id == "sable_jackal_of_the_dead":
			offsets[m.get("_blade")] = Vector3.DOWN * 1.0
		var peak := 0.0
		var turn := 0.0
		var which := ""
		var old := PackedVector3Array()
		old.resize(joints.size())
		for sample in 36:
			m.time = 0.21 * sample
			var speed := 0.0 if sample < 30 else 3.8
			m.update_state(DT,speed,3.8,false,false)
			for frame in 14:
				for i in joints.size():
					visible_before[i] = joints[i].is_visible_in_tree()
					old[i] = joints[i].global_transform * Vector3(offsets.get(joints[i],Vector3.ZERO))
				var before := [m.arm_l.quaternion, m.arm_r.quaternion, m.head.quaternion] if m.arm_l != null and m.arm_r != null and m.head != null else []
				m.update_state(DT,speed,3.8,false,frame < 7)
				if not before.is_empty() and sample < 30 and frame in [0,7]:
					for j in 3:
						turn = maxf(turn, rad_to_deg(before[j].angle_to([m.arm_l, m.arm_r, m.head][j].quaternion)))
				for i in joints.size():
					var shift := old[i].distance_to(joints[i].global_transform * Vector3(offsets.get(joints[i],Vector3.ZERO)))
					if shift > peak and visible_before[i] and joints[i].is_visible_in_tree():
						peak = shift
						which = str(joints[i].name, " frame ",frame," sample ",sample)
		check(turn < 38.0, "E79/E81 stun turn " + id + " " + str(turn))
		print("MEASURE D142 ", id, " ", peak, " m ", which)
		check(peak < 0.85,"D142 settles " + id)
		m.free()
	var plain := ChampionModel.create(load("res://data/cinder.tres"), Game.team_color(0))
	add_child(plain)
	plain.update_state(DT,3.8,3.8,false,false)
	var phase := plain.gait_phase
	plain.update_state(DT,3.8,3.8,false,true)
	check(plain.stunned and plain.gait_phase == phase and plain.head.rotation.x > 0.1, "D142 first frame stun and no foot travel")
	plain.free()
