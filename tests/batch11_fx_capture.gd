extends Node
## Captures the effects of Sapper, Gemini, Airlock, Launchpad and Flyby
## (visuals/<id>_fx.gd) to one contact sheet, so they can be reviewed
## without playing. A stand-in Voyager plays each one and the effects get
## the same events their kits send. Needs a window (it doesn't run with
## --headless). From the project folder:
##   godot --path . res://tests/batch11_fx_capture.tscn -- out=/tmp/batch11_fx
## Writes <out>/batch11_fx.png, then quits.

const TILE := Vector2i(520, 325)
const SHOT := Vector2i(1040, 650)
const CENTER := Vector3(-4.0, 0.0, 0.0)
const COLS := 4

var _out := "user://batch11_fx"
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
	Game.picked_champion = load("res://data/regolith.tres")
	Game.picked_team_size = 2
	get_tree().change_scene_to_file("res://main.tscn")
	# main.tscn loads in steps: wait until the player's Voyager exists.
	for i in 600:
		await _frames(1)
		if Game.player != null and is_instance_valid(Game.player):
			break
	await _frames(6)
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
	_cam.global_position = CENTER + Vector3(0, 8.5, 8.0)
	_cam.look_at(CENTER + Vector3(0, 0.6, 0))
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
	var enemy2 = null
	for u in Game.units:
		if u.is_champion and u.team != p.team:
			if enemy == null:
				enemy = u
			elif enemy2 == null:
				enemy2 = u
	for u in Game.units:
		if u.is_champion and u != p and u != enemy and u != enemy2:
			_put(u, Vector3(40, 0, 40))
	_put(p, CENTER + Vector3(-2.5, 0, 0))
	_put(enemy, CENTER + Vector3(1.5, 0, 0))
	_put(enemy2, CENTER + Vector3(2.0, 0, 2.2))
	for u in [p, enemy, enemy2]:
		u.stun_time = 999.0
		u.move_target = null
		u.attack_target = null
	p.face_point(enemy.global_position)
	await _wait(0.5)
	var o: Vector3 = p.global_position
	o.y = 0.0
	var e1: Vector3 = enemy.global_position
	e1.y = 0.0

	# Sapper.
	var srec := FxCatalog.recipe("passive:sapper")
	SapperFx.on_passive({"st": "passive:sapper", "pe": "charge_stuck", "tgt": enemy, "dur": 2.0}, p)
	SapperFx.on_passive({"st": "passive:sapper", "pe": "demo_plant", "tgt": enemy2, "dur": 3.0}, p)
	await _wait(0.6)
	SapperFx.on_passive({"st": "passive:sapper", "pe": "demo_tick", "tgt": enemy2, "dur": 1.6}, p)
	await _wait(0.1)
	await _tile("Sapper: stuck charge + Demolition fuse")
	await _wait(1.4)
	SapperFx.on_passive({"st": "passive:sapper", "pe": "cone_blow", "px": o.x + 2.0, "pz": o.z}, p)
	await _wait(0.12)
	await _tile("Sapper: Shaped Charge cone")
	await _wait(1.0)
	SapperFx.on_passive({"st": "passive:sapper", "pe": "demo_blow", "tgt": enemy2}, p)
	await _wait(0.12)
	await _tile("Sapper: Demolition blast")
	await _wait(1.5)

	# Gemini.
	GeminiFx.crossover(p, 1)
	GeminiFx.on_passive({"st": "passive:gemini", "pe": "copilot", "tgt": enemy, "n": 0}, p)
	await _wait(0.1)
	await _tile("Gemini: Crossover + Co-Pilot bolt")
	await _wait(0.6)
	GeminiFx.on_passive({"st": "passive:gemini", "pe": "undock", "tgt": enemy2, "dur": 3.0}, p)
	GeminiFx.on_passive({"st": "passive:gemini", "pe": "copilot", "tgt": enemy, "n": 1}, p)
	await _wait(0.15)
	await _tile("Gemini: Undock link + slash")
	await _wait(0.5)
	GeminiFx.on_passive({"st": "passive:gemini", "pe": "rejoin", "px": e1.x, "pz": e1.z}, p)
	await _wait(0.12)
	await _tile("Gemini: Rejoin")
	await _wait(1.0)

	# Airlock.
	AirlockFx.on_passive({"st": "passive:airlock", "pe": "vent_blast", "tgt": enemy, "r": 4.0}, p)
	await _wait(0.15)
	await _tile("Airlock: Overpressure")
	await _wait(1.0)
	var mid := (o + e1) * 0.5
	AirlockFx.on_passive({"st": "passive:airlock", "pe": "door_close", "px": mid.x, "pz": mid.z, "r": 4.0, "dur": 2.0}, p)
	await _wait(0.5)
	await _tile("Airlock: Outer Door")
	await _wait(0.9)
	await _tile("Airlock: Outer Door (last second)")
	await _wait(0.6)
	AirlockFx.on_passive({"st": "passive:airlock", "pe": "door_open", "px": mid.x, "pz": mid.z, "r": 4.0}, p)
	await _wait(0.1)
	await _tile("Airlock: door opens")
	await _wait(1.2)

	# Launchpad.
	LaunchpadFx.on_passive({"st": "passive:launchpad", "pe": "countdown", "dur": 1.0, "r": 5.0}, p)
	await _wait(0.6)
	await _tile("Launchpad: Go for Launch countdown")
	await _wait(0.45)
	LaunchpadFx.on_passive({"st": "passive:launchpad", "pe": "liftoff", "tgt": p, "dur": 1.25}, p)
	await _wait(0.2)
	await _tile("Launchpad: liftoff")
	await _wait(1.2)
	LaunchpadFx.on_passive({"st": "passive:launchpad", "pe": "touchdown", "px": e1.x, "pz": e1.z, "r": 4.0}, p)
	LaunchpadFx.on_passive({"st": "passive:launchpad", "pe": "pad_land", "tgt": p}, p)
	await _wait(0.15)
	await _tile("Launchpad: Touchdown")
	await _wait(1.3)

	# Flyby.
	FlybyFx.on_passive({"st": "passive:flyby", "pe": "assist", "tgt": enemy}, p)
	FlybyFx.on_passive({"st": "passive:flyby", "pe": "orbit_loop", "tgt": enemy2, "dur": 0.6}, p)
	await _wait(0.25)
	await _tile("Flyby: Gravity Assist + orbit loop")
	await _wait(0.6)
	FlybyFx.on_passive({"st": "passive:flyby", "pe": "kick", "tgt": enemy, "dur": 0.5, "px": e1.x + 5.0, "pz": e1.z}, p)
	await _wait(0.15)
	await _tile("Flyby: Escape Velocity kick")
	await _wait(0.5)
	FlybyFx.on_passive({"st": "passive:flyby", "pe": "kick_land", "tgt": enemy, "wall": true}, p)
	FlybyFx.on_passive({"st": "passive:flyby", "pe": "kick_hit", "tgt": enemy2}, p)
	await _wait(0.12)
	await _tile("Flyby: wall landing + bowled hit")
	await _wait(0.6)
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
	var path := _out.path_join("batch11_fx.png")
	sheet.save_png(path)
	print("wrote %s" % path)
