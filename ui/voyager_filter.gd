extends VBoxContainer
## Search box and filter chips over a Voyager grid (Voyager select, the practice
## range's picker): the kind of damage their abilities deal, melee or ranged, and
## the class. The groups add up (Energy and Ranged and Mage); a second click on a
## chip, or All, clears it. Chips wrap in a narrow panel. `empty` shows when
## nothing matches.

signal changed

const DAMAGE := ["Kinetic", "Energy"]
const REACH := ["Melee", "Ranged"]
const CLASSES := ["Engage", "Warden", "Enchanter", "Mage", "Marksman", "Fighter", "Tank", "Assassin"]

var search := LineEdit.new()
## What is chosen in each group ("" for everything).
var damage := ""
var reach := ""
var champion_class := ""
var empty := DarkRelay.label("No Voyagers Match", DarkRelay.FS_BODY, DarkRelay.TEXT_2)
## "78 Voyagers", at the end of the first row.
var count := DarkRelay.label("", DarkRelay.FS_BODY, DarkRelay.TEXT_2)

var _rows: Array[HFlowContainer] = []
var _all: Button
var _chips := {}


func _init() -> void:
	add_theme_constant_override("separation", 9)
	for i in 2:
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", 6)
		row.add_theme_constant_override("v_separation", 6)
		add_child(row)
		_rows.append(row)
	search.placeholder_text = "Search Voyagers"
	search.clear_button_enabled = true
	_rows[0].add_child(search)
	search.text_changed.connect(func(_text: String) -> void: changed.emit())
	search.text_submitted.connect(func(_text: String) -> void: search.release_focus())
	_all = _chip("All", _rows[0])
	_all.pressed.connect(clear)
	_rows[0].add_child(_bar())
	for word: String in DAMAGE:
		_group(word, &"damage", _rows[0], VoyagerDamage.COLORS[word])
	_chips.Kinetic.tooltip_text = "Voyagers whose abilities deal mostly kinetic damage"
	_chips.Energy.tooltip_text = "Voyagers whose abilities deal mostly energy damage"
	_rows[0].add_child(_bar())
	for word: String in REACH:
		_group(word, &"reach", _rows[0])
	count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_rows[0].add_child(count)
	for word: String in CLASSES:
		_group(word, &"champion_class", _rows[1], VoyagerSelectLayout.CLASS_COLORS[word])
	add_child(empty)
	empty.hide()
	set_small(false)
	_draw_chips()


## The sizes for a 1080p screen, or the smaller ones for a 720p one.
func set_small(small: bool) -> void:
	add_theme_constant_override("separation", 7 if small else 9)
	search.custom_minimum_size = Vector2(168 if small else 214, 32 if small else 36)
	search.add_theme_font_size_override("font_size", 15 if small else 16)
	count.add_theme_font_size_override("font_size", 14 if small else 15)
	for chip: Button in [_all] + _chips.values():
		chip.custom_minimum_size.y = 32 if small else 36
		chip.add_theme_font_size_override("font_size", 14 if small else 15)
		for state in ["normal", "hover", "pressed", "hover_pressed"]:
			var box: StyleBoxFlat = chip.get_theme_stylebox(state)
			box.content_margin_left = 9 if small else 12
			box.content_margin_right = box.content_margin_left


func _group(word: String, group: StringName, row: Control, dot := Color(0, 0, 0, 0)) -> void:
	var chip := _chip(word, row, dot)
	_chips[word] = chip
	chip.set_meta("group", group)
	chip.pressed.connect(_toggle.bind(word))


## Picks `word` in its group, or lets go of it.
func _toggle(word: String) -> void:
	var group: StringName = _chips[word].get_meta("group")
	set(group, "" if get(group) == word else word)
	_draw_chips()
	changed.emit()


func clear() -> void:
	damage = ""
	reach = ""
	champion_class = ""
	_draw_chips()
	changed.emit()


func _draw_chips() -> void:
	_all.set_pressed_no_signal(damage == "" and reach == "" and champion_class == "")
	for word: String in _chips:
		_chips[word].set_pressed_no_signal(word in [damage, reach, champion_class])


static func _chip(word: String, row: Control, dot := Color(0, 0, 0, 0)) -> Button:
	var chip := Button.new()
	chip.focus_mode = Control.FOCUS_NONE
	chip.text = word
	chip.toggle_mode = true
	if dot.a > 0.0:
		chip.icon = _dot(dot)
		chip.add_theme_constant_override("h_separation", 7)
	style_chip(chip)
	row.add_child(chip)
	return chip


static func _bar() -> Control:
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(7, 22)
	bar.draw.connect(func() -> void: bar.draw_rect(Rect2(3, 0, 1, bar.size.y), Color("3A4768")))
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return bar


static func _dot(color: Color) -> Texture2D:
	var img := Image.create(9, 9, false, Image.FORMAT_RGBA8)
	img.fill(color)
	for corner in [Vector2i(0, 0), Vector2i(8, 0), Vector2i(0, 8), Vector2i(8, 8)]:
		img.set_pixelv(corner, Color(color, 0.3))
	return ImageTexture.create_from_image(img)


## A filter chip: a small cut box that lights up cyan, and fills when on.
static func style_chip(chip: Button) -> void:
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		var sb := StyleBoxFlat.new()
		var on: bool = state in ["pressed", "hover_pressed"]
		sb.bg_color = VoyagerSelectLayout.TITLE if on else Color("131C30")
		sb.border_color = VoyagerSelectLayout.TITLE if on or state == "hover" else Color("3A4768")
		if state == "focus":
			sb.draw_center = false
			sb.border_color = Color(0, 0, 0, 0)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(DarkRelay.R_CTL)
		sb.corner_detail = 1
		sb.content_margin_left = 12
		sb.content_margin_right = 12
		chip.add_theme_stylebox_override(state, sb)
	chip.add_theme_font_override("font", DarkRelay.ui_font(600))
	chip.add_theme_color_override("font_color", Color("CDD5E4"))
	chip.add_theme_color_override("font_hover_color", Color.WHITE)
	chip.add_theme_color_override("font_pressed_color", Color("06121E"))
	chip.add_theme_color_override("font_hover_pressed_color", Color("06121E"))


## "78 Voyagers", or "46 Of 78" while a filter is on.
func show_count(shown: int, of: int) -> void:
	count.text = "%d Voyagers" % of if shown == of else "%d Of %d" % [shown, of]
	empty.visible = shown == 0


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


func matches(d: ChampionData) -> bool:
	var query := search.text.strip_edges()
	if not query.is_empty() and not d.display_name.containsn(query):
		return false
	if reach != "" and (reach == "Melee") != (d.attack_style() == "Melee"):
		return false
	if champion_class != "" and not champion_class in [d.champion_class, d.secondary_class]:
		return false
	return damage == "" or VoyagerDamage.of(d) == damage
