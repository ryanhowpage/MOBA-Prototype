extends Node3D
## Films what Voyagers' bodies give off (ModelFx) on a bare deck, lit like a
## match, each from the front and the back:
##   xvfb-run -a godot --path . --audio-driver Dummy --rendering-driver vulkan \
##     --fixed-fps 30 res://tests/model_fx_stage.tscn -- ids=flashpoint,beepis out=/tmp/mfx
## They stand, walk, attack, cast Q and cast R. Writes <id>.png, a still of
## each moment; frames=on also saves <id>_000.jpg and on, 15 a second, for a video;
## clip=on keeps only the walk and R.
## fx=off shows the bodies without it; view=game uses the match's camera.

const Smoke := preload("res://tests/model_fx_smoke.gd")
const VIEW := Vector2i(960, 540)
## When each move starts, in frames, and when its still is taken.
const MOVES := [["stand", 0, 28], ["walk", 40, 74], ["attack", 88, 98], ["Q", 112, 118], ["R", 140, 152]]
const LENGTH := 176

var _out := "user://model_fx"
var _ids: PackedStringArray = []
var _frames_too := false
var _game_view := false
var _main: Node
var _cam: Camera3D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("ids="):
			_ids = a.substr(4).split(",")
		elif a == "frames=on":
			_frames_too = true
			# Two moments pass on screen in three drawn frames (front, back, and
			# the one it skips), so the shaders' clock runs slower to match.
			Engine.time_scale = 2.0 / 3.0
		elif a == "view=game":
			_game_view = true
		elif a == "fx=off":
			ModelFx.on = false
	DirAccess.make_dir_recursive_absolute(_out)
	get_window().size = VIEW
	Game.reset()
	Game.world = self
	_build_deck()
	for id in _ids:
		await _film(id)
	get_tree().quit()


func _exit_tree() -> void:
	if _main != null:
		_main.free()


## The match's own sun, tone mapping, glow and outline over a tiled deck.
func _build_deck() -> void:
	_main = preload("res://core/main.gd").new()
	_main._build_environment()
	for n in _main.get_children():
		_main.remove_child(n)
		add_child(n)
	for x in range(-8, 9):
		for z in range(-8, 9):
			var tile := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(1.94, 0.1, 1.94)
			tile.mesh = box
			tile.position = Vector3(x * 2.0, -0.05, z * 2.0)
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.25, 0.27, 0.34) if (x + z) % 2 == 0 else Color(0.22, 0.24, 0.30)
			mat.roughness = 0.9
			tile.material_override = mat
			add_child(tile)
	_cam = Camera3D.new()
	add_child(_cam)
	_cam.make_current()
	Game.camera = _cam


func _model(id: String, turn: float) -> ChampionModel:
	var m: ChampionModel = Smoke.create(id, Game.team_color(Game.TEAM_BLUE))
	add_child(m)
	m.rotation.y = turn
	if id == "sharkbite" and "ride=on" in OS.get_cmdline_user_args():
		# Up on Jarvis, whose thrusters only burn then.
		m._target = 1.0
	return m


func _film(id: String) -> void:
	var pair := [_model(id, 0.45), _model(id, PI + 0.45)]
	var stills: Array[Image] = []
	var speed := 0.0
	var walked := 0.0
	for f in LENGTH:
		var move := ""
		for mv: Array in MOVES:
			if f >= mv[1]:
				move = mv[0]
			if f == mv[1]:
				for m: ChampionModel in pair:
					if mv[0] in ["Q", "R"]:
						m.cast_key = mv[0]
						m.on_cast(Smoke.data_of(id).abilities["QWER".find(mv[0])].kind)
		speed = move_toward(speed, 3.8 if move == "walk" else 0.0, 0.6)
		walked += speed / 30.0
		var winding := move == "attack" and f < 96
		for i in 2:
			var m: ChampionModel = pair[i]
			if move == "attack" and f == 96:
				m.on_attack()
			m.position = Vector3(-0.95 + 1.9 * i, 0, 0) + Vector3(sin(0.45), 0, cos(0.45)) * walked * (1.0 - 2.0 * i)
			m.update_state(1.0 / 30.0, speed, 3.8, winding, false)
		# The two walk apart, so each half of the picture follows its own.
		await _shoot(pair, stills, f)
	var sheet := Image.create(VIEW.x * stills.size(), VIEW.y, false, Image.FORMAT_RGB8)
	for i in stills.size():
		stills[i].convert(Image.FORMAT_RGB8)
		sheet.blit_rect(stills[i], Rect2i(Vector2i.ZERO, VIEW), Vector2i(VIEW.x * i, 0))
	sheet.save_png("%s/%s.png" % [_out, id])
	print("%s filmed" % id)
	for m: ChampionModel in pair:
		m.queue_free()


func _shoot(pair: Array, stills: Array[Image], f: int) -> void:
	var still := false
	for mv: Array in MOVES:
		still = still or f == mv[2]
	# Draws only the frames it keeps (every other one for a video, 15 a second):
	# a machine without a graphics card is slow.
	var filmed := _frames_too and f % 2 == 0
	if "clip=on" in OS.get_cmdline_user_args():
		filmed = filmed and (f >= 34 and f < 64 or f >= 138 and f < 168)
	RenderingServer.render_loop_enabled = filmed or still
	if not RenderingServer.render_loop_enabled:
		await get_tree().process_frame
		return
	var pic := Image.create(VIEW.x, VIEW.y, false, Image.FORMAT_RGB8)
	for i in 2:
		var at: Vector3 = pair[i].position
		pair[i].visible = true
		pair[1 - i].visible = false  # or it stands in this one's picture
		_cam.fov = 50.0 if _game_view else 30.0
		_cam.position = at + (Vector3(0, 10.5, 7.0) if _game_view else Vector3(0, 2.9, 5.2))
		_cam.look_at(at + Vector3(0, 0.9 if _game_view else 1.15, 0))
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		var half := VIEW.x / 2
		pic.blit_rect(img, Rect2i(half / 2, 0, half, VIEW.y), Vector2i(half * i, 0))
	pair[0].visible = true
	if filmed:
		pic.save_jpg("%s/%s_%03d.jpg" % [_out, pair[0].voyager_id, f / 2], 0.92)
	if still:
		stills.append(pic)
