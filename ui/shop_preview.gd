class_name ShopPreview
extends PanelContainer
## The Shop's right side: the picked cosmetic, big. A skin on its model in
## its own place (SkinStage) with a switch to the default look, a ward from its real model, a map
## in that light, a banner or title on the player's name plate. Below it what
## it costs or how to get it, and one button.

signal buy_pressed
signal wear_pressed
signal return_pressed

## A panel lower than this gives its words less room, so the picture stays big.
const TIGHT := 660.0

var offer: ShopOffer
var _stage := Control.new()
var _model: SkinStage
var _compare: CheckBox
var _tag_row := HBoxContainer.new()
var _title: Label
var _owner: Label
var _owner_row: HBoxContainer
var _line: Label
var _extras: Label
var _hint: Label
var _action: Button
## Only on a paid skin that can still go back for Credits.
var _return: Button


func _init() -> void:
	var style := DarkRelay.window_style()
	style.set_content_margin_all(DarkRelay.SP_4)
	add_theme_stylebox_override("panel", style)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DarkRelay.SP_2)
	add_child(col)
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.clip_contents = true
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_stage)
	_compare = CheckBox.new()
	_compare.name = "Compare"
	_compare.text = "Show Default Look"
	_compare.focus_mode = Control.FOCUS_NONE
	_compare.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_compare.toggled.connect(func(_on: bool) -> void: _dress())
	col.add_child(_compare)
	_title = DarkRelay.title_label("", DarkRelay.FS_DISPLAY)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_title)
	_owner = DarkRelay.label("", DarkRelay.FS_SUB)
	_owner_row = HBoxContainer.new()
	_owner_row.add_theme_constant_override("separation", DarkRelay.SP_2)
	_owner_row.add_child(_owner)
	_owner_row.add_child(_tag_row)
	col.add_child(_owner_row)
	_line = _wrapped(col, DarkRelay.FS_BODY, DarkRelay.TEXT_2)
	_extras = _wrapped(col, DarkRelay.FS_BODY, DarkRelay.SIGNAL)
	col.add_child(HSeparator.new())
	_hint = _wrapped(col, DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	_action = Button.new()
	_action.name = "ShopAction"
	_action.custom_minimum_size.y = AccountSideScreen.SIDE_BUTTON_H
	_action.add_theme_font_size_override("font_size", DarkRelay.FS_SUB)
	DarkRelay.make_primary(_action)
	_action.pressed.connect(_on_action)
	col.add_child(_action)
	_return = Button.new()
	_return.name = "ShopReturn"
	_return.custom_minimum_size.y = DarkRelay.H_MD
	_return.pressed.connect(func() -> void: return_pressed.emit())
	_return.hide()
	col.add_child(_return)
	resized.connect(_fit_words)


func _wrapped(col: Node, font_size: int, color: Color) -> Label:
	var l := DarkRelay.label("", font_size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(l)
	return l


## Puts `o` on the stage.
func show_offer(o: ShopOffer) -> void:
	if o == offer:
		return
	offer = o
	for c in _stage.get_children():
		if c != _model:
			c.queue_free()
	var is_skin := o.kind == "skin"
	_compare.visible = is_skin
	_compare.set_pressed_no_signal(false)
	if is_skin and _model == null:
		_model = SkinStage.new()
		_model.stand = 0.5
		_stage.add_child(_model)
		_model.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if _model != null:
		_model.visible = is_skin
	if is_skin:
		_dress()
	else:
		var picture: Control = GearView.make(o.id) if o.kind == "ward" else ShopCard.art_of(o) if o.kind == "map" else _name_plate(o)
		_stage.add_child(picture)
		if o.kind == "ward":
			picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		else:
			# Wide pictures keep their shape, in the middle of the stage.
			var frame := AspectRatioContainer.new()
			frame.ratio = 16.0 / 9.0 if o.kind == "map" else 3.2
			frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_stage.add_child(frame)
			frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			picture.reparent(frame, false)
	for c in _tag_row.get_children():
		c.queue_free()
	_tag_row.visible = o.tier() > 0
	if o.tier() > 0:
		_tag_row.add_child(ShopCard.tier_tag(o.tier()))
	_title.text = o.title()
	_owner.text = o.owner_text()
	_owner.add_theme_color_override("font_color", o.owner_color())
	_line.text = o.line()
	_fit_words()


## Smaller words in a low panel: the name on one line, and a smaller list
## of what the skin adds.
func _fit_words() -> void:
	if offer == null:
		return
	var tight := size.y < TIGHT
	_title.add_theme_font_size_override("font_size", DarkRelay.FS_TITLE if tight else DarkRelay.FS_DISPLAY)
	var extras: Array = ShopOffer.TIER_ADDS[offer.tier()]
	_extras.visible = not extras.is_empty()
	_extras.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL if tight else DarkRelay.FS_BODY)
	_extras.text = "\n".join(extras.map(func(text: String) -> String: return "+ " + text))


func _dress() -> void:
	if offer != null and offer.kind == "skin":
		_model.show_skin(offer.voyager, "" if _compare.button_pressed else offer.id)


## The player's name over a banner with a title under it: the picked one, and
## the other as they wear it now.
func _name_plate(o: ShopOffer) -> Control:
	var plate := Control.new()
	plate.clip_contents = true
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := ColorRect.new()
	back.color = DarkRelay.HULL
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var art := ProfileScreen._banner_art(0)
	art.texture = Cosmetics.banner(o.id if o.kind == "banner" else AccountProgress.worn_style("banner"))
	plate.add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 0)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(words)
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var who := AccountSession.display_name() if AccountSession.signed_in() else PlayerProfile.player_name()
	var worn := Cosmetics.item_name("title", o.id if o.kind == "title" else AccountProgress.worn_style("title"))
	for l: Label in [DarkRelay.title_label(who, DarkRelay.FS_DISPLAY), DarkRelay.label(worn, DarkRelay.FS_BODY, DarkRelay.GOLD)]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_outline_color", DarkRelay.VOID)
		l.add_theme_constant_override("outline_size", 8)
		l.visible = l.text != ""
		words.add_child(l)
	return plate


## Writes what the player can do with it. `missing` is what to say while the
## account isn't there.
func show_state(state: Dictionary, busy: bool, missing: String) -> void:
	if offer == null:
		return
	var now := offer.status(state)
	_action.show()
	_action.disabled = busy
	_hint.text = ""
	var back := AccountProgress.return_credits(state, offer.id) if offer.kind == "skin" else 0
	_return.visible = back > 0
	_return.disabled = busy
	_return.text = "Return For %d Credits" % back
	match now.kind:
		"none":
			_action.hide()
			_hint.text = missing
		"worn":
			_action.text = "Wearing"
			_action.disabled = true
		"owned":
			_action.text = "Wear"
			_hint.text = "This is yours."
			if back > 0:
				_hint.text += " You can return it until you wear it in an online match, or until %s." % _day(state.skins.returns[offer.id].until)
		"season":
			_action.text = now.text
			_action.disabled = true
			_hint.text = "A reward of the season. Finish missions and matches to reach it."
		"later":
			_action.text = "Coming Later"
			_action.disabled = true
			_hint.text = "This skin isn't out yet."
		"cash":
			_action.text = "Buy For " + now.text
			_hint.text = "You pay on PayPal, in your browser."
			if AccountProgress.test_store(state):
				_hint.text += " This is a test shop: no real money moves."
		"with_skin":
			_action.text = "Comes With A Skin"
			_action.disabled = true
			var whose := load("res://data/%s.tres" % VoyagerSkins.catalog()[offer.id].voyager) as ChampionData
			_hint.text = "Comes with %s's skin \"%s\"." % [whose.display_name, VoyagerSkins.skin_name(offer.id)]
		"locked":
			_action.text = now.text
			_action.disabled = true
		"buy":
			var short: int = now.price - int(state.credits)
			_action.text = "Buy For %d Credits" % now.price if short <= 0 else "Need %d More Credits" % short
			_action.disabled = busy or short > 0
			_hint.text = "Or get it for free at Mastery %d with %s." % [state.mastery.skin_rank, offer.voyager.display_name]
	_hint.visible = _hint.text != ""


## "January 12", in the player's own time.
static func _day(unix: float) -> String:
	const MONTHS := ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
	var d := Time.get_datetime_dict_from_unix_time(int(unix) + int(Time.get_time_zone_from_system().bias) * 60)
	return "%s %d" % [MONTHS[d.month - 1], d.day]


func _on_action() -> void:
	if offer.status(AccountProgress.current()).kind in ["buy", "cash"]:
		buy_pressed.emit()
	else:
		wear_pressed.emit()
