class_name ItemsScreen
extends Control
## "Items And Builds", opened from the main menu: an item browser and a build
## creator on one screen, laid out like the Voyagers screen. Fits 1280x720
## and up.
##
## Left: the Voyager card (portrait, splash, class chips, Change Voyager) and
## "Start From" cards: an empty build, each recommended path and each saved
## build, with its item icons.
##
## Middle: the item browser with the shop's search, class tabs and stat rail
## (ShopPanel.STAT_TABS). Items are icon tiles grouped by tier; items already
## in the build carry their buy-order number. Left-click a tile for its
## details below the grid; right-click it, drag it onto a build row, or press
## "Add To Build" to add it.
##
## Right, the build: a name, rows grouped Starting Buy / Core / Flex /
## Consumable with a group toggle on each row (drag rows to reorder), the
## relic, a gold curve showing when each item completes, the full build's
## stats and Save / Delete / Clear. Saved builds (SavedBuilds) appear in the
## in-game shop for that Voyager before the recommended paths, with gold
## numbers, and "Suggested next" follows them. Pure presentation: nothing here
## touches a match.

signal closed

const TILE_SIZE := Vector2(86, 114)
const TILE_ICON := 52
const DETAIL_ICON := 84
const ROW_ICON := 40
const START_ICON := 28
const PORTRAIT := 84
const TIER_ORDER := ["consumable", "starter", "component", "advanced", "completed"]
const TIER_TITLES := {"consumable": "Consumables", "starter": "Starter", "component": "Components", "advanced": "Advanced", "completed": "Completed"}
## Short labels for the group toggle on each build row (SavedBuilds roles).
const ROLE_SHORT := {"start": "Start", "core": "Core", "flex": "Flex", "consumables": "Consumable"}
const COL_OK := DarkRelay.GOOD
const COL_GOLD := DarkRelay.GOLD
const COL_BAD := DarkRelay.BAD
const COL_DIM := DarkRelay.TEXT_2
const COL_HINT := DarkRelay.TEXT_3
const COL_FLEX := Color(1.0, 0.7, 0.42)
const COL_IN_BUILD := Color("2F6A55")
const RELICS_DIR := "res://data/relics/"
const SORTS := ["Sort: Cost", "Sort: Name"]
## A stat line longer than this goes in a wrapped label, not a one-line chip.
const CHIP_MAX_CHARS := 26

var selected: ItemData = null

# Browser.
var _search: LineEdit
var _sort: OptionButton
var _count: Label
var class_tab := "all"
var stat_tab := "all"
var _class_buttons := {}
var _rail_buttons := {}
## tier -> {"box": VBoxContainer, "flow": HFlowContainer, "head": Label}
var _sections := {}
## item id -> Button
var _tiles := {}
## item id -> Label (the buy-order badge on its tile)
var _badges := {}

# Details.
var _details: Control
var _d_icon: TextureRect
var _d_name: Label
var _d_cost: Label
var _d_info: Label
var _d_stats: HFlowContainer
## Stat lines too long for a chip (consumable restores, ward effects).
var _d_stats_text: Label
var _d_active: Label
var _d_desc: Label
var _d_flavor: Label
var _d_side: VBoxContainer
var _d_recipe_title: Label
var _d_recipe: VBoxContainer
var _d_into_title: Label
var _d_into: HFlowContainer
var _d_add: Button
var _d_replace: Button

# Voyager and starting points.
var _champions: Array = []
var _relics: Array = []
var _champ_index := -1
## The open Reactor panel, or null.
var _reactor: ReactorPanel = null
## Off in tests: the Reactor panel reads and writes no saved pages.
var reactor_saves := true
var _left: Control
var _title: Label
var _right: Control
var _v_splash: TextureRect
var _v_portrait: TextureRect
var _v_name: Label
var _v_title: Label
var _v_chips: HFlowContainer
var _starts: VBoxContainer
var _start_cards: Array = []
var _start_index := -1
## One entry per start card: {kind: "empty" | "recommended" | "saved", index}
var _start_sources: Array = []
var _picker: Control
var _picker_search: LineEdit
var _picker_tiles: Array = []

# Build.
var _name: LineEdit
var _rows: VBoxContainer
var _relic_icon: TextureRect
var _relic_pick: OptionButton
var _relic_note: Label
var _curve: Control
var _curve_total: Label
var _stat_grid: GridContainer
var _total: Label
var _problems: Label
var _save: Button
var _delete: Button
var _status: Label
## Item ids of the build being edited, in buy order.
var build_ids: Array = []
var _roles: Dictionary = {}
## Index of the saved build being edited, or -1 for a new one.
var edit_index := -1
## item id -> why it is in the build (from the recommended or saved path).
var _reasons := {}
## Build row the player last clicked ("Replace Slot N"), or -1.
var _active_row := -1


func _ready() -> void:
	add_to_group(SettingsSync.EDITORS)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_champions = ChampionSelect.find_champions()
	_relics = _find_relics()
	_build()
	_apply_filters()
	# Open on the first item so the details strip is never empty.
	var items := Shop.all_items()
	selected = items[0] if not items.is_empty() else null
	_show_details()
	_on_champion_picked(0)
	resized.connect(_apply_layout)
	_apply_layout()


func _unhandled_input(event: InputEvent) -> void:
	if _reactor != null:
		return
	if event.is_action_pressed("main_menu") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _picker != null and _picker.visible:
			_picker.visible = false
		else:
			close()


## Opens the Reactor panel for the Voyager on the card.
func open_reactor() -> void:
	if _reactor != null:
		return
	_reactor = ReactorPanel.new()
	_reactor.name = "ReactorPanel"
	_reactor.voyager = current_champion()
	_reactor.save_enabled = reactor_saves
	_reactor.done.connect(func(_p: Dictionary, _s: int) -> void: _reactor = null)
	add_child(_reactor)
	_reactor.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func close() -> void:
	closed.emit()
	queue_free()


# ------------------------------------------------------------- layout

func _build() -> void:
	var bg := ColorRect.new()
	bg.color = DarkRelay.VOID
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var margin := MarginContainer.new()
	margin.name = "Margin"
	# Resizing from wide to compact releases the old column minimums after layout.
	margin.minimum_size_changed.connect(func(): margin.size = size / margin.scale)
	add_child(margin)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", DarkRelay.SP_3)
	margin.add_child(body)
	_left = _build_left()
	body.add_child(_left)
	body.add_child(_build_browser())
	_right = _build_creator()
	body.add_child(_right)


## Narrower side columns and a shorter details strip below 1600x900.
func _apply_layout() -> void:
	if _left == null:
		return
	var compact := size.x < 1600.0 or size.y < 900.0
	var margin := get_node("Margin") as MarginContainer
	# Keep the compact three columns together even at 200% UI scale.
	var fit := clampf(minf(size.x / 1280.0, size.y / 720.0), 0.01, 1.0)
	margin.scale = Vector2.ONE * fit
	margin.size = size / fit
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12 if compact else 24)
	_left.custom_minimum_size.x = 292 if compact else 380
	_right.custom_minimum_size.x = 372 if compact else 460
	_details.custom_minimum_size.y = 214 if compact else 262
	_d_side.custom_minimum_size.x = 210 if compact else 300
	_title.add_theme_font_size_override("font_size", DarkRelay.FS_TITLE if compact else DarkRelay.FS_TITLE + 4)
	_d_icon.custom_minimum_size = Vector2.ONE * (60 if compact else DETAIL_ICON)
	for b: Button in _class_buttons.values():
		b.add_theme_font_size_override("font_size", 13 if compact else DarkRelay.FS_BODY)
		for st in ["normal", "hover", "pressed", "hover_pressed"]:
			var box := b.get_theme_stylebox(st) as StyleBoxFlat
			box.content_margin_left = 5 if compact else 12
			box.content_margin_right = 5 if compact else 12


func _panel() -> PanelContainer:
	var p := PanelContainer.new()
	var style := DarkRelay.panel_style(Color(DarkRelay.UI_LINE, 0.35), 1, DarkRelay.R_PANEL)
	style.set_content_margin_all(DarkRelay.SP_3)
	p.add_theme_stylebox_override("panel", style)
	return p


func _build_left() -> Control:
	var panel := _panel()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DarkRelay.SP_3)
	panel.add_child(col)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", DarkRelay.SP_3)
	col.add_child(header)
	var back := _button("Back")
	back.tooltip_text = "Back to the main menu (Esc)."
	back.custom_minimum_size = Vector2(72, DarkRelay.H_MD)
	back.pressed.connect(close)
	header.add_child(back)
	_title = DarkRelay.title_label("Items And Builds", DarkRelay.FS_TITLE + 4)
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_title.custom_minimum_size.x = 60
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title)

	# The Voyager card: splash behind, portrait, name, title and chips.
	var card := PanelContainer.new()
	card.clip_contents = true
	card.custom_minimum_size.y = 172
	var cs := DarkRelay.inset_style(DarkRelay.R_PANEL)
	cs.border_color = DarkRelay.HULL_EDGE
	cs.set_border_width_all(1)
	cs.set_content_margin_all(0)
	card.add_theme_stylebox_override("panel", cs)
	col.add_child(card)
	var art := Control.new()
	art.clip_contents = true
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(art)
	_v_splash = TextureRect.new()
	_v_splash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_v_splash.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_v_splash.modulate = Color(1, 1, 1, 0.5)
	_v_splash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_v_splash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.add_child(_v_splash)
	var fade := TextureRect.new()
	var grad := Gradient.new()
	grad.set_color(0, Color(DarkRelay.VOID, 0.95))
	grad.set_color(1, Color(DarkRelay.VOID, 0.15))
	grad.set_offset(0, 0.35)
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.width = 64
	gt.height = 8
	fade.texture = gt
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fade.stretch_mode = TextureRect.STRETCH_SCALE
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.add_child(fade)
	var inner := MarginContainer.new()
	inner.set_anchors_preset(Control.PRESET_FULL_RECT)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		inner.add_theme_constant_override("margin_" + side, DarkRelay.SP_3)
	art.add_child(inner)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", DarkRelay.SP_2)
	inner.add_child(stack)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", DarkRelay.SP_3)
	top.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(top)
	_v_portrait = TextureRect.new()
	_v_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_v_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_v_portrait.custom_minimum_size = Vector2(PORTRAIT, PORTRAIT)
	_v_portrait.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(_v_portrait)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", 2)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(names)
	_v_name = DarkRelay.title_label("", DarkRelay.FS_DISPLAY)
	_v_name.add_theme_font_override("font", DarkRelay.display_font(true))
	names.add_child(_v_name)
	_v_title = DarkRelay.label("", DarkRelay.FS_SMALL, COL_DIM)
	_v_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	names.add_child(_v_title)
	_v_chips = HFlowContainer.new()
	_v_chips.add_theme_constant_override("h_separation", 6)
	_v_chips.add_theme_constant_override("v_separation", 4)
	names.add_child(_v_chips)
	var change := _button("Change Voyager")
	change.tooltip_text = "Pick another Voyager to build for."
	change.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	change.custom_minimum_size.y = DarkRelay.H_SM + 4
	change.pressed.connect(open_picker)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", DarkRelay.SP_2)
	buttons.add_child(change)
	# Reactor pages (ui/reactor_panel.gd) for this Voyager.
	var reactor := _button("Reactor")
	reactor.name = "ReactorButton"
	reactor.tooltip_text = "Edit your Reactor pages. The page you leave on is the one this Voyager uses."
	reactor.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	reactor.custom_minimum_size.y = DarkRelay.H_SM + 4
	reactor.pressed.connect(open_reactor)
	buttons.add_child(reactor)
	stack.add_child(buttons)

	col.add_child(DarkRelay.caps_label("Start From", DarkRelay.UI_LINE))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	_starts = VBoxContainer.new()
	_starts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_starts.add_theme_constant_override("separation", DarkRelay.SP_2)
	scroll.add_child(_starts)
	return panel


func _build_browser() -> Control:
	var panel := _panel()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DarkRelay.SP_2)
	panel.add_child(col)

	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", DarkRelay.SP_2)
	col.add_child(tools)
	_search = LineEdit.new()
	_search.placeholder_text = "Search items or stats (e.g. NRG, lifesteal)"
	_search.clear_button_enabled = true
	_search.focus_mode = Control.FOCUS_CLICK
	_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search.custom_minimum_size = Vector2(120, DarkRelay.H_MD)
	_search.text_changed.connect(func(_t: String) -> void: _apply_filters())
	tools.add_child(_search)
	_sort = OptionButton.new()
	_sort.focus_mode = Control.FOCUS_NONE
	for s in SORTS:
		_sort.add_item(s)
	_sort.item_selected.connect(func(_i: int) -> void: _sort_tiles())
	tools.add_child(_sort)
	var clear := _button("Clear Filters")
	clear.pressed.connect(clear_filters)
	tools.add_child(clear)

	var tabs_row := HBoxContainer.new()
	col.add_child(tabs_row)
	var tabs := HFlowContainer.new()
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_theme_constant_override("h_separation", 2)
	tabs_row.add_child(tabs)
	for cls in ["all"] + Shop.CLASSES:
		var label: String = cls
		if cls == "all":
			label = "All"
		var b := _tab_button(label)
		b.tooltip_text = "Every item." if cls == "all" else "Items made for %s Voyagers (an item can be under several classes). Any Voyager can buy any item." % cls
		b.pressed.connect(set_class_tab.bind(cls))
		tabs.add_child(b)
		_class_buttons[cls] = b
	var line := ColorRect.new()
	line.color = DarkRelay.HULL_EDGE
	line.custom_minimum_size.y = 1
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(line)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", DarkRelay.SP_3)
	col.add_child(body)
	var rail_scroll := ScrollContainer.new()
	rail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rail_scroll.custom_minimum_size.x = 118
	body.add_child(rail_scroll)
	var rail := VBoxContainer.new()
	rail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rail.add_theme_constant_override("separation", 2)
	rail_scroll.add_child(rail)
	_count = DarkRelay.label("", DarkRelay.FS_SMALL, COL_HINT)
	_count.custom_minimum_size.y = 22
	rail.add_child(_count)
	for entry in ShopPanel.STAT_TABS:
		var b := _rail_button(entry[0])
		b.pressed.connect(set_stat_tab.bind(entry[1]))
		rail.add_child(b)
		_rail_buttons[entry[1]] = b

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(scroll)
	var groups := VBoxContainer.new()
	groups.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	groups.add_theme_constant_override("separation", DarkRelay.SP_2)
	scroll.add_child(groups)
	for tier in TIER_ORDER:
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", DarkRelay.SP_2)
		groups.add_child(box)
		var head := DarkRelay.title_label(TIER_TITLES[tier], 16, COL_DIM)
		box.add_child(head)
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", DarkRelay.SP_2)
		flow.add_theme_constant_override("v_separation", DarkRelay.SP_2)
		box.add_child(flow)
		_sections[tier] = {"box": box, "flow": flow, "head": head}
	for it: ItemData in Shop.all_items():
		var tier: String = it.tier if _sections.has(it.tier) else "completed"
		var tile := _make_tile(it)
		_sections[tier].flow.add_child(tile)
		_tiles[it.id] = tile
	_sort_tiles()

	col.add_child(_build_details())
	_class_buttons["all"].set_pressed_no_signal(true)
	_rail_buttons["all"].set_pressed_no_signal(true)
	return panel


func _make_tile(it: ItemData) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = TILE_SIZE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var tip := it.display_name
	if it.stat_text() != "":
		tip += "\n" + it.stat_text()
	if it.identity != "":
		tip += "\n" + it.identity
	b.tooltip_text = NewContent.tag_item(tip + "\nRight-click or drag onto the build to add it", it)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 2)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_top = 7
	box.offset_left = 3
	box.offset_right = -3
	b.add_child(box)
	var icon := TextureRect.new()
	icon.texture = it.icon
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(TILE_ICON, TILE_ICON)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(icon)
	var name_label := DarkRelay.label(it.display_name, 12)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.max_lines_visible = 2
	name_label.custom_minimum_size = Vector2(TILE_SIZE.x - 6, 30)
	name_label.add_theme_constant_override("line_spacing", -2)
	box.add_child(name_label)
	var cost := "Free" if it.cost == 0 else str(it.cost)
	var price := DarkRelay.label(cost if it.purchasable else "-", 12, COL_GOLD)
	price.add_theme_font_override("font", DarkRelay.ui_font(600))
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(price)
	var badge := DarkRelay.label("", DarkRelay.FS_MICRO, Color("06210F"))
	badge.add_theme_font_override("font", DarkRelay.ui_font(700))
	var bs := StyleBoxFlat.new()
	bs.bg_color = COL_OK
	bs.set_corner_radius_all(DarkRelay.R_CHIP)
	bs.content_margin_left = 4
	bs.content_margin_right = 4
	badge.add_theme_stylebox_override("normal", bs)
	badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	badge.offset_left = -22
	badge.offset_top = 3
	badge.offset_right = -3
	badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.visible = false
	b.add_child(badge)
	_badges[it.id] = badge
	_style_tile(b, false)
	b.pressed.connect(select_item.bind(it))
	b.gui_input.connect(_on_tile_input.bind(it))
	b.set_drag_forwarding(func(_at: Vector2) -> Variant:
		var preview := TextureRect.new()
		preview.texture = it.icon
		preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		preview.size = Vector2(TILE_ICON, TILE_ICON)
		b.set_drag_preview(preview)
		return {"item": it.id}, Callable(), Callable())
	return b


func _style_tile(b: Button, in_build: bool) -> void:
	var border := COL_IN_BUILD if in_build else DarkRelay.HULL_EDGE
	var fill := Color("122520") if in_build else DarkRelay.INSET
	b.add_theme_stylebox_override("normal", _box(fill, border))
	b.add_theme_stylebox_override("hover", _box(DarkRelay.BUTTON_HOVER, Color(DarkRelay.UI_LINE, 0.6)))
	var sel := _box(fill, DarkRelay.UI_LINE, 2)
	sel.shadow_color = Color(DarkRelay.UI_LINE, 0.35)
	sel.shadow_size = 6
	b.add_theme_stylebox_override("pressed", sel)
	b.add_theme_stylebox_override("hover_pressed", sel)


func _build_details() -> Control:
	_details = VBoxContainer.new()
	var line := ColorRect.new()
	line.color = DarkRelay.HULL_EDGE
	line.custom_minimum_size.y = 1
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_details.add_child(line)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 16)
	_details.add_child(row)
	_d_icon = TextureRect.new()
	_d_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_d_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_d_icon.custom_minimum_size = Vector2(DETAIL_ICON, DETAIL_ICON)
	_d_icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(_d_icon)

	var scroll := ScrollContainer.new()
	# DISABLED keeps the column exactly as wide as the scroll; long stat
	# lines go in _d_stats_text (wrapped) so they never widen it.
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size.x = 120
	row.add_child(scroll)
	var main := VBoxContainer.new()
	main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main.add_theme_constant_override("separation", 6)
	scroll.add_child(main)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", DarkRelay.SP_3)
	main.add_child(name_row)
	_d_name = DarkRelay.title_label("", 24)
	_d_name.add_theme_font_override("font", DarkRelay.display_font(true))
	_d_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_d_name.custom_minimum_size.x = 60
	_d_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row.add_child(_d_name)
	_d_cost = DarkRelay.label("", 16, COL_GOLD)
	_d_cost.add_theme_font_override("font", DarkRelay.ui_font(600))
	_d_cost.size_flags_vertical = Control.SIZE_SHRINK_END
	name_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	name_row.add_child(_d_cost)
	_d_info = _wrapped(DarkRelay.FS_SMALL, COL_DIM)
	main.add_child(_d_info)
	_d_stats = HFlowContainer.new()
	_d_stats.add_theme_constant_override("h_separation", 6)
	_d_stats.add_theme_constant_override("v_separation", 4)
	main.add_child(_d_stats)
	_d_stats_text = _wrapped(DarkRelay.FS_SMALL, COL_OK)
	main.add_child(_d_stats_text)
	_d_active = _wrapped(DarkRelay.FS_SMALL, COL_FLEX)
	main.add_child(_d_active)
	_d_desc = _wrapped(DarkRelay.FS_BODY)
	main.add_child(_d_desc)
	_d_flavor = _wrapped(DarkRelay.FS_SMALL, COL_HINT)
	main.add_child(_d_flavor)

	_d_side = VBoxContainer.new()
	_d_side.add_theme_constant_override("separation", 4)
	row.add_child(_d_side)
	var side_scroll := ScrollContainer.new()
	side_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	side_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_d_side.add_child(side_scroll)
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 4)
	side_scroll.add_child(side)
	_d_recipe_title = DarkRelay.caps_label("Recipe", DarkRelay.UI_LINE)
	side.add_child(_d_recipe_title)
	_d_recipe = VBoxContainer.new()
	_d_recipe.add_theme_constant_override("separation", 3)
	side.add_child(_d_recipe)
	_d_into_title = DarkRelay.caps_label("Builds Into", DarkRelay.UI_LINE)
	side.add_child(_d_into_title)
	_d_into = HFlowContainer.new()
	_d_into.add_theme_constant_override("h_separation", 4)
	_d_into.add_theme_constant_override("v_separation", 4)
	side.add_child(_d_into)
	var acts := HBoxContainer.new()
	acts.add_theme_constant_override("separation", 6)
	_d_side.add_child(acts)
	_d_add = _button("Add To Build")
	_d_add.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_d_add.custom_minimum_size.y = DarkRelay.H_MD
	DarkRelay.make_primary(_d_add)
	_d_add.pressed.connect(func() -> void: add_item(selected))
	acts.add_child(_d_add)
	_d_replace = _button("Replace")
	_d_replace.custom_minimum_size.y = DarkRelay.H_MD
	_d_replace.pressed.connect(func() -> void: replace_item(_active_row, selected))
	acts.add_child(_d_replace)
	return _details


func _build_creator() -> Control:
	var panel := _panel()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DarkRelay.SP_2)
	panel.add_child(col)
	col.add_child(DarkRelay.caps_label("Your Build", DarkRelay.UI_LINE))
	_name = LineEdit.new()
	_name.placeholder_text = "My Build"
	_name.max_length = 32
	_name.focus_mode = Control.FOCUS_CLICK
	_name.tooltip_text = "The build's name in the shop."
	_name.add_theme_font_override("font", DarkRelay.display_font(true))
	_name.add_theme_font_size_override("font_size", DarkRelay.FS_TITLE)
	var ns := StyleBoxFlat.new()
	ns.bg_color = Color(0, 0, 0, 0)
	ns.border_color = DarkRelay.HULL_EDGE
	ns.border_width_bottom = 1
	ns.content_margin_bottom = 4
	_name.add_theme_stylebox_override("normal", ns)
	var nf := ns.duplicate() as StyleBoxFlat
	nf.border_color = DarkRelay.UI_LINE
	_name.add_theme_stylebox_override("focus", nf)
	col.add_child(_name)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	var inner := VBoxContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_theme_constant_override("separation", DarkRelay.SP_2)
	scroll.add_child(inner)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 4)
	inner.add_child(_rows)
	# Dropping an item tile anywhere in the list (not on a row) adds it.
	for target: Control in [scroll, inner, _rows]:
		target.mouse_filter = Control.MOUSE_FILTER_PASS
		target.set_drag_forwarding(Callable(), _can_drop_new, _drop_new)

	# Relic card.
	var relic := PanelContainer.new()
	var rs := DarkRelay.inset_style()
	rs.bg_color = Color("1A1830")
	rs.border_color = Color("4B3D78")
	rs.set_border_width_all(1)
	rs.set_content_margin_all(6)
	relic.add_theme_stylebox_override("panel", rs)
	inner.add_child(relic)
	var rrow := HBoxContainer.new()
	rrow.add_theme_constant_override("separation", DarkRelay.SP_2)
	relic.add_child(rrow)
	_relic_icon = TextureRect.new()
	_relic_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_relic_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_relic_icon.custom_minimum_size = Vector2(36, 36)
	rrow.add_child(_relic_icon)
	var rcol := VBoxContainer.new()
	rcol.add_theme_constant_override("separation", 0)
	rcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rrow.add_child(rcol)
	_relic_pick = OptionButton.new()
	_relic_pick.flat = true
	_relic_pick.focus_mode = Control.FOCUS_NONE
	_relic_pick.fit_to_longest_item = false
	_relic_pick.tooltip_text = "The relic this build takes."
	_relic_pick.add_item("No Relic")
	for r in _relics:
		_relic_pick.add_item(r.display_name)
	_relic_pick.item_selected.connect(func(_i: int) -> void: _refresh_relic())
	rcol.add_child(_relic_pick)
	_relic_note = DarkRelay.label("", 12, COL_HINT)
	_relic_note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_relic_note.custom_minimum_size.x = 120
	rcol.add_child(_relic_note)

	# Gold curve: one icon per item at the gold spent when it completes.
	_curve = Control.new()
	_curve.custom_minimum_size.y = 48
	_curve.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_curve.draw.connect(_draw_curve)
	_curve.resized.connect(_curve.queue_redraw)
	inner.add_child(_curve)
	var curve_labels := HBoxContainer.new()
	inner.add_child(curve_labels)
	curve_labels.add_child(DarkRelay.label("0 g", 12, COL_HINT))
	var mid := DarkRelay.label("Gold spent as each item completes", 12, COL_HINT)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	curve_labels.add_child(mid)
	_curve_total = DarkRelay.label("", 12, COL_HINT)
	curve_labels.add_child(_curve_total)

	_stat_grid = GridContainer.new()
	_stat_grid.columns = 3
	_stat_grid.add_theme_constant_override("h_separation", 6)
	_stat_grid.add_theme_constant_override("v_separation", 6)
	inner.add_child(_stat_grid)

	var total_row := HBoxContainer.new()
	col.add_child(total_row)
	var tl := DarkRelay.label("Total cost", DarkRelay.FS_BODY, COL_DIM)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	total_row.add_child(tl)
	_total = DarkRelay.title_label("", DarkRelay.FS_TITLE + 2, COL_GOLD)
	_total.add_theme_font_override("font", DarkRelay.display_font(true))
	total_row.add_child(_total)
	_problems = _wrapped(DarkRelay.FS_SMALL, COL_BAD)
	col.add_child(_problems)
	_status = _wrapped(DarkRelay.FS_SMALL, COL_OK)
	col.add_child(_status)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 6)
	col.add_child(buttons)
	_save = _button("Save Build")
	_save.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_save.custom_minimum_size = Vector2(0, DarkRelay.H_MD + 4)
	DarkRelay.make_primary(_save)
	_save.pressed.connect(save_build)
	buttons.add_child(_save)
	_delete = _button("Delete")
	_delete.custom_minimum_size = Vector2(76, DarkRelay.H_MD + 4)
	_delete.pressed.connect(delete_build)
	buttons.add_child(_delete)
	var clear := _button("Clear")
	clear.custom_minimum_size = Vector2(68, DarkRelay.H_MD + 4)
	clear.pressed.connect(func() -> void:
		build_ids.clear()
		_roles.clear()
		_active_row = -1
		_refresh_build())
	buttons.add_child(clear)
	return panel


# ------------------------------------------------------------ browser

## Shows only items for class tab `cls` ("all" for every item).
func set_class_tab(cls: String) -> void:
	class_tab = cls if _class_buttons.has(cls) else "all"
	for key in _class_buttons:
		(_class_buttons[key] as Button).set_pressed_no_signal(key == class_tab)
	_apply_filters()


## Shows only items that give stat tab `key` (a ShopPanel.STAT_TABS key).
func set_stat_tab(key: String) -> void:
	stat_tab = key if _rail_buttons.has(key) else "all"
	for k in _rail_buttons:
		(_rail_buttons[k] as Button).set_pressed_no_signal(k == stat_tab)
	_apply_filters()


func clear_filters() -> void:
	_search.text = ""
	class_tab = "all"
	set_stat_tab("all")
	set_class_tab("all")


func _apply_filters() -> void:
	var query := _search.text.strip_edges().to_lower()
	var chips := ShopPanel.stat_chips() if query != "" else []
	var shown := 0
	var per_tier := {}
	for it: ItemData in Shop.all_items():
		var ok := Shop.in_class(it, class_tab) and ShopPanel.stat_tab_matches(stat_tab, it)
		if ok and query != "":
			ok = ShopPanel.matches_search(it, query, chips)
		(_tiles[it.id] as Button).visible = ok
		if ok:
			shown += 1
			var tier: String = it.tier if _sections.has(it.tier) else "completed"
			per_tier[tier] = per_tier.get(tier, 0) + 1
	for tier in _sections:
		var n: int = per_tier.get(tier, 0)
		_sections[tier].box.visible = n > 0
		_sections[tier].head.text = "%s  %d" % [TIER_TITLES[tier], n]
	_count.text = "%d items" % shown


## Orders the tiles in each tier by cost or by name.
func _sort_tiles() -> void:
	var by_name := _sort != null and _sort.selected == 1
	for tier in _sections:
		var flow: HFlowContainer = _sections[tier].flow
		var tiles := flow.get_children()
		var ids := {}
		for id in _tiles:
			ids[_tiles[id]] = Shop.get_item(id)
		tiles.sort_custom(func(a, b) -> bool:
			var x: ItemData = ids[a]
			var y: ItemData = ids[b]
			if not by_name and x.cost != y.cost:
				return x.cost < y.cost
			return x.display_name < y.display_name)
		for i in tiles.size():
			flow.move_child(tiles[i], i)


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
	for box: Control in [_d_recipe, _d_into, _d_stats]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	if selected == null:
		return
	_d_icon.texture = selected.icon
	_d_name.text = selected.display_name
	_d_cost.text = ("%d g" % selected.cost) if selected.purchasable else "Not sold"
	var info := PackedStringArray()
	info.append("%s item" % TIER_TITLES.get(selected.tier, selected.tier.capitalize()).trim_suffix("s"))
	if selected.identity != "":
		info.append(selected.identity)
	if selected.ward_slot:
		info.append("goes in the ward slot")
	if selected.unique:
		info.append("limit one")
	if selected.is_consumable():
		info.append("stacks to %d in one slot" % selected.max_stack)
	if selected.unique_group != "":
		info.append("one %s item at a time" % selected.unique_group)
	var classes := Shop.classes_of(selected)
	if not classes.is_empty():
		info.append("shop tabs: " + ("all classes" if classes.size() == Shop.CLASSES.size() else ", ".join(classes)))
	_d_info.text = " · ".join(info)
	var stats := selected.stat_text() if not selected.is_consumable() else selected.restore_text()
	var long_lines := PackedStringArray()
	if stats != "":
		for part in stats.split(", "):
			if part.length() > CHIP_MAX_CHARS:
				long_lines.append(part)
			else:
				_d_stats.add_child(_chip(part, COL_OK))
	_d_stats_text.text = "\n".join(long_lines)
	_d_stats_text.visible = not long_lines.is_empty()
	_d_active.visible = selected.active != null
	if selected.active != null:
		var a: AbilityData = selected.active
		_d_active.text = "Active: %s (%d s cooldown). %s" % [a.display_name, roundi(a.cooldown), AbilityText.effect(a, 0)]
	# Descriptions are "flavor\n\nwhat it does": the effect leads here.
	var parts := selected.description.split("\n\n", false, 1)
	_d_desc.text = parts[1] if parts.size() > 1 else selected.description
	_d_flavor.text = parts[0] if parts.size() > 1 else ""
	_d_desc.visible = _d_desc.text != ""
	_d_flavor.visible = _d_flavor.text != ""
	_d_recipe_title.visible = not selected.recipe.is_empty()
	_d_recipe.visible = _d_recipe_title.visible
	var parts_cost := 0
	for cid in selected.recipe:
		var comp := Shop.get_item(cid)
		if comp == null:
			continue
		parts_cost += comp.cost
		_d_recipe.add_child(_recipe_row(comp))
	if not selected.recipe.is_empty():
		var combine := DarkRelay.label("+ Combine   %d" % maxi(0, selected.cost - parts_cost), 12, COL_HINT)
		combine.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_d_recipe.add_child(combine)
	var into := Shop.builds_into(selected.id)
	_d_into_title.visible = not into.is_empty()
	_d_into.visible = _d_into_title.visible
	for it: ItemData in into:
		var b := _button("")
		b.icon = it.icon
		b.theme_type_variation = DarkRelay.ICON_BUTTON
		b.expand_icon = true
		b.flat = true
		b.custom_minimum_size = Vector2(36, 36)
		b.tooltip_text = "%s (%d)" % [it.display_name, it.cost]
		b.pressed.connect(select_item.bind(it))
		_d_into.add_child(b)
	_refresh_add_button()


func _recipe_row(comp: ItemData) -> Button:
	var b := _button("")
	b.custom_minimum_size.y = 30
	b.tooltip_text = comp.identity
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 4
	row.offset_right = -8
	row.add_theme_constant_override("separation", 6)
	b.add_child(row)
	var icon := TextureRect.new()
	icon.texture = comp.icon
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(24, 24)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var n := DarkRelay.label(comp.display_name, DarkRelay.FS_SMALL)
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(n)
	var c := DarkRelay.label(str(comp.cost), DarkRelay.FS_SMALL, COL_GOLD)
	c.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(c)
	b.pressed.connect(select_item.bind(comp))
	return b


func _refresh_add_button() -> void:
	if selected == null:
		return
	var why := _why_cannot_add(selected)
	_d_add.disabled = why != ""
	_d_add.text = "Add To Build" if why == "" else why
	var can_replace := _active_row >= 0 and _active_row < build_ids.size() and why == ""
	_d_replace.visible = can_replace
	if can_replace:
		_d_replace.text = "Replace Slot %d" % (_active_row + 1)


## "" if `it` can go in the build, else a short reason for the button.
func _why_cannot_add(it: ItemData) -> String:
	if not it.purchasable:
		return "Not Sold In The Shop"
	if build_ids.has(it.id):
		return "Already In The Build"
	return ""


# ----------------------------------------------------- Voyager picking

func _on_champion_picked(index: int) -> void:
	if _champions.is_empty() or index < 0 or index >= _champions.size():
		return
	_champ_index = index
	var d: ChampionData = _champions[index]
	_v_portrait.texture = AbilityIcons.portrait(d)
	_v_splash.texture = AbilityIcons.splash(d)
	_v_name.text = d.display_name.to_upper()
	_v_title.text = d.title
	_v_title.visible = d.title != ""
	for c in _v_chips.get_children():
		c.queue_free()
	_v_chips.add_child(_chip(d.champion_class, VoyagerSelectLayout.class_color(d)))
	_v_chips.add_child(_chip(d.attack_style(), COL_DIM))
	_v_chips.add_child(_chip(d.faction, COL_DIM))
	# The item list opens on the Voyager's class tab.
	set_class_tab(d.champion_class if Shop.CLASSES.has(d.champion_class) else "all")
	_fill_starts()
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
	if _champions.is_empty() or _champ_index < 0:
		return null
	return _champions[_champ_index]


## Opens the Voyager picker: a searchable grid of portraits.
func open_picker() -> void:
	if _picker == null:
		_build_picker()
	_picker_search.text = ""
	_filter_picker()
	_picker.visible = true


func _build_picker() -> void:
	_picker = Control.new()
	_picker.name = "VoyagerPicker"
	_picker.set_anchors_preset(Control.PRESET_FULL_RECT)
	_picker.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_picker)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			_picker.visible = false)
	_picker.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picker.add_child(center)
	var panel := PanelContainer.new()
	var ws := DarkRelay.window_style()
	ws.set_content_margin_all(DarkRelay.SP_3)
	panel.add_theme_stylebox_override("panel", ws)
	panel.custom_minimum_size = Vector2(minf(760, size.x - 80), minf(560, size.y - 80))
	center.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DarkRelay.SP_2)
	panel.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", DarkRelay.SP_2)
	col.add_child(head)
	head.add_child(DarkRelay.title_label("Choose A Voyager", DarkRelay.FS_TITLE))
	_picker_search = LineEdit.new()
	_picker_search.placeholder_text = "Search Voyagers or classes"
	_picker_search.clear_button_enabled = true
	_picker_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_picker_search.text_changed.connect(func(_t: String) -> void: _filter_picker())
	head.add_child(_picker_search)
	var close_btn := _button("Close")
	close_btn.pressed.connect(func() -> void: _picker.visible = false)
	head.add_child(close_btn)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	var flow := HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	scroll.add_child(flow)
	for i in _champions.size():
		var d: ChampionData = _champions[i]
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(80, 98)
		b.tooltip_text = "%s\n%s" % [d.display_name, d.class_and_style()]
		b.add_theme_stylebox_override("normal", _box(DarkRelay.INSET, DarkRelay.HULL_EDGE))
		b.add_theme_stylebox_override("hover", _box(DarkRelay.BUTTON_HOVER, d.color_tint))
		var v := VBoxContainer.new()
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.offset_top = 4
		v.add_theme_constant_override("separation", 2)
		b.add_child(v)
		var pic := TextureRect.new()
		pic.texture = AbilityIcons.portrait(d)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.custom_minimum_size = Vector2(68, 68)
		pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(pic)
		var n := DarkRelay.label(d.display_name, 12)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		n.custom_minimum_size.x = 76
		v.add_child(n)
		b.pressed.connect(func() -> void:
			_picker.visible = false
			_on_champion_picked(i))
		flow.add_child(b)
		_picker_tiles.append(b)


func _filter_picker() -> void:
	var q := _picker_search.text.strip_edges().to_lower()
	for i in _picker_tiles.size():
		var d: ChampionData = _champions[i]
		(_picker_tiles[i] as Button).visible = q == "" or d.display_name.to_lower().contains(q) or d.champion_class.to_lower().contains(q)


# --------------------------------------------------- starting points

func _fill_starts() -> void:
	for c in _start_cards:
		c.queue_free()
	_start_cards.clear()
	_start_sources.clear()
	var data := current_champion()
	_add_start_card({"kind": "empty", "index": -1}, "Empty Build", "Start from nothing.", [], "")
	var rec := Shop.recommended_paths(data)
	for i in rec.size():
		var p: Dictionary = rec[i]
		_add_start_card({"kind": "recommended", "index": i}, str(p.get("name", "Path %d" % (i + 1))),
				str(p.get("tag", "")), ChampionBuilds.path_items(p, true), "Recommended")
	var saved := SavedBuilds.paths_for(data)
	for i in saved.size():
		var p: Dictionary = saved[i]
		_add_start_card({"kind": "saved", "index": i}, str(p.get("name", "Build %d" % (i + 1))),
				"Your build.", ChampionBuilds.path_items(p, true), "Saved")


func _add_start_card(src: Dictionary, title: String, sub: String, ids: Array, tag: String) -> void:
	var index := _start_sources.size()
	_start_sources.append(src)
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.tooltip_text = sub
	card.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_on_start_picked(index))
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 2)
	card.add_child(col)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	var t := DarkRelay.label(title, DarkRelay.FS_BODY)
	t.add_theme_font_override("font", DarkRelay.ui_font(600))
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(t)
	if tag != "":
		var tag_col := COL_GOLD if tag == "Saved" else Color("7FC8FF")
		var tl := DarkRelay.label(tag, DarkRelay.FS_MICRO, tag_col)
		tl.add_theme_font_override("font", DarkRelay.ui_font(700))
		var ts := StyleBoxFlat.new()
		ts.bg_color = Color(tag_col, 0.12)
		ts.set_corner_radius_all(DarkRelay.R_CHIP)
		ts.content_margin_left = 6
		ts.content_margin_right = 6
		tl.add_theme_stylebox_override("normal", ts)
		tl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head.add_child(tl)
	var s := DarkRelay.label(sub, 12, COL_HINT)
	s.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	s.custom_minimum_size.x = 60
	col.add_child(s)
	if not ids.is_empty():
		var icons := HBoxContainer.new()
		icons.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icons.add_theme_constant_override("separation", 3)
		col.add_child(icons)
		for id in ids.slice(0, 8):
			var it := Shop.get_item(id)
			if it == null:
				continue
			var ic := TextureRect.new()
			ic.texture = it.icon
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.custom_minimum_size = Vector2(START_ICON, START_ICON)
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			icons.add_child(ic)
	_starts.add_child(card)
	_start_cards.append(card)
	_style_start(index, false)


func _style_start(i: int, on: bool) -> void:
	var sb := _box(Color("14223A") if on else DarkRelay.INSET, DarkRelay.UI_LINE if on else DarkRelay.HULL_EDGE)
	if on:
		sb.border_width_left = 3
	sb.content_margin_left = 12
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	(_start_cards[i] as PanelContainer).add_theme_stylebox_override("panel", sb)


func _on_start_picked(index: int) -> void:
	if index < 0 or index >= _start_sources.size():
		return
	_start_index = index
	for i in _start_cards.size():
		_style_start(i, i == index)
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
	# Reasons from the path ("Health and both resists") show under each row.
	_reasons.clear()
	for pick in ChampionBuilds.starting_picks(path):
		if pick.size() > 1:
			_reasons[pick[0]] = str(pick[1])
	for role in ["core", "flex", "consumables"]:
		for pick in path.get(role, []):
			_roles[pick[0]] = role
			if pick.size() > 1:
				_reasons[pick[0]] = str(pick[1])
	build_ids = ChampionBuilds.path_items(path, true)
	var relic: String = path.get("relic", [""])[0]
	_relic_pick.select(0)
	for i in _relics.size():
		if _relics[i].id == relic:
			_relic_pick.select(i + 1)
	_active_row = -1
	_status.text = ""
	_refresh_relic()
	_refresh_build()


# ------------------------------------------------------- build editing

func add_item(it: ItemData) -> void:
	if it == null or _why_cannot_add(it) != "":
		return
	_roles[it.id] = SavedBuilds.default_role(it, _roles.values().count("core"))
	build_ids.append(it.id)
	_status.text = ""
	_refresh_build()


func _can_drop_new(_at: Vector2, data: Variant) -> bool:
	if not (data is Dictionary and data.has("item")):
		return false
	var it := Shop.get_item(data.item)
	return it != null and _why_cannot_add(it) == ""


func _drop_new(_at: Vector2, data: Variant) -> void:
	add_item(Shop.get_item(data.item))


## Puts `it` in place of the item at `index`, keeping that row's group.
func replace_item(index: int, it: ItemData) -> void:
	if it == null or index < 0 or index >= build_ids.size() or _why_cannot_add(it) != "":
		return
	var old: String = build_ids[index]
	_roles[it.id] = _roles.get(old, SavedBuilds.default_role(it, 0))
	_roles.erase(old)
	build_ids[index] = it.id
	_status.text = ""
	_refresh_build()


func _remove(index: int) -> void:
	_roles.erase(build_ids[index])
	build_ids.remove_at(index)
	_active_row = -1
	_refresh_build()


## Moves an item earlier or later within its group.
func _move(index: int, step: int) -> void:
	if not _can_move(index, step):
		return
	var tmp = build_ids[index]
	build_ids[index] = build_ids[index + step]
	build_ids[index + step] = tmp
	_active_row = -1
	_refresh_build()


func _can_move(index: int, step: int) -> bool:
	var to := index + step
	if to < 0 or to >= build_ids.size():
		return false
	var role = _roles.get(build_ids[index])
	return role != null and role == _roles.get(build_ids[to])


## Drops the row at `from` onto row `to`: it takes that spot and that group.
func _drop_row(from: int, to: int) -> void:
	if from == to or from < 0 or to < 0 or from >= build_ids.size() or to >= build_ids.size():
		return
	var id: String = build_ids[from]
	_roles[id] = _roles.get(build_ids[to], _roles[id])
	build_ids.remove_at(from)
	build_ids.insert(to, id)
	_active_row = -1
	_refresh_build()


## Puts item `id` in group `role` (a SavedBuilds.ROLE_LABELS key).
func set_role(id: String, role: String) -> void:
	if not build_ids.has(id) or not SavedBuilds.ROLE_LABELS.has(role):
		return
	_roles[id] = role
	_active_row = -1
	_refresh_build()


## Stable partition so the editor always shows the same buy order as the shop.
func _group_roles() -> void:
	var ordered := []
	var groups := {}
	var core_count := 0
	for id in build_ids:
		# A saved build can name an item that no longer exists: drop it.
		var item := Shop.get_item(id)
		if item == null:
			_roles.erase(id)
			continue
		var role = _roles.get(id)
		if not SavedBuilds.ROLE_LABELS.has(role):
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


# Gold paid at each step of build_ids (same order), for the curve and role
# totals. By step, not id: a loaded build can list an item twice.
var _step_costs: Array[int] = []


func _consume_parts(it: ItemData, held: Array) -> int:
	var credit := 0
	for id in it.recipe:
		var part := Shop.get_item(id)
		if part == null:
			continue
		if held.has(id):
			held.erase(id)
			credit += part.cost
		else:
			credit += _consume_parts(part, held)
	return credit


func _refresh_build() -> void:
	_group_roles()
	var held := []
	_step_costs.clear()
	for id in build_ids:
		var item := Shop.get_item(id)
		_step_costs.append(maxi(0, item.cost - _consume_parts(item, held)))
		held.append(id)
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	var last_role := ""
	for i in build_ids.size():
		var role: String = _roles[build_ids[i]]
		if role != last_role:
			_rows.add_child(_group_header(role))
			last_role = role
		_rows.add_child(_make_row(i, Shop.get_item(build_ids[i])))
	if build_ids.is_empty():
		_rows.add_child(DarkRelay.label("No items yet. Right-click or drag items from the middle.", DarkRelay.FS_SMALL, COL_HINT))

	var total := 0
	var sum := ItemData.new()
	for cost in _step_costs:
		total += cost
	# Only items left after the last upgrade give stats.
	for id in held:
		var it := Shop.get_item(id)
		if it.tier == "starter":
			continue
		for f in ItemData.STAT_FIELDS:
			sum.set(f, sum.stat(f) + it.stat(f))
	_total.text = "%d g" % total
	_curve_total.text = "%d g" % total
	_fill_stat_grid(sum.stat_text())
	_curve.queue_redraw()
	var problems := SavedBuilds.problems(build_ids)
	_problems.text = "\n".join(problems)
	_problems.visible = not problems.is_empty()
	_save.disabled = not problems.is_empty() or current_champion() == null
	_save.text = "Save Changes" if edit_index >= 0 else "Save Build"
	_delete.disabled = edit_index < 0
	for id in _tiles:
		var at := build_ids.find(id)
		_style_tile(_tiles[id], at >= 0)
		(_badges[id] as Label).visible = at >= 0
		(_badges[id] as Label).text = str(at + 1)
	_refresh_add_button()


func _group_header(role: String) -> Control:
	var row := HBoxContainer.new()
	var gold := 0
	for i in build_ids.size():
		if _roles.get(build_ids[i]) == role:
			gold += _step_costs[i]
	var t := DarkRelay.caps_label(SavedBuilds.ROLE_LABELS[role], COL_DIM)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(t)
	var g := DarkRelay.label("%d g" % gold, DarkRelay.FS_MICRO, COL_GOLD)
	g.add_theme_font_override("font", DarkRelay.ui_font(700))
	row.add_child(g)
	return row


func _make_row(index: int, it: ItemData) -> Control:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.tooltip_text = "%s\nDrag to reorder. Drop an item here to replace it." % it.display_name
	var sb := _box(DarkRelay.INSET, DarkRelay.UI_LINE if index == _active_row else DarkRelay.HULL_EDGE)
	sb.set_content_margin_all(5)
	panel.add_theme_stylebox_override("panel", sb)
	panel.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_active_row = index
			select_item(it)
			# Keep the pressed row alive until Godot starts the drag.
			for sibling in _rows.get_children():
				if sibling is PanelContainer:
					var style := sibling.get_theme_stylebox("panel") as StyleBoxFlat
					style.border_color = DarkRelay.UI_LINE if sibling == panel else DarkRelay.HULL_EDGE)
	panel.set_drag_forwarding(
		func(_at: Vector2) -> Variant:
			var preview := TextureRect.new()
			preview.texture = it.icon
			preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			preview.size = Vector2(ROW_ICON, ROW_ICON)
			panel.set_drag_preview(preview)
			return {"row": index},
		func(_at: Vector2, data: Variant) -> bool:
			return data is Dictionary and (data.has("row") or (data.has("item") and _why_cannot_add(Shop.get_item(data.item)) == "")),
		func(_at: Vector2, data: Variant) -> void:
			if data.has("row"):
				_drop_row(data.row, index)
			else:
				replace_item(index, Shop.get_item(data.item)))
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	panel.add_child(row)
	var num := DarkRelay.label("⋮ %d" % (index + 1), DarkRelay.FS_SMALL, COL_HINT)
	num.custom_minimum_size.x = 26
	num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(num)
	var icon := TextureRect.new()
	icon.texture = it.icon
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(ROW_ICON, ROW_ICON)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var text := VBoxContainer.new()
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 0)
	row.add_child(text)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_child(top)
	var n := DarkRelay.label(it.display_name, DarkRelay.FS_BODY)
	n.add_theme_font_override("font", DarkRelay.ui_font(600))
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	n.custom_minimum_size.x = 40
	top.add_child(n)
	var bottom := HBoxContainer.new()
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_theme_constant_override("separation", 6)
	text.add_child(bottom)
	var why: String = _reasons.get(it.id, it.identity)
	var w := DarkRelay.label(why, 12, COL_HINT)
	w.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	w.custom_minimum_size.x = 30
	w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(w)
	var price := DarkRelay.label(str(_step_costs[index]), 12, COL_GOLD)
	price.add_theme_font_override("font", DarkRelay.ui_font(600))
	bottom.add_child(price)
	row.add_child(_role_toggle(it))
	var x := _glyph_btn("close")
	x.tooltip_text = "Remove"
	x.flat = true
	x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	x.pressed.connect(_remove.bind(index))
	row.add_child(x)
	return panel


## A segmented Start / Core / Flex toggle (Start / Consumable for consumables).
func _role_toggle(it: ItemData) -> Control:
	var current: String = _roles[it.id]
	var roles := ["start", "consumables"] if it.is_consumable() else ["start", "core", "flex"]
	if not roles.has(current):
		roles.append(current)
	var seg := HBoxContainer.new()
	seg.name = "Roles"
	seg.add_theme_constant_override("separation", 0)
	seg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for role in roles:
		var b := Button.new()
		b.name = role
		b.text = ROLE_SHORT[role]
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = "Buy it as %s" % SavedBuilds.ROLE_LABELS[role]
		b.add_theme_font_size_override("font_size", DarkRelay.FS_MICRO)
		b.add_theme_font_override("font", DarkRelay.ui_font(600))
		var off := _box(Color(0, 0, 0, 0), DarkRelay.HULL_EDGE)
		off.set_corner_radius_all(0)
		off.content_margin_left = 4
		off.content_margin_right = 4
		off.content_margin_top = 2
		off.content_margin_bottom = 2
		var on := off.duplicate() as StyleBoxFlat
		on.bg_color = Color(DarkRelay.UI_LINE, 0.18)
		b.add_theme_stylebox_override("normal", off)
		b.add_theme_stylebox_override("hover", on)
		b.add_theme_stylebox_override("pressed", on)
		b.add_theme_stylebox_override("hover_pressed", on)
		b.add_theme_color_override("font_color", COL_HINT)
		for c in ["font_pressed_color", "font_hover_pressed_color", "font_hover_color"]:
			b.add_theme_color_override(c, DarkRelay.UI_LINE)
		b.set_pressed_no_signal(role == current)
		b.pressed.connect(set_role.bind(it.id, role))
		seg.add_child(b)
	return seg


func _fill_stat_grid(stats: String) -> void:
	for c in _stat_grid.get_children():
		c.queue_free()
	if stats == "":
		return
	for part in stats.split(", "):
		# "+1425 health" -> "1425" over "Health".
		var cut := part.find(" ")
		var value := part.substr(0, cut).trim_prefix("+")
		var what := part.substr(cut + 1)
		var tile := PanelContainer.new()
		var sb := _box(DarkRelay.INSET, DarkRelay.HULL_EDGE)
		sb.set_content_margin_all(6)
		sb.content_margin_left = 10
		tile.add_theme_stylebox_override("panel", sb)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		tile.add_child(v)
		var big := DarkRelay.title_label(value, DarkRelay.FS_SUB, COL_OK)
		big.add_theme_font_override("font", DarkRelay.display_font(true))
		v.add_child(big)
		var small := DarkRelay.label(what[0].to_upper() + what.substr(1) if what != "" else "", 12, COL_HINT)
		small.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		small.custom_minimum_size.x = 40
		v.add_child(small)
		_stat_grid.add_child(tile)


## The gold curve: a bar from 0 to the build's total with each item's icon
## at the gold spent when it completes (buy order).
func _draw_curve() -> void:
	var w := _curve.size.x
	var bar_y := _curve.size.y - 10.0
	var bar := Rect2(0, bar_y, w, 6)
	var cols := [Color("1F7A44"), DarkRelay.GOOD, DarkRelay.UI_LINE, DarkRelay.NEBULA]
	var steps := 24
	for s in steps:
		var t := float(s) / steps
		var seg := int(t * (cols.size() - 1))
		var c: Color = (cols[seg] as Color).lerp(cols[mini(seg + 1, cols.size() - 1)], t * (cols.size() - 1) - seg)
		_curve.draw_rect(Rect2(bar.position.x + bar.size.x * t, bar_y, bar.size.x / steps + 1, 6), c)
	var total := 0
	for cost in _step_costs:
		total += cost
	if total <= 0:
		return
	var spent := 0
	var icon := 24.0
	for i in build_ids.size():
		var it := Shop.get_item(build_ids[i])
		spent += _step_costs[i]
		var x := clampf(w * spent / total, icon, w)
		_curve.draw_line(Vector2(x - icon * 0.5, icon + 2), Vector2(x - icon * 0.5, bar_y), COL_HINT, 2)
		if it.icon != null:
			_curve.draw_texture_rect(it.icon, Rect2(x - icon, 0, icon, icon), false)


func _refresh_relic() -> void:
	var r: RelicData = _relics[_relic_pick.selected - 1] if _relic_pick.selected > 0 else null
	_relic_icon.texture = AbilityIcons.relic(r) if r != null else null
	_relic_icon.visible = r != null
	_relic_note.text = "Relic · " + (r.effect_text_at(0).split("\n")[0] if r != null else "none chosen")
	_relic_note.tooltip_text = r.text_at(0) if r != null else ""
	_relic_note.mouse_filter = Control.MOUSE_FILTER_PASS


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
	_fill_starts()
	_select_saved(edit_index)
	_status.text = "Saved. The shop lists it first (gold number) when you play %s." % data.display_name


func delete_build() -> void:
	var data := current_champion()
	if data == null or edit_index < 0:
		return
	SavedBuilds.delete_build(SavedBuilds.champion_id(data), edit_index)
	_fill_starts()
	_on_start_picked(0)
	_status.text = "Build deleted."


func _select_saved(index: int) -> void:
	for i in _start_sources.size():
		if _start_sources[i].kind == "saved" and _start_sources[i].index == index:
			_start_index = i
	for i in _start_sources.size():
		_style_start(i, i == _start_index)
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


func _box(fill: Color, border: Color, width := 1) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(DarkRelay.R_CTL)
	sb.corner_detail = 1
	return sb


func _wrapped(font_size: int, col = null) -> Label:
	var l := DarkRelay.label("", font_size, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 80
	return l


## A small rounded tag ("+350 Health", "Tank").
func _chip(t: String, col: Color) -> Label:
	var l := DarkRelay.label(t, DarkRelay.FS_SMALL, col)
	var sb := StyleBoxFlat.new()
	sb.bg_color = DarkRelay.INSET
	sb.border_color = Color(col, 0.4)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(DarkRelay.R_CHIP)
	sb.corner_detail = 1
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	l.add_theme_stylebox_override("normal", sb)
	return l


func _button(t: String) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", DarkRelay.FS_BODY)
	return b


## A class tab: flat text with a cyan underline when chosen.
func _tab_button(t: String) -> Button:
	var b := _button(t)
	b.toggle_mode = true
	var off := StyleBoxFlat.new()
	off.bg_color = Color(0, 0, 0, 0)
	off.content_margin_left = 10
	off.content_margin_right = 10
	off.content_margin_top = 6
	off.content_margin_bottom = 8
	var on := off.duplicate() as StyleBoxFlat
	on.border_color = DarkRelay.UI_LINE
	on.border_width_bottom = 2
	var hover := off.duplicate() as StyleBoxFlat
	hover.bg_color = Color(DarkRelay.UI_LINE, 0.08)
	b.add_theme_stylebox_override("normal", off)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", on)
	b.add_theme_stylebox_override("hover_pressed", on)
	b.add_theme_color_override("font_color", COL_DIM)
	for c in ["font_pressed_color", "font_hover_pressed_color", "font_hover_color"]:
		b.add_theme_color_override(c, DarkRelay.SIGNAL)
	return b


## A stat rail entry: left-aligned, cyan tint and edge when chosen.
func _rail_button(t: String) -> Button:
	var b := _button(t)
	b.toggle_mode = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 14)
	b.custom_minimum_size.y = 28
	var off := StyleBoxFlat.new()
	off.bg_color = Color(0, 0, 0, 0)
	off.set_corner_radius_all(DarkRelay.R_CHIP)
	off.corner_detail = 1
	off.content_margin_left = 10
	var on := off.duplicate() as StyleBoxFlat
	on.bg_color = Color(DarkRelay.UI_LINE, 0.14)
	on.border_color = DarkRelay.UI_LINE
	on.border_width_left = 2
	var hover := off.duplicate() as StyleBoxFlat
	hover.bg_color = Color(DarkRelay.UI_LINE, 0.07)
	b.add_theme_stylebox_override("normal", off)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", on)
	b.add_theme_stylebox_override("hover_pressed", on)
	b.add_theme_color_override("font_color", COL_DIM)
	for c in ["font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, DarkRelay.UI_LINE)
	b.add_theme_color_override("font_hover_color", DarkRelay.SIGNAL)
	return b


## A small square button that shows a drawn glyph (see DarkRelay.glyph_icon).
func _glyph_btn(kind: String) -> Button:
	var b := _button("")
	b.icon = DarkRelay.glyph_icon(kind)
	b.theme_type_variation = DarkRelay.ICON_BUTTON
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(26, 26)
	return b
