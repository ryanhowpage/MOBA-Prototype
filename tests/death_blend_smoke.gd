extends Node3D

const DT := 1.0 / 60.0
var failures := 0


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _ready() -> void:
	VoyagerSkins.show_unfinished()
	for id in ["astronaut", "bulkhead", "umbra"]:
		for action in ["walk", "attack", "cast", "idle"]:
			probe(id, action)
	print("RESULT failures ", failures)
	get_tree().quit(int(failures > 0))


func probe(id: String, action: String) -> void:
	var skin := "umbra_the_count" if id == "umbra" else ""
	var m := ChampionModel.create(load("res://data/%s.tres" % id), Game.team_color(0), skin)
	add_child(m)
	check(m.skin_id == skin and m.sculpted != null, id + " model")
	if skin != "":
		check(m.get_script().resource_path.ends_with("/umbra_the_count.gd"), "skin script")
	for i in 30:
		m.update_state(DT, 3.8 if action == "walk" else 0.0, 3.8, action == "attack", false)
	if action == "attack":
		m.on_attack()
		for i in 3:
			m.update_state(DT, 0.0, 3.8, false, false)
	if action == "cast":
		m.cast_key = "Q"
		m.on_cast("probe")
		for i in 9:
			m.update_state(DT, 0.0, 3.8, false, false)
	var last := {}
	for n in m.find_children("*", "Node3D", true, false):
		if n.get_class() == "Node3D":
			last[n] = n.global_transform
	m.on_death()
	check(m._death_from.is_empty() == (action == "idle"), id + " " + action + " capture")
	var jump := 0.0
	var angle := 0.0
	for i in 14:
		m.update_state(DT, 0.0, 3.8, false, false)
		for n: Node3D in last:
			var a: Transform3D = last[n]
			var b := n.global_transform
			jump = maxf(jump, a.origin.distance_to(b.origin))
			if absf(a.basis.determinant()) > 0.000001 and absf(b.basis.determinant()) > 0.000001:
				angle = maxf(angle, a.basis.orthonormalized().get_rotation_quaternion().angle_to(b.basis.orthonormalized().get_rotation_quaternion()))
			last[n] = b
	print(id, " ", m.death_style, " ", action, " mm %.2f deg %.2f" % [jump * 1000, rad_to_deg(angle)])
	if action != "idle":
		# Largest global pivot displacement in the first 230 ms at 60 Hz.
		var limit := {"astronaut": 0.09, "bulkhead": 0.10, "umbra": 0.30} if action == "walk" else {"astronaut": 0.2, "bulkhead": 0.3, "umbra": 0.35}
		check(jump < limit[id] and angle < deg_to_rad(45.0), id + " " + action + " jump")
	check(m._death_from.is_empty() and m._death_restore.is_empty() and m._death_offset.is_empty(), "blend expired")
	m.on_revive()
	m.on_attack()
	var prop := m.pivot(Vector3.ZERO)
	m.update_state(DT, 0.0, 3.8, false, false)
	m.on_death()
	prop.position.x = 1.0
	prop.scale = Vector3.ONE * 0.00001
	m.update_state(DT, 0.0, 3.8, false, false)
	check(prop.scale.x < 0.00002 and prop.position.x < 0.2, "hidden prop stays hidden")
	m.on_revive()
	check(is_equal_approx(prop.position.x, 1.0), "restore unblended prop")
	check(m._death_from.is_empty() and m._death_restore.is_empty() and m._death_offset.is_empty(), "revived during blend")
	m.free()
