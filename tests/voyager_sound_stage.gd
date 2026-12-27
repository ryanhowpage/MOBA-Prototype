extends Node3D
## Films one Voyager with sound on a bare deck: a walk, three attacks, Q, W, E,
## R and a death, so sounds can be checked against the animations and effects.
##   xvfb-run -a godot --path . --audio-driver Dummy --rendering-driver vulkan \
##     --fixed-fps 30 --write-movie /tmp/keel.avi --resolution 960x540 \
##     res://tests/voyager_sound_stage.tscn -- name=keel
## The movie holds the game's own mix (Dummy keeps the speakers silent).
## Prints "MARK <what> <seconds>" for each part.

const HOME := Vector3(-1.6, 0, 0)
const FOE := Vector3(2.2, 0, 0)

var _id := "keel"
var _main: Node
var _frame := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("name="):
			_id = a.substr(5)
	Game.reset()
	Game.world = self
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), true)
	_build_deck()
	FxDirector.attach(self)
	_play.call_deferred()


func _process(_delta: float) -> void:
	_frame += 1


func _exit_tree() -> void:
	if _main != null:
		_main.free()


## The match's own sun, tone mapping, glow and outline over a flat deck.
func _build_deck() -> void:
	_main = preload("res://core/main.gd").new()
	_main._build_environment()
	for n in _main.get_children():
		_main.remove_child(n)
		add_child(n)
	var deck := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	deck.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.34, 0.35, 0.41)
	mat.roughness = 0.9
	deck.material_override = mat
	add_child(deck)
	var cam := Camera3D.new()
	cam.fov = 46.0
	add_child(cam)
	cam.global_position = Vector3(0.3, 6.2, 6.4)
	cam.look_at(Vector3(0.3, 0.6, 0))
	cam.make_current()
	Game.camera = cam


func _voyager(id: String, team: int, at: Vector3) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), team)
	add_child(c)
	c.global_position = at
	return c


func _wait(s: float) -> void:
	for i in roundi(s * 30.0):
		await get_tree().process_frame


func _mark(what: String) -> void:
	print("MARK %s %.2f" % [what, _frame / 30.0])


func _play() -> void:
	var p := _voyager(_id, Game.TEAM_BLUE, HOME + Vector3(-3.6, 0, 0.6))
	var foe := _voyager("bloom", Game.TEAM_RED, FOE)
	var ally := _voyager("rivet" if _id != "rivet" else "keel", Game.TEAM_BLUE, Vector3(-3.4, 0, -2.4))
	Game.player = p
	AbilityFx.viewer_team = p.team
	while p.level < 18:
		p.gain_xp(p.xp_to_next())
	p.skill_points = 20
	for k in p.ability_order:
		while p.order_level_ability(k):
			pass
	foe.max_hp = 90000.0
	foe.hp = foe.max_hp
	foe.face_point(HOME)
	await _wait(1.0)
	_mark("walk")
	var from := p.global_position
	var steps := roundi(from.distance_to(HOME) / p.move_speed * 30.0)
	for i in steps:
		p.face_point(HOME + Vector3(5, 0, 0))
		p.global_position = from.lerp(HOME, float(i + 1) / steps)
		await get_tree().process_frame
	await _wait(0.5)
	_mark("attack")
	foe.global_position = HOME + Vector3(minf(p.attack_range + 0.6, 3.8), 0, 0)
	p.order_attack(foe)
	await _wait(3.4)
	p.stop()
	for k in ["Q", "W", "E", "R"]:
		var a: AbilityData = p.abilities[k]
		p.global_position = HOME
		foe.global_position = FOE if k != "R" or a.kind != "trail_charge" else FOE + Vector3(1.2, 0, 0)
		foe.stun_time = 0.0
		var to_ally := a.kind.begins_with("ally_")
		ally.global_position = Vector3(1.8, 0, 1.6) if to_ally else Vector3(-3.4, 0, -2.4)
		ally.hp = ally.max_hp * 0.5
		p.cooldowns[k] = 0.0
		p.mana = p.max_mana
		p.face_point(ally.global_position if to_ally else foe.global_position)
		if a.kind == "reform":  # Corvid's blink needs an enemy she has marked
			foe.flock_by = p
			foe.flock_stacks = 1
			foe.flock_time = 5.0
		if a.kind == "gather":  # Accretor's Gather needs debris lying around
			for x in [2.0, 3.5]:
				p._debris_ready_at = 0.0
				p.drop_debris(Vector3(x, 0, 0.5))
		await _wait(0.7)
		_mark(k)
		if not p.cast(k, ally.global_position if to_ally else foe.global_position):
			print("%s %s did not cast" % [_id, k])
		await _wait(maxf(a.delay, 0.0) + (3.4 if a.kind == "field" or k == "R" else 2.2))
	p.global_position = HOME
	await _wait(0.4)
	_mark("death")
	p.hp = 0.0
	p.die(foe)
	await _wait(3.4)
	get_tree().quit()
