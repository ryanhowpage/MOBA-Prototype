class_name ProfileScreen
extends AccountPage
## The player's profile, opened from the main menu's account chip or the
## Collection: account level, Voyager Keys and badges on the left, missions and
## the season on the right. DEV also has a switch to play as a new player
## would. Voyagers, skins and styles are in the Collection
## (ui/collection_screen.gd). Shows what the account service answers
## (AccountProgress); nothing is decided here.

signal closed

const PART_NAMES := {"time": "Match Time", "win": "Win", "first_win": "First Win Of The Day", "bots_only": "Bots-Only Match", "missions": "Missions"}
const PAGES := ["Missions", "Season"]
## Season tiers on one page.
const TIERS_SHOWN := 10

var _margin: MarginContainer
var _badge := BadgeIcon.make("", 80)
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
var _who_box: VBoxContainer
## The button of each choice, by what the service calls it.
var _who := {}
var _dev_box: VBoxContainer
var _as_new: CheckButton
var _pages: Array[Control] = []
var _missions: HBoxContainer
var _season: VBoxContainer
## Which ten tiers show, or -1 until the player's own are known.
var _tier_page := -1
## Which season chapter shows, or -1 until the newest open one is known.
var _chapter := -1
## What the season page was built from, so a click elsewhere doesn't build its
## pictures again.
var _season_key := ""
var _banner: TextureRect
var _title_line: Label
var _page_tabs: Array[Button] = []
var _retry_at := 0
var _loading := false
var _reset_at := INF
var _countdown_at := INF


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	resized.connect(_fit)
	RankedClient.instance(get_tree()).overlay.bar_changed.connect(_fit)
	_margin.minimum_size_changed.connect(_fit, CONNECT_DEFERRED)
	_fit()
	_show_state()
	_load.call_deferred()
	_load_who.call_deferred()


func _process(_delta: float) -> void:
	if not is_visible_in_tree() or _busy or _loading:
		return
	var now := Time.get_unix_time_from_system()
	if now >= _reset_at or (_retry_at > 0 and Time.get_ticks_msec() >= _retry_at):
		_reset_at = INF
		_season_key = ""
		_load()
	elif now >= _countdown_at:
		_update_timers(AccountProgress.current())


func _update_timers(state: Dictionary) -> void:
	var now := Time.get_unix_time_from_system()
	_countdown_at = INF if state.is_empty() else now + 60.0
	var deadlines := []
	if state.get("missions") is Dictionary:
		deadlines.append_array([state.missions.day_ends, state.missions.week_ends])
	if state.get("season") is Dictionary:
		deadlines.append(state.season.ends)
		for chapter: Dictionary in state.season.get("chapters", []):
			# Open chapters stay in the response for the whole season.
			if chapter.opens > now:
				deadlines.append(chapter.opens)
	_reset_at = INF
	for deadline: float in deadlines:
		# The PC may reach a reset before the service. Give it time to catch up.
		if deadline <= now:
			if _retry_at == 0:
				_retry_at = Time.get_ticks_msec() + RETRY_MS
		else:
			_reset_at = minf(_reset_at, deadline)
	_show_missions(state)
	_show_season(state)


func _load() -> void:
	if _loading:
		return
	_retry_at = 0
	if not AccountSession.signed_in():
		_say("Sign in with Discord in the launcher to earn levels and Voyager Keys.")
		_show_state()
		return
	_loading = true
	var ok := await AccountProgress.refresh(self)
	_loading = false
	if not is_inside_tree():
		return
	if not ok:
		_retry_at = Time.get_ticks_msec() + RETRY_MS
	loading_text = LOADING if ok else RETRYING
	_say("" if ok else RETRYING)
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


## Never below the layout of 1280x720 with the menu bar on top: smaller windows
## shrink it. The queue's bar
## gets its own room at the top.
func _fit() -> void:
	if not is_inside_tree():
		return
	var room := RankedClient.instance(get_tree()).overlay.menu_room()
	var space := Vector2(size.x, size.y - room)
	var fit := clampf(minf(space.x / 1280.0, space.y / 640.0), 0.01, 1.0)
	_margin.position.y = room
	_margin.scale = Vector2.ONE * fit
	_margin.size = space / fit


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
	_banner = _banner_art(82)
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

	_build_who(col)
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


## Who may open this profile (ui/player_profile.gd). Hidden until the service
## has said what is chosen now.
func _build_who(col: VBoxContainer) -> void:
	_who_box = VBoxContainer.new()
	_who_box.hide()
	col.add_child(_who_box)
	_who_box.add_child(DarkRelay.caps_label("Who Can See My Profile"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DarkRelay.SP_1)
	_who_box.add_child(row)
	var group := ButtonGroup.new()
	for choice: Array in [["everyone", "Everyone", "Any signed-in player can see your badges, most played Voyagers and recent matches."],
			["friends", "Friends", "Only your friends can see your badges, most played Voyagers and recent matches."],
			["me", "Only Me", "Nobody else can. They only see your name, title, badge, banner and level."]]:
		var b := _button(choice[1], _choose_who.bind(choice[0]))
		b.toggle_mode = true
		b.button_group = group
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = DarkRelay.H_SM
		b.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
		b.tooltip_text = choice[2]
		row.add_child(b)
		_who[choice[0]] = b


func _load_who() -> void:
	if not Social.is_on():
		return
	var answer: Dictionary = await Social.fetch_profile()
	if is_inside_tree() and answer.why == "":
		_show_who(answer.profile.get("who", ""))


func _show_who(choice: String) -> void:
	_who_box.visible = _who.has(choice)
	for id: String in _who:
		_who[id].set_pressed_no_signal(id == choice)


func _choose_who(choice: String) -> void:
	for b: Button in _who.values():
		b.disabled = true
	var why: String = await Social.set_profile_who(choice)
	if not is_inside_tree():
		return
	for b: Button in _who.values():
		b.disabled = false
	_say(why)
	if why != "":
		# Show what is really saved.
		_load_who()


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
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_child(gap)
	var history := _button("Match History", func() -> void: add_child(MatchHistoryScreen.new()))
	history.name = "MatchHistoryButton"
	history.tooltip_text = NewContent.tag_feature(MatchHistoryScreen.TIP, "match_history")
	history.custom_minimum_size.x = 150
	history.add_theme_font_size_override("font_size", DarkRelay.FS_SUB)
	tabs.add_child(history)
	_status = _wrapped(DarkRelay.FS_SMALL, DarkRelay.WARN)
	_status.hide()
	col.add_child(_status)
	_pages = [_build_missions(), _build_season()]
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


# -------------------------------------------------------------- state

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
	var hidden: bool = state.get("no_level", false) or (state.is_empty() and AccountSession.signed_in())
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
	_dev_box.visible = BuildChannel.is_dev() and not state.is_empty()
	_as_new.set_pressed_no_signal(state.get("as_new", false))
	_as_new.disabled = _busy
	_update_timers(state)


static func last_match_text(last: Dictionary) -> String:
	if last.is_empty():
		return ""
	return "Last Match: +%d XP (%s)" % [last.get("xp", 0), parts_text(last)]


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


## "Mastery 2 of 5 · 1,900 / 4,000 XP". Mastery grows with the XP earned
## while playing that Voyager.
static func mastery_text(state: Dictionary, id: String) -> String:
	var rules = state.get("mastery")
	if not rules is Dictionary or state.get("no_level", false):
		return ""
	var xp := int(rules.xp.get(id, 0))
	var rank := mastery_rank(state, id)
	var ranks: Array = rules.ranks
	var out := "Mastery %d Of %d" % [rank, ranks.size()]
	if rank < ranks.size():
		out += "  ·  %s / %s XP" % [PostGameScreen.fmt(xp), PostGameScreen.fmt(ranks[rank])]
		var next := mastery_reward(rules, rank + 1, id)
		if next != "":
			out += "  ·  Next: " + next
	return out


## What reaching `rank` with Voyager `id` gives: "100 Credits", "Their Skin"
## or "The Title Rivet Ace And 300 Credits".
static func mastery_reward(rules: Dictionary, rank: int, id: String) -> String:
	if rank == int(rules.get("skin_rank", 0)):
		return "Their Skin"
	var bits := PackedStringArray()
	for reward: Dictionary in rules.get("rewards", []):
		if int(reward.rank) == rank:
			if reward.get("title", "") != "":
				bits.append("The Title " + Cosmetics.item_name("title", "%s:%s" % [reward.title, id]))
			if reward.get("credits", 0) > 0:
				bits.append("%d Credits" % reward.credits)
	return " And ".join(bits)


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
		_missions.add_child(DarkRelay.label(_missing("Sign in with Discord in the launcher to get missions."), DarkRelay.FS_BODY, DarkRelay.TEXT_2))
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
	var left := ends - Time.get_unix_time_from_system()
	head.add_child(DarkRelay.label("New In " + Social.title_case(time_left(left)) if left > 0 else "Refreshing…", DarkRelay.FS_SMALL, DarkRelay.TEXT_3))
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
	col.get_child(0).get_child(1).text = _season_time(season.ends)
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


static func _season_time(ends: float) -> String:
	var left := ends - Time.get_unix_time_from_system()
	return "Ends In " + Social.title_case(time_left(left)) if left > 0 else "Ended"


## "3 days", "5 hours" or "12 minutes".
static func time_left(seconds: float) -> String:
	for unit: Array in [[86400.0, "day"], [3600.0, "hour"]]:
		var n := int(seconds / unit[0])
		if n >= 1:
			return "%d %s%s" % [n, unit[1], "" if n == 1 else "s"]
	var minutes := maxi(1, int(seconds / 60.0))
	return "%d minute%s" % [minutes, "" if minutes == 1 else "s"]


# ----------------------------------------------------------------- season

func _build_season() -> Control:
	_season = VBoxContainer.new()
	_season.add_theme_constant_override("separation", DarkRelay.SP_3)
	return _season


static func _banner_art(height: float) -> TextureRect:
	var art := TextureRect.new()
	art.custom_minimum_size.y = height
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return art


## The pass: how far along it is, then every reward with its tier.
func _show_season(state: Dictionary) -> void:
	var season = state.get("season")
	if season is Dictionary and _tier_page < 0:
		_tier_page = clampi(int(season.tier) / TIERS_SHOWN, 0, (int(season.tiers) - 1) / TIERS_SHOWN)
	var key := str([_tier_page, season.xp, season.id, _season_time(season.ends)] if season is Dictionary else [state.is_empty(), _missing("")])
	if key == _season_key:
		return
	_season_key = key
	_free_children(_season)
	if not season is Dictionary:
		_season.add_child(DarkRelay.label("No season is running right now." if not state.is_empty() else _missing("Sign in with Discord in the launcher to see the season when one is running."), DarkRelay.FS_BODY, DarkRelay.TEXT_2))
		return
	var head := HBoxContainer.new()
	var title := DarkRelay.title_label(season.name, DarkRelay.FS_TITLE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(DarkRelay.label(_season_time(season.ends), DarkRelay.FS_SMALL, DarkRelay.TEXT_3))
	_season.add_child(head)
	var tier := int(season.tier)
	var line := HBoxContainer.new()
	var at := DarkRelay.label("Tier %d Of %d" % [tier, season.tiers], DarkRelay.FS_SUB, DarkRelay.UI_LINE)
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
		return "All Done"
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
		head.add_child(DarkRelay.label("Owned", DarkRelay.FS_SMALL, DarkRelay.GOOD))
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
		what = "In The Next Update"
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
