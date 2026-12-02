class_name InventoryBar
extends GridContainer
## Always-visible item grid beside the ability panel: the six item slots in
## two rows of three, with the ward slot at the end of the top row. Hover a
## slot for the item's stats. The grid only reads the inventory; clicks are
## reported through signals and the HUD decides what they do (left-click
## opens the item in the shop; right-click sells it while the shop is open
## and does nothing otherwise, so it never opens the shop mid-fight).
## Each slot shows its number key (1-6, 7 for the ward slot) in the top-left
## corner; items with an active add their Z or X and darken with a countdown
## while the active recharges. A consumable shows its stack count, its
## cooldown, and a strip that drains while it restores.
##
## Drag an item onto another item slot to swap them (slot_dropped); the HUD
## turns that into Champion.order_swap_slots, so it works online too.

signal slot_left_clicked(slot: int)
signal slot_right_clicked(slot: int)
## An item was dragged from item slot `from` onto item slot `to` (both 0-5).
signal slot_dropped(from: int, to: int)

const SLOT_SIZE := Vector2(56, 56)
const SEPARATION := 4
## Size of the whole grid (three item columns plus the ward column, two rows).
const GRID_SIZE := Vector2(SLOT_SIZE.x * 4 + SEPARATION * 3, SLOT_SIZE.y * 2 + SEPARATION)
const COL_EMPTY := Color(1, 1, 1, 0.35)
const COL_QUEST := Color(1.0, 0.85, 0.35)
const COL_WARD := Color(0.55, 1.0, 0.6)
const ACTIVE_KEYS := ["Z", "X"]
const COL_RESTORE := Color(0.55, 1.0, 0.75)

var champ = null

## One entry per slot (0-5, then the ward slot): {button, label, icon,
## quest_bg, quest_fill, key, cd_shade, cd_label}.
var _slots: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	columns = 4
	add_theme_constant_override("h_separation", SEPARATION)
	add_theme_constant_override("v_separation", SEPARATION)
	# _slots stays in slot order (0-5, then the ward); the grid shows
	# 1 2 3 W on top and 4 5 6 below.
	var half := 3
	var made := {}
	for i in half:
		made[i] = _make_slot(i)
	made[Inventory.WARD_SLOT] = _make_slot(Inventory.WARD_SLOT)
	for i in range(half, Inventory.ITEM_SLOTS):
		made[i] = _make_slot(i)
	var filler := Control.new()
	filler.custom_minimum_size = SLOT_SIZE
	filler.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(filler)
	for i in Inventory.ITEM_SLOTS:
		_slots.append(made[i])
	_slots.append(made[Inventory.WARD_SLOT])


func _make_slot(slot: int) -> Dictionary:
	var b := Button.new()
	b.custom_minimum_size = SLOT_SIZE
	b.focus_mode = Control.FOCUS_NONE
	b.clip_contents = true
	var normal := DarkRelay.panel_style(Color(DarkRelay.UI_LINE, 0.35), 1, 8)
	var hover := DarkRelay.panel_style(Color(DarkRelay.UI_LINE, 0.8), 1, 8)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	add_child(b)
	b.gui_input.connect(_on_slot_input.bind(slot))
	if slot < Inventory.ITEM_SLOTS:
		b.set_drag_forwarding(_drag_data.bind(slot, b), _can_drop.bind(slot), _drop.bind(slot))

	# Item picture, centered in the slot. The name moves to the tooltip.
	var icon := TextureRect.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	b.add_child(icon)
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.offset_top = 3
	icon.offset_bottom = -3
	icon.visible = false

	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 4)
	b.add_child(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.offset_left = 3
	l.offset_right = -3

	# Thin progress strip along the bottom, shown only for the quest item.
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.6)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(bg)
	bg.anchor_left = 0.0
	bg.anchor_right = 1.0
	bg.anchor_top = 1.0
	bg.anchor_bottom = 1.0
	bg.offset_left = 4
	bg.offset_right = -4
	bg.offset_top = -8
	bg.offset_bottom = -3
	var fill := ColorRect.new()
	fill.color = COL_QUEST
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_child(fill)
	fill.anchor_top = 0.0
	fill.anchor_bottom = 1.0
	fill.anchor_left = 0.0
	fill.anchor_right = 0.0
	bg.visible = false

	# Item active: dark shade and seconds left while it recharges, key in the corner.
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.visible = false
	var cd := Label.new()
	cd.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cd.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cd.add_theme_font_size_override("font_size", 20)
	cd.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	cd.add_theme_constant_override("outline_size", 4)
	shade.add_child(cd)
	cd.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var key := Label.new()
	key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	key.add_theme_font_size_override("font_size", 13)
	key.add_theme_color_override("font_color", DarkRelay.UI_LINE)
	key.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	key.add_theme_constant_override("outline_size", 4)
	b.add_child(key)
	key.position = Vector2(5, 1)
	key.visible = false

	return {"button": b, "label": l, "icon": icon, "quest_bg": bg, "quest_fill": fill,
			"key": key, "cd_shade": shade, "cd_label": cd}


func _process(_delta: float) -> void:
	if champ == null or not is_instance_valid(champ) or champ.inventory == null:
		return
	var inv: Inventory = champ.inventory
	for idx in _slots.size():
		var slot: int = idx if idx < Inventory.ITEM_SLOTS else Inventory.WARD_SLOT
		_refresh_slot(_slots[idx], inv, slot)


func _refresh_slot(s: Dictionary, inv: Inventory, slot: int) -> void:
	var it: ItemData = inv.get_slot(slot)
	var l: Label = s["label"]
	var b: Button = s["button"]
	var bg: ColorRect = s["quest_bg"]
	var icon: TextureRect = s["icon"]
	icon.texture = it.icon if it != null else null
	icon.visible = icon.texture != null
	var active_index := inv.active_items().find(it) if it != null and it.active != null else -1
	var consumable: bool = it != null and it.is_consumable()
	var cd_left := inv.active_cooldown(it) if active_index >= 0 or consumable else 0.0
	var key_text := Keybinds.short_label(_slot_action(slot), "")
	if active_index >= 0 and active_index < ACTIVE_KEYS.size():
		key_text += " " + _active_key(active_index)
	# Empty slots show their key too, dimmed, so the 1-6 layout is always visible.
	(s["key"] as Label).visible = true
	(s["key"] as Label).text = key_text
	(s["key"] as Label).modulate = Color.WHITE if it != null else Color(1, 1, 1, 0.45)
	(s["cd_shade"] as ColorRect).visible = cd_left > 0.0
	(s["cd_label"] as Label).text = "%d" % int(ceilf(cd_left))
	# With a picture, the label only carries ward charges, in the bottom corner.
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if icon.visible else HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM if icon.visible else VERTICAL_ALIGNMENT_CENTER
	if it == null:
		l.text = "Ward" if slot == Inventory.WARD_SLOT else ""
		_font_color(l, COL_EMPTY)
		b.tooltip_text = "Ward slot (empty)" if slot == Inventory.WARD_SLOT else ""
		bg.visible = false
		return

	l.text = "" if icon.visible else it.display_name
	_font_color(l, Color(1, 1, 1))
	# The tooltip only shows on hover, so its text is only rebuilt then.
	var tip_shown := b.is_hovered()
	var tip := it.display_name
	if tip_shown:
		var stats := it.stat_text()
		if stats != "":
			tip += "\n" + stats
		if it.identity != "":
			tip += "\n" + it.identity
		if active_index >= 0:
			var key_name: String = _active_key(active_index) if active_index < ACTIVE_KEYS.size() else "?"
			tip += "\nActive (%s or %s): %s" % [Keybinds.label(_slot_action(slot)), key_name, "ready" if cd_left <= 0.0 else "%d s" % int(ceilf(cd_left))]
	if consumable:
		_show_stack(s, inv, it, slot)
		if tip_shown:
			tip += "\n%d / %d   %s: %s\n%s" % [inv.count_at(slot), it.max_stack, Keybinds.label(_slot_action(slot)), consumable_verb(it), it.restore_text()]
			if inv.restore_left(it.id) > 0.0:
				tip += "\nRestoring: %d s left" % int(ceilf(inv.restore_left(it.id)))
	elif slot == Inventory.WARD_SLOT and it.param("charges", 0.0) > 0.0:
		_show_ward_charges(s, inv, it)
		if tip_shown:
			tip += "\nCharges %d / %d  (%s %s at the cursor)" % [inv.ward_charges, int(it.param("charges", 2.0)), Keybinds.label("place_ward"), "sweeps" if it.effect == "sweeper" else "places a ward"]
			if inv.ward_charges < int(it.param("charges", 2.0)):
				tip += "\nNext charge in %d s" % int(ceilf(inv.ward_recharge_left))
	elif it.effect == "utility_quest":
		var goal := it.param("gold_to_upgrade", 500.0)
		if tip_shown:
			tip += "\nQuest: %d / %d gold" % [int(inv.quest_gold), int(goal)]
			if it.param("passive_gold", 0.0) > 0.0:
				tip += "\nPassive: +%s gold every %d s" % [_num(it.param("passive_gold", 0.0)), int(it.param("passive_gold_interval", 10.0))]
			if it.param("completion_gold", 0.0) > 0.0:
				tip += "\nOn completion: +%d gold" % int(it.param("completion_gold", 0.0))
		bg.visible = true
		(s["quest_fill"] as ColorRect).color = COL_QUEST
		(s["quest_fill"] as ColorRect).anchor_right = clampf(inv.quest_gold / maxf(goal, 1.0), 0.0, 1.0)
	else:
		bg.visible = false
	if not tip_shown:
		return
	if it.purchasable:
		var to_pool := Shop.sell_to_pool(champ, slot) if champ != null and champ.inventory != null else 0
		tip += "\n%s for %d (right-click with the shop open)" % ["Sells one" if consumable else "Sells", Shop.sell_price(it) - to_pool]
		if to_pool > 0:
			tip += "\nAnother %d goes back to the team pool (it paid for part of this)" % to_pool
	if slot < Inventory.ITEM_SLOTS:
		tip += "\nDrag to another slot to move it"
	b.tooltip_text = NewContent.tag_item(tip, it)


## Sets a label's font color only when it changes: setting a theme override
## re-themes the label even when the color is the same.
func _font_color(l: Label, c: Color) -> void:
	if not l.has_theme_color_override("font_color") or l.get_theme_color("font_color") != c:
		l.add_theme_color_override("font_color", c)


## Consumable slot: the stack count in the bottom corner, and a strip that
## drains while its restore runs (reuses the quest strip).
func _show_stack(s: Dictionary, inv: Inventory, it: ItemData, slot: int) -> void:
	var l: Label = s["label"]
	var n := inv.count_at(slot)
	l.text = str(n) if it.icon != null else "%s\n%d" % [it.display_name, n]
	var left := inv.restore_left(it.id)
	var bg: ColorRect = s["quest_bg"]
	bg.visible = left > 0.0
	(s["quest_fill"] as ColorRect).color = COL_RESTORE
	(s["quest_fill"] as ColorRect).anchor_right = clampf(left / maxf(it.param("duration", 10.0), 0.01), 0.0, 1.0)


# ------------------------------------------------------------ drag and drop

## Starts dragging the item in `slot`, with its picture under the cursor.
func _drag_data(_at: Vector2, slot: int, b: Button) -> Variant:
	if champ == null or not is_instance_valid(champ) or champ.inventory == null:
		return null
	var it: ItemData = champ.inventory.get_slot(slot)
	if it == null:
		return null
	var preview := TextureRect.new()
	preview.texture = it.icon
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.size = Vector2(SLOT_SIZE.y, SLOT_SIZE.y)
	preview.modulate = Color(1, 1, 1, 0.8)
	if b.get_viewport().gui_is_dragging():
		b.set_drag_preview(preview)
	else:
		preview.free()
	return {"inventory_slot": slot}


func _can_drop(_at: Vector2, data: Variant, slot: int) -> bool:
	return data is Dictionary and data.has("inventory_slot") and int(data["inventory_slot"]) != slot


func _drop(_at: Vector2, data: Variant, slot: int) -> void:
	if _can_drop(_at, data, slot):
		slot_dropped.emit(int(data["inventory_slot"]), slot)


## Ward slot: "Sensor Buoy  2/2" and a strip that fills as the next charge
## comes back (hidden when full). Reuses the quest strip.
func _show_ward_charges(s: Dictionary, inv: Inventory, it: ItemData) -> void:
	var max_charges := int(it.param("charges", 2.0))
	var l: Label = s["label"]
	if it.icon != null:
		l.text = "%d/%d" % [inv.ward_charges, max_charges]
	else:
		l.text = "%s\n%d / %d" % [it.display_name, inv.ward_charges, max_charges]
	if inv.ward_charges <= 0:
		_font_color(l, COL_EMPTY)
	var bg: ColorRect = s["quest_bg"]
	var fill: ColorRect = s["quest_fill"]
	bg.visible = inv.ward_charges < max_charges
	fill.color = COL_WARD
	var recharge := maxf(it.param("recharge_time", 90.0), 0.01)
	fill.anchor_right = clampf(1.0 - inv.ward_recharge_left / recharge, 0.0, 1.0)


## Left-click acts on release, so pressing to start a drag doesn't also open
## the item in the shop (a finished drag's release goes to the drop target).
func _on_slot_input(event: InputEvent, slot: int) -> void:
	if not event is InputEventMouseButton:
		return
	if event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		slot_left_clicked.emit(slot)
	elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		slot_right_clicked.emit(slot)


## The key for item active `index` (Z / X by default), as shown on the bar.
## What pressing a consumable's key does, for its tooltip: potions are
## drunk, a Null Buoy is placed and a Sweep Flare is fired.
static func consumable_verb(it: ItemData) -> String:
	match it.effect:
		"null_ward": return "place one"
		"sweep": return "fire one"
		"restore": return "drink one"
	return "use one"


func _active_key(index: int) -> String:
	return Keybinds.short_label("item_active_%d" % (index + 1), ACTIVE_KEYS[index])


## The action whose key uses `slot`: item_slot_1..6, or place_ward for the ward slot.
func _slot_action(slot: int) -> String:
	return "place_ward" if slot == Inventory.WARD_SLOT else "item_slot_%d" % (slot + 1)


## "4" for whole numbers, "2.5" otherwise.
func _num(v: float) -> String:
	return str(int(v)) if is_equal_approx(v, roundf(v)) else "%.1f" % v
