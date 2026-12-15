extends Node3D
## Renders one picture per pose of Sharkbite's model (on foot, the Shark Bar
## fin warning, riding Jarvis, the breach and each cast move) into
## user://sharkbite_model_<n>.png (or $CAPTURE_OUT_<n>.png). Needs a display (xvfb-run is fine):
##   godot --path . res://tests/sharkbite_model_capture.tscn
## Each stage is a stand-in unit (this script's inner fields) holding the
## model, stepped to its own moment before the single frame is saved.

const MODEL := preload("res://entities/models/sharkbite.gd")
const TINT := Color(0.06, 0.37, 0.45)
const TEAM := Color(0.3, 0.55, 1.0)
const DT := 1.0 / 60.0

## [label, form, bar, speed, cast_key, cast_kind, cast_at, attack_at, die_at, swap_at, time]
const STAGES := [
	["idle", "sharkbite", 0.2, 0.0, "", "", -1.0, -1.0, -1.0, -1.0, 1.0],
	["run", "sharkbite", 0.2, 3.9, "", "", -1.0, -1.0, -1.0, -1.0, 1.1],
	["jab", "sharkbite", 0.2, 0.0, "", "", -1.0, 0.9, -1.0, -1.0, 1.0],
	["Q throw", "sharkbite", 0.2, 0.0, "Q", "javelin_of_jarvis", 0.8, -1.0, -1.0, -1.0, 1.0],
	["E hop", "sharkbite", 0.2, 0.0, "E", "fin_hop", 0.8, -1.0, -1.0, -1.0, 1.0],
	["R wind-up", "sharkbite", 0.2, 0.0, "R", "blood_trail", 0.6, -1.0, -1.0, -1.0, 1.0],
	["fin 80%", "sharkbite", 0.8, 0.0, "", "", -1.0, -1.0, -1.0, -1.0, 1.4],
	["breach", "sharkbite", 1.0, 0.0, "", "", -1.0, -1.0, -1.0, 0.8, 1.0],
	["riding", "jarvis", 0.6, 0.0, "", "", -1.0, -1.0, -1.0, -1.0, 1.0],
	["riding move", "jarvis", 0.6, 3.8, "", "", -1.0, -1.0, -1.0, -1.0, 1.2],
	["CQ Chomp", "jarvis", 0.6, 0.0, "CQ", "chomp", 0.8, -1.0, -1.0, -1.0, 0.92],
	["CR Last Bite", "jarvis", 0.6, 0.0, "CR", "last_bite", 0.8, -1.0, -1.0, -1.0, 0.96],
	["CE Deep Dive", "jarvis", 0.6, 0.0, "CE", "deep_dive", 0.8, -1.0, -1.0, -1.0, 1.25],
	["CW Thrash", "jarvis", 0.6, 0.0, "CW", "thrash", 0.8, -1.0, -1.0, -1.0, 0.95],
	["death riding", "jarvis", 0.6, 0.0, "", "", -1.0, -1.0, 0.5, -1.0, 1.6],
	["death foot", "sharkbite", 0.2, 0.0, "", "", -1.0, -1.0, 0.5, -1.0, 1.6],
]


class Stand extends Node3D:
	var shark_form := "sharkbite"
	var resource_kind := "shark_bar"
	var mana := 0.0
	var max_mana := 100.0


func _ready() -> void:
	var cols := 4
	for i in STAGES.size():
		var s: Array = STAGES[i]
		var st := Stand.new()
		st.position = Vector3((i % cols) * 5.0, 0, -(i / cols) * 5.0)
		st.shark_form = "sharkbite" if s[9] >= 0.0 else str(s[1])
		st.mana = float(s[2]) * 100.0
		add_child(st)
		var m: ChampionModel = MODEL.new()
		st.add_child(m)
		m.setup(TINT, TEAM)
		m.rotation.y = 0.0
		var t := 0.0
		var cast_done := false
		var atk_done := false
		var die_done := false
		var swap_done := false
		while t < float(s[10]):
			if s[6] >= 0.0 and not cast_done and t >= float(s[6]):
				cast_done = true
				m.cast_key = str(s[4])
				m.on_cast(str(s[5]))
			if s[7] >= 0.0 and not atk_done and t >= float(s[7]):
				atk_done = true
				m.on_attack()
			if s[8] >= 0.0 and not die_done and t >= float(s[8]):
				die_done = true
				m.on_death()
			if s[9] >= 0.0 and not swap_done and t >= float(s[9]):
				swap_done = true
				st.shark_form = "jarvis"
			m.time += DT
			m.update_state(DT, float(s[3]), 4.0, false, false)
			t += DT
		var lab := Label3D.new()
		lab.text = str(s[0])
		lab.font_size = 64
		lab.pixel_size = 0.006
		lab.position = Vector3(0, 3.6, 0)
		lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		st.add_child(lab)
		var floor := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(4.6, 4.6)
		floor.mesh = pm
		var fm := StandardMaterial3D.new()
		fm.albedo_color = Color(0.09, 0.1, 0.14)
		floor.material_override = fm
		st.add_child(floor)
	var cam := Camera3D.new()
	cam.fov = 40
	add_child(cam)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.light_energy = 1.3
	add_child(sun)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.02, 0.025, 0.04)
	e.ambient_light_color = Color(0.55, 0.6, 0.7)
	e.ambient_light_energy = 0.7
	e.glow_enabled = true
	env.environment = e
	add_child(env)
	get_viewport().size = Vector2i(560, 560)
	var out := OS.get_environment("CAPTURE_OUT")
	if out.is_empty():
		out = "user://sharkbite_model"
	var stands := get_children().filter(func(n): return n is Stand)
	for i in stands.size():
		for j in stands.size():
			stands[j].visible = i == j
		var c: Vector3 = stands[i].position
		cam.position = c + Vector3(4.2, 3.4, 5.4)
		cam.look_at(c + Vector3(0, 1.0, 0))
		for k in 3:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s_%02d.png" % [out, i])
	print("saved ", out)
	get_tree().quit()
