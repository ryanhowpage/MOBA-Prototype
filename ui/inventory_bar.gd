class_name InventoryBar
extends GridContainer
## Always-visible item grid beside the ability panel: the six item slots in
## two rows of three, with the ward slot at the end of the top row. Hover a
## slot for the item's stats. The grid only reads the inventory; clicks are
## reported through signals and the HUD decides what they do (left-click
## opens the item in the shop; right-click sells it while the shop is open
## and does nothing otherwise, so it never opens the shop mid-fight).
## Each slot is three bands that never overlap: a row for its numbers (the key,
## 1-6 or 7 for the ward slot, on the left; a stack count, ward charges or
## relic tier on the right), the item's picture, and a thin progress strip
## (utility quest, restore or next ward charge). Only a recharging active
## counts down on its picture, which darkens while it does.
##
## While the shop is open (sell_enabled), hovering a slot whose item can be
## sold shows a Sell button with its price along the slot's bottom edge
## (slot_sell_pressed); right-clicking the slot still sells it too.
##
## Drag an item onto another item slot to swap them (slot_dropped); the HUD
## turns that into Champion.order_swap_slots, so it works online too.
##
## 5v5 (modes with a Relay Gate): the cell under the ward slot is the relic
## slot. It shows your relic's icon with a rim in its color, its tier (I-III)
## and, for an active relic, its key and cooldown. Before your first Relay
## gate win it is a dim outline whose tooltip lists your loadout; it pulses
## while a pick is waiting and flashes when a relic is won or upgraded.

signal slot_left_clicked(slot: int)
signal slot_right_clicked(slot: int)
## The hover Sell button of `slot` was pressed (only shown while sell_enabled).
signal slot_sell_pressed(slot: int)
## An item was dragged from item slot `from` onto item slot `to` (both 0-5).
signal slot_dropped(from: int, to: int)

const SLOT_SIZE := Vector2(48, 60)
## Height of the number row, and of the strip's band under the picture.
const NUMBERS_H := 15.0
const STRIP_BAND := 5.0
## Side of the square picture between them.
const PICTURE := SLOT_SIZE.y - NUMBERS_H - STRIP_BAND
const SEPARATION := 3
## Size of the whole grid (three item columns plus the ward column, two rows).
## Its wells are in the console's picture (tools/match_console/bake.py).
const GRID_SIZE := Vector2(SLOT_SIZE.x * 4 + SEPARATION * 3, SLOT_SIZE.y * 2 + SEPARATION)
const COL_EMPTY := Color(1, 1, 1, 0.35)
const COL_QUEST := DarkRelay.GOLD
const COL_WARD := Color(0.55, 1.0, 0.6)
const COL_RESTORE := Color(0.55, 1.0, 0.75)
## Slot index the relic slot reports; it never holds an item.
const RELIC_SLOT := -1

var champ = null
## Set by the HUD while the shop is open: hovered slots offer a Sell button.
var sell_enabled := false

## One entry per slot (0-5, then the ward slot): {button, label, icon,
## quest_bg, quest_fill, key, count, cd_shade, cd_label, sell}. `label` is the
## text of a slot without a picture.
var _slots: Array = []
## The relic slot (same entry shape as _slots), or {} before _ready.
var _relic_slot := {}
var _relic_shown := []  # what the relic slot shows, so it's set again only when that changed
## Relic id and tier the slot last showed, to flash it when either changes.
var _relic_seen := ""
## Ticks (ms) when the relic slot's flash started; 0 = none running.
var _relic_flash_at := 0
const RELIC_FLASH_MS := 2500
const COL_RELIC_EMPTY := Color(0.75, 0.6, 1.0)


func _ready() -> void:
	add_to_group(StreamFeed.TIPS_GROUP)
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
	# Bottom-right cell (under the ward slot): the relic slot.
	_relic_slot = _make_slot(RELIC_SLOT)
	for i in Inventory.ITEM_SLOTS:
		_slots.append(made[i])
	_slots.append(made[Inventory.WARD_SLOT])


## An item slot whose tooltip is the styled DarkRelay.tooltip with the
## item's picture beside it.
class SlotButton extends Button:
	var icon_tex: Texture2D

	func _make_custom_tooltip(for_text: String) -> Object:
		if for_text.strip_edges() == "":
			return null
		return DarkRelay.tooltip(for_text, icon_tex)


func _make_slot(slot: int) -> Dictionary:
	var b := SlotButton.new()
	b.custom_minimum_size = SLOT_SIZE
	b.focus_mode = Control.FOCUS_NONE
	b.clip_contents = true
	# A dark well with a hull edge; the item art keeps its own frame.
	var normal := DarkRelay.panel_style(DarkRelay.HULL_EDGE, 1, DarkRelay.R_CTL)
	normal.bg_color = Color(DarkRelay.INSET, 0.92)
	var hover := DarkRelay.panel_style(Color(DarkRelay.UI_LINE, 0.8), 1, DarkRelay.R_CTL)
	hover.bg_color = normal.bg_color
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	add_child(b)
	b.gui_input.connect(_on_slot_input.bind(slot))
	if slot >= 0 and slot < Inventory.ITEM_SLOTS:
		b.set_drag_forwarding(_drag_data.bind(slot, b), _can_drop.bind(slot), _drop.bind(slot))

	# Item picture, centered in the slot. The name moves to the tooltip.
	var icon := TextureRect.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	b.add_child(icon)
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.offset_top = NUMBERS_H
	icon.offset_bottom = -STRIP_BAND
	icon.visible = false

	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", DarkRelay.FS_BODY)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 4)
	b.add_child(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.offset_left = 3
	l.offset_right = -3
	l.offset_top = NUMBERS_H
	l.offset_bottom = -STRIP_BAND

	# Thin progress strip under the picture (quest, restore or ward charge).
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
	bg.offset_top = 1 - STRIP_BAND
	bg.offset_bottom = -2
	var fill := ColorRect.new()
	fill.color = COL_QUEST
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_child(fill)
	fill.anchor_top = 0.0
	fill.anchor_bottom = 1.0
	fill.anchor_left = 0.0
	fill.anchor_right = 0.0
	bg.visible = false

	# Item active: dark shade and seconds left over the picture while it recharges.
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.offset_left = (SLOT_SIZE.x - PICTURE) / 2.0
	shade.offset_right = -shade.offset_left
	shade.offset_top = NUMBERS_H
	shade.offset_bottom = -STRIP_BAND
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

	# The number row: a long key name is cut short rather than run into the count.
	var numbers := HBoxContainer.new()
	numbers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	numbers.add_theme_constant_override("separation", 2)
	b.add_child(numbers)
	numbers.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	numbers.offset_left = 5
	numbers.offset_right = -4
	var key := _number_label()
	key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	key.clip_text = true
	key.add_theme_color_override("font_color", DarkRelay.UI_LINE)
	numbers.add_child(key)
	var count := _number_label()
	numbers.add_child(count)

	# Sell button along the bottom, shown on hover while the shop is open.
	var sell := Button.new()
	sell.focus_mode = Control.FOCUS_NONE
	sell.button_mask = MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT
	sell.add_theme_font_size_override("font_size", DarkRelay.FS_MICRO)
	var sell_style := DarkRelay.panel_style(Color(DarkRelay.GOLD, 0.9), 1, 4)
	sell_style.bg_color = Color(0.08, 0.06, 0.02, 0.92)
	sell_style.set_content_margin_all(1)
	sell.add_theme_stylebox_override("normal", sell_style)
	var sell_hover := sell_style.duplicate()
	sell_hover.bg_color = Color(0.3, 0.22, 0.05, 0.95)
	sell.add_theme_stylebox_override("hover", sell_hover)
	sell.add_theme_stylebox_override("pressed", sell_hover)
	sell.add_theme_color_override("font_color", DarkRelay.GOLD)
	sell.add_theme_color_override("font_hover_color", Color(1.0, 0.95, 0.7))
	b.add_child(sell)
	sell.anchor_left = 0.0
	sell.anchor_right = 1.0
	sell.anchor_top = 1.0
	sell.anchor_bottom = 1.0
	sell.offset_left = 2
	sell.offset_right = -2
	sell.offset_bottom = -2
	sell.grow_vertical = Control.GROW_DIRECTION_BEGIN
	sell.offset_top = sell.offset_bottom - sell.get_combined_minimum_size().y
	sell.visible = false
	if slot != RELIC_SLOT:
		sell.pressed.connect(func() -> void: slot_sell_pressed.emit(slot))

	return {"button": b, "label": l, "icon": icon, "quest_bg": bg, "quest_fill": fill,
			"key": key, "count": count, "cd_shade": shade, "cd_label": cd, "sell": sell}


func _number_label() -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 4)
	return l


func _process(_delta: float) -> void:
	if champ == null or not is_instance_valid(champ) or champ.inventory == null:
		return
	var inv: Inventory = champ.inventory
	for idx in _slots.size():
		var slot: int = idx if idx < Inventory.ITEM_SLOTS else Inventory.WARD_SLOT
		_refresh_slot(_slots[idx], inv, slot)
		_refresh_sell(_slots[idx], inv, slot)
	if not _relic_slot.is_empty():
		_refresh_relic(_relic_slot)


## For stream viewers (core/stream_feed.gd): each filled slot's box and what
## the item or relic does, as [slot, box, text]. Leaves out selling, keys and
## countdowns, which only matter to the player.
func stream_tips() -> Array:
	var out := []
	if champ == null or not is_instance_valid(champ) or champ.inventory == null:
		return out
	for idx in _slots.size():
		var slot: int = idx if idx < Inventory.ITEM_SLOTS else Inventory.WARD_SLOT
		var it: ItemData = champ.inventory.get_slot(slot)
		if it != null:
			out.append(["ward" if slot == Inventory.WARD_SLOT else "item%d" % (slot + 1), _slot_box(_slots[idx]), TooltipFormat.item_text(it)])
	var r: RelicData = champ.get("relic")
	if r != null and not _relic_slot.is_empty():
		var tier := clampi(int(champ.get("relic_tier")), 1, Relics.MAX_TIER)
		out.append(["relic", _slot_box(_relic_slot), "%s %s  (Relic)\n%s" % [r.display_name, ROMAN[tier - 1], r.text_at(tier)]])
	return out


func _slot_box(s: Dictionary) -> Rect2:
	var b: Button = s["button"]
	return Rect2(b.position, b.size)


## Shows the slot's Sell button while the shop is open, the mouse is over
## the slot and its item can be sold now.
func _refresh_sell(s: Dictionary, inv: Inventory, slot: int) -> void:
	var sell: Button = s["sell"]
	var b: Button = s["button"]
	var it: ItemData = inv.get_slot(slot)
	var show := sell_enabled and it != null and it.purchasable and is_visible_in_tree() \
			and b.get_global_rect().has_point(b.get_global_mouse_position()) \
			and Shop.can_sell(champ, slot)
	if show:
		var text := "Sell %d" % (Shop.sell_price(it) - Shop.sell_to_pool(champ, slot))
		if sell.text != text:
			sell.text = text
			sell.offset_top = sell.offset_bottom - sell.get_combined_minimum_size().y
	if sell.visible != show:
		sell.visible = show


## The relic slot: hidden on modes without a Relay Gate; a dim outline before
## the first win (pulsing while a pick waits); then the relic's icon, tier
## and, for an active relic, its key and cooldown.
func _refresh_relic(s: Dictionary) -> void:
	var b: SlotButton = s["button"]
	var r: RelicData = champ.get("relic")
	# Relics are only won at the Relay Gate: 5v5 maps, never The Spire.
	var has_gate: bool = Game.mode_rules().relay_gate and Game.map_id != MatchSetup.MAP_SPIRE
	b.visible = r != null or has_gate
	if not b.visible:
		return
	var icon: TextureRect = s["icon"]
	var l: Label = s["label"]
	var key: Label = s["key"]
	var count: Label = s["count"]
	(s["quest_bg"] as ColorRect).visible = false
	var tier: int = clampi(int(champ.get("relic_tier")), 1, Relics.MAX_TIER)
	var seen := "" if r == null else "%s:%d" % [r.id, tier]
	if seen != _relic_seen:
		if seen != "":
			_relic_flash_at = Time.get_ticks_msec()
		_relic_seen = seen
	var pending: bool = bool(champ.get("relic_choice_pending"))
	var rim: Color = r.color if r != null else COL_RELIC_EMPTY
	# Pulse while a pick waits; a short bright flash after a win or upgrade.
	var glow := 0.0
	if pending:
		glow = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 160.0)
	elif _relic_flash_at > 0:
		var t := float(Time.get_ticks_msec() - _relic_flash_at) / RELIC_FLASH_MS
		if t >= 1.0:
			_relic_flash_at = 0
		else:
			glow = (1.0 - t) * (0.5 + 0.5 * cos(t * TAU * 3.0))
	# Active relics and passives with an internal cooldown (Bastion Field) shade while recharging.
	var cd_left := maxf(0.0, float(champ.get("relic_ready_at")) - Game.match_time)
	var tip_shown := b.is_hovered()
	var shows := [r, tier, pending, glow, ceili(cd_left), Keybinds.version]
	if shows == _relic_shown and not tip_shown:
		return
	_relic_shown = shows
	_relic_style(b, rim, r != null, glow)
	if r == null:
		icon.texture = null
		icon.visible = false
		b.icon_tex = null
		key.text = ""
		count.text = ""
		(s["cd_shade"] as ColorRect).visible = false
		l.text = "Pick!" if pending else "Relic"
		_font_color(l, rim if pending else Color(rim, 0.55))
		if tip_shown:
			b.tooltip_text = _relic_empty_tip(pending)
		return
	icon.texture = AbilityIcons.relic(r)
	icon.visible = icon.texture != null
	b.icon_tex = icon.texture
	l.text = "" if icon.visible else r.display_name
	count.text = ROMAN[tier - 1]
	_font_color(count, rim.lightened(0.3))
	# The key keeps its place while blank, so the tier stays on the right.
	key.text = Keybinds.short_label("relic_active", "") if r.active else ""
	(s["cd_shade"] as ColorRect).visible = cd_left > 0.0
	(s["cd_label"] as Label).text = "%d" % int(ceilf(cd_left))
	if tip_shown:
		b.tooltip_text = relic_tip(r, tier, cd_left)


const ROMAN := ["I", "II", "III"]


## Tooltip for a held relic: name and tier, this tier's effect, the active's
## state and the next tier's numbers.
static func relic_tip(r: RelicData, tier: int, cd_left := 0.0) -> String:
	var tip := "%s %s  (Relic, %s)\n%s" % [r.display_name, ROMAN[clampi(tier, 1, 3) - 1], "Active" if r.active else "Passive", r.text_at(tier)]
	if r.active:
		tip += "\nActive (%s): %s" % [Hud._k("relic_active"), "ready" if cd_left <= 0.0 else "%d s" % int(ceilf(cd_left))]
	elif cd_left > 0.0:
		tip += "\nReady again in %d s" % int(ceilf(cd_left))
	if tier < Relics.MAX_TIER:
		tip += "\nNext Relay Gate win, tier %s: %s" % [ROMAN[tier], r.text_at(tier + 1)]
	else:
		tip += "\nMax tier"
	return tip


func _relic_empty_tip(pending: bool) -> String:
	var names := PackedStringArray()
	for x in champ.get("relic_loadout"):
		names.append(x.display_name)
	var tip := "Relic Slot (Empty)"
	if pending:
		tip += "\nRelay Gate won! Pick your relic in the window above."
	else:
		tip += "\nWin a Relay Gate fight to pick one of your loadout."
	if not names.is_empty():
		tip += "\nLoadout: %s" % ", ".join(names)
	return tip


## The relic slot's rim: its color (dim while empty), brightened and widened
## by `glow` (0-1) for the pick pulse and the win flash.
func _relic_style(b: Button, rim: Color, held: bool, glow: float) -> void:
	var base := Color(rim, 0.85 if held else 0.35)
	var col := base.lerp(Color(rim.lightened(0.5), 1.0), glow)
	var width := 2 if held else 1
	if glow > 0.05:
		width = 3
	var cur: StyleBoxFlat = b.get_theme_stylebox("normal")
	if cur != null and cur.border_color == col and cur.border_width_top == width:
		return
	var normal := DarkRelay.panel_style(col, width, 8)
	if held:
		normal.bg_color = DarkRelay.UI_BG.lerp(rim, 0.12)
	var hover := DarkRelay.panel_style(Color(rim.lightened(0.3), 1.0), maxi(width, 2), 8)
	hover.bg_color = normal.bg_color
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)


func _refresh_slot(s: Dictionary, inv: Inventory, slot: int) -> void:
	var it: ItemData = inv.get_slot(slot)
	var l: Label = s["label"]
	var count: Label = s["count"]
	var b: Button = s["button"]
	var bg: ColorRect = s["quest_bg"]
	var icon: TextureRect = s["icon"]
	var has_active := it != null and it.active != null
	var consumable: bool = it != null and it.is_consumable()
	var cd_left := inv.active_cooldown(it) if has_active or consumable else 0.0
	var key_text := Keybinds.short_label(_slot_action(slot), "")
	var ward := slot == Inventory.WARD_SLOT and it != null and it.param("charges", 0.0) > 0.0
	# Keep continuous progress bars live. Rebuild hovered tooltips even if
	# the item is unchanged (e.g. the team's share of a sale can change).
	var state := [it, key_text, ceili(cd_left), b.is_hovered()]
	if consumable:
		state.append(inv.count_at(slot))
		state.append(inv.restore_left(it.id))
	elif ward:
		state.append(inv.ward_charges)
		state.append(inv.ward_recharge_left)
	elif it != null and it.effect == "utility_quest":
		state.append(inv.quest_gold)
	if not b.is_hovered() and s.get("last_state") == state:
		return
	s["last_state"] = state
	icon.texture = it.icon if it != null else null
	icon.visible = icon.texture != null
	(b as SlotButton).icon_tex = icon.texture
	# Empty slots show their key too, dimmed, so the 1-6 layout is always visible.
	(s["key"] as Label).text = key_text
	(s["key"] as Label).modulate = Color.WHITE if it != null else Color(1, 1, 1, 0.45)
	(s["cd_shade"] as ColorRect).visible = cd_left > 0.0
	(s["cd_label"] as Label).text = "%d" % int(ceilf(cd_left))
	count.text = ""
	if it == null:
		l.text = "Ward" if slot == Inventory.WARD_SLOT else ""
		_font_color(l, COL_EMPTY)
		b.tooltip_text = "Ward Slot (Empty)" if slot == Inventory.WARD_SLOT else ""
		bg.visible = false
		return

	l.text = "" if icon.visible else it.display_name
	_font_color(l, Color.WHITE)
	_font_color(count, COL_EMPTY if ward and inv.ward_charges <= 0 else Color.WHITE)
	# The tooltip only shows on hover, so its text is only rebuilt then.
	var tip_shown := b.is_hovered()
	var tip := it.display_name
	if tip_shown:
		tip = TooltipFormat.item_text(it)
		if has_active:
			tip += "\nActive (%s): %s" % [Hud._k(_slot_action(slot)), "ready" if cd_left <= 0.0 else "%d s" % int(ceilf(cd_left))]
	if consumable:
		_show_stack(s, inv, it, slot)
		if tip_shown:
			tip += "\n%d / %d   %s: %s\n%s" % [inv.count_at(slot), it.max_stack, Hud._k(_slot_action(slot)), consumable_verb(it), it.restore_text()]
			if inv.restore_left(it.id) > 0.0:
				tip += "\nRestoring: %d s left" % int(ceilf(inv.restore_left(it.id)))
	elif ward:
		_show_ward_charges(s, inv, it)
		if tip_shown:
			tip += "\nCharges %d / %d  (%s %s at the cursor)" % [inv.ward_charges, int(it.param("charges", 2.0)), Hud._k("place_ward"), "sweeps" if it.effect == "sweeper" else "places a ward"]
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


## Consumable slot: the stack count in the number row, and a strip that
## drains while its restore runs (reuses the quest strip).
func _show_stack(s: Dictionary, inv: Inventory, it: ItemData, slot: int) -> void:
	(s["count"] as Label).text = str(inv.count_at(slot))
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


## Ward slot: its charges ("2/2") in the number row and a strip that fills as the next charge
## comes back (hidden when full). Reuses the quest strip.
func _show_ward_charges(s: Dictionary, inv: Inventory, it: ItemData) -> void:
	var max_charges := int(it.param("charges", 2.0))
	(s["count"] as Label).text = "%d/%d" % [inv.ward_charges, max_charges]
	var bg: ColorRect = s["quest_bg"]
	var fill: ColorRect = s["quest_fill"]
	bg.visible = inv.ward_charges < max_charges
	fill.color = COL_WARD
	var recharge := maxf(it.param("recharge_time", 90.0), 0.01)
	fill.anchor_right = clampf(1.0 - inv.ward_recharge_left / recharge, 0.0, 1.0)


## Left-click acts on release, so pressing to start a drag doesn't also open
## the item in the shop (a finished drag's release goes to the drop target).
func _on_slot_input(event: InputEvent, slot: int) -> void:
	if not event is InputEventMouseButton or slot == RELIC_SLOT:
		return
	if event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		slot_left_clicked.emit(slot)
	elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		slot_right_clicked.emit(slot)


## The item slot (0-5, or Inventory.WARD_SLOT) whose button is under
## screen point `m`, or -1 (the relic slot counts as none).
func slot_at(m: Vector2) -> int:
	for i in _slots.size():
		var b: Control = _slots[i].button
		if b != null and b.is_visible_in_tree() and b.get_global_rect().has_point(m):
			return i
	return -1


## What pressing a consumable's key does, for its tooltip: potions are
## drunk, a Null Buoy is placed and a Sweep Flare is fired.
static func consumable_verb(it: ItemData) -> String:
	match it.effect:
		"null_ward": return "place one"
		"sweep": return "fire one"
		"restore": return "drink one"
	return "use one"


## The action whose key uses `slot`: item_slot_1..6, or place_ward for the ward slot.
func _slot_action(slot: int) -> String:
	return "place_ward" if slot == Inventory.WARD_SLOT else "item_slot_%d" % (slot + 1)


## "4" for whole numbers, "2.5" otherwise.
func _num(v: float) -> String:
	return str(int(v)) if is_equal_approx(v, roundf(v)) else "%.1f" % v
