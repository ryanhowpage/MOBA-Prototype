class_name InventoryBar
extends HBoxContainer
## Always-visible item bar at the bottom of the screen: the six item slots and
## the ward slot. Hover a slot for the item's stats. The bar only reads the
## inventory; clicks are reported through signals and the HUD decides what
## they do (open the item in the shop, or sell it while the shop is open).
## Items with an active show their key (Z or X) in the top-left corner and
## darken with a countdown while the active recharges.
##
## Right of the ward slot sits the consumable bar: one smaller slot per
## consumable on sale (Inventory.consumable_bar()), with its key (1, 2), how
## many you hold, its cooldown, and a strip that drains while it restores.
## Clicking one reports consumable_clicked; the HUD passes it on.

signal slot_left_clicked(slot: int)
signal slot_right_clicked(slot: int)
## A consumable slot was left-clicked: index into Inventory.consumable_bar().
signal consumable_clicked(index: int)

const SLOT_SIZE := Vector2(96, 60)
const WARD_GAP := 14
const COL_EMPTY := Color(1, 1, 1, 0.35)
const COL_QUEST := Color(1.0, 0.85, 0.35)
const COL_WARD := Color(0.55, 1.0, 0.6)
const ACTIVE_KEYS := ["Z", "X"]
const CONSUMABLE_SIZE := Vector2(60, 60)
const COL_RESTORE := Color(0.55, 1.0, 0.75)

var champ = null

## One entry per slot (0-5, then the ward slot): {button, label, icon,
## quest_bg, quest_fill, key, cd_shade, cd_label}.
var _slots: Array = []
## One entry per consumable on the bar, same shape as _slots, plus "item".
var _consumables: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 6)
	for i in Inventory.ITEM_SLOTS:
		_slots.append(_make_slot(i))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(WARD_GAP, 0)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(gap)
	_slots.append(_make_slot(Inventory.WARD_SLOT))
	var bar := Inventory.consumable_bar()
	if not bar.is_empty():
		var gap2 := Control.new()
		gap2.custom_minimum_size = Vector2(WARD_GAP, 0)
		gap2.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(gap2)
	for i in bar.size():
		var s := _make_slot(-1 - i)
		(s["button"] as Button).custom_minimum_size = CONSUMABLE_SIZE
		s["item"] = bar[i]
		_consumables.append(s)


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
	if slot >= 0:
		b.gui_input.connect(_on_slot_input.bind(slot))
	else:
		b.gui_input.connect(_on_consumable_input.bind(-1 - slot))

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
	for i in _consumables.size():
		_refresh_consumable(_consumables[i], inv, i)


## A consumable slot: picture (dim when you have none), key, count, cooldown,
## and a strip showing how much of a running restore is left.
func _refresh_consumable(s: Dictionary, inv: Inventory, index: int) -> void:
	var it: ItemData = s["item"]
	var count := inv.consumable_count(it.id)
	var icon: TextureRect = s["icon"]
	icon.texture = it.icon
	icon.visible = it.icon != null
	icon.modulate = Color.WHITE if count > 0 else Color(1, 1, 1, 0.3)
	var l: Label = s["label"]
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if icon.visible else HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM if icon.visible else VERTICAL_ALIGNMENT_CENTER
	l.text = str(count) if icon.visible else "%s\n%d" % [it.display_name, count]
	l.add_theme_color_override("font_color", Color.WHITE if count > 0 else COL_EMPTY)
	var key: Label = s["key"]
	key.visible = true
	key.text = str(index + 1)
	var cd_left := inv.active_cooldown(it)
	(s["cd_shade"] as ColorRect).visible = cd_left > 0.0
	(s["cd_label"] as Label).text = "%d" % int(ceilf(cd_left))
	var left := inv.restore_left(it.id)
	var bg: ColorRect = s["quest_bg"]
	bg.visible = left > 0.0
	(s["quest_fill"] as ColorRect).color = COL_RESTORE
	(s["quest_fill"] as ColorRect).anchor_right = clampf(left / maxf(it.param("duration", 10.0), 0.01), 0.0, 1.0)
	var tip := "%s  x%d / %d  (%d: use)\n%s" % [it.display_name, count, it.max_stack, index + 1, it.restore_text()]
	if left > 0.0:
		tip += "\nRestoring: %d s left" % int(ceilf(left))
	tip += "\nBuy at the shop for %d gold" % it.cost
	(s["button"] as Button).tooltip_text = tip


func _refresh_slot(s: Dictionary, inv: Inventory, slot: int) -> void:
	var it: ItemData = inv.get_slot(slot)
	var l: Label = s["label"]
	var b: Button = s["button"]
	var bg: ColorRect = s["quest_bg"]
	var icon: TextureRect = s["icon"]
	icon.texture = it.icon if it != null else null
	icon.visible = icon.texture != null
	var active_index := inv.active_items().find(it) if it != null and it.active != null else -1
	var cd_left := inv.active_cooldown(it) if active_index >= 0 else 0.0
	(s["key"] as Label).visible = active_index >= 0
	(s["key"] as Label).text = ACTIVE_KEYS[active_index] if active_index >= 0 and active_index < ACTIVE_KEYS.size() else ""
	(s["cd_shade"] as ColorRect).visible = cd_left > 0.0
	(s["cd_label"] as Label).text = "%d" % int(ceilf(cd_left))
	# With a picture, the label only carries ward charges, in the bottom corner.
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if icon.visible else HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM if icon.visible else VERTICAL_ALIGNMENT_CENTER
	if it == null:
		l.text = "Ward" if slot == Inventory.WARD_SLOT else ""
		l.add_theme_color_override("font_color", COL_EMPTY)
		b.tooltip_text = "Ward slot (empty)" if slot == Inventory.WARD_SLOT else ""
		bg.visible = false
		return

	l.text = "" if icon.visible else it.display_name
	l.add_theme_color_override("font_color", Color(1, 1, 1))
	var tip := it.display_name
	var stats := it.stat_text()
	if stats != "":
		tip += "\n" + stats
	if it.identity != "":
		tip += "\n" + it.identity
	if active_index >= 0:
		var key_name: String = ACTIVE_KEYS[active_index] if active_index < ACTIVE_KEYS.size() else "?"
		tip += "\nActive (%s): %s" % [key_name, "ready" if cd_left <= 0.0 else "%d s" % int(ceilf(cd_left))]
	if slot == Inventory.WARD_SLOT and it.param("charges", 0.0) > 0.0:
		_show_ward_charges(s, inv, it)
		tip += "\nCharges %d / %d  (4 places a ward at the cursor)" % [inv.ward_charges, int(it.param("charges", 2.0))]
		if inv.ward_charges < int(it.param("charges", 2.0)):
			tip += "\nNext charge in %d s" % int(ceilf(inv.ward_recharge_left))
	elif it.effect == "utility_quest":
		var goal := it.param("gold_to_upgrade", 500.0)
		tip += "\nQuest: %d / %d gold" % [int(inv.quest_gold), int(goal)]
		bg.visible = true
		(s["quest_fill"] as ColorRect).color = COL_QUEST
		(s["quest_fill"] as ColorRect).anchor_right = clampf(inv.quest_gold / maxf(goal, 1.0), 0.0, 1.0)
	else:
		bg.visible = false
	if it.purchasable:
		tip += "\nSells for %d (right-click with the shop open)" % Shop.sell_price(it)
	b.tooltip_text = tip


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
		l.add_theme_color_override("font_color", COL_EMPTY)
	var bg: ColorRect = s["quest_bg"]
	var fill: ColorRect = s["quest_fill"]
	bg.visible = inv.ward_charges < max_charges
	fill.color = COL_WARD
	var recharge := maxf(it.param("recharge_time", 90.0), 0.01)
	fill.anchor_right = clampf(1.0 - inv.ward_recharge_left / recharge, 0.0, 1.0)


func _on_consumable_input(event: InputEvent, index: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		consumable_clicked.emit(index)


func _on_slot_input(event: InputEvent, slot: int) -> void:
	if not (event is InputEventMouseButton and event.pressed):
		return
	if event.button_index == MOUSE_BUTTON_LEFT:
		slot_left_clicked.emit(slot)
	elif event.button_index == MOUSE_BUTTON_RIGHT:
		slot_right_clicked.emit(slot)
