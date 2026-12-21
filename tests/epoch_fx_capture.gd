extends Node
## Captures Epoch's effects (visuals/epoch_fx.gd, epoch_clock.gd) to one
## contact sheet, so they can be reviewed without playing. Works before
## data/epoch.tres exists: a stand-in Voyager plays Epoch and the effects
## are called directly with the same events the simulation sends. Needs a
## window (it doesn't run with --headless). From the project folder:
##   godot --path . res://tests/epoch_fx_capture.tscn -- out=/tmp/epoch_fx
## Writes <out>/epoch_fx.png, then quits.

const TILE := Vector2i(520, 325)
const SHOT := Vector2i(1040, 650)
const CENTER := Vector3(-4.0, 0.0, 0.0)
const COLS := 4

var _out := "user://epoch_fx"
var _cam: Camera3D
var _label: Label
var _tiles: Array = []


## Stands in for an AreaEffect (Wind Up): what wind_up_dial reads.
class FakeArea extends Node3D:
	var radius := 2.6
	var delay := 0.6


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
	Game.picked_champion = load("res://data/corona.tres")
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
	_cam.global_position = CENTER + Vector3(0, 7.5, 7.0)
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
	_put(enemy, CENTER + Vector3(1.2, 0, 0))
	_put(enemy2, CENTER + Vector3(1.8, 0, 2.2))
	for u in [p, enemy, enemy2]:
		u.stun_time = 999.0
		u.move_target = null
		u.attack_target = null
	p.face_point(enemy.global_position)
	await _wait(0.5)

	# 1. Basic attack bolt in flight.
	var shot := Node3D.new()
	main.add_child(shot)
	shot.global_position = CENTER + Vector3(-0.2, 1.1, 0)
	var bolt := EpochFx.attack_bolt(shot)
	bolt.basis = Basis.looking_at(Vector3(1, 0, 0), Vector3.UP)
	await _wait(0.1)
	await _tile("Basic attack (clock-hand bolt)")
	shot.queue_free()
	EpochFx.attack_hit(enemy)
	await _wait(0.06)
	await _tile("Basic attack hit (tick flash)")

	# 2. Clocks: a fresh clock, then chimes II to IV, then the last second.
	EpochFx.clock_set(p, enemy, 3.0, 1)
	await _wait(0.5)
	await _tile("Clock set (3 s, I)")
	EpochFx.clock_set(p, enemy, 4.0, 2)
	EpochFx.clock_set(p, enemy2, 5.5, 4)
	await _wait(0.12)
	await _tile("Wind notch (II) and a full clock (IV)")
	EpochFx.clock_set(p, enemy, 0.8, 3)
	await _wait(0.25)
	await _tile("Last second flashing (III)")
	# 3. Strikes: 1 chime, then 4.
	EpochFx.strike(p, enemy, 3)
	await _wait(0.12)
	await _tile("Strike, 3 chimes (bell burst)")
	await _wait(0.4)
	EpochFx.strike(p, enemy2, 4)
	await _wait(0.18)
	await _tile("Strike, 4 chimes")
	await _wait(1.2)

	# 4. Second Hand head.
	var q := Node3D.new()
	main.add_child(q)
	q.global_position = CENTER + Vector3(0, 1.1, 0)
	var head := Node3D.new()
	q.add_child(head)
	head.rotation.y = PI * 0.5
	EpochFx.second_hand_head(head, FxCatalog.recipe("epoch:Q"), 0.75)
	await _wait(0.12)
	await _tile("Second Hand (spinning hand)")
	q.queue_free()

	# 5. Wind Up dial mid-delay and landing.
	var area := FakeArea.new()
	main.add_child(area)
	area.global_position = CENTER + Vector3(2.0, 0, 0.5)
	var tel := Node3D.new()
	area.add_child(tel)
	var dm := AbilityFx.ground_decal(tel, Vector3.ZERO, FxCatalog.recipe("epoch:W"), area.radius, AbilityFx.DAMAGE_EDGE, "spokes")
	AbilityFx.mark_zone(dm, 1, null)
	dm.set_shader_parameter("progress", 0.5)
	EpochFx.wind_up_dial(tel, area)
	await _wait(0.33)
	await _tile("Wind Up dial (hand sweeping)")
	tel.queue_free()
	EpochFx.wind_up_land(area)
	await _wait(0.1)
	await _tile("Wind Up lands (dial pulse)")
	await _wait(0.8)
	area.queue_free()

	# 6. Leap Second.
	EpochFx.leap_second(p, {"rng": 5.0}, p.global_position + Vector3(5, 0, 1.5), FxCatalog.recipe("epoch:E"))
	await _frames(2)
	await _tile("Leap Second (frozen frame, :60, tock)")
	await _wait(0.8)

	# 7. Midnight: halo, reach ring, clocks swinging to twelve, columns.
	_cam.global_position = CENTER + Vector3(0, 13.0, 12.0)
	_cam.look_at(CENTER + Vector3(0, 0.6, 0))
	EpochFx.clock_set(p, enemy, 4.0, 2)
	EpochFx.clock_set(p, enemy2, 2.5, 3)
	await _wait(0.2)
	EpochFx.midnight(p, 13.0, 1.0, FxCatalog.recipe("epoch:R"))
	await _wait(0.6)
	await _tile("Midnight (halo, ring, clocks to 12)")
	await _wait(0.4)
	EpochFx.strike(p, enemy, 2, 2.0)
	EpochFx.strike(p, enemy2, 3, 2.0)
	await _wait(0.15)
	await _tile("Midnight strikes (columns)")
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
	var path := _out.path_join("epoch_fx.png")
	sheet.save_png(path)
	print("wrote %s" % path)
