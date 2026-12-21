extends Node
## Captures Null's Event Void (data/null.tres R) to one contact sheet: a
## 4-charge Event Horizon burst (each take-off and landing, the charge shards,
## the horizon closing on the last charge) and a Quick Collapse recast. Casts
## go through Champion.cast, the same path as a real game. Needs a window (it
## doesn't run with --headless). From the project folder:
##   godot --path . res://tests/null_fx_capture.tscn -- out=/tmp/null_fx
## Writes <out>/null_fx.png, then quits.

const TILE := Vector2i(520, 325)
const SHOT := Vector2i(1040, 650)
const CENTER := Vector3(-14.0, 0.0, 3.0)
const COLS := 4

var _out := "user://null_fx"
var _cam: Camera3D
var _label: Label
var _tiles: Array = []
var _null: Champion
var _enemy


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
	get_tree().current_scene = null
	reparent(get_tree().root)
	Game.picked_champion = load("res://data/null.tres")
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
	_cam.global_position = CENTER + Vector3(0, 9.5, 8.5)
	_cam.look_at(CENTER + Vector3(0, 0.5, 0))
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
	_null = Game.player
	for u in Game.units:
		if u.is_champion and u.team != _null.team and _enemy == null:
			_enemy = u
	for u in Game.units:
		if (u.is_champion and u != _enemy and u != _null) or u is Minion:
			_put(u, Vector3(60, 0, 60))
	for u in Game.units:
		if u.is_structure:
			u.process_mode = Node.PROCESS_MODE_DISABLED
	_enemy.max_hp = 1.0e6
	_enemy.hp = 1.0e6
	_enemy.stun_time = 999.0
	_enemy.move_target = null
	_enemy.attack_target = null
	_put(_enemy, CENTER)

	# Rank 3 with Event Horizon: four charges.
	_arm(3, {"charges": 1})
	_put(_null, CENTER + Vector3(-3.0, 0, 0))
	await _wait(0.5)
	await _tile("Ready: rank 3 + Event Horizon (4 charges)")
	var sides := [Vector3(3.0, 0, 0.6), Vector3(-3.0, 0, -0.6), Vector3(3.0, 0, -0.6), Vector3(-3.0, 0, 0.6)]
	for i in 4:
		# Slow motion: waits below are game seconds.
		Engine.time_scale = 0.25
		_null.cast("R", CENTER + sides[i])
		await _wait(0.03)
		await _tile("Charge %d of 4: take-off" % (i + 1))
		await _wait(0.22)
		await _tile("Charge %d of 4: landing%s" % [i + 1, ", horizon slams shut" if i == 3 else ""])
		Engine.time_scale = 1.0
		if i == 0:
			await _wait(0.5)
			await _tile("3 charges left orbit Null")
			await _wait(0.3)
		elif i < 3:
			await _wait(1.0)
	Engine.time_scale = 0.25
	await _wait(0.2)
	await _tile("Horizon shockwave rolls out")
	Engine.time_scale = 1.0
	await _wait(1.5)

	# Quick Collapse: the second cast is free and burns white-hot.
	_arm(2, {"burst_free_recasts": true, "burst_recast_damage_mult": 0.2})
	_put(_null, CENTER + Vector3(-3.0, 0, 0))
	await _wait(0.3)
	_null.cast("R", CENTER + Vector3(3.0, 0, 0.5))
	await _wait(1.1)
	Engine.time_scale = 0.25
	_null.cast("R", CENTER + Vector3(-3.0, 0, -0.5))
	await _wait(0.03)
	await _tile("Quick Collapse recast: take-off")
	await _wait(0.22)
	await _tile("Quick Collapse recast: landing")
	Engine.time_scale = 1.0
	_sheet()
	get_tree().quit()


func _arm(rank: int, mods: Dictionary) -> void:
	_null._burst_until.clear()
	_null._burst_gap_until.clear()
	_null.cooldowns.R = 0.0
	_null.charges.erase("R")
	_null.ranks.R = rank
	_null._refresh_ability("R")
	var a: AbilityData = _null.base_abilities.R.at_rank(rank, mods)
	_null.abilities.R = a
	if a.charges > 1:
		_null.charges.R = a.charges
	_null.mana = 5000.0
	_null.max_mana = 5000.0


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
	var path := _out.path_join("null_fx.png")
	sheet.save_png(path)
	print("wrote %s" % path)
