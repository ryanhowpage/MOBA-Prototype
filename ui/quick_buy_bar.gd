class_name QuickBuyBar
extends VBoxContainer
## A small block over the item grid, as wide as it: a "Buy Next" button while you can shop
## (at your fountain or while dead), so a quick trip home needs no shop
## window, and the quick-buy queue's pinned items (QuickBuy, pinned in the
## shop). Left-click a pin to open it in the shop, right-click to unpin it.
## Hidden when there is nothing to show. Both go through the shop panel
## (ShopPanel.buy_next and ShopPanel.quick_buy), so they buy exactly what
## the shop would.

const PIN_SIZE := 34
const ROW_GAP := 4
## Pins row plus the Buy Next row.
const HEIGHT := PIN_SIZE * 2 + ROW_GAP
const COL_DIM := Color(0.7, 0.7, 0.7)

var shop: ShopPanel = null
var recap: DeathRecapPanel
## Panels that use the same spot (the talent and stat point pickers): while
## one shows, the strip hides. Quick buy keeps buying either way.
var blockers: Array = []
var _next: Button
var _next_caption := ""
var _next_width := 0.0
var _label: Label
var _pins: Array = []   ## Buttons, one per QuickBuy.MAX_PINS.


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_END
	add_theme_constant_override("separation", ROW_GAP)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	add_child(row)
	_label = DarkRelay.label("Quick Buy", DarkRelay.FS_SMALL)
	_label.add_theme_color_override("font_color", Color(0.85, 0.88, 0.95))
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_label.add_theme_constant_override("outline_size", 4)
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label.size_flags_vertical = Control.SIZE_FILL
	row.add_child(_label)
	for i in QuickBuy.MAX_PINS:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(PIN_SIZE, PIN_SIZE)
		b.theme_type_variation = DarkRelay.ICON_BUTTON
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_font_size_override("font_size", DarkRelay.FS_MICRO)
		b.pressed.connect(_on_pin_clicked.bind(i))
		b.gui_input.connect(_on_pin_input.bind(i))
		row.add_child(b)
		_pins.append(b)
	_next = Button.new()
	_next.focus_mode = Control.FOCUS_NONE
	_next.add_theme_font_size_override("font_size", DarkRelay.FS_BODY)
	_next.custom_minimum_size = Vector2(0, PIN_SIZE)
	_next.clip_text = true
	_next.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_next.tooltip_text = "Buys the next item on your recommended build, or the part of it you can afford."
	_next.pressed.connect(func() -> void:
		if shop != null:
			shop.buy_next())
	add_child(_next)


## Keep the price intact. Only remeasure when the offer or button width changes.
func _set_offer(item_name: String, price: int) -> void:
	var caption := "Buy Next: %s %d" % [item_name, price]
	if caption == _next_caption and _next_width == _next.size.x:
		return
	_next_caption = caption
	_next_width = _next.size.x
	var width := _next_width - _next.get_theme_stylebox("normal").get_minimum_size().x
	var font := _next.get_theme_font("font")
	var px := _next.get_theme_font_size("font_size")
	while font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
		item_name = item_name.left(-1).strip_edges()
		if item_name.is_empty():
			caption = "Buy Next: %d" % price
			break
		caption = "Buy Next: %s\u2026 %d" % [item_name, price]
	_next.text = caption


func _process(_delta: float) -> void:
	if recap != null and recap.open and recap.visible:
		visible = false
		return
	if shop == null or shop.champ == null or not is_instance_valid(shop.champ) or shop.quick_buy == null:
		visible = false
		return
	var champ = shop.champ
	var qb: QuickBuy = shop.quick_buy
	var can_shop: bool = champ.can_shop()
	var next := shop.suggested_next() if can_shop and not Game.game_over else null
	var step := Shop.next_step_toward(champ, next) if next != null else null
	_next.visible = step != null
	if _next.visible:
		var price := Shop.buy_price(champ, step)
		_set_offer(step.display_name, price)
		_next.tooltip_text = "Buys %s for %d gold%s." % [step.display_name, price,
				"" if step == next else " toward %s" % next.display_name]
	var items := qb.items()
	(_label.get_parent() as Control).visible = not items.is_empty()
	_label.text = "Quick Buy (Paused)" if qb.paused() and can_shop else "Quick Buy"
	var working := qb.active_target() if can_shop else null
	for i in _pins.size():
		var b: Button = _pins[i]
		b.visible = i < items.size()
		if not b.visible:
			continue
		var it: ItemData = items[i]
		b.icon = it.icon
		b.text = "" if it.icon != null else it.display_name.left(3)
		var left := Shop.buy_price(champ, it)
		b.tooltip_text = "%s: %d gold to go\nBought for you whenever you can shop.\nLeft-click: open in the shop   Right-click: unpin" % [it.display_name, left]
		# The pin being bought toward glows gold while a step is affordable.
		b.modulate = Color(1.0, 0.9, 0.5) if it == working else Color.WHITE
	visible = _next.visible or not items.is_empty()
	# Small windows and big UI scales: step aside for the open shop.
	if visible and shop.visible and shop.get_global_rect().intersects(get_global_rect()):
		visible = false
	for b in blockers:
		if b != null and is_instance_valid(b) and (b as Control).visible:
			visible = false


## True if the mouse is over a visible button here (the gaps between them
## let clicks through to the map).
func mouse_over(m: Vector2) -> bool:
	if not is_visible_in_tree():
		return false
	for b in _pins + [_next]:
		if (b as Control).is_visible_in_tree() and (b as Control).get_global_rect().has_point(m):
			return true
	return false


func _on_pin_clicked(i: int) -> void:
	var items := shop.quick_buy.items()
	if i < items.size():
		shop.show()
		shop._select(items[i], -1)


func _on_pin_input(event: InputEvent, i: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		accept_event()
		var items := shop.quick_buy.items()
		if i < items.size():
			shop.quick_buy.unpin((items[i] as ItemData).id)
