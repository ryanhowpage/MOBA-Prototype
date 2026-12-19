class_name ItemsScreen
extends Control
## "Items and builds", opened from the main menu: an item browser and a build
## creator on one screen. Fits 1280x720 and up.
##
## Left: every item, filtered by a search box, a tier and a stat. Left-click
## an item for its details (middle); right-click it, or press "Add to build",
## to add it to the build on the right.
##
## Right, the build creator: pick a champion, start empty or from one of the
## champion's recommended paths or saved builds, add items, choose their groups,
## reorder, pick a relic and save. Saved builds (SavedBuilds) appear in
## the in-game shop for that champion before the recommended paths, with gold
## numbers, and "Suggested next" follows them. Pure presentation: nothing here
## touches a match.

signal closed

const TILE_SIZE := Vector2(206, 34)
const DETAILS_WIDTH := 262
const BUILD_WIDTH := 400
const DETAIL_ICON := 64
const ROW_ICON := 28
const TIER_TITLES := {"consumable": "Consumable", "starter": "Starter", "component": "Component", "advanced": "Advanced", "completed": "Completed"}
const COL_OK := Color(0.55, 1.0, 0.55)
const COL_GOLD := DarkRelay.GOLD
const COL_BAD := Color(1.0, 0.45, 0.4)
const COL_DIM := DarkRelay.TEXT_2
const COL_FLEX := Color(1.0, 0.7, 0.42)
const RELICS_DIR := "res://data/relics/"
## [label, filter]. The filter is an ItemData stat field, or "active" / "boots".
const STAT_FILTERS := [
	["Any Stat", ""], ["Kinetic", "attack_damage"],
	["Attack Speed", "attack_speed_pct"], ["Kinetic Pen %", "armor_pen"], ["Kinetic Pen", "flat_armor_pen"],
	["Lifesteal", "lifesteal"], ["Energy", "ability_power"], ["NRG %", "ability_power_pct"],
	["Energy Pen %", "energy_pen"], ["Energy Pen", "flat_energy_pen"], ["Ability Haste", "ability_haste"],
	["Health", "max_hp"], ["Kinetic Resist", "armor"], ["Energy Resist", "energy_resist"],
	["Mana", "max_mana"], ["Health Regen", "hp_regen"],
	["Mana Regen", "mana_regen"], ["Move Speed", "move_speed"],
	["Crit Chance", "crit_chance"], ["Crit Damage", "crit_damage"],
	["Spell Crit Chance", "spell_crit_chance"], ["Spell Crit Damage", "spell_crit_damage"],
	["Tenacity", "tenacity"], ["Heal And Shield Power", "heal_shield_power"],
	["Spell Drain", "spell_drain"], ["Max Health %", "max_hp_pct"],
	["Has An Active", "active"], ["Boots", "boots"],
	["Restores Over Time", "restore"],
]

var selected: ItemData = null

# Browser.
var _search: LineEdit
var _tier: OptionButton
var _stat: OptionButton
var _count: Label
var _grid: GridContainer
## item id -> Button
var _tiles := {}

# Details.
var _d_empty: Label
var _d_icon: TextureRect
var _d_name: Label
var _d_info: Label
var _d_stats: Label
var _d_active: Label
var _d_desc: Label
var _d_recipe_title: Label
var _d_recipe: VBoxContainer
var _d_into_title: Label
var _d_into: VBoxContainer
var _d_add: Button

# Build creator.
var _champions: Array = []
var _relics: Array = []
var _champ_pick: OptionButton
var _start_pick: OptionButton
## One entry per _start_pick item: {kind: "empty" | "recommended" | "saved", index}
var _start_sources: Array = []
var _name: LineEdit
var _rows: VBoxContainer
var _relic_pick: OptionButton
var _totals: Label
var _problems: Label
var _save: Button
var _delete: Button
var _status: Label
## Item ids of the build being edited, in buy order.
var build_ids: Array = []
var _roles: Dictionary = {}
## Index of the saved build being edited, or -1 for a new one.
var edit_index := -1


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_champions = ChampionSelect.find_champions()
	_relics = _find_relics()
	_build()
	_apply_filters()
	# Open on the first item so the details column is never an empty box.
	var items := Shop.all_items()
	selected = items[0] if not items.is_empty() else null
	_show_details()
	_on_champion_picked(0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("main_menu") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	closed.emit()
	queue_free()


# ------------------------------------------------------------- layout

func _build() -> void:
	var bg := ColorRect.new()
	bg.color = DarkRelay.VOID
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	margin.add_child(root)

	var header := HBoxContainer.new()
	root.add_child(header)
	var title := DarkRelay.title_label("Items And Builds", DarkRelay.FS_DISPLAY)
	header.add_child(title)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	var back := _button("Back (Esc)")
	back.custom_minimum_size = Vector2(120, 34)
	back.pressed.connect(close)
	header.add_child(back)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	root.add_child(body)
	body.add_child(_build_browser())
	body.add_child(_build_details())
	body.add_child(_build_creator())


func _panel() -> PanelContainer:
	var p := PanelContainer.new()
	var style := DarkRelay.panel_style(Color(DarkRelay.UI_LINE, 0.6), 1, 10)
	style.set_content_margin_all(10)
	p.add_theme_stylebox_override("panel", style)
	return p


func _build_browser() -> Control:
	var panel := _panel()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	col.add_child(_heading("Item browser"))

	var filters := HBoxContainer.new()
	filters.add_theme_constant_override("separation", 6)
	col.add_child(filters)
	_search = LineEdit.new()
	_search.placeholder_text = "Search items"
	_search.clear_button_enabled = true
	_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search.custom_minimum_size = Vector2(150, 32)
	_search.text_changed.connect(func(_t: String) -> void: _apply_filters())
	filters.add_child(_search)
	_tier = OptionButton.new()
	_tier.add_item("All Tiers")
	for t in ItemData.TIERS:
		_tier.add_item(TIER_TITLES.get(t, t.capitalize()))
	_tier.item_selected.connect(func(_i: int) -> void: _apply_filters())
	filters.add_child(_tier)
	_stat = OptionButton.new()
	for f in STAT_FILTERS:
		_stat.add_item(f[0])
	_stat.item_selected.connect(func(_i: int) -> void: _apply_filters())
	filters.add_child(_stat)

	_count = DarkRelay.label("", DarkRelay.FS_SMALL)
	_count.add_theme_color_override("font_color", COL_DIM)
	col.add_child(_count)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 6)
	_grid.add_theme_constant_override("v_separation", 4)
	scroll.add_child(_grid)
	# More columns when the window is wider than 1280.
	scroll.resized.connect(func() -> void:
		_grid.columns = maxi(1, int((scroll.size.x - 12.0) / (TILE_SIZE.x + 6.0))))
	for it in Shop.all_items():
		var tile := _make_tile(it)
		_grid.add_child(tile)
		_tiles[it.id] = tile
	return panel


func _make_tile(it: ItemData) -> Button:
	var b := _button("")
	b.toggle_mode = true
	b.custom_minimum_size = TILE_SIZE
	# Tiles stretch to fill the row, so the grid has no empty strip on the right.
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tip := it.display_name
	if it.stat_text() != "":
		tip += "\n" + it.stat_text()
	if it.identity != "":
		tip += "\n" + it.identity
	b.tooltip_text = NewContent.tag_item(tip + "\nRight-click: add to build", it)
	var box := HBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 4)
	b.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 3
	box.offset_right = -6
	if it.icon != null:
		var icon := TextureRect.new()
		icon.texture = it.icon
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(TILE_SIZE.y - 6, TILE_SIZE.y - 6)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		box.add_child(icon)
	var name_label := DarkRelay.label(it.display_name, DarkRelay.FS_SMALL)
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.size_flags_vertical = Control.SIZE_FILL
	# A long name ends in "..." (full name in the tooltip) instead of being
	# cut mid-letter against the price.
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(name_label)
	var price := DarkRelay.label(str(it.cost) if it.purchasable else "-", 13)
	price.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	price.size_flags_vertical = Control.SIZE_FILL
	price.add_theme_color_override("font_color", COL_GOLD)
	box.add_child(price)
	b.pressed.connect(select_item.bind(it))
	b.gui_input.connect(_on_tile_input.bind(it))
	return b


func _build_details() -> Control:
	var panel := _panel()
	panel.custom_minimum_size = Vector2(DETAILS_WIDTH, 0)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)

	_d_empty = _wrapped(14)
	_d_empty.text = "Click an item to see what it does, what it builds from and what it builds into."
	_d_empty.add_theme_color_override("font_color", COL_DIM)
	box.add_child(_d_empty)
	_d_icon = TextureRect.new()
	_d_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_d_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	_d_icon.custom_minimum_size = Vector2(DETAIL_ICON, DETAIL_ICON)
	_d_icon.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.add_child(_d_icon)
	_d_name = _wrapped(20)
	box.add_child(_d_name)
	_d_info = _wrapped(13)
	_d_info.add_theme_color_override("font_color", COL_DIM)
	box.add_child(_d_info)
	_d_stats = _wrapped(15)
	_d_stats.add_theme_color_override("font_color", COL_OK)
	box.add_child(_d_stats)
	_d_active = _wrapped(13)
	_d_active.add_theme_color_override("font_color", COL_FLEX)
	box.add_child(_d_active)
	_d_desc = _wrapped(13)
	box.add_child(_d_desc)
	_d_recipe_title = DarkRelay.label("Built from", DarkRelay.FS_SMALL)
	_d_recipe_title.add_theme_color_override("font_color", COL_DIM)
	box.add_child(_d_recipe_title)
	_d_recipe = VBoxContainer.new()
	_d_recipe.add_theme_constant_override("separation", 0)
	box.add_child(_d_recipe)
	_d_into_title = DarkRelay.label("Builds into", DarkRelay.FS_SMALL)
	_d_into_title.add_theme_color_override("font_color", COL_DIM)
	box.add_child(_d_into_title)
	_d_into = VBoxContainer.new()
	_d_into.add_theme_constant_override("separation", 0)
	box.add_child(_d_into)
	_d_add = _button("Add To Build")
	_d_add.custom_minimum_size = Vector2(0, 34)
	_d_add.pressed.connect(func() -> void: add_item(selected))
	box.add_child(_d_add)
	return panel


func _build_creator() -> Control:
	var panel := _panel()
	panel.custom_minimum_size = Vector2(BUILD_WIDTH, 0)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(col)
	col.add_child(_heading("Build creator"))

	var form := GridContainer.new()
	form.columns = 2
	form.add_theme_constant_override("h_separation", 8)
	form.add_theme_constant_override("v_separation", 6)
	col.add_child(form)
	form.add_child(_caption("Voyager"))
	_champ_pick = OptionButton.new()
	_champ_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_champ_pick.fit_to_longest_item = false
	for d in _champions:
		_champ_pick.add_item("%s (%s)" % [d.display_name, d.champion_class])
	_champ_pick.item_selected.connect(_on_champion_picked)
	form.add_child(_champ_pick)
	form.add_child(_caption("Start from"))
	_start_pick = OptionButton.new()
	_start_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_start_pick.fit_to_longest_item = false
	_start_pick.item_selected.connect(_on_start_picked)
	form.add_child(_start_pick)
	form.add_child(_caption("Name"))
	_name = LineEdit.new()
	_name.placeholder_text = "My Build"
	_name.max_length = 32
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_child(_name)

	var hint := _wrapped(12, BUILD_WIDTH - 24)
	hint.text = "Right-click items on the left to add them. Choose a group for each item."
	hint.add_theme_color_override("font_color", COL_DIM)
	col.add_child(hint)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 3)
	col.add_child(_rows)

	var relic_row := HBoxContainer.new()
	relic_row.add_theme_constant_override("separation", 8)
	col.add_child(relic_row)
	relic_row.add_child(_caption("Relic"))
	_relic_pick = OptionButton.new()
	_relic_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_relic_pick.fit_to_longest_item = false
	_relic_pick.add_item("None")
	for r in _relics:
		_relic_pick.add_item(r.display_name)
	relic_row.add_child(_relic_pick)

	_totals = _wrapped(13, BUILD_WIDTH - 24)
	col.add_child(_totals)
	_problems = _wrapped(13, BUILD_WIDTH - 24)
	_problems.add_theme_color_override("font_color", COL_BAD)
	col.add_child(_problems)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 6)
	col.add_child(buttons)
	_save = _button("Save Build")
	_save.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_save.custom_minimum_size = Vector2(0, 34)
	_save.pressed.connect(save_build)
	buttons.add_child(_save)
	_delete = _button("Delete")
	_delete.custom_minimum_size = Vector2(72, 34)
	_delete.pressed.connect(delete_build)
	buttons.add_child(_delete)
	var clear := _button("Clear")
	clear.custom_minimum_size = Vector2(64, 34)
	clear.pressed.connect(func() -> void:
		build_ids.clear()
		_roles.clear()
		_refresh_build())
	buttons.add_child(clear)
	_status = _wrapped(13, BUILD_WIDTH - 24)
	_status.add_theme_color_override("font_color", COL_OK)
	col.add_child(_status)
	return panel


# ------------------------------------------------------------ browser

func _apply_filters() -> void:
	var query := _search.text.strip_edges().to_lower()
	var tier: String = "" if _tier.selected <= 0 else ItemData.TIERS[_tier.selected - 1]
	var stat: String = STAT_FILTERS[maxi(_stat.selected, 0)][1]
	var shown := 0
	for it: ItemData in Shop.all_items():
		var ok := tier == "" or it.tier == tier
		if ok and stat != "":
			match stat:
				"active": ok = it.active != null
				"boots": ok = it.unique_group == "boots"
				"restore": ok = it.effect == "restore"
				_: ok = it.stat(stat) != 0.0
		if ok and query != "":
			# Stat text too, so "NRG" or "lifesteal" finds the items that give it
			# (the in-match shop searches it the same way).
			var hay := ("%s %s %s %s" % [it.display_name, it.identity, it.description, it.stat_text()]).to_lower()
			ok = hay.contains(query)
		(_tiles[it.id] as Button).visible = ok
		if ok:
			shown += 1
	_count.text = "%d of %d items   Left-click: details   Right-click: add to build" % [shown, Shop.all_items().size()]


func _on_tile_input(event: InputEvent, it: ItemData) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		select_item(it)
		add_item(it)


func select_item(it: ItemData) -> void:
	selected = it
	_show_details()


func _show_details() -> void:
	for id in _tiles:
		(_tiles[id] as Button).set_pressed_no_signal(selected != null and selected.id == id)
	for c in _d_recipe.get_children():
		c.queue_free()
	for c in _d_into.get_children():
		c.queue_free()
	var has := selected != null
	_d_empty.visible = not has
	for c in [_d_name, _d_info, _d_stats, _d_active, _d_desc, _d_recipe_title,
			_d_recipe, _d_into_title, _d_into, _d_add]:
		c.visible = has
	_d_icon.visible = has and selected.icon != null
	if not has:
		return
	_d_icon.texture = selected.icon
	_d_name.text = selected.display_name
	var info := "%s item, %s" % [TIER_TITLES.get(selected.tier, selected.tier),
			("%d gold" % selected.cost) if selected.purchasable else "not sold in the shop"]
	if selected.ward_slot:
		info += "\nGoes in the ward slot"
	if selected.unique:
		info += "\nLimit one"
	if selected.is_consumable():
		info += "\nStacks to %d in one item slot" % selected.max_stack
	if selected.unique_group != "":
		info += "\nOnly one %s item at a time" % selected.unique_group
	if selected.identity != "":
		info += "\n" + selected.identity
	_d_info.text = info
	_d_stats.text = selected.stat_text() if not selected.is_consumable() else selected.restore_text()
	_d_stats.visible = _d_stats.text != ""
	_d_active.visible = selected.active != null
	if selected.active != null:
		var a: AbilityData = selected.active
		_d_active.text = "Active: %s (%d s cooldown). %s" % [a.display_name, roundi(a.cooldown), AbilityText.effect(a, 0)]
	_d_desc.text = selected.description
	_d_desc.visible = selected.description != ""
	_d_recipe_title.visible = not selected.recipe.is_empty()
	_d_recipe.visible = _d_recipe_title.visible
	_add_recipe_rows(selected, 0)
	var into := Shop.builds_into(selected.id)
	_d_into_title.visible = not into.is_empty()
	_d_into.visible = _d_into_title.visible
	for it in into:
		_d_into.add_child(_link("%s  (%d)" % [it.display_name, it.cost], it))
	_refresh_add_button()


func _add_recipe_rows(item: ItemData, depth: int) -> void:
	for cid in item.recipe:
		var comp := Shop.get_item(cid)
		if comp == null:
			continue
		_d_recipe.add_child(_link("%s%s  (%d)" % ["    ".repeat(depth), comp.display_name, comp.cost], comp))
		_add_recipe_rows(comp, depth + 1)


func _refresh_add_button() -> void:
	if selected == null:
		return
	var why := _why_cannot_add(selected)
	_d_add.disabled = why != ""
	_d_add.text = "Add To Build" if why == "" else why


## "" if `it` can go in the build, else a short reason for the button.
func _why_cannot_add(it: ItemData) -> String:
	if not it.purchasable:
		return "Not Sold In The Shop"
	if build_ids.has(it.id):
		return "Already In The Build"
	return ""


# ------------------------------------------------------- build creator

func _on_champion_picked(index: int) -> void:
	if _champions.is_empty():
		return
	_champ_pick.select(index)
	_fill_start_pick()
	# Start from the newest saved build, else the first recommended path.
	var pick := 0
	for i in _start_sources.size():
		if _start_sources[i].kind == "saved":
			pick = i
	if pick == 0 and _start_sources.size() > 1:
		pick = 1
	_on_start_picked(pick)
	_status.text = ""


func current_champion() -> ChampionData:
	if _champions.is_empty() or _champ_pick.selected < 0:
		return null
	return _champions[_champ_pick.selected]


func _fill_start_pick() -> void:
	_start_pick.clear()
	_start_sources.clear()
	var data := current_champion()
	_start_pick.add_item("New Empty Build")
	_start_sources.append({"kind": "empty", "index": -1})
	var rec := Shop.recommended_paths(data)
	for i in rec.size():
		_start_pick.add_item("Recommended: %s" % rec[i].get("name", "Path %d" % (i + 1)))
		_start_sources.append({"kind": "recommended", "index": i})
	var saved := SavedBuilds.paths_for(data)
	for i in saved.size():
		_start_pick.add_item("Your Build: %s" % saved[i].get("name", "Build %d" % (i + 1)))
		_start_sources.append({"kind": "saved", "index": i})


func _on_start_picked(index: int) -> void:
	if index < 0 or index >= _start_sources.size():
		return
	_start_pick.select(index)
	var src: Dictionary = _start_sources[index]
	var data := current_champion()
	edit_index = -1
	var path := {}
	match src.kind:
		"recommended":
			path = Shop.recommended_paths(data)[src.index]
			_name.text = "My %s" % str(path.get("name", "Build"))
		"saved":
			path = SavedBuilds.paths_for(data)[src.index]
			edit_index = src.index
			_name.text = str(path.get("name", ""))
		_:
			_name.text = ""
	_roles.clear()
	for pick in ChampionBuilds.starting_picks(path):
		_roles[pick[0]] = "start"
	for role in ["core", "flex", "consumables"]:
		for pick in path.get(role, []):
			_roles[pick[0]] = role
	build_ids = ChampionBuilds.path_items(path, true)
	var relic: String = path.get("relic", [""])[0]
	_relic_pick.select(0)
	for i in _relics.size():
		if _relics[i].id == relic:
			_relic_pick.select(i + 1)
	_status.text = ""
	_refresh_build()


func add_item(it: ItemData) -> void:
	if it == null or _why_cannot_add(it) != "":
		return
	_roles[it.id] = SavedBuilds.default_role(it, _roles.values().count("core"))
	build_ids.append(it.id)
	_status.text = ""
	_refresh_build()


func _remove(index: int) -> void:
	_roles.erase(build_ids[index])
	build_ids.remove_at(index)
	_refresh_build()


## Moves an item earlier or later within its group.
func _move(index: int, step: int) -> void:
	if not _can_move(index, step):
		return
	var tmp = build_ids[index]
	build_ids[index] = build_ids[index + step]
	build_ids[index + step] = tmp
	_refresh_build()


func _can_move(index: int, step: int) -> bool:
	var to := index + step
	if to < 0 or to >= build_ids.size():
		return false
	var role = _roles.get(build_ids[index])
	return role != null and role == _roles.get(build_ids[to])


## Stable partition so the editor always shows the same buy order as the shop.
func _group_roles() -> void:
	var ordered := []
	var groups := {}
	var core_count := 0
	for id in build_ids:
		var role = _roles.get(id)
		if not SavedBuilds.ROLE_LABELS.has(role):
			var item := Shop.get_item(id)
			if item == null:
				continue
			role = SavedBuilds.default_role(item, core_count)
			_roles[id] = role
		if role == "core":
			core_count += 1
		if not groups.has(role):
			groups[role] = []
		groups[role].append(id)
	for role in SavedBuilds.ROLE_LABELS:
		ordered.append_array(groups.get(role, []))
	build_ids = ordered


func _on_role_selected(index: int, id: String) -> void:
	_roles[id] = SavedBuilds.ROLE_LABELS.keys()[index]
	_refresh_build()


func _refresh_build() -> void:
	_group_roles()
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	for i in build_ids.size():
		_rows.add_child(_make_row(i, Shop.get_item(build_ids[i])))
	if build_ids.is_empty():
		var empty := DarkRelay.label("No items yet.", DarkRelay.FS_SMALL)
		empty.add_theme_color_override("font_color", COL_DIM)
		_rows.add_child(empty)

	var total := 0
	var sum := ItemData.new()
	for id in build_ids:
		var it := Shop.get_item(id)
		total += it.cost
		if it.tier == "starter":
			continue
		for f in ItemData.STAT_FIELDS:
			sum.set(f, sum.stat(f) + it.stat(f))
	var stats := sum.stat_text()
	_totals.text = "Total cost: %d gold%s" % [total, ("\nFull build: " + stats) if stats != "" else ""]
	var problems := SavedBuilds.problems(build_ids)
	_problems.text = "\n".join(problems)
	_problems.visible = not problems.is_empty()
	_save.disabled = not problems.is_empty() or current_champion() == null
	_save.text = "Save Changes" if edit_index >= 0 else "Save Build"
	_delete.disabled = edit_index < 0
	for id in _tiles:
		(_tiles[id] as Button).modulate = Color(0.75, 1.0, 0.75) if build_ids.has(id) else Color.WHITE
	_refresh_add_button()


func _make_row(index: int, it: ItemData) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var role := OptionButton.new()
	role.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	# A narrow group picker leaves room for the item's name.
	role.fit_to_longest_item = false
	role.clip_text = true
	role.custom_minimum_size.x = 100
	role.tooltip_text = "When to buy it"
	for label in SavedBuilds.ROLE_LABELS.values():
		role.add_item(label)
	role.select(SavedBuilds.ROLE_LABELS.keys().find(_roles[it.id]))
	role.item_selected.connect(_on_role_selected.bind(it.id))
	row.add_child(role)
	var icon := TextureRect.new()
	icon.texture = it.icon
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(ROW_ICON, ROW_ICON)
	row.add_child(icon)
	var name_btn := _link(it.display_name, it)
	name_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_btn.clip_text = true
	name_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_btn.tooltip_text = it.display_name
	row.add_child(name_btn)
	var price := DarkRelay.label(str(it.cost), 13)
	price.add_theme_color_override("font_color", COL_GOLD)
	row.add_child(price)
	for spec in [["up", -1, "Buy earlier"], ["down", 1, "Buy later"]]:
		var b := _glyph_btn(spec[0])
		b.tooltip_text = spec[2]
		b.disabled = not _can_move(index, spec[1])
		b.pressed.connect(_move.bind(index, spec[1]))
		row.add_child(b)
	var x := _glyph_btn("close")
	x.tooltip_text = "Remove"
	x.pressed.connect(_remove.bind(index))
	row.add_child(x)
	return row


func save_build() -> void:
	var data := current_champion()
	if data == null or not SavedBuilds.problems(build_ids).is_empty():
		return
	var id := SavedBuilds.champion_id(data)
	var build_name := _name.text.strip_edges()
	if build_name == "":
		build_name = "My Build %d" % (SavedBuilds.paths_for(data).size() + (1 if edit_index < 0 else 0))
	var relic := ""
	if _relic_pick.selected > 0:
		relic = _relics[_relic_pick.selected - 1].id
	edit_index = SavedBuilds.save_build(id, SavedBuilds.make_path(build_name, build_ids, relic, _roles), edit_index)
	_fill_start_pick()
	_select_saved(edit_index)
	_status.text = "Saved. The shop lists it first (gold number) when you play %s." % data.display_name


func delete_build() -> void:
	var data := current_champion()
	if data == null or edit_index < 0:
		return
	SavedBuilds.delete_build(SavedBuilds.champion_id(data), edit_index)
	_fill_start_pick()
	_on_start_picked(0)
	_status.text = "Build deleted."


func _select_saved(index: int) -> void:
	for i in _start_sources.size():
		if _start_sources[i].kind == "saved" and _start_sources[i].index == index:
			_start_pick.select(i)
	_name.text = str(SavedBuilds.paths_for(current_champion())[index].get("name", ""))
	_refresh_build()


# ------------------------------------------------------------ helpers

func _find_relics() -> Array:
	var out := []
	for f in DirAccess.get_files_at(RELICS_DIR):
		var file := f.trim_suffix(".remap")
		if not file.ends_with(".tres"):
			continue
		var res = load(RELICS_DIR + file)
		if res != null and res.get("id") != null and res.get("display_name") != null:
			out.append(res)
	out.sort_custom(func(a, b) -> bool: return a.display_name < b.display_name)
	return out


func _wrapped(font_size: int, width := DETAILS_WIDTH - 32) -> Label:
	var l := DarkRelay.label("", font_size)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(width, 0)
	return l


func _heading(t: String) -> Label:
	var l := DarkRelay.label(t, DarkRelay.FS_SUB)
	l.add_theme_color_override("font_color", DarkRelay.SIGNAL)
	return l


func _caption(t: String) -> Label:
	var l := DarkRelay.label(t, DarkRelay.FS_BODY)
	l.add_theme_color_override("font_color", COL_DIM)
	return l


func _button(t: String) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", DarkRelay.FS_BODY)
	return b


## A small square button that shows a drawn glyph (see DarkRelay.glyph_icon).
func _glyph_btn(kind: String) -> Button:
	var b := _button("")
	b.icon = DarkRelay.glyph_icon(kind)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(26, 26)
	return b


## A flat, left-aligned button that shows `it` in the details when clicked.
func _link(t: String, it: ItemData) -> Button:
	var b := _button(t)
	b.flat = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(select_item.bind(it))
	return b
