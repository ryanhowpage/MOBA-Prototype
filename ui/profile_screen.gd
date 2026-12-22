class_name ProfileScreen
extends Control
## The player's profile, opened from the main menu: account level, Voyager
## Keys and badges on the left, and every Voyager with whether it is theirs,
## free this week or still locked on the right. A Key opens a locked one from
## here. DEV also has a switch to play as a new player would. Shows what the
## account service answers (AccountProgress); nothing is decided here.

signal closed

const CARD = preload("res://ui/voyager_select_card.gd")
const CARD_SIZE := Vector2(136, 0)
const CARD_PORTRAIT := 44
const FILTERS := ["All", "Playable", "Locked"]
const TAGS := {"rotation": "Free Now", "new": "New · Free", "locked": "Locked"}
const PART_NAMES := {"time": "Match time", "win": "Win", "first_win": "First win of the day", "bots_only": "Bots-only match", "missions": "Missions"}
const PAGES := ["Voyagers", "Missions", "Season", "Style"]
## Season tiers on one page.
const TIERS_SHOWN := 10

var _champions: Array = []
var _cards: Array = []
var _filter := 0
var _selected := -1
## True after the first press on the Key button: the next one spends it.
var _asked := false
var _busy := false

var _margin: MarginContainer
var _badge := BadgeIcon.make("", 96)
var _badge_line: Label
var _name: Label
var _level: Label
var _level_row: HBoxContainer
var _wallet: HBoxContainer
var _bar := XpBar.new()
var _bar_text: Label
var _keys: Label
var _credits: Label
var _last: Label
var _badges: HFlowContainer
var _dev_box: VBoxContainer
var _as_new: CheckButton
var _count: Label
var _pages: Array[Control] = []
var _missions: HBoxContainer
var _mastery: Label
var _season: VBoxContainer
## Which ten tiers show, or -1 until the player's own are known.
var _tier_page := -1
## Which season chapter shows, or -1 until the newest open one is known.
var _chapter := -1
## What the season and style pages were built from, so a click elsewhere
## doesn't build their pictures again.
var _season_key := ""
var _styles_key := ""
var _styles: VBoxContainer
var _banner: TextureRect
var _title_line: Label
var _page_tabs: Array[Button] = []
## The look on the turning model, which can be one the player doesn't have.
var _skin := ""
var _asked_skin := false
var _side: VBoxContainer
var _preview: ChampionPreview
var _skin_name: Label
var _skin_line: Label
var _looks: HFlowContainer
var _skin_action: Button
var _skin_hint: Label
var _grid: HFlowContainer
var _filter_buttons: Array[Button] = []
var _pick_text: Label
var _open: Button
var _status: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_champions = ChampionSelect.find_champions()
	_champions.sort_custom(func(a: ChampionData, b: ChampionData) -> bool: return a.display_name.naturalnocasecmp_to(b.display_name) < 0)
	_build()
	resized.connect(_fit)
	_fit()
	_show_state()
	_load.call_deferred()


func _load() -> void:
	if not AccountSession.signed_in():
		_status.text = "Sign in with Discord in the launcher to earn levels and Voyager Keys."
		_show_state()
		return
	if AccountProgress.current().is_empty():
		_status.text = "Loading your profile…"
		_show_state()
	var ok := await AccountProgress.refresh(self)
	if not is_inside_tree():
		return
	_status.text = "" if ok else "The account service didn't answer. Try again in a moment."
	_show_state()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("main_menu") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	closed.emit()
	queue_free()


# ------------------------------------------------------------- layout

func _build() -> void:
	var bg := ColorRect.new()
	bg.color = DarkRelay.VOID
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_margin = MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		_margin.add_theme_constant_override("margin_" + side, DarkRelay.SP_4)
	add_child(_margin)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", DarkRelay.SP_4)
	_margin.add_child(body)
	body.add_child(_build_account())
	body.add_child(_build_pages())


## Never below the 1280x720 layout: smaller windows shrink it.
func _fit() -> void:
	var fit := clampf(minf(size.x / 1280.0, size.y / 720.0), 0.01, 1.0)
	_margin.scale = Vector2.ONE * fit
	_margin.size = size / fit


func _panel() -> PanelContainer:
	var p := PanelContainer.new()
	var style := DarkRelay.panel_style(Color(DarkRelay.UI_LINE, 0.35), 1, DarkRelay.R_PANEL)
	style.set_content_margin_all(DarkRelay.SP_4)
	p.add_theme_stylebox_override("panel", style)
	return p


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = DarkRelay.H_MD
	b.add_theme_font_size_override("font_size", DarkRelay.FS_BODY)
	b.pressed.connect(action)
	return b


func _wrapped(font_size: int, color: Color) -> Label:
	var l := DarkRelay.label("", font_size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _build_account() -> Control:
	var panel := _panel()
	panel.custom_minimum_size.x = 348
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DarkRelay.SP_2)
	panel.add_child(col)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", DarkRelay.SP_3)
	col.add_child(header)
	var back := _button("Back", close)
	back.tooltip_text = "Back to the main menu (Esc)."
	header.add_child(back)
	header.add_child(DarkRelay.title_label("Profile", DarkRelay.FS_TITLE + 4))

	# The badge stands on the banner.
	var crest := PanelContainer.new()
	crest.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_banner = _banner_art(100)
	crest.add_child(_banner)
	_badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	crest.add_child(_badge)
	col.add_child(crest)
	_badge_line = DarkRelay.label("", DarkRelay.FS_BODY)
	_badge_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_badge_line)
	_name = DarkRelay.title_label("", DarkRelay.FS_DISPLAY)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(_name)
	_title_line = DarkRelay.label("", DarkRelay.FS_BODY, DarkRelay.GOLD)
	_title_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_title_line)
	_level_row = HBoxContainer.new()
	col.add_child(_level_row)
	_level = DarkRelay.label("", DarkRelay.FS_SUB, DarkRelay.UI_LINE)
	_level.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_level_row.add_child(_level)
	_bar_text = DarkRelay.label("", DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	_level_row.add_child(_bar_text)
	col.add_child(_bar)

	_wallet = HBoxContainer.new()
	_wallet.add_theme_constant_override("separation", DarkRelay.SP_2)
	col.add_child(_wallet)
	_keys = _purse(_wallet, "Voyager Keys", "Every account level gives one Voyager Key. A Key opens one Voyager for good.", DarkRelay.GOLD)
	_credits = _purse(_wallet, "Credits", "Credits open skins. You earn them by playing, and they never buy power in a match.", DarkRelay.CRIT_SPELL)
	_last = _wrapped(DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	col.add_child(_last)

	col.add_child(DarkRelay.caps_label("Badges"))
	_badges = HFlowContainer.new()
	_badges.add_theme_constant_override("h_separation", DarkRelay.SP_1)
	_badges.add_theme_constant_override("v_separation", DarkRelay.SP_1)
	col.add_child(_badges)

	var spring := Control.new()
	spring.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(spring)
	_dev_box = VBoxContainer.new()
	_dev_box.visible = false
	col.add_child(_dev_box)
	_as_new = CheckButton.new()
	_as_new.text = "Play As A New Player"
	_as_new.tooltip_text = "DEV only: turns off your free Voyagers and badges' perks, so you can try levels, Keys and locked Voyagers the way a new player sees them."
	_as_new.toggled.connect(func(on: bool) -> void: _run(AccountProgress.test_as_new.bind(self, on)))
	_dev_box.add_child(_as_new)
	var reset := _button("Start Over At Level 1", func() -> void: _run(AccountProgress.test_as_new.bind(self, true, true)))
	reset.tooltip_text = "DEV only: clears your DEV level, Keys, unlocked Voyagers, missions, season and cosmetics. LIVE progress is separate and stays."
	_dev_box.add_child(reset)
	return panel


func _purse(row: HBoxContainer, caption: String, tip: String, color: Color) -> Label:
	var box := PanelContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.tooltip_text = tip
	var style := DarkRelay.inset_style()
	style.set_content_margin_all(DarkRelay.SP_2)
	box.add_theme_stylebox_override("panel", style)
	row.add_child(box)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 0)
	box.add_child(col)
	var value := DarkRelay.title_label("0", DarkRelay.FS_TITLE, color)
	col.add_child(value)
	col.add_child(DarkRelay.label(caption, DarkRelay.FS_SMALL, DarkRelay.TEXT_2))
	return value


## The right side: a tab for each page, then the page.
func _build_pages() -> Control:
	var panel := _panel()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DarkRelay.SP_3)
	panel.add_child(col)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", DarkRelay.SP_2)
	col.add_child(tabs)
	var group := ButtonGroup.new()
	for i in PAGES.size():
		var b := _button(PAGES[i], show_page.bind(i))
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = i == 0
		b.custom_minimum_size.x = 130
		b.add_theme_font_size_override("font_size", DarkRelay.FS_SUB)
		tabs.add_child(b)
		_page_tabs.append(b)
	_pages = [_build_voyagers(), _build_missions(), _build_season(), _build_style()]
	for page in _pages:
		page.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_child(page)
	show_page(0)
	return panel


func show_page(index: int) -> void:
	for i in _pages.size():
		_pages[i].visible = i == index
		_page_tabs[i].set_pressed_no_signal(i == index)


func _build_missions() -> Control:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_missions = HBoxContainer.new()
	_missions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_missions.add_theme_constant_override("separation", DarkRelay.SP_4)
	scroll.add_child(_missions)
	return scroll


func _build_voyagers() -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DarkRelay.SP_3)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", DarkRelay.SP_2)
	col.add_child(header)
	_count = DarkRelay.label("", DarkRelay.FS_BODY, DarkRelay.TEXT_2)
	_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_count)
	var group := ButtonGroup.new()
	for i in FILTERS.size():
		var b := _button(FILTERS[i], _set_filter.bind(i))
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = i == 0
		header.add_child(b)
		_filter_buttons.append(b)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var middle := HBoxContainer.new()
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	middle.add_theme_constant_override("separation", DarkRelay.SP_4)
	middle.add_child(scroll)
	middle.add_child(_build_looks())
	col.add_child(middle)
	_grid = HFlowContainer.new()
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 6)
	_grid.add_theme_constant_override("v_separation", 6)
	scroll.add_child(_grid)
	for i in _champions.size():
		var card: PanelContainer = CARD.build(_champions[i], CARD_SIZE, CARD_PORTRAIT, false)
		card.gui_input.connect(_on_card_input.bind(i))
		_grid.add_child(card)
		_cards.append(card)

	var foot := HBoxContainer.new()
	foot.custom_minimum_size.y = DarkRelay.H_LG
	foot.add_theme_constant_override("separation", DarkRelay.SP_3)
	col.add_child(foot)
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 0)
	foot.add_child(words)
	_pick_text = _wrapped(DarkRelay.FS_BODY, DarkRelay.SIGNAL)
	words.add_child(_pick_text)
	_mastery = DarkRelay.label("", DarkRelay.FS_SMALL, DarkRelay.CRIT_SPELL)
	words.add_child(_mastery)
	_status = _wrapped(DarkRelay.FS_SMALL, DarkRelay.WARN)
	words.add_child(_status)
	_open = _button("", _on_open)
	_open.name = "OpenVoyager"
	_open.custom_minimum_size = Vector2(230, DarkRelay.H_LG)
	DarkRelay.make_primary(_open)
	_open.hide()
	foot.add_child(_open)
	return col


# -------------------------------------------------------------- state

func _set_filter(i: int) -> void:
	_filter = i
	_show_state()


func _on_card_input(event: InputEvent, i: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		select(i)


func select(i: int) -> void:
	_selected = i
	_asked = false
	_status.text = ""
	_look_at(AccountProgress.worn_skin(_champions[i]))


func _on_open() -> void:
	if not _asked:
		_asked = true
		_show_state()
		return
	_asked = false
	var d: ChampionData = _champions[_selected]
	if await _run(AccountProgress.unlock.bind(self, AccountProgress.voyager_id(d))):
		_status.text = "%s is yours to play." % d.display_name
		_show_state()


## Runs one AccountProgress call and shows how it went. True when it worked.
func _run(action: Callable) -> bool:
	if _busy:
		return false
	_busy = true
	_status.text = ""
	_show_state()
	var why: String = await action.call()
	if not is_inside_tree():
		return false
	_busy = false
	_status.text = why
	_show_state()
	return why == ""


func _show_state() -> void:
	var state := AccountProgress.current()
	var worn: Dictionary = state.get("badge", {"id": "", "note": ""})
	_badge.badge = worn.id
	_badge.visible = BadgeIcon.known(worn.id)
	_badge_line.text = BadgeIcon.title(worn.id, worn.get("note", ""))
	_badge_line.visible = _badge.visible
	_badge_line.add_theme_color_override("font_color", BadgeIcon.color(worn.id))
	_name.text = AccountSession.display_name() if AccountSession.signed_in() else PlayerProfile.player_name()
	_banner.texture = Cosmetics.banner(AccountProgress.worn_style("banner"))
	_banner.visible = _banner.texture != null
	_title_line.text = Cosmetics.item_name("title", AccountProgress.worn_style("title"))
	_title_line.visible = _title_line.text != ""
	# The Creator's account shows no level and needs no Keys.
	var hidden: bool = state.get("no_level", false)
	for part: Control in [_level_row, _bar, _wallet]:
		part.visible = not hidden
	_level.text = "Level %d" % state.get("level", 1)
	_bar.show_state(state)
	_bar_text.text = "%d / %d XP" % [state.into, state.need] if not state.is_empty() else ""
	_keys.text = str(int(state.get("keys", 0)))
	_credits.text = str(int(state.get("credits", 0)))
	_last.text = last_match_text(AccountProgress.last_match())
	_last.visible = _last.text != "" and not hidden
	_show_badges(state)
	_status.visible = _status.text != ""
	_dev_box.visible = BuildChannel.is_dev() and not state.is_empty()
	_as_new.set_pressed_no_signal(state.get("as_new", false))
	_as_new.disabled = _busy
	_show_voyagers(state)
	_show_missions(state)
	_show_season(state)
	_show_styles(state)


static func last_match_text(last: Dictionary) -> String:
	if last.is_empty():
		return ""
	return "Last match: +%d XP (%s)" % [last.get("xp", 0), parts_text(last)]


## "Match time 120, Win 50".
static func parts_text(last: Dictionary) -> String:
	var bits := PackedStringArray()
	for part in last.get("parts", []):
		bits.append("%s %d" % [PART_NAMES.get(part.what, str(part.what).capitalize()), part.xp])
	return ", ".join(bits)


func _show_badges(state: Dictionary) -> void:
	for c in _badges.get_children():
		_badges.remove_child(c)
		c.queue_free()
	var worn: String = state.get("badge", {}).get("id", "")
	for b: Dictionary in state.get("badges", []):
		if BadgeIcon.known(b.id):
			_badges.add_child(_badge_choice(b.id, BadgeIcon.title(b.id, b.get("note", "")), b.id == worn))
	if _badges.get_child_count() == 0:
		_badges.add_child(DarkRelay.label("None yet.", DarkRelay.FS_SMALL, DarkRelay.TEXT_3))
	else:
		_badges.add_child(_badge_choice("none", "No Badge", worn == ""))


func _badge_choice(id: String, title: String, on: bool) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(58, 58)
	b.toggle_mode = true
	b.set_pressed_no_signal(on)
	b.disabled = _busy
	b.tooltip_text = title if on else "Wear: " + title
	b.pressed.connect(func() -> void: _run(AccountProgress.wear.bind(self, id)))
	if id == "none":
		b.text = "No Badge"
		b.custom_minimum_size = Vector2(0, DarkRelay.H_MD)
	else:
		var icon := BadgeIcon.make(id, 46)
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
		b.add_child(icon)
	return b


func _show_voyagers(state: Dictionary) -> void:
	var locked := 0
	for i in _champions.size():
		var access := AccountProgress.access(AccountProgress.voyager_id(_champions[i]))
		var shut := access == "locked"
		locked += int(shut)
		var card: PanelContainer = _cards[i]
		card.visible = _filter == 0 or shut == (_filter == 2)
		card.modulate = Color(0.55, 0.59, 0.7) if shut and i != _selected else Color.WHITE
		card.add_theme_stylebox_override("panel", CARD.style(i == _selected))
		CARD.set_tag(card, TAGS.get(access, _champions[i].champion_class))
	if state.is_empty():
		_count.text = ""
	elif locked == 0:
		_count.text = "All %d are open to you" % _champions.size()
	else:
		_count.text = "%d of %d are open to you" % [_champions.size() - locked, _champions.size()]
	_show_pick(state)


func _show_pick(state: Dictionary) -> void:
	_open.hide()
	_mastery.text = mastery_text(state, AccountProgress.voyager_id(_champions[_selected])) if _selected >= 0 else ""
	_mastery.visible = _mastery.text != ""
	_show_looks(state)
	if _selected < 0:
		_pick_text.text = "" if state.is_empty() else ("Pick a locked Voyager to open it with a Key. New free Voyagers every week." if state.unlocks and not state.everything else "Every Voyager is open to you, new ones included." if state.everything else "Every Voyager is open to everyone right now.")
		return
	var d: ChampionData = _champions[_selected]
	var access := AccountProgress.access(AccountProgress.voyager_id(d))
	match access:
		"rotation":
			_pick_text.text = "%s is free to play this week. Open them with a Key to keep them." % d.display_name
		"new":
			_pick_text.text = "%s is new, so everyone can play them for now." % d.display_name
		"locked":
			_pick_text.text = "%s, %s. Locked." % [d.display_name, d.champion_class]
		_:
			_pick_text.text = "%s, %s. Yours to play." % [d.display_name, d.champion_class]
	if access == "owned" or state.is_empty():
		return
	var keys := int(state.keys)
	_open.show()
	_open.disabled = keys < 1 or _busy
	if keys < 1:
		_open.text = "No Voyager Keys"
	elif _asked:
		_open.text = "Spend 1 Key On %s?" % d.display_name
	else:
		_open.text = "Open With 1 Key"
	_open.tooltip_text = "You get a Voyager Key each time your account levels up."


## The selected Voyager as a turning model, with a button for each look.
func _build_looks() -> Control:
	_side = VBoxContainer.new()
	_side.custom_minimum_size.x = 250
	_side.add_theme_constant_override("separation", DarkRelay.SP_2)
	_side.hide()
	_preview = ChampionPreview.new()
	_preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_side.add_child(_preview)
	_skin_name = DarkRelay.title_label("", DarkRelay.FS_TITLE)
	_side.add_child(_skin_name)
	_skin_line = _wrapped(DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	_side.add_child(_skin_line)
	_looks = HFlowContainer.new()
	_looks.add_theme_constant_override("h_separation", DarkRelay.SP_2)
	_looks.add_theme_constant_override("v_separation", DarkRelay.SP_2)
	_side.add_child(_looks)
	_skin_action = _button("", _on_skin_action)
	_skin_action.name = "SkinAction"
	_side.add_child(_skin_action)
	_skin_hint = _wrapped(DarkRelay.FS_SMALL, DarkRelay.TEXT_3)
	_side.add_child(_skin_hint)
	return _side


## Puts a look on the model without wearing it yet.
func _look_at(skin: String) -> void:
	_skin = skin
	_asked_skin = false
	_show_state()


func _show_looks(state: Dictionary) -> void:
	_side.visible = _selected >= 0
	if _selected < 0:
		return
	var d: ChampionData = _champions[_selected]
	var signed_in := state.get("skins") is Dictionary
	var ids: Array = AccountProgress.skins_of(state, AccountProgress.voyager_id(d)) if signed_in else Array(VoyagerSkins.of(AccountProgress.voyager_id(d)))
	if _skin not in ids:
		_skin = ""
	_preview.show_champion(d, _skin)
	_skin_name.text = "Default Look" if _skin == "" else VoyagerSkins.skin_name(_skin)
	_skin_line.text = VoyagerSkins.line(_skin)
	for c in _looks.get_children():
		_looks.remove_child(c)
		c.queue_free()
	for id: String in [""] + ids:
		var b := _button("Default" if id == "" else VoyagerSkins.skin_name(id), _look_at.bind(id))
		b.toggle_mode = true
		b.set_pressed_no_signal(id == _skin)
		_looks.add_child(b)
	_skin_action.visible = signed_in
	_skin_hint.text = "" if signed_in else "Sign in with Discord in the launcher to wear skins."
	if not signed_in:
		return
	var worn := AccountProgress.worn_skin(d) == _skin
	if _skin == "" or _skin in state.skins.owned:
		_skin_action.text = "Wearing" if worn else "Wear"
		_skin_action.disabled = worn or _busy
		return
	if _skin in state.skins.get("season_only", []):
		var tier: int = _season_tiers(state).get("skin/" + _skin, 0)
		_skin_action.text = "Season Tier %d" % tier if tier > 0 else "Season Skin"
		_skin_action.disabled = true
		_skin_hint.text = "Only the season pass gives this skin."
		return
	var cost := int(state.skins.credits)
	_skin_action.text = "Spend %d Credits?" % cost if _asked_skin else "Open With %d Credits" % cost
	_skin_action.disabled = _busy or int(state.credits) < cost
	_skin_hint.text = "Yours for free at Mastery %d with %s." % [state.mastery.skin_rank, d.display_name]


## Wears the look on the model, or opens it with Credits (second press).
func _on_skin_action() -> void:
	var d: ChampionData = _champions[_selected]
	var skin := _skin
	if skin == "" or skin in AccountProgress.current().skins.owned:
		await _run(AccountProgress.wear_skin.bind(self, AccountProgress.voyager_id(d), skin))
		return
	if not _asked_skin:
		_asked_skin = true
		_show_state()
		return
	_asked_skin = false
	if await _run(AccountProgress.buy_skin.bind(self, skin)):
		_status.text = "%s is yours to wear." % VoyagerSkins.skin_name(skin)


## "Mastery 2 of 5 · 1,900 / 4,000 XP". Mastery grows with the XP earned
## while playing that Voyager.
static func mastery_text(state: Dictionary, id: String) -> String:
	var rules = state.get("mastery")
	if not rules is Dictionary or state.get("no_level", false):
		return ""
	var xp := int(rules.xp.get(id, 0))
	var rank := mastery_rank(state, id)
	var ranks: Array = rules.ranks
	var out := "Mastery %d of %d" % [rank, ranks.size()]
	if rank < ranks.size():
		out += "  ·  %s / %s XP" % [PostGameScreen.fmt(xp), PostGameScreen.fmt(ranks[rank])]
		var next := mastery_reward(rules, rank + 1, id)
		if next != "":
			out += "  ·  Next: " + next
	return out


## What reaching `rank` with Voyager `id` gives: "100 Credits", "their skin"
## or "the title Rivet Ace and 300 Credits".
static func mastery_reward(rules: Dictionary, rank: int, id: String) -> String:
	if rank == int(rules.get("skin_rank", 0)):
		return "their skin"
	var bits := PackedStringArray()
	for reward: Dictionary in rules.get("rewards", []):
		if int(reward.rank) == rank:
			if reward.get("title", "") != "":
				bits.append("the title " + Cosmetics.item_name("title", "%s:%s" % [reward.title, id]))
			if reward.get("credits", 0) > 0:
				bits.append("%d Credits" % reward.credits)
	return " and ".join(bits)


static func mastery_rank(state: Dictionary, id: String) -> int:
	var rules = state.get("mastery")
	if not rules is Dictionary:
		return 0
	var xp := int(rules.xp.get(id, 0))
	return rules.ranks.filter(func(need) -> bool: return xp >= int(need)).size()


func _show_missions(state: Dictionary) -> void:
	for c in _missions.get_children():
		_missions.remove_child(c)
		c.queue_free()
	var all = state.get("missions")
	if not all is Dictionary:
		_missions.add_child(DarkRelay.label("Sign in with Discord in the launcher to get missions.", DarkRelay.FS_BODY, DarkRelay.TEXT_2))
		return
	_missions.add_child(_mission_column("Daily", "Three new ones each day, up to six can wait. +%d XP each. You can swap one a day." % all.daily_xp, all.day_ends, all.daily, int(all.get("swaps", 0)) > 0))
	_missions.add_child(_mission_column("Weekly", "Finish all three for %s." % ProfileChip.keys_text(int(all.weekly_keys)), all.week_ends, all.weekly))
	if state.get("season") is Dictionary and not state.season.get("chapters", []).is_empty():
		_missions.add_child(_chapter_column(state.season))


func _mission_column(title: String, note: String, ends: float, list: Array, swaps := false) -> Control:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_stretch_ratio = 1.0
	col.add_theme_constant_override("separation", DarkRelay.SP_2)
	var head := HBoxContainer.new()
	var name_label := DarkRelay.title_label(title, DarkRelay.FS_TITLE)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name_label)
	head.add_child(DarkRelay.label("New in " + time_left(ends - Time.get_unix_time_from_system()), DarkRelay.FS_SMALL, DarkRelay.TEXT_3))
	col.add_child(head)
	var about := _wrapped(DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	about.text = note
	col.add_child(about)
	for mission: Dictionary in list:
		col.add_child(_mission_card(mission, swaps and not mission.done))
	return col


## The season's chapters: a button for each, then the chosen one's missions
## and reward.
func _chapter_column(season: Dictionary) -> Control:
	var now := Time.get_unix_time_from_system()
	var chapters: Array = season.chapters
	if _chapter < 0:
		_chapter = maxi(0, chapters.filter(func(c: Dictionary) -> bool: return c.opens <= now).size() - 1)
	var chapter: Dictionary = chapters[mini(_chapter, chapters.size() - 1)]
	var shut: bool = chapter.opens > now
	var about := "%s A new chapter each week, open until the season ends. +%d XP a mission." % ["Opens in %s." % time_left(chapter.opens - now) if shut else "Finish them all for %s." % reward_name(chapter.reward), season.mission_xp]
	var col := _mission_column("Season", about, season.ends, chapter.missions)
	col.get_child(0).get_child(1).text = "Ends in " + time_left(season.ends - now)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", DarkRelay.SP_1)
	for i in chapters.size():
		var b := _button(str(i + 1), func() -> void:
			_chapter = i
			_show_missions(AccountProgress.current()))
		b.toggle_mode = true
		b.set_pressed_no_signal(i == _chapter)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.tooltip_text = chapters[i].name + ("\nDone" if chapters[i].done else "")
		if chapters[i].done:
			b.add_theme_color_override("font_color", DarkRelay.GOOD)
		tabs.add_child(b)
	col.add_child(tabs)
	col.move_child(tabs, 1)
	var title := DarkRelay.label("Chapter %d: %s" % [_chapter + 1, chapter.name], DarkRelay.FS_SUB, DarkRelay.GOOD if chapter.done else DarkRelay.GOLD)
	col.add_child(title)
	col.move_child(title, 2)
	if shut:
		for i in range(4, col.get_child_count()):
			col.get_child(i).modulate = Color(0.6, 0.64, 0.74)
	return col


## The account service can offer something newer than this build of the game.
static func _in_this_build(reward: Dictionary) -> bool:
	return reward.kind == "credits" or Cosmetics.item_name(reward.kind, reward.get("id", "")) != ""


## "150 Credits" or "the Night Watch ward look".
static func reward_name(reward: Dictionary) -> String:
	if reward.kind == "credits":
		return "%d Credits" % reward.credits
	if not _in_this_build(reward):
		return "a reward from the next update"
	return "the %s %s" % [Cosmetics.item_name(reward.kind, reward.id), Cosmetics.KIND_NAMES.get(reward.kind, "").to_lower()]


func _mission_card(mission: Dictionary, can_swap := false) -> Control:
	var card := PanelContainer.new()
	var style := DarkRelay.inset_style()
	style.set_content_margin_all(DarkRelay.SP_3)
	card.add_theme_stylebox_override("panel", style)
	var col := VBoxContainer.new()
	card.add_child(col)
	var row := HBoxContainer.new()
	col.add_child(row)
	var text := _wrapped(DarkRelay.FS_BODY, DarkRelay.TEXT_2 if mission.done else DarkRelay.SIGNAL)
	text.text = mission.text
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	var count := "Done" if mission.done else "%s / %s" % [PostGameScreen.fmt(int(mission.progress)), PostGameScreen.fmt(int(mission.goal))]
	row.add_child(DarkRelay.label(count, DarkRelay.FS_BODY, DarkRelay.GOOD if mission.done else DarkRelay.UI_LINE))
	var bar := XpBar.new()
	bar.ratio = float(mission.progress) / maxf(1.0, float(mission.goal))
	if not can_swap:
		col.add_child(bar)
		return card
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", DarkRelay.SP_2)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(bar)
	var swap := _button("Swap", func() -> void: _run(AccountProgress.swap_mission.bind(self, mission.id)))
	swap.custom_minimum_size.y = DarkRelay.H_SM
	swap.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	swap.tooltip_text = "Trade this mission for another one. One swap a day."
	swap.disabled = _busy
	foot.add_child(swap)
	col.add_child(foot)
	return card


## "3 days", "5 hours" or "12 minutes".
static func time_left(seconds: float) -> String:
	for unit: Array in [[86400.0, "day"], [3600.0, "hour"]]:
		var n := int(seconds / unit[0])
		if n >= 1:
			return "%d %s%s" % [n, unit[1], "" if n == 1 else "s"]
	var minutes := maxi(1, int(seconds / 60.0))
	return "%d minute%s" % [minutes, "" if minutes == 1 else "s"]


# ------------------------------------------------------- season and style

func _build_season() -> Control:
	_season = VBoxContainer.new()
	_season.add_theme_constant_override("separation", DarkRelay.SP_3)
	return _season


func _build_style() -> Control:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_styles = VBoxContainer.new()
	_styles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_styles.add_theme_constant_override("separation", DarkRelay.SP_3)
	scroll.add_child(_styles)
	return scroll


func _banner_art(height: float) -> TextureRect:
	var art := TextureRect.new()
	art.custom_minimum_size.y = height
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return art


static func _clear(box: Control) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


## The pass: how far along it is, then every reward with its tier.
func _show_season(state: Dictionary) -> void:
	var season = state.get("season")
	if season is Dictionary and _tier_page < 0:
		_tier_page = clampi(int(season.tier) / TIERS_SHOWN, 0, (int(season.tiers) - 1) / TIERS_SHOWN)
	var key := str([_tier_page, season.xp, season.id] if season is Dictionary else [state.is_empty()])
	if key == _season_key:
		return
	_season_key = key
	_clear(_season)
	if not season is Dictionary:
		_season.add_child(DarkRelay.label("No season is running right now." if not state.is_empty() else "Sign in with Discord in the launcher to join the season.", DarkRelay.FS_BODY, DarkRelay.TEXT_2))
		return
	var head := HBoxContainer.new()
	var title := DarkRelay.title_label(season.name, DarkRelay.FS_TITLE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(DarkRelay.label("Ends in " + time_left(season.ends - Time.get_unix_time_from_system()), DarkRelay.FS_SMALL, DarkRelay.TEXT_3))
	_season.add_child(head)
	var tier := int(season.tier)
	var line := HBoxContainer.new()
	var at := DarkRelay.label("Tier %d of %d" % [tier, season.tiers], DarkRelay.FS_SUB, DarkRelay.UI_LINE)
	at.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(at)
	line.add_child(DarkRelay.label(season_text(season), DarkRelay.FS_SMALL, DarkRelay.TEXT_2))
	_season.add_child(line)
	var bar := XpBar.new()
	bar.ratio = clampf(float(season.xp) / (float(season.tiers) * float(season.tier_xp)), 0.0, 1.0)
	_season.add_child(bar)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", DarkRelay.SP_2)
	_season.add_child(tabs)
	for i in ceili(float(season.tiers) / TIERS_SHOWN):
		var b := _button("Tiers %d-%d" % [i * TIERS_SHOWN + 1, mini(int(season.tiers), (i + 1) * TIERS_SHOWN)], func() -> void:
			_tier_page = i
			_show_season(AccountProgress.current()))
		b.toggle_mode = true
		b.set_pressed_no_signal(i == _tier_page)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.add_child(b)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", DarkRelay.SP_2)
	grid.add_theme_constant_override("v_separation", DarkRelay.SP_2)
	_season.add_child(grid)
	for reward: Dictionary in season.rewards:
		if (int(reward.tier) - 1) / TIERS_SHOWN == _tier_page:
			grid.add_child(_reward_card(reward, tier >= int(reward.tier)))


## "120 / 300 XP to the next tier", or the bonus after the last one.
static func season_text(season: Dictionary) -> String:
	var tier := int(season.tier)
	if tier < int(season.tiers):
		return "%d / %d XP to the next tier. Everything that levels your account counts." % [int(season.xp) - tier * int(season.tier_xp), season.tier_xp]
	var bonus: Dictionary = season.get("bonus", {})
	if bonus.is_empty():
		return "All done"
	var past := int(season.xp) - int(season.tiers) * int(season.tier_xp)
	return "All done. %d / %d XP to the next %d bonus Credits." % [past % int(bonus.xp), bonus.xp, bonus.credits]


## "ward/lighthouse" -> the season tier that gives it.
static func _season_tiers(state: Dictionary) -> Dictionary:
	var out := {}
	if state.get("season") is Dictionary:
		for reward: Dictionary in state.season.rewards:
			out["%s/%s" % [reward.kind, reward.get("id", "")]] = int(reward.tier)
	return out


func _reward_card(reward: Dictionary, won: bool) -> Control:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var style := DarkRelay.inset_style()
	style.set_content_margin_all(DarkRelay.SP_2)
	card.add_theme_stylebox_override("panel", style)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	card.add_child(col)
	var head := HBoxContainer.new()
	var at := DarkRelay.label("Tier %d" % reward.tier, DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	at.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(at)
	if won:
		head.add_child(DarkRelay.label("Yours", DarkRelay.FS_SMALL, DarkRelay.GOOD))
	col.add_child(head)
	var id: String = reward.get("id", "")
	var known := _in_this_build(reward)
	var art: Control
	if not known:
		art = DarkRelay.label("", DarkRelay.FS_SMALL)
	elif reward.kind in ["banner", "map", "skin"]:
		art = _banner_art(24)
		art.texture = _reward_art(reward.kind, id)
	elif reward.kind == "ward":
		art = GearView.make(id)
	else:
		var big := DarkRelay.title_label(str(int(reward.credits)) if reward.kind == "credits" else "“%s”" % Cosmetics.item_name("title", id),
			DarkRelay.FS_TITLE if reward.kind == "credits" else DarkRelay.FS_SUB, DarkRelay.CRIT_SPELL if reward.kind == "credits" else DarkRelay.GOLD)
		big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		big.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		art = big
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(art)
	var what: String = Cosmetics.KIND_NAMES.get(reward.kind, "")
	if not known:
		what = "In the next update"
	elif reward.kind == "skin":
		what = "%s %s" % [_skin_owner(id).display_name, what]
	if known and reward.kind not in ["credits", "title"]:
		what = "%s: %s" % [what, Cosmetics.item_name(reward.kind, id)]
	col.add_child(DarkRelay.label(what, DarkRelay.FS_SMALL, DarkRelay.TEXT_2))
	card.modulate = Color.WHITE if won else Color(0.72, 0.75, 0.84)
	return card


static func _skin_owner(skin: String) -> ChampionData:
	return load("res://data/%s.tres" % VoyagerSkins.catalog()[skin].voyager)


static func _reward_art(kind: String, id: String) -> Texture2D:
	match kind:
		"map":
			return Cosmetics.map_art(id)
		"skin":
			return AbilityIcons.splash(_skin_owner(id), id)
	return Cosmetics.banner(id)


## Titles, banners, ward looks and map looks to wear. What the player doesn't have yet
## says which season tier gives it.
func _show_styles(state: Dictionary) -> void:
	var styles = state.get("styles")
	var key := str([styles, _busy, state.is_empty()])
	if key == _styles_key:
		return
	_styles_key = key
	_clear(_styles)
	if not styles is Dictionary:
		_styles.add_child(DarkRelay.label("Sign in with Discord in the launcher to wear titles, banners, ward looks and map looks.", DarkRelay.FS_BODY, DarkRelay.TEXT_2))
		return
	var tiers := _season_tiers(state)
	if state.get("season") is Dictionary:
		var chapters: Array = state.season.get("chapters", [])
		for i in chapters.size():
			tiers["%s/%s" % [chapters[i].reward.kind, chapters[i].reward.get("id", "")]] = -i - 1
	for kind: String in Cosmetics.KINDS:
		var mine: Dictionary = styles[kind]
		var known: Array = mine.all.filter(func(id: String) -> bool: return Cosmetics.item_name(kind, id) != "")
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", DarkRelay.SP_2)
		head.add_child(DarkRelay.title_label({"title": "Titles", "banner": "Banners", "ward": "Ward Looks", "map": "Map Looks"}[kind], DarkRelay.FS_SUB))
		head.add_child(DarkRelay.label("%d of %d" % [known.filter(func(id: String) -> bool: return id in mine.owned).size(), known.size()], DarkRelay.FS_SMALL, DarkRelay.TEXT_3))
		_styles.add_child(head)
		var about := _wrapped(DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
		about.text = {"title": "Under your name in the lobby and on the loading screen.", "banner": "Behind your name on the loading screen and here in your Profile.",
			"ward": "How the wards you place look. Their lens and ring keep your team's color.",
			"map": "The light on every map, on your screen only. Nobody else sees it."}[kind]
		_styles.add_child(about)
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", DarkRelay.SP_2)
		row.add_theme_constant_override("v_separation", DarkRelay.SP_2)
		_styles.add_child(row)
		row.add_child(_style_choice(kind, "", mine.worn == "", true, 0))
		for id: String in known:
			row.add_child(_style_choice(kind, id, mine.worn == id, id in mine.owned, tiers.get("%s/%s" % [kind, id], 0)))
		if kind == "title":
			row.add_child(_voyager_titles(mine))


## The titles mastery gives ("Rivet Ace"), in a list of their own because
## there can be two for each Voyager.
func _voyager_titles(mine: Dictionary) -> OptionButton:
	var ids: Array = mine.owned.filter(func(id: String) -> bool: return ":" in id and Cosmetics.item_name("title", id) != "")
	var drop := OptionButton.new()
	drop.name = "VoyagerTitles"
	drop.custom_minimum_size = Vector2(210, DarkRelay.H_MD)
	drop.fit_to_longest_item = false
	drop.tooltip_text = "Titles with a Voyager's name in them. Mastery 4 and 5 give one each."
	drop.add_item("Voyager Titles")
	for id: String in ids:
		drop.add_item(Cosmetics.item_name("title", id))
	drop.set_item_disabled(0, true)
	drop.select(ids.find(mine.worn) + 1)
	drop.disabled = _busy or ids.is_empty()
	drop.item_selected.connect(func(i: int) -> void: _run(AccountProgress.wear_style.bind(self, "title", ids[i - 1])))
	return drop


func _style_choice(kind: String, id: String, worn: bool, owned: bool, tier: int) -> Button:
	var title: String = Cosmetics.item_name(kind, id) if id != "" else {"ward": "Default Ward", "map": "Default Light"}.get(kind, "None")
	var b := _button("", func() -> void: _run(AccountProgress.wear_style.bind(self, kind, id)))
	b.toggle_mode = true
	b.set_pressed_no_signal(worn)
	b.disabled = _busy or not owned
	if not owned:
		b.tooltip_text = "Season Tier %d" % tier if tier > 0 else "Season Chapter %d" % -tier if tier < 0 else "Not Yours Yet"
		b.modulate = Color(0.72, 0.75, 0.84)
	if kind == "title":
		b.text = title
		return b
	var art: Control = GearView.make(id) if kind == "ward" else _banner_art(0)
	if kind != "ward":
		art.texture = _reward_art(kind, id) if kind == "map" or id != "" else null
	b.custom_minimum_size = Vector2(130, 130) if kind == "ward" else Vector2(190, 86)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	art.offset_bottom = -26
	b.add_child(art)
	var caption := DarkRelay.label(title, DarkRelay.FS_SMALL, DarkRelay.SIGNAL)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	caption.offset_top = -24
	caption.offset_bottom = -4
	b.add_child(caption)
	return b
