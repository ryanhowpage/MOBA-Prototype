class_name PracticeMeter
extends PanelContainer
## The Practice Range damage meter, docked on the right (ui/practice_panel.gd
## owns it; Shift+F4 or Game > Show Damage Meter shows and hides it).
##
## Views: Last Combo (your hits since the last 3 s pause), Last 10 s,
## Session (since Reset) and Taken (damage you took). Each shows total, DPS,
## the time it covers and healing plus shielding, a Kinetic / Energy / True
## split bar, one row per source (ability icon, name, hits, a bar colored by
## damage type, damage and share) and a DPS graph. Compact hides the rows and
## the graph. The numbers come from PracticeLog's view_* methods
## (core/practice_log.gd).

const WIDTH := 440.0
const REFRESH := 0.25
const ROW_ICON := 28.0
const MAX_ROWS := 9
const VIEWS := [["combo", "Last Combo"], ["recent", "Last 10 s"], ["session", "Session"], ["taken", "Taken"]]

## Shown, view and compact mode, remembered across reloads.
static var shown := true
static var view := "combo"
static var compact := false

var practice = null
var panel = null
var _tiles := {}
var _split: _Bars
var _legend: Label
var _rows: VBoxContainer
var _spark: _Spark
var _view_buttons := {}
var _compact_button: Button
var _empty: Label
var _refresh := 0.0


func _ready() -> void:
	name = "PracticeMeter"
	add_theme_stylebox_override("panel", DarkRelay.window_style())
	custom_minimum_size.x = WIDTH
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, DarkRelay.SP_3)
	add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DarkRelay.SP_2)
	margin.add_child(col)

	var head := HBoxContainer.new()
	col.add_child(head)
	var title := DarkRelay.title_label("Damage Meter", DarkRelay.FS_SUB, DarkRelay.UI_LINE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(_button("Reset", func() -> void:
		if practice != null:
			practice.meter.reset()
		_refresh = 0.0))
	_compact_button = _button("Compact", func() -> void:
		compact = not compact
		_apply_compact())
	head.add_child(_compact_button)
	head.add_child(_button("X", func() -> void:
		if panel != null:
			panel.set_meter_shown(false)
		else:
			visible = false))

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", DarkRelay.SP_1)
	col.add_child(tabs)
	var group := ButtonGroup.new()
	for v in VIEWS:
		var b := _button(v[1], func() -> void:
			view = v[0]
			_refresh = 0.0)
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = v[0] == view
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.add_child(b)
		_view_buttons[v[0]] = b

	var tiles := GridContainer.new()
	tiles.columns = 4
	tiles.add_theme_constant_override("h_separation", DarkRelay.SP_1)
	col.add_child(tiles)
	for t in [["total", "Total"], ["dps", "DPS"], ["time", "Time"], ["support", "Heal + Shield"]]:
		var box := PanelContainer.new()
		box.add_theme_stylebox_override("panel", DarkRelay.inset_style(DarkRelay.R_CHIP))
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		box.add_child(v)
		var num := DarkRelay.title_label("0", DarkRelay.FS_SUB, DarkRelay.HEAL_TEXT if t[0] == "support" else DarkRelay.SIGNAL)
		v.add_child(num)
		v.add_child(DarkRelay.caps_label(t[1]))
		tiles.add_child(box)
		_tiles[t[0]] = num

	_split = _Bars.new()
	_split.custom_minimum_size = Vector2(0, 8)
	col.add_child(_split)
	_legend = DarkRelay.label("", DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	_legend.clip_text = true
	col.add_child(_legend)
	_empty = DarkRelay.label("Hit a dummy, a bot or a minion to fill the meter.", DarkRelay.FS_SMALL, DarkRelay.TEXT_3)
	col.add_child(_empty)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", DarkRelay.SP_1)
	col.add_child(_rows)
	_spark = _Spark.new()
	_spark.custom_minimum_size = Vector2(0, 44)
	col.add_child(_spark)
	_apply_compact()
	_place()
	get_viewport().size_changed.connect(_place)
	_update()


func _place() -> void:
	var w := get_viewport().get_visible_rect().size.x
	position = Vector2(w - WIDTH - 10.0, 108)


var _key_version := Keybinds.version
var _hide_button: Button


func _process(delta: float) -> void:
	if _key_version != Keybinds.version:
		_key_version = Keybinds.version
		_hide_button.tooltip_text = "Hide the meter. Key: %s" % Keybinds.labels("practice_meter")
	_refresh -= delta
	if _refresh <= 0.0 and visible:
		_refresh = REFRESH
		_update()


func _apply_compact() -> void:
	_compact_button.text = "Full" if compact else "Compact"
	_compact_button.tooltip_text = "Show the rows and the graph" if compact else "Hide the rows and the graph"
	_rows.visible = not compact
	_spark.visible = not compact
	reset_size()


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	if text == "X":
		_hide_button = b
	b.tooltip_text = {
		"Reset": "Clear the meter",
		"X": "Hide the meter. Key: %s" % Keybinds.labels("practice_meter"),
	}.get(text, "")
	b.custom_minimum_size.y = DarkRelay.H_SM
	b.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	b.pressed.connect(cb)
	return b


# --------------------------------------------------------------- update

func _update() -> void:
	if practice == null or practice.meter == null:
		return
	var m = practice.meter
	var has_views: bool = m.has_method("view_rows")
	var rows: Array = m.view_rows(view) if has_views else m.sorted_rows()
	var total: float = m.view_total(view) if has_views else m.total_damage
	var secs: float = m.view_seconds(view) if has_views else m.fight_seconds()
	var dps: float = m.view_dps(view) if has_views else m.dps_total()
	var support: float = m.view_heal_shield(view) if has_views else m.total_heal + m.total_shield
	var split: Dictionary = m.view_split(view) if has_views else {}
	_tiles.total.text = PracticePanel._thousands(roundi(total))
	_tiles.dps.text = PracticePanel._thousands(roundi(dps))
	_tiles.time.text = "%.1f s" % secs
	_tiles.support.text = PracticePanel._thousands(roundi(support))
	var k := float(split.get("kinetic", 0.0))
	var e := float(split.get("energy", 0.0))
	var t := float(split.get("true", 0.0))
	var sum := k + e + t
	_split.parts = [[k, DarkRelay.KINETIC_TEXT], [e, DarkRelay.ENERGY_TEXT], [t, DarkRelay.TRUE_TEXT]] if sum > 0.0 else []
	_split.queue_redraw()
	var target: String = m.view_target(view) if has_views else ""
	if sum > 0.0:
		_legend.text = "Kinetic %d%%   Energy %d%%   True %d%%%s" % [roundi(k / sum * 100.0), roundi(e / sum * 100.0), roundi(t / sum * 100.0),
			("   %s: %s" % ["From" if view == "taken" else "Target", target]) if target != "" else ""]
	else:
		_legend.text = ""
	_empty.visible = rows.is_empty()
	if not compact:
		_fill_rows(rows, total)
		_spark.values = m.view_series(view, 40) if has_views else PackedFloat32Array()
		_spark.queue_redraw()


func _fill_rows(rows: Array, total: float) -> void:
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	var top := 0.0
	for pair in rows:
		top = maxf(top, float(pair[1].get("damage", 0.0)))
	for i in mini(rows.size(), MAX_ROWS):
		var label: String = rows[i][0]
		var r: Dictionary = rows[i][1]
		var dmg := float(r.get("damage", 0.0))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", DarkRelay.SP_2)
		var icon := _icon(label)
		if icon != null:
			row.add_child(AbilityIcons.rect(icon, ROW_ICON))
		else:
			var chip := DarkRelay.label(_short(label), DarkRelay.FS_MICRO, DarkRelay.TEXT_2)
			chip.custom_minimum_size = Vector2(ROW_ICON, ROW_ICON)
			chip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			chip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			chip.add_theme_stylebox_override("normal", DarkRelay.inset_style(DarkRelay.R_CHIP))
			row.add_child(chip)
		var mid := VBoxContainer.new()
		mid.add_theme_constant_override("separation", 2)
		mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var line := HBoxContainer.new()
		var name_l := DarkRelay.label(label, DarkRelay.FS_SMALL, DarkRelay.SIGNAL)
		name_l.clip_text = true
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(name_l)
		var hits := int(r.get("hits", 0))
		var crits := int(r.get("crits", 0))
		var sub := "%d hit%s" % [hits, "" if hits == 1 else "s"]
		if crits > 0:
			sub += " · %d crit%s" % [crits, "" if crits == 1 else "s"]
		var support := float(r.get("heal", 0.0)) + float(r.get("shield", 0.0))
		if support > 0.0:
			sub += " · +%d" % roundi(support)
		line.add_child(DarkRelay.label(sub, DarkRelay.FS_MICRO, DarkRelay.TEXT_3))
		mid.add_child(line)
		var bar := _Bars.new()
		bar.custom_minimum_size = Vector2(0, 5)
		bar.fill = dmg / top if top > 0.0 else 0.0
		var k := float(r.get("kinetic", 0.0))
		var e := float(r.get("energy", 0.0))
		var t := float(r.get("true", 0.0))
		bar.parts = [[k, DarkRelay.KINETIC_TEXT], [e, DarkRelay.ENERGY_TEXT], [t, DarkRelay.TRUE_TEXT]] if k + e + t > 0.0 \
			else [[1.0, DarkRelay.UI_LINE]]
		mid.add_child(bar)
		row.add_child(mid)
		var d := DarkRelay.title_label(PracticePanel._thousands(roundi(dmg)) if dmg > 0.0 else "-", DarkRelay.FS_BODY, DarkRelay.SIGNAL)
		d.custom_minimum_size.x = 58
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(d)
		var pct := DarkRelay.label("%d%%" % roundi(dmg / total * 100.0) if total > 0.0 else "", DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
		pct.custom_minimum_size.x = 38
		pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(pct)
		_rows.add_child(row)


## Two letters for a row with no icon (basic attacks, items, pets, minions).
static func _short(label: String) -> String:
	if label.begins_with("Basic"):
		return "AA"
	if label.begins_with("Pet"):
		return "PET"
	if label.begins_with("Passive"):
		return "P+"
	if label.begins_with("Item"):
		return "IT"
	return label.substr(0, 2).to_upper()


## The icon for a meter row: the ability ("Q: ..."), utility spell ("Spell: ...")
## or item active ("Item: ...") it names, or null (basic attacks, pet, other).
func _icon(label: String) -> Texture2D:
	if view == "taken":
		return null
	var p = practice.player if practice != null else null
	if p == null or not is_instance_valid(p) or p.data == null:
		return null
	var colon := label.find(": ")
	if colon < 0:
		return null
	var head := label.substr(0, colon)
	var rest := label.substr(colon + 2)
	if head == "Spell":
		for sp in p.spells:
			if sp != null and sp.display_name == rest:
				return AbilityIcons.spell(sp)
		return null
	if head == "Item":
		if p.inventory != null:
			for it in p.inventory.active_items():
				if it.display_name == rest:
					return it.icon
		return null
	var a = p.base_abilities.get(head) if p.base_abilities.has(head) else p.abilities.get(head)
	return AbilityIcons.champion(p.data, a) if a != null else null


## A rounded bar split into colored parts ([amount, color] each), filling
## `fill` of its width.
class _Bars extends Control:
	var parts: Array = []
	var fill := 1.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, DarkRelay.INSET)
		var sum := 0.0
		for p in parts:
			sum += float(p[0])
		if sum <= 0.0:
			return
		var x := 0.0
		var w := size.x * clampf(fill, 0.0, 1.0)
		for p in parts:
			var pw := w * float(p[0]) / sum
			if pw > 0.0:
				draw_rect(Rect2(x, 0, pw, size.y), p[1])
			x += pw


## The DPS graph: a filled line over the view's time span.
class _Spark extends Control:
	var values := PackedFloat32Array()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), DarkRelay.INSET)
		draw_string(DarkRelay.ui_font(700), Vector2(8, 13), "DPS OVER TIME", HORIZONTAL_ALIGNMENT_LEFT, -1, DarkRelay.FS_MICRO, DarkRelay.TEXT_3)
		if values.size() < 2:
			return
		var top := 0.0
		for v in values:
			top = maxf(top, v)
		if top <= 0.0:
			return
		var pts := PackedVector2Array()
		var n := values.size()
		for i in n:
			pts.append(Vector2(size.x * i / float(n - 1), size.y - 3.0 - (size.y - 16.0) * values[i] / top))
		var poly := pts.duplicate()
		poly.append(Vector2(size.x, size.y))
		poly.append(Vector2(0, size.y))
		draw_colored_polygon(poly, Color(DarkRelay.UI_LINE, 0.15))
		draw_polyline(pts, DarkRelay.UI_LINE, 2.0, true)
