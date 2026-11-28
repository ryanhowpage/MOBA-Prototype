class_name SpellPicker
extends VBoxContainer
## The utility spell row on champion select and in the online draft: your two
## spells (D and F) and a button for every spell in the pool. Click D or F to
## choose which key the next spell goes on, then click a spell; clicking the
## spell already on the other key swaps them. The pair suggested for the
## picked champion's class (the bots' default) is shown as a hint, with a
## button to take it. Read-only: it reports the pick through `changed`.

signal changed(ids: Array)

const COL_DIM := Color(0.72, 0.74, 0.8)
const COL_KEY := Color(1.0, 0.85, 0.35)

## Spell buttons per row (10 = one row; the online draft uses 5).
var columns := 10
## Width of each spell button.
var button_width := 112.0
## Put the suggestion on its own line under D and F (for narrow columns).
var hint_below := false
## The two spell ids, D then F.
var ids: Array = []
## Class whose bot pair is suggested.
var champion_class := ""

var _slot_buttons: Array = []
var _spell_buttons := {}
var _hint: Label
var _use_hint: Button
var _active_slot := 0


func _ready() -> void:
	add_theme_constant_override("separation", 4)
	if ids.is_empty():
		ids = Spells.default_ids(champion_class)
	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_theme_constant_override("separation", 8)
	add_child(top)
	top.add_child(_label("Spells", 16, Color.WHITE))
	for i in Spells.KEYS.size():
		var b := Button.new()
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(150, 0)
		b.add_theme_font_size_override("font_size", 14)
		b.tooltip_text = "Click, then pick a spell for %s" % Spells.KEYS[i]
		b.pressed.connect(_set_active_slot.bind(i))
		top.add_child(b)
		_slot_buttons.append(b)
	var hint_row := top
	if hint_below:
		hint_row = HBoxContainer.new()
		hint_row.alignment = BoxContainer.ALIGNMENT_CENTER
		hint_row.add_theme_constant_override("separation", 8)
		add_child(hint_row)
	_hint = _label("", 13, COL_DIM)
	hint_row.add_child(_hint)
	_use_hint = Button.new()
	_use_hint.text = "Use suggested"
	_use_hint.focus_mode = Control.FOCUS_NONE
	_use_hint.add_theme_font_size_override("font_size", 13)
	_use_hint.pressed.connect(func() -> void: _set_ids(Spells.default_ids(champion_class)))
	hint_row.add_child(_use_hint)

	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	var center := CenterContainer.new()
	center.add_child(grid)
	add_child(center)
	for s in Spells.all():
		var b := Button.new()
		b.text = s.display_name
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(button_width, 0)
		b.add_theme_font_size_override("font_size", 13)
		b.add_theme_color_override("font_pressed_color", s.color)
		b.add_theme_color_override("font_hover_pressed_color", s.color.lightened(0.2))
		b.tooltip_text = Spells.describe(s)
		b.icon = AbilityIcons.spell(s)
		b.add_theme_constant_override("icon_max_width", 26)
		b.pressed.connect(_choose.bind(s.id))
		grid.add_child(b)
		_spell_buttons[s.id] = b
	_refresh()


## Shows `new_ids` (from the game or the server) without reporting a change.
func show_ids(new_ids: Array) -> void:
	var clean := Spells.checked_ids(new_ids, ids)
	if clean == ids:
		return
	ids = clean
	_refresh()


## Sets which class's pair is suggested.
func set_class(cls: String) -> void:
	if cls == champion_class:
		return
	champion_class = cls
	_refresh()


func _set_active_slot(i: int) -> void:
	_active_slot = i
	_refresh()


## Puts spell `id` on the active key (swapping if it's on the other key),
## then makes the other key active.
func _choose(id: String) -> void:
	var next := ids.duplicate()
	var at := next.find(id)
	if at >= 0 and at != _active_slot:
		next[at] = next[_active_slot]
	next[_active_slot] = id
	_active_slot = (_active_slot + 1) % Spells.KEYS.size()
	_set_ids(next)


func _set_ids(new_ids: Array) -> void:
	var clean := Spells.checked_ids(new_ids, ids)
	var was := ids
	ids = clean
	_refresh()
	if clean != was:
		changed.emit(ids.duplicate())


func _refresh() -> void:
	if _hint == null:
		return
	for i in _slot_buttons.size():
		var s := Spells.by_id(ids[i]) if i < ids.size() else null
		_slot_buttons[i].text = "%s: %s" % [Spells.KEYS[i], s.display_name if s != null else "?"]
		_slot_buttons[i].icon = AbilityIcons.spell(s)
		_slot_buttons[i].add_theme_constant_override("icon_max_width", 26)
		_slot_buttons[i].button_pressed = i == _active_slot
		_slot_buttons[i].add_theme_color_override("font_color", s.color if s != null else COL_DIM)
		_slot_buttons[i].add_theme_color_override("font_pressed_color", (s.color if s != null else COL_DIM).lightened(0.25))
	var suggested := Spells.default_ids(champion_class)
	for id in _spell_buttons:
		var b: Button = _spell_buttons[id]
		var on := ids.has(id)
		b.button_pressed = on
		var s := Spells.by_id(id)
		b.text = ("%s: " % Spells.KEYS[ids.find(id)] if on else "") + s.display_name
	var names: Array = suggested.map(func(x): return Spells.by_id(x).display_name)
	_hint.text = "Suggested%s: %s" % [(" for " + champion_class) if champion_class != "" else "", " + ".join(names)]
	_use_hint.disabled = suggested == ids


func _label(text: String, font_size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
