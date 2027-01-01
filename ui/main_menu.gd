class_name MainMenu
extends Control
## Play opens bot matches, Online and Practice Range. Collection opens
## ui/collection_screen.gd over the menu: Voyagers, Skins, Styles, Items And
## Builds and the Draft Tool. Patch Notes, Settings, Feedback and Quit are
## available directly. BuildInfo appears in the lower left.
##
## Play Vs Bots opens the map dropdown and remembers the choice in
## user://client.cfg. Online opens the match directory, with direct
## connections and hosting below it. The lobby and draft lead to the
## online match (net/client.tscn). Joining a match
## already in progress skips the lobby: the server hands us a bot's champion.
## Host game starts a dedicated server in the background (a headless copy of
## this game) on the map and team size picked beside it, and joins it;
## friends join the host's address. In the lobby the host can change both
## for the next match. Going back to the menu or quitting stops it. The last
## address, port, host map and team size are remembered in user://client.cfg.
## Your name (PlayerProfile) sits at the top of the Multiplayer screen: it
## floats over your champion in matches and names you in the lobby. It's
## checked as you type and saved when valid.
##
## Behind it all, a live 3D scene (ui/menu_scene_3d.gd): a featured Voyager on
## a lit pedestal in front of a Relay Gate, swapping every few seconds. Settings
## > Video > Menu Background can swap it for looping teamfight clips
## (ui/menu_key_art.gd). Over either sits the moving space layer
## (ui/menu_space_fx.gd: drifting stars, nebula
## haze, pulsing relay beacons). On the first menu of a launch the logo fades
## in while a relay ring sweeps out from behind it; a light glint crosses the
## logo now and then. None of it moves a button or a label: the motion is all
## in shaders and opacity, never in position, size or scale.
##
## Started with `-- --server` (for example `MOBA.exe --headless -- --server
## --port=7777`), it skips the menu and runs a dedicated server instead.

## The Official Relay Discord invite (the Discord icon button).
const DISCORD_INVITE := "https://discord.gg/hCCgKKyq9p"
const COL_DISCORD := Color("8EA1FF")
## The game's website (the Relay logo button opposite the Discord button).
const WEBSITE_URL := "https://relaymoba.com"
## The logo fills most of its square (its ring has a soft glow at the edge).
const WEBSITE_ICON := 40
## The Discord button is a square as tall as the menu buttons, with the icon inside.
const DISCORD_SIZE := 48
const DISCORD_ICON := 28
## The Discord logo (Simple Icons, CC0), 24x24.
const DISCORD_SVG := '<svg viewBox="0 0 24 24" width="24" height="24" xmlns="http://www.w3.org/2000/svg"><path fill="#FFFFFF" d="M20.317 4.3698a19.7913 19.7913 0 00-4.8851-1.5152.0741.0741 0 00-.0785.0371c-.211.3753-.4447.8648-.6083 1.2495-1.8447-.2762-3.68-.2762-5.4868 0-.1636-.3933-.4058-.8742-.6177-1.2495a.077.077 0 00-.0785-.037 19.7363 19.7363 0 00-4.8852 1.515.0699.0699 0 00-.0321.0277C.5334 9.0458-.319 13.5799.0992 18.0578a.0824.0824 0 00.0312.0561c2.0528 1.5076 4.0413 2.4228 5.9929 3.0294a.0777.0777 0 00.0842-.0276c.4616-.6304.8731-1.2952 1.226-1.9942a.076.076 0 00-.0416-.1057c-.6528-.2476-1.2743-.5495-1.8722-.8923a.077.077 0 01-.0076-.1277c.1258-.0943.2517-.1923.3718-.2914a.0743.0743 0 01.0776-.0105c3.9278 1.7933 8.18 1.7933 12.0614 0a.0739.0739 0 01.0785.0095c.1202.099.246.1981.3728.2924a.077.077 0 01-.0066.1276 12.2986 12.2986 0 01-1.873.8914.0766.0766 0 00-.0407.1067c.3604.698.7719 1.3628 1.225 1.9932a.076.076 0 00.0842.0286c1.961-.6067 3.9495-1.5219 6.0023-3.0294a.077.077 0 00.0313-.0552c.5004-5.177-.8382-9.6739-3.5485-13.6604a.061.061 0 00-.0312-.0286zM8.02 15.3312c-1.1825 0-2.1569-1.0857-2.1569-2.419 0-1.3332.9555-2.4189 2.157-2.4189 1.2108 0 2.1757 1.0952 2.1568 2.419 0 1.3332-.9555 2.4189-2.1569 2.4189zm7.9748 0c-1.1825 0-2.1569-1.0857-2.1569-2.419 0-1.3332.9554-2.4189 2.1569-2.4189 1.2108 0 2.1757 1.0952 2.1568 2.419 0 1.3332-.946 2.4189-2.1568 2.4189Z"/></svg>'
const OFFLINE_SCENE := "res://main.tscn"
const PRACTICE_SCENE := "res://practice.tscn"
const ONLINE_SCENE := "res://net/client.tscn"
const LOBBY_SCENE := "res://net/lobby.tscn"
const SERVER_SCENE := "res://net/server.tscn"
const CONFIG_PATH := "user://client.cfg"
## The BETA test server in the cloud (its own Vultr box; the address is also in
## deploy/server/beta-host.txt on main). The BETA client's Join screen starts
## filled in with it. Empty on a client that has no such server.
const BETA_SERVER := "64.177.126.159"
const BETA_SERVER_PORT := 7778
## The LIVE server. The main client's Join screen starts filled in with it
## when the player has no saved address yet.
const LIVE_SERVER := "64.177.8.184"
## Where the LIVE server used to be: a saved one of these gives way to LIVE_SERVER.
const OLD_LIVE_SERVERS: Array[String] = ["149.28.122.181"]
const LIVE_SERVER_PORT := 7777
const CONNECT_TIMEOUT := 8.0
## How long Host Game keeps retrying its own server. A slow or busy computer
## can take longer than CONNECT_TIMEOUT to boot it and open the port.
const HOST_START_TIMEOUT := 60.0
const SETUP: MatchSetup = preload("res://data/match_setup.tres")
## Seconds the logo takes to fade in on the first menu of a launch.
const LOGO_FADE := 1.4
## Height of the logo on the menu, in pixels at the base 1600 x 900 window.
const LOGO_HEIGHT := 208.0
## The smallest the logo gets, in short windows and at large UI scales.
const LOGO_MIN_HEIGHT := 112.0
## Height the Online page needs around the logo and its list of matches.
const JOIN_REST := 268.0

## A glint of light that crosses the logo every few seconds. Shader only, so
## the label itself never moves or resizes.
const LOGO_SHADER := """
shader_type canvas_item;
uniform float width = 600.0;
uniform float period = 9.0;
uniform vec4 glint : source_color = vec4(1.0);
varying vec2 local;
void vertex() {
	local = VERTEX;
}
void fragment() {
	float t = fract(TIME / period) * 2.2 - 0.6;
	float x = local.x / width - local.y / width * 0.35;
	float band = exp(-pow((x - t) / 0.06, 2.0));
	COLOR.rgb = mix(COLOR.rgb, glint.rgb, band * 0.55 * COLOR.a);
}
"""

## A message to show when the menu opens (set before returning here, for
## example "Lost connection to the server.").
static var notice := ""
## The captain draft whose match the player is in. The menu opens it again when
## they come back.
static var draft_code := ""
## "host:port" for tests to load captain drafts on, instead of the channel's server.
static var draft_server := ""

var _net: DedicatedServer = null
var _key_version := Keybinds.version
var _settings_button: Button
var _main_box: VBoxContainer
var _play_box := VBoxContainer.new()
var _play_button: Button
var _tutorial_button: Button
var _practice_button: Button
var _play_back: Button
## New players (core/first_matches.gd): the card on top of the Play list and
## the link that ends the plan.
var _start_here := StartHereCard.new()
var _played_before: LinkButton
var _collection_button: Button
var _shop_button: Button
## Play > Unranked and Play > Ranked. Each is hidden while its queue is
## switched off (RankedClient.available).
var _unranked_button: Button
var _ranked_button: Button
var _online_button: Button
## Your level, badge and Keys, top right. Hidden without an account.
var _chip := ProfileChip.new()
var _friends := FriendsButton.new()
var _join_box: VBoxContainer
var _direct := VBoxContainer.new()
var _direct_toggle: Button
var _directory := preload("res://ui/match_directory.gd").new()
static var _cli_join_checked := false
var _address: LineEdit
var _name: LineEdit
var _name_hint: Label
var _port: SpinBox
var _connect: Button
## Join the same server as a spectator (no seat, sees the whole map).
var _spectate: Button
## Server password (tournament servers), sent with Join and Spectate. Not saved.
var _password: LineEdit
## Replays list (Multiplayer > Replays): files the server recorded with
## --record into user://replays (Host game servers write there too).
var _replay_box: VBoxContainer
var _replay_list: VBoxContainer
var _replay_delete_all: Button
var _host_record: CheckBox
var _fetch_button: Button
var _host: Button
var _host_size: SpinBox
var _host_map: OptionButton
## The map dropdown that opens under the Play Vs Bots button (item
## metadata: a MatchSetup.MAP_* id). Picking a map starts.
var _single_map := VBoxContainer.new()
var _single_button: Button
## The map picked last (a MatchSetup.MAP_* id), checked in the dropdown.
var _single_choice := MatchSetup.MAP_PRIME
var _status: Label
var _connect_left := -1.0
var _connect_target := ""
## Connecting for this captain draft's screen, which stays open meanwhile and
## says what went wrong. Its code, "" for every other way to connect.
var _draft_screen: CaptainDraftScreen = null
var _draft_join := ""
## Seconds Host Game still waits for its own server to answer (-1: not hosting).
var _host_wait_left := -1.0
var _menu_center: ScrollContainer
## The Online panel's scroll area (name, match directory, Direct Connect).
var _join_scroll: ScrollContainer
## What the Online panel scrolls; the panel is as tall as this needs.
var _join_body: VBoxContainer
var _collection: CollectionScreen = null
var _shop: ShopScreen = null
## The background: MenuScene3D, or MenuKeyArt with Menu Background on Fight Clips.
var _art: Control
var _column: Control
var _version: Label
var _space: MenuSpaceFX
var _title: TextureRect
## Window title. It is set here because project.godot's config/name still says
## "Ryan's Relay": the settings and replays folder is named after it.
const GAME_TITLE := "The Relay"
## Window title the BETA client shows; players know it as the DEV BUILD.
const DEV_BUILD_TITLE := "The Relay DEV BUILD"
## The small "DEV BUILD" tag under the logo (BETA client only), else null.
var _beta_tag: Label = null


## Left margin of the menu column at 100% UI scale.
const MENU_LEFT := 120
## Width of the Online and Replays panels' lists, and the shortest Online list.
const PANEL_W := 520.0
const JOIN_MIN_H := 240.0

func _ready() -> void:
	if "--server" in OS.get_cmdline_user_args():
		get_tree().change_scene_to_file.call_deferred(SERVER_SCENE)
		return
	if SpectatorApp.on():
		get_tree().change_scene_to_file.call_deferred(SpectatorApp.HOME_SCENE)
		return
	FirstMatches.leave()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build()
	_load_config()
	_status.text = notice
	if draft_code == "":
		notice = ""
	_setup_net.call_deferred()
	# F3 playtest notes Discord hasn't had yet (saved offline, or before
	# they were sent) go out now (core/playtest_relay.gd).
	PlaytestRelay.kick(get_tree())
	AbilityIcons.prefetch_portraits()
	ShaderWarm.ahead(get_tree())


func _setup_net() -> void:
	_net = DedicatedServer.instance(get_tree())
	_net.leave()
	_net.stop_local_server()
	_net.connected_to_server.connect(_on_connected)
	_net.lobby_received.connect(_on_lobby)
	_net.welcomed.connect(_on_welcomed)
	_net.rejected.connect(_on_rejected)
	_net.disconnected.connect(_on_disconnected)
	var ranked := RankedClient.instance(get_tree())
	ranked.changed.connect(_show_ranked)
	_show_ranked()
	if ranked.open_screen == RankedMatch.RANKED:
		open_ranked()
	elif ranked.open_screen == RankedMatch.UNRANKED:
		open_unranked()
	ranked.refresh()
	if not _cli_join_checked:
		_cli_join_checked = true
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--join=") or arg.begins_with("--spectate="):
				var address := arg.get_slice("=", 1)
				var split := address.rfind(":")
				var port_text := address.substr(split + 1)
				if split < 1 or not port_text.is_valid_int() or int(port_text) < 1 or int(port_text) > 65535:
					_show_join()
					_status.text = "Enter A Server Address And Port."
					return
				_address.text = address.left(split).trim_prefix("[").trim_suffix("]")
				_port.value = int(port_text)
				_show_join()
				_on_connect(arg.begins_with("--spectate="))
				return
	join_friend()
	if draft_code != "" and not _join_box.visible:
		open_captain_draft(draft_code, notice)
	draft_code = ""
	notice = ""


func _build() -> void:
	_art = _make_background()
	add_child(_art)
	Display.menu_background_changed.connect(_on_menu_background_changed)
	var first_menu := not MenuSpaceFX.intro_played
	_space = MenuSpaceFX.new()
	add_child(_space)
	add_child(_menu_backing())
	_menu_center = ScrollContainer.new()
	_menu_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu_center.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_menu_center.follow_focus = true
	add_child(_menu_center)
	# Left-anchored column (design system): the menu sits on a dark falloff
	# on the left and the background video keeps the rest of the screen.
	var center := MarginContainer.new()
	center.name = "MenuMargin"
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.add_theme_constant_override("margin_left", MENU_LEFT)
	center.add_theme_constant_override("margin_right", DarkRelay.SP_5)
	_menu_center.add_child(center)
	var middle := VBoxContainer.new()
	middle.alignment = BoxContainer.ALIGNMENT_CENTER
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.add_child(middle)
	_version = _version_label()
	add_child(_version)
	add_child(_chip)
	_chip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, DarkRelay.SP_4)
	_chip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_chip.pressed.connect(open_profile)
	_refresh_chip.call_deferred()
	add_child(_friends)
	_friends.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, DarkRelay.SP_4)
	_friends.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_friends.offset_top = _chip.offset_top + _chip.custom_minimum_size.y + DarkRelay.SP_2
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 18)
	col.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	middle.add_child(col)
	_art.set("column", col)
	_column = col
	col.resized.connect(_fit_corner_labels)
	_menu_center.resized.connect(_fit_corner_labels)

	# The logo (RelayLogo). _fit_logo sizes and draws it.
	var title := TextureRect.new()
	title.name = "Logo"
	title.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	title.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	title.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glint := ShaderMaterial.new()
	glint.shader = Shader.new()
	glint.shader.code = LOGO_SHADER
	glint.set_shader_parameter("glint", DarkRelay.SIGNAL)
	title.material = glint
	_title = title
	title.resized.connect(_on_title_resized)
	title.item_rect_changed.connect(_fit_chip)
	resized.connect(_fit_chip)
	_fit_logo()
	get_viewport().size_changed.connect(_fit_logo)
	col.add_child(title)
	_space.ring_from = title
	get_window().title = GAME_TITLE
	if _is_beta_client():
		# Players see the BETA client as the DEV BUILD. Its project name stays
		# "Ryan's Relay BETA" (project.godot's ".dev" override) so the settings
		# folder and replays stay put.
		get_window().title = DEV_BUILD_TITLE
		_beta_tag = Label.new()
		_beta_tag.name = "BetaTag"
		_beta_tag.text = "D E V   B U I L D"
		_beta_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_beta_tag.add_theme_font_size_override("font_size", DarkRelay.FS_BODY)
		_beta_tag.add_theme_font_override("font", DarkRelay.display_font(true))
		_beta_tag.add_theme_color_override("font_color", DarkRelay.WARN)
		_beta_tag.add_theme_color_override("font_outline_color", DarkRelay.VOID)
		_beta_tag.add_theme_constant_override("outline_size", 6)
		col.add_child(_beta_tag)
	if first_menu:
		# Opacity only: the logo keeps its place from the first frame.
		for n: Control in [title, _beta_tag]:
			if n != null:
				n.modulate.a = 0.0
				create_tween().tween_property(n, "modulate:a", 1.0, LOGO_FADE).set_delay(0.25).set_trans(Tween.TRANS_SINE)

	_main_box = VBoxContainer.new()
	_main_box.add_theme_constant_override("separation", 12)
	col.add_child(_main_box)
	_play_box.add_theme_constant_override("separation", 12)
	_play_box.hide()
	add_to_group("first_matches_menu")
	col.add_child(_play_box)
	col.add_child(_single_map)
	_play_button = _button("Play", func(): _show_list())
	# Play is the screen's one primary action.
	DarkRelay.make_primary(_play_button)
	_play_button.add_theme_font_override("font", DarkRelay.display_font(true))
	_play_button.add_theme_font_size_override("font_size", 28)
	_play_button.custom_minimum_size.y = 64
	_collection_button = _button("Collection", open_collection)
	_feature_tip(_collection_button, "Your Voyagers, Skins And Styles, Item Builds And The Draft Tool", "collection")
	_main_box.add_child(_play_button)
	_shop_button = _button("Shop", open_shop)
	_feature_tip(_shop_button, "Skins, And Everything Else You Can Wear", "shop")
	# Side by side, so the menu still fits a 720p window and large UI scales.
	var yours := HBoxContainer.new()
	yours.add_theme_constant_override("separation", 12)
	for b: Button in [_collection_button, _shop_button]:
		b.custom_minimum_size.x = 0
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		yours.add_child(b)
	_main_box.add_child(yours)
	_unranked_button = _button("Unranked", open_unranked)
	_unranked_button.name = "UnrankedButton"
	_unranked_button.tooltip_text = NewContent.tag_feature("Find A 5v5 Match, Alone Or With Up To Four Friends", "unranked")
	_unranked_button.hide()
	_play_box.add_child(_unranked_button)
	_ranked_button = _button("Ranked", open_ranked)
	_ranked_button.name = "RankedButton"
	_ranked_button.tooltip_text = NewContent.tag_feature("Climb From Orbit To Galactic In Full 5v5 Matches, Alone Or With A Friend", "ranked")
	_ranked_button.hide()
	_play_box.add_child(_ranked_button)
	_play_box.add_child(_single_player_button())
	_online_button = _button("Online", _show_join)
	_play_box.add_child(_online_button)
	var practice := _button("Practice Range", open_practice_range)
	practice.tooltip_text = NewContent.tag_feature("Try Any Voyager's Kit On Training Dummies: No Cooldowns, Free Items, Bots And A Damage Meter", "practice_range")
	_practice_button = practice
	_play_box.add_child(practice)
	var tutorial := _button("Tutorial ✓" if PlayerProfile.tutorial_done() else "Tutorial", open_tutorial)
	tutorial.name = "TutorialButton"
	_tutorial_button = tutorial
	SettingsSync.applied.connect(_mark_tutorial)
	_play_box.add_child(_feature_tip(tutorial, "Learn To Play With Guided Offline Lessons: The Basics And The Delta", "delta_tutorial"))
	_play_back = _button("Back", _show_main)
	_play_box.add_child(_play_back)
	_start_here.pressed.connect(_go_start_here)
	_played_before = LinkButton.new()
	_played_before.name = "PlayedBefore"
	_played_before.text = "I've Played Before"
	_played_before.underline = LinkButton.UNDERLINE_MODE_ON_HOVER
	_played_before.tooltip_text = "Go Straight To The Normal Game With Every Option. Settings Can Bring This Back."
	_played_before.add_theme_font_size_override("font_size", DarkRelay.FS_BODY)
	_played_before.add_theme_color_override("font_color", DarkRelay.UI_LINE)
	_played_before.pressed.connect(func() -> void:
		FirstMatches.skip()
		_show_list())
	_fill_play_box()
	_main_box.add_child(_feature_tip(_button("Patch Notes", open_patch_notes),
		"Every Change To The Game, Newest First", "patch_notes"))
	# The shortcut lives in the tooltip, not on the button.
	_settings_button = _button("Settings", func() -> void: Audio.open_settings())
	_settings_button.name = "SettingsButton"
	_settings_tip()
	_main_box.add_child(_settings_button)
	_main_box.add_child(_button("Feedback", _open_feedback))
	# Quit and the Discord icon share the last row so the menu still fits a 720p window.
	var last_row := HBoxContainer.new()
	last_row.add_theme_constant_override("separation", 8)
	# The website square on the left balances the Discord square on the right,
	# so Quit's text sits on the same center line as the buttons above.
	last_row.add_child(_website_button())
	# Quit keeps the same filled box as the buttons above so it reads as a
	# button over the live 3D scene, not loose text.
	var quit := _button("Quit", func() -> void: get_tree().quit())
	quit.name = "QuitButton"
	quit.custom_minimum_size.x = 0
	quit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	last_row.add_child(quit)
	last_row.add_child(_discord_button())
	_main_box.add_child(last_row)

	_join_box = VBoxContainer.new()
	_join_box.add_theme_constant_override("separation", 12)
	_join_box.visible = false
	col.add_child(_join_box)
	var name_caption := _caption("Your Name (Shown Over Your Voyager)")
	_name = LineEdit.new()
	_name.text = AccountSession.display_name() if AccountSession.signed_in() else PlayerProfile.player_name()
	_name.editable = not AccountSession.signed_in()
	_name.max_length = PlayerProfile.MAX_LENGTH + 4
	_name.placeholder_text = "%d To %d Letters, Digits, Spaces, - _ ." % [PlayerProfile.MIN_LENGTH, PlayerProfile.MAX_LENGTH]
	_name.custom_minimum_size = Vector2(360, 40)
	_name.text_changed.connect(_on_name_changed)
	_name_hint = _caption("")
	_name_hint.add_theme_color_override("font_color", Color(1.0, 0.55, 0.45))
	_name_hint.visible = AccountSession.signed_in()
	if _name_hint.visible:
		_name_hint.text = "Signed In With Discord. Change Your Name In The Launcher."
	# The directory and hosting options sit on a dark panel so they read
	# over the background video (the Voyager select's colors).
	var matches_panel := PanelContainer.new()
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(VoyagerSelectLayout.BG, 0.92)
	panel_style.border_color = VoyagerSelectLayout.BORDER
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(DarkRelay.R_PANEL)
	panel_style.corner_detail = 1
	panel_style.set_content_margin_all(14)
	matches_panel.add_theme_stylebox_override("panel", panel_style)
	_join_box.add_child(matches_panel)
	var scroll_matches := ScrollContainer.new()
	_join_scroll = scroll_matches
	scroll_matches.custom_minimum_size = Vector2(PANEL_W, JOIN_MIN_H)
	get_viewport().size_changed.connect(_fit_join_panel)
	scroll_matches.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	matches_panel.add_child(scroll_matches)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)
	scroll_matches.add_child(body)
	_join_body = body
	body.minimum_size_changed.connect(_fit_join_panel)
	# Name first, inside the panel, then the match directory.
	for n: Control in [name_caption, _name, _name_hint]:
		body.add_child(n)
	var name_rule := HSeparator.new()
	name_rule.add_theme_constant_override("separation", 10)
	body.add_child(name_rule)
	body.add_child(_directory)
	_directory.notice.connect(func(message: String): _status.text = message)
	_directory.create_pressed.connect(func():
		if not _connect.disabled and _name_ok():
			_directory.submit(_host_map_id(), mini(int(_host_size.value), MatchSetup.max_size_on(_host_map_id()))))
	_directory.selected.connect(func(port: int, match_name: String, spectate: bool):
		if not _connect.disabled:
			_on_connect(spectate, match_name, port))
	# Host game: map and team size, then the button.
	var rule := HSeparator.new()
	rule.add_theme_constant_override("separation", 10)
	body.add_child(rule)
	body.add_child(_caption("New Match: Map And Team Size"))
	var host_row := HBoxContainer.new()
	host_row.add_theme_constant_override("separation", 8)
	body.add_child(host_row)
	_host_map = OptionButton.new()
	_host_map.custom_minimum_size = Vector2(0, 44)
	_host_map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_host_map.add_theme_font_size_override("font_size", DarkRelay.FS_SUB)
	_host_map.tooltip_text = "Map Of The Hosted Match (You Can Change It In The Lobby)"
	for id in MatchSetup.MAPS:
		_host_map.add_item(MatchSetup.map_title(id))
		_host_map.set_item_metadata(_host_map.item_count - 1, id)
	host_row.add_child(_host_map)
	# The Delta is three teams of up to three: picking it sets 3v3v3.
	_host_map.item_selected.connect(func(_i: int) -> void:
		if _host_map_id() == MatchSetup.MAP_DELTA:
			_host_size.value = MatchSetup.THREE_TEAM_SIZE)
	_host_size = SpinBox.new()
	_host_size.min_value = 1
	_host_size.max_value = SETUP.max_team_size()
	_host_size.value = clampi(SETUP.team_size, 1, SETUP.max_team_size())
	_host_size.suffix = "v" + str(int(_host_size.value))
	_host_size.value_changed.connect(func(v: float) -> void: _host_size.suffix = "v%d" % int(v))
	_host_size.tooltip_text = "Voyagers Per Team In The Hosted Match (You Can Change It In The Lobby)"
	_host_size.custom_minimum_size = Vector2(102, 44)
	host_row.add_child(_host_size)
	_select_host_map(MatchSetup.default_map(int(_host_size.value)))
	_direct_toggle = CheckButton.new()
	_direct_toggle.text = "Direct Connect / Host (LAN)"
	_direct_toggle.custom_minimum_size.y = DarkRelay.H_MD
	_direct_toggle.toggled.connect(_on_direct_toggled)
	body.add_child(_direct_toggle)
	_direct.add_theme_constant_override("separation", 8)
	_direct.hide()
	body.add_child(_direct)
	_direct.add_child(_caption("Server Address"))
	_address = LineEdit.new()
	_address.placeholder_text = "For Example 192.168.1.20 Or 100.101.102.103"
	_address.custom_minimum_size = Vector2(360, 40)
	_address.text_submitted.connect(func(_t: String) -> void: _on_connect())
	_direct.add_child(_address)
	_direct.add_child(_caption("Password (Only If The Server Has One)"))
	_password = LineEdit.new()
	_password.secret = true
	_password.placeholder_text = "Leave Empty For Open Servers"
	_password.custom_minimum_size = Vector2(360, 40)
	_password.text_submitted.connect(func(_t: String) -> void: _on_connect())
	_direct.add_child(_password)
	_direct.add_child(_caption("Port"))
	_port = SpinBox.new()
	_port.min_value = 1
	_port.max_value = 65535
	_port.value = DedicatedServer.DEFAULT_PORT
	_port.custom_minimum_size = Vector2(360, 40)
	_direct.add_child(_port)
	var join_row := HBoxContainer.new()
	join_row.add_theme_constant_override("separation", DarkRelay.SP_2)
	_direct.add_child(join_row)
	_connect = _button("Join", _on_connect)
	DarkRelay.make_primary(_connect)
	_spectate = _button("Spectate", _on_spectate)
	_spectate.tooltip_text = NewContent.tag_feature("Watch Matches On This Server Without A Seat: Free Camera, Follow Any Voyager, Every Team's View", "spectate")
	for action: Button in [_connect, _spectate]:
		action.custom_minimum_size.x = 0
		action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		join_row.add_child(action)
	_host = _button("Host Game On This Port", _on_host)
	_direct.add_child(_host)
	_host_record = CheckBox.new()
	_host_record.text = "Record Replays Of Hosted Games"
	_host_record.tooltip_text = NewContent.tag_feature("Save Every Match You Host To Your Replays Folder (Online > Replays)", "record_replays")
	_host_record.add_theme_font_size_override("font_size", DarkRelay.FS_BODY)
	_direct.add_child(_host_record)
	_address.text_changed.connect(_directory.set_host)
	var footer := HBoxContainer.new()
	_join_box.add_child(footer)
	for action in [_button("Replays", _show_replays), _button("Back", _leave_join)]:
		action.custom_minimum_size.x = 0
		action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		footer.add_child(action)
	_replay_box = VBoxContainer.new()
	_replay_box.add_theme_constant_override("separation", 10)
	_replay_box.visible = false
	col.add_child(_replay_box)
	_replay_box.add_child(_caption("Replays (Newest First)"))
	# Same dark panel and width as the match directory, so the list reads
	# over the background video and long lines wrap instead of widening the menu.
	var replay_panel := PanelContainer.new()
	replay_panel.add_theme_stylebox_override("panel", panel_style)
	_replay_box.add_child(replay_panel)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(PANEL_W, 260)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	replay_panel.add_child(scroll)
	_replay_list = VBoxContainer.new()
	_replay_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_replay_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_replay_list)
	if _is_beta_client() and BETA_SERVER != "":
		_fetch_button = _button("Get Replays From The DEV Server", _fetch_replays)
		_fetch_button.tooltip_text = NewContent.tag_feature("Download The Newest Matches Recorded On The Cloud DEV Server (%s) Into Your Replays Folder" % BETA_SERVER, "record_replays")
		_replay_box.add_child(_fetch_button)
	var replay_footer := HBoxContainer.new()
	_replay_box.add_child(replay_footer)
	_replay_delete_all = _button("Delete All", _ask_delete_all_replays)
	for action in [_replay_delete_all, _button("Open The Replays Folder", func() -> void:
			DirAccess.make_dir_recursive_absolute(REPLAY_DIR)
			OS.shell_open(ProjectSettings.globalize_path(REPLAY_DIR))),
			_button("Back", _show_join)]:
		action.custom_minimum_size.x = 0
		action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		replay_footer.add_child(action)

	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(420, 0)
	_status.add_theme_color_override("font_color", Color(1.0, 0.8, 0.6))
	_status.add_theme_color_override("font_outline_color", DarkRelay.VOID)
	_status.add_theme_constant_override("outline_size", 6)
	col.add_child(_status)


## Fits the Online panel to what it holds, up to the height the window
## allows. While it is open it only grows, so a match leaving the list never
## moves the Join buttons under the cursor.
func _fit_join_panel() -> void:
	if _join_scroll == null or _join_body == null:
		return
	var open := _join_scroll.custom_minimum_size.y if _join_box.visible else JOIN_MIN_H
	var wanted := maxf(open, _join_body.get_combined_minimum_size().y)
	_join_scroll.custom_minimum_size.y = minf(wanted, _join_list_height())


## The most the Online panel's list can take: as tall as the window allows
## (logo, footer and status take the rest), between JOIN_MIN_H and 620 pixels.
func _join_list_height() -> float:
	var room := get_viewport().get_visible_rect().size.y - JOIN_REST - _logo_height()
	return clampf(room, JOIN_MIN_H, 620.0)


## The logo's height for this window: full size when there is room, smaller in
## a short view (a small window or a large UI scale) so the buttons under it
## stay on screen.
func _logo_height() -> float:
	var room := get_viewport().get_visible_rect().size.y - JOIN_REST - JOIN_MIN_H
	return clampf(room, LOGO_MIN_HEIGHT, LOGO_HEIGHT)


## Sizes the logo for the window and redraws it from SVG at twice that size,
## so it stays sharp on big windows.
func _fit_logo() -> void:
	var height := roundf(_logo_height())
	if is_equal_approx(_title.custom_minimum_size.y, height):
		return
	var ratio := RelayLogo.logo_size()
	_title.custom_minimum_size = Vector2(height * ratio.x / ratio.y, height)
	_title.texture = RelayLogo.logo_texture(height * 2.0)


## A soft dark falloff from the left edge, behind the logo and the menu
## column, so the background video's Voyagers and lights never run through
## the logo or the button text. Fades out toward the middle of the screen.
func _menu_backing() -> ColorRect:
	var r := ColorRect.new()
	r.name = "MenuBacking"
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """shader_type canvas_item;
uniform vec4 tint : source_color = vec4(0.02, 0.03, 0.07, 1.0);
void fragment() {
	float band = 1.0 - smoothstep(0.30, 0.62, UV.x);
	COLOR = vec4(tint.rgb, 0.78 * band);
}"""
	r.material = mat
	return r


## Keeps the account chip off the logo in small windows.
func _fit_chip() -> void:
	var space := size.x - 2.0 * DarkRelay.SP_4 - (_title.global_position.x - global_position.x + _title.size.x)
	_chip.fit(space)
	_friends.fit(space)


## Keeps the logo's glint sweeping across its whole width.
func _on_title_resized() -> void:
	(_title.material as ShaderMaterial).set_shader_parameter("width", maxf(_title.size.x, 1.0))


## Scrolling moves the buttons through the fixed footer.
func _fit_corner_labels() -> void:
	var room := _column.size.y <= _menu_center.size.y
	_version.visible = room
	if _art is MenuScene3D:
		_art._caption.visible = room


## The small, static "Patch 0.16.4 · Protocol 24" line in the bottom-left
## corner, so a player can tell which build they're running (BuildInfo).
func _version_label() -> Label:
	var l := Label.new()
	l.name = "VersionLabel"
	l.text = BuildInfo.player_label()
	l.add_theme_font_size_override("font_size", DarkRelay.FS_BODY)
	l.add_theme_color_override("font_color", Color(0.72, 0.74, 0.8, 0.75))
	l.add_theme_color_override("font_outline_color", DarkRelay.VOID)
	l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 12)
	l.grow_vertical = Control.GROW_DIRECTION_BEGIN
	return l


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(400, 52)
	b.add_theme_font_size_override("font_size", 20)
	b.pressed.connect(cb)
	return b


## Gives a menu button its tooltip, with a NEW badge while the feature is in
## data/new_content.json's window (core/new_content.gd).
func _feature_tip(b: Control, tip: String, feature: String) -> Control:
	b.tooltip_text = NewContent.tag_feature(tip, feature)
	return b


## The Discord button: a small square with the Discord icon that opens the
## Official Relay Discord invite in the player's browser.
func _discord_button() -> Button:
	var b := Button.new()
	b.name = "DiscordButton"
	b.theme_type_variation = DarkRelay.ICON_BUTTON
	b.custom_minimum_size = Vector2(DISCORD_SIZE, DISCORD_SIZE)
	b.icon = discord_icon(DISCORD_ICON)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	b.add_theme_color_override("icon_normal_color", COL_DISCORD)
	b.add_theme_color_override("icon_hover_color", COL_DISCORD.lightened(0.3))
	b.add_theme_color_override("icon_pressed_color", COL_DISCORD.darkened(0.2))
	b.add_theme_color_override("icon_focus_color", COL_DISCORD)
	b.pressed.connect(open_discord)
	_feature_tip(b, "Join Our Discord: Opens The Official Relay Discord In Your Browser (News, Playtests And Feedback)", "discord")
	return b


## The Discord logo, white (the button tints it), rasterized at `px` pixels.
static func discord_icon(px: int) -> Texture2D:
	return svg_icon(DISCORD_SVG, px)


## The website button: a small square with the Relay logo, in the corner
## opposite the Discord button, that opens the game's website in the browser.
func _website_button() -> Button:
	var b := Button.new()
	b.name = "WebsiteButton"
	b.theme_type_variation = DarkRelay.ICON_BUTTON
	b.custom_minimum_size = Vector2(DISCORD_SIZE, DISCORD_SIZE)
	# The logo keeps its own colors; hover only brightens it.
	b.icon = RelayLogo.mark_texture(WEBSITE_ICON)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	b.add_theme_color_override("icon_normal_color", Color.WHITE)
	b.add_theme_color_override("icon_focus_color", Color.WHITE)
	b.add_theme_color_override("icon_hover_color", Color(1.25, 1.25, 1.25))
	b.add_theme_color_override("icon_pressed_color", Color(0.8, 0.8, 0.8))
	b.pressed.connect(open_website)
	_feature_tip(b, "Visit Our Website: Opens RelayMOBA.com In Your Browser", "website")
	return b


func open_website() -> void:
	OS.shell_open(WEBSITE_URL)


## A white 24x24 SVG icon (the button tints it), rasterized at `px` pixels.
static func svg_icon(svg: String, px: int) -> Texture2D:
	var img := Image.new()
	if img.load_svg_from_string(svg, px / 24.0) != OK:
		return null
	return ImageTexture.create_from_image(img)


func open_discord() -> void:
	OS.shell_open(DISCORD_INVITE)


## The "Play Vs Bots" button, centered like the others. Clicking it opens
## the map dropdown under it; picking a map opens champion select.
const SINGLE_MAPS := [MatchSetup.MAP_PRIME, MatchSetup.MAP_DELTA, MatchSetup.MAP_SPIRE]
const SINGLE_MAP_MODES := {MatchSetup.MAP_PRIME: "5v5", MatchSetup.MAP_DELTA: "3v3v3", MatchSetup.MAP_SPIRE: "1v1 To 5v5"}


const MAP_CARD_H := 88


func _single_player_button() -> Button:
	var b := _button("Play Vs Bots", _show_single_maps)
	b.tooltip_text = "Play Offline Against Bots: Click, Then Pick A Map"
	_single_button = b
	# The map pick: one menu button per map, with its mode under the name.
	_single_map.name = "SinglePlayerMaps"
	_single_map.add_theme_constant_override("separation", 12)
	_single_map.hide()
	for id: String in SINGLE_MAPS:
		_single_map.add_child(_map_card(id))
	_single_map.add_child(_button("Back", func() -> void: _show_list()))
	return b


## One map to play: its name and mode on the left, a line drawing of its
## lanes and bases (MapGlyph) on the right.
func _map_card(id: String) -> Button:
	var m := _button("", _on_single_map_picked.bind(id))
	m.name = "Map_" + id
	m.custom_minimum_size.y = MAP_CARD_H
	m.tooltip_text = "Play %s (%s) Against Bots" % [MatchSetup.map_title(id), SINGLE_MAP_MODES[id]]
	var pad := MarginContainer.new()
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	pad.add_theme_constant_override("margin_left", DarkRelay.SP_5)
	pad.add_theme_constant_override("margin_right", DarkRelay.SP_2)
	pad.add_theme_constant_override("margin_top", DarkRelay.SP_1)
	pad.add_theme_constant_override("margin_bottom", DarkRelay.SP_1)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(pad)
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(line)
	var lines := VBoxContainer.new()
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lines.add_theme_constant_override("separation", 0)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(lines)
	var title := DarkRelay.title_label(MatchSetup.map_title(id), DarkRelay.FS_TITLE)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_child(title)
	var mode := DarkRelay.label(SINGLE_MAP_MODES[id], DarkRelay.FS_BODY, DarkRelay.TEXT_2)
	mode.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_child(mode)
	var picture := MapGlyph.new(id)
	picture.name = "MapGlyph"
	picture.custom_minimum_size.x = 190
	line.add_child(picture)
	return m


## Swaps the Play list for the three map buttons, the last map picked focused.
func _show_single_maps() -> void:
	_main_box.hide()
	_play_box.hide()
	_single_map.show()
	var focus := _single_map.get_node_or_null("Map_" + _single_choice) as Button
	(focus if focus != null else _single_map.get_child(0) as Button).grab_focus()


func _on_single_map_picked(id: String) -> void:
	_single_choice = id
	_on_single_player()


func _select_single_map(id: String) -> void:
	if id in [MatchSetup.MAP_PRIME, MatchSetup.MAP_DELTA, MatchSetup.MAP_SPIRE]:
		_single_choice = id


func _select_single_mode(mode: int) -> void:
	_select_single_map(MatchSetup.MAP_DELTA if mode == MatchSetup.Mode.THREE_TEAMS else MatchSetup.MAP_PRIME)


func _caption(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", Color(0.72, 0.74, 0.8))
	l.add_theme_color_override("font_outline_color", DarkRelay.VOID)
	l.add_theme_constant_override("outline_size", 6)
	return l


func _settings_tip() -> void:
	_key_version = Keybinds.version
	_settings_button.tooltip_text = "Video, Audio, Gameplay And Controls (Shortcut: %s)" % Keybinds.labels("audio_settings")


func _process(delta: float) -> void:
	if _key_version != Keybinds.version:
		_settings_tip()
	if _host_wait_left >= 0.0:
		_host_wait_left -= delta
	if _connect_left >= 0.0:
		_connect_left -= delta
		if _connect_left < 0.0 and _hosted_server_starting():
			_retry_hosted()
		elif _connect_left < 0.0:
			_fail("Couldn't Reach The Online Server. Try Again In A Moment." if _draft_join != "" else "Couldn't Reach %s. Check The Address And Port. The Server May Be On A Newer Version. Update Your Client With The Launcher." % _connect_target)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("main_menu"):
		get_viewport().set_input_as_handled()
		if _replay_box.visible:
			_show_join()
		elif _join_box.visible:
			_leave_join()
		elif _single_map.visible:
			_show_list()
		elif _play_box.visible:
			_show_main()


## Opens champion select on the map picked in the Play Vs Bots dropdown.
func _on_single_player() -> void:
	_save_config(_address.text.strip_edges(), int(_port.value))
	_open_offline(_single_choice)


## Opens champion select for map `id` (a MatchSetup.MAP_* id). Relay Prime
## opens at 5v5; The Spire at your last Spire size (3v3 the first time, or
## after a 5v5 on Relay Prime); the size buttons on champion select still
## change it.
func _open_offline(id: String) -> void:
	Game.picked_spire_lineup = []
	# Bot seats filled by the Draft Tool's Play This Draft go back to Auto.
	if Game.has_meta(DraftTool.DRAFT_BOTS_META):
		Game.remove_meta(DraftTool.DRAFT_BOTS_META)
		Game.picked_bot_champions = [[], [], []]
	var setup: MatchSetup = SETUP
	setup.mode = MatchSetup.Mode.THREE_TEAMS if id == MatchSetup.MAP_DELTA else MatchSetup.Mode.CLASSIC
	if id == MatchSetup.MAP_PRIME:
		Game.picked_team_size = mini(MatchSetup.THREE_LANE_SIZE, setup.max_team_size())
	elif id == MatchSetup.MAP_SPIRE:
		var small := Game.picked_team_size
		if small < 1 or (small >= MatchSetup.THREE_LANE_SIZE and Game.picked_map != MatchSetup.MAP_SPIRE):
			small = 3
		Game.picked_team_size = mini(small, setup.max_team_size())
	Game.picked_map = id if id != MatchSetup.MAP_DELTA else ""
	Game.picked_champion = null
	if id == MatchSetup.MAP_PRIME:
		FirstMatches.begin()
	MatchLoading.change(self, OFFLINE_SCENE, "Voyager Select", show_load_error)


## Opens the Practice Range (practice.tscn, core/practice_range.gd) with the
## Voyager you practiced last (the first one the first time).
func open_practice_range() -> void:
	_save_config(_address.text.strip_edges(), int(_port.value))
	Game.picked_champion = PracticeRange.last_pick
	MatchLoading.change(self, PRACTICE_SCENE, "Practice Range", show_load_error)


## Play > Tutorial: the Choose A Lesson window (ui/lesson_picker.gd).
func open_tutorial() -> void:
	if has_node("LessonPicker"):
		return
	var picker := LessonPicker.new()
	picker.started.connect(func(scene: String, caption: String, voyager: ChampionData) -> void:
		Game.picked_champion = voyager
		MatchLoading.change(self, scene, caption, show_load_error))
	add_child(picker)


func _exit_tree() -> void:
	for n: Node in [_start_here, _played_before]:
		if n != null and n.get_parent() == null:
			n.queue_free()
	if Display.menu_background_changed.is_connected(_on_menu_background_changed):
		Display.menu_background_changed.disconnect(_on_menu_background_changed)


## Lays out the Play list. While a new player is on the first matches plan,
## Start Here is on top and the smaller choices share rows.
func _fill_play_box() -> void:
	var n := FirstMatches.stage()
	for b: Control in [_start_here, _practice_button, _tutorial_button, _play_back, _played_before]:
		if b.get_parent() != null:
			b.get_parent().remove_child(b)
	for c in _play_box.get_children():
		if c is HBoxContainer:
			_play_box.remove_child(c)
			c.queue_free()
	for b: Button in [_practice_button, _tutorial_button, _play_back]:
		b.custom_minimum_size = Vector2(400, 52) if n == 0 else Vector2(0, 44 if b == _play_back else 52)
		b.add_theme_font_size_override("font_size", 20 if n == 0 else 17)
	if n == 0:
		for b: Button in [_practice_button, _tutorial_button, _play_back]:
			_play_box.add_child(b)
		return
	_start_here.show_match(n, n == 1 and not PlayerProfile.lesson_done("basics"))
	_play_box.add_child(_start_here)
	_play_box.move_child(_start_here, 0)
	for pair: Array in [[_practice_button, _tutorial_button], [_play_back, _played_before]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", DarkRelay.SP_3)
		for b: Control in pair:
			# An empty half keeps both sides as wide; the link sits in its middle.
			var half: Container = CenterContainer.new() if b == _played_before else MarginContainer.new()
			half.custom_minimum_size.x = 194
			half.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			half.mouse_filter = Control.MOUSE_FILTER_IGNORE
			half.add_child(b)
			row.add_child(half)
		_play_box.add_child(row)


## Start Here: The Basics first if it isn't finished, then the plan's next match.
func _go_start_here() -> void:
	if FirstMatches.stage() == 1 and not PlayerProfile.lesson_done("basics"):
		var last := PlayerProfile.lesson_voyager()
		Game.picked_champion = load("res://data/%s.tres" % (last if last in Tutorial.VOYAGERS else Tutorial.VOYAGERS[0]))
		MatchLoading.change(self, LessonPicker.LESSONS[0].scene, LessonPicker.LESSONS[0].title, show_load_error)
	else:
		_open_offline(MatchSetup.MAP_PRIME)


## The menu's background for Settings > Video > Menu Background.
func _make_background() -> Control:
	if Display.menu_background == Display.MENU_BG_CLIPS:
		var clips := MenuKeyArt.new()
		clips.name = "KeyArt"
		return clips
	var scene := MenuScene3D.new()
	scene.name = "MenuScene"
	return scene


## Swaps the background live when the setting changes (Settings opens over the menu).
func _on_menu_background_changed(_choice: int) -> void:
	if _art == null or not is_instance_valid(_art):
		return
	var at := _art.get_index()
	var visible_now := _art.visible
	remove_child(_art)
	_art.queue_free()
	_art = _make_background()
	_art.set("column", _column)
	_art.visible = visible_now
	add_child(_art)
	move_child(_art, at)
	_fit_corner_labels()


## Adds an opaque full-window screen (Patch Notes, Items) over the menu and
## stops drawing the background behind it until it closes.
func _cover_with(screen: Control) -> void:
	add_child(screen)
	_art.visible = false
	screen.tree_exited.connect(_uncover)


## Shows the background again once nothing opaque covers it.
func _uncover() -> void:
	if not is_inside_tree() or not is_instance_valid(_art):
		return
	if _collection != null and _collection.visible or _shop != null and _shop.visible:
		return
	for c in get_children():
		if (c is PatchNotesScreen or c is ItemsScreen or c is ProfileScreen or c is MatchHistoryScreen or c is QueueScreen) and not c.is_queued_for_deletion():
			return
	_art.visible = true
	_chip.show_state(AccountProgress.current())


## The account's settings arrived (core/settings_sync.gd): the lessons may
## have been finished on another computer.
func _mark_tutorial() -> void:
	_tutorial_button.text = "Tutorial ✓" if PlayerProfile.tutorial_done() else "Tutorial"
	_fill_play_box()


## Opens the Collection (ui/collection_screen.gd) over the menu at `tab`
## (CollectionScreen.TABS). It stays built while hidden.
func open_collection(tab := CollectionScreen.VOYAGERS) -> void:
	# A friend's draft invite can come while the Shop is open.
	if _shop != null and _shop.visible:
		_shop.close()
	if _collection == null:
		_collection = CollectionScreen.new()
		_collection.name = "Collection"
		_collection.closed.connect(_on_collection_closed)
		_collection.profile_pressed.connect(open_profile)
		_collection.history_pressed.connect(open_match_history)
		add_child(_collection)
	_menu_center.visible = false
	# The Collection is opaque: stop drawing the 3D scene behind it.
	_art.visible = false
	_collection.open(tab)


## Opens the cosmetics Shop (ui/shop_screen.gd) over the menu. It stays built
## while hidden.
func open_shop(tab := ShopScreen.FEATURED) -> void:
	if _collection != null and _collection.visible:
		_collection.close()
	if _shop == null:
		_shop = ShopScreen.new()
		_shop.name = "Shop"
		_shop.closed.connect(_on_shop_closed)
		_shop.collection_pressed.connect(open_collection)
		add_child(_shop)
	_menu_center.visible = false
	_art.visible = false
	_shop.open(tab)


func _on_shop_closed() -> void:
	_on_collection_closed()
	if _main_box.visible:
		_shop_button.grab_focus()


func _close_covering_screens() -> void:
	for c in get_children():
		if c is ItemsScreen or c is ProfileScreen or c is MatchHistoryScreen or c is QueueScreen or c is DraftTool or c is PatchNotesScreen or c is LessonPicker:
			c.queue_free()


## Opens the captain draft with this code (a friend's invite, core/social.gd, or
## back from its match). `why` shows on it.
func open_captain_draft(code: String, why := "") -> void:
	_close_covering_screens()
	open_collection(CollectionScreen.DRAFT)
	(_collection.page(CollectionScreen.DRAFT) as DraftTool).join_captain_draft(code, why)


## Goes to the online server with the open captain draft: loads its last game
## into the lobby, or joins the lobby or match that already has it. `bots` is
## Watch Bots Play It, `playing` a match that has started.
func play_captain_draft(screen: CaptainDraftScreen, bots: bool, playing: bool) -> void:
	if _net == null:
		screen.not_connected("Couldn't Reach The Online Server. Try Again In A Moment.")
		return
	var server := draft_server if draft_server != "" else "%s:%d" % [BETA_SERVER, BETA_SERVER_PORT] if _is_beta_client() else "%s:%d" % [LIVE_SERVER, LIVE_SERVER_PORT]
	_cancel_connect()
	_net.match_name = ""
	_net.join_password = ""
	# Watching first: a match that isn't ours must not hand us a bot's seat.
	_net.want_spectate = bots or not playing
	_connect_to(server.get_slice(":", 0), int(server.get_slice(":", 1)))
	if _connect_left < 0.0:
		screen.not_connected(_status.text)
		return
	_draft_screen = screen
	_draft_join = screen.drafts.code
	if not playing and screen.drafts.me() >= 0:
		_net.want_draft = {"code": _draft_join, "play": not bots}


## False when we connected for a captain draft that the player left meanwhile.
func _still_wanted() -> bool:
	if _draft_join == "":
		return true
	if not is_instance_valid(_draft_screen) or _draft_screen.is_queued_for_deletion():
		_cancel_connect()
		return false
	draft_code = _draft_join
	return true


## Opens the Profile screen (ui/profile_screen.gd) over the menu.
func open_profile() -> void:
	_open_from_collection(ProfileScreen.new())


## Opens Match History (ui/match_history_screen.gd) over the menu.
func open_match_history() -> void:
	_open_from_collection(MatchHistoryScreen.new())


func _open_from_collection(screen: AccountPage) -> void:
	if _collection != null and _collection.visible:
		# Hidden, so its pages don't take the screen's keys. Back returns to it.
		_collection.hide()
		screen.connect("closed", func() -> void:
			_collection.show()
			_collection.refresh())
	_cover_with(screen)


## Opens the Ranked screen (ui/ranked_screen.gd) over the menu.
func open_ranked() -> void:
	_cover_with(RankedScreen.new())


## Opens the Unranked screen (ui/unranked_screen.gd) over the menu.
func open_unranked() -> void:
	_cover_with(UnrankedScreen.new())


func _show_ranked() -> void:
	var client := RankedClient.instance(get_tree())
	_ranked_button.visible = client.available()
	_unranked_button.visible = client.available(RankedMatch.UNRANKED)
	# With a queue next to it, "Online" is the place for your own matches.
	_online_button.text = "Custom Match" if _unranked_button.visible else "Online"


## Connects to our match from a queue ("host:port"), closing whatever covers the
## menu. Returns false while the menu is still setting up.
func join_ranked(address: String, match_id: String) -> bool:
	var split := address.rfind(":")
	if _net == null or split < 1:
		return _net != null
	MatchLoading.cancel(self)
	_cancel_connect()
	_close_covering_screens()
	close_collection()
	if _shop != null:
		_shop.close()
	_show_join()
	_net.match_name = ""
	_net.want_spectate = false
	_net.join_password = ""
	_connect_to(address.left(split), int(address.substr(split + 1)), match_id)
	return true


func _refresh_chip() -> void:
	_chip.show_state(AccountProgress.current())
	if await AccountProgress.refresh(self) and is_inside_tree():
		_chip.show_state(AccountProgress.current())


## Closes the Collection, which shows the menu buttons again.
func close_collection() -> void:
	if _collection != null:
		_collection.close()


func _on_collection_closed() -> void:
	_art.visible = true
	_menu_center.visible = true
	_chip.show_state(AccountProgress.current())
	if _main_box.visible:
		_collection_button.grab_focus()


## The Patch notes screen (ui/patch_notes_screen.gd) over the menu: every
## change, newest first. Back or Esc closes it.
func open_patch_notes() -> void:
	if get_node_or_null("PatchNotes") == null:
		var screen := PatchNotesScreen.new()
		screen.name = "PatchNotes"
		_cover_with(screen)


## The Feedback / Report bug form (ui/feedback_form.gd), on top of the menu.
func _open_feedback() -> void:
	if get_node_or_null("FeedbackForm") == null:
		var form := FeedbackForm.new()
		form.name = "FeedbackForm"
		add_child(form)


func _show_list() -> void:
	_main_box.hide()
	_single_map.hide()
	_play_box.show()
	_fill_play_box()
	if _start_here.is_visible_in_tree():
		_start_here.go.grab_focus()
	else:
		_play_box.get_child(0).grab_focus()


func _leave_join() -> void:
	MatchLoading.cancel(self)
	_cancel_connect()
	_join_box.hide()
	_status.text = ""
	_show_list()
	_online_button.grab_focus()


func _show_main() -> void:
	MatchLoading.cancel(self)
	_play_box.hide()
	_single_map.hide()
	_main_box.show()
	_play_button.grab_focus()


const REPLAY_DIR := "user://replays"


func _show_replays() -> void:
	_join_box.visible = false
	_replay_box.visible = true
	for c in _replay_list.get_children():
		c.queue_free()
	var files := ReplayRecorder.list(REPLAY_DIR)
	_replay_delete_all.visible = not files.is_empty()
	if files.is_empty():
		var empty := _caption("No Replays Yet. Tick \"Record Replays Of Hosted Games\" Before Hosting, Get Them From The DEV Server, Or Copy .rrep Files Into The Replays Folder.")
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.custom_minimum_size.x = 420
		empty.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty.add_theme_font_size_override("font_size", DarkRelay.FS_BODY)
		_replay_list.add_child(empty)
	for f in files.slice(0, 40):
		var b := Button.new()
		b.text = "%s   (%.1f MB)" % [str(f.name).trim_prefix("replay_").get_basename(), f.bytes / 1048576.0]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = 40
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var path: String = f.path
		b.pressed.connect(func() -> void:
			var why := ReplayPlayer.play(get_tree(), path)
			if why != "":
				_status.text = why)
		var row := HBoxContainer.new()
		row.add_child(b)
		var delete := Button.new()
		delete.text = "Delete"
		delete.custom_minimum_size = Vector2(90, 40)
		delete.pressed.connect(_ask_delete_replays.bind([f], "Delete This Replay?\n%s\nIt Goes To Your Recycle Bin." % b.text))
		row.add_child(delete)
		_replay_list.add_child(row)


## Every replay on this computer, those past the end of the list too.
func _ask_delete_all_replays() -> void:
	var files := ReplayRecorder.list(REPLAY_DIR)
	if files.size() == 1:
		_ask_delete_replays(files, "Delete The Only Replay On This Computer?\nIt Goes To Your Recycle Bin.")
	elif not files.is_empty():
		_ask_delete_replays(files, "Delete All %d Replays On This Computer?\nThey Take Up %s And Go To Your Recycle Bin." % [
			files.size(), DeleteReplaysPrompt.size_text(files)])


func _ask_delete_replays(files: Array, question: String) -> void:
	if get_node_or_null("DeletePrompt") != null:
		return
	var prompt := DeleteReplaysPrompt.new(files, question)
	prompt.name = "DeletePrompt"
	prompt.finished.connect(func(count: int, failed: int) -> void:
		_status.text = "%d Replay%s Couldn't Be Deleted. Close Any Other Program That Has %s Open And Try Again." % [
			failed, "" if failed == 1 else "s", "It" if failed == 1 else "Them"] if failed > 0 \
			else "Replay Deleted." if count == 1 else "%d Replays Deleted." % count
		if _replay_box.visible:
			_show_replays())
	add_child(prompt)


## Downloads the BETA server's newest replays (it serves them with
## --replay-share on its game port number, over TCP), then lists them.
func _fetch_replays() -> void:
	if _fetch_button != null:
		_fetch_button.disabled = true
	var fetch := ReplayFetch.new()
	add_child(fetch)
	fetch.progress.connect(func(text: String) -> void: _status.text = text)
	fetch.finished.connect(func(count: int, error: String) -> void:
		if _fetch_button != null:
			_fetch_button.disabled = false
		if error != "":
			_status.text = error + (" Got %d First." % count if count > 0 else "")
		elif count == 0:
			_status.text = "You Already Have The DEV Server's Newest Replays."
		else:
			_status.text = "Got %d New Replay%s." % [count, "" if count == 1 else "s"]
		if _replay_box.visible:
			_show_replays())
	fetch.start(BETA_SERVER, BETA_SERVER_PORT, REPLAY_DIR)


func _show_join() -> void:
	_single_map.hide()
	_play_box.hide()
	_main_box.visible = false
	_replay_box.visible = false
	# The last visit's match list doesn't count: the new one is on its way.
	_directory.panel.hide()
	_fit_join_panel()
	_join_box.visible = true
	_refresh_directory_host()
	_connect.disabled = false
	_spectate.disabled = false
	_host.disabled = false
	_name.grab_focus.call_deferred()


func _on_direct_toggled(open: bool) -> void:
	_direct.visible = open
	if open and is_inside_tree() and not get_tree().process_frame.is_connected(_scroll_to_direct):
		get_tree().process_frame.connect(_scroll_to_direct, CONNECT_ONE_SHOT)
	_refresh_directory_host()
	_save_config(_address.text, int(_port.value))


func _scroll_to_direct() -> void:
	if is_inside_tree() and not is_queued_for_deletion() and _direct.is_visible_in_tree():
		_join_scroll.scroll_vertical = int(_direct_toggle.position.y)


func _refresh_directory_host() -> void:
	var default_host := BETA_SERVER if _is_beta_client() else LIVE_SERVER
	_directory.set_host(_address.text if _direct.visible else default_host)


# ------------------------------------------------------------ joining

## Checks the name as it's typed; a valid one is saved straight away.
func _on_name_changed(text: String) -> void:
	var why := PlayerProfile.problem(text)
	_name_hint.text = why
	_name_hint.visible = why != ""
	if why == "":
		PlayerProfile.save_name(text)


## Saves a valid name; otherwise says what's wrong and returns false.
func _name_ok() -> bool:
	var why := PlayerProfile.problem(_name.text)
	if why != "":
		_status.text = "Pick A Name First. " + why
		_name.grab_focus()
		return false
	if not AccountSession.signed_in():
		PlayerProfile.save_name(_name.text)
	return true


func _on_connect(spectate := false, match_name := "", directory_port := 0) -> void:
	if not _name_ok():
		return
	_net.match_name = match_name
	_net.want_spectate = spectate
	var address := _directory.host if directory_port > 0 else _address.text.strip_edges()
	_net.join_password = _password.text if directory_port == 0 or _direct.visible else ""
	if address == "":
		_status.text = "Enter The Server's Address."
		return
	var port := directory_port if directory_port > 0 else int(_port.value)
	_save_config(_address.text, int(_port.value))
	_connect_to(address, port)


## Joins the lobby of the friend picked in the friends list or a pop-up, if
## there is one (core/social.gd). The server fields keep what they had.
func join_friend() -> void:
	if _net == null:
		return
	var target: String = Social.take_join_target()
	if target == "":
		return
	_cancel_connect()
	_show_join()
	_net.match_name = ""
	_net.join_password = ""
	var split := target.rfind(":")
	_net.want_spectate = false
	_connect_to(target.left(split).trim_prefix("[").trim_suffix("]"), int(target.substr(split + 1)))


## True while a full-window screen (Voyagers, Profile, Items) covers the menu.
func is_covered() -> bool:
	return not _art.visible


func _connect_to(address: String, port: int, match_id := "") -> void:
	var spectate := _net.want_spectate
	_draft_screen = null
	_draft_join = ""
	var err := _net.start_client(address, port)
	if err == OK:
		_net.expected_match = match_id
	if err != OK:
		_status.text = "Couldn't Start Connecting (Error %d)." % err
		return
	_connect.disabled = true
	_spectate.disabled = true
	_host.disabled = true
	_connect_target = "%s:%d" % [address, port]
	_status.text = ("Connecting To %s To Spectate..." if spectate else "Connecting To %s...") % _connect_target
	_connect_left = CONNECT_TIMEOUT


func _on_spectate() -> void:
	_on_connect(true)


func _select_host_map(id: String) -> void:
	for i in _host_map.item_count:
		if _host_map.get_item_metadata(i) == id:
			_host_map.select(i)


func _host_map_id() -> String:
	return str(_host_map.get_item_metadata(maxi(_host_map.selected, 0)))


func _on_host() -> void:
	if not _name_ok():
		return
	var port := int(_port.value)
	var size := mini(int(_host_size.value), MatchSetup.max_size_on(_host_map_id()))
	var server_pid := _net.host_local_server(port, size, _host_map_id(), _host_record.button_pressed)
	if server_pid == 0:
		_status.text = "Couldn't Start A Server."
		return
	_address.text = "127.0.0.1"
	_save_config("127.0.0.1", port)
	# The server takes a moment to open its port; ENet keeps retrying meanwhile,
	# and on a slow computer we reconnect until HOST_START_TIMEOUT runs out.
	await get_tree().create_timer(1.0).timeout
	if _net.hosted_pid != server_pid:
		return
	_host_wait_left = HOST_START_TIMEOUT
	_on_connect()
	_status.text = "Hosting On Port %d. Friends Join Your Address (LAN Or Tailscale) And Port %d.\nConnecting..." % [port, port]


## True while our own hosted server is still booting and worth waiting for.
func _hosted_server_starting() -> bool:
	return _host_wait_left > 0.0 and _net.hosted_pid > 0 and OS.is_process_running(_net.hosted_pid)


## Drops the attempt that timed out and connects to our hosted server again.
func _retry_hosted() -> void:
	_net.leave()
	_on_connect()
	_status.text = "Waiting For Your Server To Start..."


func _on_connected() -> void:
	# ENet can connect even when the peers cannot decode the lobby handshake.
	_connect_left = CONNECT_TIMEOUT
	_host_wait_left = -1.0
	_status.text = "Connected. Waiting For The Server..."


## The server seated us. Mid-match, `_welcome` follows straight away and
## opens the match; otherwise the lobby and draft open.
func _on_lobby(info: Dictionary) -> void:
	if _net != null and _net.replaying or not _still_wanted():
		return
	_connect_left = -1.0
	_host_wait_left = -1.0
	var ph: String = info.get("phase", "")
	# Mid-match, and for spectators on the results screen, _welcome follows.
	if ph == DedicatedServer.PHASE_MATCH or (ph == DedicatedServer.PHASE_RESULTS and info.get("spectator", false)):
		_status.text = "Joining The Match In Progress..."
		return
	MatchLoading.change(self, LOBBY_SCENE, "Match Lobby", _fail)


func _on_welcomed(_champ_id: int, _team: int) -> void:
	if _net != null and _net.replaying or not _still_wanted():
		return
	_connect_left = -1.0
	MatchLoading.change(self, ONLINE_SCENE, "Joining Match", _fail)


func _on_rejected(reason: String) -> void:
	if reason == DedicatedServer.MATCH_GONE:
		RankedClient.instance(get_tree()).match_gone(_net.expected_match)
	_fail(reason if _draft_join != "" else "The Server Said: " + reason)


func _on_disconnected() -> void:
	MatchLoading.cancel(self)
	if _draft_join != "":
		_fail("The Online Server Closed The Connection. Try Again In A Moment.")
	elif _join_box.visible and _connect_left >= 0.0 and _hosted_server_starting():
		_retry_hosted()
	elif _join_box.visible and _connect_left >= 0.0:
		_fail("Connection Closed Before Joining. The Server May Be On A Newer Version. Update Your Client With The Launcher.")
	elif _join_box.visible:
		_fail("Disconnected From The Server.")


func show_load_error(message: String) -> void:
	_status.text = message


func _fail(message: String) -> void:
	MatchLoading.cancel(self)
	var screen := _draft_screen if _draft_join != "" else null
	var for_draft := _draft_join != ""
	_cancel_connect()
	if for_draft:
		if is_instance_valid(screen):
			screen.not_connected(message)
		return
	_show_join()
	_status.text = message


func _cancel_connect() -> void:
	MatchLoading.cancel(self)
	_connect_left = -1.0
	_host_wait_left = -1.0
	_draft_screen = null
	if _draft_join != "":
		draft_code = ""
	_draft_join = ""
	if _net != null:
		_net.leave()
		_net.stop_local_server()


func _load_config() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG_PATH) == OK:
		_direct.visible = bool(cfg.get_value("join", "direct_open", false))
		_direct_toggle.set_pressed_no_signal(_direct.visible)
		_address.text = cfg.get_value("join", "address", "")
		_port.value = cfg.get_value("join", "port", DedicatedServer.DEFAULT_PORT)
		_host_size.value = clampi(int(cfg.get_value("host", "team_size", _host_size.value)), 1, int(_host_size.max_value))
		_select_host_map(MatchSetup.checked_map(str(cfg.get_value("host", "map", "")), int(_host_size.value)))
		_host_record.button_pressed = bool(cfg.get_value("host", "record", false))
		if cfg.has_section_key("single_player", "map"):
			_select_single_map(str(cfg.get_value("single_player", "map")))
		else:
			_select_single_mode(int(cfg.get_value("single_player", "mode", MatchSetup.Mode.CLASSIC)))
	# BETA client: start on the cloud BETA server. A saved address from before
	# that server existed (or before it moved) gives way once; after that the
	# player's own choice is kept, like any other address.
	if _is_beta_client() and BETA_SERVER != "" and str(cfg.get_value("join", "beta_server_seen", "")) != BETA_SERVER:
		_address.text = BETA_SERVER
		_port.value = BETA_SERVER_PORT
	# Main client, nothing saved yet or saved before the LIVE server moved:
	# start on the LIVE server.
	if not _is_beta_client() and starts_on_live(_address.text):
		_address.text = LIVE_SERVER
		_port.value = LIVE_SERVER_PORT
	if _address.text == "":
		_address.text = "127.0.0.1"


## True if the main client's saved address `saved` gives way to LIVE_SERVER.
static func starts_on_live(saved: String) -> bool:
	return saved == "" or saved in OLD_LIVE_SERVERS


## True in the DEV client (exported with a DEV preset; see BuildChannel).
func _is_beta_client() -> bool:
	return BuildChannel.is_dev()


func _save_config(address: String, port: int) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("join", "direct_open", _direct.visible)
	cfg.set_value("join", "address", address)
	cfg.set_value("join", "port", port)
	if _is_beta_client():
		cfg.set_value("join", "beta_server_seen", BETA_SERVER)
	cfg.set_value("host", "team_size", int(_host_size.value))
	cfg.set_value("host", "map", _host_map_id())
	cfg.set_value("host", "record", _host_record.button_pressed)
	cfg.set_value("single_player", "map", _single_choice)
	cfg.save(CONFIG_PATH)
