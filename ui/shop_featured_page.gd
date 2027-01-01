class_name ShopFeaturedPage
extends AccountPage
## The Shop's front page: this week's picks (ShopOffer.featured) along the
## bottom, and the one picked standing in its own place over the whole window
## (the screen's SkinStage) with what it is and what it costs on the left.

## Shows it in the Skins tab, and asks about buying it when `buy`.
signal offer_picked(offer: ShopOffer, buy: bool)

## Where the Voyager stands across the window.
const STAND := 0.72

## The stage behind the page. ShopScreen hands it over.
var stage: SkinStage
var _words := VBoxContainer.new()
var _tag := HBoxContainer.new()
var _title: Label
var _owner: Label
var _line: Label
var _adds: Label
var _act: Button
var _row := HBoxContainer.new()
var _ends: Label
var _cards: Array[ShopCard] = []
var _picks: Array[ShopOffer] = []
var _picked := 0
var _key := ""
## The week on screen, so the picks change while the Shop is open.
var _week := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DarkRelay.SP_2)
	add_child(col)
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_words(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", DarkRelay.SP_3)
	col.add_child(head)
	head.add_child(DarkRelay.title_label("This Week's Picks", DarkRelay.FS_TITLE))
	_ends = DarkRelay.label("", DarkRelay.FS_BODY, DarkRelay.SIGNAL)
	_ends.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_ends)
	_row.add_theme_constant_override("separation", DarkRelay.SP_3)
	col.add_child(_row)
	var how := _wrapped(DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	how.text = "Credits come from playing: Voyager mastery, the season, and Voyager Keys you have no use for. Cosmetics only change looks, never power."
	col.add_child(how)
	resized.connect(_fit)
	visibility_changed.connect(_show_stage)
	_fit()
	_show_state()
	_show_stage()


## The picked skin's words, in the middle of the space over the shelf.
func _build_words(col: Node) -> void:
	_words.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_words.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_words.alignment = BoxContainer.ALIGNMENT_CENTER
	_words.add_theme_constant_override("separation", DarkRelay.SP_2)
	col.add_child(_words)
	_words.add_child(_tag)
	_title = DarkRelay.title_label("", DarkRelay.FS_HERO)
	_title.add_theme_font_override("font", DarkRelay.display_font(true))
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.add_theme_constant_override("line_spacing", -4)
	_words.add_child(_title)
	_owner = DarkRelay.label("", DarkRelay.FS_TITLE)
	_words.add_child(_owner)
	_line = _wrapped(DarkRelay.FS_SUB, DarkRelay.SIGNAL)
	_words.add_child(_line)
	_adds = _wrapped(DarkRelay.FS_BODY, DarkRelay.SIGNAL)
	_words.add_child(_adds)
	_status = _wrapped(DarkRelay.FS_BODY, DarkRelay.WARN)
	_status.hide()
	_words.add_child(_status)
	var gap := Control.new()
	gap.custom_minimum_size.y = DarkRelay.SP_2
	_words.add_child(gap)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DarkRelay.SP_3)
	_words.add_child(row)
	_act = _big_button("", _on_act)
	_act.name = "HeroAction"
	DarkRelay.make_primary(_act)
	row.add_child(_act)
	var see := _big_button("See It In 3D", func() -> void: offer_picked.emit(_picks[_picked], false))
	see.name = "SeeHero"
	see.tooltip_text = "Compare it with the default look, among every other skin"
	row.add_child(see)


func _big_button(text: String, action: Callable) -> Button:
	var b := _button(text, action)
	b.custom_minimum_size = Vector2(225, DarkRelay.H_LG)
	b.add_theme_font_size_override("font_size", DarkRelay.FS_SUB)
	return b


## Bigger words on a bigger window.
func _fit() -> void:
	_title.add_theme_font_size_override("font_size", 64 if size.y >= 800.0 else 52 if size.y >= 640.0 else 40)
	_words.custom_minimum_size.x = clampf(size.x * 0.4, 400.0, 560.0)


func _process(_delta: float) -> void:
	if is_visible_in_tree() and ShopOffer.week(Time.get_unix_time_from_system()) != _week:
		_show_state()


func _show_state() -> void:
	var state := AccountProgress.current()
	var now := Time.get_unix_time_from_system()
	_week = ShopOffer.week(now)
	_picks = ShopOffer.featured(_week, state)
	var key := str(_picks.map(func(o: ShopOffer) -> String: return o.id))
	if key != _key:
		_key = key
		_build_picks()
	var days := ceili((ShopOffer.week_ends(now) - now) / 86400.0)
	_ends.text = "New Ones In %d Days" % days if days > 1 else "New Ones Within A Day"
	for card in _cards:
		card.show_state(state)
	_words.visible = not _picks.is_empty()
	if not _picks.is_empty():
		_show_action(_picks[_picked].status(state))


func _build_picks() -> void:
	_free_children(_row)
	_cards.clear()
	for i in _picks.size():
		var o := _picks[i]
		var card := ShopCard.make(o, 120.0)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.show_art(load(SkinStage.card_path(o.id)))
		card.picked.connect(pick.bind(i))
		_row.add_child(card)
		_cards.append(card)
	_picked = 0
	if not _picks.is_empty():
		pick(0)


## Puts pick `i` on the stage.
func pick(i: int) -> void:
	_picked = i
	_say("")
	for c in _cards.size():
		_cards[c].show_picked(c == i)
	var o := _picks[i]
	_free_children(_tag)
	_tag.visible = o.tier() > 0
	if o.tier() > 0:
		_tag.add_child(ShopCard.tier_tag(o.tier()))
	_title.text = o.title()
	_owner.text = o.owner_text()
	_owner.add_theme_color_override("font_color", o.owner_color())
	_line.text = o.line()
	var adds: Array = ShopOffer.TIER_ADDS[o.tier()]
	_adds.visible = not adds.is_empty()
	_adds.text = "\n".join(adds.map(func(text: String) -> String: return "+ " + text))
	_show_action(o.status(AccountProgress.current()))
	_show_stage()


## The button says what it costs or how else to get it.
func _show_action(now: Dictionary) -> void:
	_act.visible = now.kind != "none"
	_act.disabled = _busy or now.kind not in ["buy", "cash", "owned"]
	match now.kind:
		"buy":
			_act.text = "Buy For %d Credits" % now.price
		"cash":
			_act.text = "Buy For " + now.text
		"owned":
			_act.text = "Wear It"
		_:
			_act.text = now.text


func _on_act() -> void:
	var o := _picks[_picked]
	if o.status(AccountProgress.current()).kind == "owned":
		_run(AccountProgress.wear_skin.bind(self, AccountProgress.voyager_id(o.voyager), o.id))
	else:
		offer_picked.emit(o, true)


## The stage is shared: it is this page's only while the page is open.
func _show_stage() -> void:
	if stage == null or not is_visible_in_tree():
		if stage != null and not visible:
			stage.hide()
		return
	stage.visible = not _picks.is_empty()
	stage.stand = STAND
	if not _picks.is_empty():
		stage.show_skin(_picks[_picked].voyager, _picks[_picked].id)
