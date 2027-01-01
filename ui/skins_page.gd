class_name SkinsPage
extends AccountPage
## The Collection's Skins tab: every skin in the game as a card with its art,
## which ones are the player's and how to get the rest. Picking one opens its
## Voyager wearing it (`look_picked`).

signal look_picked(voyager: ChampionData, skin: String)

const FILTERS := ["All", "Owned", "Unowned", "Season"]
const CARD_MIN := 208.0

var _cards: Array[SkinCard] = []
var _filter := 0
var _filter_buttons: Array[Button] = []
var _count: Label
var _hint: Label
var _scroll: ScrollContainer
var _grid: GridContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := _panel()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DarkRelay.SP_3)
	panel.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", DarkRelay.SP_2)
	col.add_child(head)
	_count = DarkRelay.label("", DarkRelay.FS_SUB, DarkRelay.SIGNAL)
	head.add_child(_count)
	_hint = DarkRelay.label("", DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(_hint)
	var group := ButtonGroup.new()
	for i in FILTERS.size():
		var b := _button(FILTERS[i], set_filter.bind(i))
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = i == 0
		head.add_child(b)
		_filter_buttons.append(b)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_scroll)
	_grid = GridContainer.new()
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", DarkRelay.SP_3)
	_grid.add_theme_constant_override("v_separation", DarkRelay.SP_3)
	_scroll.add_child(_grid)
	for d: ChampionData in ChampionSelect.find_champions():
		for id in VoyagerSkins.of(AccountProgress.voyager_id(d)):
			var card := SkinCard.make(d, id, CARD_MIN, true)
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card.picked.connect(func() -> void: look_picked.emit(d, id))
			_grid.add_child(card)
			_cards.append(card)
	_scroll.resized.connect(_fit)
	_fit()
	_show_state()


func _fit() -> void:
	_grid.columns = maxi(2, int((_scroll.size.x - 12.0 + DarkRelay.SP_3) / (CARD_MIN + DarkRelay.SP_3)))


## Holds the art of the cards on screen only, one more each frame: all of it at
## once would be a long wait and a lot of video memory.
func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	var window := _scroll.get_global_rect().grow(120.0)
	var loaded := false
	for card in _cards:
		if card.visible and window.intersects(card.get_global_rect()):
			if not card.has_art() and not loaded:
				card.show_art(load(AbilityIcons.SPLASH_DIR + "skins/" + card.skin + ".jpg"))
				loaded = true
		elif card.has_art():
			card.show_art(null)


func set_filter(index: int) -> void:
	_filter = index
	for i in _filter_buttons.size():
		_filter_buttons[i].set_pressed_no_signal(i == index)
	_scroll.scroll_vertical = 0
	_show_state()


func _show_state() -> void:
	var state := AccountProgress.current()
	var known = state.get("skins")
	var signed_in := known is Dictionary
	var yours := 0
	var total := 0
	for card in _cards:
		card.show_state(state)
		var now := SkinCard.status(state, card.voyager, card.skin)
		var mine: bool = now.kind in ["worn", "owned"]
		# The service may not offer a skin this build already has.
		var offered: bool = card.skin in AccountProgress.skins_of(state, AccountProgress.voyager_id(card.voyager))
		total += int(offered)
		yours += int(offered and mine)
		var season: bool = signed_in and card.skin in known.get("season_only", [])
		card.visible = offered and [true, mine, not mine, season][_filter]
	for b in _filter_buttons:
		b.visible = signed_in
	_count.text = "%d Of %d Skins Owned" % [yours, total] if signed_in else "%d Skins" % total
	_hint.text = "Pick one to see it on the model." if signed_in else _missing("Pick one to see it on the model. Sign in with Discord in the launcher to earn and wear them.")
