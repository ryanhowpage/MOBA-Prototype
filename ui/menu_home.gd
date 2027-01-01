class_name MenuHome
extends Control
## The front of the main menu, around the ship: the newest patch notes bottom
## left, the name plate of the Voyager on the pedestal bottom middle, and the
## season and today's missions bottom right. The news opens Patch Notes and the
## season opens the Profile on that page. The profile chip and the Friends
## button (ui/main_menu.gd) sit top right, under the bar.
##
## Without an account there is no season panel and the plate names the featured
## Voyager.

signal news_pressed
signal season_pressed

## News this fresh gets the NEW tag.
const NEWS_DAYS := 2.0
## A headline longer than this stops at its last comma before it.
const HEADLINE := 70

var _news := Button.new()
var _picture := TextureRect.new()
var _when := DarkRelay.label("", DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
var _fresh := DarkRelay.caps_label("New", DarkRelay.GOLD)
var _headline := DarkRelay.title_label("", DarkRelay.FS_SUB)
var _story := DarkRelay.label("", DarkRelay.FS_BODY, DarkRelay.TEXT_2)

var _plate := PanelContainer.new()
var _who := DarkRelay.title_label("", DarkRelay.FS_TITLE)
var _what := DarkRelay.label("", DarkRelay.FS_BODY, DarkRelay.TEXT_2)
var _matches := DarkRelay.label("", DarkRelay.FS_BODY)
var _mastery := DarkRelay.label("", DarkRelay.FS_BODY, DarkRelay.GOLD)

var _season := Button.new()
var _season_title := DarkRelay.title_label("", DarkRelay.FS_TITLE)
var _season_time := DarkRelay.label("", DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
var _rows := VBoxContainer.new()
## How many goals the season panel has room for.
var _goals := 3
var _state := {}
var _named := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_news()
	_build_plate()
	_build_season()
	resized.connect(_fit)
	_fit()
	_read_news.call_deferred()


## A panel that is one big button: its frame lights up cyan on hover.
func _card(b: Button, press: Signal) -> void:
	var rest := DarkRelay.card_style(DarkRelay.LAMP, 0.0)
	rest.bg_color = Color("0B1120", 0.86)
	var hover := DarkRelay.card_style(DarkRelay.UI_LINE, 0.0).glow(Color(DarkRelay.UI_LINE, 0.38), 16)
	hover.bg_color = Color("101A2E", 0.92)
	for state in ["normal", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, rest)
	b.add_theme_stylebox_override("hover", hover)
	b.pressed.connect(press.emit)
	add_child(b)


static func _room(parent: Control, x: float, y: float) -> MarginContainer:
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, int(x))
	for side in ["top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, int(y))
	parent.add_child(m)
	return m


# ---------------------------------------------------------------- news

func _build_news() -> void:
	_news.name = "NewsPanel"
	_news.tooltip_text = "Read The Patch Notes"
	_card(_news, news_pressed)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", DarkRelay.SP_4)
	_room(_news, DarkRelay.FRAME, DarkRelay.FRAME).add_child(row)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.hide()
	row.add_child(_picture)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", DarkRelay.SP_1)
	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["top", "right", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, DarkRelay.SP_2)
	pad.add_child(col)
	row.add_child(pad)
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_when.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(_when)
	_fresh.hide()
	line.add_child(_fresh)
	col.add_child(line)
	_headline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_headline.max_lines_visible = 3
	col.add_child(_headline)
	_story.name = "NewsStory"
	_story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_story.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_story.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_story.clip_text = true
	col.add_child(_story)
	for l: Label in [_headline, _story]:
		l.custom_minimum_size.x = 60


## The newest day of the patch notes this client shows.
func _read_news() -> void:
	var dev := BuildChannel.is_dev()
	var entries := PatchNotesScreen.load_entries(PatchNotesScreen.BETA_FILE if dev else PatchNotesScreen.MAIN_FILE)
	if entries.is_empty():
		_news.hide()
		return
	var date := str(entries[0].get("date", ""))
	var day := entries.filter(func(e: Dictionary) -> bool: return str(e.get("date", "")) == date)
	_when.text = ("DEV, " if dev else "") + PatchNotesScreen.day_title(date, day)
	var age := Time.get_unix_time_from_system() - Time.get_unix_time_from_datetime_string(date)
	_fresh.visible = age < NEWS_DAYS * 86400.0
	var notes: Array = []
	for e: Dictionary in day:
		notes.append_array(e.get("notes", []))
	if str(day[0].get("patch", "")) != "":
		# A LIVE patch's entries are its headings: the Voyagers and systems it touches.
		var names := PackedStringArray()
		for e: Dictionary in day:
			var heading := str(e.get("title", "")).get_slice(": ", 1)
			if heading != "" and not heading in names:
				names.append(heading)
		_headline.text = headline(", ".join(names))
	else:
		_headline.text = headline(str(day[0].title))
	_story.text = story(str(notes[0])) if not notes.is_empty() else ""
	await get_tree().process_frame
	if is_inside_tree():
		_picture.texture = _art_for(notes)
		_picture.visible = _picture.texture != null


## The short part of a patch note's title, in Title Case.
static func headline(title: String) -> String:
	var text := title.get_slice(": ", 0).get_slice("; ", 0)
	if text.length() > HEADLINE:
		var cut := text.rfind(", ", HEADLINE)
		text = text.left(cut) if cut > 0 else text
	return KillFeed.title_case(text)


## A note without the "Graphics: " in front of it.
static func story(note: String) -> String:
	var at := note.find(": ")
	return note.substr(at + 2) if at > 0 and at < 24 else note


## Splash art of the first Voyager the notes name; the one on a fresh client's
## front page otherwise.
func _art_for(notes: Array) -> Texture2D:
	var by_name := {}
	for d: ChampionData in ChampionSelect.find_champions():
		by_name[d.display_name] = d
	for note in notes:
		for word in str(note).split(" ", false):
			var bare := word.rstrip(".,:;!?)").trim_suffix("'s")
			if by_name.has(bare):
				return AbilityIcons.splash(by_name[bare])
	return AbilityIcons.splash(by_name["Vesper"]) if by_name.has("Vesper") else null


# --------------------------------------------------------- the Voyager

func _build_plate() -> void:
	_plate.name = "NamePlate"
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := DarkRelay.card_style(DarkRelay.LAMP, DarkRelay.SP_2)
	box.content_margin_left = 26
	box.content_margin_right = 26
	box.bg_color = Color("0B1120", 0.86)
	_plate.add_theme_stylebox_override("panel", box)
	add_child(_plate)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", DarkRelay.SP_4)
	_plate.add_child(row)
	for pair: Array in [[_who, _what, HORIZONTAL_ALIGNMENT_LEFT], [_matches, _mastery, HORIZONTAL_ALIGNMENT_RIGHT]]:
		var col := VBoxContainer.new()
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", 0)
		if pair[2] == HORIZONTAL_ALIGNMENT_LEFT:
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		for l: Label in [pair[0], pair[1]]:
			l.horizontal_alignment = pair[2]
			if pair[2] == HORIZONTAL_ALIGNMENT_LEFT:
				l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			col.add_child(l)


## Names the Voyager on the pedestal. `yours`: it is the one you play most, in
## `matches` matches (0: not known).
func show_voyager(d: ChampionData, skin: String, yours: bool, matches: int, state: Dictionary) -> void:
	_plate.visible = d != null
	if d == null:
		return
	var look: String = VoyagerSkins.entry(AccountProgress.voyager_id(d), skin).get("name", "")
	_who.text = look if look != "" else d.display_name
	var of := "%s, " % d.display_name if look != "" else ""
	_what.text = of + "Your Most-Played Voyager" if yours else "Featured Voyager, %s" % d.champion_class
	_matches.visible = yours and matches > 0
	_matches.text = "%s Match%s" % [PostGameScreen.fmt(matches), "" if matches == 1 else "es"]
	var rank := ProfileScreen.mastery_rank(state, AccountProgress.voyager_id(d)) if yours and not state.get("no_level", false) else 0
	_mastery.visible = rank > 0
	_mastery.text = "Mastery %d" % rank
	_named = d.display_name


## The Voyager on the plate (for tests).
func named() -> String:
	return _named


# -------------------------------------------------------------- season

func _build_season() -> void:
	_season.name = "SeasonPanel"
	_season.tooltip_text = "Your Season And Missions"
	_season.hide()
	_card(_season, season_pressed)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", DarkRelay.SP_1)
	_room(_season, 20, 14).add_child(col)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_season_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_season_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(_season_title)
	_season_time.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(_season_time)
	col.add_child(head)
	_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rows.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rows.alignment = BoxContainer.ALIGNMENT_END
	_rows.add_theme_constant_override("separation", 6)
	col.add_child(_rows)


## The season's next reward and the missions closest to done. Hidden while the
## account has neither.
func show_state(state: Dictionary) -> void:
	_state = state
	AccountPage._free_children(_rows)
	var season = state.get("season")
	var left := _goals
	if season is Dictionary:
		_season_title.text = season.name
		_season_time.text = _time_left(float(season.ends))
		var tier := int(season.tier)
		if tier < int(season.tiers):
			var need := int(season.tier_xp)
			_goal("Tier %d, Next: %s" % [tier, _next_reward(season)], int(season.xp) - tier * need, need, DarkRelay.LAMP)
		else:
			_goal("Every Tier Done", 1, 1, DarkRelay.LAMP)
		left -= 1
	else:
		_season_title.text = "Missions"
		_season_time.text = ""
	var open := open_missions(state)
	for m: Dictionary in open.slice(0, left):
		_goal(m.text, int(m.progress), int(m.goal), DarkRelay.UI_LINE)
	if open.is_empty() and state.get("missions") is Dictionary and left > 0:
		_rows.add_child(DarkRelay.label("Every Mission Is Done. New Ones Come Tomorrow.", DarkRelay.FS_BODY, DarkRelay.TEXT_2))
	_season.visible = _rows.get_child_count() > 0


## Today's and this week's unfinished missions, the ones closest to done first.
static func open_missions(state: Dictionary) -> Array:
	var missions = state.get("missions")
	if not missions is Dictionary:
		return []
	var open: Array = (missions.get("daily", []) + missions.get("weekly", [])).filter(func(m: Dictionary) -> bool: return not m.done)
	var order := range(open.size())
	order.sort_custom(func(a: int, b: int) -> bool:
		var x := float(open[a].progress) / maxf(1.0, float(open[a].goal))
		var y := float(open[b].progress) / maxf(1.0, float(open[b].goal))
		return a < b if is_equal_approx(x, y) else x > y)
	return order.map(func(i: int) -> Dictionary: return open[i])


static func _next_reward(season: Dictionary) -> String:
	for reward: Dictionary in season.get("rewards", []):
		if int(reward.tier) == int(season.tier) + 1:
			if reward.kind == "credits":
				return "%d Credits" % int(reward.credits)
			var named := Cosmetics.item_name(reward.kind, reward.get("id", ""))
			return "%s %s" % [named, Cosmetics.KIND_NAMES.get(reward.kind, "")] if named != "" else "A Reward"
	return "Tier %d" % (int(season.tier) + 1)


static func _time_left(ends: float) -> String:
	var days := ceili((ends - Time.get_unix_time_from_system()) / 86400.0)
	return "%d Days Left" % days if days > 1 else "Last Day" if days == 1 else ""


func _goal(text: String, have: int, need: int, color: Color) -> void:
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 2)
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var words := DarkRelay.label(text, DarkRelay.FS_BODY)
	words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(words)
	line.add_child(DarkRelay.label("%s / %s" % [PostGameScreen.fmt(have), PostGameScreen.fmt(need)], DarkRelay.FS_BODY, DarkRelay.TEXT_2))
	box.add_child(line)
	var bar := ProgressBar.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.show_percentage = false
	bar.custom_minimum_size.y = 12
	bar.max_value = maxi(need, 1)
	bar.step = 0.0
	bar.value = have
	bar.add_theme_stylebox_override("background", ShipBox.make(&"bar"))
	var fill := ShipBox.make(&"fill")
	fill.draw_inset = 3.0
	fill.modulate = color.lightened(0.2)
	bar.add_theme_stylebox_override("fill", fill)
	box.add_child(bar)
	_rows.add_child(box)


# -------------------------------------------------------------- layout

func _fit() -> void:
	var k := MenuTopBar.grade(get_viewport_rect().size)
	var edge := roundf(lerpf(20.0, 32.0, k))
	# Room under the panels for the version line.
	var floor_y := size.y - lerpf(34.0, 40.0, k)
	_picture.custom_minimum_size.x = roundf(lerpf(118.0, 230.0, k))
	_headline.add_theme_font_size_override("font_size", roundi(lerpf(17.0, 24.0, k)))
	_story.add_theme_font_size_override("font_size", roundi(lerpf(14.0, 16.0, k)))
	_news.size = Vector2(lerpf(400.0, 594.0, k), lerpf(168.0, 228.0, k)).round()
	_news.position = Vector2(edge, floor_y - _news.size.y)
	_who.add_theme_font_size_override("font_size", roundi(lerpf(21.0, 30.0, k)))
	for l: Label in [_what, _matches, _mastery]:
		l.add_theme_font_size_override("font_size", roundi(lerpf(13.0, 16.0, k)))
	var plate := Vector2(lerpf(380.0, 528.0, k), lerpf(66.0, 84.0, k)).round()
	_plate.custom_minimum_size = plate
	_plate.size = plate
	_plate.position = Vector2(roundf((size.x - plate.x) * 0.5), floor_y - plate.y)
	_season.size = Vector2(lerpf(400.0, 594.0, k), lerpf(176.0, 200.0, k)).round()
	_season.position = Vector2(size.x - edge - _season.size.x, floor_y - _season.size.y)
	_season_title.add_theme_font_size_override("font_size", roundi(lerpf(18.0, 24.0, k)))
