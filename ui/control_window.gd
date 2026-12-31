class_name ControlWindow
extends Window
## The Relay Spectator's second window: everything a caster presses, so the main
## window stays clean for OBS to capture. What the viewers see is in the middle
## with a team's players on each side of it, and a sign on top says whether that
## is live. Below are a map to click and four tabs: the stats graphics
## (ui/broadcast_graphics.gd), instant replay, full-screen scenes and cameras.
## ui/spectator_hud.gd opens it and does the work; its keys work here too.

const START_SIZE := Vector2i(1600, 900)
## A graphic about something that just happened.
const OFFERED := Color(1.5, 1.3, 0.75)
const LOOK_EVERY := 0.25
## The most the team names take beside the window's title.
const TITLE_W := 300.0
const TEAM_W := 264
const MAP := 182
const GRAPHICS := "Graphics"
const REPLAY := "Instant Replay"
const SCENES := "Full-Screen Scenes"
const CAMERAS := "Saved Cameras"

var hud: SpectatorHud

var _rows: Array[PlayerRow] = []
## Each side of the picture, and what is in them by team: {head, box}.
var _sides: Array[VBoxContainer] = []
var _teams := {}
var _sign: StateSign
var _tabs := {}
var _pages := {}
var _was_airing := false
var _title := DarkRelay.title_label("", DarkRelay.FS_BODY, DarkRelay.TEXT_2)
var _clock := DarkRelay.title_label("", DarkRelay.FS_TITLE)
var _said := DarkRelay.label("", DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
var _auto: Button
var _free: Button
var _vision: Button
var _clean: Button
var _graphics := {}
var _deck_style := DarkRelay.panel_style(DarkRelay.HULL_EDGE, 1, 10)
var _picked := DarkRelay.label("", DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
var _up_note := DarkRelay.label("", DarkRelay.FS_SMALL, DarkRelay.GOLD)
var _take_down: Button
var _keep: Button
var _hide_in_fights: Button
var _standings: Button
var _voyagers: Button
var _mvp: Button
var _to_match: Button
var _obs: Button
var _cameras: Array[Button] = []
var _save: Button
var _fight: Button
var _fight_who = null
var _look_left := 0.0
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
	head.custom_minimum_size.y = 42
	head.add_theme_constant_override("separation", DarkRelay.SP_4)
	head.add_child(DarkRelay.title_label("Control Window"))
	head.add_child(_title)
	_said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_said.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_child(_said)
	head.add_child(_clock)
	_sign = StateSign.new()
	head.add_child(_sign)
	if hud.replay != null:
		_back = _button(head, hud.replay.back_to_live)
		_label(_back, "Back To Live", "spectate_live")
		DarkRelay.make_primary(_back)
		_back.hide()
	all.add_child(head)

	var columns := HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", DarkRelay.SP_3)
	all.add_child(columns)
	_side(columns)
	var middle := VBoxContainer.new()
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.add_theme_constant_override("separation", DarkRelay.SP_2)
	columns.add_child(middle)
	_side(columns)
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
	_fight = _button(buttons, func() -> void: hud.set_follow(_fight_who))
	DarkRelay.make_primary(_fight)
	var link := ObsLink.instance(get_tree())
	_obs = _button(buttons, func() -> void: link.set_on(not link.on), true)
	for b: Button in [_auto, _free, _vision, _clean, _fight, _obs]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_build_deck(all)


## One side of the picture, for one team, or two of The Delta's three.
func _side(parent: Control) -> void:
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = TEAM_W
	side.add_theme_constant_override("separation", DarkRelay.SP_3)
	parent.add_child(side)
	_sides.append(side)


## The map and the tabs along the bottom.
func _build_deck(parent: Control) -> void:
	var panel := PanelContainer.new()
	_deck_style.set_content_margin_all(DarkRelay.SP_3)
	panel.add_theme_stylebox_override("panel", _deck_style)
	parent.add_child(panel)
	var deck := HBoxContainer.new()
	deck.add_theme_constant_override("separation", DarkRelay.SP_4)
	panel.add_child(deck)
	var map := Minimap.new()
	map.custom_minimum_size = Vector2(MAP, MAP) if Game.lanes.size() > 1 else Vector2(288, 96)
	map.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	map.world_clicked.connect(func(_p: Vector3) -> void: hud.set_follow(null))
	deck.add_child(map)
	var tabs := VBoxContainer.new()
	tabs.custom_minimum_size = Vector2(176, MAP)
	tabs.add_theme_constant_override("separation", DarkRelay.SP_2)
	deck.add_child(tabs)
	for what: String in [GRAPHICS, REPLAY, SCENES, CAMERAS]:
		if what == REPLAY and hud.replay == null:
			continue
		var b := _button(tabs, open.bind(what), true)
		b.text = what
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_tabs[what] = b
		var page := VBoxContainer.new()
		page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		page.add_theme_constant_override("separation", DarkRelay.SP_3)
		deck.add_child(page)
		_pages[what] = page
	_build_graphics(_pages[GRAPHICS])
	if hud.replay != null:
		_build_replay(_pages[REPLAY])
	_build_scenes(_pages[SCENES])
	_build_cameras(_pages[CAMERAS])
	open(GRAPHICS)


## Shows a tab's page.
func open(what: String) -> void:
	for tab in _pages:
		_pages[tab].visible = tab == what
		_tabs[tab].set_pressed_no_signal(tab == what)


func _build_cameras(box: Control) -> void:
	var grid := _grid(box)
	for i in ShotFinder.COUNT:
		_cameras.append(_button(grid, _on_camera.bind(i)))
	_save = _button(grid, Callable(), true)
	_save.text = "Save This View"
	for b: Button in _cameras + [_save]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(DarkRelay.label("To save a view of your own, press Save This View and then the camera to replace. Each map keeps its own.", DarkRelay.FS_SMALL, DarkRelay.TEXT_2))


func _build_scenes(box: Control) -> void:
	var grid := _grid(box)
	_standings = _button(grid, func() -> void: hud.graphics.press_scene(BroadcastGraphics.STANDINGS), true)
	_standings.text = "Standings"
	_mvp = _button(grid, func() -> void: hud.graphics.press_scene(BroadcastGraphics.PLAYER), true)
	_mvp.text = "Player Of The Match"
	_voyagers = _button(grid, func() -> void: HowItWorks.instance(get_tree()).press(HowItWorks.VOYAGERS), true)
	var how := HowItWorks.instance(get_tree()).menu()
	grid.add_child(how)
	_to_match = _button(grid, func() -> void:
		hud.graphics.show_scene("")
		HowItWorks.instance(get_tree()).press(""))
	_to_match.text = "Back To Match"
	for b: Button in [_standings, _mvp, _voyagers, how, _to_match]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(DarkRelay.label("These cover the match until you press Back To Match.", DarkRelay.FS_SMALL, DarkRelay.TEXT_2))


func _grid(parent: Control) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", DarkRelay.SP_2)
	grid.add_theme_constant_override("v_separation", DarkRelay.SP_2)
	parent.add_child(grid)
	return grid


## The stats graphics: a button each, and how long they stay.
func _build_graphics(box: Control) -> void:
	var grid := _grid(box)
	for what in BroadcastGraphics.TITLES:
		var b := _button(grid, func() -> void: hud.graphics.press(what), true)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_graphics[what] = b
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", DarkRelay.SP_2)
	_take_down = _button(foot, func() -> void: hud.graphics.take_down())
	_take_down.text = "Take Down"
	_keep = _button(foot, func() -> void: hud.graphics.set_keep(not hud.graphics.keep), true)
	_keep.text = "Keep Up"
	_keep.tooltip_text = "Graphics stay until you take them down, instead of leaving after %d seconds." % int(BroadcastGraphics.SECONDS)
	_hide_in_fights = _button(foot, func() -> void: BroadcastGraphics.hide_in_fights = not BroadcastGraphics.hide_in_fights, true)
	_picked.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_picked.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	foot.add_child(_picked)
	# Both lines share what the buttons leave, and say it all in a tooltip.
	_up_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_up_note.size_flags_stretch_ratio = 1.5
	_up_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_up_note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	foot.add_child(_up_note)
	box.add_child(foot)


func _show_graphics() -> void:
	var g := hud.graphics
	var offer := g.offer()
	for what in _graphics:
		_label(_graphics[what], BroadcastGraphics.TITLES[what], BroadcastGraphics.ACTIONS.get(what, ""), g.up == what)
		_graphics[what].modulate = OFFERED if not offer.is_empty() and offer[0] == what else Color.WHITE
		var why := g.problem(what)
		_graphics[what].disabled = why != "" and g.up != what
		_graphics[what].tooltip_text = why
	var who = g.subject()
	_picked.text = "" if who == null else "%s is picked. For Head To Head, right-click a second player" % SpectatorHud._name_of(who) if g.rival == null \
			else "%s Against %s" % [SpectatorHud._name_of(who), SpectatorHud._name_of(g.opponent())]
	_up_note.text = "" if g.up == "" and offer.is_empty() else "%s. Explain it?" % offer[1] if g.up == "" else "%s stays up" % BroadcastGraphics.TITLES[g.up] if g.keep \
			else "%s goes away in %d s" % [BroadcastGraphics.TITLES[g.up], ceili(g.left)]
	for note: Label in [_picked, _up_note]:
		note.tooltip_text = note.text
		note.mouse_filter = Control.MOUSE_FILTER_PASS
	_take_down.disabled = g.up == ""
	_keep.set_pressed_no_signal(g.keep)
	_hide_in_fights.text = "Hide In Fights: %s" % ("On" if BroadcastGraphics.hide_in_fights else "Off")
	_hide_in_fights.set_pressed_no_signal(BroadcastGraphics.hide_in_fights)
	for pair in [[_standings, BroadcastGraphics.STANDINGS], [_mvp, BroadcastGraphics.PLAYER]]:
		var why := g.scene_problem(pair[1])
		pair[0].disabled = why != "" and g.scene != pair[1]
		pair[0].tooltip_text = why if why != "" else "Comes up by itself %d seconds after a match ends." % int(BroadcastGraphics.STANDINGS_AFTER) if pair[1] == BroadcastGraphics.STANDINGS else ""
		pair[0].set_pressed_no_signal(g.scene == pair[1])
	var how := HowItWorks.instance(get_tree())
	_label(_voyagers, "Voyager Stats", HowItWorks.action(HowItWorks.VOYAGERS), how.topic == HowItWorks.VOYAGERS)
	_voyagers.tooltip_text = how.problem(HowItWorks.VOYAGERS)
	_voyagers.disabled = _voyagers.tooltip_text != "" and how.topic != HowItWorks.VOYAGERS
	_to_match.disabled = g.scene == "" and how.topic == ""


## Pick a moment and put it on the air. Back To Live is up by the sign.
func _build_replay(box: Control) -> void:
	var replay := hud.replay
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", DarkRelay.SP_2)
	box.add_child(head)
	_recent = _button(head, replay.pick_recent)
	_last_kill = _button(head, replay.pick_last_kill)
	for b: Button in [_recent, _last_kill]:
		b.tooltip_text = "Picks it. Its key does the same, and plays it when you press it again."
	# Room for their longest words, so nothing moves under the mouse, and no
	# more: the row has to fit the smallest window.
	_recent.custom_minimum_size.x = 174
	_last_kill.custom_minimum_size.x = 142
	var pace := DarkRelay.label("Speed", DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	pace.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(pace)
	for s: float in InstantReplay.SPEEDS:
		var b := _button(head, replay.set_speed.bind(s), true)
		b.text = InstantReplay.speed_text(s)
		_speeds.append(b)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(gap)
	_air = _button(head, replay.play)
	_air.text = "Play On Broadcast"
	_timeline.replay = replay
	box.add_child(_timeline)
	box.add_child(DarkRelay.label("Click a kill on the bar, or any moment, to pick it.", DarkRelay.FS_SMALL, DarkRelay.TEXT_2))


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
	_clock.text = "%d:%02d" % [int(Game.match_time) / 60, int(Game.match_time) % 60]
	_show_state(airing)
	if hud.replay != null:
		var can := hud.replay.ready_to_play()
		_recent.disabled = not can
		_last_kill.disabled = not can or hud.replay.kills().is_empty()
		for pair in [[_recent, "recent"], [_last_kill, "kill"]]:
			var on: bool = hud.replay.armed == pair[1]
			_label(pair[0], "Press Again" if on else InstantReplay.ARM_TITLES[pair[1]], InstantReplay.ARMS[pair[1]])
			pair[0].modulate = OFFERED if on else Color.WHITE
		_air.disabled = not can
		_back.visible = airing
		for i in _speeds.size():
			_speeds[i].set_pressed_no_signal(is_equal_approx(hud.replay.speed, InstantReplay.SPEEDS[i]))
	_show_players()
	_look_left -= delta
	if _look_left > 0.0:
		return
	_look_left = LOOK_EVERY
	# Three long names would push the live sign out of a small window.
	_title.text = FollowPanel._fit(DarkRelay.display_font(true), " vs ".join(Game.teams().map(func(t: int) -> String: return Game.team_name(t))), DarkRelay.FS_BODY, TITLE_W)
	_label(_auto, "Auto Camera", "spectate_director", hud.director)
	_label(_free, "Free Camera", "spectate_free_camera", hud.following == null and not hud.director)
	_label(_vision, "Vision: %s" % hud.vision_label().capitalize(), "spectate_vision")
	_label(_clean, "Clean Shot", "spectate_hide_hud", not hud.visible)
	_show_graphics()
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


## The sign: what the viewers see now, and how late it is.
func _show_state(airing: bool) -> void:
	if airing != _was_airing:
		_was_airing = airing
		_deck_style.border_color = DarkRelay.GOLD if airing else DarkRelay.HULL_EDGE
		if airing:
			open(REPLAY)
	elif hud.replay != null and hud.replay.armed != "" and not _pages[REPLAY].visible:
		open(REPLAY)
	var late := roundi(hud.net.display_spectator_delay) if hud.net != null else 0
	if hud.watching_replay():
		_sign.show_state("Recorded Match", "", DarkRelay.UI_LINE)
	elif airing:
		_sign.show_state("Replay", "%d s Behind Live" % roundi(hud.replay.behind()), DarkRelay.GOLD, true)
	elif hud.match_over():
		_sign.show_state("Match Over", "", DarkRelay.UI_LINE)
	else:
		_sign.show_state("Live", "Viewers see the match as it happens" if late <= 0 else "This match is shown %d s late" % late, DarkRelay.BAD)


func _label(b: Button, text: String, action: String, on := false) -> void:
	var key := Keybinds.short_label(action, "")
	b.text = text if key == "" else "%s  (%s)" % [text, key]
	b.set_pressed_no_signal(on)


func _show_players() -> void:
	var voyagers := hud.voyagers()
	while _rows.size() < voyagers.size():
		var row := PlayerRow.new()
		row.pressed.connect(func() -> void: hud.set_follow(row.champ))
		row.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
				hud.graphics.pick_rival(row.champ))
		_rows.append(row)
	_place_teams()
	for i in _rows.size():
		_rows[i].visible = i < voyagers.size()
		if i < voyagers.size():
			var box: Control = _teams[voyagers[i].team].box
			if _rows[i].get_parent() != box:
				if _rows[i].get_parent() != null:
					_rows[i].get_parent().remove_child(_rows[i])
				box.add_child(_rows[i])
			var place := i - voyagers.find_custom(func(c) -> bool: return c.team == voyagers[i].team)
			if _rows[i].get_index() != place:
				box.move_child(_rows[i], place)
			_rows[i].bonds = MatchBonds.with(voyagers[i], voyagers)
			_rows[i].champ = voyagers[i]
			_rows[i].index = i
			_rows[i].followed = voyagers[i] == hud.following
			_rows[i].rival = is_same(voyagers[i], hud.graphics.rival)
			_rows[i].queue_redraw()


## Each team's name over its players: on the side it has on the broadcast's bar,
## with The Delta's first two teams sharing the left.
func _place_teams() -> void:
	var teams := Scoreboard.display_teams()
	if _teams.keys() == teams:
		for t in teams:
			_teams[t].head.queue_redraw()
		return
	for row in _rows:
		if row.get_parent() != null:
			row.get_parent().remove_child(row)
	for side in _sides:
		for c in side.get_children():
			side.remove_child(c)
			c.queue_free()
	_teams.clear()
	for i in teams.size():
		var section := VBoxContainer.new()
		section.size_flags_vertical = Control.SIZE_EXPAND_FILL
		section.add_theme_constant_override("separation", DarkRelay.SP_1)
		_sides[1 if i == teams.size() - 1 and i > 0 else 0].add_child(section)
		var head := TeamHead.new()
		head.team = teams[i]
		section.add_child(head)
		var box := VBoxContainer.new()
		box.size_flags_vertical = Control.SIZE_EXPAND_FILL
		box.add_theme_constant_override("separation", DarkRelay.SP_1)
		section.add_child(box)
		_teams[teams[i]] = {"head": head, "box": box}
	if teams.size() > 2:
		# The third team's rows are as tall as the others'.
		var rest := Control.new()
		rest.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_sides[1].add_child(rest)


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
		HowItWorks.instance(get_tree())._unhandled_key_input(event)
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


## The sign over the picture: "Live" in red, or "Replay · 14 s behind live" in
## gold. What it shows is plain text, so it reads without the color.
class StateSign extends PanelContainer:
	var _style := DarkRelay.panel_style(DarkRelay.HULL_EDGE, 1, 8)
	var _what := DarkRelay.title_label("", DarkRelay.FS_SUB)
	var _more := DarkRelay.label("", DarkRelay.FS_BODY)

	func _init() -> void:
		_style.content_margin_left = 16
		_style.content_margin_right = 16
		add_theme_stylebox_override("panel", _style)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", DarkRelay.SP_3)
		add_child(row)
		row.add_child(_what)
		row.add_child(_more)

	func show_state(what: String, more: String, col: Color, filled := false) -> void:
		_what.text = what
		_more.text = more
		_more.visible = more != ""
		_style.border_color = col
		_style.bg_color = col if filled else Color(DarkRelay.VOID.lerp(col, 0.22), 1.0)
		for l: Label in [_what, _more]:
			l.add_theme_color_override("font_color", DarkRelay.VOID if filled else DarkRelay.SIGNAL)

	func text() -> String:
		return _what.text if _more.text == "" else "%s, %s" % [_what.text, _more.text]


## A team's name and kills, on its color.
class TeamHead extends Control:
	var team := 0

	func _init() -> void:
		custom_minimum_size.y = 32

	func _draw() -> void:
		var out := Game.eliminated.has(team)
		draw_rect(Rect2(Vector2.ZERO, size), DarkRelay.VOID.lerp(Game.team_color(team), 0.18 if out else 0.45))
		var kills := 0
		for u in Game.units:
			if is_instance_valid(u) and u.is_champion and u.team == team:
				kills += u.kills
		var small := DarkRelay.ui_font(600)
		var tally := ("Out · " if out else "") + "%d Kill%s" % [kills, "" if kills == 1 else "s"]
		var w := small.get_string_size(tally, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		var font := DarkRelay.display_font(true)
		draw_string(font, Vector2(10, 22), FollowPanel._fit(font, Game.team_name(team), 18, size.x - w - 30), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, DarkRelay.TRUE_TEXT)
		draw_string(small, Vector2(size.x - w - 10, 21), tally, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, DarkRelay.TRUE_TEXT)


## One player: portrait, name and number key, Voyager and score, health, and the
## name of each marked bond.
class PlayerRow extends Button:
	var champ = null
	var index := 0
	var followed := false
	## The second player for Head To Head.
	var rival := false
	## MatchBonds.with this player.
	var bonds: Array = []

	func _init() -> void:
		focus_mode = Control.FOCUS_NONE
		flat = true
		custom_minimum_size.y = 58
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		# For the bonds (_get_tooltip).
		tooltip_text = " "

	func _get_tooltip(_at: Vector2) -> String:
		if champ == null or not is_instance_valid(champ):
			return ""
		return "\n".join(bonds.map(func(b: Dictionary) -> String: return "%s. %s." % [MatchBonds.line(b, champ), MatchBonds.about(b)]))

	func _draw() -> void:
		if champ == null or not is_instance_valid(champ):
			return
		var col := Game.team_color(champ.team)
		var all := Rect2(Vector2.ZERO, size)
		draw_rect(all, DarkRelay.VOID.lerp(col, 0.3 if followed else 0.18 if is_hovered() else 0.11))
		draw_rect(Rect2(0, 0, 4, size.y), col)
		if followed:
			draw_rect(all.grow(-1), DarkRelay.TRUE_TEXT, false, 2.0)
		elif rival:
			draw_rect(all.grow(-1), DarkRelay.GOLD, false, 2.0)
		var out := Game.eliminated.has(champ.team)
		var up: bool = champ.alive and not out
		var p := minf(size.y - 10.0, 64.0)
		var face := Rect2(12, (size.y - p) / 2.0, p, p)
		var tex: Texture2D = AbilityIcons.face(champ.data) if champ.data != null else null
		if tex != null:
			draw_texture_rect(tex, face, false, Color.WHITE if up else Color(0.36, 0.36, 0.42))
		var x := face.end.x + 10.0
		var w := size.x - x - 10.0
		var y := (size.y - (62.0 if not bonds.is_empty() else 46.0)) / 2.0
		var font := DarkRelay.ui_font(600)
		var small := DarkRelay.ui_font()
		var player := MatchBonds.player(champ)
		var key := SpectatorScoreboard.key_label(index)
		if key != "":
			var box := Rect2(x + w - 20, y, 20, 18)
			draw_rect(box, DarkRelay.INSET)
			draw_rect(box, DarkRelay.TEXT_3, false, 1.0)
			draw_string(small, Vector2(box.position.x, y + 14), key, HORIZONTAL_ALIGNMENT_CENTER, 20, 13, DarkRelay.TEXT_2)
		draw_string(font, Vector2(x, y + 14), FollowPanel._fit(font, player, 15, w - 28), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, DarkRelay.TRUE_TEXT if up else DarkRelay.TEXT_2)
		var score := "%d/%d/%d" % [champ.kills, champ.deaths, champ.assists]
		var score_w := font.get_string_size(score, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		var about: String = champ.unit_name if player != champ.unit_name else "Level %d" % champ.level
		draw_string(small, Vector2(x, y + 31), FollowPanel._fit(small, about, 13, w - score_w - 8), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, DarkRelay.TEXT_2)
		draw_string(font, Vector2(x + w - score_w, y + 31), score, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, DarkRelay.TRUE_TEXT)
		if up:
			draw_rect(Rect2(x, y + 38, w, 7), DarkRelay.INSET)
			draw_rect(Rect2(x, y + 38, w * clampf(champ.hp / maxf(champ.max_hp, 1.0), 0.0, 1.0), 7), FollowPanel.COL_HP)
		else:
			draw_string(small, Vector2(x, y + 46), "Out" if out else "Back In %d s" % ceili(maxf(champ.respawn_left, 0.0)), HORIZONTAL_ALIGNMENT_LEFT, w, 13, DarkRelay.TEXT_2)
		var each := w / maxf(1.0, bonds.size())
		for i in bonds.size():
			var tint := MatchBonds.color(bonds[i].kind)
			Champion.BOND_ICONS.draw(self, bonds[i].kind, Vector2(x + i * each + 6, y + 56), 5.5, tint)
			draw_string(font, Vector2(x + i * each + 16, y + 61), FollowPanel._fit(font, MatchBonds.short(bonds[i], champ), 12, each - 18), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, tint.lightened(0.2))
