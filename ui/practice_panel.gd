class_name PracticePanel
extends CanvasLayer
## The Practice Range's control panel (core/practice_range.gd), down the left
## edge; its Hide button (or F4) folds it to a small tab and back. From top to bottom:
## - Voyager: pick any Voyager to swap to it at once (the range reloads with
##   your settings, items and bots).
## - Cheats: no cooldowns, infinite mana, free items (shop anywhere with P,
##   nothing costs gold).
## - Level and gold sliders, and Clear items.
## - Dummies: their Kinetic and Energy Resist and health, and Reset.
## - Bots: add an ally or enemy bot playing any Voyager (or a random one),
##   or remove them all, to try combos and pair synergies.
## - Meter: DPS over the last 5 s, average DPS, totals, and a row per
##   ability (Q, W, E, R), basic attacks, item actives, spells, pet and
##   everything else, with damage, hits, healing and shield; Reset meter.
##
## Every control has focus turned off, so Q, W, E, R and Space never press a
## panel button by accident.

const WIDTH := 380.0
const TOP := 64.0
const REFRESH := 0.25
const COL_DIM := Color(0.72, 0.74, 0.8)
const RANDOM := "Random Voyager"

var practice = null
var _box: PanelContainer
var _tab: Button
var _voyagers: Array = []
var _filter := preload("res://ui/voyager_filter.gd").new()
var _pick: OptionButton
var _bot_pick: OptionButton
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
	return (_box.visible and _box.get_global_rect().has_point(m)) or (_tab.visible and _tab.get_global_rect().has_point(m))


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
	_box.add_theme_stylebox_override("panel", DarkRelay.panel_style())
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
	col.add_theme_constant_override("separation", 6)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(col)
	# Fit the window's height (resized with it).
	_fit_height(scroll)
	get_viewport().size_changed.connect(_fit_height.bind(scroll))

	var head := HBoxContainer.new()
	col.add_child(head)
	var title := DarkRelay.label("PRACTICE RANGE", 20, DarkRelay.UI_LINE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var hide_button := _small_button("Hide", toggle)
	hide_button.name = "PracticeHide"
	hide_button.tooltip_text = "Fold the panel to a small tab. Key: %s" % Keybinds.labels("practice_panel")
	head.add_child(hide_button)

	# Voyager swap.
	col.add_child(_caption("Voyager (swaps at once)"))
	col.add_child(_filter)
	_filter.changed.connect(_filter_pick)
	_pick = _voyager_dropdown(false)
	_pick.allow_reselect = true
	_pick.item_selected.connect(func(i: int) -> void: practice.swap_to(_voyagers[_pick.get_item_id(i)]))
	col.add_child(_pick)
	_filter_pick()

	# Cheats.
	col.add_child(_caption("Cheats"))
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
	col.add_child(_caption("Dummies"))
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
	col.add_child(_caption("Bots (normal bot AI)"))
	_bot_pick = _voyager_dropdown(true)
	col.add_child(_bot_pick)
	var bot_row := HBoxContainer.new()
	bot_row.add_child(_small_button("Add Ally", func() -> void: _add_bot(Game.TEAM_BLUE)))
	bot_row.add_child(_small_button("Add Enemy", func() -> void: _add_bot(Game.TEAM_RED)))
	bot_row.add_child(_small_button("Remove Bots", func() -> void: practice.clear_bots()))
	col.add_child(bot_row)

	# Meter.
	var meter_head := HBoxContainer.new()
	var mt := _caption("Meter (your damage to enemies)")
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
	_rows.columns = 5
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


func _filter_pick() -> void:
	_pick.clear()
	for i in _voyagers.size():
		var d: ChampionData = _voyagers[i]
		if _filter.matches(d):
			_pick.add_item("%s (%s)" % [d.display_name, d.champion_class], i)
			if practice != null and practice.player != null and practice.player.data != null and d.resource_path == practice.player.data.resource_path:
				_pick.select(_pick.item_count - 1)
	_pick.disabled = _pick.item_count == 0
	_filter.empty.visible = _pick.disabled


func _voyager_dropdown(with_random: bool) -> OptionButton:
	var o := OptionButton.new()
	o.focus_mode = Control.FOCUS_NONE
	o.add_theme_font_size_override("font_size", DarkRelay.FS_BODY)
	o.custom_minimum_size = Vector2(0, 34)
	if with_random:
		o.add_item(RANDOM)
	for d in _voyagers:
		o.add_item("%s (%s)" % [d.display_name, d.champion_class])
	o.get_popup().max_size = Vector2i(420, 520)
	return o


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
	var d: ChampionData = null
	var i := _bot_pick.selected
	if i <= 0:
		# Random: any Voyager not already on the deck.
		var used: Array = practice.voyagers_in_play().map(func(x): return x.resource_path)
		var free := _voyagers.filter(func(x): return not used.has(x.resource_path))
		d = (free if not free.is_empty() else _voyagers).pick_random()
	else:
		d = _voyagers[i - 1]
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
	for h in ["Source", "Damage", "Hits", "Heal", "Shield"]:
		_rows.add_child(DarkRelay.label(h, DarkRelay.FS_SMALL, DarkRelay.UI_LINE))
	for pair in m.sorted_rows():
		var r: Dictionary = pair[1]
		var name_l := DarkRelay.label(pair[0], 13, DarkRelay.SIGNAL)
		name_l.custom_minimum_size.x = 150
		name_l.clip_text = true
		name_l.tooltip_text = "%s\nBiggest hit %d" % [pair[0], roundi(r["biggest"])]
		name_l.mouse_filter = Control.MOUSE_FILTER_PASS
		_rows.add_child(name_l)
		var share: float = r["damage"] / m.total_damage * 100.0 if m.total_damage > 0.0 else 0.0
		_rows.add_child(DarkRelay.label("%d (%d%%)" % [roundi(r["damage"]), roundi(share)] if r["damage"] > 0.0 else "-", 13, DarkRelay.KINETIC_TEXT))
		_rows.add_child(DarkRelay.label(str(r["hits"]) if r["hits"] > 0 else "-", 13, COL_DIM))
		_rows.add_child(DarkRelay.label(str(roundi(r["heal"])) if r["heal"] > 0.0 else "-", 13, DarkRelay.HEAL_TEXT))
		_rows.add_child(DarkRelay.label(str(roundi(r["shield"])) if r["shield"] > 0.0 else "-", 13, DarkRelay.SHIELD_TEXT))
