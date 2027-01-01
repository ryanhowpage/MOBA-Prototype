class_name FirstMatchSelect
extends CanvasLayer
## Voyager select for a new player's first match (core/first_matches.gd): the
## eight easy Voyagers with a line on what each does, and Start Match. Spells,
## items, talents, relic and Reactor are set for them. "Show All 78 Voyagers
## And Options" ends the plan and opens the full ChampionSelect.
##
## core/main.gd reads the same fields off this screen as off ChampionSelect.

signal confirmed(pick: ChampionData, team_size: int)
signal all_options_pressed(voyager: String)

const CARD_HEIGHT := 256.0
const COLUMNS := 4

## Voyager id picked when the screen opens ("" for the first card).
var marked := ""
var bot_champions: Array = [[], [], []]
var bot_lanes: Array = [[], [], []]
var picked_map := MatchSetup.MAP_PRIME

var _voyagers: Array[ChampionData] = []
var _cards: Array[PanelContainer] = []
var _selected := 0
var _bg := ColorRect.new()
var _root := VBoxContainer.new()
var _name := DarkRelay.title_label("", 26)
var _class := DarkRelay.label("", DarkRelay.FS_BODY)
var _how := DarkRelay.label("", DarkRelay.FS_BODY, DarkRelay.TEXT_2)
var _abilities := HBoxContainer.new()
var _start := Button.new()
var _back := Button.new()
var _all := LinkButton.new()


func _ready() -> void:
	layer = 10
	for id: String in FirstMatches.EASY:
		_voyagers.append(load("res://data/%s.tres" % id))
	_selected = maxi(0, FirstMatches.EASY.keys().find(marked))
	_build()
	_select(_selected)
	# Wrapped text knows its height a frame later.
	_layout.call_deferred()
	get_viewport().size_changed.connect(_layout)
	add_to_group("voyager_select")
	RankedClient.instance(get_tree()).overlay.bar_changed.connect(_layout)


func _build() -> void:
	_bg.color = VoyagerSelectLayout.BG
	add_child(_bg)
	_root.add_theme_constant_override("separation", 0)
	_root.theme = DarkRelay.ui_theme()
	add_child(_root)
	var pad := MarginContainer.new()
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, 24)
	pad.add_theme_constant_override("margin_top", 18)
	_root.add_child(pad)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 27)
	pad.add_child(column)

	var header := preload("res://ui/voyager_select_header.gd").new()
	header.mode_label.text = "Offline vs Bots"
	header.title.text = "Your First Match  ·  5v5  ·  %s" % MatchSetup.map_title(MatchSetup.MAP_PRIME)
	header.status.text = "Pick one of eight easy Voyagers. Everything else is set for you."
	column.add_child(header)

	var body := MarginContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side in ["left", "right"]:
		body.add_theme_constant_override("margin_" + side, 76)
	column.add_child(body)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 20)
	body.add_child(lines)
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", DarkRelay.SP_4)
	grid.add_theme_constant_override("v_separation", DarkRelay.SP_4)
	lines.add_child(grid)
	for i in _voyagers.size():
		var card := _card(_voyagers[i])
		card.gui_input.connect(_on_card_input.bind(i))
		grid.add_child(card)
		_cards.append(card)
	lines.add_child(_detail())

	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", VoyagerSelectLayout.bar_style())
	_root.add_child(bar)
	var options := HBoxContainer.new()
	options.add_theme_constant_override("separation", 14)
	bar.add_child(options)
	options.add_child(DarkRelay.label("✓ Set For You", DarkRelay.FS_SUB - 1, DarkRelay.GOOD))
	options.add_child(DarkRelay.label(FirstMatches.set_for_you(), DarkRelay.FS_BODY, DarkRelay.TEXT_2))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options.add_child(gap)
	_all.name = "AllOptions"
	_all.text = "Show All %d Voyagers And Options" % ChampionSelect.find_champions().size()
	_all.tooltip_text = "Ends the first matches plan and opens the normal Voyager select. Settings can bring it back."
	_all.underline = LinkButton.UNDERLINE_MODE_ON_HOVER
	_all.focus_mode = Control.FOCUS_NONE
	_all.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_all.add_theme_font_size_override("font_size", 16)
	_all.add_theme_color_override("font_color", DarkRelay.UI_LINE)
	_all.pressed.connect(func() -> void: all_options_pressed.emit(voyager_id()))
	options.add_child(_all)
	_start.text = "Start Match  (Enter)"
	_back.text = "Back  (Esc)"
	for b: Button in [_start, _back]:
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		VoyagerSelectLayout.style_button(b, b == _start)
		options.add_child(b)
	_start.pressed.connect(_confirm)
	_back.pressed.connect(func() -> void: LeavePrompt.go_to_menu(get_tree()))


## Splash art under a class-colored strip, with the name, the class and what
## the Voyager does in a few words.
func _card(d: ChampionData) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = "Card_" + d.display_name
	card.custom_minimum_size.y = CARD_HEIGHT
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	# The art is cut to this shape, corners included.
	var shape := StyleBoxFlat.new()
	shape.bg_color = DarkRelay.VOID
	shape.set_corner_radius_all(DarkRelay.R_CTL)
	shape.corner_detail = 1
	card.add_theme_stylebox_override("panel", shape)
	card.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var art := TextureRect.new()
	art.texture = AbilityIcons.splash(d)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SplashMotion.on(art, d)
	card.add_child(art)
	var over := VBoxContainer.new()
	over.add_theme_constant_override("separation", 0)
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(over)
	var strip := ColorRect.new()
	strip.color = VoyagerSelectLayout.class_color(d)
	strip.custom_minimum_size.y = 5
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.add_child(strip)
	var space := Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.add_child(space)
	var foot := PanelContainer.new()
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_theme_stylebox_override("panel", _fade())
	over.add_child(foot)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_child(words)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", DarkRelay.SP_2)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_child(top)
	top.add_child(DarkRelay.title_label(d.display_name, DarkRelay.FS_TITLE + 1))
	var kind := DarkRelay.label(d.champion_class, DarkRelay.FS_SMALL + 1, DarkRelay.TEXT_2)
	kind.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(kind)
	words.add_child(DarkRelay.label(FirstMatches.EASY[d.resource_path.get_file().get_basename()][0], DarkRelay.FS_BODY))
	for l: Label in words.find_children("*", "Label", true, false):
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Over the art.
	var edge := Panel.new()
	edge.name = "Edge"
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(edge)
	return card


## Dark at the foot of a card, clear at its top, so the words read over the art.
static func _fade() -> StyleBoxTexture:
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(DarkRelay.VOID, 0.0), Color(DarkRelay.VOID, 0.96), DarkRelay.VOID])
	ramp.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	var tex := GradientTexture2D.new()
	tex.gradient = ramp
	tex.width = 4
	tex.height = 64
	tex.fill_to = Vector2(0, 1)
	var box := StyleBoxTexture.new()
	box.texture = tex
	box.content_margin_left = 14
	box.content_margin_right = 14
	box.content_margin_top = 34
	box.content_margin_bottom = 10
	return box


## The picked Voyager under the cards: how to play it, and its abilities.
func _detail() -> Control:
	var box := PanelContainer.new()
	var line := StyleBoxFlat.new()
	line.bg_color = Color(DarkRelay.VOID, 0.0)
	line.border_color = DarkRelay.HULL_EDGE
	line.border_width_top = 1
	box.add_theme_stylebox_override("panel", line)
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 28)
	row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.add_child(row)
	var words := VBoxContainer.new()
	words.custom_minimum_size.x = 430
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(words)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", DarkRelay.SP_2)
	words.add_child(top)
	top.add_child(_name)
	_class.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_class)
	_how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_how.custom_minimum_size = Vector2(430, 44)
	words.add_child(_how)
	_abilities.add_theme_constant_override("separation", 26)
	_abilities.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_abilities)
	return box


func _show_detail(d: ChampionData) -> void:
	_name.text = d.display_name
	_class.text = d.champion_class
	_class.add_theme_color_override("font_color", VoyagerSelectLayout.class_color(d))
	_how.text = FirstMatches.EASY[voyager_id()][1]
	for c in _abilities.get_children():
		_abilities.remove_child(c)
		c.queue_free()
	var entries: Array = [d.passive] if d.passive != null else []
	entries.append_array(d.abilities)
	for entry in entries:
		var passive: bool = entry == d.passive
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row.tooltip_text = AbilityText.passive_text(entry) if passive else AbilityText.describe(entry)
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		row.add_child(AbilityIcons.rect(AbilityIcons.champion(d, entry), 44))
		var words := VBoxContainer.new()
		words.add_theme_constant_override("separation", 0)
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		words.add_child(DarkRelay.label("Passive" if passive else Keybinds.short_label("ability_" + entry.key.to_lower(), entry.key), DarkRelay.FS_SMALL - 1, DarkRelay.TEXT_3))
		words.add_child(DarkRelay.label(entry.display_name, DarkRelay.FS_BODY))
		row.add_child(words)
		for c: Control in row.find_children("*", "Control", true, false):
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_abilities.add_child(row)


## Laid out for 1600 x 900 and scaled to the window, like ChampionSelect.
func _layout() -> void:
	var win := get_viewport().get_visible_rect().size
	offset.y = RankedClient.instance(get_tree()).overlay.menu_room()
	win.y -= offset.y
	var k := maxf(0.01, minf(win.x / ChampionSelect.DESIGN_SIZE.x, win.y / ChampionSelect.DESIGN_SIZE.y))
	scale = Vector2(k, k)
	_root.size = win / k
	_bg.size = win / k


func voyager_id() -> String:
	return FirstMatches.EASY.keys()[_selected]


func _select(i: int) -> void:
	_selected = wrapi(i, 0, _voyagers.size())
	for c in _cards.size():
		var on := c == _selected
		var edge := StyleBoxFlat.new()
		edge.draw_center = false
		edge.border_color = DarkRelay.WARN if on else DarkRelay.HULL_EDGE
		edge.set_border_width_all(3 if on else 1)
		edge.set_corner_radius_all(DarkRelay.R_CTL)
		edge.corner_detail = 1
		(_cards[c].get_node("Edge") as Panel).add_theme_stylebox_override("panel", edge)
	_show_detail(_voyagers[_selected])


func _confirm() -> void:
	confirmed.emit(_voyagers[_selected], MatchSetup.THREE_LANE_SIZE)


func _on_card_input(event: InputEvent, i: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_select(i)
		if event.double_click:
			_confirm()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.physical_keycode:
		KEY_ESCAPE: LeavePrompt.go_to_menu(get_tree())
		KEY_LEFT: _select(_selected - 1)
		KEY_RIGHT: _select(_selected + 1)
		KEY_UP: _select(_selected - COLUMNS)
		KEY_DOWN: _select(_selected + COLUMNS)
		KEY_ENTER, KEY_KP_ENTER: _confirm()
		_: return
	get_viewport().set_input_as_handled()
