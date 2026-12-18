extends VBoxContainer
## Search box and class chips over a Voyager grid (Voyager select, practice
## range). One row: a compact search box, then pill buttons per category; it
## wraps in a narrow panel. `empty` shows when nothing matches.

signal changed

const CATEGORIES := ["All", "Engage", "Warden", "Enchanter", "Mage", "Marksman", "Fighter", "Tank", "Assassin", "Ranged", "Melee"]

var search := LineEdit.new()
var category := "All"
var empty := DarkRelay.label("No Voyagers match.", DarkRelay.FS_BODY)


func _init() -> void:
	add_theme_constant_override("separation", 6)
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 6)
	add_child(row)
	search.placeholder_text = "Search Voyagers"
	search.clear_button_enabled = true
	search.custom_minimum_size = Vector2(200, 32)
	search.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	var box := StyleBoxFlat.new()
	box.bg_color = VoyagerSelectLayout.SEAT
	box.border_color = VoyagerSelectLayout.BORDER
	box.set_border_width_all(1)
	box.set_corner_radius_all(DarkRelay.R_CTL)
	box.corner_detail = 1
	box.content_margin_left = 10
	box.content_margin_right = 8
	search.add_theme_stylebox_override("normal", box)
	var focus := box.duplicate() as StyleBoxFlat
	focus.border_color = VoyagerSelectLayout.TITLE
	search.add_theme_stylebox_override("focus", focus)
	search.add_theme_color_override("font_placeholder_color", VoyagerSelectLayout.DIM)
	search.right_icon = _search_icon()
	row.add_child(search)
	search.text_changed.connect(func(_text: String) -> void: changed.emit())
	search.text_submitted.connect(func(_text: String) -> void: search.release_focus())
	var group := ButtonGroup.new()
	for label_text: String in CATEGORIES:
		var tab := Button.new()
		tab.focus_mode = Control.FOCUS_NONE
		tab.text = label_text
		tab.toggle_mode = true
		tab.button_group = group
		tab.button_pressed = label_text == category
		tab.pressed.connect(_choose.bind(label_text))
		_style_chip(tab)
		row.add_child(tab)
	add_child(empty)
	empty.hide()


static func _style_chip(tab: Button) -> void:
	tab.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	tab.custom_minimum_size.y = 30
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		var on: bool = state in ["pressed", "hover_pressed"]
		sb.bg_color = VoyagerSelectLayout.TITLE if on else (VoyagerSelectLayout.CARD if state == "hover" else VoyagerSelectLayout.SEAT)
		sb.border_color = VoyagerSelectLayout.TITLE if on else VoyagerSelectLayout.BORDER
		if state == "focus":
			sb.bg_color = Color(0, 0, 0, 0)
			sb.border_color = Color(0, 0, 0, 0)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(14)
		sb.content_margin_left = 10
		sb.content_margin_right = 10
		tab.add_theme_stylebox_override(state, sb)
	tab.add_theme_color_override("font_color", VoyagerSelectLayout.SOFT)
	tab.add_theme_color_override("font_hover_color", VoyagerSelectLayout.TEXT)
	tab.add_theme_color_override("font_pressed_color", VoyagerSelectLayout.BG)
	tab.add_theme_color_override("font_hover_pressed_color", VoyagerSelectLayout.BG)


## A small magnifier drawn into an image (no icon file needed).
static func _search_icon() -> Texture2D:
	var img := Image.create(14, 14, false, Image.FORMAT_RGBA8)
	var c := VoyagerSelectLayout.DIM
	for y in 14:
		for x in 14:
			var d := Vector2(x - 5.5, y - 5.5).length()
			if absf(d - 4.2) < 0.9 or (x >= 9 and y >= 9 and absi(x - y) <= 1):
				img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


func _input(event: InputEvent) -> void:
	if not search.has_focus():
		return
	if event.is_action_pressed("ui_cancel"):
		search.release_focus()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		var click := search.make_input_local(event) as InputEventMouseButton
		if not Rect2(Vector2.ZERO, search.size).has_point(click.position):
			search.release_focus()


func _choose(value: String) -> void:
	category = value
	changed.emit()


func matches(d: ChampionData) -> bool:
	var query := search.text.strip_edges()
	if not query.is_empty() and not d.display_name.containsn(query):
		return false
	if category == "All":
		return true
	if category in ["Melee", "Ranged"]:
		return (category == "Melee") == (d.attack_style() == "Melee")
	return category == d.champion_class or category == d.secondary_class
