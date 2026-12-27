extends Node3D
## Film strips of recalls, departures, arrivals, deaths and Reactor Module
## cues on a bare deck, lit like a match (the stage of voyager_fx_stage.gd):
##   xvfb-run -a godot --path . --audio-driver Dummy --rendering-driver vulkan \
##     --fixed-fps 30 res://tests/moment_stage.tscn -- what=death names=rime,bloom out=/tmp/fx
## Writes <what>.jpg: a row per Voyager (or Module) and a column per moment.
## what= is recall, leave (the last of a recall, then gone), depart, arrive,
## fizzle, transit, death, levelup, rank, respawn or reactor.
## names= are Voyager ids, or higher tier skins' ids; for reactor, Module ids (all of them by default).
## names=recall, depart or death picks one Voyager per form.
## riding=on puts Sharkbite on Jarvis first.
## view=enemy films it as the other team sees it.
## at= changes the moments (seconds, or shares of the recall's charge).
## level= sets the level, for a Flagship skin's forms.
## size=960x540 is how big each picture is.
## frames=on saves every frame as <what>_<name>_000.jpg instead, for a video.

const MOMENTS := {"recall": [0.05, 0.35, 0.65, 0.97], "transit": [0.05, 0.35, 0.65, 0.97], "leave": [1.0, 2.35, 2.6, 2.9, 3.4],
	"depart": [0.04, 0.14, 0.27, 0.4, 0.6, 0.85], "arrive": [0.05, 0.15, 0.3, 0.5, 0.75], "fizzle": [0.05, 0.4, 0.55, 0.8],
	"death": [0.12, 0.5, 1.0, 1.42, 1.55, 1.8, 2.15], "reactor": [0.07, 0.2, 0.4, 0.7],
	"levelup": [0.07, 0.2, 0.36, 0.5, 0.75, 1.05], "rank": [0.07, 0.2, 0.36, 0.55, 0.8], "respawn": [0.07, 0.25, 0.5, 0.62, 0.8, 1.15]}
## Modules that act on an enemy (the others on an ally), and the reach of some.
const ON_ENEMY := ["afterburner", "clean_exit", "lone_signal", "grinder", "overload", "long_fuse", "mana_furnace", "sweet_spot", "decoy_beacon", "perimeter"]
const REACH := {"go_signal": 5.0, "signal_boost": 6.0, "power_share": 6.0}

var _out := "user://moment_stage"
var _what := "recall"
## Size of one picture.
var _view := Vector2i(480, 400)
var _names: PackedStringArray = []
var _at: Array = []
var _all_frames := false
var _enemy_view := false
var _riding := false
var _level := 0
var _main: Node
## The Voyagers the Modules are shown on, kept from one to the next.
var _cast := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("what="):
			_what = a.substr(5)
		elif a.begins_with("names="):
			_names = a.substr(6).split(",")
		elif a.begins_with("at="):
			_at = Array(a.substr(3).split(",")).map(func(s: String) -> float: return s.to_float())
		elif a == "riding=on":
			_riding = true
		elif a == "view=enemy":
			_enemy_view = true
		elif a.begins_with("level="):
			_level = a.substr(6).to_int()
		elif a.begins_with("size="):
			_view = Vector2i(a.get_slice("=", 1).get_slice("x", 0).to_int(), a.get_slice("x", 1).to_int())
		elif a == "frames=on":
			_all_frames = true
	DirAccess.make_dir_recursive_absolute(_out)
	get_window().size = _view
	if _at.is_empty():
		_at = MOMENTS[_what]
	_pick_names()
	Game.reset()
	Game.world = self
	_build_deck()
	FxDirector.attach(self)
	var rows := []
	for id in _names:
		rows.append(await _film(id))
		print("%s %s filmed" % [_what, id])
	if not _all_frames:
		_save(rows)
	get_tree().quit()


func _exit_tree() -> void:
	if _main != null:
		_main.free()


## names=<a list of forms> stands for the first Voyager with each form.
func _pick_names() -> void:
	if _what == "reactor" and _names.is_empty():
		for o: ReactorPageOption in ReactorPage.rules().options:
			if ResourceLoader.exists("res://art/reactor/%s.png" % o.id):
				_names.append(o.id)
		return
	var col := {"recall": 0, "depart": 1, "death": 2}
	if _names.is_empty():
		_names = [_what if col.has(_what) else "recall"]
	if not col.has(_names[0]):
		return
	var i: int = col[_names[0]]
	var out: PackedStringArray = []
	for form: String in [VoyagerMoments.CHANNELS, VoyagerMoments.DEPARTS, VoyagerMoments.DEATHS][i]:
		for id: String in VoyagerMoments.STYLES:
			if VoyagerMoments.STYLES[id][i] == form:
				out.append(id)
				break
	_names = out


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
	cam.fov = 50.0
	add_child(cam)
	var near := 0.95 if _what == "reactor" else 0.72
	cam.global_position = Vector3(0, 6.6, 6.2) * near
	cam.look_at(Vector3(0, 0.75, 0))
	cam.make_current()
	Game.camera = cam


func _voyager(id: String, team: int, at: Vector3) -> Champion:
	if _cast.has(id):
		return _cast[id]
	var c := Champion.new()
	if VoyagerSkins.catalog().has(id):
		c.set_meta("skin", id)
		id = VoyagerSkins.catalog()[id].voyager
	c.apply_data(load("res://data/%s.tres" % id), team)
	add_child(c)
	c.global_position = at
	c.spawn_point = Vector3(40, 0, 40)
	if _level > 0:
		c.level = _level
	if _what == "reactor":
		_cast[id] = c
	return c


## Lets `secs` pass, drawing nothing unless every frame is wanted.
func _pass(secs: float, id: String, n: Array) -> void:
	RenderingServer.render_loop_enabled = _all_frames
	for i in maxi(roundi(secs * 30.0), 1):
		await get_tree().process_frame
		if _all_frames:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%s_%s_%03d.jpg" % [_out, _what, id, n[0]], 0.92)
			n[0] += 1
	RenderingServer.render_loop_enabled = true


func _film(id: String) -> Array:
	var c := _voyager("strafe" if _what == "reactor" else id, Game.TEAM_BLUE, Vector3(-1.4, 0, 0) if _what == "reactor" else Vector3.ZERO)
	Game.player = c
	if _enemy_view:
		# Someone on the other side is watching.
		Game.player = _voyager("rivet", Game.TEAM_RED, Vector3(20, 0, 20))
	AbilityFx.viewer_team = Game.player.team
	c.face_point(Vector3(2.0, 0, 3.0))
	var others := []
	if _what == "reactor":
		others.append(_voyager("bloom" if id in ON_ENEMY else "rivet", Game.TEAM_RED if id in ON_ENEMY else Game.TEAM_BLUE, Vector3(1.7, 0, 0)))
		for o in _cast.values():
			if o != c:
				o.global_position = Vector3(1.7, 0, 0) if o == others[0] else Vector3(25, 0, 25)
				o.stop()
	elif _what == "death":
		others.append(_voyager("bloom", Game.TEAM_RED, Vector3(12, 0, 0)))
	var n := [0]
	RenderingServer.render_loop_enabled = false
	if _riding and c.shark != null:
		c.shark.surface(c)
		for i in 45:
			await get_tree().process_frame
	for i in 14:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	var secs := 1.0
	var fx := c.get_node("RecallFx") as RecallFx
	match _what:
		"recall", "fizzle":
			c.start_recall()
			secs = c.recall_duration()
		"leave":
			c.start_recall()
			c.recall_left = 2.4
		"transit":
			fx.begin_teleport("transit", 4.0)
			secs = 4.0
		"depart":
			RecallFx.depart({"unit": c, "x": 0.0, "z": 0.0})
			c.visible = false
		"arrive":
			RecallFx.arrive({"unit": c, "x": 0.0, "z": 0.0})
		"death":
			c.passive_cooldown_left = 99.0  # Tardigrade would dry up instead of dying
			c.take_damage(99999.0, others[0], Unit.DMG_TRUE)
		"levelup":
			MomentFx.level_up(c)
		"rank":
			MomentFx.rank_learned(c, "Q")
		"respawn":
			MomentFx.respawn(c)
		"reactor":
			ReactorFx._last.clear()
			Game.emit_fx("reactor", c, null, {"id": id, "target": others[0], "r": REACH.get(id, 0.0), "d": 3.0})
	var share := _what in ["recall", "transit"]
	var row := []
	var now := 0.0
	for t: float in _at:
		var due: float = t * secs if share else t
		if _what == "fizzle" and t > 0.45 and c.is_recalling():
			c.cancel_recall()
		await _pass(due - now, id, n)
		now = due
		if not _all_frames:
			await RenderingServer.frame_post_draw
			var shot := get_viewport().get_texture().get_image()
			shot.convert(Image.FORMAT_RGB8)
			row.append(shot)
	if _enemy_view:
		others.append(Game.player)
	for f in get_tree().get_nodes_in_group("ability_fx"):
		f.queue_free()
	for o in [c] + others:
		if _cast.is_empty():
			o.queue_free()
	RenderingServer.render_loop_enabled = false
	for i in 8:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	return row


func _save(rows: Array) -> void:
	var sheet := Image.create(_view.x * _at.size(), _view.y * rows.size(), false, Image.FORMAT_RGB8)
	for y in rows.size():
		for x in _at.size():
			sheet.blit_rect(rows[y][x], Rect2i(Vector2i.ZERO, _view), Vector2i(x, y) * _view)
	sheet.save_jpg("%s/%s.jpg" % [_out, _what], 0.9)
	print("wrote %s/%s.jpg" % [_out, _what])
