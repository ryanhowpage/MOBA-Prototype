extends "res://tests/voyager_fx_stage.gd"
## Film strips of the utility spells and the Team Ordnance calls, on the same
## bare deck as the Voyagers' abilities (tests/voyager_fx_stage.gd):
##   xvfb-run -a godot --path . --audio-driver Dummy --rendering-driver vulkan \
##     --fixed-fps 30 res://tests/spell_fx_stage.tscn -- names=thermite_tag,rail out=/tmp/fx
## Names are spell ids, or recon, reveal, pod, rail and walker. Writes one row
## to <name>.png. cols=, last=, frames=on and view=enemy work as they do there,
## and zoom= moves the camera back (Ordnance starts at 1.9).

const CALLS := ["recon", "reveal", "pod", "rail", "walker"]

var _zoom := 0.0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("zoom="):
			_zoom = a.substr(5).to_float()
	super()


func _film(id: String) -> void:
	var call_in := id in CALLS
	var zoom := _zoom if _zoom > 0.0 else (1.9 if call_in and id != "reveal" else 1.0)
	Game.camera.global_position = Vector3(0, 6.6, 6.2) * zoom
	var p := _voyager("vesper", Game.TEAM_BLUE, Vector3(-2.2, 0, 0))
	var ally := _voyager("rivet", Game.TEAM_BLUE, Vector3(-0.4, 0, -2.2))
	var enemy := _voyager("bloom", Game.TEAM_RED, Vector3(2.2, 0, 0))
	var prey: Minion = null
	Game.player = p
	AbilityFx.viewer_team = enemy.team if _enemy_view else p.team
	for u in [p, ally, enemy]:
		u.max_hp = 9000.0
		u.hp = 4500.0
	ally.spawn_point = Vector3(40, 0, 40)
	p.face_point(enemy.global_position)
	enemy.face_point(p.global_position)
	if id == "salvage_claw":
		enemy.global_position = Vector3(3.4, 0, -3.6)
		prey = Minion.new()
		prey.configure("cannon", Game.TEAM_RED)
		add_child(prey)
		prey.global_position = Vector3(1.8, 0, 0)
	elif call_in and id != "reveal":
		p.global_position = Vector3(-6.0, 0, 2.0)
		ally.global_position = Vector3(-7.0, 0, -1.0)
		enemy.global_position = Vector3(1.2, 0, 1.2) if id == "rail" else Vector3(6.0, 0, 0)
	elif id == "relay_transit":
		p.global_position = Vector3(-2.6, 0, 0.6)
		ally.global_position = Vector3(40, 0, 40)
		enemy.global_position = Vector3(-40, 0, 40)
		prey = Minion.new()
		prey.configure("melee", Game.TEAM_BLUE)
		add_child(prey)
		prey.global_position = Vector3(2.8, 0, -1.6)
	await _frames(12)
	var life := 1.4
	if call_in:
		life = _call_in(id, enemy)
	else:
		var s: SpellData = load("res://data/spells/%s.tres" % id)
		p.set_spells([s])
		Game.match_time = 600.0
		var aim: Vector3 = prey.global_position if prey != null else enemy.global_position
		if s.kind == "blink":
			aim = Vector3(1.6, 0, 1.6)
			enemy.global_position = Vector3(3.4, 0, -2.4)
		elif s.kind == "revive":
			p.alive = false
		elif s.kind == "transit":
			life = s.delay + 1.2
		elif s.kind == "haste":
			life = 1.6
			p.order_move(Vector3(6, 0, 0))
		if not p.use_spell(0, aim):
			print("%s did not go off: %s" % [id, p.last_spell_error])
	if _last > 0.0:
		life = _last
	var row: Array = []
	var at := 2
	await _frames(2)
	for i in _cols:
		var want := roundi(lerpf(2.0, life * 30.0, pow(float(i) / (_cols - 1), 0.85)))
		while at < want:
			await _frames(1)
			at += 1
			_during(id, at)
			if _frames_too:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg("%s/%s_%03d.jpg" % [_out, id, at], 0.92)
		await RenderingServer.frame_post_draw
		row.append(get_viewport().get_texture().get_image())
	for n in get_tree().get_nodes_in_group("ability_fx"):
		n.queue_free()
	for u in [p, ally, enemy, prey, _stood]:
		if is_instance_valid(u):
			u.queue_free()
	_stood = null
	await _frames(20)
	var sheet := Image.create(_view.x * _cols, _view.y, false, Image.FORMAT_RGB8)
	for x in _cols:
		row[x].convert(Image.FORMAT_RGB8)
		sheet.blit_rect(row[x], Rect2i(Vector2i.ZERO, _view), Vector2i(x, 0) * _view)
	sheet.save_png("%s/%s.png" % [_out, id])
	print("wrote %s/%s.png" % [_out, id])


## What a call leaves standing: the pod, or the walker.
var _stood: Node3D


## Starts an Ordnance call the way FxDirector does. Returns how long to film.
func _call_in(id: String, enemy) -> float:
	match id:
		"recon":
			CalldownFx.recon_sweep(Vector3(-16, 0, 6), Vector3(16, 0, -6), 3.0, 60.0)
			return 3.6
		"reveal":
			CalldownFx.reveal_mark(enemy, 4.0)
			return 3.0
		"pod":
			CalldownFx.pod_fall(Vector3.ZERO, 2.0)
			return 5.4
		"rail":
			CalldownFx.rail_warn(Vector3.ZERO, 5.0, 2.5)
			return 6.0
		_:
			CalldownFx.walker_drop(Vector3.ZERO, 2.5, Game.team_color(Game.TEAM_BLUE))
			return 6.4


## The later moments of a call, `at` frames in (30 a second).
func _during(id: String, at: int) -> void:
	match "%s %d" % [id, at]:
		"pod 60":
			CalldownFx.pod_land(Vector3.ZERO, 3.0)
			_stood = CalldownFx.pod_model(Game.team_color(Game.TEAM_BLUE))
			add_child(_stood)
		"pod 108":
			CalldownFx.pod_open(_stood)
		"pod 135":
			_stood.hide()
			CalldownFx.pod_break(Vector3.ZERO)
		"rail 75":
			CalldownFx.rail_hit(Vector3.ZERO, 5.0, 3.0)
		"walker 75":
			_stood = CalldownFx.walker_model(Game.team_color(Game.TEAM_BLUE))
			add_child(_stood)
		"walker 95", "walker 113":
			CalldownFx.walker_step(_stood)
		"walker 122":
			CalldownFx.walker_fire(_stood)
		"walker 150":
			CalldownFx.walker_death(_stood, self)
