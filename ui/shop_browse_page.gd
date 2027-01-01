class_name ShopBrowsePage
extends AccountPage
## A Shop tab with everything of some kinds in a grid, filters above it and
## the picked one big on the right (ShopPreview), where it is bought and worn.

const CARD_MIN := 176.0
## Seconds between looks whether PayPal has the money, and how long to look.
const PAY_LOOK := 4.0
const PAY_WAIT := 20 * 60.0

var _offers: Array[ShopOffer]
var _cards: Array[ShopCard] = []
## Chip texts, and what each lets through: (offer, status) -> bool.
var _chips := []
var _chip := 0
var _chip_buttons: Array[Button] = []
var _search: LineEdit
var _count: Label
var _empty: Label
var _scroll: ScrollContainer
var _grid: GridContainer
var _preview: ShopPreview
var _prompt: ShopBuyPrompt
var _picked: ShopCard
## The purchase this page is waiting for, "" for none.
var _paying := ""


static func skins() -> ShopBrowsePage:
	var p := ShopBrowsePage.new()
	p._offers = ShopOffer.all_skins()
	p._chips = [
		["All", func(_o: ShopOffer, _now: Dictionary) -> bool: return true],
		["For Sale", func(_o: ShopOffer, now: Dictionary) -> bool: return now.kind in ["buy", "cash"]],
		["Owned", func(_o: ShopOffer, now: Dictionary) -> bool: return now.kind in ["owned", "worn"]],
		["Season", func(_o: ShopOffer, now: Dictionary) -> bool: return now.kind == "season"]]
	for t in range(1, ShopOffer.TIER_NAMES.size()):
		if p._offers.any(func(o: ShopOffer) -> bool: return o.tier() == t):
			p._chips.append([ShopOffer.TIER_NAMES[t], func(o: ShopOffer, _now: Dictionary) -> bool: return o.tier() == t])
	return p


static func styles() -> ShopBrowsePage:
	var p := ShopBrowsePage.new()
	p._offers = ShopOffer.all_styles()
	p._chips = [["All", func(_o: ShopOffer, _now: Dictionary) -> bool: return true]]
	for kind: String in ShopOffer.STYLE_KINDS:
		p._chips.append([StylesPage.HEADS[kind], func(o: ShopOffer, _now: Dictionary) -> bool: return o.kind == kind])
	return p


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DarkRelay.SP_4)
	add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_stretch_ratio = 1.85
	col.add_theme_constant_override("separation", DarkRelay.SP_3)
	row.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", DarkRelay.SP_2)
	col.add_child(head)
	_search = LineEdit.new()
	_search.name = "ShopSearch"
	_search.placeholder_text = "Search"
	_search.clear_button_enabled = true
	_search.custom_minimum_size = Vector2(120, DarkRelay.H_MD)
	_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search.text_changed.connect(func(_text: String) -> void: _refilter())
	head.add_child(_search)
	var group := ButtonGroup.new()
	for i in _chips.size():
		var b := _button(_chips[i][0], set_chip.bind(i))
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = i == 0
		head.add_child(b)
		_chip_buttons.append(b)
	_status = _wrapped(DarkRelay.FS_SMALL, DarkRelay.WARN)
	_status.hide()
	col.add_child(_status)
	_count = DarkRelay.label("", DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	col.add_child(_count)
	_empty = _wrapped(DarkRelay.FS_BODY, DarkRelay.TEXT_2)
	_empty.text = "Nothing here matches."
	_empty.hide()
	col.add_child(_empty)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.follow_focus = true
	col.add_child(_scroll)
	_grid = GridContainer.new()
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", DarkRelay.SP_3)
	_grid.add_theme_constant_override("v_separation", DarkRelay.SP_3)
	_scroll.add_child(_grid)
	for o in _offers:
		var card := ShopCard.make(o, CARD_MIN)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.picked.connect(_pick.bind(card))
		_grid.add_child(card)
		_cards.append(card)
	_preview = ShopPreview.new()
	_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preview.buy_pressed.connect(ask_to_buy)
	_preview.wear_pressed.connect(func() -> void: _wear(_preview.offer))
	_preview.return_pressed.connect(func() -> void: _prompt.ask_return(_preview.offer, AccountProgress.return_credits(AccountProgress.current(), _preview.offer.id)))
	row.add_child(_preview)
	_prompt = ShopBuyPrompt.new()
	_prompt.confirmed.connect(_buy)
	_prompt.wear_pressed.connect(func() -> void:
		_prompt.hide()
		_wear(_prompt.offer))
	add_child(_prompt)
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scroll.resized.connect(_fit)
	_fit()
	_show_state()
	_pick(_cards[0])


func _fit() -> void:
	_grid.columns = maxi(2, int((_scroll.size.x - 12.0 + DarkRelay.SP_3) / (CARD_MIN + DarkRelay.SP_3)))


## Holds the art of the skins on screen only, one more each frame, like the
## Collection's Skins tab.
func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	var window := _scroll.get_global_rect().grow(120.0)
	var loaded := false
	for card in _cards:
		if card.offer.kind != "skin":
			continue
		if card.visible and window.intersects(card.get_global_rect()):
			if not card.has_art() and not loaded:
				card.show_art(load(SkinStage.card_path(card.offer.id)))
				loaded = true
		elif card.has_art():
			card.show_art(null)


func set_chip(index: int) -> void:
	_chip = index
	for i in _chip_buttons.size():
		_chip_buttons[i].set_pressed_no_signal(i == index)
	_refilter()


func _refilter() -> void:
	_scroll.scroll_vertical = 0
	_show_state()


## Picks the offer with this id and scrolls to it. A skin's banner, title and
## ward share its id, so a style needs its kind.
func open_offer(id: String, kind := "") -> void:
	_search.text = ""
	set_chip(0)
	for card in _cards:
		if card.offer.id == id and kind in ["", card.offer.kind]:
			_pick(card)
			await get_tree().process_frame
			await get_tree().process_frame
			if is_inside_tree():
				_scroll.ensure_control_visible(card)
			return


func _pick(card: ShopCard) -> void:
	if _picked != null:
		_picked.show_picked(false)
	_picked = card
	card.show_picked(true)
	_say("")
	_preview.show_offer(card.offer)
	_show_preview()


func _show_preview() -> void:
	_preview.show_state(AccountProgress.current(), _busy, _missing("Sign in with Discord in the launcher to earn and wear this."))


func _show_state() -> void:
	var state := AccountProgress.current()
	var wanted := _search.text.strip_edges().to_lower()
	var shown := 0
	var owned := 0
	var total := 0
	for card in _cards:
		card.show_state(state)
		var now := card.offer.status(state)
		var offered := card.offer.offered(state)
		total += int(offered)
		owned += int(offered and now.kind in ["owned", "worn"])
		card.visible = offered and _chips[_chip][1].call(card.offer, now) \
			and (wanted == "" or wanted in ("%s %s" % [card.offer.title(), card.offer.owner_text()]).to_lower())
		shown += int(card.visible)
	_count.text = "%d Shown  ·  %d Of %d Owned" % [shown, owned, total] if not state.is_empty() else "%d Shown" % shown
	_empty.visible = shown == 0
	_show_preview()


## The window that asks before the picked one is bought.
func ask_to_buy() -> void:
	var state := AccountProgress.current()
	var now := _preview.offer.status(state)
	if now.kind == "buy" and int(state.credits) >= now.price:
		_prompt.ask(_preview.offer, now.price, int(state.credits))
	elif now.kind == "cash":
		_prompt.ask_cash(_preview.offer, now.text, int(state.store.get("credits_per_dollar", 0)) * AccountProgress.cents(state, _preview.offer.tier()) / 100, int(state.store.get("return_days", 0)), AccountProgress.test_store(state))


func _buy() -> void:
	var o := _prompt.offer
	if _prompt.cash:
		await _pay(o)
		return
	if _prompt.returning:
		await _give_back(o)
		return
	_prompt.show_busy(true, "")
	var ok := await _run(AccountProgress.buy_skin.bind(self, o.id))
	if not is_inside_tree():
		return
	# The answer can get lost after the Credits were spent: ask what is theirs.
	var why := _status.text
	if not ok and await AccountProgress.refresh(self) and is_inside_tree():
		ok = o.status(AccountProgress.current()).kind in ["owned", "worn"]
		_show_state()
		changed.emit()
	if not is_inside_tree():
		return
	_say("")
	if ok:
		Audio.play_ui("ui_confirm")
		_show_bought(o)
	else:
		_prompt.show_busy(false, why)


## A new skin makes its entrance, where it can be put on right away.
func _show_bought(o: ShopOffer) -> void:
	if o.kind == "skin" and not skin_opened.get_connections().is_empty():
		_prompt.hide()
		skin_opened.emit(o.id)
	else:
		_prompt.show_bought()


## Returns a paid skin for Credits.
func _give_back(o: ShopOffer) -> void:
	_prompt.show_busy(true, "")
	var ok := await _run(AccountProgress.return_skin.bind(self, o.id))
	if not is_inside_tree():
		return
	# The answer can get lost after the skin went back.
	var why := _status.text
	if not ok and await AccountProgress.refresh(self) and is_inside_tree():
		ok = o.status(AccountProgress.current()).kind not in ["owned", "worn"]
		_show_state()
		changed.emit()
	if not is_inside_tree():
		return
	_say("")
	if ok:
		Audio.play_ui("ui_confirm")
		_prompt.hide()
	else:
		_prompt.show_busy(false, why)


## Opens PayPal's page in the browser, then looks until the skin is there.
func _pay(o: ShopOffer) -> void:
	_prompt.show_busy(true, "")
	var order := await AccountProgress.start_purchase(self, o.id)
	if not is_inside_tree():
		return
	if order.why != "":
		# The skin may be theirs already, bought from another computer.
		await AccountProgress.refresh(self)
		if is_inside_tree():
			_prompt.show_busy(false, order.why)
			_show_state()
		return
	_prompt.show_waiting(order.url)
	# Reopening PayPal can return the same order. Its poll is still running.
	if _paying == order.id:
		return
	_paying = order.id
	var ends := Time.get_ticks_msec() + int(PAY_WAIT * 1000)
	while _paying == order.id and Time.get_ticks_msec() < ends:
		await get_tree().create_timer(PAY_LOOK, true, false, true).timeout
		if not is_inside_tree():
			return
		var now := await AccountProgress.purchase_state(self, order.id)
		if not is_inside_tree() or _paying != order.id:
			return
		if await _pay_news(o, now):
			_paying = ""
			return
		if not is_inside_tree():
			return
	if _paying == order.id:
		_paying = ""
		_tell_payer(o, "If you paid, the skin unlocks by itself as soon as PayPal confirms it.")


## Shows what became of a payment. True once it is over.
func _pay_news(o: ShopOffer, now: String) -> bool:
	match now:
		"declined":
			_tell_payer(o, "The payment didn't go through. You weren't charged and can try again on PayPal's page.")
			return false
		"pending":
			_tell_payer(o, "PayPal is still checking your payment. The skin unlocks by itself once it is through.")
			return false
		"open", "":
			return false
	await AccountProgress.refresh(self)
	if not is_inside_tree():
		return true
	_show_state()
	changed.emit()
	if _prompt.waiting_for(o):
		if o.status(AccountProgress.current()).kind in ["owned", "worn"]:
			Audio.play_ui("ui_confirm")
			_show_bought(o)
		else:
			_prompt.hide()
	return true


func _tell_payer(o: ShopOffer, text: String) -> void:
	if _prompt.waiting_for(o):
		_prompt.show_busy(false, text)


func _wear(o: ShopOffer) -> void:
	if o.kind == "skin":
		await _run(AccountProgress.wear_skin.bind(self, AccountProgress.voyager_id(o.voyager), o.id))
	else:
		await _run(AccountProgress.wear_style.bind(self, o.kind, o.id))
