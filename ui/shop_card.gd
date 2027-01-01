class_name ShopCard
extends PanelContainer
## One cosmetic in the Shop's grid: its picture, name, whose it is and its
## price, or how else to get it. The words of a title are its picture.

signal picked

## A skin card's height for its width.
const SHAPE := 0.6

var offer: ShopOffer
## A skin's picture, and the frame of every card.
var _art := CosmeticArt.new()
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
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	add_child(_art)
	_frame.custom_minimum_size.y = roundf(width * SHAPE)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.clip_contents = true
	var skin := offer.kind == "skin"
	_art.fade = 0.55 if skin else 0.0
	var inside := MarginContainer.new()
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		inside.add_theme_constant_override("margin_" + side, 0 if skin else 6)
	add_child(inside)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 0)
	inside.add_child(col)
	_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_frame)
	if not skin:
		var picture := art_of(offer)
		_frame.add_child(picture)
		picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if offer.tier() > 0:
		var tag := tier_tag(offer.tier())
		_frame.add_child(tag)
		tag.position = Vector2(DarkRelay.SP_3, DarkRelay.SP_3)
	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_theme_constant_override("margin_left", DarkRelay.SP_3 if skin else DarkRelay.SP_1)
	pad.add_theme_constant_override("margin_right", DarkRelay.SP_4 if skin else DarkRelay.SP_2)
	pad.add_theme_constant_override("margin_top", DarkRelay.SP_1)
	pad.add_theme_constant_override("margin_bottom", DarkRelay.SP_3 if skin else DarkRelay.SP_1)
	if skin:
		# On the art, over its dark bottom.
		_frame.add_child(pad)
		pad.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		pad.grow_vertical = Control.GROW_DIRECTION_BEGIN
	else:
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
	resized.connect(func() -> void: _frame.custom_minimum_size.y = roundf(size.x * (SHAPE if skin else 0.5625)))
	_draw_frame()


## A picture of a style that fills the space it gets. A skin's card has its
## art from show_art(), so whoever shows it loads only what is on screen.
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
	_art.frame = &"card_on" if _on else &"card_hover" if _hover or has_focus() else &"card"


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT or event.is_action_pressed("ui_accept"):
		accept_event()
		picked.emit()
