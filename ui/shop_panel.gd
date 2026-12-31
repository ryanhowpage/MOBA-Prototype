class_name ShopPanel
extends PanelContainer
## The shop window. P opens and closes it, Escape closes it.
##
## Items are grouped by tier. Consumables stack in one item slot; their tiles
## show how many you hold. Left-click an item to see its stats and its build
## path (BuildTree: what it builds into, and its recipe tree with the parts
## you own); right-click it (or press Buy) to buy it. Prices shown are what
## you would pay now, after components you already own.
##
## The build path stays on the item you are building (build_target): clicking
## one of its parts in the tree shows that part's details and Buy button
## without leaving the tree, and right-clicking a part of it anywhere (tree,
## catalog tile or recommended pick) buys it and keeps the view where it is.
## An item you own opens with its slot, so it can be sold from the catalog too.
##
## The search box matches item names, identities and stat names ("NRG",
## "kinetic", "lifesteal"); stat_chips() gives it every stat's name, read from
## ItemData.STAT_FIELDS, so a new stat field is searchable with no code change
## (STAT_CHIPS only gives fields short names and groups related ones).
##
## The class tabs under the search row (All, then Shop.CLASSES) show only items
## meant for that Voyager class (Shop.classes_of; an item can be under
## several). The stat tabs on the left rail (STAT_TABS) show only items that
## give that stat. Both combine with each other, the search and Can Afford;
## each tab keeps the tier sections (components, advanced, completed). The
## recommended build shows on top under All with All Stats.
##
## "Buy Next" in the footer buys the next step toward the shown recommended
## path's next item (the item, or a component of it you can afford). The
## details' Pin button adds an item to the quick-buy queue (QuickBuy), which
## buys toward pinned items by itself whenever you can shop; the HUD's
## QuickBuyBar shows the queue and its own Buy Next button.
##
## Recommended picks show what each costs now (gold if you can pay, red if
## not) or Owned. Filters: Can Afford hides what you can't pay for, the sort
## dropdown orders each section. Hovering an item (or selecting it) shows your stats
## before and after buying it ("KIN 58 -> 83"); Undo names what it reverts.
## Drag the panel's left or bottom edge to resize it (the HUD remembers it).
##
## This panel never changes game state itself: buying, selling and undo go
## through the champion's orders (order_buy, order_sell, order_undo), and the
## Shop rules decide what is allowed (own fountain or dead, gold, free slots).

const TILE_SIZE := Vector2(196, 30)
const TILE_ICON := 24
## The widest an item name can be beside a four-digit price; longer ones are
## written a size smaller.
const TILE_NAME_W := 119.0
const RAIL_WIDTH := 108
## Stat tabs on the left rail: [label, key, ItemData fields]. A tab matches
## an item that gives any of its fields; "active" matches items with an
## active. "all" shows every item.
const STAT_TABS := [
	["All Stats", "all", []], ["KIN", "kin", ["attack_damage"]], ["NRG", "nrg", ["ability_power", "ability_power_pct"]],
	["Attack Speed", "attack_speed", ["attack_speed_pct"]],
	["Crit", "crit", ["crit_chance", "crit_damage", "spell_crit_chance", "spell_crit_damage"]],
	["Kinetic Pen", "kinetic_pen", ["armor_pen", "flat_armor_pen"]],
	["Energy Pen", "energy_pen", ["energy_pen", "flat_energy_pen"]],
	["Health", "health", ["max_hp", "max_hp_pct"]], ["K.Res", "kinetic_resist", ["armor"]],
	["E.Res", "energy_resist", ["energy_resist"]], ["Haste", "haste", ["ability_haste"]],
	["Mana", "mana", ["max_mana", "mana_regen"]],
	["Sustain", "sustain", ["lifesteal", "spell_drain", "hp_regen"]],
	["Heal & Shield", "heal_shield", ["heal_shield_power"]],
	["Move Speed", "move_speed", ["move_speed"]], ["Tenacity", "tenacity", ["tenacity"]],
	["Active", "active", []], ["Boots", "boots", []],
]
const DETAILS_WIDTH := 300
const DETAIL_ICON := 56
const TIER_TITLES := {"consumable": "Consumables", "starter": "Starter", "component": "Components", "advanced": "Advanced", "completed": "Completed"}
const COL_OK := DarkRelay.GOOD
const COL_GOLD := DarkRelay.GOLD
const COL_BAD := Color(1.0, 0.45, 0.4)
## A price you can't pay yet: grey, so gold always means "you can buy this",
## but light enough to read.
const COL_CANT := DarkRelay.TEXT_2
const COL_DIM := DarkRelay.TEXT_2
const COL_FLEX := Color(1.0, 0.7, 0.42)
const REC_ICON := 40
## Stat search words: [label, [ItemData fields]]. One matches an item that
## gives any of its fields. Fields in ItemData.STAT_FIELDS that are not listed
## get a word of their own named from the field.
const STAT_CHIPS := [
	["KIN", ["attack_damage"]], ["NRG", ["ability_power", "ability_power_pct"]],
	["Attack Speed", ["attack_speed_pct"]], ["Crit", ["crit_chance", "crit_damage"]],
	["Spell Crit", ["spell_crit_chance", "spell_crit_damage"]],
	["Kinetic Pen", ["armor_pen", "flat_armor_pen"]], ["Energy Pen", ["energy_pen", "flat_energy_pen"]],
	["Lifesteal", ["lifesteal"]], ["Haste", ["ability_haste"]],
	["Health", ["max_hp"]], ["Kinetic Resist", ["armor"]], ["Energy Resist", ["energy_resist"]],
	["Tenacity", ["tenacity"]], ["Mana", ["max_mana"]], ["Health Regen", ["hp_regen"]],
	["Mana Regen", ["mana_regen"]], ["Move Speed", ["move_speed"]],
	["Heal And Shield", ["heal_shield_power"]], ["Max Health %", ["max_hp_pct"]],
]
## Full stat names the search box also matches for a label, so "kinetic"
## finds KIN items and "energy" finds NRG items.
const CHIP_ALIASES := {"KIN": "kinetic", "NRG": "energy"}
## Search words that are not stats: [label, key].
const EXTRA_CHIPS := [["Active", "active"], ["Boots", "boots"]]
## Catalog orders: [dropdown text, key]. "tier" is the data order.
const SORTS := [["Sort: Default", "tier"], ["Price: Low To High", "price_up"],
		["Price: High To Low", "price_down"], ["Name: A To Z", "name"]]
## Stat preview rows: [field on the champion, label, format]. The format is
## "int", "dec1", "dec2" or "pct" (shown as a percentage).
const PREVIEW_STATS := [
	["attack_damage", "KIN", "int"], ["ability_power", "NRG", "int"],
	["attack_speed", "Attack Speed", "dec2"], ["crit_chance", "Crit Chance", "pct"],
	["crit_damage", "Crit Damage", "pct"], ["spell_crit_chance", "Spell Crit Chance", "pct"],
	["spell_crit_damage", "Spell Crit Damage", "pct"],
	["armor_pen", "Kinetic Pen", "pct"], ["flat_armor_pen", "Kinetic Pen (Flat)", "int"],
	["energy_pen", "Energy Pen", "pct"], ["flat_energy_pen", "Energy Pen (Flat)", "int"],
	["lifesteal", "Lifesteal", "pct"], ["spell_drain", "Spell Drain", "pct"],
	["ability_haste", "Ability Haste", "int"], ["max_hp", "Health", "int"],
	["armor", "Kinetic Resist", "int"], ["energy_resist", "Energy Resist", "int"],
	["tenacity", "Tenacity", "pct"], ["max_mana", "Mana", "int"],
	["hp_regen", "Health/s", "dec1"], ["mana_regen", "Mana/s", "dec1"],
	["move_speed", "Move Speed", "dec2"], ["heal_shield_power", "Heal And Shield Power", "pct"],
]
## Drag handles: how close to the left or bottom edge a press starts a resize.
const GRIP := 9.0
## Narrowest and widest catalog, in tile columns, when resizing by dragging.
## 2, not 1: the filter row needs about 850 px.
const MIN_COLUMNS := 2
const MAX_COLUMNS := 4
## The shortest the player can drag the shop.
const MIN_HEIGHT := 360.0

## The player dragged the shop's left or bottom edge: the HUD lays it out at
## `columns` catalog columns and `height` pixels tall (and remembers both).
## `finished` is true when the mouse is let go (save it then). Columns 0
## and height 0 (double-click an edge) go back to the default layout.
signal resize_dragged(columns: int, height: float, finished: bool)

var champ = null
var _remote_consumables := {}
var _remote_undo := ""
var _last_shop_state: Array = []
var selected: ItemData = null
## Inventory slot the selection was opened from (0-5 or Inventory.WARD_SLOT),
## or -1 when it was picked from the catalog. Enables the Sell button.
var selected_slot := -1
## Item whose build path the tree shows. Usually `selected`; stays on the
## item being built while one of its parts is selected.
var build_target: ItemData = null

## item id -> {item, button, name, price}
var _tiles := {}
## The class tab ("all" or a Shop.CLASSES entry) and the rail's stat tab
## ("all" or a STAT_TABS key).
var class_tab := "all"
var stat_tab := "all"
var _class_buttons := {}
var _rail_buttons := {}
## The quick-buy queue. Ticked here every frame, even while the shop is shut.
var quick_buy: QuickBuy = null
var _pin: Button
var _cat_scroll: ScrollContainer
var _columns := 3
## Search and filters.
var _search: LineEdit
var _clear: Button
var _match_count: Label
## [{label, fields, key}] stat names the search box matches (stat_chips()).
var _chips: Array = []
## "Can Afford" toggle and the catalog order (a SORTS key).
var _afford: Button
var _sort: OptionButton
var sort_mode := "tier"
## Tier sections: [{title, grid}], hidden when filters leave them empty.
var _sections: Array = []
var _rec_box: VBoxContainer
var _no_match: Label
var _gold: Label
var _status: Label
var _suggest: Button

var _d_box: VBoxContainer
var _d_empty: Label
var _d_icon: TextureRect
var _d_name: Label
var _d_info: Label
var _d_stats: HFlowContainer
## What a consumable does, in place of stats.
var _d_restore: Label
## "Your stats after buying": current -> after, for the selected item.
var _d_preview: Label
var _d_desc: RichTextLabel
var _d_tree_title: Label
var _d_tree: BuildTree
var _d_back: Button
var _d_price: Label
var _d_reason: Label
var _buy: Button
var _sell: Button
var _undo: Button
var _forge_box: VBoxContainer
var _forge_buttons: Array = []
var _forge_texts: Array = []

## Recommended build for the current champion (Shop.champion_paths).
var _rec_paths: Array = []
var _rec_index := 0
var _rec_tag: RichTextLabel
var _rec_row: HFlowContainer
var _rec_relic: RichTextLabel
var _rec_path_buttons: Array = []
## [{item, button, price}] for the picks of the shown path.
var _rec_picks: Array = []
## Edge drag in progress: "" or "left", "bottom", "corner".
var _drag := ""
var _drag_from := Vector2.ZERO
var _drag_size := Vector2.ZERO
var _drag_cols := 3
## True once a drag has changed the size (a click alone changes nothing).
var _drag_moved := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	tooltip_text = "Drag the left or bottom edge to resize the shop. Double-click it for the default size."
	# A window panel (design system): cyan edge with a brighter top.
	var style := DarkRelay.window_style()
	style.bg_color.a = 0.97
	style.set_content_margin_all(10)
	add_theme_stylebox_override("panel", style)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	add_child(root)
	if FirstMatches.hides("shop"):
		_show_simple(root)

	# Header: title, fountain status, gold, close.
	var header := HBoxContainer.new()
	root.add_child(header)
	header.add_child(DarkRelay.title_label("Shop", DarkRelay.FS_TITLE))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	_status = DarkRelay.label("", DarkRelay.FS_BODY)
	header.add_child(_status)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(16, 0)
	header.add_child(gap)
	_gold = DarkRelay.title_label("", DarkRelay.FS_TITLE, COL_GOLD)
	header.add_child(_gold)
	var close := _button("X")
	close.custom_minimum_size = Vector2(32, 0)
	close.theme_type_variation = DarkRelay.ICON_BUTTON
	close.tooltip_text = _close_hint()
	visibility_changed.connect(func() -> void:
		if visible:
			close.tooltip_text = _close_hint())
	close.pressed.connect(hide)
	header.add_child(close)

	_build_filters(root)
	_build_class_tabs(root)

	# Body: catalog on the left, details on the right.
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	root.add_child(body)

	_build_rail(body)

	var cat_scroll := ScrollContainer.new()
	cat_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cat_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# Keeps its width when filters leave only a few tiles.
	cat_scroll.custom_minimum_size = Vector2(TILE_SIZE.x * _columns + 12 + 12, 0)
	_cat_scroll = cat_scroll
	body.add_child(cat_scroll)
	var catalog := VBoxContainer.new()
	catalog.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	catalog.add_theme_constant_override("separation", 4)
	cat_scroll.add_child(catalog)
	_rec_box = VBoxContainer.new()
	_rec_box.add_theme_constant_override("separation", 4)
	catalog.add_child(_rec_box)
	_build_recommended(_rec_box)
	_no_match = DarkRelay.label("No items match. Clear the search or a filter.", DarkRelay.FS_BODY)
	_no_match.add_theme_color_override("font_color", COL_DIM)
	_no_match.visible = false
	catalog.add_child(_no_match)
	for tier in ItemData.TIERS:
		var items := Shop.items_by_tier(tier)
		if items.is_empty():
			continue
		var title := _section_head(TIER_TITLES.get(tier, tier.capitalize()))
		catalog.add_child(title)
		var grid := GridContainer.new()
		grid.columns = _columns
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 4)
		catalog.add_child(grid)
		for it in items:
			grid.add_child(_make_tile(it))
		_sections.append({"title": title, "grid": grid, "items": items})

	var det_scroll := ScrollContainer.new()
	det_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	det_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(det_scroll)
	_d_box = VBoxContainer.new()
	_d_box.custom_minimum_size = Vector2(DETAILS_WIDTH, 0)
	_d_box.add_theme_constant_override("separation", 6)
	det_scroll.add_child(_d_box)
	_build_details()
	_build_forge_offer()

	# Footer: suggested next item and a hint.
	var footer := HBoxContainer.new()
	root.add_child(footer)
	_suggest = _button("")
	_suggest.tooltip_text = "Buys the next item on the recommended build for your Voyager, or the part of it you can afford. Only a suggestion: buy anything."
	_suggest.pressed.connect(_on_suggest_pressed)
	footer.add_child(_suggest)
	var spacer2 := Control.new()
	spacer2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer2)
	var hint := DarkRelay.label("Green: Owned   Left-Click: Details   Right-Click: Buy   Pin: Quick Buy", DarkRelay.FS_BODY)
	hint.add_theme_color_override("font_color", COL_DIM)
	footer.add_child(hint)

	if champ != null:
		champ.inventory_changed.connect(_on_inventory_changed)
		quick_buy = QuickBuy.new(champ)
		quick_buy.changed.connect(_refresh)
	visibility_changed.connect(_on_visibility_changed)
	apply_filters()
	_show_details()


# ------------------------------------------------------------- public

func toggle() -> void:
	visible = not visible


## A new player's first match: the simple view in front of the full shop.
func _show_simple(root: Control) -> void:
	var simple := SimpleShop.new()
	simple.shop = self
	root.hide()
	add_child.call_deferred(simple)
	simple.full_shop_pressed.connect(func() -> void:
		simple.queue_free()
		root.show()
		_refresh())


## The recommended build on show, or {} when the Voyager has none.
func shown_path() -> Dictionary:
	return _rec_paths[_rec_index] if _rec_index < _rec_paths.size() else {}


# ------------------------------------------------------------- resizing

## Which edge `p` (local) is on: "left", "bottom", "corner" (bottom-left) or "".
## The panel's own margin is the only part of it children don't cover.
func edge_at(p: Vector2) -> String:
	var left := p.x <= GRIP
	var bottom := p.y >= size.y - GRIP
	if left and bottom:
		return "corner"
	if left:
		return "left"
	if bottom:
		return "bottom"
	return ""


## Columns whose width_for is nearest `w`, so dragging snaps to whole columns.
static func columns_for_width(w: float) -> int:
	var best := MIN_COLUMNS
	for c in range(MIN_COLUMNS, MAX_COLUMNS + 1):
		if absf(width_for(c) - w) < absf(width_for(best) - w):
			best = c
	return best


## Drag the left edge to change the width (snaps to catalog columns), the
## bottom edge to change the height, or the bottom-left corner for both.
## Double-click an edge for the default size.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var edge := edge_at(event.position)
			if edge == "":
				return
			accept_event()
			if event.double_click:
				_drag = ""
				resize_dragged.emit(0, 0.0, true)
				return
			_drag = edge
			_drag_from = event.global_position
			_drag_size = size
			_drag_cols = _columns
			_drag_moved = false
		elif _drag != "":
			accept_event()
			_drag = ""
			if _drag_moved:
				resize_dragged.emit(_drag_cols, size.y, true)
	elif event is InputEventMouseMotion:
		if _drag == "":
			var edge := edge_at(event.position)
			mouse_default_cursor_shape = {"left": CURSOR_HSIZE, "bottom": CURSOR_VSIZE, "corner": CURSOR_BDIAGSIZE}.get(edge, CURSOR_ARROW)
			return
		accept_event()
		var d: Vector2 = (event.global_position - _drag_from) / maxf(scale.x, 0.01)
		var cols := _columns
		var h := size.y
		if _drag != "bottom":
			cols = columns_for_width(_drag_size.x - d.x)
		if _drag != "left":
			h = maxf(MIN_HEIGHT, _drag_size.y + d.y)
		if cols != _columns or not is_equal_approx(h, size.y):
			_drag_cols = cols
			_drag_moved = true
			resize_dragged.emit(cols, h, false)


## Grip marks on the bottom-left corner and the middle of the left edge.
func _draw() -> void:
	var col := Color(DarkRelay.UI_LINE, 0.55)
	var c := Vector2(3, size.y - 3)
	for i in 3:
		var o := 4.0 + i * 4.0
		draw_line(c + Vector2(0, -o), c + Vector2(o, 0), col, 1.5)
	var mid := size.y / 2.0
	for i in 3:
		draw_line(Vector2(3, mid - 10 + i * 10), Vector2(3, mid - 4 + i * 10), col, 2.0)


## Opens the shop with the item in inventory slot `slot` selected, so it can be sold.
func open_slot(slot: int) -> void:
	show()
	var it: ItemData = champ.inventory.get_slot(slot) if champ != null else null
	if it != null:
		_select(it, slot)


## Sells the item in `slot` if it can be bought back (quest rewards can't, so
## they are never sold by accident). Returns true if it sold.
func sell_slot(slot: int) -> bool:
	if champ == null or champ.inventory == null:
		return false
	var it: ItemData = champ.inventory.get_slot(slot)
	if it == null or not it.purchasable:
		return false
	var ok: bool = champ.order_sell(slot)
	if ok and quick_buy != null:
		quick_buy.pause_visit()
	return ok


## The panel's width with `columns` catalog columns: margins, rail, catalog
## (tiles plus gaps and scroll bar), details and the gaps between them.
static func width_for(columns: int) -> float:
	return 20.0 + RAIL_WIDTH + 10.0 + TILE_SIZE.x * columns + 24.0 + 10.0 + DETAILS_WIDTH + 16.0


## Lays the catalog out in `columns` columns (3 by default, 2 on narrow
## screens and big UI scales, or what the player dragged it to; the HUD
## picks with width_for).
func set_columns(columns: int) -> void:
	_columns = clampi(columns, MIN_COLUMNS, MAX_COLUMNS)
	for sec in _sections:
		(sec["grid"] as GridContainer).columns = _columns
	if _cat_scroll != null:
		_cat_scroll.custom_minimum_size.x = TILE_SIZE.x * _columns + 12 + 12


# ------------------------------------------------------------ building

func _wrapped(font_size: int, width := DETAILS_WIDTH) -> Label:
	var l := DarkRelay.label("", font_size)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(width, 0)
	return l


## Text with bold and colored parts, wrapped at `width`.
func _rich(font_size: int, width := DETAILS_WIDTH) -> RichTextLabel:
	var l := RichTextLabel.new()
	l.bbcode_enabled = true
	l.fit_content = true
	l.scroll_active = false
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(width, 0)
	l.add_theme_font_size_override("normal_font_size", font_size)
	l.add_theme_font_size_override("bold_font_size", font_size)
	l.add_theme_font_size_override("italics_font_size", font_size)
	l.add_theme_color_override("default_color", TooltipFormat.COL_BODY)
	return l


## A heading over a group of items or details: the display font, then a line
## to the right edge, with room above so groups stand apart.
func _section_head(t: String) -> MarginContainer:
	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_theme_constant_override("margin_top", DarkRelay.SP_2)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", DarkRelay.SP_2)
	pad.add_child(row)
	row.add_child(DarkRelay.title_label(t, DarkRelay.FS_BODY, DarkRelay.SIGNAL))
	var rule := HSeparator.new()
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(rule)
	return pad


## The color of one stat line ("+40 KIN"), the same as in tooltips.
static func stat_color(text: String) -> Color:
	var t := text.to_lower()
	if t.ends_with(" kin") or t.contains("kinetic"):
		return DarkRelay.KINETIC_TEXT
	if t.contains("nrg") or t.contains("energy"):
		return DarkRelay.ENERGY_TEXT
	if t.contains("health") or t.contains("heal") or t.contains("lifesteal"):
		return DarkRelay.HEAL_TEXT
	if t.contains("mana"):
		return DarkRelay.MANA
	return DarkRelay.SIGNAL


## One stat of the selected item in its own small box.
func _stat_chip(t: String) -> Label:
	var col := stat_color(t)
	var l := DarkRelay.label(t, DarkRelay.FS_SMALL, col)
	l.add_theme_font_override("font", DarkRelay.ui_font(700))
	var box := DarkRelay.inset_style(DarkRelay.R_CHIP)
	box.border_color = Color(col, 0.4)
	box.set_border_width_all(1)
	box.set_content_margin_all(2)
	box.content_margin_left = 6
	box.content_margin_right = 6
	l.add_theme_stylebox_override("normal", box)
	return l


func _button(t: String) -> Button:
	var b := Button.new()
	b.text = t
	# No keyboard focus: Space (center camera) must never press a shop button.
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", DarkRelay.FS_BODY)
	return b


func _make_tile(it: ItemData) -> Button:
	var b := _button("")
	b.toggle_mode = true
	b.custom_minimum_size = TILE_SIZE
	# Tiles are wells; hover lights the edge, the selected tile stays lit.
	var well := DarkRelay.inset_style()
	well.set_content_margin_all(2)
	well.border_color = Color(DarkRelay.INSET, 0.0)
	well.set_border_width_all(1)
	var lit := well.duplicate()
	lit.bg_color = DarkRelay.BUTTON_FILL
	lit.border_color = Color(DarkRelay.UI_LINE, 0.6)
	var picked := lit.duplicate()
	picked.bg_color = DarkRelay.BUTTON_HOVER
	b.add_theme_stylebox_override("normal", well)
	b.add_theme_stylebox_override("hover", lit)
	b.add_theme_stylebox_override("pressed", picked)
	b.add_theme_stylebox_override("hover_pressed", picked)
	var tip := it.display_name
	if it.stat_text() != "":
		tip += "\n" + it.stat_text()
	if it.identity != "":
		tip += "\n" + it.identity
	if it.restore_text() != "":
		tip += "\n" + it.restore_text()
	b.tooltip_text = NewContent.tag_item(tip, it)

	# One line per tile: name on the left, price on the right.
	var box := HBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 3)
	b.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 2
	box.offset_right = -4
	if it.icon != null:
		var icon := TextureRect.new()
		icon.texture = it.icon
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(TILE_ICON, TILE_ICON)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		box.add_child(icon)
	# 13 px so long names fit beside a four-digit price in three columns.
	var name_label := DarkRelay.label(it.display_name, DarkRelay.FS_SMALL)
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.size_flags_vertical = Control.SIZE_FILL
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var name_font := DarkRelay.ui_font(600)
	name_label.add_theme_font_override("font", name_font)
	if name_font.get_string_size(it.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, DarkRelay.FS_SMALL).x > TILE_NAME_W:
		name_label.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL - 1)
	box.add_child(name_label)
	var price_label := DarkRelay.label("", DarkRelay.FS_BODY)
	price_label.add_theme_font_override("font", DarkRelay.ui_font(700))
	price_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	price_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	price_label.size_flags_vertical = Control.SIZE_FILL
	box.add_child(price_label)

	b.pressed.connect(_select.bind(it, -1))
	b.gui_input.connect(_on_tile_input.bind(it))
	b.mouse_entered.connect(_on_tile_hovered.bind(b, it, b.tooltip_text))
	_tiles[it.id] = {"item": it, "button": b, "name": name_label, "price": price_label}
	return b


func _build_details() -> void:
	_d_empty = _wrapped(14)
	_d_empty.text = "Click an item to see what it does and its build path."
	_d_empty.add_theme_color_override("font_color", COL_DIM)
	_d_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_d_empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_d_empty.custom_minimum_size.y = 120
	_d_empty.add_theme_stylebox_override("normal", DarkRelay.inset_style())
	_d_box.add_child(_d_empty)

	# Icon beside the name, so the build path fits without scrolling.
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	_d_box.add_child(head)
	_d_icon = TextureRect.new()
	_d_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_d_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	_d_icon.custom_minimum_size = Vector2(DETAIL_ICON, DETAIL_ICON)
	_d_icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	head.add_child(_d_icon)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", 0)
	head.add_child(names)
	_d_name = _wrapped(DarkRelay.FS_TITLE, DETAILS_WIDTH - DETAIL_ICON - 8)
	_d_name.add_theme_font_override("font", DarkRelay.display_font(true))
	names.add_child(_d_name)
	_d_info = _wrapped(13, DETAILS_WIDTH - DETAIL_ICON - 8)
	_d_info.add_theme_color_override("font_color", COL_DIM)
	names.add_child(_d_info)
	_d_stats = HFlowContainer.new()
	_d_stats.add_theme_constant_override("h_separation", 4)
	_d_stats.add_theme_constant_override("v_separation", 4)
	_d_box.add_child(_d_stats)
	_d_restore = _wrapped(DarkRelay.FS_BODY)
	_d_restore.add_theme_color_override("font_color", COL_OK)
	_d_box.add_child(_d_restore)
	_d_preview = _wrapped(DarkRelay.FS_SMALL)
	_d_preview.add_theme_color_override("font_color", DarkRelay.SHIELD_TEXT)
	_d_preview.add_theme_constant_override("line_spacing", 0)
	_d_box.add_child(_d_preview)

	_d_price = _wrapped(DarkRelay.FS_SUB)
	_d_price.add_theme_font_override("font", DarkRelay.ui_font(700))
	_d_price.add_theme_color_override("font_color", COL_GOLD)
	_d_box.add_child(_d_price)
	_d_reason = _wrapped(14)
	_d_reason.add_theme_color_override("font_color", COL_BAD)
	_d_box.add_child(_d_reason)
	var row := HBoxContainer.new()
	_d_box.add_child(row)
	_buy = _button("Buy")
	_buy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_buy.pressed.connect(_on_buy_pressed)
	row.add_child(_buy)
	_sell = _button("Sell")
	_sell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sell.pressed.connect(_on_sell_pressed)
	row.add_child(_sell)
	# Right under Buy and Sell, so it fits on screen at 1280x720 without scrolling.
	_undo = _button("Undo Last Buy Or Sell")
	_undo.tooltip_text = "Full refund. Only during this fountain visit or death."
	_undo.pressed.connect(_on_undo_pressed)
	_d_box.add_child(_undo)
	_pin = _button("Pin To Quick Buy")
	_pin.tooltip_text = "Queue it: whenever you can shop, its parts are bought for you as your gold allows. Up to %d items." % QuickBuy.MAX_PINS
	_pin.pressed.connect(_on_pin_pressed)
	_d_box.add_child(_pin)

	_d_tree_title = _wrapped(DarkRelay.FS_BODY)
	_d_tree_title.add_theme_font_override("font", DarkRelay.display_font())
	_d_box.add_child(_d_tree_title)
	_d_tree = BuildTree.new()
	_d_tree.champ = champ
	_d_tree.layout_width = DETAILS_WIDTH
	_d_tree.item_clicked.connect(_on_tree_clicked)
	_d_tree.item_right_clicked.connect(_buy_item)
	_d_box.add_child(_d_tree)
	_d_back = _button("")
	_d_back.tooltip_text = "Show the item you are building again."
	_d_back.pressed.connect(func() -> void: _select(build_target, -1))
	_d_box.add_child(_d_back)

	_d_desc = _rich(DarkRelay.FS_BODY - 1)
	_d_box.add_child(_d_desc)


## The two stats a Forge Core offers, at the top of the details while an
## offer waits for a pick. Overcharged offers show in gold.
func _build_forge_offer() -> void:
	_forge_box = VBoxContainer.new()
	_forge_box.add_theme_constant_override("separation", 4)
	_forge_box.visible = false
	_d_box.add_child(_forge_box)
	_d_box.move_child(_forge_box, 0)
	var title := DarkRelay.label("Forge Core: Pick One Stat To Keep", DarkRelay.FS_BODY)
	title.add_theme_color_override("font_color", COL_GOLD)
	_forge_box.add_child(title)
	for i in 2:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_forge_box.add_child(row)
		var b := _button("")
		b.custom_minimum_size = Vector2(150, 30)
		b.pressed.connect(func() -> void: _on_forge_pick(i))
		row.add_child(b)
		var t := _wrapped(14, DETAILS_WIDTH - 158)
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(t)
		_forge_buttons.append(b)
		_forge_texts.append(t)


func _refresh_forge() -> void:
	if _forge_box == null:
		return
	var offer: Array = champ.forge_offer
	_forge_box.visible = not offer.is_empty()
	if offer.is_empty():
		return
	var rules := ForgeRules.get_rules()
	for i in 2:
		var b: Button = _forge_buttons[i]
		var t: Label = _forge_texts[i]
		var o: ForgeOption = rules.find(offer[i]["id"]) if i < offer.size() else null
		b.visible = o != null
		t.visible = o != null
		if o == null:
			continue
		var over: bool = offer[i].get("over", false)
		b.text = ("Overcharged " if over else "") + o.display_name
		t.text = o.stat_text(rules.overcharge_mult if over else 1.0)
		var col := COL_GOLD if over else COL_OK
		_font_color(b, col)
		_font_color(t, col)


func _on_forge_pick(i: int) -> void:
	if champ != null and champ.order_forge_pick(i):
		_refresh_forge()


# ------------------------------------------------------ search, filters

## The search box, the Can Afford toggle and the sort dropdown.
func _build_filters(parent: VBoxContainer) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	_search = LineEdit.new()
	_search.placeholder_text = "Search Items Or Stats (e.g. NRG, Lifesteal)"
	_search.clear_button_enabled = true
	_search.custom_minimum_size = Vector2(320, 30)
	_search.add_theme_font_size_override("font_size", DarkRelay.FS_BODY)
	_search.text_changed.connect(func(_t: String) -> void: apply_filters())
	# Enter or Esc hands the keys back to the game (Esc again closes the shop).
	_search.text_submitted.connect(func(_t: String) -> void: _search.release_focus())
	row.add_child(_search)
	_afford = _chip_button("Can Afford")
	_afford.tooltip_text = "Show only items you can pay for now (your gold, plus the team pool once it is unlocked)."
	_afford.toggled.connect(func(_on: bool) -> void: apply_filters())
	row.add_child(_afford)
	_sort = OptionButton.new()
	_sort.focus_mode = Control.FOCUS_NONE
	_sort.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	for entry in SORTS:
		_sort.add_item(entry[0])
	_sort.tooltip_text = "Order of the items in each section."
	_sort.item_selected.connect(func(i: int) -> void: set_sort(SORTS[i][1]))
	row.add_child(_sort)
	_match_count = DarkRelay.label("", DarkRelay.FS_SMALL)
	_match_count.add_theme_color_override("font_color", COL_DIM)
	_match_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_match_count)
	_clear = _button("Clear Filters")
	_clear.pressed.connect(clear_filters)
	row.add_child(_clear)

	# Stat names the search box also matches ("kinetic" finds KIN items).
	# Filtering by stat is the rail's job (STAT_TABS).
	_chips = stat_chips()


## A small toggle chip that lights cyan while it is on (Can Afford).
func _chip_button(t: String) -> Button:
	var b := _button(t)
	b.toggle_mode = true
	b.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	b.add_theme_color_override("font_pressed_color", DarkRelay.UI_LINE)
	b.add_theme_color_override("font_hover_pressed_color", DarkRelay.UI_LINE)
	var on := DarkRelay.panel_style(Color(DarkRelay.UI_LINE, 0.6), 1, DarkRelay.R_CHIP)
	on.bg_color = Color(DarkRelay.UI_LINE, 0.12)
	on.set_content_margin_all(4)
	b.add_theme_stylebox_override("pressed", on)
	b.add_theme_stylebox_override("hover_pressed", on)
	return b


## The words the search box matches: STAT_CHIPS, plus one for any stat field it
## does not cover, then EXTRA_CHIPS. Each is {label, fields, key}.
static func stat_chips() -> Array:
	var out: Array = []
	var covered := {}
	for c in STAT_CHIPS:
		var fields: Array = []
		for f in c[1]:
			covered[f] = true
			if ItemData.STAT_FIELDS.has(f):
				fields.append(f)
		if not fields.is_empty():
			out.append({"label": c[0], "fields": fields, "key": ""})
	for f in ItemData.STAT_FIELDS:
		if not covered.has(f):
			out.append({"label": String(f).replace("_pct", "").capitalize(), "fields": [f], "key": ""})
	for c in EXTRA_CHIPS:
		out.append({"label": c[0], "fields": [], "key": c[1]})
	return out


static func _chip_matches(chip: Dictionary, it: ItemData) -> bool:
	match chip["key"]:
		"active": return it.active != null
		"boots": return it.unique_group == "boots"
	for f in chip["fields"]:
		if it.stat(f) != 0.0:
			return true
	return false


## True if `it` passes the tabs, the Can Afford toggle and the search text.
func item_matches(it: ItemData) -> bool:
	if not Shop.in_class(it, class_tab) or not stat_tab_matches(stat_tab, it):
		return false
	if _afford != null and _afford.button_pressed and not can_afford(it):
		return false
	var query := _search.text.strip_edges().to_lower() if _search != null else ""
	return matches_search(it, query, _chips)


static func matches_search(it: ItemData, query: String, chips: Array) -> bool:
	if query == "":
		return true
	var hay := "%s %s %s" % [it.display_name, it.identity, it.stat_text()]
	for chip in chips:
		if _chip_matches(chip, it):
			hay += " " + chip["label"] + " " + str(CHIP_ALIASES.get(chip["label"], ""))
	hay = hay.to_lower()
	# Every word must appear somewhere: "crit ad" finds items with both.
	for word in query.split(" ", false):
		if not hay.contains(word):
			return false
	return true


## True if you could pay for `it` now and still need it (a limit-one item
## you own doesn't count). Used by the Can Afford toggle.
func can_afford(it: ItemData) -> bool:
	if champ == null or not is_instance_valid(champ) or champ.inventory == null or not it.purchasable:
		return false
	if it.unique and champ.inventory.has_item(it.id):
		return false
	return Shop.buy_price(champ, it) <= Shop.spendable_gold(champ)


func filtering() -> bool:
	if _search != null and _search.text.strip_edges() != "":
		return true
	if _afford != null and _afford.button_pressed:
		return true
	return false


## Shows only the tiles that match, hides empty tier sections and, while
## filtering, the recommended build.
func apply_filters() -> void:
	var shown := 0
	for id in _tiles:
		var t: Dictionary = _tiles[id]
		var ok := item_matches(t["item"])
		(t["button"] as Button).visible = ok
		if ok:
			shown += 1
	for sec in _sections:
		var any := false
		for b in (sec["grid"] as GridContainer).get_children():
			if (b as Control).visible:
				any = true
				break
		(sec["title"] as Control).visible = any
		(sec["grid"] as Control).visible = any
	var on := filtering()
	var tabbed := class_tab != "all" or stat_tab != "all"
	_rec_box.visible = not on and not tabbed
	_no_match.visible = (on or tabbed) and shown == 0
	_no_match.text = "No items match. Clear the search or a filter." if on else "No items for this class with this stat. Pick another tab."
	_clear.disabled = not (on or tabbed)
	_match_count.text = "%d Of %d Items" % [shown, _tiles.size()] if on or tabbed else ""


func clear_filters() -> void:
	_search.text = ""
	_afford.set_pressed_no_signal(false)
	if class_tab != "all":
		set_class_tab("all")
	set_stat_tab("all")


## Orders the tiles in every section by `mode` (a SORTS key). The order
## sticks until changed; prices sort by full cost, so buying doesn't reshuffle.
func set_sort(mode: String) -> void:
	sort_mode = mode
	for i in SORTS.size():
		if SORTS[i][1] == mode and _sort != null:
			_sort.select(i)
	for sec in _sections:
		var grid: GridContainer = sec["grid"]
		var tiles: Array = sec["items"].duplicate()
		match mode:
			"price_up": tiles.sort_custom(func(a, b) -> bool: return a.cost < b.cost if a.cost != b.cost else a.display_name < b.display_name)
			"price_down": tiles.sort_custom(func(a, b) -> bool: return a.cost > b.cost if a.cost != b.cost else a.display_name < b.display_name)
			"name": tiles.sort_custom(func(a, b) -> bool: return a.display_name.naturalnocasecmp_to(b.display_name) < 0)
		for i in tiles.size():
			grid.move_child(_tiles[tiles[i].id]["button"], i)


## Lets go of the search box when the player clicks anywhere else, so the
## game's keys (abilities, P, Space) work again straight away.
func _input(event: InputEvent) -> void:
	if _search == null or not _search.has_focus():
		return
	if event is InputEventMouseButton and event.pressed \
			and not _search.get_global_rect().has_point(event.position):
		_search.release_focus()
	elif event.is_action_pressed("ui_cancel"):
		_search.release_focus()
		get_viewport().set_input_as_handled()


# ------------------------------------------------------------ updating

## Selects `it` for the details. With `keep_tree`, the build path stays on
## build_target when `it` is one of its parts. `slot` is the inventory slot
## it was opened from; -1 finds the item's slot if you own it.
func _select(it: ItemData, slot: int, keep_tree := false) -> void:
	selected = it
	selected_slot = slot if slot >= 0 else _owned_slot(it)
	if not (keep_tree and is_part_of_target(it)):
		build_target = it
	_show_details()


## True if `it` appears in build_target's recipe tree (at any depth).
func is_part_of_target(it: ItemData) -> bool:
	return it != null and build_target != null and it != build_target \
			and _in_recipe(build_target, it.id)


static func _in_recipe(root: ItemData, id: String) -> bool:
	for cid in root.recipe:
		if str(cid) == id:
			return true
		var comp := Shop.get_item(str(cid))
		if comp != null and _in_recipe(comp, id):
			return true
	return false


## The inventory slot holding `it`, or -1. Sell works on that slot.
func _owned_slot(it: ItemData) -> int:
	if it == null or champ == null or not is_instance_valid(champ) or champ.inventory == null:
		return -1
	if champ.inventory.ward == it:
		return Inventory.WARD_SLOT
	return champ.inventory.find_slot_with(it.id, [])


## Right-click buy (tile, recommended pick or tree node). Buying a part of
## the item you are building keeps the view on it; anything else opens.
func _buy_item(it: ItemData) -> void:
	if selected == null or not is_part_of_target(it):
		_select(it, -1)
	if champ != null:
		champ.order_buy(it.id)


func _on_tree_clicked(it: ItemData) -> void:
	_select(it, -1, true)


## Rebuilds the parts of the details that only change with the selection or
## the inventory (texts and the build path).
func _show_details() -> void:
	var has := selected != null
	_d_empty.visible = not has
	for c in [_d_name, _d_info, _d_stats, _d_restore, _d_preview, _d_desc, _d_tree_title, _d_tree,
			_d_price, _d_reason, _buy, _sell, _d_back, _pin]:
		c.visible = has
	_d_icon.visible = has and selected.icon != null
	if not has:
		build_target = null
		_d_tree.show_item(null)
		if visible:
			_refresh()
		return

	_d_icon.texture = selected.icon
	_d_name.text = selected.display_name
	var info := "%s Item" % TIER_TITLES.get(selected.tier, selected.tier).trim_suffix("s")
	if selected.ward_slot:
		info += " (Ward Slot)"
	if selected.unique:
		info += ", Limit One"
	if selected.is_consumable() and selected.effect != "forge_core":
		info += ", Stacks To %d In One Slot" % selected.max_stack
	if selected.identity != "":
		info += "\n" + selected.identity
	_d_info.text = info
	for c in _d_stats.get_children():
		_d_stats.remove_child(c)
		c.queue_free()
	if not selected.is_consumable():
		for part in selected.stat_text().split(", ", false):
			_d_stats.add_child(_stat_chip(part))
	_d_stats.visible = _d_stats.get_child_count() > 0
	_d_restore.text = selected.restore_text() if selected.is_consumable() else ""
	_d_restore.visible = _d_restore.text != ""
	var desc := selected.description
	if selected.active != null and selected_slot >= 0:
		var key := Hud._k("item_slot_%d" % (selected_slot + 1))
		desc = desc.replace("its slot's key", key)
	_d_desc.text = description_bbcode(desc)
	_d_desc.visible = selected.description != ""

	# Consumables have no recipe tree.
	var root: ItemData = build_target if build_target != null else selected
	var tree_shown := not root.is_consumable() and \
			(not root.recipe.is_empty() or not Shop.builds_into(root.id).is_empty())
	_d_tree_title.visible = tree_shown
	_d_tree_title.text = "Build Path" if root == selected else "Build Path Of %s" % root.display_name
	_d_tree.visible = tree_shown
	_d_tree.highlight = selected if root != selected else null
	_d_tree.show_item(root if tree_shown else null)
	_d_back.visible = root != selected
	_d_back.text = "Back To %s" % root.display_name
	_refresh()


## An item's description with its numbers, damage types and "Active" labels
## picked out as in tooltips. The flavor paragraph on top is dimmed.
static func description_bbcode(text: String) -> String:
	var paras := text.strip_edges().split("\n\n", false)
	var out := PackedStringArray()
	for i in paras.size():
		var flavor := i == 0 and paras.size() > 1
		for line in paras[i].split("\n"):
			out.append(TooltipFormat._line(("~ " if flavor else "") + line))
		if i < paras.size() - 1:
			out.append("")
	return "\n".join(out)


func _process(delta: float) -> void:
	if quick_buy != null:
		quick_buy.tick(delta)
	if visible:
		_refresh(false)


## Reapplying an override triggers a theme change even for identical colors.
func _font_color(control: Control, color: Color) -> void:
	if not control.has_theme_color_override("font_color") or control.get_theme_color("font_color") != color:
		control.add_theme_color_override("font_color", color)


## Explicit events (including reopening the panel) force a redraw. Polling
## also covers online snapshots and changes that emit no inventory signal.
func _refresh(force := true) -> void:
	if champ == null or not is_instance_valid(champ) or champ.inventory == null:
		return
	var inv: Inventory = champ.inventory
	var spendable := Shop.spendable_gold(champ)
	var at_base: bool = champ.alive and champ.at_fountain()
	var state := [champ.gold, spendable, champ.alive, at_base, champ.can_shop(), Game.game_over,
			inv.slots, inv.ward, inv.counts, inv.pool_paid, Shop.can_undo(champ),
			selected, selected_slot, _rec_index, champ.build_path, champ.relic, champ.relic_tier,
			champ.attack_damage, champ.ability_power, champ.level, champ.stat_point_picks, quick_buy.pins if quick_buy != null else [],
			champ.forge_offer, champ.forge_bought, champ.forge_picks, champ.forge_over]
	if not force and state == _last_shop_state:
		return
	# Keep a snapshot, since slots, stacks, pins and forge data mutate in place.
	_last_shop_state = state.duplicate(true)
	_refresh_forge()
	_gold.text = "Gold %d" % champ.gold
	if spendable > champ.gold:
		_gold.text += "  + Pool %d" % (spendable - champ.gold)
	if not champ.alive:
		_status.text = "Shopping While You Respawn"
		_font_color(_status, COL_OK)
	elif at_base:
		_status.text = "At Your Fountain"
		_font_color(_status, COL_OK)
	else:
		_status.text = "Buy Only At Your Fountain"
		_font_color(_status, COL_BAD)

	for id in _tiles:
		var t: Dictionary = _tiles[id]
		var it: ItemData = t["item"]
		var price_label: Label = t["price"]
		var price := Shop.buy_price(champ, it)
		var name_label: Label = t["name"]
		if it.is_consumable():
			var held: int = champ.inventory.consumable_count(it.id)
			name_label.text = it.display_name if held <= 0 else "%s x%d" % [it.display_name, held]
		if it.unique and champ.inventory.has_item(it.id):
			# Owned: green name and what it sells for.
			var refund := Shop.sell_price(it)
			price_label.text = "Sell %d" % (refund - Shop.sell_to_pool(champ, _owned_slot(it))) if it.purchasable and refund > 0 else ""
			_font_color(name_label, COL_OK)
			_font_color(price_label, COL_OK)
		else:
			if name_label.has_theme_color_override("font_color"):
				name_label.remove_theme_color_override("font_color")
			price_label.text = "Free" if price <= 0 else str(price)
			_font_color(price_label, COL_GOLD if spendable >= price else COL_CANT)
		(t["button"] as Button).set_pressed_no_signal(it == selected)

	for pick in _rec_picks:
		var pit: ItemData = pick["item"]
		var owned: bool = champ.inventory.has_item(pit.id) and not pit.is_consumable()
		(pick["button"] as Button).modulate = Color(0.55, 1.0, 0.55) if owned else Color.WHITE
		(pick["button"] as Button).set_pressed_no_signal(pit == selected)
		var pl: Label = pick["price"]
		if owned:
			pl.text = "Owned"
			_font_color(pl, COL_OK)
		else:
			var p := Shop.buy_price(champ, pit)
			pl.text = "Free" if p <= 0 else str(p)
			_font_color(pl, COL_GOLD if spendable >= p else COL_CANT)

	var next := suggested_next()
	if next == null:
		_suggest.text = "Suggested Build Complete"
		_suggest.disabled = true
	else:
		var step := Shop.next_step_toward(champ, next)
		_suggest.disabled = false
		if step == null:
			_suggest.text = "Next: %s" % next.display_name
			if champ.can_shop():
				var reason := Shop.why_cannot_buy(champ, next)
				if reason == "Not enough gold":
					_suggest.text += " (Save Up)"
				else:
					_suggest.text += " (%s)" % Social.title_case(reason)
		elif step == next:
			_suggest.text = "Buy Next: %s (%d)" % [next.display_name, Shop.buy_price(champ, next)]
		else:
			_suggest.text = "Buy Next: %s (%d) For %s" % [step.display_name, Shop.buy_price(champ, step), next.display_name]

	if _afford != null and _afford.button_pressed:
		apply_filters()
	var can_undo := Shop.can_undo(champ)
	_undo.disabled = not can_undo
	var undo_what: String = champ.inventory.undo_label() if can_undo else ""
	_undo.text = "Undo %s" % undo_what if undo_what != "" else "Undo Last Buy Or Sell"
	if selected == null:
		return
	if quick_buy != null:
		var pinned := quick_buy.has(selected.id)
		var owned: bool = champ.inventory.has_item(selected.id)
		_pin.visible = QuickBuy.pinnable(selected)
		_pin.text = "Unpin From Quick Buy" if pinned else ("Quick Buy Full (%d)" % QuickBuy.MAX_PINS if quick_buy.is_full() else "Pin To Quick Buy")
		_pin.disabled = not pinned and (quick_buy.is_full() or owned)

	var sel_price := Shop.buy_price(champ, selected)
	if not selected.purchasable:
		_d_price.text = "Not Sold In The Shop"
	elif sel_price <= 0:
		_d_price.text = "Free"
	elif sel_price < selected.cost:
		_d_price.text = "Costs %d (Total %d)" % [sel_price, selected.cost]
	else:
		_d_price.text = "Costs %d" % sel_price
	var why := Shop.why_cannot_buy(champ, selected)
	_d_reason.text = Social.title_case(why)
	_d_reason.visible = why != ""
	var rows := preview_lines(selected)
	_d_preview.text = "After Buying:\n" + "\n".join(rows) if not rows.is_empty() else ""
	_d_preview.visible = not rows.is_empty()
	_buy.disabled = why != ""

	# Sell applies only to the slot the item was opened from, and only while
	# that slot still holds it.
	var can_sell: bool = selected_slot >= 0 and selected.purchasable \
			and champ.inventory.get_slot(selected_slot) == selected
	_sell.visible = can_sell
	if can_sell:
		var to_pool := Shop.sell_to_pool(champ, selected_slot)
		_sell.text = ("Sell One For %d" if selected.is_consumable() else "Sell For %d") % (Shop.sell_price(selected) - to_pool)
		if to_pool > 0:
			_sell.text += " (+%d To Team Pool)" % to_pool
		_sell.disabled = not Shop.can_sell(champ, selected_slot)


# ------------------------------------------------------------- signals

func _on_tile_input(event: InputEvent, it: ItemData) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		accept_event()
		_buy_item(it)


## Hovering a tile or a recommended pick adds "your stats before and after
## buying it" to its tooltip (built now, since gold and items change).
func _on_tile_hovered(b: Button, it: ItemData, base_tip: String) -> void:
	var rows := preview_lines(it)
	var tip := base_tip
	if not rows.is_empty():
		tip += "\n\nAfter Buying:\n" + "\n".join(rows)
	b.tooltip_text = tip


## What buying `it` would add to your stats: the item's stats minus those of
## the owned components it uses up. {field: amount}; empty for a consumable,
## an item you can't buy, or a limit-one item you already own.
func stat_change(it: ItemData) -> Dictionary:
	var out := {}
	if it == null or champ == null or not is_instance_valid(champ) or champ.inventory == null:
		return out
	if it.is_consumable() or not it.purchasable or (it.unique and champ.inventory.has_item(it.id)):
		return out
	var used: Array = []
	Shop._plan(champ.inventory, it, used)
	for f in ItemData.STAT_FIELDS:
		var v := it.stat(f)
		for i in used:
			var comp: ItemData = champ.inventory.get_slot(i)
			if comp != null:
				v -= comp.stat(f)
		if not is_zero_approx(v):
			out[f] = v
	return out


## "KIN 58 -> 83" lines for every stat buying `it` would change. Percent
## bonuses (attack speed, max health %) are applied the way the champion
## applies them; caps (pen, tenacity, attack speed) are respected.
func preview_lines(it: ItemData) -> Array:
	var change := stat_change(it)
	var out: Array = []
	if change.is_empty():
		return out
	champ.add_relic_preview_change(change)
	var pct := _stat_point_pct()
	for row in PREVIEW_STATS:
		var field: String = row[0]
		if field in ["max_mana", "mana_regen"] and champ.get("shark") != null:
			continue
		var now = champ.get(field)
		if now == null:
			continue
		var before := float(now)
		var after := before
		match field:
			"attack_speed":
				var add: float = change.get("attack_speed_pct", 0.0)
				if add == 0.0 or champ.data == null:
					continue
				var gain: float = champ.data.attack_speed * add
				if champ.get("zerus") != null and champ.get("zerus_form") == "condensed":
					gain *= 1.0 + champ.data.form_attack_speed_pct
				after = minf(Champion.MAX_ATTACK_SPEED, before + gain)
			"ability_power":
				after = ItemPassivesA.preview_power(champ, it, before, change, pct)
			"max_hp":
				var add_hp: float = change.get("max_hp", 0.0)
				var add_pct: float = change.get("max_hp_pct", 0.0)
				if add_hp == 0.0 and add_pct == 0.0:
					continue
				# Health uses the combined stat-point, item and Reactor percentage.
				var mult := 1.0 + float(pct.get("max_hp", 0.0)) + float(champ.inventory.stat_totals().get("max_hp_pct", 0.0))
				mult += float(ReactorPage.stat_bonuses(champ, {}).get("max_hp_pct", 0.0))
				after = (before / maxf(mult, 0.01) + add_hp) * (mult + add_pct)
			_:
				if not change.has(field):
					continue
				# Stat-point % bonuses scale these totals (Champion.recalculate_stats).
				after = before + float(change[field]) * (1.0 + float(pct.get(field, 0.0)))
				match field:
					"mana_regen": after = before + float(change[field]) * ReactorPageNodes.mana_regen_mult(champ)
					"armor_pen": after = minf(after, Champion.MAX_ARMOR_PEN)
					"energy_pen": after = minf(after, Champion.MAX_ENERGY_PEN)
					"tenacity": after = minf(after, Champion.MAX_TENACITY)
		if is_equal_approx(before, after):
			continue
		out.append("%s %s \u2192 %s" % [row[1], _fmt(before, row[2]), _fmt(after, row[2])])
	return out


## The champion's stat-point percent bonuses {field: share}, as
## Champion.recalculate_stats adds them up.
func _stat_point_pct() -> Dictionary:
	var pct := {}
	var picks = champ.get("stat_point_picks")
	if picks == null:
		return pct
	var rules := StatPointRules.get_rules()
	for id in picks:
		var opt := rules.find(id)
		if opt == null:
			continue
		for k in opt.stats_pct:
			pct[k] = float(pct.get(k, 0.0)) + float(opt.stats_pct[k]) * float(picks[id])
	return pct


static func _fmt(v: float, kind: String) -> String:
	match kind:
		"pct": return "%d%%" % roundi(v * 100.0)
		"dec1": return "%.1f" % v
		"dec2": return "%.2f" % v
	return str(roundi(v))


func _on_buy_pressed() -> void:
	if selected != null:
		champ.order_buy(selected.id)


func _on_sell_pressed() -> void:
	if selected != null and selected_slot >= 0 and sell_slot(selected_slot):
		# Offline the inventory signal already moved it; online it arrives later.
		if champ.inventory.get_slot(selected_slot) != selected:
			selected_slot = _owned_slot(selected)
		_refresh()


func _on_undo_pressed() -> void:
	if not champ.order_undo():
		return
	if champ is NetChampion:
		_remote_undo = champ.inventory.undo_label()
	if quick_buy != null:
		quick_buy.pause_visit()


func _on_pin_pressed() -> void:
	if selected != null and quick_buy != null:
		quick_buy.toggle(selected)
		_refresh()


func _on_suggest_pressed() -> void:
	buy_next()


## Buys the next step toward the suggested next item (the item, or a part
## of it you can afford) and shows that item. Returns true if it bought.
## The HUD's Buy Next button calls this too.
func buy_next() -> bool:
	if champ == null or not is_instance_valid(champ):
		return false
	var next := suggested_next()
	if next == null:
		return false
	if visible:
		_select(next, -1)
	var step := Shop.next_step_toward(champ, next)
	return step != null and champ.order_buy(step.id)


func _on_inventory_changed(_c) -> void:
	if champ is NetChampion:
		# The server owns the undo stack. Held stacks already count in
		# next_in_build, so remember them only when the last charge leaves.
		var held: Dictionary = champ.inventory.consumable_counts()
		for id in _remote_consumables:
			if not held.has(id) and _remote_undo != "Buy %s" % Shop.get_item(id).display_name:
				Shop.remember_consumable(champ.inventory, id)
		if held != _remote_consumables or _remote_undo != champ.inventory.undo_label():
			_remote_undo = ""
		_remote_consumables = held
	# Slots may have moved (a buy consumes components, undo restores them).
	if selected_slot < 0 or champ.inventory.get_slot(selected_slot) != selected:
		selected_slot = _owned_slot(selected)
	if visible:
		_show_details()


func _close_hint() -> String:
	var keys := Keybinds.labels("toggle_shop")
	return "Close (Esc)" if keys == "unbound" else "Close (%s or Esc)" % keys


func _on_visibility_changed() -> void:
	if visible:
		_show_details()
	elif _search != null:
		_search.release_focus()


# ------------------------------------------------------- class tabs and rail

## A tab button shared by the class tabs and the stat rail (design system):
## `underline` gives the class tab strip (cyan line under the open tab),
## otherwise a quiet list row with a cyan edge on the left when on.
func _tab_button(t: String, font_size: int, underline := false) -> Button:
	var b := _button(t)
	b.toggle_mode = true
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", DarkRelay.TEXT_2)
	b.add_theme_color_override("font_pressed_color", DarkRelay.UI_LINE)
	b.add_theme_color_override("font_hover_pressed_color", DarkRelay.UI_LINE)
	var off := StyleBoxFlat.new()
	off.bg_color = Color(0, 0, 0, 0)
	off.set_corner_radius_all(DarkRelay.R_CHIP)
	off.corner_detail = 1
	off.content_margin_left = DarkRelay.SP_2
	off.content_margin_right = DarkRelay.SP_2
	off.content_margin_top = 4
	off.content_margin_bottom = 4
	var hover := off.duplicate()
	hover.bg_color = Color(DarkRelay.BUTTON_HOVER, 0.6)
	var on := off.duplicate()
	if underline:
		on.border_color = DarkRelay.UI_LINE
		on.border_width_bottom = 2
		on.set_corner_radius_all(0)
	else:
		on.bg_color = Color(DarkRelay.UI_LINE, 0.12)
		on.border_color = DarkRelay.UI_LINE
		on.border_width_left = 2
	b.add_theme_stylebox_override("normal", off)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", on)
	b.add_theme_stylebox_override("hover_pressed", on)
	return b


## The class tabs across the top: All, then one per Shop.CLASSES entry.
func _build_class_tabs(parent: Control) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	parent.add_child(row)
	for cls in ["all"] + Shop.CLASSES:
		var label: String = cls
		if cls == "all":
			label = "All"
		var b := _tab_button(label, 15, true)
		b.custom_minimum_size = Vector2(0, 32)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if cls == "all":
			b.tooltip_text = "Every item, with your recommended build on top."
		else:
			b.tooltip_text = "Items made for %s Voyagers (an item can be under several classes). Any Voyager can buy any item." % cls
		b.pressed.connect(set_class_tab.bind(cls))
		row.add_child(b)
		_class_buttons[cls] = b
	_class_buttons["all"].set_pressed_no_signal(true)


## The stat rail on the left: one tab per STAT_TABS entry, exactly one
## pressed. It scrolls when the shop is short.
func _build_rail(parent: Control) -> void:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(RAIL_WIDTH, 0)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(scroll)
	var rail := VBoxContainer.new()
	rail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rail.add_theme_constant_override("separation", 3)
	scroll.add_child(rail)
	for entry in STAT_TABS:
		var b := _tab_button(entry[0], 13)
		b.custom_minimum_size = Vector2(0, 28)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if entry[1] == "all":
			b.tooltip_text = "Items with any stats."
		elif entry[1] == "active":
			b.tooltip_text = "Only items with an active. The class tab, search and filters still apply."
		elif entry[1] == "boots":
			b.tooltip_text = "Only boots (you can carry one pair). The class tab, search and filters still apply."
		else:
			b.tooltip_text = "Only items that give %s. The class tab, search and filters still apply." % entry[0]
		b.pressed.connect(set_stat_tab.bind(entry[1]))
		rail.add_child(b)
		_rail_buttons[entry[1]] = b
	_rail_buttons["all"].set_pressed_no_signal(true)


## True if `it` passes stat tab `key` (a STAT_TABS key; "all" passes all).
static func stat_tab_matches(key: String, it: ItemData) -> bool:
	if key == "all":
		return true
	if key == "active":
		return it.active != null
	if key == "boots":
		return it.unique_group == "boots"
	for entry in STAT_TABS:
		if entry[1] == key:
			for f in entry[2]:
				if it.stat(f) != 0.0:
					return true
			return false
	return true


## Shows only items for class `cls` ("all" for every item).
func set_class_tab(cls: String) -> void:
	class_tab = cls if _class_buttons.has(cls) else "all"
	for key in _class_buttons:
		(_class_buttons[key] as Button).set_pressed_no_signal(key == class_tab)
	_after_tab_change()


## Shows only items that give stat tab `key` ("all" for every item).
func set_stat_tab(key: String) -> void:
	stat_tab = key if _rail_buttons.has(key) else "all"
	for k in _rail_buttons:
		(_rail_buttons[k] as Button).set_pressed_no_signal(k == stat_tab)
	_after_tab_change()


func _after_tab_change() -> void:
	apply_filters()
	if _cat_scroll != null:
		_cat_scroll.scroll_vertical = 0


# --------------------------------------------------- recommended build

## "Recommended for <champion>": the shown path's picks in buy order (starter,
## boots, core, flex) as icon buttons, one button per path to switch, and the
## path's relic. Left-click a pick for details, right-click to buy.
func _build_recommended(parent: VBoxContainer) -> void:
	_rec_paths = Shop.champion_paths(champ)
	if _rec_paths.is_empty():
		return
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	parent.add_child(head)
	var title := DarkRelay.title_label("Recommended For %s" % champ.data.display_name, DarkRelay.FS_SUB)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	for i in _rec_paths.size():
		var pb := _button(str(i + 1))
		# Your own saved builds (SavedBuilds) come first, numbered in gold.
		if _rec_paths[i].get("custom", false):
			pb.add_theme_color_override("font_color", COL_GOLD)
			pb.add_theme_color_override("font_pressed_color", COL_GOLD)
		pb.toggle_mode = true
		pb.custom_minimum_size = Vector2(28, 0)
		pb.theme_type_variation = DarkRelay.ICON_BUTTON
		pb.tooltip_text = "%s\n%s" % [_rec_paths[i].get("name", ""), _rec_paths[i].get("tag", "")]
		pb.pressed.connect(_show_path.bind(i))
		head.add_child(pb)
		_rec_path_buttons.append(pb)
	_rec_tag = _rich(DarkRelay.FS_SMALL)
	parent.add_child(_rec_tag)
	_rec_row = HFlowContainer.new()
	_rec_row.add_theme_constant_override("h_separation", 6)
	parent.add_child(_rec_row)
	_rec_relic = _rich(DarkRelay.FS_SMALL)
	parent.add_child(_rec_relic)
	_show_path(0)


func _show_path(index: int) -> void:
	_rec_index = clampi(index, 0, _rec_paths.size() - 1)
	for i in _rec_path_buttons.size():
		(_rec_path_buttons[i] as Button).set_pressed_no_signal(i == _rec_index)
	for c in _rec_row.get_children():
		c.queue_free()
	_rec_picks.clear()
	var path: Dictionary = _rec_paths[_rec_index]
	_rec_tag.text = _named_line(path.get("name", "Path %d" % (_rec_index + 1)), path.get("tag", ""))
	for pick in ChampionBuilds.starting_picks(path):
		_add_pick("Starting Buy", pick, COL_DIM)
	var core: Array = path.get("core", [])
	for i in core.size():
		_add_pick("Core %d" % (i + 1), core[i], COL_DIM)
	for pick in path.get("flex", []):
		_add_pick("Flex", pick, COL_FLEX)
	for pick in path.get("consumables", []):
		_add_pick("Consumables", pick, COL_DIM)
	_rec_relic.text = ""
	if path.has("relic"):
		var relic_path := "res://data/relics/%s.tres" % path["relic"][0]
		var relic = load(relic_path) if ResourceLoader.exists(relic_path) else null
		var relic_name: String = relic.display_name if relic != null else str(path["relic"][0])
		_rec_relic.text = _named_line("Relic: %s" % relic_name, path["relic"][1])
	if _suggest != null and champ != null and champ.inventory != null:
		_refresh()


## "Name  what it does": the name bold and white, the rest dimmer.
static func _named_line(title: String, text: String) -> String:
	return "[b][color=#%s]%s[/color][/b]   [color=#%s]%s[/color]" % [DarkRelay.SIGNAL.to_html(false), TooltipFormat._esc(title),
		COL_DIM.to_html(false), TooltipFormat._esc(text)]


## One pick: a small caption over the item's icon. `pick` is [item id, reason].
func _add_pick(caption: String, pick: Array, col: Color) -> void:
	var it := Shop.get_item(str(pick[0]))
	if it == null:
		return
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	_rec_row.add_child(box)
	var cap := DarkRelay.label(caption, DarkRelay.FS_SMALL)
	cap.add_theme_color_override("font_color", col)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(cap)
	var b := _button("" if it.icon != null else it.display_name.left(3))
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(REC_ICON + 6, REC_ICON + 6)
	if it.icon != null:
		b.icon = it.icon
		b.theme_type_variation = DarkRelay.ICON_BUTTON
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var tip := "%s: %s" % [caption, it.display_name]
	if pick.size() > 1 and str(pick[1]) != "":
		tip += "\n" + str(pick[1])
	if it.stat_text() != "":
		tip += "\n" + it.stat_text()
	b.tooltip_text = NewContent.tag_item(tip, it)
	b.pressed.connect(_select.bind(it, -1))
	b.gui_input.connect(_on_tile_input.bind(it))
	b.mouse_entered.connect(_on_tile_hovered.bind(b, it, b.tooltip_text))
	box.add_child(b)
	# Under the icon: the price now (gold if you can pay, red if not) or Owned.
	var price := DarkRelay.label("", DarkRelay.FS_SMALL)
	price.add_theme_font_override("font", DarkRelay.ui_font(700))
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(price)
	_rec_picks.append({"item": it, "button": b, "price": price})


## Next item to buy on the shown recommended path, or on the class build when
## the champion has no recommended paths.
func suggested_next() -> ItemData:
	if champ == null or not is_instance_valid(champ) or champ.inventory == null:
		return null
	if not _rec_paths.is_empty():
		var path: Dictionary = _rec_paths[_rec_index]
		var custom: bool = path.get("custom", false)
		return Shop.next_in_build(champ, ChampionBuilds.path_items(path, custom), custom, path.get("consumables", []).size())
	return Shop.next_build_target(champ)
