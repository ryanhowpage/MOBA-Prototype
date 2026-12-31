class_name ChampionHoverCard
extends PanelContainer
## The floating card champion select and the online draft show beside the
## champion under the mouse: the champion's 3D model turning on a pad
## (ChampionPreview), its name, class and description, and one of its abilities at a time.
## The mouse wheel steps through the passive, Q, W, E and R (the screen
## that owns the card forwards wheel events to cycle()). Screens where the
## plain wheel scrolls a list set `hint` to say which wheel to use.
##
## It ignores the mouse, so it never blocks the cards underneath. Read-only:
## it only displays champion data.

const WIDTH := 280.0
const PREVIEW_HEIGHT := 170.0
const COL_DIM := Color(0.72, 0.74, 0.8)
const COL_KEY_OFF := DarkRelay.TEXT_3

var preview: ChampionPreview
## How to step through the abilities, shown at the bottom of the card.
var hint := "Scroll to see each ability"
var _data: ChampionData
var _anchor_rect: Rect2
## Index into _entries() of the ability on show. Kept when the hover moves to
## another champion, so you can compare everyone's Q (or passive) quickly.
var _slot := 0

var _name: Label
var _class: Label
var _blurb: Label
var _keys: HFlowContainer
var _ability_title: Label
var _ability_body: Label
var _ability_cost: Label
var _hint: Label
## The NEW badge over the name (data/new_content.json, core/new_content.gd).
var _new_row: HBoxContainer


func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(WIDTH, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	preview = ChampionPreview.new()
	preview.custom_minimum_size = Vector2(WIDTH, PREVIEW_HEIGHT)
	box.add_child(preview)
	_new_row = HBoxContainer.new()
	_new_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_new_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_new_row.add_child(NewContent.badge(13))
	_new_row.visible = false
	box.add_child(_new_row)
	_name = _label(20)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_name)
	_class = _label(13, COL_DIM)
	_class.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_class)
	_blurb = _label(12, COL_DIM)
	_blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_blurb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_blurb.custom_minimum_size = Vector2(WIDTH, 0)
	box.add_child(_blurb)

	_keys = HFlowContainer.new()
	_keys.alignment = FlowContainer.ALIGNMENT_CENTER
	_keys.add_theme_constant_override("h_separation", 6)
	_keys.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_keys)

	_ability_title = _label(16)
	box.add_child(_ability_title)
	_ability_body = _label(13)
	_ability_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ability_body.custom_minimum_size = Vector2(WIDTH, 36)
	box.add_child(_ability_body)
	_ability_cost = _label(12, COL_DIM)
	box.add_child(_ability_cost)
	_hint = _label(11, COL_KEY_OFF)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.text = hint
	box.add_child(_hint)


func _ready() -> void:
	# Wrapping the ability text can change the height after the initial placement.
	resized.connect(_fit_card)
	get_viewport().size_changed.connect(_fit_card)


func _label(font_size: int, col := DarkRelay.SIGNAL) -> Label:
	return DarkRelay.label("", font_size, col)


## Shows `data` beside `anchor` (a card's rect on screen), or hides the card
## when `data` is null.
func show_for(data: ChampionData, anchor: Rect2) -> void:
	if data == null:
		_data = null
		visible = false
		preview.show_champion(null)
		return
	if data != _data:
		_data = data
		preview.show_champion(data)
		_name.text = data.display_name
		_new_row.visible = NewContent.is_new_voyager(data)
		_class.text = "%s · %s" % [data.class_and_style(), data.faction] if data.title == "" \
			else "%s · %s · %s" % [data.title.capitalize(), data.class_and_style(), data.faction]
		_blurb.text = data.description
		var sb := DarkRelay.panel_style(Color(data.color_tint, 0.9), 2)
		sb.bg_color = DarkRelay.HULL.darkened(0.25)
		sb.set_content_margin_all(10)
		add_theme_stylebox_override("panel", sb)
	_draw_ability()
	visible = true
	_place(anchor)


## The champion on show, or null.
func champion() -> ChampionData:
	return _data


## Steps to the next (+1) or previous (-1) ability, wrapping around.
func cycle(step: int) -> void:
	if _data == null:
		return
	var n := _entries().size()
	if n == 0:
		return
	_slot = wrapi(_slot + step, 0, n)
	_draw_ability()
	reset_size()


## The passive (when the champion has one) then the abilities in key order.
func _entries() -> Array:
	var d := _data
	return d.inspection_entries() if d != null else []


func _draw_ability() -> void:
	var entries := _entries()
	for c in _keys.get_children():
		_keys.remove_child(c)
		c.queue_free()
	if entries.is_empty():
		_ability_title.text = ""
		_ability_body.text = ""
		_ability_cost.text = ""
		return
	_slot = clampi(_slot, 0, entries.size() - 1)
	var tint: Color = _data.color_tint.lerp(DarkRelay.SIGNAL, 0.25)
	for i in entries.size():
		var k := _label(14, tint if i == _slot else COL_KEY_OFF)
		k.text = "[%s]" % _key_of(entries[i]) if i == _slot else _key_of(entries[i])
		var icon := AbilityIcons.champion(_data, entries[i])
		if icon == null:
			_keys.add_child(k)
			continue
		# Icon over its key; the one on show is bright, the rest dimmed.
		var col := VBoxContainer.new()
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_theme_constant_override("separation", 0)
		var t := AbilityIcons.rect(icon, 32)
		t.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		t.modulate = Color.WHITE if i == _slot else Color(1, 1, 1, 0.45)
		col.add_child(t)
		k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(k)
		_keys.add_child(col)
	var e = entries[_slot]
	if e is AbilityData:
		var a: AbilityData = e
		_ability_title.text = "%s  %s%s" % [_key_of(a), a.display_name, "  (ultimate)" if a.key == "R" else ""]
		_ability_body.text = AbilityText.effect(a)
		_ability_cost.text = AbilityText.cost_text(a)
	else:
		_ability_title.text = "Passive  %s" % e.display_name
		_ability_body.text = e.description
		_ability_cost.text = "Cooldown %s s" % AbilityText._n(e.cooldown) if e.cooldown > 0.0 else ""
	_ability_title.add_theme_color_override("font_color", tint)
	_hint.text = "%s  (%d / %d)" % [hint, _slot + 1, entries.size()]


func _key_of(e) -> String:
	if e is AbilityData:
		if e.brood_slot > 0:
			return e.key + str(e.brood_slot)
		if e.form_label != "":
			return "%s %s" % [e.form_label, e.key]
		for base in _data.abilities:
			if base != null and base.form_variant == e:
				return "Jarvis " + e.key if e.kind in SharkbiteKit.KINDS else "C" + e.key
		return e.key
	return "Passive"


## Beside the anchor: on its right, or its left near the screen edge.
func _place(anchor: Rect2) -> void:
	_anchor_rect = anchor
	reset_size()
	_fit_card()


func _fit_card() -> void:
	if not visible or not is_inside_tree():
		return
	var screen := get_viewport().get_visible_rect().size
	var fit := (screen - Vector2(16, 16)) / size.max(Vector2.ONE)
	scale = Vector2.ONE * clampf(minf(fit.x, fit.y), 0.01, 1.0)
	var sz := size * scale
	var anchor := _anchor_rect
	var x := anchor.end.x + 8.0
	if x + sz.x > screen.x - 8.0:
		x = anchor.position.x - sz.x - 8.0
	var y := clampf(anchor.get_center().y - sz.y * 0.5, 8.0, maxf(8.0, screen.y - sz.y - 8.0))
	global_position = Vector2(clampf(x, 8.0, maxf(8.0, screen.x - sz.x - 8.0)), y)
