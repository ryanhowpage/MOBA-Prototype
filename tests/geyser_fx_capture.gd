extends Node
## Captures Geyser's effects (visuals/geyser_fx.gd) to one contact sheet, so
## they can be reviewed without playing. Works before data/geyser.tres
## exists: a stand-in Voyager plays Geyser and the effects are called
## directly with the same events the kit sends. Needs a window (it doesn't
## run with --headless). From the project folder:
##   godot --path . res://tests/geyser_fx_capture.tscn -- out=/tmp/geyser_fx
## Writes <out>/geyser_fx.png, then quits.

const TILE := Vector2i(520, 325)
const SHOT := Vector2i(1040, 650)
const CENTER := Vector3(-4.0, 0.0, 0.0)
const COLS := 4

var _out := "user://geyser_fx"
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
	Game.picked_champion = load("res://data/geyser.tres") if ResourceLoader.exists("res://data/geyser.tres") else load("res://data/regolith.tres")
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
	var rec := FxCatalog.recipe("passive:geyser")
	var o: Vector3 = p.global_position
	o.y = 0.0

	# 1. Thin Crust: crack warning mid-delay, then the eruption.
	var spot := CENTER + Vector3(1.5, 0, 0)
	GeyserFx.crack(spot, 1.5, 1.25, rec)
	await _wait(0.7)
	await _tile("Thin Crust crack (warning)")
	await _wait(0.55)
	GeyserFx.erupt(spot, 1.5, rec, 1.0)
	await _wait(0.12)
	await _tile("Thin Crust eruption")
	await _wait(1.0)

	# 2. Crackline: the warning line, then the steam wall.
	GeyserFx.leg_slam(p, FxCatalog.recipe("geyser:Q"), 1.0)
	var far := o + Vector3(8, 0, 0)
	GeyserFx.crackline(o, far, 1.5, 1.0, rec)
	await _wait(0.5)
	await _tile("Crackline (warning line)")
	await _wait(0.5)
	GeyserFx.steam_wall(o, far, 1.5, rec)
	await _wait(0.15)
	await _tile("Crackline erupts (steam wall)")
	await _wait(1.2)

	# 3. Steam Mantle.
	GeyserFx.steam_mantle(p, FxCatalog.recipe("geyser:W"), 3.0)
	await _wait(0.25)
	await _tile("Steam Mantle (dome, scald ring)")
	await _wait(1.0)
	await _tile("Steam Mantle (held)")
	await _wait(2.0)

	# 4. Blowhole: jet at take-off and the landing marker, then the landing.
	var dest := o + Vector3(4, 0, 0)
	GeyserFx.jet(p, dest, 0.75, rec)
	await _wait(0.2)
	await _tile("Blowhole take-off (steam jet)")
	await _wait(0.55)
	GeyserFx.land(dest, 1.5, rec)
	await _wait(0.1)
	await _tile("Blowhole landing (frost ring)")
	await _wait(1.0)

	# 5. Cryovolcano: the zone, then rings 1, 2 and 3.
	_cam.global_position = CENTER + Vector3(0, 14.0, 13.0)
	_cam.look_at(CENTER + Vector3(0, 0.6, 0))
	var c := CENTER + Vector3(1.0, 0, 0)
	GeyserFx.volcano(c, 6.0, 1.5, rec)
	await _wait(0.4)
	await _tile("Cryovolcano zone (warning)")
	await _wait(0.1)
	GeyserFx.ring(c, 0.0, 2.0, rec)
	await _wait(0.12)
	await _tile("Cryovolcano ring 1")
	await _wait(0.38)
	GeyserFx.ring(c, 2.0, 4.0, rec)
	await _wait(0.12)
	await _tile("Cryovolcano ring 2")
	await _wait(0.38)
	GeyserFx.ring(c, 4.0, 6.0, rec)
	await _wait(0.12)
	await _tile("Cryovolcano ring 3")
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
	var path := _out.path_join("geyser_fx.png")
	sheet.save_png(path)
	print("wrote %s" % path)
