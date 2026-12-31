class_name CupPage
extends PanelContainer
## The Relay Spectator's Delta Cup page: every match of the Cup by round, with
## its planned start, teams and score, and Watch Live on the ones being played.
## It reads core/event_feed.gd. The caster types the tournament page's address
## and the caster code here once; without the code the list still shows, but the
## matches can't be opened. It opens on the round being played and follows it
## until the caster picks another.

## Watch Live was clicked: `to` is EventFeed.way_in's {host, port, password}.
signal watch(to: Dictionary, title: String)
signal standings
## A line for the home screen's status bar.
signal said(text: String, bad: bool)
## The rows were rebuilt.
signal redrawn

const TABS := {"Round 1": ["S1R1"], "Round 2": ["S1R2"], "Round 3": ["S1R3"], "Round 4": ["S1R4"],
	"Play-In And Upper": ["PI", "US", "UF"], "Lower Bracket": ["LR", "LS", "LF"], "Grand Final": ["GF"]}
const TITLE := "Delta Cup"
const THUMB := 52.0

var rows := VBoxContainer.new()

var _feed: EventFeed
var _note := DarkRelay.label("", DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
var _show: Button
var _form := VBoxContainer.new()
var _address := LineEdit.new()
var _code := LineEdit.new()
var _tabs := HFlowContainer.new()
var _empty := DarkRelay.label("", DarkRelay.FS_BODY, DarkRelay.TEXT_2)
## The tab the caster picked, or "" to follow the round being played.
var _picked := ""
var _drawn := ""


func _init(feed: EventFeed) -> void:
	_feed = feed
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var box := DarkRelay.window_style()
	box.set_content_margin_all(DarkRelay.SP_4)
	add_theme_stylebox_override("panel", box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DarkRelay.SP_3)
	add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", DarkRelay.SP_4)
	_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(_note)
	_show = _button("Show Standings", standings.emit)
	head.add_child(_show)
	head.add_child(_button("Set Up", func() -> void: set_up(not _form.visible)))
	col.add_child(head)
	_build_form()
	col.add_child(_form)
	_tabs.add_theme_constant_override("h_separation", DarkRelay.SP_2)
	_tabs.add_theme_constant_override("v_separation", DarkRelay.SP_2)
	for tab in TABS:
		var b := _button(tab, _pick.bind(tab))
		b.toggle_mode = true
		_tabs.add_child(b)
	col.add_child(_tabs)
	_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_empty)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", DarkRelay.SP_2)
	scroll.add_child(rows)
	col.add_child(scroll)
	_form.visible = _feed.address == ""


func _ready() -> void:
	_feed.changed.connect(refresh)
	refresh()


func _build_form() -> void:
	_form.add_theme_constant_override("separation", DarkRelay.SP_2)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DarkRelay.SP_2)
	_address.placeholder_text = "The Cup Page's Address"
	_address.text = _feed.address
	_address.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_address.text_changed.connect(_on_address_typed)
	_code.placeholder_text = "Caster Code"
	_code.text = _feed.code
	_code.secret = true
	_code.custom_minimum_size.x = 260.0
	for field: LineEdit in [_address, _code]:
		field.text_submitted.connect(func(_text: String) -> void: _use())
		row.add_child(field)
	row.add_child(_button("Use This Page", _use))
	_form.add_child(row)
	var help := DarkRelay.label("The Cup's referee gives you both. You type them once: this computer keeps them. Don't show this row on stream.",
		DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_form.add_child(help)


## Opens or closes the address and code row.
func set_up(on: bool) -> void:
	_form.visible = on
	if on:
		_address.text = _feed.address
		_code.text = _feed.code
		_address.grab_focus()


## The code belongs to the page it was typed for: another page never gets it.
func _on_address_typed(text: String) -> void:
	var same := EventFeed.clean_address(text) == _feed.address
	if not same and _code.text == _feed.code:
		_code.text = ""
	elif same and _code.text == "":
		_code.text = _feed.code


func _use() -> void:
	if not _feed.set_address(_address.text, _code.text):
		said.emit("That isn't a web address. It looks like bracket.example.org.", true)
		return
	said.emit("", false)
	_picked = ""
	_address.text = _feed.address
	set_up(_feed.address == "")


func _pick(tab: String) -> void:
	_picked = tab
	refresh()


## Redraws from the feed. Rebuilding unchanged rows would drop the keyboard
## focus and hover.
func refresh() -> void:
	var page := _feed.data
	_note.text = note()
	_note.add_theme_color_override("font_color", DarkRelay.WARN if _feed.code_refused else DarkRelay.TEXT_2)
	_show.disabled = not _feed.has_event()
	var list := matches(page)
	var tab := _picked if _picked != "" else current_tab(list)
	_tabs.visible = not list.is_empty()
	for b: Button in _tabs.get_children():
		b.set_pressed_no_signal(b.text == tab)
	_empty.text = _empty_text(page) if list.is_empty() else ""
	_empty.visible = _empty.text != ""
	var shown := list.filter(func(m: Dictionary) -> bool: return tab_of(str(m.id)) == tab)
	var key := JSON.stringify([shown, shown.map(func(m: Dictionary) -> Dictionary: return _feed.way_in(str(m.id))),
		shown.map(func(m: Dictionary) -> Array: return teams(page, m)), _feed.casting()])
	if key == _drawn:
		return
	_drawn = key
	for c in rows.get_children():
		rows.remove_child(c)
		c.queue_free()
	var timed := shown.any(func(m: Dictionary) -> bool: return str(m.get("clock", "")) != "")
	var day := ""
	for m in shown:
		if str(m.get("day", "")) != day:
			day = str(m.get("day", ""))
			if day != "":
				rows.add_child(DarkRelay.title_label(day, DarkRelay.FS_BODY, DarkRelay.TEXT_2))
		rows.add_child(_row(m, timed))
	redrawn.emit()


func note() -> String:
	if _feed.address == "":
		return "Type the Cup page's address and your caster code once"
	if _feed.code_refused:
		return "The caster code wasn't accepted. Click Set Up and type it again"
	if _feed.data.is_empty():
		return _feed.note
	var how := "Watch Live needs no password" if _feed.casting() \
			else "Add your caster code in Set Up to watch matches" if _feed.code == "" else "This page isn't giving out matches to casters yet"
	if _feed.code != "" and _feed.in_the_open():
		how += " · This address isn't encrypted"
	return how if _feed.note == TITLE else _feed.note + " · " + how


func _empty_text(page: Dictionary) -> String:
	if page.is_empty():
		return ""
	return "No tournament is set up on that page yet." if str(page.get("event", "")) == "" \
			else "That Cup page is an older version and doesn't list its matches."


## `timed` keeps a column for the planned starts.
func _row(m: Dictionary, timed: bool) -> Control:
	var id := str(m.id)
	var live: bool = m.status == "live"
	var done: bool = m.status == "done"
	var well := PanelContainer.new()
	var box := DarkRelay.inset_style()
	box.set_content_margin_all(DarkRelay.SP_2)
	if live:
		box.bg_color = DarkRelay.INSET.lerp(DarkRelay.UI_LINE, 0.16)
		box.border_color = DarkRelay.UI_LINE
	well.add_theme_stylebox_override("panel", box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DarkRelay.SP_4)
	well.add_child(row)
	var clock := DarkRelay.label(str(m.get("clock", "")), DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	clock.custom_minimum_size.x = 92.0
	clock.visible = timed
	row.add_child(clock)
	var pic := TextureRect.new()
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.custom_minimum_size = Vector2(THUMB, THUMB)
	if str(m.map) in MatchSetup.MAPS:
		pic.texture = load("res://art/minimap/%s.png" % m.map)
	row.add_child(pic)
	var text := VBoxContainer.new()
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", DarkRelay.SP_1)
	var names := teams(_feed.data, m)
	var title := DarkRelay.title_label(" vs ".join(names), DarkRelay.FS_SUB, DarkRelay.TEXT_2 if done else DarkRelay.SIGNAL)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	text.add_child(title)
	var caption := "%s · %s" % [match_title(id), MatchSetup.map_title(str(m.map))]
	if int(m.series) > 1:
		caption += " · Best Of %d" % int(m.series) + (", Game %d" % int(m.game) if live else "")
	var to := _feed.way_in(id)
	if not to.is_empty():
		caption += " · %s:%d" % [to.host, int(to.port)]
	var under := DarkRelay.label(caption, DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	under.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	text.add_child(under)
	row.add_child(text)
	row.add_child(DarkRelay.label(score(m), DarkRelay.FS_SUB, DarkRelay.TEXT_2 if done else null))
	var b := _button("Watch Live", watch.emit.bind(to, "%s, %s" % [match_title(id), title.text]))
	b.custom_minimum_size.x = 140.0
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.set_meta("ready", not to.is_empty())
	b.disabled = to.is_empty()
	if to.is_empty() and live:
		b.tooltip_text = "Add your caster code in Set Up first." if not _feed.casting() else "This match's server isn't up yet."
	if live:
		DarkRelay.make_primary(b)
	else:
		# Keeps the scores in one column.
		b.modulate.a = 0.0
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(b)
	return well


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(110.0, DarkRelay.H_MD)
	b.pressed.connect(action)
	return b


# ------------------------------------------------------------- reading it

## The page's matches, in playing order, without rows this version can't read.
static func matches(page: Dictionary) -> Array:
	var list = page.get("schedule")
	return list.filter(func(m: Variant) -> bool: return m is Dictionary and m.get("teams") is Array and m.get("wins") is Array \
			and m.has_all(["id", "map", "series", "status", "game"]) and tab_of(str(m.id)) != "") if list is Array else []


static func tab_of(id: String) -> String:
	for tab in TABS:
		for start in TABS[tab]:
			if id.begins_with(start):
				return tab
	return ""


## The first round being played, else the next to play, else the last.
static func current_tab(list: Array) -> String:
	for status in ["live", "ready", "waiting"]:
		for m in list:
			if m.status == status:
				return tab_of(str(m.id))
	return tab_of(str(list.back().id)) if not list.is_empty() else ""


static func match_title(id: String) -> String:
	return "Round %s, Lobby %s" % [id[3], id.substr(4)] if id.begins_with("S1R") and id.length() > 4 else str(EventFeed.MATCHES.get(id, id))


## The teams' names, or what they come from while not known.
static func teams(page: Dictionary, m: Dictionary) -> Array:
	var id := str(m.id)
	var names: Array = m.teams.map(func(n: Variant) -> String: return str(n))
	if id in EventFeed.MATCHES:
		if names.is_empty() or "" in names:
			names = EventFeed.sides(page, id)
		for i in names.size():
			if names[i] == "":
				names[i] = EventFeed.SLOTS[id][mini(i, 1)]
	elif names.is_empty() or "" in names:
		names = ["Teams Set By The Standings"]
	return names


## "Live, 1 to 0", "Nova Nine won 2 to 1", "Not started".
static func score(m: Dictionary) -> String:
	var wins := " to ".join(m.wins.map(func(n: Variant) -> String: return str(int(n)))) if int(m.series) > 1 else ""
	match str(m.status):
		"live":
			return "Live" + (", " + wins if wins != "" else "")
		"done":
			var won := str(m.get("winner", ""))
			var tally: Array = m.wins.map(func(n: Variant) -> int: return int(n))
			tally.sort()
			tally.reverse()
			return ("%s Won" % won if won != "" else "Finished") + (" %d To %d" % [tally[0], tally[1]] if wins != "" and tally.size() == 2 else "")
	return "Not Started"
