extends Node
## Captures Truss's Arc Turret bolt (visuals/truss_fx.gd) to one contact
## sheet: the turret idle, a bolt leaving the emitter, in flight, landing,
## and the head tracking a target that moves. Bolts go through Game.emit_fx,
## the same path as a real shot (and as an online client's puppet). Needs a
## window (it doesn't run with --headless). From the project folder:
##   godot --path . res://tests/truss_bolt_fx_capture.tscn -- out=/tmp/truss_bolt
## Writes <out>/truss_bolt_fx.png, then quits.

const TILE := Vector2i(520, 325)
const SHOT := Vector2i(1040, 650)
const CENTER := Vector3(-14.0, 0.0, 3.0)
const COLS := 3

var _out := "user://truss_bolt"
var _cam: Camera3D
var _label: Label
var _tiles: Array = []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _run() -> void:
	reparent(get_tree().root)
	var truss: ChampionData = load("res://data/truss.tres")
	Game.picked_champion = truss
	Game.picked_team_size = 2
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(6)
	for _i in 3000:
		if Game.player != null and Game.units.size() > 4:
			break
		await get_tree().process_frame
	await _frames(30)
	var main := get_tree().current_scene
	for n in main.get_children():
		if n is BotAI:
			n.process_mode = Node.PROCESS_MODE_DISABLED
		elif n is CanvasLayer:
			n.visible = false
		elif n is FogOverlay:
			n.visible = false
	Game.vision = null
	_cam = Camera3D.new()
	_cam.fov = 50.0
	main.add_child(_cam)
	_cam.global_position = CENTER + Vector3(-0.4, 6.4, 5.6)
	_cam.look_at(CENTER + Vector3(-0.4, 0.5, 0))
	_cam.make_current()
	Game.camera = _cam
	var layer := CanvasLayer.new()
	layer.layer = 50
	main.add_child(layer)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 26)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 8)
	layer.add_child(_label)
	_label.position = Vector2(_crop_rect().position) + Vector2(14, 8)
	var p = Game.player
	var enemy = null
	for u in Game.units:
		if u.is_champion and u.team != p.team and enemy == null:
			enemy = u
	for u in Game.units:
		if (u.is_champion and u != enemy) or u is Minion:
			_put(u, Vector3(60, 0, 60))
	_put(enemy, CENTER + Vector3(2.0, 0, 0.6))
	# Nothing else shoots: towers and turrets stand down, the target can't die.
	for u in Game.units:
		if u.is_structure:
			u.process_mode = Node.PROCESS_MODE_DISABLED
	enemy.armor = 1.0e6
	enemy.energy_resist = 1.0e6
	enemy.stun_time = 999.0
	enemy.move_target = null
	enemy.attack_target = null
	p.stun_time = 999.0

	var t := TrussBuild.new()
	t.configure(p.team, "turret", 320.0)
	t.maker = p
	t.ability = truss.abilities[0]
	t.position = Game.world.to_local(CENTER + Vector3(-1.6, 0, 0))
	Game.world.add_child(t)
	await _frames(2)
	t.built = true
	t.set("_fire_left", 1.0e9)  # the capture fires by hand
	await _wait(1.2)
	await _tile("Idle, no target (scanning)")

	# Slow time for the shot so each moment lands on a frame.
	Engine.time_scale = 0.1
	Game.emit_fx("truss_bolt", t, enemy.global_position, {"target": enemy, "ability": t.ability, "source": p})
	await _wait(0.03)
	await _tile("Bolt leaves the emitter")
	await _wait(0.07)
	await _tile("Bolt in flight")
	await _wait(0.09)
	await _tile("Bolt lands")
	Engine.time_scale = 1.0
	await _wait(0.6)

	# Keep firing while the target walks around the turret.
	for step in 6:
		var ang := 0.2 - step * 0.2
		_put(enemy, CENTER + Vector3(-1.6, 0, 0) + Vector3(cos(ang), 0, sin(ang)) * 3.0)
		Game.emit_fx("truss_bolt", t, enemy.global_position, {"target": enemy, "ability": t.ability, "source": p})
		await _wait(0.5)
	await _tile("Target moved: head tracks it")
	_put(enemy, CENTER + Vector3(-1.6, 0, 0) + Vector3(-0.4, 0, 2.2))
	await _wait(0.45)
	await _tile("Target runs past: head swings to follow")
	_sheet()
	get_tree().quit()


func _put(u, at: Vector3) -> void:
	u.global_position = Vector3(at.x, u.global_position.y, at.z)
	if "_last_pos" in u:
		u._last_pos = u.global_position


func _crop_rect() -> Rect2i:
	var size := get_viewport().get_visible_rect().size
	var c := Vector2i(int(size.x / 2), int(size.y / 2))
	return Rect2i(c - SHOT / 2, SHOT)


func _tile(caption: String) -> void:
	_label.text = caption
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var tile := img.get_region(_crop_rect())
	tile.resize(TILE.x, TILE.y, Image.INTERPOLATE_BILINEAR)
	_tiles.append(tile)


func _sheet() -> void:
	var rows := int(ceil(_tiles.size() / float(COLS)))
	var sheet := Image.create(TILE.x * COLS, TILE.y * rows, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.05, 0.05, 0.08))
	for i in _tiles.size():
		var t: Image = _tiles[i]
		t.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(t, Rect2i(Vector2i.ZERO, TILE), Vector2i((i % COLS) * TILE.x, (i / COLS) * TILE.y))
	var path := _out.path_join("truss_bolt_fx.png")
	sheet.save_png(path)
	print("wrote %s" % path)
