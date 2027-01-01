class_name VoyagerInfo
extends Control
## The chosen Voyager in words, down the left of Voyager select: its name large,
## who it is, its class, reach and damage, how it plays, and its passive and
## four abilities (hover one for what it does). Long descriptions step their
## text down a little so the abilities always fit above the bottom bar.

const SOFT := Color("CDD5E4")
const SHADE := Color(0.0235, 0.035, 0.0667, 0.9)

## Sizes for a 1080p screen and for a 720p one (Voyager select's two layouts).
const BIG := {name = 72, sub = 19, body = 16, small = 15, lead = 1.48, wide = 372.0, slot = 60.0, gap = 8.0, above = 12.0, under = 14.0, ability = 18, tight_body = 15, tight_slot = 54.0, tight_wide = 392.0}
const SMALL := {name = 58, sub = 17, body = 15, small = 14, lead = 1.42, wide = 318.0, slot = 50.0, gap = 4.0, above = 8.0, under = 9.0, ability = 16, tight_body = 14, tight_slot = 44.0, tight_wide = 340.0}

var small := false
## Room above the bottom bar.
var room := 600.0
var _data: ChampionData
var _name := Label.new()
var _title := Label.new()
var _class := RichTextLabel.new()
var _text := Label.new()
var _rows: Array[AbilityRow] = []


class AbilityRow extends Control:
	var icon: Texture2D
	var title := ""
	var key := ""
	var slot := 60.0
	var title_size := 18
	var key_size := 15

	func _init() -> void:
		mouse_default_cursor_shape = Control.CURSOR_HELP
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)

	func _make_custom_tooltip(for_text: String) -> Object:
		return DarkRelay.tooltip(for_text, icon)

	func _draw() -> void:
		var hot := Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position())
		var box := Rect2(0, 0, slot, slot)
		ShipBox.draw_part(get_canvas_item(), &"slot", box)
		if icon != null:
			var inside := box.grow(-4.5)
			var cut := CardArt.outline(inside, Vector4(5, 5, 5, 5))
			var uvs := PackedVector2Array()
			for p in cut:
				uvs.append((p - inside.position) / inside.size)
			draw_colored_polygon(cut, Color.WHITE, uvs, icon)
		var left := slot + 13.0
		var top := slot * 0.5
		var font := DarkRelay.display_font()
		for shadow in [true, false]:
			var at := Vector2(1, 2) if shadow else Vector2.ZERO
			draw_string(font, Vector2(left, top - 4.0) + at, title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size, SHADE if shadow else (Color("BFEBFF") if hot else DarkRelay.SIGNAL))
			draw_string(DarkRelay.ui_font(500), Vector2(left, top + key_size + 3.0) + at, key, HORIZONTAL_ALIGNMENT_LEFT, -1, key_size, SHADE if shadow else DarkRelay.TEXT_2)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name.add_theme_font_override("font", DarkRelay.display_font(true))
	_class.add_theme_font_override("normal_font", DarkRelay.display_font())
	_class.bbcode_enabled = true
	_class.scroll_active = false
	_class.autowrap_mode = TextServer.AUTOWRAP_OFF
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_color_override("font_color", SOFT)
	_text.mouse_filter = Control.MOUSE_FILTER_PASS
	for l: Control in [_name, _title, _class, _text]:
		l.add_theme_color_override("font_shadow_color", SHADE)
		l.add_theme_constant_override("shadow_offset_x", 1)
		l.add_theme_constant_override("shadow_offset_y", 2)
		if l != _text:
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(l)


## Shows `d`, or nothing when it is null.
func show_voyager(d: ChampionData) -> void:
	visible = d != null
	if d == _data or d == null:
		_data = d
		return
	_data = d
	_name.text = d.display_name
	_title.text = d.title
	var kind := VoyagerDamage.of(d)
	_class.text = "[color=#%s]%s[/color] · %s · [color=#%s]%s[/color]" % [
		VoyagerSelectLayout.class_color(d).to_html(false), d.champion_class + (" · " + d.secondary_class if d.secondary_class != "" else ""),
		d.attack_style(), VoyagerDamage.COLORS[kind].to_html(false), kind]
	_text.text = d.description
	_text.tooltip_text = d.lore
	var entries := []
	if d.passive != null:
		entries.append(d.passive)
	for a in d.abilities:
		if a != null:
			entries.append(a)
	while _rows.size() < entries.size():
		var row := AbilityRow.new()
		add_child(row)
		_rows.append(row)
	for i in _rows.size():
		var row := _rows[i]
		row.visible = i < entries.size()
		if not row.visible:
			continue
		var entry = entries[i]
		row.icon = AbilityIcons.champion(d, entry)
		row.title = entry.display_name
		if entry is PassiveData:
			row.key = "Passive"
			row.tooltip_text = "%s\n%s" % [entry.display_name, AbilityText.passive_text(entry)]
		else:
			row.key = "R · Ultimate" if entry.key == "R" else entry.key
			row.tooltip_text = AbilityText.describe(entry)
			for other in _other_forms(d, entry):
				row.tooltip_text += "\n\n" + AbilityText.describe(other)
	arrange()


## What else this ability's key does: its second form, or its drones.
static func _other_forms(d: ChampionData, a: AbilityData) -> Array:
	var others := d.brood_variants.filter(func(b: AbilityData) -> bool: return b != null and b.key == a.key)
	if a.form_variant != null:
		others.push_front(a.form_variant)
	return others


func voyager() -> ChampionData:
	return _data


## The lowest edge of what is shown, for tests.
func bottom() -> float:
	var low := 0.0
	for row in _rows:
		if row.visible:
			low = maxf(low, row.position.y + row.size.y)
	return low


func arrange() -> void:
	if _data == null:
		return
	# Roomy first; a long text then gets the smaller sizes, then fewer lines.
	for step in 3:
		if _fit(step) <= room:
			return


func _fit(step: int) -> float:
	var m: Dictionary = SMALL if small else BIG
	var tight := step > 0
	var wide: float = m.tight_wide if tight else m.wide
	var name_size: int = m.name
	var bold := DarkRelay.display_font(true)
	if _data.display_name.length() > 8:
		name_size = int(name_size * 0.74)
	while bold.get_string_size(_data.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x > wide + 30.0:
		name_size -= 2
	var y := 0.0
	_name.add_theme_font_size_override("font_size", name_size)
	# Lines are placed by their letters, not by the font's own line height.
	_name.position = Vector2(0, y - (bold.get_height(name_size) - name_size * 0.95) * 0.5)
	_name.size = Vector2(wide + 60.0, bold.get_height(name_size))
	y += name_size * 0.95 + (8.0 if not small else 8.0)
	var sub: float = m.sub * 1.3
	_title.add_theme_font_size_override("font_size", m.sub)
	_title.position = Vector2(0, y - (_title.get_theme_font("font").get_height(m.sub) - sub) * 0.5)
	_title.size = Vector2(wide, 0)
	y += sub + 3.0
	_class.add_theme_font_size_override("normal_font_size", m.sub)
	_class.position = Vector2(0, y)
	_class.size = Vector2(wide + 60.0, sub + 6.0)
	y += sub + (m.above if not tight else m.above * 0.75)
	var body: int = m.tight_body if tight else m.body
	var lead: float = body * (1.38 if tight else m.lead)
	var font := _text.get_theme_font("font")
	_text.add_theme_font_size_override("font_size", body)
	_text.add_theme_constant_override("line_spacing", roundi(lead - font.get_height(body)))
	_text.max_lines_visible = 6 if step == 2 else -1
	_text.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS if step == 2 else TextServer.OVERRUN_NO_TRIMMING
	_text.position = Vector2(0, y)
	_text.size = Vector2(wide, 0)
	var lines := _text.get_line_count()
	if step == 2:
		lines = mini(lines, 6)
	_text.size = Vector2(wide, lines * lead)
	y += lines * lead + (m.under if not tight else m.under * 0.7)
	var slot: float = m.tight_slot if tight else m.slot
	var gap: float = m.gap if not tight else (2.0 if not small else 0.0)
	for row in _rows:
		if not row.visible:
			continue
		row.slot = slot
		row.title_size = m.ability
		row.key_size = m.small
		row.position = Vector2(0, y + gap * 0.5)
		row.size = Vector2(wide * 0.72, slot)
		row.queue_redraw()
		y += slot + gap
	return y
