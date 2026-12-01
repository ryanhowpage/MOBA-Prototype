extends Node3D
## Review captures of the lane minions' animations (needs a display, not
## --headless):
##   godot --path . res://tests/minion_anim_capture.tscn -- /tmp/shots
## Saves minion_poses.png (a row per minion: idle, wind-up, strike, walk,
## collapsing), minion_shots.png (the caster's bolt and the cannon's shell
## in flight, with muzzle flashes) and frames/NNN.png, a looping attack cycle
## of all three (stitch with ffmpeg for a clip). Also checks the poses really
## move the models and that a dead minion's wreck frees itself; exits 1 if not.

const BLUE := Color(0.3, 0.55, 1.0)
const RED := Color(1.0, 0.32, 0.28)
const KINDS := ["melee", "caster", "cannon"]
const RADIUS := {"melee": 0.45, "caster": 0.4, "cannon": 0.6}

var _dir := "user://"
var _cam: Camera3D
var _failures := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
	get_window().size = Vector2i(1600, 900)
	_build_environment()
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _run() -> void:
	await _poses()
	await _shots()
	await _cycle()
	print("minion anim capture done, %d failures" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _model(kind: String, tc: Color, at: Vector3) -> Node3D:
	var m := NpcModels.lane_creep(kind, tc)
	m.scale = Vector3.ONE * RADIUS[kind]
	add_child(m)
	m.position = at
	m.rotation_degrees.y = 90.0     # Facing +X, seen side-on.
	return m


func _anim(m: Node3D) -> CreepAnim:
	var a: CreepAnim = m.get_node("CreepAnim")
	a.set_process(false)
	return a


## Five columns per minion: idle, wind-up, strike, walk, collapsing.
func _poses() -> void:
	var models := []
	for row in KINDS.size():
		var kind: String = KINDS[row]
		for col in 5:
			var m := _model(kind, BLUE if row != 1 else RED, Vector3(col * 2.2 - 4.4, 0, -row * 2.4))
			models.append([kind, col, m])
	await _frames(2)
	for e in models:
		var a := _anim(e[2])
		match e[1]:
			1:
				a._wind = 1.0
				a._pose(0.0)
			2:
				a._pose(1.0)
			3:
				a._walk = 1.0
				a._t = 0.15
				a._pose(0.0)
	# The strike column's flashes, and the collapse 0.35 s in.
	for e in models:
		if e[1] == 2:
			var a: CreepAnim = e[2].get_node("CreepAnim")
			a.strike()
			a._strike = 0.85
			a._pose(1.0)
	var moved := _pose_moved(models)
	_check(moved == 3, "wind-up and strike move every minion's parts (%d of 3)" % moved)
	var wrecks := []
	for e in models:
		if e[1] == 4:
			var a: CreepAnim = e[2].get_node("CreepAnim")
			a.die_in(self)
			a._tick_death(0.35)
			a.set_process(false)
			wrecks.append(a)
	await _frames(4)
	_look(Vector3(0, 0, -2.4), 15.0, 32.0)
	await _frames(6)
	_save("minion_poses.png")
	# Wrecks finish collapsing and free themselves.
	for a in wrecks:
		a.set_process(true)
	await get_tree().create_timer(CreepAnim.DEATH_TIME + CreepAnim.VANISH_TIME + 0.3).timeout
	var left := 0
	for a in wrecks:
		if is_instance_valid(a):
			left += 1
	_check(left == 0, "a dead minion's wreck frees itself after collapsing (%d left)" % left)
	for e in models:
		if is_instance_valid(e[2]):
			e[2].queue_free()
	await _frames(2)


## Compares the wind-up and strike columns with idle: some posed part moved.
func _pose_moved(models: Array) -> int:
	var n := 0
	for kind in KINDS:
		var idle: Node3D = null
		var struck: Node3D = null
		for e in models:
			if e[0] == kind and e[1] == 0:
				idle = e[2]
			if e[0] == kind and e[1] == 2:
				struck = e[2]
		var diff := false
		for key in struck.parts:
			var p: Node3D = struck.parts[key]
			var q: Node3D = idle.parts[key]
			if not p.basis.is_equal_approx(q.basis) or not struck.bob_offset.is_equal_approx(idle.bob_offset):
				diff = true
		if diff:
			n += 1
	return n


## The caster's bolt and the cannon's shell mid-flight between two minions.
func _shots() -> void:
	var src_caster := Minion.new()
	src_caster.configure("caster", Game.TEAM_BLUE)
	var src_cannon := Minion.new()
	src_cannon.configure("cannon", Game.TEAM_RED)
	var caster := _model("caster", BLUE, Vector3(-3.5, 0, 0))
	var cannon := _model("cannon", RED, Vector3(-3.5, 0, -2.5))
	_anim(caster)._pose(1.0)
	_anim(cannon)._pose(1.0)
	caster.get_node("CreepAnim").strike()
	cannon.get_node("CreepAnim").strike()
	var shots := []
	for spec in [[src_caster, BLUE, Vector3(-0.5, 1.2, 0), 0.0], [src_cannon, RED, Vector3(0.0, 1.0, -2.5), 0.5]]:
		var p := Projectile.new()
		p.setup(spec[0], null, 0.0, 12.0, spec[1])
		p.visual_only = true
		add_child(p)
		p.set_process(false)
		p.global_position = spec[2]
		# Pretend it is part-way along a 7 m flight toward +X.
		p._start_dist = 7.0
		p._pose_minion_shot(Vector3(7.0 * (1.0 - spec[3]), 0, 0), 7.0 * (1.0 - spec[3]))
		shots.append(p)
	_check(shots[0]._visual != null and shots[1]._visual != null, "caster and cannon shots get their own look")
	_check(shots[1]._visual.position.y > 0.5, "the cannon's shell flies on an arc")
	await get_tree().create_timer(0.05).timeout
	_look(Vector3(-1.5, 0, -1.25), 6.0, 20.0)
	await _frames(4)
	_save("minion_shots.png")
	for n in [caster, cannon] + shots:
		n.queue_free()
	src_caster.free()
	src_cannon.free()
	await _frames(2)


## 48 frames (1.6 s at 30 fps) of all three attacking on a loop.
func _cycle() -> void:
	DirAccess.make_dir_recursive_absolute(_dir.path_join("frames"))
	var anims := []
	for i in KINDS.size():
		var m := _model(KINDS[i], BLUE, Vector3(i * 2.4 - 2.4, 0, 0))
		m.rotation_degrees.y = 60.0
		anims.append(_anim(m))
	_look(Vector3(0, 0, 0), 5.5, 22.0)
	await _frames(4)
	var period := 0.8
	for f in 48:
		var t := f / 30.0
		for a in anims:
			var c := fmod(t, period)
			a._t = t
			if c < period * 0.3:
				a._wind = c / (period * 0.3)
				a._strike = 0.0
			else:
				if a._strike <= 0.0 or a._wind > 0.0:
					a.strike()
				a._wind = 0.0
				a._strike = maxf(0.0, 1.0 - (c - period * 0.3) / CreepAnim.STRIKE_TIME)
			a._pose(a._strike_curve())
		await _frames(2)
		get_viewport().get_texture().get_image().save_png(_dir.path_join("frames/%03d.png" % f))


func _look(target: Vector3, dist: float, pitch: float) -> void:
	var p := deg_to_rad(pitch)
	_cam.global_position = target + Vector3(0, sin(p), cos(p)) * dist
	_cam.look_at(target + Vector3(0, 0.6, 0))


func _save(file: String) -> void:
	get_viewport().get_texture().get_image().save_png(_dir.path_join(file))
	print("saved ", file)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _build_environment() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.shadow_enabled = true
	sun.light_color = Color(0.78, 0.84, 1.0)
	sun.light_energy = 0.85
	add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = DarkRelay.VOID
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.55, 0.85)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_strength = 1.0
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(200, 200)
	ground.mesh = pm
	ground.material_override = DarkRelay.hull_mat(DarkRelay.HULL.darkened(0.3))
	add_child(ground)
	_cam = Camera3D.new()
	_cam.fov = 40
	add_child(_cam)
	_cam.current = true
