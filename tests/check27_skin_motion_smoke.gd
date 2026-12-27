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
	wraps()
	print("RESULT failures ", failures)
	get_tree().quit(int(failures > 0))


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
