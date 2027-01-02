class_name MainMenu
extends Control
## The bar on top (ui/menu_top_bar.gd) opens everything: Shop, Collection, Play,
## Patch Notes, Settings, Feedback and Quit, and stays there on every screen.
## The logo and Esc go back to the front, which shows your most played Voyager
## with its name plate, the newest patch notes and your season and missions
## (ui/menu_home.gd). BuildInfo appears in the lower left.
##
## Play has its list on the left and what the picked entry needs on the right:
## the three maps for Play Vs Bots (the choice is remembered in
## user://client.cfg) and the match directory for Online, with direct
## connections and hosting below it. The lobby and draft lead to the
## online match (net/client.tscn). Joining a match
## already in progress skips the lobby: the server hands us a bot's champion.
## Host game starts a dedicated server in the background (a headless copy of
## this game) on the map and team size picked beside it, and joins it;
## friends join the host's address. In the lobby the host can change both
## for the next match. Going back to the menu or quitting stops it. The last
## address, port, host map and team size are remembered in user://client.cfg.
## Your name (PlayerProfile) sits at the top of the Online panel: it
## floats over your champion in matches and names you in the lobby. It's
## checked as you type and saved when valid.
##
## Behind it all, a live 3D ship (ui/menu_scene_3d.gd) with a room for the
## front, Play, the Collection and the Shop. Opening a screen flies the camera
## to its room, and the screen comes in as it gets there (_sync). Settings
## > Video > Menu Camera Movement turns the flights off, and Menu Background can
## swap the ship for looping teamfight clips
## (ui/menu_key_art.gd); screens then fade in where they are. Over either sits the moving space layer
## (ui/menu_space_fx.gd: drifting stars, nebula
## haze, pulsing relay beacons). On the first menu of a launch the logo fades
## in while a relay ring sweeps out from behind it. None of it moves a button
## or a label: the motion is all in shaders, opacity and the 3D camera.
##
## Started with `-- --server` (for example `MOBA.exe --headless -- --server
## --port=7777`), it skips the menu and runs a dedicated server instead.

## The Official Relay Discord invite (the Discord button).
const DISCORD_INVITE := "https://discord.gg/hCCgKKyq9p"
const COL_DISCORD := Color("8EA1FF")
## The game's website (the globe button).
const WEBSITE_URL := "https://relaymoba.com"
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
## Seconds a screen takes to come in, and the menu under it to go.
const COME_IN := 0.22
const GO_OUT := 0.12
## The most played Voyager of the last account seen, so the right one stands
## there before the account service has answered.
const FAVORITE_PATH := "user://menu.cfg"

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
## The front of the menu, and the Play screen.
var _main_box := MenuHome.new()
var _play_page := Control.new()
var _bar := MenuTopBar.new()
var _play_box := VBoxContainer.new()
var _play_button: Button
var _tutorial_button: Button
var _practice_button: Button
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
var _replay_scroll := ScrollContainer.new()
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
## Everything between the bar and the bottom of the window that isn't a page:
## the front and Play. Shrinks as one in windows under 1280x720.
var _menu_center := Control.new()
## The Play screen's right side.
var _side := VBoxContainer.new()
## Holdout's maps, wider than the other parts (ui/holdout_maps.gd).
var _holdout := HoldoutMaps.new()
var _holdout_button: Button
## Leaves the connection that is being made.
var _cancel: Button
var _status_panel := PanelContainer.new()
## Darkens the ship behind the Play screen's lists.
var _backing: ColorRect
## Keeps clicks off a screen that is still on its way.
var _blocker := Control.new()
## Which of the two shows under the pages: MenuTopBar.HOME or PLAY.
var _front := MenuTopBar.HOME
## What _sync last brought in: a page, _main_box or _play_page.
var _shown: Control = null
## Waiting for the camera to get near its room.
var _coming: Control = null
var _fades := {}
var _favorite := ""
var _favorite_matches := 0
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


## Width of the Online and Replays panels' lists, and the shortest Online list.
const PANEL_W := 520.0
## Width of the Play list.
const PLAY_W := 380.0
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
	ranked.overlay.bar_changed.connect(_fit)
	_fit()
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
	_backing = _menu_backing()
	add_child(_backing)
	_menu_center.name = "Menu"
	_menu_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_menu_center)
	_version = _version_label()
	_menu_center.add_child(_version)
	_blocker.name = "Blocker"
	_blocker.set_anchors_preset(Control.PRESET_FULL_RECT)
	_blocker.hide()
	add_child(_blocker)
	_bar.chosen.connect(_on_bar)
	add_child(_bar)

	_main_box.name = "Home"
	_main_box.news_pressed.connect(open_patch_notes)
	_main_box.season_pressed.connect(open_season)
	_menu_center.add_child(_main_box)
	_main_box.add_child(_chip)
	_chip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, DarkRelay.SP_4)
	_chip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_chip.pressed.connect(open_profile)
	_refresh_account.call_deferred()
	_main_box.add_child(_friends)
	_friends.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, DarkRelay.SP_4)
	_friends.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_friends.offset_top = _chip.offset_top + _chip.custom_minimum_size.y + DarkRelay.SP_2
	_chip.fit(INF)
	_friends.fit(INF)

	_title = _bar.logo
	_beta_tag = _bar.tag
	_space.ring_from = _title
	get_window().title = GAME_TITLE
	if _is_beta_client():
		# Players see the BETA client as the DEV BUILD. Its project name stays
		# "Ryan's Relay BETA" (project.godot's ".dev" override) so the settings
		# folder and replays stay put.
		get_window().title = DEV_BUILD_TITLE
	if first_menu:
		# Opacity only: the logo keeps its place from the first frame.
		for n: Control in [_title, _beta_tag]:
			if n != null:
				n.modulate.a = 0.0
				create_tween().tween_property(n, "modulate:a", 1.0, LOGO_FADE).set_delay(0.25).set_trans(Tween.TRANS_SINE)
	_play_button = _bar.buttons[MenuTopBar.PLAY]
	_collection_button = _bar.buttons[MenuTopBar.COLLECTION]
	_feature_tip(_collection_button, "Your Voyagers, Skins And Styles, Item Builds And The Draft Tool", "collection")
	_shop_button = _bar.buttons[MenuTopBar.SHOP]
	_feature_tip(_shop_button, "Skins, And Everything Else You Can Wear", "shop")
	_feature_tip(_bar.buttons[MenuTopBar.NOTES], "Every Change To The Game, Newest First", "patch_notes")
	_settings_button = _bar.buttons[MenuTopBar.SETTINGS]
	_settings_button.name = "SettingsButton"
	_settings_tip()
	_bar.buttons[MenuTopBar.FEEDBACK].tooltip_text = "Feedback: Tell Us What You Think Or Report A Bug"
	_feature_tip(_bar.buttons[MenuTopBar.WEBSITE], "Visit Our Website: Opens RelayMOBA.com In Your Browser", "website")
	_feature_tip(_bar.buttons[MenuTopBar.DISCORD], "Join Our Discord: Opens The Official Relay Discord In Your Browser (News, Playtests And Feedback)", "discord")
	_bar.buttons[MenuTopBar.QUIT].tooltip_text = "Quit"

	_play_page.name = "Play"
	_play_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_play_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_play_page.hide()
	_menu_center.add_child(_play_page)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", DarkRelay.SP_4)
	_play_page.add_child(col)
	_column = col
	col.add_child(DarkRelay.title_label("Play", 40))
	_play_box.add_theme_constant_override("separation", 12)
	add_to_group("first_matches_menu")
	col.add_child(_play_box)
	_side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_play_page.add_child(_side)
	_side.add_child(_single_map)
	_holdout.hide()
	_holdout.play.connect(_open_holdout)
	_play_page.add_child(_holdout)
	_unranked_button = _play_row("Unranked", open_unranked)
	_unranked_button.name = "UnrankedButton"
	_unranked_button.tooltip_text = NewContent.tag_feature("Find A 5v5 Match, Alone Or With Up To Four Friends", "unranked")
	_unranked_button.hide()
	_play_box.add_child(_unranked_button)
	_ranked_button = _play_row("Ranked", open_ranked)
	_ranked_button.name = "RankedButton"
	_ranked_button.tooltip_text = NewContent.tag_feature("Climb From Orbit To Galactic In Full 5v5 Matches, Alone Or With A Friend", "ranked")
	_ranked_button.hide()
	_play_box.add_child(_ranked_button)
	_play_box.add_child(_single_player_button())
	_online_button = _play_row("Online", _show_join)
	_online_button.toggle_mode = true
	_play_box.add_child(_online_button)
	_holdout_button = _play_row("Holdout", _show_side.bind(_holdout))
	_holdout_button.name = "HoldoutButton"
	_holdout_button.toggle_mode = true
	_play_box.add_child(_feature_tip(_holdout_button, "Hold Your Core Against Twenty Waves And Four Bosses, Alone Or With Bots", "holdout"))
	var practice := _play_row("Practice Range", open_practice_range)
	practice.tooltip_text = NewContent.tag_feature("Try Any Voyager's Kit On Training Dummies: No Cooldowns, Free Items, Bots And A Damage Meter", "practice_range")
	_practice_button = practice
	_play_box.add_child(practice)
	var tutorial := _play_row("Tutorial ✓" if PlayerProfile.tutorial_done() else "Tutorial", open_tutorial)
	tutorial.name = "TutorialButton"
	_tutorial_button = tutorial
	SettingsSync.applied.connect(_mark_tutorial)
	_play_box.add_child(_feature_tip(tutorial, "Learn To Play With Guided Offline Lessons: The Basics And The Delta", "delta_tutorial"))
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
	_join_box = VBoxContainer.new()
	_join_box.add_theme_constant_override("separation", 12)
	_join_box.visible = false
	_side.add_child(_join_box)
	_join_box.add_child(_side_title("Online"))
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
	# over the ship.
	var matches_panel := PanelContainer.new()
	var panel_style := DarkRelay.card_style(DarkRelay.LAMP, 18)
	matches_panel.add_theme_stylebox_override("panel", panel_style)
	_join_box.add_child(matches_panel)
	var scroll_matches := ScrollContainer.new()
	_join_scroll = scroll_matches
	scroll_matches.custom_minimum_size = Vector2(PANEL_W, JOIN_MIN_H)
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
	footer.add_theme_constant_override("separation", DarkRelay.SP_3)
	_join_box.add_child(footer)
	_cancel = _button("Cancel", _stop_connecting)
	_cancel.tooltip_text = "Stop Connecting"
	_cancel.disabled = true
	for action in [_button("Replays", _show_replays), _cancel]:
		action.custom_minimum_size.x = 0
		action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		footer.add_child(action)
	_replay_box = VBoxContainer.new()
	_replay_box.add_theme_constant_override("separation", 10)
	_replay_box.visible = false
	_side.add_child(_replay_box)
	_replay_box.add_child(_side_title("Replays (Newest First)"))
	# Same dark panel and width as the match directory, so the list reads
	# over the background video and long lines wrap instead of widening the menu.
	var replay_panel := PanelContainer.new()
	replay_panel.add_theme_stylebox_override("panel", panel_style)
	_replay_box.add_child(replay_panel)
	var scroll := _replay_scroll
	scroll.custom_minimum_size = Vector2(PANEL_W, JOIN_MIN_H)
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

	_status_panel.name = "StatusPanel"
	_status_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_panel.add_theme_stylebox_override("panel", DarkRelay.card_style(DarkRelay.WARN, 14))
	_status_panel.hide()
	_menu_center.add_child(_status_panel)
	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(480, 0)
	_status.add_theme_color_override("font_color", Color(1.0, 0.8, 0.6))
	_status.add_theme_color_override("font_outline_color", DarkRelay.VOID)
	_status.add_theme_constant_override("outline_size", 6)
	_status_panel.add_child(_status)
	_side_group([_single_button, _online_button, _holdout_button])
	resized.connect(_fit)
	_fit()
	_shown = _main_box
	_bar.light(_front)
	_show_hero()


## The title over what the Play screen shows on its right.
func _side_title(text: String) -> Control:
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 6)
	box.add_child(DarkRelay.title_label(text, DarkRelay.FS_TITLE))
	var rule := Panel.new()
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.custom_minimum_size.y = 6
	rule.add_theme_stylebox_override("panel", ShipBox.make(&"divider"))
	box.add_child(rule)
	return box


## These stay lit while their part of the Play screen shows (_light_side).
func _side_group(list: Array) -> void:
	for b: Button in list:
		b.toggled.connect(func(on: bool) -> void: b.set_pressed_no_signal(not on))


## Lays out the front and Play under the bar, for this window.
func _fit() -> void:
	var window := size
	var shrink := MenuTopBar.shrink(window)
	var top := top_room()
	_menu_center.scale = Vector2.ONE * shrink
	_menu_center.position = Vector2(0, top)
	_menu_center.size = Vector2(window.x, window.y - top) / shrink
	for c in get_children():
		if c.has_meta("bar_id"):
			c.offset_top = top
	var k := MenuTopBar.grade(window)
	var edge := roundf(lerpf(20.0, 48.0, k))
	_column.position = Vector2(edge, lerpf(10.0, 36.0, k)).round()
	_side.position = Vector2(_menu_center.size.x - edge - PANEL_W - 36.0, _column.position.y)
	# In a narrow window the queue's bar reaches over the right side's title.
	# The game's first menu is built before the queue's node can be (_setup_net).
	var queue_bar := RankedClient.instance(get_tree()).overlay.menu_room() if _net != null else 0.0
	if queue_bar > 0.0 and _side_reaches_middle():
		_side.position.y += queue_bar / shrink + DarkRelay.SP_2
	_side.size = Vector2(PANEL_W + 36.0, 0)
	_holdout.position = Vector2(_column.position.x + PLAY_W + 28.0, _side.position.y)
	_holdout.fit(Vector2(_menu_center.size.x - edge, _menu_center.size.y - 12.0) - _holdout.position)
	for b: Control in _single_map.get_children():
		if b is Button and b.name.begins_with("Map_"):
			b.custom_minimum_size.y = roundf(lerpf(MAP_CARD_H, 190.0, k))
	for b: Control in _play_box.get_children():
		if b is Button:
			b.custom_minimum_size.y = roundf(lerpf(54.0, 66.0, k))
	_fit_join_panel()
	_replay_scroll.custom_minimum_size.y = clampf(_menu_center.size.y - _side.position.y - 250.0, JOIN_MIN_H, 620.0)


## The right side of the Play screen starts under what shows in the middle at
## the top (the queue's bar, the status line): true in narrow windows.
func _side_reaches_middle() -> bool:
	return _side.position.x < _menu_center.size.x * 0.5 + 290.0


## Pixels the bar takes at the top of the window.
func top_room() -> float:
	return MenuTopBar.height(size)


## Fits the Online panel to what it holds, up to the height the window
## allows. While it is open it only grows, so a match leaving the list never
## moves the Join buttons under the cursor.
func _fit_join_panel() -> void:
	if _join_scroll == null or _join_body == null:
		return
	var open := _join_scroll.custom_minimum_size.y if _join_box.visible else JOIN_MIN_H
	var wanted := maxf(open, _join_body.get_combined_minimum_size().y)
	_join_scroll.custom_minimum_size.y = minf(wanted, _join_list_height())


## The most the Online panel's list can take: what the title and the footer
## leave, between JOIN_MIN_H and 720 pixels.
func _join_list_height() -> float:
	return clampf(_menu_center.size.y - _side.position.y - 190.0, JOIN_MIN_H, 720.0)


## Darkens the edges behind the bar and the front's panels and, on the Play screen
## (`play` at 1), both sides behind its lists.
func _menu_backing() -> ColorRect:
	var r := ColorRect.new()
	r.name = "MenuBacking"
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """shader_type canvas_item;
uniform vec4 tint : source_color = vec4(0.027, 0.039, 0.075, 1.0);
uniform float play = 0.0;
void fragment() {
	float left = 0.82 * (1.0 - smoothstep(0.06, 0.40, UV.x));
	float right = 0.72 * smoothstep(0.62, 0.95, UV.x);
	float high = 0.85 * (1.0 - smoothstep(0.0, 0.2, UV.y));
	float low = 0.8 * smoothstep(0.76, 1.0, UV.y);
	COLOR = vec4(tint.rgb, max(max(high, low), play * max(left, right)));
}"""
	r.material = mat
	return r


## The small, static "Patch 0.16.4 · Protocol 24" line in the bottom-left
## corner, so a player can tell which build they're running (BuildInfo).
func _version_label() -> Label:
	var l := Label.new()
	l.name = "VersionLabel"
	l.text = BuildInfo.player_label()
	l.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	l.add_theme_color_override("font_color", Color(0.72, 0.74, 0.8, 0.75))
	l.add_theme_color_override("font_outline_color", DarkRelay.VOID)
	l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 6)
	l.offset_left = 22
	l.grow_vertical = Control.GROW_DIRECTION_BEGIN
	return l


## A row of the Play list: its words start at the left, like the map cards'.
func _play_row(text: String, cb: Callable) -> Button:
	var b := _button(text, cb)
	b.custom_minimum_size = Vector2(PLAY_W, 56)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	for state: String in DarkRelay.BUTTON_PARTS:
		var box := DarkRelay.button_box(state)
		box.content_margin_left = 26
		b.add_theme_stylebox_override(state, box)
	return b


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


## The Discord logo, white (the button tints it), rasterized at `px` pixels.
static func discord_icon(px: int) -> Texture2D:
	return svg_icon(DISCORD_SVG, px)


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


## "Play Vs Bots" and the maps it shows beside the list. Picking a card chooses
## the map; Continue (or a double click on the card) opens Voyager select.
const SINGLE_MAPS := [MatchSetup.MAP_PRIME, MatchSetup.MAP_DELTA, MatchSetup.MAP_SPIRE]
const SINGLE_MAP_MODES := {MatchSetup.MAP_PRIME: "5v5", MatchSetup.MAP_DELTA: "3v3v3", MatchSetup.MAP_SPIRE: "1v1 To 5v5"}


## Height of a map card in a 1280x720 window; taller in bigger ones.
const MAP_CARD_H := 124.0


func _single_player_button() -> Button:
	var b := _play_row("Play Vs Bots", _show_single_maps)
	b.tooltip_text = "Play Offline Against Bots: Pick A Map, Then Continue"
	b.toggle_mode = true
	_single_button = b
	# The map pick: one menu button per map, with its mode under the name.
	_single_map.name = "SinglePlayerMaps"
	_single_map.add_theme_constant_override("separation", 12)
	_single_map.add_child(_side_title("Pick A Map"))
	for id: String in SINGLE_MAPS:
		_single_map.add_child(_map_card(id))
	var go := _button("Continue To Voyager Select", _on_single_player)
	go.name = "Continue"
	DarkRelay.make_primary(go)
	go.add_theme_font_override("font", DarkRelay.display_font(true))
	go.add_theme_font_size_override("font_size", 24)
	go.custom_minimum_size.y = 68
	_single_map.add_child(go)
	return b


## One map to play: its name and mode on the left, a line drawing of its
## lanes and bases (MapGlyph) on the right.
func _map_card(id: String) -> Button:
	var m := _button("", _on_single_map_picked.bind(id))
	m.name = "Map_" + id
	m.toggle_mode = true
	m.toggled.connect(func(_on: bool) -> void: m.set_pressed_no_signal(id == _single_choice))
	m.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.double_click and event.button_index == MOUSE_BUTTON_LEFT:
			_on_single_player())
	m.custom_minimum_size.y = MAP_CARD_H
	# A card is a pane of glass; the chosen one's frame is lit cyan.
	for state: String in DarkRelay.BUTTON_PARTS:
		var lit := state in ["pressed", "hover_pressed"]
		var box := DarkRelay.card_style(DarkRelay.UI_LINE if lit or state == "hover" else DarkRelay.LAMP, 0.0)
		box.bg_color = Color("12304A", 0.92) if lit else Color("101A2E", 0.94) if state == "hover" else Color("0B1120", 0.9)
		if lit or state == "hover":
			box.glow(Color(DarkRelay.UI_LINE, 0.42 if lit else 0.3), 18)
		m.add_theme_stylebox_override(state, box)
	m.tooltip_text = "Play %s (%s) Against Bots" % [MatchSetup.map_title(id), SINGLE_MAP_MODES[id]]
	var pad := MarginContainer.new()
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	pad.add_theme_constant_override("margin_left", DarkRelay.SP_5)
	pad.add_theme_constant_override("margin_right", DarkRelay.SP_5)
	pad.add_theme_constant_override("margin_top", DarkRelay.SP_4)
	pad.add_theme_constant_override("margin_bottom", DarkRelay.SP_4)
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
	var title := DarkRelay.title_label(MatchSetup.map_title(id), 26)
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


## Shows the three maps beside the Play list, the last one picked chosen.
func _show_single_maps() -> void:
	_show_side(_single_map)
	var card := _single_map.get_node_or_null("Map_" + _single_choice) as Button
	if card != null and is_inside_tree():
		card.grab_focus()


func _on_single_map_picked(id: String) -> void:
	_select_single_map(id)


## Opens the Play screen with `part` on its right: the maps, the Online panel
## or the replays.
func _show_side(part: Control) -> void:
	for box: Control in [_single_map, _join_box, _replay_box, _holdout]:
		box.visible = box == part
	_single_button.set_pressed_no_signal(part == _single_map)
	_online_button.set_pressed_no_signal(part in [_join_box, _replay_box])
	_holdout_button.set_pressed_no_signal(part == _holdout)
	_front = MenuTopBar.PLAY
	_sync()


func _select_single_map(id: String) -> void:
	if id in [MatchSetup.MAP_PRIME, MatchSetup.MAP_DELTA, MatchSetup.MAP_SPIRE]:
		_single_choice = id
	for map: String in SINGLE_MAPS:
		var card := _single_map.get_node_or_null("Map_" + map) as Button
		if card != null:
			card.set_pressed_no_signal(map == _single_choice)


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
	_show_status()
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
		if _front == MenuTopBar.PLAY and _replay_box.visible:
			_show_join()
		elif _front == MenuTopBar.PLAY:
			_show_main()


## The last message, under the bar (and the queue's own bar).
func _show_status() -> void:
	_status_panel.visible = _status.text != ""
	_cancel.disabled = not _connect.disabled
	if not _status_panel.visible or not is_inside_tree():
		return
	_status_panel.size = Vector2.ZERO
	# Under Play's own list where the middle has no room for it.
	if _front == MenuTopBar.PLAY and _side_reaches_middle():
		_status_panel.position = _column.position + Vector2(0, _column.get_combined_minimum_size().y + DarkRelay.SP_4)
		return
	_status_panel.position = Vector2(roundf((_menu_center.size.x - _status_panel.size.x) * 0.5),
		DarkRelay.SP_3 + RankedClient.instance(get_tree()).overlay.menu_room() / _menu_center.scale.y)


## Opens Voyager select on the chosen map.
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


## Opens Voyager select for a Holdout map (holdout.tscn, core/holdout_match.gd).
func _open_holdout(map_id: String, hard: bool) -> void:
	_save_config(_address.text.strip_edges(), int(_port.value))
	HoldoutMatch.open(self, map_id, hard, Game.picked_team_size if Game.picked_team_size > 0 else HoldoutMatch.TEAM_MAX, show_load_error)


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
## Start Here is on top and the link that ends the plan is at the bottom.
func _fill_play_box() -> void:
	var n := FirstMatches.stage()
	for b: Control in [_start_here, _played_before]:
		if b.get_parent() != null:
			b.get_parent().remove_child(b)
	if n == 0:
		return
	_start_here.show_match(n, n == 1 and not PlayerProfile.lesson_done("basics"))
	_play_box.add_child(_start_here)
	_play_box.move_child(_start_here, 0)
	_play_box.add_child(_played_before)
	_played_before.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN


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
	scene.near.connect(func(_room: StringName) -> void: _bring_in())
	scene.hero_changed.connect(_show_plate)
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
	_art.visible = visible_now
	add_child(_art)
	move_child(_art, at)
	if _art is MenuScene3D:
		_art.go_to(_shown.get_meta("room", MenuScene3D.MAIN), true)
	_show_hero()
	if _coming != null:
		_bring_in()


# ------------------------------------------------- moving between screens

## Adds a full-window screen (Patch Notes, Profile) under the bar. `id` is the
## bar's button that stays lit, "" for none.
func _cover_with(screen: Control, id := &"") -> void:
	_add_page(screen, id)
	screen.tree_exited.connect(_sync)
	_sync()


## Puts a screen between the menu and the bar. `room` is where the camera goes
## for it.
func _add_page(screen: Control, id: StringName, room := &"") -> void:
	screen.set_meta("bar_id", id)
	if room != &"":
		screen.set_meta("room", room)
	add_child(screen)
	move_child(screen, _blocker.get_index())
	screen.offset_top = top_room()


## The screen that covers the menu, or null.
func _top_page() -> Control:
	var top: Control = null
	for c in get_children():
		if c.has_meta("bar_id") and c.visible and not c.is_queued_for_deletion():
			top = c
	return top


## Brings in what should show now: the open page, or the front of the menu or
## Play under it. Called after every change; does nothing when it shows already.
func _sync() -> void:
	if not is_inside_tree() or is_queued_for_deletion() or not is_instance_valid(_art):
		return
	var page := _top_page()
	var now: Control = page if page != null else _main_box if _front == MenuTopBar.HOME else _play_page
	_bar.light(page.get_meta("bar_id") if page != null else _front)
	if now == _shown:
		return
	var from_front := _shown == _main_box or _shown == _play_page
	_shown = now
	if page != null:
		_go_out(_menu_center)
		# The screen's own keys work, not the arrows from the button that opened it.
		var focus := get_viewport().gui_get_focus_owner()
		if focus != null and _bar.is_ancestor_of(focus):
			focus.release_focus()
	else:
		_halt(_menu_center)
		_menu_center.modulate.a = 1.0
		_menu_center.show()
		var other: Control = _play_page if now == _main_box else _main_box
		if from_front:
			_go_out(other)
		else:
			# It was under the page that closed, so it must not flash up now.
			_halt(other)
			other.hide()
		_halt(now)
		now.show()
		_art.show()
		_space.show()
		_show_account()
	_shade_sides(page == null and now == _play_page)
	_coming = now
	var room: StringName = now.get_meta("room", &"") if page != null else MenuScene3D.PLAY if now == _play_page else MenuScene3D.MAIN
	var ship := _art as MenuScene3D
	if ship != null and room != &"" and room != ship.room and MenuScene3D.flies():
		now.modulate.a = 0.0
		_blocker.visible = page != null
		_art.show()
		_space.show()
		_bar.cover(false, GO_OUT)
		ship.go_to(room)
		return
	if ship != null and room != &"":
		ship.go_to(room, true)
	_bar.cover(page != null, 0.0 if not MenuScene3D.drawn else COME_IN)
	now.modulate.a = 1.0 if not MenuScene3D.drawn else 0.0
	_bring_in()


## Fades in what _sync chose. A page that has fully come in hides the ship.
func _bring_in() -> void:
	var now := _coming
	_coming = null
	_blocker.hide()
	if now == null or not is_instance_valid(now):
		return
	var is_page := now.has_meta("bar_id")
	if is_page:
		_bar.cover(true, 0.0 if not MenuScene3D.drawn else COME_IN)
	var done := func() -> void:
		if is_page and _shown == now:
			_art.hide()
			_space.hide()
	if not MenuScene3D.drawn:
		now.modulate.a = 1.0
		done.call()
		return
	_halt(now)
	# The screen's own tween: it ends with a page closed while it comes in.
	var t := now.create_tween()
	_fades[now] = t
	t.tween_property(now, "modulate:a", 1.0, COME_IN)
	t.tween_callback(done)


func _go_out(c: Control) -> void:
	_halt(c)
	if not MenuScene3D.drawn or not c.is_visible_in_tree():
		c.hide()
		return
	var t := create_tween()
	_fades[c] = t
	t.tween_property(c, "modulate:a", 0.0, GO_OUT)
	t.tween_callback(c.hide)


func _halt(c: Control) -> void:
	if _fades.has(c) and _fades[c] != null:
		_fades[c].kill()
	_fades.erase(c)


func _shade_sides(on: bool) -> void:
	var mat := _backing.material as ShaderMaterial
	if not MenuScene3D.drawn:
		mat.set_shader_parameter("play", float(on))
		return
	var was = mat.get_shader_parameter("play")
	create_tween().tween_method(func(v: float) -> void: mat.set_shader_parameter("play", v), float(was) if was != null else 0.0, float(on), 0.4)


func _on_bar(id: StringName) -> void:
	match id:
		MenuTopBar.HOME:
			_close_pages()
			_show_main()
		MenuTopBar.PLAY:
			if _front != MenuTopBar.PLAY or _top_page() != null:
				_close_pages()
				_show_list()
		MenuTopBar.SHOP:
			if _shown != _shop or _shop == null:
				open_shop()
		MenuTopBar.COLLECTION:
			if _shown != _collection or _collection == null:
				open_collection()
		MenuTopBar.NOTES:
			open_patch_notes()
		MenuTopBar.SETTINGS:
			Audio.open_settings()
		MenuTopBar.FEEDBACK:
			_open_feedback()
		MenuTopBar.WEBSITE:
			open_website()
		MenuTopBar.DISCORD:
			open_discord()
		MenuTopBar.QUIT:
			get_tree().quit()


## Closes every screen over the menu. The caller opens the next one.
func _close_pages() -> void:
	_close_covering_screens()
	for page: AccountSideScreen in [_collection, _shop]:
		if page != null and page.visible:
			page.hide()


# ------------------------------------------------------- the account

## What the front shows about the account: the chip, the season and missions,
## and the Voyager on the pedestal.
func _show_account() -> void:
	_chip.show_state(AccountProgress.current())
	_main_box.show_state(AccountProgress.current())
	_show_hero()


func _refresh_account() -> void:
	_show_account()
	if await AccountProgress.refresh(self) and is_inside_tree():
		_show_account()
	if not is_inside_tree() or not Social.is_on():
		return
	var answer: Dictionary = await Social.fetch_profile()
	if is_inside_tree() and answer.why == "" and not answer.profile.get("played", []).is_empty():
		_learn_favorite(answer.profile.played[0])
		_show_hero()


## Remembers the most played Voyager the account service named.
func _learn_favorite(played: Dictionary) -> void:
	for d: ChampionData in ChampionSelect.find_champions():
		if d.display_name == played.get("voyager", ""):
			_favorite = AccountProgress.voyager_id(d)
			_favorite_matches = int(played.get("matches", 0))
			var cfg := ConfigFile.new()
			cfg.load(FAVORITE_PATH)
			cfg.set_value("favorite", "account", AccountSession.account_id())
			cfg.set_value("favorite", "voyager", _favorite)
			cfg.set_value("favorite", "matches", _favorite_matches)
			cfg.save(FAVORITE_PATH)
			return


## The player's most played Voyager: what the service said, now or the last
## time, else the one with the most mastery. null without an account.
func _favorite_voyager() -> ChampionData:
	if not AccountSession.signed_in():
		return null
	if _favorite == "":
		var cfg := ConfigFile.new()
		if cfg.load(FAVORITE_PATH) == OK and cfg.get_value("favorite", "account", "") == AccountSession.account_id():
			_favorite = str(cfg.get_value("favorite", "voyager", ""))
			_favorite_matches = int(cfg.get_value("favorite", "matches", 0))
	var id := _favorite
	if id == "":
		var mastery = AccountProgress.current().get("mastery")
		if mastery is Dictionary:
			for other: String in mastery.xp:
				if id == "" or mastery.xp[other] > mastery.xp[id]:
					id = other
	var path := "res://data/%s.tres" % id
	return load(path) as ChampionData if id != "" and ResourceLoader.exists(path) else null


## Puts the most played Voyager on the pedestal, in the skin the player wears.
func _show_hero() -> void:
	var ship := _art as MenuScene3D
	if ship != null:
		var d := _favorite_voyager()
		var skin := AccountProgress.worn_skin(d) if d != null else ""
		# Right after a start the skin is the one it wore last time.
		for c: Array in ship.crew_of_player():
			if c[0] == d and AccountProgress.current().is_empty():
				skin = c[1]
		ship.show_voyager(d, skin)
	_show_plate()


func _show_plate() -> void:
	var ship := _art as MenuScene3D
	if ship == null or ship.hero() == null:
		_main_box.show_voyager(null, "", false, 0, {})
		return
	var yours := ship.hero() == _favorite_voyager()
	_main_box.show_voyager(ship.hero(), ship.hero_skin(), yours, _favorite_matches if yours else 0, AccountProgress.current())


## The account's settings arrived (core/settings_sync.gd): the lessons may
## have been finished on another computer.
func _mark_tutorial() -> void:
	_tutorial_button.text = "Tutorial ✓" if PlayerProfile.tutorial_done() else "Tutorial"
	_fill_play_box()


## Opens the Collection (ui/collection_screen.gd) over the menu at `tab`
## (CollectionScreen.TABS). It stays built while hidden.
func open_collection(tab := CollectionScreen.VOYAGERS) -> void:
	# A friend's draft invite can come while the Shop is open.
	_close_pages()
	if _collection == null:
		_collection = CollectionScreen.new()
		_collection.name = "Collection"
		_collection.closed.connect(_on_collection_closed)
		_collection.profile_pressed.connect(open_profile)
		_collection.history_pressed.connect(open_match_history)
		_add_page(_collection, MenuTopBar.COLLECTION, MenuScene3D.HALL)
	_collection.open(tab)
	_sync()


## Opens the cosmetics Shop (ui/shop_screen.gd) over the menu. It stays built
## while hidden.
func open_shop(tab := ShopScreen.FEATURED) -> void:
	_close_pages()
	if _shop == null:
		_shop = ShopScreen.new()
		_shop.name = "Shop"
		_shop.closed.connect(_on_shop_closed)
		_shop.collection_pressed.connect(open_collection)
		_add_page(_shop, MenuTopBar.SHOP, MenuScene3D.SHOW)
	_shop.open(tab)
	_sync()


func _on_shop_closed() -> void:
	_sync()
	if _top_page() == null:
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


## Opens the Profile on its season page.
func open_season() -> void:
	var screen := ProfileScreen.new()
	_open_from_collection(screen)
	screen.show_page(1)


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
	_cover_with(RankedScreen.new(), MenuTopBar.PLAY)


## Opens the Unranked screen (ui/unranked_screen.gd) over the menu.
func open_unranked() -> void:
	_cover_with(UnrankedScreen.new(), MenuTopBar.PLAY)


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


## Closes the Collection, which shows the menu buttons again.
func close_collection() -> void:
	if _collection != null:
		_collection.close()


func _on_collection_closed() -> void:
	_sync()
	if _top_page() == null:
		_collection_button.grab_focus()


## The Patch notes screen (ui/patch_notes_screen.gd) over the menu: every
## change, newest first. Back or Esc closes it.
func open_patch_notes() -> void:
	if get_node_or_null("PatchNotes") == null:
		_close_pages()
		var screen := PatchNotesScreen.new()
		screen.name = "PatchNotes"
		_cover_with(screen, MenuTopBar.NOTES)


## The Feedback / Report bug form (ui/feedback_form.gd), on top of the menu.
func _open_feedback() -> void:
	if get_node_or_null("FeedbackForm") == null:
		var form := FeedbackForm.new()
		form.name = "FeedbackForm"
		add_child(form)


## Opens Play with the maps beside its list.
func _show_list() -> void:
	_fill_play_box()
	_show_single_maps()
	if _start_here.is_visible_in_tree():
		_start_here.go.grab_focus()


## Leaves the Online panel, and the connection it was making.
func _leave_join() -> void:
	_stop_connecting()
	_show_list()


func _stop_connecting() -> void:
	_cancel_connect()
	_status.text = ""
	_connect.disabled = false
	_spectate.disabled = false
	_host.disabled = false


func _show_main() -> void:
	_stop_connecting()
	_front = MenuTopBar.HOME
	_sync()
	_play_button.grab_focus()


const REPLAY_DIR := "user://replays"


func _show_replays() -> void:
	_show_side(_replay_box)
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
	_fill_play_box()
	# The last visit's match list doesn't count: the new one is on its way.
	_directory.panel.hide()
	_join_scroll.custom_minimum_size.y = JOIN_MIN_H
	_show_side(_join_box)
	_fit_join_panel()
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
	return _top_page() != null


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
