class_name AccountSideScreen
extends Control
## A full-window main menu screen about the player's account: a title, what
## they have to spend and a column of tabs as big as the main menu's buttons on
## the left, the open tab's page on the right. The Collection
## (ui/collection_screen.gd) and the Shop (ui/shop_screen.gd) fill it in.
## Each page is built the first time its tab opens; closing hides the screen.
## Pages with a Voyager on them share one SkinStage that fills the window.

signal closed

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
## Behind the tabs and the pages, for a page that draws its own backdrop.
var _behind: Control
var _wallet: VBoxContainer
var _title: Label
var _back: Button
var _stage: SkinStage
var _reveal: UnlockReveal
var _credits: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	resized.connect(_fit)
	RankedClient.instance(get_tree()).overlay.bar_changed.connect(_fit)
	_fit()


## --- What each screen fills in ------------------------------------------

func _screen_title() -> String:
	return ""


## One [button text, tooltip, new_content.json feature or ""] per tab.
func _tab_list() -> Array:
	return []


func _make_page(_index: int) -> Control:
	return null


## Lines above the Credits.
func _fill_wallet() -> void:
	pass


## Buttons between the tabs and Back, at the bottom.
func _fill_foot() -> void:
	pass


## Back goes one step back.
func _on_back() -> void:
	close()


func _on_tab(index: int) -> void:
	show_tab(index)


## ------------------------------------------------------------------------

## Shows tab `index` and asks the account service what the player has now.
func open(index := 0) -> void:
	# The menu hides the screen without close() when another one opens.
	_end_reveal()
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
	_end_reveal()
	hide()
	closed.emit()


func show_tab(index: int) -> void:
	tab = index
	if not _pages.has(index):
		_pages[index] = _add_page(index)
	for i: int in _pages:
		_pages[i].visible = i == index
	for i in _tab_buttons.size():
		_tab_buttons[i].set_pressed_no_signal(i == index)


## The one stage that stands behind the pages, with dark on the left and at
## the bottom for the words. Hidden until a page shows it.
func stage() -> SkinStage:
	if _stage == null:
		_stage = SkinStage.new()
		_stage.hide()
		_behind.add_child(_stage)
		_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var shade := Shade.new()
		_stage.add_child(shade)
		shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return _stage


## A skin that was just bought makes its entrance over everything.
func show_reveal(skin: String) -> void:
	if _reveal != null:
		return
	_reveal = UnlockReveal.make(skin, "Back To The %s" % _screen_title())
	_reveal.closed.connect(_end_reveal)
	_reveal.worn.connect(_show_state)
	add_child(_reveal)
	_reveal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_margin.hide()
	_behind.hide()


func _end_reveal() -> void:
	if _reveal == null:
		return
	_reveal.queue_free()
	_reveal = null
	_margin.show()
	_behind.show()


## The page behind `index`, or null before its tab was opened.
func page(index: int) -> Control:
	return _pages.get(index)


func _add_page(index: int) -> Control:
	var made := _make_page(index)
	if made is AccountPage:
		made.loading_text = _loading_text
		made.changed.connect(_show_state)
		made.skin_opened.connect(show_reveal)
	# These pages catch Esc themselves, after their own pop-ups and text boxes.
	if made.has_signal("closed"):
		made.connect("closed", close)
	_host.add_child(made)
	return made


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
	_title = DarkRelay.title_label(_screen_title(), DarkRelay.FS_DISPLAY, DarkRelay.SIGNAL)
	_side.add_child(_title)
	_wallet = VBoxContainer.new()
	_wallet.add_theme_constant_override("separation", 0)
	_side.add_child(_wallet)
	_fill_wallet()
	_credits = _purse(DarkRelay.CRIT_SPELL, "Credits open skins. You earn them by playing, and they never buy power in a match.")
	var group := ButtonGroup.new()
	var tabs := _tab_list()
	for i in tabs.size():
		var b := _button(tabs[i][0], _on_tab.bind(i))
		b.name = "Tab%d" % i
		b.toggle_mode = true
		b.button_group = group
		b.tooltip_text = NewContent.tag_feature(tabs[i][1], tabs[i][2])
		_side.add_child(b)
		_tab_buttons.append(b)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_side.add_child(gap)
	_fill_foot()
	_back = _button("Back", _on_back)
	_back.name = "BackButton"
	_back.tooltip_text = "Back (Esc)"
	_side.add_child(_back)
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


## True when the main menu's bar stays over the screen, which then starts
## below it. The bar has the way back and the screen's name.
func under_bar() -> bool:
	return offset_top > 0.0


## Never below the layout of a 1280x720 window: smaller windows shrink it. The
## queue's bar gets its own room at the top.
func _fit() -> void:
	if not is_inside_tree():
		return
	var room := RankedClient.instance(get_tree()).overlay.menu_room()
	_title.visible = not under_bar()
	_back.visible = not under_bar()
	var space := Vector2(size.x, size.y - room)
	var fit := clampf(minf(space.x / 1280.0, space.y / (648.0 if under_bar() else 720.0)), 0.01, 1.0)
	_margin.position.y = room
	_margin.scale = Vector2.ONE * fit
	_margin.size = space / fit
	_side.custom_minimum_size.x = clampf(space.x / fit * 0.146, 184.0, 280.0)


func _show_state() -> void:
	var state := AccountProgress.current()
	# The Creator's account needs neither Keys nor Credits.
	_wallet.visible = not state.is_empty() and not state.get("no_level", false)
	_credits.text = "%d Credits" % int(state.get("credits", 0))
	for made: Control in _pages.values():
		if made is AccountPage:
			made.loading_text = _loading_text
			made._show_state()


## Dark behind the words on the left and along the bottom.
class Shade extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var dark := Color(0.024, 0.035, 0.07)
		for band: Array in [[0.0, 0.38, 0.86, 0.5], [0.38, 0.6, 0.5, 0.0]]:
			var r := Rect2(size.x * band[0], 0, size.x * (band[1] - band[0]), size.y)
			draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, 0), r.end, Vector2(r.position.x, r.end.y)]),
				PackedColorArray([Color(dark, band[2]), Color(dark, band[3]), Color(dark, band[3]), Color(dark, band[2])]))
		for band: Array in [[0.0, 0.14, 0.55, 0.0], [0.64, 1.0, 0.0, 0.9]]:
			var r := Rect2(0, size.y * band[0], size.x, size.y * (band[1] - band[0]))
			draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(0, r.end.y)]),
				PackedColorArray([Color(dark, band[2]), Color(dark, band[2]), Color(dark, band[3]), Color(dark, band[3])]))
