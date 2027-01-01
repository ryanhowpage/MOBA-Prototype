class_name SpectatorHome
extends Control
## The Spectator app's first screen (core/spectator_app.gd). Its tabs are the
## matches being played on this channel's server, with Watch Live, the Delta
## Cup's own page (ui/cup_page.gd) and every replay on this computer or shared by
## the server, with Play. Watching opens the normal spectator view
## (ui/spectator_hud.gd); leaving one comes back here. The right side says what
## is ready for a broadcast, with Change Setup to fix it, and has the full-screen
## scenes for between matches.

const DIRECTORY_PORT := 7780
const REFRESH_SECONDS := 5.0
## How often to ask the server for newly recorded replays.
const SHARED_SECONDS := 60.0
const CONNECT_TIMEOUT := 8.0
const REPLAY_DIR := "user://replays"
const MAX_REPLAYS := 30
const PHASES := {"lobby": "In Lobby", "selection": "First Selection", "draft": "Drafting", "match": "Live", "results": "Results"}
const MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
const WIDTH := 1480.0
const SIDE_W := 368.0
const LIVE := "Live Matches"
const CUP := "Delta Cup"
const REPLAYS := "Replays"
## Opened by Change Setup, not by a tab.
const SETUP := "Setup"
## A Stream Deck asks every second.
const DECK_SECONDS := 5.0
const THUMB := 56.0

## Where the lists come from. Tests point these at their own server.
static var match_host := MainMenu.BETA_SERVER if BuildChannel.is_dev() else MainMenu.LIVE_SERVER
static var replay_host := MainMenu.BETA_SERVER if BuildChannel.is_dev() else ""
static var replay_port := MainMenu.BETA_SERVER_PORT
## What each replay file says about itself, by path and size.
static var _summaries := {}
## Leaving a match comes back to the page it was opened from.
static var _page := LIVE

var _net: DedicatedServer
var _http := HTTPRequest.new()
var _shared_http := HTTPRequest.new()
var _matches := VBoxContainer.new()
var _replays := VBoxContainer.new()
var _matches_note := DarkRelay.label("Looking for matches…", DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
var _replays_note := DarkRelay.label("", DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
var _status := DarkRelay.label("", DarkRelay.FS_BODY, DarkRelay.SIGNAL)
var _cancel: Button
var _delete_all: Button
var _obs: ObsLink
var _obs_note := DarkRelay.label("", DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
var _obs_on: Button
var _obs_set_up: Button
var _casters := HBoxContainer.new()
var _webcams: Array[OptionButton] = []
var _names: Array[LineEdit] = []
var _shown_webcams := []
var _feed: EventFeed
var _feed_note := DarkRelay.label("", DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
var _feed_show: Button
var _feed_voyagers: Button
var _standings: StandingsBoard
var _cup: CupPage
var _tabs := {}
var _pages := {}
var _set_up: Button
var _ready_obs := ReadyLine.new("OBS")
var _ready_cams := ReadyLine.new("Webcams")
var _ready_page := ReadyLine.new("Tournament Page")
var _ready_deck := ReadyLine.new("Stream Deck")
## Hears a Stream Deck here, before a match opens core/caster_deck.gd.
var _deck := PacketPeerUDP.new()
var _deck_left := 0.0
var _by_address: Control
var _address := LineEdit.new()
var _password := LineEdit.new()
var _file_dialog: FileDialog
var _next_look := 0.0
var _next_shared := SHARED_SECONDS
var _connect_left := -1.0
var _target := ""
var _fetch: ReplayFetch
var _shown_matches := ""
## The server's finished replays: {name, bytes, and its header if it sends it}.
var _shared: Array = []
var _task := -1
var _stop := false


func _ready() -> void:
	get_window().title = SpectatorApp.TITLE + (" DEV BUILD" if BuildChannel.is_dev() else "")
	for http in [_http, _shared_http]:
		http.timeout = 5.0
		http.max_redirects = 0
		add_child(http)
	_http.body_size_limit = 32768
	_shared_http.body_size_limit = 262144
	_http.request_completed.connect(_on_matches)
	_shared_http.request_completed.connect(_on_shared)
	_obs = ObsLink.instance(get_tree())
	_feed = EventFeed.instance(get_tree())
	_build()
	ShaderWarm.ahead(get_tree())
	_say(MainMenu.notice)
	MainMenu.notice = ""
	_net = DedicatedServer.instance(get_tree())
	_net.leave()
	_net.connected_to_server.connect(_on_connected)
	_net.lobby_received.connect(_on_lobby)
	_net.welcomed.connect(_on_welcomed)
	_net.rejected.connect(_on_rejected)
	_net.disconnected.connect(_on_disconnected)
	_deck.bind(CasterDeck.port, CasterDeck.HOST)
	_look_for_replays()


func _exit_tree() -> void:
	_deck.close()
	_stop = true
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func _process(delta: float) -> void:
	_deck_left -= delta
	while _deck.is_bound() and _deck.get_available_packet_count() > 0:
		_deck.get_packet()
		_deck_left = DECK_SECONDS
	_ready_deck.show_state(_deck_left > 0.0, "Connected" if _deck_left > 0.0 else "Not found. The keyboard does the same")
	_next_look -= delta
	if _next_look <= 0.0:
		_next_look = REFRESH_SECONDS
		_look_for_matches()
	_next_shared -= delta
	if _next_shared <= 0.0 and not is_busy():
		_look_for_shared()
	if _connect_left >= 0.0:
		_connect_left -= delta
		if _connect_left < 0.0:
			_fail("%s didn't answer. The match may be over, or on a newer version." % _target)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("main_menu") and _standings.visible:
		get_viewport().set_input_as_handled()
		_show_standings(false)
	elif event.is_action_pressed("main_menu") and is_busy():
		get_viewport().set_input_as_handled()
		_stop_trying()


# ------------------------------------------------------------ the screen

func _build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var back := ColorRect.new()
	back.color = DarkRelay.VOID
	add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var art := TextureRect.new()
	art.texture = preload("res://art/map_looks/deep_nebula.jpg")
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.modulate = Color(1, 1, 1, 0.14)
	add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, DarkRelay.SP_6)
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", DarkRelay.SP_4)
	margin.add_child(page)
	resized.connect(_fit.bind(margin))
	_fit.call_deferred(margin)

	page.add_child(_header())
	var columns := HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", DarkRelay.SP_5)
	page.add_child(columns)
	var main := VBoxContainer.new()
	main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main.add_theme_constant_override("separation", DarkRelay.SP_3)
	columns.add_child(main)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", DarkRelay.SP_2)
	main.add_child(tabs)
	for what: String in [LIVE, CUP, REPLAYS]:
		var tab := _button(what, show_page.bind(what))
		tab.toggle_mode = true
		tab.custom_minimum_size = Vector2(160, DarkRelay.H_LG)
		tab.add_theme_font_size_override("font_size", DarkRelay.FS_SUB)
		tabs.add_child(tab)
		_tabs[what] = tab

	var live := _panel("", _matches_note, _button("Watch By Address", _toggle_by_address))
	_by_address = _address_row()
	live.add_child(_by_address)
	live.add_child(_scroll(_matches))
	var replays := _panel("", _replays_note, _button("Open A Replay File", _pick_file))
	_delete_all = _button("Delete All", _ask_delete_all)
	_delete_all.tooltip_text = "Deletes the replays saved on this computer. The server keeps its own."
	_replays_note.add_sibling(_delete_all)
	replays.add_child(_scroll(_replays))
	for panel: Control in [live.get_meta("panel"), replays.get_meta("panel")]:
		panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
		main.add_child(panel)
	_cup = CupPage.new(_feed)
	_cup.watch.connect(func(to: Dictionary, title: String) -> void: _watch(to.host, int(to.port), title, str(to.password)))
	_cup.standings.connect(_show_standings.bind(true))
	_cup.said.connect(_say)
	main.add_child(_cup)
	var setup := _build_setup()
	main.add_child(setup)
	_pages = {LIVE: live.get_meta("panel"), CUP: _cup, REPLAYS: replays.get_meta("panel"), SETUP: setup}
	columns.add_child(_build_side())
	show_page(_page)
	_obs.changed.connect(_show_obs)
	_show_obs()
	_feed.changed.connect(_show_feed)
	_show_feed()
	_standings = StandingsBoard.new()
	_standings.feed = _feed
	_standings.mouse_filter = Control.MOUSE_FILTER_STOP
	_standings.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			_show_standings(false))
	_standings.hide()

	var foot := HBoxContainer.new()
	foot.custom_minimum_size.y = DarkRelay.H_MD
	foot.add_theme_constant_override("separation", DarkRelay.SP_3)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	foot.add_child(_status)
	_cancel = _button("Cancel", _stop_trying)
	_cancel.hide()
	_cup.redrawn.connect(_show_busy)
	foot.add_child(_cancel)
	foot.add_child(DarkRelay.label("Patch %s · Protocol %d" % [BuildInfo.patch(), DedicatedServer.PROTOCOL_VERSION],
		DarkRelay.FS_SMALL, DarkRelay.TEXT_3))
	page.add_child(foot)
	add_child(_standings)


func _scroll(list: Control) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	return scroll


## What a caster sets up once: OBS, the webcams and the tournament's page.
func _build_setup() -> Control:
	var setup := VBoxContainer.new()
	setup.add_theme_constant_override("separation", DarkRelay.SP_3)
	_obs_on = _button("Link OBS", func() -> void: _obs.set_on(not _obs.on))
	var obs := _panel("OBS Scenes", _obs_note, _obs_on)
	_obs_set_up = _button("Set Up Scenes", func() -> void: _obs.set_up())
	_obs_set_up.tooltip_text = "Makes the scenes Waiting, Draft, Match, Replay, Results and Standings in a collection of their own. Your other scenes are left alone."
	_obs_on.add_sibling(_obs_set_up)
	_build_casters()
	obs.add_child(_casters)
	setup.add_child(obs.get_meta("panel"))
	var event := _panel("Tournament Page", _feed_note, _button("Change Address", func() -> void:
		show_page(CUP)
		_cup.set_up(true)))
	setup.add_child(event.get_meta("panel"))
	var done := _button("Done", func() -> void: show_page(LIVE))
	done.size_flags_horizontal = Control.SIZE_SHRINK_END
	setup.add_child(done)
	return setup


func _build_side() -> Control:
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = SIDE_W
	side.add_theme_constant_override("separation", DarkRelay.SP_4)
	var state := _side_panel(side, "Ready To Broadcast?")
	for line: Control in [_ready_obs, _ready_cams, _ready_page, _ready_deck]:
		state.add_child(line)
	_set_up = _button("Change Setup", func() -> void: show_page(SETUP))
	state.add_child(_set_up)
	var scenes := _side_panel(side, "Between Matches")
	scenes.add_child(DarkRelay.label("These fill the window until you close them", DarkRelay.FS_SMALL, DarkRelay.TEXT_2))
	_feed_show = _button("Standings", _show_standings.bind(true))
	scenes.add_child(_feed_show)
	_feed_voyagers = _button("Voyager Stats", func() -> void: HowItWorks.instance(get_tree()).press(HowItWorks.VOYAGERS))
	scenes.add_child(_feed_voyagers)
	var explain := HowItWorks.instance(get_tree()).menu()
	explain.tooltip_text = "Full-screen graphics that explain the game. F5 to F8, and F for the draft, bring them up in the draft and the match too."
	scenes.add_child(explain)
	return side


func _side_panel(parent: Control, text: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	var box := DarkRelay.window_style()
	box.set_content_margin_all(DarkRelay.SP_4)
	panel.add_theme_stylebox_override("panel", box)
	parent.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DarkRelay.SP_3)
	panel.add_child(col)
	col.add_child(DarkRelay.title_label(text))
	return col


## LIVE, CUP, REPLAYS or SETUP.
func show_page(what: String) -> void:
	# Coming back from a match never lands on the setup.
	_page = what if what != SETUP else LIVE
	for page in _pages:
		_pages[page].visible = page == what
	for tab in _tabs:
		_tabs[tab].set_pressed_no_signal(tab == what)


func _show_feed() -> void:
	_feed_note.text = _feed.note if _feed.address != "" else "Standings and bracket for your broadcast. Put in the tournament's bracket page"
	_feed_show.disabled = not _feed.has_event()
	_ready_page.show_state(_feed.has_event(), _feed.note if _feed.address != "" else "None yet. Only a tournament needs one")
	if _feed_voyagers != null:
		_feed_voyagers.tooltip_text = HowItWorks.instance(get_tree()).problem(HowItWorks.VOYAGERS)
		_feed_voyagers.disabled = _feed_voyagers.tooltip_text != ""


## Fills the window with the standings. A click or Esc puts them away.
func _show_standings(on: bool) -> void:
	_standings.visible = on
	BroadcastGraphics.fit(_standings, size)


func _show_obs() -> void:
	_obs_note.text = _obs.note if _obs.on else "The app can switch your scenes by itself: draft, match, replay, results and standings"
	_obs_on.text = "Unlink OBS" if _obs.on else "Link OBS"
	_obs_set_up.visible = _obs.on
	_obs_set_up.disabled = not _obs.ready_to_switch or _obs.setting_up
	_casters.visible = _obs.on and _obs.has_cameras
	_ready_obs.show_state(_obs.on and _obs.ready_to_switch, "Linked, Showing %s" % _obs.short_state() if _obs.on and _obs.ready_to_switch \
			else _obs.note if _obs.on else "Not Linked")
	var on_camera := range(_obs.webcams.size()).filter(func(i: int) -> bool: return _obs.webcams[i] != "")
	_ready_cams.show_state(_casters.visible and not on_camera.is_empty(), "OBS Isn't Linked" if not _obs.on \
			else "None Picked" if on_camera.is_empty() or not _casters.visible \
			else ", ".join(on_camera.map(func(i: int) -> String: return _obs.casters[i] if _obs.casters[i] != "" else "Caster %d" % (i + 1))))
	for i in _names.size():
		# The app can change them too; never under the caster's cursor.
		if not _names[i].has_focus() and _names[i].text.strip_edges() != _obs.casters[i]:
			_names[i].text = _obs.casters[i]
	var now := [_obs.webcam_list, _obs.webcams]
	if now == _shown_webcams:
		return
	_shown_webcams = now.duplicate(true)
	for i in _webcams.size():
		var pick := _webcams[i]
		pick.clear()
		pick.add_item("No Webcam")
		pick.set_item_metadata(0, "")
		for cam: Array in _obs.webcam_list:
			pick.add_item(cam[0])
			pick.set_item_metadata(-1, cam[1])
		for at in pick.item_count:
			if pick.get_item_metadata(at) == _obs.webcams[i]:
				pick.select(at)


## Each caster's name and webcam, which the Draft, Match and Standings scenes
## show.
func _build_casters() -> void:
	_casters.add_theme_constant_override("separation", DarkRelay.SP_2)
	for i in ObsLink.CAMERAS.size():
		var who := LineEdit.new()
		who.placeholder_text = ["First Caster's Name", "Second Caster's Name"][i]
		who.text = _obs.casters[i]
		who.max_length = 40
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		who.text_changed.connect(func(text: String) -> void: _obs.set_caster(i, text))
		_casters.add_child(who)
		_names.append(who)
		var pick := OptionButton.new()
		pick.custom_minimum_size = Vector2(220.0, DarkRelay.H_MD)
		pick.fit_to_longest_item = false
		pick.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		pick.tooltip_text = "Stands in the Draft, Match and Standings scenes" if i == 0 else "Stands in the Draft and Standings scenes"
		pick.item_selected.connect(func(at: int) -> void: _obs.set_webcam(i, pick.get_item_metadata(at)))
		_casters.add_child(pick)
		_webcams.append(pick)


## Keeps the lists a readable width, in the middle of a wide window.
func _fit(margin: MarginContainer) -> void:
	var side := int(maxf(DarkRelay.SP_6, (size.x - WIDTH) / 2.0))
	margin.add_theme_constant_override("margin_left", side)
	margin.add_theme_constant_override("margin_right", side)
	BroadcastGraphics.fit(_standings, size)


func _header() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DarkRelay.SP_4)
	var logo := TextureRect.new()
	var shape := RelayLogo.logo_size()
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(96.0 * shape.x / shape.y, 96.0)
	logo.texture = RelayLogo.logo_texture(192.0)
	row.add_child(logo)
	var title := DarkRelay.title_label("Spectator", DarkRelay.FS_DISPLAY, DarkRelay.UI_LINE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(title)
	if BuildChannel.is_dev():
		row.add_child(DarkRelay.label("DEV Build", DarkRelay.FS_BODY, DarkRelay.WARN))
	var who := AccountSession.display_name()
	if who != "":
		row.add_child(DarkRelay.label(who, DarkRelay.FS_BODY))
	for b in [_button("Settings", Audio.open_settings), _button("Quit", get_tree().quit)]:
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(b)
	return row


## A titled panel. Returns the column to fill; the panel is its "panel" meta.
func _panel(text: String, note: Label, action: Button) -> VBoxContainer:
	var panel := PanelContainer.new()
	var box := DarkRelay.window_style()
	box.set_content_margin_all(DarkRelay.SP_4)
	panel.add_theme_stylebox_override("panel", box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DarkRelay.SP_2)
	panel.add_child(col)
	col.set_meta("panel", panel)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", DarkRelay.SP_4)
	if text != "":
		head.add_child(DarkRelay.title_label(text))
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(note)
	head.add_child(action)
	col.add_child(head)
	return col


## Servers that aren't in the list: a friend's hosted match or an event server.
func _address_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DarkRelay.SP_2)
	_address.placeholder_text = "Address:Port"
	_address.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_address.text_submitted.connect(func(_text: String) -> void: _watch_address())
	row.add_child(_address)
	_password.placeholder_text = "Password (If It Has One)"
	_password.secret = true
	_password.custom_minimum_size.x = 240.0
	_password.text_submitted.connect(func(_text: String) -> void: _watch_address())
	row.add_child(_password)
	row.add_child(_button("Watch Live", _watch_address))
	row.hide()
	return row


func _toggle_by_address() -> void:
	_by_address.visible = not _by_address.visible
	if _by_address.visible:
		_address.grab_focus()


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(120.0, DarkRelay.H_MD)
	b.pressed.connect(action)
	return b


## One match or replay: the map, a title over a caption, a few words and a button,
## with a second one before it if there is one. `live` lights the row up.
func _row(map: String, title: Control, caption: String, words: String, action: Button, second: Button = null, live := false) -> Control:
	var well := PanelContainer.new()
	var box := DarkRelay.inset_style()
	box.set_content_margin_all(DarkRelay.SP_2)
	if live:
		box.bg_color = DarkRelay.INSET.lerp(DarkRelay.UI_LINE, 0.16)
	well.add_theme_stylebox_override("panel", box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DarkRelay.SP_4)
	well.add_child(row)
	var pic := TextureRect.new()
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.custom_minimum_size = Vector2(THUMB, THUMB)
	var art := "res://art/minimap/%s.png" % map
	if map in MatchSetup.MAPS and ResourceLoader.exists(art):
		pic.texture = load(art)
	row.add_child(pic)
	var text := VBoxContainer.new()
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", DarkRelay.SP_1)
	text.add_child(title)
	var under := DarkRelay.label(caption, DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	under.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	text.add_child(under)
	row.add_child(text)
	if live:
		row.add_child(Dot.new(DarkRelay.BAD))
	row.add_child(DarkRelay.label(words, DarkRelay.FS_SUB))
	if second != null:
		second.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(second)
	action.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	action.custom_minimum_size.x = 140.0
	row.add_child(action)
	return well


## The status line. Empty text clears it.
func _say(text: String, bad := false) -> void:
	_status.text = text
	_status.add_theme_color_override("font_color", DarkRelay.BAD if bad else DarkRelay.SIGNAL)


# ------------------------------------------------------------ live matches

func _look_for_matches() -> void:
	if _http.get_http_client_status() == HTTPClient.STATUS_DISCONNECTED:
		_http.request("http://%s:%d/v1/matches" % [match_host, DIRECTORY_PORT])


func _on_matches(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var data = JSON.parse_string(body.get_string_from_utf8()) if result == HTTPRequest.RESULT_SUCCESS and code == 200 else null
	if data is Dictionary and data.get("matches") is Array:
		show_matches(data.matches)
	else:
		show_matches(null)


## `list` is the lobby service's rows, or null when it didn't answer.
func show_matches(list: Variant) -> void:
	var rows: Array = list.filter(watchable) if list is Array else []
	_matches_note.text = "The server's match list isn't answering. Trying again." if list == null \
			else "No matches right now. This list updates by itself." if rows.is_empty() else "Updates every few seconds"
	# Rebuilding every few seconds would drop the keyboard focus and hover.
	var key := JSON.stringify(rows)
	if key == _shown_matches:
		return
	_shown_matches = key
	_tabs[LIVE].text = LIVE if rows.is_empty() else "%s (%d)" % [LIVE, rows.size()]
	_clear(_matches)
	for m in rows:
		var fits := int(m.protocol) == DedicatedServer.PROTOCOL_VERSION
		var phase := str(m.phase)
		var watch := _button("Watch Live" if fits else "Different Version", _watch.bind(match_host, int(m.port), str(m.name).left(48)))
		watch.disabled = not fits or is_busy()
		watch.set_meta("ready", fits)
		if fits:
			DarkRelay.make_primary(watch)
		var caption := "%s · %s · %d Of %d Players" % [MatchSetup.map_title(str(m.map)),
			MatchSetup.size_label(clampi(int(m.team_size), 1, 5), str(m.map)), int(m.players), int(m.max_players)]
		if m.get("event_match", "") == RankedMatch.UNRANKED:
			caption += " · Queue Match, Shown 3 Minutes Late"
		_matches.add_child(_row(str(m.map), DarkRelay.title_label(str(m.name).left(48), DarkRelay.FS_SUB), caption,
			PHASES.get(phase, ""), watch, null, phase == DedicatedServer.PHASE_MATCH))


## Ranked matches are for their ten players only.
static func watchable(m: Variant) -> bool:
	return m is Dictionary and m.has_all(["port", "name", "phase", "map", "team_size", "players", "max_players", "protocol"]) \
			and int(m.port) in range(1, 65536) and m.get("event_match", "") != RankedMatch.RANKED


func _watch_address() -> void:
	var text := _address.text.strip_edges()
	var split := text.rfind(":")
	var port := text.substr(split + 1)
	if split < 1 or not port.is_valid_int() or not int(port) in range(1, 65536):
		_say("Type the server's address and port, like 192.168.1.20:7777.", true)
		return
	_watch(text.left(split).trim_prefix("[").trim_suffix("]"), int(port), "", _password.text)


func _watch(host: String, port: int, match_name: String, password := "") -> void:
	if is_busy():
		return
	_net.match_name = match_name
	_net.join_password = password
	_net.want_spectate = true
	_target = match_name if match_name != "" else "%s:%d" % [host, port]
	if _net.start_client(host, port) != OK:
		_fail("Couldn't start connecting to %s." % _target)
		return
	_connect_left = CONNECT_TIMEOUT
	_say("Connecting to %s…" % _target)
	_show_busy()


## True while connecting to a match or downloading a replay.
func is_busy() -> bool:
	return _connect_left >= 0.0 or _fetch != null


func _show_busy() -> void:
	_cancel.visible = is_busy()
	for list in [_matches, _replays, _cup.rows]:
		for b in list.find_children("*", "Button", true, false):
			b.disabled = is_busy() or not b.get_meta("ready", true)
	_delete_all.disabled = is_busy()


func _stop_trying() -> void:
	_stop_connecting()
	if _fetch != null:
		_fetch.queue_free()
		_fetch = null
	_say("")
	_show_busy()


func _stop_connecting() -> void:
	MatchLoading.cancel(self)
	_connect_left = -1.0
	_net.leave()


func _fail(message: String) -> void:
	_stop_connecting()
	_say(message, true)
	_show_busy()


func _on_connected() -> void:
	_connect_left = CONNECT_TIMEOUT
	_say("Connected. Waiting for the match…")


func _on_lobby(info: Dictionary) -> void:
	if _net.replaying:
		return
	_connect_left = CONNECT_TIMEOUT
	var phase := str(info.get("phase", ""))
	# In a match, and on its results screen, _welcome follows.
	if phase == DedicatedServer.PHASE_MATCH or phase == DedicatedServer.PHASE_RESULTS:
		# With a spectator delay the welcome waits for the delay to pass.
		var delay := float(info.get("watch_delay", 0.0))
		_connect_left += delay
		_say("Joining the match…" if delay <= 0.0 else "This match is shown %d seconds late. The picture comes on after that." % int(delay))
		return
	_connect_left = -1.0
	MatchLoading.change(self, MainMenu.LOBBY_SCENE, "Match Lobby", _fail)


func _on_welcomed(_champ_id: int, _team: int) -> void:
	if _net.replaying:
		return
	_connect_left = -1.0
	MatchLoading.change(self, MainMenu.ONLINE_SCENE, "Joining Match", _fail)


func _on_rejected(reason: String) -> void:
	_fail("The server said: " + reason)


func _on_disconnected() -> void:
	_fail("The connection to %s closed." % _target)


# ------------------------------------------------------------ replays

func _look_for_replays() -> void:
	_show_replays()
	_look_for_shared()
	var files := ReplayRecorder.list(REPLAY_DIR).slice(0, MAX_REPLAYS)
	files = files.filter(func(f: Dictionary) -> bool: return not _summaries.has(_key(f)))
	if files.is_empty() or _task >= 0:
		return
	_task = WorkerThreadPool.add_task(_read_summaries.bind(files), false, "Replay list")


func _look_for_shared() -> void:
	_next_shared = SHARED_SECONDS
	if replay_host != "" and _shared_http.get_http_client_status() == HTTPClient.STATUS_DISCONNECTED:
		_shared_http.request("http://%s:%d/replays" % [replay_host, replay_port])


## On a worker thread: a long list of long matches takes a second or two.
func _read_summaries(files: Array) -> void:
	var found := {}
	for f in files:
		if _stop:
			return
		found[_key(f)] = ReplaySummary.read(f.path)
	_summaries_ready.call_deferred(found)


func _summaries_ready(found: Dictionary) -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	_summaries.merge(found, true)
	_show_replays()


static func _key(f: Dictionary) -> String:
	return "%s|%d" % [f.path, f.bytes]


func _on_shared(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var rows = JSON.parse_string(body.get_string_from_utf8()) if result == HTTPRequest.RESULT_SUCCESS and code == 200 else null
	if not rows is Array:
		return
	rows = rows.filter(func(r) -> bool: return r is Dictionary and ReplayShare.valid_name(str(r.get("name", ""))))
	# Rebuilding an unchanged list would drop the keyboard focus and hover.
	if rows == _shared:
		return
	_shared = rows
	_show_replays()


## The replays to list, newest first: the files here, then what only the server
## has, without those another version recorded (they can't be played).
func replay_rows() -> Array:
	var out := []
	var here := {}
	for f in ReplayRecorder.list(REPLAY_DIR):
		here[f.name] = true
		out.append({"name": f.name, "path": f.path, "bytes": f.bytes, "about": _summaries.get(_key(f))})
	for r in _shared:
		if not here.has(r.name) and int(r.get("protocol", DedicatedServer.PROTOCOL_VERSION)) == DedicatedServer.PROTOCOL_VERSION:
			out.append({"name": r.name, "path": "", "bytes": int(r.get("bytes", 0)), "about": r})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.name > b.name)
	return out.slice(0, MAX_REPLAYS)


func _show_replays() -> void:
	_clear(_replays)
	_delete_all.visible = not ReplayRecorder.list(REPLAY_DIR).is_empty()
	var rows := replay_rows()
	_tabs[REPLAYS].text = REPLAYS if rows.is_empty() else "%s (%d)" % [REPLAYS, rows.size()]
	_replays_note.text = "Matches recorded on the server and on this computer" if not rows.is_empty() \
			else "No replays yet. Open a .rrep file, or come back after a recorded match."
	for r in rows:
		_replays.add_child(_replay_row(r))
	_show_busy()


func _replay_row(r: Dictionary) -> Control:
	var about: Dictionary = r.about if r.about is Dictionary else {}
	# replay_2026-12-23T21-44-31_prime-7990.rrep
	var parts: PackedStringArray = str(r.name).get_basename().split("_")
	var map := str(about.get("map", parts[2].get_slice("-", 0) if parts.size() > 2 else ""))
	var when := local_time(parts[1] if parts.size() > 1 else "")
	var caption := MatchSetup.map_title(map) + (" · " + when if when != "" else "")
	var words := ""
	var button: Button
	var delete: Button = null
	var old: bool = about.has("protocol") and int(about.protocol) != DedicatedServer.PROTOCOL_VERSION
	if r.path == "":
		words = "%.1f MB" % (r.bytes / 1048576.0)
		button = _button("Download And Play", _download.bind(r.name))
	else:
		button = _button("Play", _play.bind(r.path))
		delete = _button("Delete", _ask_delete.bind(r, MatchSetup.map_title(map) + (" · " + when if when != "" else "")))
	if r.about is Dictionary and about.is_empty():
		caption += " · This file can't be read"
	elif old:
		caption += " · Recorded on patch %s, too old for this version" % str(about.get("build", "?"))
	elif int(about.get("winner", -1)) >= 0:
		caption += " · %s Won %s" % [_team(about, int(about.winner)), _score(about)]
	elif about.has("winner"):
		caption += " · Stopped Before The End"
	if float(about.get("seconds", 0.0)) > 0.0:
		words = "%d:%02d" % [int(about.seconds) / 60, int(about.seconds) % 60]
	button.set_meta("ready", not old and not (r.about is Dictionary and about.is_empty()))
	return _row(map, _teams_title(about, map), caption, words, button, delete)


## "Deep Field vs Red Shift", each in its team's color.
func _teams_title(about: Dictionary, map: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DarkRelay.SP_2)
	for t in MatchSetup.teams_on(map):
		if t > 0:
			row.add_child(DarkRelay.title_label("vs", DarkRelay.FS_SUB, DarkRelay.TEXT_3))
		row.add_child(DarkRelay.title_label(_team(about, t), DarkRelay.FS_SUB, Game.team_color(t)))
	return row


func _team(about: Dictionary, team: int) -> String:
	var names = about.get("team_names")
	if names is Array and team < names.size() and str(names[team]).strip_edges() != "":
		return str(names[team])
	return "%s Team" % Game.side_name(team)


## The winner's kills first: "24 to 19".
func _score(about: Dictionary) -> String:
	var kills: Array = about.kills.duplicate()
	if int(about.winner) >= kills.size():
		return ""
	var first = kills.pop_at(int(about.winner))
	return " To ".join(([first] + kills).map(func(n) -> String: return str(int(n))))


## A replay's UTC stamp ("2026-12-23T21-44-31") as local time: "Dec 23, 4:44 PM".
static func local_time(stamp: String) -> String:
	var halves := stamp.split("T")
	if halves.size() != 2:
		return ""
	var unix := Time.get_unix_time_from_datetime_string("%sT%s" % [halves[0], halves[1].replace("-", ":")])
	if unix <= 0:
		return ""
	var d := Time.get_datetime_dict_from_unix_time(unix + int(Time.get_time_zone_from_system().bias) * 60)
	return "%s %d, %d:%02d %s" % [MONTHS[d.month - 1], d.day, (d.hour + 11) % 12 + 1, d.minute, "PM" if d.hour >= 12 else "AM"]


func _play(path: String) -> void:
	if is_busy():
		return
	var why := ReplayPlayer.play(get_tree(), path)
	if why != "":
		_say(why, true)


func _ask_delete(r: Dictionary, title: String) -> void:
	var question := "Delete this replay?\n%s · %s\nIt goes to your Recycle Bin." % [title, DeleteReplaysPrompt.size_text([r])]
	if _shared.any(func(s: Dictionary) -> bool: return s.name == r.name):
		question += "\nThe server has it too, so you can download it again for now."
	_ask([r], question)


## Every replay saved here, the ones too old to play and past the list's end too.
func _ask_delete_all() -> void:
	var files := ReplayRecorder.list(REPLAY_DIR)
	if files.size() == 1:
		_ask(files, "Delete the only replay on this computer?\nIt takes up %s and goes to your Recycle Bin." % DeleteReplaysPrompt.size_text(files))
	elif not files.is_empty():
		_ask(files, "Delete all %d replays on this computer?\nThey take up %s and go to your Recycle Bin.\nReplays on the server stay there." % [
			files.size(), DeleteReplaysPrompt.size_text(files)])


func _ask(files: Array, question: String) -> void:
	if is_busy() or get_node_or_null("DeletePrompt") != null:
		return
	var prompt := DeleteReplaysPrompt.new(files, question)
	prompt.name = "DeletePrompt"
	prompt.before = _stop_reading
	prompt.finished.connect(_deleted)
	add_child(prompt)


## Windows won't delete a file that the list is still being read from.
func _stop_reading() -> void:
	if _task < 0:
		return
	_stop = true
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	_stop = false


func _deleted(count: int, failed: int) -> void:
	if failed > 0:
		_say("%d replay%s couldn't be deleted. Close any other program that has %s open and try again." % [
			failed, "" if failed == 1 else "s", "it" if failed == 1 else "them"], true)
	else:
		_say("Replay deleted." if count == 1 else "%d replays deleted." % count)
	_look_for_replays()


func _download(file: String) -> void:
	if is_busy():
		return
	_fetch = ReplayFetch.new()
	add_child(_fetch)
	_fetch.finished.connect(_downloaded.bind(file))
	_say("Downloading the replay…")
	_show_busy()
	_fetch.start_one(replay_host, replay_port, file, REPLAY_DIR)


func _downloaded(_count: int, error: String, file: String) -> void:
	_fetch = null
	_show_busy()
	if error != "":
		_say(error, true)
		return
	_say("")
	_look_for_replays()
	_play(REPLAY_DIR.path_join(file))


func _pick_file() -> void:
	if _file_dialog == null:
		_file_dialog = FileDialog.new()
		_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
		_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		_file_dialog.use_native_dialog = true
		_file_dialog.title = "Open A Replay File"
		_file_dialog.filters = PackedStringArray(["*.%s;Relay replays" % ReplayRecorder.EXTENSION])
		_file_dialog.file_selected.connect(_play)
		add_child(_file_dialog)
	_file_dialog.popup_centered_ratio(0.6)


static func _clear(list: Node) -> void:
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()


## A filled circle: ready, not ready or live.
class Dot extends Control:
	var color: Color:
		set(value):
			color = value
			queue_redraw()

	func _init(col: Color) -> void:
		color = col
		custom_minimum_size = Vector2(12, 12)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func _draw() -> void:
		draw_circle(size / 2.0, 6.0, color)


## One thing a broadcast needs, and how it stands in words.
class ReadyLine extends HBoxContainer:
	var note := DarkRelay.label("", DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	var _dot := Dot.new(DarkRelay.TEXT_3)

	func _init(title: String) -> void:
		add_theme_constant_override("separation", DarkRelay.SP_3)
		add_child(_dot)
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.add_theme_constant_override("separation", 0)
		add_child(text)
		text.add_child(DarkRelay.label(title, DarkRelay.FS_BODY))
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.add_child(note)

	func show_state(good: bool, words: String) -> void:
		_dot.color = DarkRelay.GOOD if good else DarkRelay.TEXT_3
		note.text = words
