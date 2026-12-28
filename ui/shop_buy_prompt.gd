class_name ShopBuyPrompt
extends Control
## The Shop's "are you sure": the skin, what it costs and what is left after.
## Once it is bought the same window offers to wear it.

signal confirmed
signal wear_pressed

var offer: ShopOffer
var _head: Label
var _art: TextureRect
var _name: Label
var _sums := GridContainer.new()
var _error: Label
var _yes: Button
var _no: Button
var _bought := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	hide()
	visibility_changed.connect(func() -> void:
		if visible and not is_visible_in_tree() and not _no.disabled:
			hide())
	var shade := ColorRect.new()
	shade.color = Color(DarkRelay.VOID, 0.82)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var middle := CenterContainer.new()
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(middle)
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := PanelContainer.new()
	var style := DarkRelay.window_style()
	style.set_content_margin_all(DarkRelay.SP_5)
	box.add_theme_stylebox_override("panel", style)
	middle.add_child(box)
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = 440
	col.add_theme_constant_override("separation", DarkRelay.SP_3)
	box.add_child(col)
	_head = DarkRelay.title_label("", DarkRelay.FS_TITLE)
	col.add_child(_head)
	_art = ProfileScreen._banner_art(247)
	col.add_child(_art)
	_name = DarkRelay.label("", DarkRelay.FS_SUB)
	_name.add_theme_font_override("font", DarkRelay.ui_font(700))
	col.add_child(_name)
	_sums.columns = 2
	col.add_child(_sums)
	_error = DarkRelay.label("", DarkRelay.FS_SMALL, DarkRelay.WARN)
	_error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_error)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DarkRelay.SP_3)
	col.add_child(row)
	_no = _button(row, _on_no)
	_no.name = "NotNow"
	_yes = _button(row, _on_yes)
	_yes.name = "ConfirmBuy"
	DarkRelay.make_primary(_yes)


func _button(row: Node, action: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size.y = DarkRelay.H_LG
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", DarkRelay.FS_SUB)
	b.pressed.connect(action)
	row.add_child(b)
	return b


func ask(o: ShopOffer, price: int, credits: int) -> void:
	offer = o
	_bought = false
	_head.text = "Buy This Skin?"
	_art.texture = AbilityIcons.splash(o.voyager, o.id)
	_name.text = "%s for %s" % [o.title(), o.voyager.display_name]
	_sums.show()
	AccountPage._free_children(_sums)
	for sum in [["You have", credits, DarkRelay.SIGNAL], ["Price", price, DarkRelay.CRIT_SPELL], ["Left after", credits - price, DarkRelay.SIGNAL]]:
		var what := DarkRelay.label(sum[0], DarkRelay.FS_BODY, DarkRelay.TEXT_2)
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_sums.add_child(what)
		var amount := DarkRelay.label("%d Credits" % sum[1], DarkRelay.FS_BODY, sum[2])
		amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_sums.add_child(amount)
	_yes.text = "Buy"
	_no.text = "Not Now"
	show_busy(false, "")
	show()
	_no.grab_focus()


## While the service answers, and what it said when it refused.
func show_busy(busy: bool, why: String) -> void:
	_yes.disabled = busy
	_no.disabled = busy
	_error.text = why
	_error.visible = why != ""


func show_bought() -> void:
	_bought = true
	_head.text = "It's Yours"
	_sums.hide()
	_yes.text = "Wear It Now"
	_no.text = "Keep Shopping"
	show_busy(false, "")
	_yes.grab_focus()


func _on_yes() -> void:
	if _bought:
		wear_pressed.emit()
	else:
		confirmed.emit()


func _on_no() -> void:
	hide()


## Esc closes this first, not the Shop, and never while a purchase is on its way.
func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed("main_menu"):
		get_viewport().set_input_as_handled()
		if not _no.disabled:
			hide()
