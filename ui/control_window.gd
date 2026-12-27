class_name ControlWindow
extends Window
## The Relay Spectator's second window: everything a caster presses, so the main
## window stays clean for OBS to capture. A list of players to follow, what the
## viewers see, the camera buttons, a map to click and the saved cameras.
## ui/spectator_hud.gd opens it and does the work; its keys work here too.

const START_SIZE := Vector2i(1600, 900)
const LOOK_EVERY := 0.25

var hud: SpectatorHud

var _rows: Array[PlayerRow] = []
var _list := VBoxContainer.new()
var _title := DarkRelay.title_label("", DarkRelay.FS_BODY, DarkRelay.TEXT_2)
var _clock := DarkRelay.title_label("", DarkRelay.FS_TITLE)
var _said := DarkRelay.label("", DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
var _auto: Button
var _free: Button
var _vision: Button
var _clean: Button
var _graph: Button
var _obs: Button
var _cameras: Array[Button] = []
var _save: Button
var _fight: Button
var _fight_who = null
var _look_left := 0.0
var _replay_panel: Control
var _timeline := ReplayTimeline.new()
var _last_kill: Button
var _recent: Button
var _speeds: Array[Button] = []
var _air: Button
var _back: Button


func _init() -> void:
	# A window of its own even though the game draws its others inside itself.
	visible = false
	force_native = true
	title = "Control Window · " + SpectatorApp.TITLE
	size = START_SIZE
	min_size = Vector2i(1180, 780)
	disable_3d = true


func _ready() -> void:
	theme = DarkRelay.ui_theme()
	close_requested.connect(hide)
	window_input.connect(_on_input)
	_place()
	_build()


## On another screen than the broadcast when there is one.
func _place() -> void:
	var here := DisplayServer.window_get_current_screen()
	var screen := here
	for i in DisplayServer.get_screen_count():
		if i != here:
			screen = i
			break
	var area := DisplayServer.screen_get_usable_rect(screen)
	if area.size.x <= 0:
		return
	size = Vector2i(mini(START_SIZE.x, area.size.x - 80), mini(START_SIZE.y, area.size.y - 80))
	position = area.position + (area.size - size) / 2


func _build() -> void:
	var back := ColorRect.new()
	back.color = DarkRelay.VOID
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, DarkRelay.SP_4)
	add_child(margin)
	var all := VBoxContainer.new()
	all.add_theme_constant_override("separation", DarkRelay.SP_3)
	margin.add_child(all)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", DarkRelay.SP_4)
	head.add_child(DarkRelay.title_label("Control Window"))
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	head.add_child(_clock)
	all.add_child(head)

	var columns := HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", DarkRelay.SP_4)
	all.add_child(columns)

	var follow := _panel(columns, "Follow A Player", 320)
	_list.add_theme_constant_override("separation", DarkRelay.SP_1)
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	follow.add_child(_list)

	var middle := _panel(columns, "What Viewers See", 0)
	var picture := TextureRect.new()
	picture.texture = get_tree().root.get_texture()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
	picture.gui_input.connect(_on_picture_input)
	middle.add_child(picture)
	var buttons := HFlowContainer.new()
	buttons.add_theme_constant_override("h_separation", DarkRelay.SP_2)
	middle.add_child(buttons)
	_auto = _button(buttons, func() -> void: hud.set_director(not hud.director), true)
	_free = _button(buttons, func() -> void: hud.set_follow(null), true)
	_vision = _button(buttons, func() -> void: hud.cycle_vision())
	_clean = _button(buttons, func() -> void: hud.set_hud_hidden(hud.visible), true)
	_graph = _button(buttons, func() -> void: hud.toggle_graph(), true)
	var link := ObsLink.instance(get_tree())
	_obs = _button(buttons, func() -> void: link.set_on(not link.on), true)
	middle.add_child(_said)

	var side := _panel(columns, "Jump On The Map", 320)
	var map := Minimap.new()
	map.custom_minimum_size = Vector2(288, 288) if Game.lanes.size() > 1 else Vector2(288, 96)
	map.world_clicked.connect(func(_p: Vector3) -> void: hud.set_follow(null))
	side.add_child(map)
	side.add_child(DarkRelay.caps_label("Saved Cameras"))
	var grid := GridContainer.new()
	grid.columns = 2
	side.add_child(grid)
	for i in ShotFinder.COUNT:
		var b := _button(grid, _on_camera.bind(i))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_cameras.append(b)
	_save = _button(side, Callable(), true)
	_save.text = "Save This View"
	_save.tooltip_text = "Press this, then the camera to replace. Each map keeps its own."
	side.add_child(DarkRelay.caps_label("Fight Forming"))
	_fight = _button(side, func() -> void: hud.set_follow(_fight_who))
	DarkRelay.make_primary(_fight)
	if hud.replay != null:
		_build_replay(all)


## The row along the bottom: pick a moment, put it on the air, go back.
func _build_replay(parent: Control) -> void:
	var replay := hud.replay
	var box := _panel(parent, "", 0)
	_replay_panel = box.get_parent()
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", DarkRelay.SP_2)
	box.add_child(head)
	var caps: Label = box.get_child(0)
	caps.text = "INSTANT REPLAY"
	caps.reparent(head)
	caps.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_recent = _button(head, replay.pick_recent)
	_recent.text = "Last 10 Seconds"
	_recent.tooltip_text = "Picks it. The %s key plays it right away." % Keybinds.short_label("spectate_replay_recent", "-")
	_last_kill = _button(head, replay.pick_last_kill)
	_last_kill.text = "Last Kill"
	_last_kill.tooltip_text = "Picks it. The %s key plays it right away." % Keybinds.short_label("spectate_replay_kill", "-")
	for s: float in InstantReplay.SPEEDS:
		var b := _button(head, replay.set_speed.bind(s), true)
		b.text = InstantReplay.speed_text(s)
		_speeds.append(b)
	_air = _button(head, replay.play)
	_air.text = "Play On Broadcast"
	_back = _button(head, replay.back_to_live)
	_back.text = "Back To Live"
	_back.tooltip_text = "Key: %s" % Keybinds.short_label("spectate_live", "-")
	DarkRelay.make_primary(_back)
	_timeline.replay = replay
	box.add_child(_timeline)


func _panel(parent: Control, text: String, width: float) -> VBoxContainer:
	var panel := PanelContainer.new()
	var style := DarkRelay.panel_style(DarkRelay.HULL_EDGE, 1, 10)
	style.set_content_margin_all(DarkRelay.SP_4)
	panel.add_theme_stylebox_override("panel", style)
	if width > 0.0:
		panel.custom_minimum_size.x = width
	else:
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", DarkRelay.SP_3)
	panel.add_child(box)
	box.add_child(DarkRelay.caps_label(text))
	return box


## Buttons never take the keyboard: Space and the letters stay the HUD's keys.
func _button(parent: Control, action: Callable, toggles := false) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.toggle_mode = toggles
	b.custom_minimum_size.y = DarkRelay.H_MD
	if action.is_valid():
		b.pressed.connect(action)
	parent.add_child(b)
	return b


func _process(delta: float) -> void:
	if not visible or hud == null:
		return
	var airing := hud.replay != null and hud.replay.on_air()
	_clock.text = "%s %d:%02d" % ["Replay" if airing or (hud.net != null and hud.net.replaying) else "Live", int(Game.match_time) / 60, int(Game.match_time) % 60]
	if hud.replay != null:
		var can := hud.replay.ready_to_play()
		_recent.disabled = not can
		_last_kill.disabled = not can or hud.replay.kills().is_empty()
		_air.disabled = not can
		_back.disabled = not airing
		for i in _speeds.size():
			_speeds[i].set_pressed_no_signal(is_equal_approx(hud.replay.speed, InstantReplay.SPEEDS[i]))
	_show_players()
	_look_left -= delta
	if _look_left > 0.0:
		return
	_look_left = LOOK_EVERY
	_title.text = " vs ".join(Game.teams().map(func(t: int) -> String: return Game.team_name(t)))
	_label(_auto, "Auto Camera", "spectate_director", hud.director)
	_label(_free, "Free Camera", "spectate_free_camera", hud.following == null and not hud.director)
	_label(_vision, "Vision: %s" % hud.vision_label().capitalize(), "spectate_vision")
	_label(_clean, "Clean Shot", "spectate_hide_hud", not hud.visible)
	_label(_graph, "Gold Graph", "spectate_gold_graph", hud.graph_shown())
	var link := ObsLink.instance(get_tree())
	_obs.text = "OBS: %s" % link.short_state()
	_obs.tooltip_text = link.note
	_obs.set_pressed_no_signal(link.on)
	var cameras := ShotFinder.cameras()
	for i in _cameras.size():
		_cameras[i].visible = i < cameras.size() or _save.button_pressed
		_label(_cameras[i], cameras[i].name if i < cameras.size() else "Camera %d" % (i + 1), Keybinds.SPECTATE_CAMERAS[i])
	var fight := ShotFinder.fight(hud.voyagers())
	_fight_who = fight.get("who")
	_fight.text = fight.get("text", "No Fight Right Now")
	_fight.disabled = fight.is_empty()


func _label(b: Button, text: String, action: String, on := false) -> void:
	var key := Keybinds.short_label(action, "")
	b.text = text if key == "" else "%s  (%s)" % [text, key]
	b.set_pressed_no_signal(on)


func _show_players() -> void:
	var voyagers := hud.voyagers()
	while _rows.size() < voyagers.size():
		var row := PlayerRow.new()
		row.pressed.connect(func() -> void: hud.set_follow(row.champ))
		_list.add_child(row)
		_rows.append(row)
	for i in _rows.size():
		_rows[i].visible = i < voyagers.size()
		if i < voyagers.size():
			_rows[i].champ = voyagers[i]
			_rows[i].index = i
			_rows[i].followed = voyagers[i] == hud.following
			_rows[i].queue_redraw()


func _on_camera(i: int) -> void:
	if _save.button_pressed:
		_save.button_pressed = false
		hud.save_camera(i)
	else:
		hud.go_to_camera(i)


## What the HUD would have told the caster on the broadcast.
func say(text: String) -> void:
	_said.text = text


## Keys pressed here do what they do in the main window.
func _on_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	if is_embedded():
		# No second window here (tests): the main one would hand the key back.
		hud._unhandled_input(event)
	else:
		get_tree().root.push_input(event)


## The wheel zooms, and dragging moves the camera.
func _on_picture_input(event: InputEvent) -> void:
	if hud.cam == null:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		hud.cam.zoom = CameraRig.zoom_after(hud.cam.zoom, CameraRig.wheel_zoom_step(event), true)
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		if hud.following != null or hud.director:
			hud.set_follow(null)
		hud.cam.drag_by(event.relative * hud.cam.zoom * 0.04)


## One player in the list: portrait, name, Voyager, health and number key.
class PlayerRow extends Button:
	var champ = null
	var index := 0
	var followed := false

	func _init() -> void:
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size.y = 40
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func _draw() -> void:
		if champ == null or not is_instance_valid(champ):
			return
		var col := Game.team_color(champ.team)
		if followed:
			draw_rect(Rect2(Vector2.ZERO, size), Color(DarkRelay.UI_LINE, 0.18))
			draw_rect(Rect2(Vector2.ZERO, size), DarkRelay.UI_LINE, false, 1.0)
		var p := minf(size.y - 6.0, 50.0)
		var face := Rect2(6, (size.y - p) / 2.0, p, p)
		var tex: Texture2D = AbilityIcons.face(champ.data) if champ.data != null else null
		if tex != null:
			draw_texture_rect(tex, face, false, Color.WHITE if champ.alive else Color(0.36, 0.36, 0.42))
		draw_rect(face, col, false, 2.0)
		var x := face.end.x + 10.0
		var w := size.x - x - 38.0
		var y := size.y / 2.0
		var player: String = champ.player_name if str(champ.player_name) != "" else champ.unit_name
		var font := DarkRelay.ui_font(600)
		var small := DarkRelay.ui_font()
		var about: String = champ.unit_name if player != champ.unit_name else ""
		var about_w := small.get_string_size(about, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_string(font, Vector2(x, y), FollowPanel._fit(font, player, 15, w - about_w - 8), HORIZONTAL_ALIGNMENT_LEFT, w, 15, DarkRelay.SIGNAL if champ.alive else DarkRelay.TEXT_3)
		draw_string(small, Vector2(x, y), about, HORIZONTAL_ALIGNMENT_RIGHT, w, 13, DarkRelay.TEXT_2)
		if champ.alive:
			draw_rect(Rect2(x, y + 7, w, 6), DarkRelay.INSET)
			draw_rect(Rect2(x, y + 7, w * clampf(champ.hp / maxf(champ.max_hp, 1.0), 0.0, 1.0), 6), FollowPanel.COL_HP)
		else:
			draw_string(small, Vector2(x, y + 16), Scoreboard.respawn_label(champ.team, champ.respawn_left, "s"), HORIZONTAL_ALIGNMENT_LEFT, w, 12, DarkRelay.TEXT_2)
		draw_string(small, Vector2(size.x - 28, y + 5), SpectatorScoreboard.key_label(index), HORIZONTAL_ALIGNMENT_CENTER, 20, 13, DarkRelay.TEXT_2)
