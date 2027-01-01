class_name ShopCard
extends PanelContainer
## One cosmetic in the Shop's grid: its picture, name, whose it is and its
## price, or how else to get it. The words of a title are its picture.

signal picked

var offer: ShopOffer
var _art: TextureRect
var _frame := Control.new()
var _price := DarkRelay.label("", DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
var _on := false
var _hover := false


static func make(o: ShopOffer, width: float) -> ShopCard:
	var card := ShopCard.new()
	card.offer = o
	card._build(width)
	return card


func _build(width: float) -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size.x = width
	tooltip_text = offer.line()
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 0)
	add_child(col)
	_frame.custom_minimum_size.y = roundf(width * 0.5625)
	_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.clip_contents = true
	col.add_child(_frame)
	var picture := art_of(offer)
	if picture is TextureRect:
		_art = picture
	_frame.add_child(picture)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if offer.tier() > 0:
		var tag := tier_tag(offer.tier())
		_frame.add_child(tag)
		tag.position = Vector2(DarkRelay.SP_2, DarkRelay.SP_2)
	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, DarkRelay.SP_2)
	col.add_child(pad)
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_theme_constant_override("separation", 0)
	pad.add_child(words)
	var title := DarkRelay.label(offer.title(), DarkRelay.FS_BODY, DarkRelay.SIGNAL)
	title.add_theme_font_override("font", DarkRelay.ui_font(700))
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	# A title is written across its card already.
	title.visible = offer.kind != "title"
	words.add_child(title)
	var foot := HBoxContainer.new()
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_child(foot)
	var whose := DarkRelay.label(offer.owner_text(), DarkRelay.FS_SMALL, offer.owner_color())
	whose.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	whose.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	foot.add_child(whose)
	_price.add_theme_font_override("font", DarkRelay.ui_font(700))
	foot.add_child(_price)
	mouse_entered.connect(_set_hover.bind(true))
	mouse_exited.connect(_set_hover.bind(false))
	focus_entered.connect(_draw_frame)
	focus_exited.connect(_draw_frame)
	resized.connect(func() -> void: _frame.custom_minimum_size.y = roundf(size.x * 0.5625))
	_draw_frame()


## A picture of any offer that fills the space it gets. A skin's starts empty:
## its art is big, so whoever shows it calls show_art().
static func art_of(o: ShopOffer) -> Control:
	match o.kind:
		"ward":
			return GearView.make(o.id)
		"title":
			var words := DarkRelay.title_label(o.title(), DarkRelay.FS_TITLE, DarkRelay.SIGNAL)
			words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			return words
	var art := ProfileScreen._banner_art(0)
	if o.kind != "skin":
		art.texture = ProfileScreen._reward_art(o.kind, o.id)
	return art


static func tier_tag(tier: int) -> PanelContainer:
	var tag := PanelContainer.new()
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var color: Color = ShopOffer.TIER_COLORS[tier]
	var style := DarkRelay.panel_style(color, 1, DarkRelay.R_CHIP)
	style.set_content_margin_all(2)
	style.content_margin_left = DarkRelay.SP_2
	style.content_margin_right = DarkRelay.SP_2
	tag.add_theme_stylebox_override("panel", style)
	tag.add_child(DarkRelay.caps_label(ShopOffer.TIER_NAMES[tier], color))
	return tag


func show_art(art: Texture2D) -> void:
	if _art != null:
		_art.texture = art


## True when the picture is there or needs no loading.
func has_art() -> bool:
	return offer.kind != "skin" or _art.texture != null


func show_state(state: Dictionary) -> void:
	var now := offer.status(state)
	_price.text = now.text
	_price.add_theme_color_override("font_color", {"worn": DarkRelay.GOOD, "owned": DarkRelay.GOOD, "season": DarkRelay.GOLD, "cash": DarkRelay.SIGNAL,
		"buy": DarkRelay.CRIT_SPELL if int(state.get("credits", 0)) >= now.price else DarkRelay.TEXT_2}.get(now.kind, DarkRelay.TEXT_3))


func show_picked(on: bool) -> void:
	_on = on
	_draw_frame()


func _set_hover(on: bool) -> void:
	_hover = on
	_draw_frame()


func _draw_frame() -> void:
	var style := DarkRelay.inset_style()
	style.border_color = DarkRelay.UI_LINE if _on else Color(DarkRelay.UI_LINE, 0.6) if _hover or has_focus() else DarkRelay.HULL_EDGE
	style.set_border_width_all(2 if _on else 1)
	style.set_content_margin_all(2)
	add_theme_stylebox_override("panel", style)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT or event.is_action_pressed("ui_accept"):
		accept_event()
		picked.emit()
