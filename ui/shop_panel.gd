class_name ShopPanel
extends PanelContainer
## The shop window. P opens and closes it, Escape closes it.
##
## Items are grouped by tier. Consumables stack on the consumable bar (keys
## 1 and 2); their tiles show how many you hold. Left-click an item to see its stats, recipe and
## what it builds into; right-click it (or press Buy) to buy it. Prices shown
## are what you would pay now, after components you already own.
##
## This panel never changes game state itself: buying, selling and undo go
## through the champion's orders (order_buy, order_sell, order_undo), and the
## Shop rules decide what is allowed (own fountain only, gold, free slots).

const TILE_SIZE := Vector2(190, 30)
const DETAILS_WIDTH := 236
const DETAIL_ICON := 72
const TIER_TITLES := {"consumable": "Consumables", "starter": "Starter", "component": "Components", "completed": "Completed"}
const COL_OK := Color(0.55, 1.0, 0.55)
const COL_GOLD := Color(1.0, 0.85, 0.35)
const COL_BAD := Color(1.0, 0.45, 0.4)
const COL_DIM := Color(0.7, 0.7, 0.7)
const COL_FLEX := Color(1.0, 0.7, 0.42)
const REC_ICON := 40

var champ = null
var selected: ItemData = null
## Inventory slot the selection was opened from (0-5 or Inventory.WARD_SLOT),
## or -1 when it was picked from the catalog. Enables the Sell button.
var selected_slot := -1

## item id -> {item, button, name, price}
var _tiles := {}
var _gold: Label
var _status: Label
var _suggest: Button

var _d_box: VBoxContainer
var _d_empty: Label
var _d_icon: TextureRect
var _d_name: Label
var _d_info: Label
var _d_stats: Label
var _d_desc: Label
var _d_recipe_title: Label
var _d_recipe: VBoxContainer
var _d_builds_title: Label
var _d_builds: VBoxContainer
var _d_price: Label
var _d_reason: Label
var _buy: Button
var _sell: Button
var _undo: Button

## Recommended build for the current champion (Shop.champion_paths).
var _rec_paths: Array = []
var _rec_index := 0
var _rec_tag: Label
var _rec_row: HBoxContainer
var _rec_relic: Label
var _rec_path_buttons: Array = []
## [{item, button}] for the picks of the shown path.
var _rec_picks: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var style := DarkRelay.panel_style(Color(DarkRelay.UI_LINE, 0.8), 2, 14)
	style.bg_color.a = 0.97
	style.set_content_margin_all(10)
	add_theme_stylebox_override("panel", style)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	add_child(root)

	# Header: title, fountain status, gold, close.
	var header := HBoxContainer.new()
	root.add_child(header)
	header.add_child(_text("Shop", 22))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	_status = _text("", 16)
	header.add_child(_status)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(16, 0)
	header.add_child(gap)
	_gold = _text("", 20)
	_gold.add_theme_color_override("font_color", COL_GOLD)
	header.add_child(_gold)
	var close := _button("X")
	close.custom_minimum_size = Vector2(32, 0)
	close.tooltip_text = "Close (P or Esc)"
	close.pressed.connect(hide)
	header.add_child(close)

	# Body: catalog on the left, details on the right.
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	root.add_child(body)

	var cat_scroll := ScrollContainer.new()
	cat_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cat_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(cat_scroll)
	var catalog := VBoxContainer.new()
	catalog.add_theme_constant_override("separation", 4)
	cat_scroll.add_child(catalog)
	_build_recommended(catalog)
	for tier in ItemData.TIERS:
		var items := Shop.items_by_tier(tier)
		if items.is_empty():
			continue
		var title := _text(TIER_TITLES.get(tier, tier.capitalize()), 14)
		title.add_theme_color_override("font_color", COL_DIM)
		catalog.add_child(title)
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 4)
		catalog.add_child(grid)
		for it in items:
			grid.add_child(_make_tile(it))

	var det_scroll := ScrollContainer.new()
	det_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	det_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(det_scroll)
	_d_box = VBoxContainer.new()
	_d_box.custom_minimum_size = Vector2(DETAILS_WIDTH, 0)
	_d_box.add_theme_constant_override("separation", 6)
	det_scroll.add_child(_d_box)
	_build_details()

	# Footer: suggested next item and a hint.
	var footer := HBoxContainer.new()
	root.add_child(footer)
	_suggest = _button("")
	_suggest.tooltip_text = "Next item on the recommended build for your champion. Only a suggestion: buy anything."
	_suggest.pressed.connect(_on_suggest_pressed)
	footer.add_child(_suggest)
	var spacer2 := Control.new()
	spacer2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer2)
	var hint := _text("Green: owned   Left-click: details   Right-click: buy", 14)
	hint.add_theme_color_override("font_color", COL_DIM)
	footer.add_child(hint)

	if champ != null:
		champ.inventory_changed.connect(_on_inventory_changed)
	visibility_changed.connect(_on_visibility_changed)
	_show_details()


# ------------------------------------------------------------- public

func toggle() -> void:
	visible = not visible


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
	return champ.order_sell(slot)


# ------------------------------------------------------------ building

func _text(t: String, font_size: int) -> Label:
	var l := Label.new()
	l.text = t
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	return l


func _wrapped(font_size: int) -> Label:
	var l := _text("", font_size)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(DETAILS_WIDTH, 0)
	return l


func _button(t: String) -> Button:
	var b := Button.new()
	b.text = t
	# No keyboard focus: Space (center camera) must never press a shop button.
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 14)
	return b


func _make_tile(it: ItemData) -> Button:
	var b := _button("")
	b.toggle_mode = true
	b.custom_minimum_size = TILE_SIZE
	var tip := it.display_name
	if it.stat_text() != "":
		tip += "\n" + it.stat_text()
	if it.identity != "":
		tip += "\n" + it.identity
	if it.restore_text() != "":
		tip += "\n" + it.restore_text()
	b.tooltip_text = tip

	# One line per tile: name on the left, price on the right.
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
		icon.custom_minimum_size = Vector2(TILE_SIZE.y - 4, TILE_SIZE.y - 4)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		box.add_child(icon)
	var name_label := _text(it.display_name, 14)
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.size_flags_vertical = Control.SIZE_FILL
	name_label.clip_text = true
	box.add_child(name_label)
	var price_label := _text("", 14)
	price_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	price_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	price_label.size_flags_vertical = Control.SIZE_FILL
	box.add_child(price_label)

	b.pressed.connect(_select.bind(it, -1))
	b.gui_input.connect(_on_tile_input.bind(it))
	_tiles[it.id] = {"item": it, "button": b, "name": name_label, "price": price_label}
	return b


func _build_details() -> void:
	_d_empty = _wrapped(14)
	_d_empty.text = "Click an item to see what it does and what it builds from."
	_d_empty.add_theme_color_override("font_color", COL_DIM)
	_d_box.add_child(_d_empty)

	_d_icon = TextureRect.new()
	_d_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_d_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	_d_icon.custom_minimum_size = Vector2(DETAIL_ICON, DETAIL_ICON)
	_d_icon.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_d_box.add_child(_d_icon)
	_d_name = _wrapped(20)
	_d_box.add_child(_d_name)
	_d_info = _wrapped(14)
	_d_info.add_theme_color_override("font_color", COL_DIM)
	_d_box.add_child(_d_info)
	_d_stats = _wrapped(16)
	_d_stats.add_theme_color_override("font_color", COL_OK)
	_d_box.add_child(_d_stats)
	_d_desc = _wrapped(14)
	_d_box.add_child(_d_desc)

	_d_recipe_title = _text("Built from", 14)
	_d_recipe_title.add_theme_color_override("font_color", COL_DIM)
	_d_box.add_child(_d_recipe_title)
	_d_recipe = VBoxContainer.new()
	_d_recipe.add_theme_constant_override("separation", 0)
	_d_box.add_child(_d_recipe)

	_d_builds_title = _text("Builds into", 14)
	_d_builds_title.add_theme_color_override("font_color", COL_DIM)
	_d_box.add_child(_d_builds_title)
	_d_builds = VBoxContainer.new()
	_d_builds.add_theme_constant_override("separation", 0)
	_d_box.add_child(_d_builds)

	_d_price = _wrapped(18)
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

	_undo = _button("Undo last buy or sell")
	_undo.tooltip_text = "Full refund. Only during this fountain visit."
	_undo.pressed.connect(_on_undo_pressed)
	_d_box.add_child(_undo)


## A flat, left-aligned button that selects `it` when clicked.
func _link(t: String, it: ItemData, col: Color) -> Button:
	var b := _button(t)
	b.flat = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_color_override("font_color", col)
	b.pressed.connect(_select.bind(it, -1))
	return b


# ------------------------------------------------------------ updating

func _select(it: ItemData, slot: int) -> void:
	selected = it
	selected_slot = slot
	_show_details()


## Rebuilds the parts of the details that only change with the selection or
## the inventory (texts, recipe tree, builds-into list).
func _show_details() -> void:
	for c in _d_recipe.get_children():
		c.queue_free()
	for c in _d_builds.get_children():
		c.queue_free()

	var has := selected != null
	_d_empty.visible = not has
	for c in [_d_name, _d_info, _d_stats, _d_desc, _d_recipe_title, _d_recipe,
			_d_builds_title, _d_builds, _d_price, _d_reason, _buy, _sell]:
		c.visible = has
	_d_icon.visible = has and selected.icon != null
	if not has:
		return

	_d_icon.texture = selected.icon
	_d_name.text = selected.display_name
	var info := "%s item" % TIER_TITLES.get(selected.tier, selected.tier).trim_suffix("s")
	if selected.ward_slot:
		info += " (ward slot)"
	if selected.unique:
		info += ", limit one"
	if selected.is_consumable():
		info += ", stacks to %d (no item slot)" % selected.max_stack
	if selected.identity != "":
		info += "\n" + selected.identity
	_d_info.text = info
	_d_stats.text = selected.stat_text() if not selected.is_consumable() else selected.restore_text()
	_d_stats.visible = _d_stats.text != ""
	_d_desc.text = selected.description
	_d_desc.visible = selected.description != ""

	_d_recipe_title.visible = not selected.recipe.is_empty()
	_d_recipe.visible = _d_recipe_title.visible
	if champ != null and champ.inventory != null:
		_add_recipe_rows(selected, 0, [])

	var into := Shop.builds_into(selected.id)
	_d_builds_title.visible = not into.is_empty()
	_d_builds.visible = _d_builds_title.visible
	for it in into:
		_d_builds.add_child(_link("%s  (%d)" % [it.display_name, it.cost], it, Color(1, 1, 1)))
	_refresh()


## The recipe tree, matching how Shop prices it: a component you own is used
## (and marked owned); a missing one is bought, which may use its own parts.
func _add_recipe_rows(item: ItemData, depth: int, used: Array) -> void:
	for cid in item.recipe:
		var comp := Shop.get_item(cid)
		if comp == null:
			continue
		var i: int = champ.inventory.find_slot_with(comp.id, used)
		var owned := i >= 0
		if owned:
			used.append(i)
		var label := "%s%s  %s" % ["    ".repeat(depth), comp.display_name, "owned" if owned else str(comp.cost)]
		_d_recipe.add_child(_link(label, comp, COL_OK if owned else Color(1, 1, 1)))
		if not owned:
			_add_recipe_rows(comp, depth + 1, used)


func _process(_delta: float) -> void:
	if visible:
		_refresh()


## Per-frame state: gold, fountain status, prices and button availability.
func _refresh() -> void:
	if champ == null or not is_instance_valid(champ) or champ.inventory == null:
		return
	_gold.text = "Gold %d" % champ.gold
	if Shop.spendable_gold(champ) > champ.gold:
		_gold.text += "  + pool %d" % Game.pool.available(champ.team)
	if champ.at_fountain():
		_status.text = "At your fountain"
		_status.add_theme_color_override("font_color", COL_OK)
	else:
		_status.text = "Buy only at your fountain"
		_status.add_theme_color_override("font_color", COL_BAD)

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
			# Owned: green name, no price (the details say "Already owned").
			price_label.text = ""
			name_label.add_theme_color_override("font_color", COL_OK)
		else:
			name_label.remove_theme_color_override("font_color")
			price_label.text = "Free" if price <= 0 else str(price)
			price_label.add_theme_color_override("font_color", COL_GOLD if Shop.spendable_gold(champ) >= price else COL_BAD)
		(t["button"] as Button).set_pressed_no_signal(it == selected)

	for pick in _rec_picks:
		var owned: bool = champ.inventory.has_item(pick["item"].id)
		if pick["item"].is_consumable():
			owned = champ.inventory.consumable_count(pick["item"].id) >= int(pick["need"])
		(pick["button"] as Button).modulate = Color(0.55, 1.0, 0.55) if owned else Color.WHITE
		(pick["button"] as Button).set_pressed_no_signal(pick["item"] == selected)

	var next := _suggested_next()
	_suggest.disabled = next == null
	_suggest.text = ("Suggested next: %s" % next.display_name) if next != null else "Suggested build complete"

	_undo.disabled = not Shop.can_undo(champ)
	if selected == null:
		return

	var sel_price := Shop.buy_price(champ, selected)
	if not selected.purchasable:
		_d_price.text = "Not sold in the shop"
	elif sel_price <= 0:
		_d_price.text = "Free"
	elif sel_price < selected.cost:
		_d_price.text = "Costs %d (total %d)" % [sel_price, selected.cost]
	else:
		_d_price.text = "Costs %d" % sel_price
	var why := Shop.why_cannot_buy(champ, selected)
	_d_reason.text = why
	_d_reason.visible = why != ""
	_buy.disabled = why != ""

	# Sell applies only to the slot the item was opened from, and only while
	# that slot still holds it.
	var can_sell: bool = selected_slot >= 0 and selected.purchasable \
			and champ.inventory.get_slot(selected_slot) == selected
	_sell.visible = can_sell
	if can_sell:
		_sell.text = "Sell for %d" % Shop.sell_price(selected)
		_sell.disabled = not Shop.can_sell(champ, selected_slot)


# ------------------------------------------------------------- signals

func _on_tile_input(event: InputEvent, it: ItemData) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		_select(it, -1)
		champ.order_buy(it.id)


func _on_buy_pressed() -> void:
	if selected != null:
		champ.order_buy(selected.id)


func _on_sell_pressed() -> void:
	if selected != null and selected_slot >= 0 and sell_slot(selected_slot):
		selected_slot = -1
		_refresh()


func _on_undo_pressed() -> void:
	champ.order_undo()


func _on_suggest_pressed() -> void:
	var next := _suggested_next()
	if next != null:
		_select(next, -1)


func _on_inventory_changed(_c) -> void:
	# Slots may have moved (a buy consumes components, undo restores them).
	if selected_slot >= 0 and champ.inventory.get_slot(selected_slot) != selected:
		selected_slot = -1
	if visible:
		_show_details()


func _on_visibility_changed() -> void:
	if visible:
		_show_details()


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
	var title := _text("Recommended for %s" % champ.data.display_name, 14)
	title.add_theme_color_override("font_color", COL_DIM)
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
		pb.tooltip_text = "%s\n%s" % [_rec_paths[i].get("name", ""), _rec_paths[i].get("tag", "")]
		pb.pressed.connect(_show_path.bind(i))
		head.add_child(pb)
		_rec_path_buttons.append(pb)
	_rec_tag = _wrapped(13)
	_rec_tag.add_theme_color_override("font_color", COL_DIM)
	parent.add_child(_rec_tag)
	_rec_row = HBoxContainer.new()
	_rec_row.add_theme_constant_override("separation", 6)
	parent.add_child(_rec_row)
	_rec_relic = _wrapped(13)
	_rec_relic.add_theme_color_override("font_color", COL_DIM)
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
	_rec_tag.text = "%s: %s" % [path.get("name", "Path %d" % (_rec_index + 1)), path.get("tag", "")]
	if path.has("start"):
		_add_pick("Start", path["start"], COL_DIM)
	# Consumables bought with the starter: one pick per item, captioned "x2".
	var counts := {}
	var reasons := {}
	for pick in path.get("consumables", []):
		counts[pick[0]] = int(counts.get(pick[0], 0)) + 1
		reasons[pick[0]] = pick[1] if pick.size() > 1 else ""
	for id in counts:
		_add_pick("x%d" % counts[id], [id, reasons[id]], COL_DIM, counts[id])
	if path.has("boots"):
		_add_pick("Boots", path["boots"], COL_DIM)
	var core: Array = path.get("core", [])
	for i in core.size():
		_add_pick("Core %d" % (i + 1), core[i], COL_DIM)
	for pick in path.get("flex", []):
		_add_pick("Flex", pick, COL_FLEX)
	_rec_relic.text = ""
	if path.has("relic"):
		var relic_path := "res://data/relics/%s.tres" % path["relic"][0]
		var relic = load(relic_path) if ResourceLoader.exists(relic_path) else null
		var relic_name: String = relic.display_name if relic != null else str(path["relic"][0])
		_rec_relic.text = "Relic: %s. %s" % [relic_name, path["relic"][1]]
	if _suggest != null and champ != null and champ.inventory != null:
		_refresh()


## One pick: a small caption over the item's icon. `pick` is [item id, reason].
## `need` is how many a consumable pick wants before it shows as owned.
func _add_pick(caption: String, pick: Array, col: Color, need := 1) -> void:
	var it := Shop.get_item(str(pick[0]))
	if it == null:
		return
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	_rec_row.add_child(box)
	var cap := _text(caption, 12)
	cap.add_theme_color_override("font_color", col)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(cap)
	var b := _button("" if it.icon != null else it.display_name.left(3))
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(REC_ICON + 6, REC_ICON + 6)
	if it.icon != null:
		b.icon = it.icon
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var tip := "%s: %s" % [caption, it.display_name]
	if pick.size() > 1 and str(pick[1]) != "":
		tip += "\n" + str(pick[1])
	if it.stat_text() != "":
		tip += "\n" + it.stat_text()
	if it.restore_text() != "":
		tip += "\n" + it.restore_text()
	b.tooltip_text = tip
	b.pressed.connect(_select.bind(it, -1))
	b.gui_input.connect(_on_tile_input.bind(it))
	box.add_child(b)
	_rec_picks.append({"item": it, "button": b, "need": need})


## Next item to buy on the shown recommended path, or on the class build when
## the champion has no recommended paths.
func _suggested_next() -> ItemData:
	if not _rec_paths.is_empty():
		return Shop.next_in_build(champ, ChampionBuilds.path_items(_rec_paths[_rec_index]))
	return Shop.next_build_target(champ)
