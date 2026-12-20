class_name PracticePanel
extends CanvasLayer
## The Practice Range's control panel (core/practice_range.gd), down the left
## edge; its Hide button (or F4) folds it to a small tab and back. From top to bottom:
## - Voyager: your Voyager's portrait card; Change opens the same portrait
##   picker as Voyager select (search, class chips) and swaps to the pick at
##   once (the range reloads with your settings, items and bots).
## - Cheats: no cooldowns, infinite mana, free items (shop anywhere with P,
##   nothing costs gold).
## - Level and gold sliders, and Clear items.
## - Dummies: their Kinetic and Energy Resist and health, and Reset.
## - Bots: pick the bot's Voyager on a portrait card (Random by default),
##   then add it as an ally or enemy, or remove them all, to try combos and
##   pair synergies.
## - Meter: DPS over the last 5 s, average DPS, totals, and a row per
##   ability (Q, W, E, R), basic attacks, item actives, spells, pet and
##   everything else (with its icon where it has one), with damage, hits,
##   healing and shield; Reset meter.
##
## Every control has focus turned off, so Q, W, E, R and Space never press a
## panel button by accident.

const WIDTH := 380.0
const TOP := 64.0
const REFRESH := 0.25
const COL_DIM := DarkRelay.TEXT_2
const RANDOM := "Random Voyager"
const PORTRAIT := 56.0
const ROW_ICON := 20.0

var practice = null
var _box: PanelContainer
var _tab: Button
var _voyagers: Array = []
## Your Voyager's card and the bot pick's card (portrait + name + class).
var _me_card: Dictionary = {}
var _bot_card: Dictionary = {}
## The Voyager the next added bot plays (index in _voyagers), or -1 for Random.
var _bot_choice := -1
## The open portrait picker (BotVoyagerPicker), if any.
var _picker: Control = null
var _level: HSlider
var _level_label: Label
var _gold: HSlider
var _gold_label: Label
var _resist: HSlider
var _resist_label: Label
var _hp: HSlider
var _hp_label: Label
var _dps: Label
var _totals: Label
var _rows: GridContainer
var _refresh := 0.0
## Waits this long after the last slider move before applying it (a level
## drop reloads the range, so not on every step of a drag).
var _pending := {}
const SETTLE := 0.45
## Panel open (not folded), remembered across reloads.
static var open := true


func _ready() -> void:
	layer = 6
	_voyagers = ChampionSelect.find_champions()
	_build()
	_box.visible = open
	_tab.visible = not open


func show_panel() -> void:
	open = true
	_box.visible = true
	_tab.visible = false


func toggle() -> void:
	open = not open
	_box.visible = open
	_tab.visible = not open


## True when the mouse is over the panel or its tab (the HUD asks, so a
## click here never moves your Voyager).
func mouse_over() -> bool:
	var m := _box.get_viewport().get_mouse_position()
	return _picker != null or (_box.visible and _box.get_global_rect().has_point(m)) or (_tab.visible and _tab.get_global_rect().has_point(m))


func _unhandled_input(event: InputEvent) -> void:
	if Keybinds.pressed(event, "practice_panel"):
		get_viewport().set_input_as_handled()
		toggle()


func _process(delta: float) -> void:
	for k in _pending.keys():
		_pending[k] -= delta
		if _pending[k] <= 0.0:
			_pending.erase(k)
			_apply(k)
	_refresh -= delta
	if _refresh <= 0.0 and _box.visible:
		_refresh = REFRESH
		_update_meter()


# ------------------------------------------------------------- building

func _build() -> void:
	_tab = Button.new()
	_tab.text = "Practice"
	_tab.name = "PracticeTab"
	_tab.tooltip_text = "Open the practice panel. Key: %s" % Keybinds.labels("practice_panel")
	_tab.focus_mode = Control.FOCUS_NONE
	_tab.position = Vector2(8, TOP)
	_tab.pressed.connect(show_panel)
	add_child(_tab)

	_box = PanelContainer.new()
	_box.name = "PracticePanel"
	_box.add_theme_stylebox_override("panel", DarkRelay.window_style())
	_box.position = Vector2(8, TOP)
	_box.custom_minimum_size = Vector2(WIDTH, 0)
	add_child(_box)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	_box.add_child(margin)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(WIDTH - 20, 0)
	margin.add_child(scroll)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DarkRelay.SP_2)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(col)
	# Fit the window's height (resized with it).
	_fit_height(scroll)
	get_viewport().size_changed.connect(_fit_height.bind(scroll))

	var head := HBoxContainer.new()
	col.add_child(head)
	var title := DarkRelay.title_label("Practice Range", DarkRelay.FS_TITLE, DarkRelay.UI_LINE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var hide_button := _small_button("Hide", toggle)
	hide_button.name = "PracticeHide"
	hide_button.tooltip_text = "Fold the panel to a small tab. Key: %s" % Keybinds.labels("practice_panel")
	head.add_child(hide_button)

	# Voyager swap.
	col.add_child(_section("Voyager"))
	_me_card = _voyager_card("Change", "Pick any Voyager; the range swaps to it at once", open_voyager_picker)
	_me_card.box.name = "PracticeVoyager"
	col.add_child(_me_card.box)
	_show_card(_me_card, _current_index())

	# Cheats.
	col.add_child(_section("Cheats"))
	col.add_child(_check("No Cooldowns", PracticeRange.no_cooldowns, func(on: bool) -> void: PracticeRange.no_cooldowns = on,
		"Abilities, spells and item actives are ready again the moment you use them"))
	col.add_child(_check("Infinite Mana", PracticeRange.infinite_mana, func(on: bool) -> void: PracticeRange.infinite_mana = on,
		"Mana stays full"))
	col.add_child(_check("Free Items (Shop Anywhere, %s)" % Keybinds.labels("toggle_shop"), PracticeRange.free_items,
		func(on: bool) -> void: practice.set_free_items(on),
		"The shop opens anywhere on the deck and you always have the gold for anything"))

	_level_label = _caption("")
	col.add_child(_level_label)
	_level = _slider(1, Champion.max_level(), 1, practice.player.level if practice != null else PracticeRange.level, "level")
	col.add_child(_level)
	_gold_label = _caption("")
	col.add_child(_gold_label)
	_gold = _slider(0, 20000, 250, PracticeRange.gold, "gold")
	col.add_child(_gold)
	var item_row := HBoxContainer.new()
	item_row.add_child(_small_button("Clear Items", func() -> void: practice.clear_items()))
	item_row.add_child(_small_button("Restart Range", func() -> void: practice.restart()))
	col.add_child(item_row)

	# Dummies.
	col.add_child(_section("Dummies"))
	_resist_label = _caption("")
	col.add_child(_resist_label)
	_resist = _slider(0, 300, 10, PracticeRange.dummy_resist, "resist")
	col.add_child(_resist)
	_hp_label = _caption("")
	col.add_child(_hp_label)
	_hp = _slider(0.5, 10.0, 0.5, PracticeRange.dummy_hp_mult, "hp")
	col.add_child(_hp)
	col.add_child(_check("Dummies Cast At You", PracticeRange.dummies_cast, func(on: bool) -> void: PracticeRange.dummies_cast = on,
		"Every dummy fires a Training Bolt (an enemy ability) at you when you're within 10 m, for passives that need enemy ability hits, like Accretor's. The fighter dummy always does"))
	col.add_child(_small_button("Reset Dummies", func() -> void: practice.reset_dummies()))

	# Bots.
	col.add_child(_section("Bots (Normal Bot AI)"))
	_bot_card = _voyager_card("Pick", "Pick the Voyager the next bot plays (Auto = a random Voyager not already on the deck)", open_bot_picker)
	_bot_card.box.name = "PracticeBotPick"
	col.add_child(_bot_card.box)
	_show_card(_bot_card, _bot_choice)
	var bot_row := HBoxContainer.new()
	bot_row.add_child(_small_button("Add Ally", func() -> void: _add_bot(Game.TEAM_BLUE)))
	bot_row.add_child(_small_button("Add Enemy", func() -> void: _add_bot(Game.TEAM_RED)))
	bot_row.add_child(_small_button("Remove Bots", func() -> void: practice.clear_bots()))
	col.add_child(bot_row)

	# Meter.
	var meter_head := HBoxContainer.new()
	var mt := _section("Meter (Your Damage To Enemies)")
	mt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meter_head.add_child(mt)
	meter_head.add_child(_small_button("Reset Meter", func() -> void:
		practice.meter.reset()
		_update_meter()))
	col.add_child(meter_head)
	_dps = DarkRelay.label("", DarkRelay.FS_TITLE, DarkRelay.SIGNAL)
	col.add_child(_dps)
	_totals = DarkRelay.label("", DarkRelay.FS_BODY, COL_DIM)
	_totals.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_totals)
	_rows = GridContainer.new()
	_rows.columns = 6
	_rows.add_theme_constant_override("h_separation", 10)
	_rows.add_theme_constant_override("v_separation", 2)
	col.add_child(_rows)
	_update_labels()
	_update_meter()


func _fit_height(scroll: ScrollContainer) -> void:
	var h := get_viewport().get_visible_rect().size.y
	# Ends above the stat point and talent pickers (lower left).
	scroll.custom_minimum_size.y = maxf(200.0, h - TOP - 340.0)


func _caption(text: String) -> Label:
	return DarkRelay.label(text, DarkRelay.FS_BODY, COL_DIM)


func _small_button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", DarkRelay.FS_BODY)
	b.pressed.connect(cb)
	return b


func _check(text: String, on: bool, cb: Callable, tip: String) -> CheckBox:
	var c := CheckBox.new()
	c.text = text
	c.button_pressed = on
	c.focus_mode = Control.FOCUS_NONE
	c.tooltip_text = tip
	c.add_theme_font_size_override("font_size", DarkRelay.FS_BODY)
	c.toggled.connect(cb)
	return c


func _slider(lo: float, hi: float, step: float, value: float, key: String) -> HSlider:
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = value
	s.focus_mode = Control.FOCUS_NONE
	s.custom_minimum_size = Vector2(0, 22)
	s.value_changed.connect(func(_v: float) -> void:
		_pending[key] = SETTLE
		_update_labels())
	return s


## A small caps section header with a thin rule under it.
func _section(text: String) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var l := DarkRelay.caps_label(text.to_upper(), DarkRelay.UI_LINE)
	box.add_child(l)
	var rule := ColorRect.new()
	rule.color = Color(DarkRelay.UI_LINE, 0.25)
	rule.custom_minimum_size = Vector2(0, 1)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(rule)
	return box


## A Voyager card: portrait, name, class line and a button that opens a picker.
## Returns {box, portrait, name, info, button}.
func _voyager_card(button_text: String, tip: String, cb: Callable) -> Dictionary:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", DarkRelay.inset_style())
	box.tooltip_text = tip
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DarkRelay.SP_3)
	box.add_child(row)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", DarkRelay.panel_style(Color(DarkRelay.UI_LINE, 0.5), 1, DarkRelay.R_CHIP))
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(frame)
	var portrait := AbilityIcons.rect(null, PORTRAIT)
	frame.add_child(portrait)
	var unknown := DarkRelay.title_label("?", DarkRelay.FS_DISPLAY, DarkRelay.TEXT_3)
	unknown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	unknown.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	unknown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(unknown)
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 0)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(text)
	var name_l := DarkRelay.label("", DarkRelay.FS_SUB, DarkRelay.SIGNAL)
	name_l.clip_text = true
	text.add_child(name_l)
	var info := DarkRelay.label("", DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	info.clip_text = true
	text.add_child(info)
	var b := _small_button(button_text, cb)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.custom_minimum_size = Vector2(76, DarkRelay.H_SM)
	b.tooltip_text = tip
	row.add_child(b)
	return {"box": box, "portrait": portrait, "unknown": unknown, "name": name_l, "info": info, "button": b}


## Shows Voyager `index` (in _voyagers) on `card`, or Random for -1.
func _show_card(card: Dictionary, index: int) -> void:
	if index < 0 or index >= _voyagers.size():
		card.portrait.texture = null
		card.unknown.visible = true
		card.name.text = RANDOM
		card.info.text = "Any Voyager not already on the deck"
		return
	var d: ChampionData = _voyagers[index]
	card.portrait.texture = AbilityIcons.portrait(d)
	card.unknown.visible = false
	card.name.text = d.display_name
	card.info.text = "%s · %s" % [d.champion_class, d.title] if d.title != "" else d.champion_class


## Index of the Voyager you play now in _voyagers (-1 when unknown).
func _current_index() -> int:
	if practice == null or practice.player == null or practice.player.data == null:
		return -1
	for i in _voyagers.size():
		if _voyagers[i].resource_path == practice.player.data.resource_path:
			return i
	return -1


## Opens the portrait picker to swap your Voyager (Auto = a random one).
func open_voyager_picker() -> void:
	_open_picker("Practice As", _current_index(), "Random", "Click a Voyager to swap to it. The range keeps your settings, items and bots.",
		func(index: int) -> void:
			if practice == null:
				return
			var d: ChampionData = _voyagers[index] if index >= 0 else _random_free()
			if d != null:
				practice.swap_to(d))


## Opens the portrait picker for the next bot's Voyager (Auto = Random).
func open_bot_picker() -> void:
	_open_picker("Pick A Voyager For The Next Bot", _bot_choice, "Random", "Click a Voyager, then Add Ally or Add Enemy.",
		func(index: int) -> void:
			_bot_choice = index
			_show_card(_bot_card, _bot_choice))


func _open_picker(heading: String, current: int, auto_name: String, hint: String, on_pick: Callable) -> void:
	_close_picker()
	var picker := BotVoyagerPicker.new()
	_picker = picker
	add_child(picker)
	var taken := []
	taken.resize(_voyagers.size())
	taken.fill(false)
	picker.setup(heading, _voyagers, taken, current, auto_name, hint)
	picker.chosen.connect(func(index: int) -> void:
		_close_picker()
		on_pick.call(index))
	picker.cancelled.connect(_close_picker)


func _close_picker() -> void:
	if _picker != null:
		_picker.queue_free()
		_picker = null


## Any Voyager not already on the deck (any at all when every one is).
func _random_free() -> ChampionData:
	if _voyagers.is_empty():
		return null
	var used: Array = practice.voyagers_in_play().map(func(x): return x.resource_path) if practice != null else []
	var free := _voyagers.filter(func(x): return not used.has(x.resource_path))
	return (free if not free.is_empty() else _voyagers).pick_random()


func _update_labels() -> void:
	_level_label.text = "Level %d" % int(_level.value)
	_gold_label.text = "Gold %d%s" % [int(_gold.value), "  (Free items is on)" if PracticeRange.free_items else ""]
	_resist_label.text = "Kinetic and Energy Resist %d" % int(_resist.value)
	_hp_label.text = "Health %d (x%.1f)" % [int(TrainingDummy.BASE_HP * _hp.value), _hp.value]


func _apply(key: String) -> void:
	if practice == null:
		return
	match key:
		"level":
			practice.set_level(int(_level.value))
		"gold":
			practice.set_gold(int(_gold.value))
		"resist", "hp":
			practice.set_dummy_toughness(_resist.value, _hp.value)


func _add_bot(team: int) -> void:
	var d: ChampionData = _voyagers[_bot_choice] if _bot_choice >= 0 and _bot_choice < _voyagers.size() else _random_free()
	if d != null:
		practice.add_bot(team, d)


# ---------------------------------------------------------------- meter

func _update_meter() -> void:
	if practice == null:
		return
	var m: PracticeLog = practice.meter
	_dps.text = "DPS %d   (avg %d over %.1f s)" % [roundi(m.dps_now()), roundi(m.dps_total()), m.fight_seconds()]
	_totals.text = "Damage %d   Healing %d   Shield %d" % [roundi(m.total_damage), roundi(m.total_heal), roundi(m.total_shield)]
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	for h in ["", "Source", "Damage", "Hits", "Heal", "Shield"]:
		_rows.add_child(DarkRelay.label(h, DarkRelay.FS_SMALL, DarkRelay.UI_LINE))
	for pair in m.sorted_rows():
		var r: Dictionary = pair[1]
		_rows.add_child(AbilityIcons.rect(_row_icon(pair[0]), ROW_ICON))
		var name_l := DarkRelay.label(pair[0], 13, DarkRelay.SIGNAL)
		name_l.custom_minimum_size.x = 128
		name_l.clip_text = true
		name_l.tooltip_text = "%s\nBiggest hit %d" % [pair[0], roundi(r["biggest"])]
		name_l.mouse_filter = Control.MOUSE_FILTER_PASS
		_rows.add_child(name_l)
		var share: float = r["damage"] / m.total_damage * 100.0 if m.total_damage > 0.0 else 0.0
		_rows.add_child(DarkRelay.label("%d (%d%%)" % [roundi(r["damage"]), roundi(share)] if r["damage"] > 0.0 else "-", 13, DarkRelay.KINETIC_TEXT))
		_rows.add_child(DarkRelay.label(str(r["hits"]) if r["hits"] > 0 else "-", 13, COL_DIM))
		_rows.add_child(DarkRelay.label(str(roundi(r["heal"])) if r["heal"] > 0.0 else "-", 13, DarkRelay.HEAL_TEXT))
		_rows.add_child(DarkRelay.label(str(roundi(r["shield"])) if r["shield"] > 0.0 else "-", 13, DarkRelay.SHIELD_TEXT))


## The icon for a meter row: the ability ("Q: ..."), utility spell ("Spell: ...")
## or item active ("Item: ...") it names, or null (basic attacks, pet, other).
func _row_icon(label: String) -> Texture2D:
	var p = practice.player if practice != null else null
	if p == null or p.data == null:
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
