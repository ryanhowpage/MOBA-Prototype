class_name ChampionBrowser
extends Control
## The main menu's Champions screen: browse every champion outside a match.
##
## A scrolling list on the left (every ChampionData in res://data/, found the
## same way as champion select, so a new champion appears here as soon as its
## .tres file exists) and, for the champion picked, its 3D model turning on a
## pad (ChampionPreview), name, title, class, faction and story role, base
## stats, lore, how it plays, its passive and Q / W / E / R with every rank's numbers
## (AbilityText, the same text the in-match tooltips use), and its talents
## (the two choices at each talent level; the ones that change the ability on
## show are listed under it too), then the full backstory.
##
## Click a name or press Up / Down to change Voyager. Left / Right, the
## ability keys above the ability text, or Shift + mouse wheel (as on the
## champion select hover card) step through the abilities. The class filter
## narrows the list. Esc or Back closes the screen (`closed`).
##
## Fits a 1280x720 window and grows with larger ones: the list and the model
## take more room, and long text scrolls inside the detail panel.
## Read-only: it only displays champion data.

signal closed

const LIST_WIDTH := 260.0
const COL_DIM := Color(0.72, 0.74, 0.8)
const COL_KEY_OFF := DarkRelay.TEXT_3
const ALL_CLASSES := "All Classes"

var _champions: Array = []
## Indices into _champions of the rows the class filter shows.
var _shown: Array = []
var _rows: Array = []
var _selected := 0
## Index into _entries() of the ability on show. Kept when the champion
## changes, so you can compare everyone's Q (or passive) quickly.
var _slot := 0

var _filter: OptionButton
var _count: Label
var _list_scroll: ScrollContainer
var _list: VBoxContainer
var _detail_panel: PanelContainer
var _identity: VBoxContainer
var _preview: ChampionPreview
var _name: Label
var _title: Label
var _class: Label
var _stats: GridContainer
var _text_scroll: ScrollContainer
var _all_bonds: Array
var _bonds: Label
var _lore: Label
var _backstory: Label
var _blurb: Label
var _keys: HFlowContainer
var _ability_panel: PanelContainer
var _ability_title: Label
var _ability_icon: TextureRect
var _ability_body: Label
var _ability_cost: Label
var _hint: Label
## Every ability at a glance, one short line each, under the one on show.
var _overview: VBoxContainer
## The champion's talent tiers, two options each.
var _talents: VBoxContainer
var _back: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_champions = ChampionSelect.find_champions()
	_all_bonds = Synergies.load_all()
	_build()
	_apply_filter()
	_layout.call_deferred()
	get_viewport().size_changed.connect(_layout)


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = DarkRelay.VOID
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	margin.add_child(col)

	# Header: Back, title, class filter, count.
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	col.add_child(head)
	_back = Button.new()
	_back.text = "Back  (Esc)"
	_back.custom_minimum_size = Vector2(140, 40)
	_back.add_theme_font_size_override("font_size", DarkRelay.FS_SUB)
	_back.focus_mode = Control.FOCUS_NONE
	_back.pressed.connect(close)
	head.add_child(_back)
	var title := _label("Voyagers", 32, DarkRelay.UI_LINE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	_filter = OptionButton.new()
	_filter.custom_minimum_size = Vector2(190, 40)
	_filter.focus_mode = Control.FOCUS_NONE
	_filter.add_item(ALL_CLASSES)
	for c in _classes():
		_filter.add_item(c)
	_filter.item_selected.connect(func(_i: int) -> void: _apply_filter())
	head.add_child(_filter)
	_count = _label("", 15, COL_DIM)
	_count.custom_minimum_size = Vector2(130, 0)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(_count)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	col.add_child(body)

	# Left: the champion list.
	var list_panel := PanelContainer.new()
	list_panel.custom_minimum_size = Vector2(LIST_WIDTH, 0)
	var lp := DarkRelay.panel_style(Color(DarkRelay.HULL_EDGE, 0.9))
	lp.set_content_margin_all(6)
	list_panel.add_theme_stylebox_override("panel", lp)
	body.add_child(list_panel)
	_list_scroll = ScrollContainer.new()
	_list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_panel.add_child(_list_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 4)
	_list_scroll.add_child(_list)
	for i in _champions.size():
		var row := _make_row(i, _champions[i])
		_list.add_child(row)
		_rows.append(row)

	# Right: the champion on show.
	_detail_panel = PanelContainer.new()
	_detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(_detail_panel)
	var detail := HBoxContainer.new()
	detail.add_theme_constant_override("separation", 18)
	_detail_panel.add_child(detail)

	_identity = VBoxContainer.new()
	_identity.add_theme_constant_override("separation", 4)
	detail.add_child(_identity)
	_preview = ChampionPreview.new()
	_preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_preview.custom_minimum_size = Vector2(0, 260)
	_identity.add_child(_preview)
	_name = _label("", 30)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_identity.add_child(_name)
	_title = _label("", 16, COL_DIM)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_identity.add_child(_title)
	_class = _label("", 15)
	_class.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_identity.add_child(_class)
	var stats_center := CenterContainer.new()
	_identity.add_child(stats_center)
	_stats = GridContainer.new()
	_stats.columns = 4
	_stats.add_theme_constant_override("h_separation", 12)
	_stats.add_theme_constant_override("v_separation", 2)
	stats_center.add_child(_stats)

	# Text column; scrolls when lore and ability text outgrow a short window.
	_text_scroll = ScrollContainer.new()
	_text_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	detail.add_child(_text_scroll)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 6)
	_text_scroll.add_child(text)
	text.add_child(_heading("Lore"))
	_lore = _wrapped(15)
	text.add_child(_lore)
	text.add_child(_heading("How it plays"))
	_blurb = _wrapped(15, COL_DIM)
	text.add_child(_blurb)
	text.add_child(_heading("Abilities"))
	_keys = HFlowContainer.new()
	_keys.add_theme_constant_override("h_separation", 6)
	text.add_child(_keys)
	_ability_panel = PanelContainer.new()
	text.add_child(_ability_panel)
	var ab := VBoxContainer.new()
	ab.add_theme_constant_override("separation", 6)
	_ability_panel.add_child(ab)
	var ability_head := HBoxContainer.new()
	ability_head.add_theme_constant_override("separation", 12)
	ab.add_child(ability_head)
	_ability_icon = AbilityIcons.rect(null, 64)
	ability_head.add_child(_ability_icon)
	_ability_title = _label("", 20)
	_ability_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ability_head.add_child(_ability_title)
	_ability_body = _wrapped(15)
	_ability_body.custom_minimum_size.y = 64
	ab.add_child(_ability_body)
	_ability_cost = _label("", 14, COL_DIM)
	ab.add_child(_ability_cost)
	_hint = _label("Left / Right or Shift + scroll to see each ability.  Up / Down to change Voyager.", 12, COL_KEY_OFF)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(_hint)
	text.add_child(_heading("All abilities"))
	_overview = VBoxContainer.new()
	_overview.add_theme_constant_override("separation", 6)
	text.add_child(_overview)
	text.add_child(_heading("Talents"))
	_talents = VBoxContainer.new()
	_talents.add_theme_constant_override("separation", 6)
	text.add_child(_talents)
	text.add_child(_heading("Bonds"))
	_bonds = _wrapped(15, COL_DIM)
	text.add_child(_bonds)
	text.add_child(_heading("Backstory"))
	_backstory = _wrapped(15, COL_DIM)
	text.add_child(_backstory)


## Every champion class in the roster, sorted.
func _classes() -> Array:
	var out := []
	for d in _champions:
		if not out.has(d.champion_class):
			out.append(d.champion_class)
	out.sort()
	return out


func _make_row(i: int, d: ChampionData) -> PanelContainer:
	var row := PanelContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	row.gui_input.connect(_on_row_input.bind(i))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(line)
	var swatch := VoyagerSwatch.of(d)
	swatch.custom_minimum_size = Vector2(6, 0)
	line.add_child(swatch)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", 0)
	names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(names)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 6)
	name_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_row.add_child(_label(d.display_name, 17))
	if NewContent.is_new_voyager(d):
		var pill := NewContent.badge(11)
		pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		name_row.add_child(pill)
		row.tooltip_text = NewContent.tag("New Voyager: %s" % d.display_name, true)
	names.add_child(name_row)
	names.add_child(_label("%s · %s" % [d.class_and_style(), d.faction], 12, COL_DIM))
	return row


func _label(text: String, font_size: int, col := DarkRelay.SIGNAL) -> Label:
	return DarkRelay.label(text, font_size, col)


func _wrapped(font_size: int, col := DarkRelay.SIGNAL) -> Label:
	var l := _label("", font_size, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _heading(text: String) -> Label:
	var l := _label(text.to_upper(), 13, DarkRelay.UI_LINE)
	return l


## Sizes the model column to the window: about a third of the detail panel,
## from 300 px at 1280x720 up to 520 px on big screens.
func _layout() -> void:
	if _identity == null:
		return
	var win: Vector2 = get_viewport().get_visible_rect().size
	var detail_w := win.x - 40.0 - LIST_WIDTH - 14.0
	_identity.custom_minimum_size.x = clampf(detail_w * 0.36, 300.0, 520.0)
	_preview.custom_minimum_size.y = clampf(win.y * 0.4, 240.0, 520.0)


# ------------------------------------------------------------ selection

## Shows the rows of the class picked in the filter, keeping the champion
## on show if it is still listed.
func _apply_filter() -> void:
	var cls := _filter.get_item_text(_filter.selected) if _filter.selected >= 0 else ALL_CLASSES
	_shown.clear()
	for i in _champions.size():
		var ok: bool = cls == ALL_CLASSES or _champions[i].champion_class == cls
		_rows[i].visible = ok
		if ok:
			_shown.append(i)
	_count.text = "%d Voyager%s" % [_shown.size(), "" if _shown.size() == 1 else "s"]
	if _shown.is_empty():
		return
	select(_selected if _shown.has(_selected) else _shown[0])


## Shows champion `i` (an index into champions()).
func select(i: int) -> void:
	if i < 0 or i >= _champions.size():
		return
	_selected = i
	for r in _rows.size():
		_style_row(r, r == i)
	var d: ChampionData = _champions[i]
	_preview.show_champion(d)
	_name.text = d.display_name
	_title.text = d.title.capitalize() if d.title != "" else ""
	_title.visible = d.title != ""
	var fc: Color = ChampionSelect.FACTION_COLORS.get(d.faction, COL_DIM)
	_class.text = "%s  ·  %s" % [d.class_and_style(), d.faction]
	if d.story_role != "":
		_class.text += "  ·  " + d.story_role
	_class.add_theme_color_override("font_color", fc.lerp(DarkRelay.SIGNAL, 0.35))
	_lore.text = d.lore if d.lore != "" else "No records on file."
	_backstory.text = d.backstory if d.backstory != "" else "No records on file."
	_blurb.text = d.description
	var lines := PackedStringArray()
	for bond in _all_bonds:
		if SynergyData._same(d, bond.champion_a) or SynergyData._same(d, bond.champion_b):
			var partner: ChampionData = bond.champion_b if SynergyData._same(d, bond.champion_a) else bond.champion_a
			lines.append("%s (with %s)" % [bond.display_name, partner.display_name])
	lines.sort()
	_bonds.text = "\n".join(lines) if not lines.is_empty() else "None yet"
	_fill_stats(d)
	var sb := DarkRelay.panel_style(Color(d.color_tint, 0.9), 2)
	sb.bg_color = DarkRelay.HULL.darkened(0.3)
	sb.set_content_margin_all(14)
	_detail_panel.add_theme_stylebox_override("panel", sb)
	_draw_ability()
	_list_scroll.ensure_control_visible.call_deferred(_rows[i])


func _style_row(r: int, on: bool) -> void:
	var d: ChampionData = _champions[r]
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(d.color_tint, 0.22) if on else Color(DarkRelay.HULL, 0.6)
	sb.border_color = Color(d.color_tint, 0.95) if on else Color(DarkRelay.HULL_EDGE, 0.6)
	sb.set_border_width_all(2 if on else 1)
	sb.set_corner_radius_all(DarkRelay.R_CHIP)
	sb.corner_detail = 1
	sb.set_content_margin_all(6)
	_rows[r].add_theme_stylebox_override("panel", sb)


func _fill_stats(d: ChampionData) -> void:
	for c in _stats.get_children():
		_stats.remove_child(c)
		c.queue_free()
	var ranged := "Melee" if d.attack_style() == "Melee" else "%s m" % AbilityText._n(d.attack_range)
	var pairs := [
		["Health", str(int(d.max_hp))], ["Mana", str(int(d.max_mana)) if d.max_mana > 0.0 else "None"],
		["Attack", str(int(d.attack_damage))], ["Range", ranged],
		["Kinetic Resist", str(int(d.armor))], ["Energy Resist", str(int(d.energy_resist))],
		["Speed", AbilityText._n(d.move_speed)], ["Damage", damage_profile(d)],
	]
	for p in pairs:
		_stats.add_child(_label(p[0], 13, COL_DIM))
		_stats.add_child(_label(p[1], 14))


## "Kinetic", "Energy" or "Mixed": what the champion's abilities mostly deal
## (auto-attacks are kinetic), so players know whether armor or energy resist
## stops them.
static func damage_profile(d: ChampionData) -> String:
	var share := d.energy_damage_share()
	if share >= 0.55:
		return "Energy"
	if share <= 0.3:
		return "Kinetic"
	return "Mixed"


## The champion on show.
func champion() -> ChampionData:
	return _champions[_selected] if _selected < _champions.size() else null


## Every champion the screen lists, sorted by name.
func champions() -> Array:
	return _champions


## Steps to the next (+1) or previous (-1) listed champion, wrapping around.
func step_champion(step: int) -> void:
	if _shown.is_empty():
		return
	var at := _shown.find(_selected)
	select(_shown[wrapi(at + step, 0, _shown.size())])


# ------------------------------------------------------------ abilities

## The passive (when the champion has one) then the abilities in key order.
func _entries() -> Array:
	var d := champion()
	return d.inspection_entries() if d != null else []


## Steps to the next (+1) or previous (-1) ability, wrapping around.
func cycle(step: int) -> void:
	var n := _entries().size()
	if n == 0:
		return
	_slot = wrapi(_slot + step, 0, n)
	_draw_ability()


## The ability (AbilityData) or passive (PassiveData) on show.
func shown_entry():
	var entries := _entries()
	return entries[_slot] if _slot < entries.size() else null


func _show_slot(i: int) -> void:
	_slot = i
	_draw_ability()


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
	var d := champion()
	var tint: Color = d.color_tint.lerp(DarkRelay.SIGNAL, 0.25)
	for i in entries.size():
		var b := Button.new()
		b.text = _key_of(entries[i])
		b.toggle_mode = true
		b.button_pressed = i == _slot
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(44 if entries[i] is AbilityData else 82, 34)
		var icon := AbilityIcons.champion(d, entries[i])
		if icon != null:
			# Icon above the key.
			b.icon = icon
			b.expand_icon = true
			b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
			b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			b.custom_minimum_size = Vector2(64, 74)
		b.add_theme_font_size_override("font_size", DarkRelay.FS_BODY)
		b.add_theme_color_override("font_pressed_color", tint)
		b.add_theme_color_override("font_color", COL_KEY_OFF)
		b.tooltip_text = entries[i].display_name
		b.pressed.connect(_show_slot.bind(i))
		_keys.add_child(b)
	var e = entries[_slot]
	_ability_icon.texture = AbilityIcons.champion(d, e)
	_ability_icon.visible = _ability_icon.texture != null
	if e is AbilityData:
		var a: AbilityData = e
		_ability_title.text = "%s  %s%s" % [_key_of(a), a.display_name, "  (ultimate)" if a.key == "R" else ""]
		_ability_body.text = AbilityText.effect(a)
		for line in _talent_lines_for(_talent_key(a)):
			_ability_body.text += "\n" + line
		_ability_cost.text = AbilityText.cost_text(a, 0, d.resource_kind == "mana" and d.max_mana > 0.0)
	else:
		_ability_title.text = "Passive  %s" % e.display_name
		var dmg_line := AbilityText.passive_damage_line(e)
		_ability_body.text = AbilityText.passive_text(e) + ("\n" + dmg_line if dmg_line != "" else "")
		_ability_cost.text = "Cooldown %s s" % AbilityText._n(e.cooldown) if e.cooldown > 0.0 else ""
	_ability_title.add_theme_color_override("font_color", tint)
	var sb := DarkRelay.panel_style(Color(tint, 0.5), 1, 6)
	sb.set_content_margin_all(12)
	_ability_panel.add_theme_stylebox_override("panel", sb)
	_fill_overview(entries, tint)
	_fill_talents(tint)


## The champion's talent tiers (its own, or the default tree in
## data/leveling.tres), lowest level first.
func talent_tiers() -> Array:
	var d := champion()
	if d == null:
		return []
	return d.talents if not d.talents.is_empty() else LevelingRules.get_rules().default_talents


## "Talent (level 10) Name: what it does" for each talent that changes `key`.
func _talent_lines_for(key: String) -> PackedStringArray:
	var out := PackedStringArray()
	for t in talent_tiers():
		for opt in t.options:
			if key in opt.ability_keys():
				out.append("Talent (level %d) %s: %s" % [t.level, opt.display_name, opt.text()])
	return out


## One block per talent level: the level, then each option's name and text.
func _fill_talents(tint: Color) -> void:
	for c in _talents.get_children():
		_talents.remove_child(c)
		c.queue_free()
	for t in talent_tiers():
		_talents.add_child(_label("Level %d: pick one" % t.level, 14, tint))
		for opt in t.options:
			var line := _wrapped(13, COL_DIM)
			line.text = "%s.  %s" % [opt.display_name, opt.description] if opt.description != "" else opt.display_name
			_talents.add_child(line)


## One line per ability: key, name and the short effect (no rank lists).
## The one on show is highlighted; clicking a line shows it.
func _fill_overview(entries: Array, tint: Color) -> void:
	for c in _overview.get_children():
		_overview.remove_child(c)
		c.queue_free()
	for i in entries.size():
		var e = entries[i]
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		line.mouse_filter = Control.MOUSE_FILTER_STOP
		line.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		line.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				_show_slot(i))
		var key := _label(_key_of(e), 14, tint if i == _slot else COL_KEY_OFF)
		key.custom_minimum_size.x = 64
		key.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		line.add_child(key)
		var icon := AbilityIcons.champion(champion(), e)
		if icon != null:
			line.add_child(AbilityIcons.rect(icon, 32))
		var what := _wrapped(13, DarkRelay.SIGNAL if i == _slot else COL_DIM)
		var short: String = AbilityText.effect(e, 0, true) if e is AbilityData else e.description
		what.text = "%s.  %s" % [e.display_name, short]
		line.add_child(what)
		_overview.add_child(line)


func _talent_key(a: AbilityData) -> String:
	for base in champion().abilities:
		if base != null and base.form_variant == a:
			return "C" + a.key
	return a.key


func _key_of(e) -> String:
	if not e is AbilityData:
		return "Passive"
	if e.brood_slot > 0:
		return e.key + str(e.brood_slot)
	var key := _talent_key(e)
	if key != e.key and e.kind in SharkbiteKit.KINDS:
		return "Jarvis " + e.key
	return key


# ------------------------------------------------------------ input

## Closes the screen (the main menu shows its buttons again).
func close() -> void:
	closed.emit()


func _on_row_input(event: InputEvent, i: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		select(i)


## Shift + mouse wheel steps through abilities anywhere on the screen (the
## plain wheel scrolls the list and the text).
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventMouseButton and event.pressed and event.shift_pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cycle(1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			cycle(-1)
		else:
			return
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event.is_action_pressed("main_menu"):
		close()
		get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey and event.pressed):
		return
	match event.physical_keycode:
		KEY_UP:
			step_champion(-1)
		KEY_DOWN:
			step_champion(1)
		KEY_LEFT:
			cycle(-1)
		KEY_RIGHT:
			cycle(1)
		_:
			return
	get_viewport().set_input_as_handled()
