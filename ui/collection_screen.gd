class_name CollectionScreen
extends Control
## The main menu's Collection: one screen with a tab for the player's Voyagers
## (ChampionBrowser), Skins, Styles, Items And Builds and the Draft Tool, and
## their Voyager Keys, Credits, Profile and Back. All of that is a column of
## buttons on the left, as big as the main menu's. Each page is built
## the first time its tab opens. Closing hides the screen, so the filters and
## the Voyager you picked stay, but frees the two pages that edit saved builds
## and plans: they load them again next time.

signal closed
signal profile_pressed
signal history_pressed

const TABS := ["Voyagers", "Skins", "Styles", "Items And Builds", "Draft Tool"]
## Tooltip and new_content.json feature of each tab.
const TIPS := [["Every Voyager, which ones are yours, and their abilities, talents and bonds", ""], ["Every skin and how to get it", ""],
	["Titles, banners, ward looks and map looks", ""], ["Every item, and your own builds", "items_and_builds"],
	["Plan picks and bans, make tier lists and practice drafts", "draft_tool"]]
const VOYAGERS := 0
const SKINS := 1
const STYLES := 2
const ITEMS := 3
const DRAFT := 4
## The buttons on the left: a bit taller than the main menu's, with its font size.
const SIDE_BUTTON_H := 56.0
const SIDE_FONT := 20

var tab := -1
var _retry_at := 0
var _loading := false
var _loading_text := AccountPage.LOADING
var _pages := {}
var _tab_buttons: Array[Button] = []
var _margin: MarginContainer
var _host: Control
## The column with the tabs, on the left.
var _side: VBoxContainer
## Behind the tabs and the pages: a Voyager's page draws its backdrop here.
var _behind: Control
var _wallet: VBoxContainer
var _keys: Label
var _credits: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	resized.connect(_fit)
	RankedClient.instance(get_tree()).overlay.bar_changed.connect(_fit)
	_fit()


## Shows `index` (TABS) and asks the account service what the player has now.
func open(index := VOYAGERS) -> void:
	show()
	show_tab(index)
	refresh()


func _process(_delta: float) -> void:
	if is_visible_in_tree() and _retry_at > 0 and Time.get_ticks_msec() >= _retry_at:
		refresh()


func refresh() -> void:
	_show_state()
	if _loading:
		return
	_retry_at = 0
	if not AccountSession.signed_in():
		return
	_loading = true
	var ok := await AccountProgress.refresh(self)
	_loading = false
	if not is_inside_tree():
		return
	if not ok:
		_retry_at = Time.get_ticks_msec() + AccountPage.RETRY_MS
	_loading_text = AccountPage.LOADING if ok else AccountPage.RETRYING
	_show_state()


func close() -> void:
	for index in [ITEMS, DRAFT]:
		if _pages.has(index):
			_pages[index].queue_free()
			_pages.erase(index)
	if _voyagers() != null:
		_voyagers().show_wall()
	hide()
	closed.emit()


func show_tab(index: int) -> void:
	tab = index
	if not _pages.has(index):
		_pages[index] = _make_page(index)
	for i: int in _pages:
		_pages[i].visible = i == index
	for i in _tab_buttons.size():
		_tab_buttons[i].set_pressed_no_signal(i == index)


## The page behind `index`, or null before its tab was opened.
func page(index: int) -> Control:
	return _pages.get(index)


func _make_page(index: int) -> Control:
	var made: Control
	match index:
		VOYAGERS:
			made = ChampionBrowser.new()
		SKINS:
			made = SkinsPage.new()
			made.look_picked.connect(_on_look_picked)
		STYLES:
			made = StylesPage.new()
		ITEMS:
			made = ItemsScreen.new()
		_:
			made = DraftTool.new()
	if made is AccountPage:
		made.loading_text = _loading_text
		made.changed.connect(_show_state)
	# These pages catch Esc themselves, after their own pop-ups and text boxes.
	if made.has_signal("closed"):
		made.connect("closed", close)
	_host.add_child(made)
	if made is ChampionBrowser:
		made.backdrop.reparent(_behind, false)
	return made


func _on_look_picked(d: ChampionData, skin: String) -> void:
	show_tab(VOYAGERS)
	_voyagers().open_skin(d, skin)


## One step back: from a Voyager's page to the cards, else to the main menu.
func _on_back() -> void:
	if tab == VOYAGERS and _voyagers().on_page():
		_voyagers().show_wall()
	else:
		close()


## Pressing the open Voyagers tab goes back to the cards.
func _on_tab(index: int) -> void:
	if index == VOYAGERS and tab == VOYAGERS:
		_voyagers().show_wall()
	show_tab(index)


func _voyagers() -> ChampionBrowser:
	return _pages.get(VOYAGERS)


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed("main_menu"):
		get_viewport().set_input_as_handled()
		close()


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = DarkRelay.VOID
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_behind = Control.new()
	_behind.set_anchors_preset(Control.PRESET_FULL_RECT)
	_behind.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_behind)
	_margin = MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		_margin.add_theme_constant_override("margin_" + side, DarkRelay.SP_4)
	add_child(_margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DarkRelay.SP_4)
	_margin.add_child(row)
	_side = VBoxContainer.new()
	_side.add_theme_constant_override("separation", DarkRelay.SP_3)
	row.add_child(_side)
	_side.add_child(DarkRelay.title_label("Collection", DarkRelay.FS_DISPLAY, DarkRelay.SIGNAL))
	_wallet = VBoxContainer.new()
	_wallet.add_theme_constant_override("separation", 0)
	_side.add_child(_wallet)
	_keys = _purse(DarkRelay.GOLD, "Every account level gives one Voyager Key. A Key opens one Voyager for good.")
	_credits = _purse(DarkRelay.CRIT_SPELL, "Credits open skins. You earn them by playing, and they never buy power in a match.")
	var group := ButtonGroup.new()
	for i in TABS.size():
		var b := _button(TABS[i], _on_tab.bind(i))
		b.name = "Tab%d" % i
		b.toggle_mode = true
		b.button_group = group
		b.tooltip_text = NewContent.tag_feature(TIPS[i][0], TIPS[i][1])
		_side.add_child(b)
		_tab_buttons.append(b)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_side.add_child(gap)
	var history := _button("Match History", func() -> void: history_pressed.emit())
	history.name = "MatchHistoryButton"
	history.tooltip_text = NewContent.tag_feature(MatchHistoryScreen.TIP, "match_history")
	_side.add_child(history)
	var profile := _button("Profile", func() -> void: profile_pressed.emit())
	profile.name = "ProfileButton"
	profile.tooltip_text = "Your account level, badges, missions and season"
	_side.add_child(profile)
	var back := _button("Back", _on_back)
	back.name = "BackButton"
	back.tooltip_text = "Back (Esc)"
	_side.add_child(back)
	_host = Control.new()
	_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_host.clip_contents = true
	row.add_child(_host)
	_show_state()


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = SIDE_BUTTON_H
	b.add_theme_font_size_override("font_size", SIDE_FONT)
	b.pressed.connect(action)
	return b


func _purse(color: Color, tip: String) -> Label:
	var l := DarkRelay.label("", DarkRelay.FS_SUB, color)
	l.add_theme_font_override("font", DarkRelay.ui_font(700))
	l.mouse_filter = Control.MOUSE_FILTER_STOP
	l.tooltip_text = tip
	_wallet.add_child(l)
	return l


## Never below the 1280x720 layout: smaller windows shrink it. The queue's bar
## gets its own room at the top.
func _fit() -> void:
	var room := RankedClient.instance(get_tree()).overlay.menu_room()
	var space := Vector2(size.x, size.y - room)
	var fit := clampf(minf(space.x / 1280.0, space.y / 720.0), 0.01, 1.0)
	_margin.position.y = room
	_margin.scale = Vector2.ONE * fit
	_margin.size = space / fit
	_side.custom_minimum_size.x = clampf(space.x / fit * 0.146, 184.0, 280.0)


func _show_state() -> void:
	var state := AccountProgress.current()
	# The Creator's account needs neither.
	_wallet.visible = not state.is_empty() and not state.get("no_level", false)
	_keys.text = ProfileChip.keys_text(int(state.get("keys", 0)))
	_credits.text = "%d Credits" % int(state.get("credits", 0))
	for made: Control in _pages.values():
		if made is AccountPage:
			made.loading_text = _loading_text
			made._show_state()
