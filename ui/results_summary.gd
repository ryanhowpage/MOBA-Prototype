class_name ResultsSummary
extends Control
## The first tab of the results, over the whole window: a Voyager stands in
## the match scene (visuals/results_stage.gd) with what it did counting up
## beside it, the account's level, mastery and season fill on the right, and
## every player stands along the bottom. Clicking a player opens the
## scoreboard; a click anywhere else skips the counting.
##
## The one in front is the MVP after a win and for spectators, and the player
## after a loss. PostGameScreen owns it and passes on everything the account
## service says.

## A new skin's row was clicked.
signal skin_pressed(skin: String)

## Design size: everything scales with the window from here, and a small
## window gets a tighter layout instead of tiny words.
const WIDE := Vector2(1920, 1080)
const TIGHT := Vector2(1600, 900)
const READABLE := 0.8
const SIDE := 54.0
const PANEL_W := 476.0
const STRIP_H := 84.0
## Seconds: when the numbers start, how long each counts, when the bars start
## filling (after the account answered) and how long each takes.
const COUNT_FROM := 0.7
const COUNT := 1.1
const BAR_FROM := 0.4
const BAR := 1.0
const BARS := [DarkRelay.UI_LINE, DarkRelay.GOLD, DarkRelay.LAMP]

var screen: PostGameScreen
var stage: ResultsStage = null
## The row of the one in front, and whether that is the player after a loss.
var lead := {}
var _t := 0.0
## Seconds since the account's answer, and what fills: see _bars_of().
var _bar_t := 0.0
var _bars: Array = []
var _skins: Array = []
var _s := 1.0
var _size := WIDE
var _mouse := Vector2(-1, -1)
var _cells: Array = []  ## [Rect2 in design units, row]
var _tabs := HBoxContainer.new()
var _skin_row: Button = null
var _flat := false
var _digits := RegEx.create_from_string("[\\d,]+(\\.\\d+)?")


## Who stands in front of these results.
static func lead_of(rows: Array, winner: int, my_team: int, me_id: int) -> Dictionary:
	if winner != my_team:
		for r: Dictionary in rows:
			if int(r.id) == me_id:
				return r
	var mvp := MatchStats.mvp_of(rows)
	return mvp if not mvp.is_empty() or rows.is_empty() else rows[0]


func _init() -> void:
	name = "ResultsSummary"
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = DarkRelay.ui_theme()
	_tabs.name = "ResultsTabs"
	_tabs.add_theme_constant_override("separation", DarkRelay.SP_3)
	add_child(_tabs)
	mouse_exited.connect(func() -> void: _mouse = Vector2(-1, -1))


func _ready() -> void:
	lead = lead_of(screen.rows, screen.winner_team, screen.my_team, screen.me_id)
	stage = ResultsStage.make(screen.rows, lead)
	_flat = stage == null
	if stage != null:
		add_child(stage)
	show_tabs()
	visibility_changed.connect(_follow_visibility)
	_follow_visibility()


## The scene runs only while this tab is the open one: the Top Plays need the
## camera. Holding Tab for the scoreboard leaves it running.
func _follow_visibility() -> void:
	if stage == null:
		return
	if visible:
		stage.open()
	else:
		stage.close()


## The tabs on top: this one and the ones of the window.
func show_tabs() -> void:
	for c in _tabs.get_children():
		_tabs.remove_child(c)
		c.queue_free()
	for tab: String in ["Summary", "Scoreboard", "Gold", "Top Plays"]:
		if tab != "Summary" and not screen.tab_names().has(tab):
			continue
		var b := Button.new()
		b.name = tab.replace(" ", "")
		b.text = tab
		b.toggle_mode = true
		b.set_pressed_no_signal(tab == "Summary")
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 19)
		b.custom_minimum_size = Vector2(150, 46)
		b.pressed.connect(func() -> void:
			b.set_pressed_no_signal(tab == "Summary")
			if tab != "Summary":
				screen.open_tab(tab))
		_tabs.add_child(b)


## What the match paid, once the account service has it.
func show_account(last: Dictionary, state: Dictionary) -> void:
	_bars = bars_of(last, state)
	_skins = new_skins(last, state)
	_bar_t = 0.0
	if _skins.is_empty() or _skin_row != null:
		return
	_skin_row = Button.new()
	_skin_row.name = "NewSkin"
	_skin_row.focus_mode = Control.FOCUS_NONE
	_skin_row.tooltip_text = "See %s in its place." % VoyagerSkins.skin_name(_skins[0])
	_skin_row.hide()
	_skin_row.pressed.connect(func() -> void: skin_pressed.emit(_skins[0]))
	add_child(_skin_row)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	row.add_theme_constant_override("separation", DarkRelay.SP_3)
	_skin_row.add_child(row)
	var art := TextureRect.new()
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.texture = load(SkinStage.card_path(_skins[0]))
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.custom_minimum_size = Vector2(114, 64)
	row.add_child(art)
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 0)
	words.add_child(DarkRelay.label("New Skin: %s" % VoyagerSkins.skin_name(_skins[0]), 18, DarkRelay.SIGNAL))
	words.add_child(DarkRelay.label("Click To See It" if _skins.size() == 1 else "Click To See It, And %d More In Your Collection" % (_skins.size() - 1), 15, DarkRelay.UI_LINE))
	row.add_child(words)


## The bars that fill: {"name", "was" (the name before a step up), "from",
## "to", "up", "gain", "won" (what the step gave)}.
static func bars_of(last: Dictionary, state: Dictionary) -> Array:
	var out := []
	var xp := int(last.get("xp", 0))
	if not state.get("no_level", false) or last.has("level"):
		var level := int(last.get("level", state.get("level", 1)))
		var before := int(last.get("level_before", level))
		var won := PackedStringArray()
		if last.get("keys", 0) > 0:
			won.append("+" + ProfileChip.keys_text(int(last.keys)))
		if last.get("credits", 0) > 0:
			won.append("+%d Credits" % last.credits)
		out.append(_bar("Level %d", before, level, float(state.get("into", 0)), float(state.get("need", 1)), xp, won))
	var rules = state.get("mastery")
	var earned: Dictionary = last.get("mastery", {})
	var id: String = last.get("voyager", "")
	if rules is Dictionary and not earned.is_empty() and id != "":
		var rank := int(earned.get("rank", 0))
		var before := int(earned.get("rank_before", rank))
		# Missions pay the account and the season, not the Voyager.
		var gain := 0
		for part: Dictionary in last.get("parts", []):
			gain += int(part.xp) if part.what != "missions" else 0
		var floor_xp := float(rules.ranks[rank - 1]) if rank > 0 else 0.0
		var top: bool = rank >= rules.ranks.size()
		var need := 1.0 if top else float(rules.ranks[rank]) - floor_xp
		var into := 1.0 if top else float(earned.get("xp", 0)) - floor_xp
		var won := PackedStringArray()
		for r in range(before + 1, rank + 1):
			var what := ProfileScreen.mastery_reward(rules, r, id)
			if what != "":
				won.append(what)
		out.append(_bar(voyager_name(id) + ", Mastery %d", before, rank, into, need, gain, won))
	var season = state.get("season")
	var passed = last.get("season")
	if season is Dictionary and passed is Dictionary and not passed.is_empty():
		var tier := int(passed.get("tier", 0))
		var need := float(season.get("tier_xp", 1))
		var full: bool = tier >= int(season.get("tiers", 0))
		var won := PackedStringArray()
		for reward: Dictionary in passed.get("rewards", []):
			won.append(KillFeed.title_case(ProfileScreen.reward_name(reward)))
		if passed.get("bonus", 0) > 0:
			won.append("+%d Credits" % passed.bonus)
		for done in last.get("missions", []):
			won.append("%s: Done" % KillFeed.title_case(str(done).trim_suffix(".")))
		out.append(_bar("Season Tier %d", int(passed.get("tier_before", tier)), tier, need if full else fposmod(float(season.get("xp", 0)), need), need, xp, won))
	return out


static func _bar(title: String, before: int, now: int, into: float, need: float, gain: int, won: PackedStringArray) -> Dictionary:
	need = maxf(need, 1.0)
	var to := clampf(into / need, 0.0, 1.0)
	var from := (into - gain) / need
	return {"was": title % before, "name": title % now, "up": now > before, "to": to,
		"from": clampf(from + 1.0 if now > before else from, 0.0, 1.0), "gain": gain, "won": ", ".join(won)}


## The skins this match opened: from the season, a chapter, or reaching the
## mastery that gives a Voyager's basic skins.
static func new_skins(last: Dictionary, state: Dictionary) -> Array:
	var out := []
	var given: Array = last.get("season", {}).get("rewards", []).duplicate() if last.get("season") is Dictionary else []
	for chapter in last.get("chapters", []) if last.get("chapters") is Array else []:
		given.append(chapter.reward)
	for reward: Dictionary in given:
		if reward.get("kind", "") == "skin":
			out.append(str(reward.id))
	var earned: Dictionary = last.get("mastery", {})
	var at := int(state.mastery.skin_rank) if state.get("mastery") is Dictionary else 0
	if at > 0 and int(earned.get("rank_before", 0)) < at and int(earned.get("rank", 0)) >= at:
		for skin: String in AccountProgress.skins_of(state, str(last.get("voyager", ""))):
			if int(VoyagerSkins.catalog()[skin].get("tier", 0)) == 0 and not skin in state.skins.get("season_only", []) and not skin in state.skins.get("later", []):
				out.append(skin)
	return out.filter(func(skin: String) -> bool: return VoyagerSkins.catalog().has(skin))


static func voyager_name(id: String) -> String:
	var d := PostGameScreen._voyager("res://data/%s.tres" % id)
	return d.display_name if d != null else id.capitalize()


## Called by the screen whenever it lays itself out. `view` is the window.
func fit(view: Vector2) -> void:
	size = view
	var big := minf(view.x / WIDE.x, view.y / WIDE.y)
	var small := minf(view.x / TIGHT.x, view.y / TIGHT.y)
	_s = clampf(READABLE, big, maxf(big, small))
	_size = view / _s
	_tabs.scale = Vector2.ONE * _s
	_tabs.size = _tabs.get_combined_minimum_size()
	_tabs.position = Vector2((_size.x - _tabs.size.x) * 0.5, 42) * _s
	if _skin_row != null:
		var p := _panel_rect()
		_skin_row.scale = Vector2.ONE * _s
		_skin_row.size = Vector2(p.size.x - 56.0, 84.0)
		_skin_row.position = Vector2(p.position.x + 28.0, p.end.y - 112.0) * _s


func view_scale() -> float:
	return _s


## Where the footer starts, in pixels: the screen puts its buttons there.
func foot() -> Rect2:
	return Rect2(SIDE, _size.y - 92.0, _size.x - SIDE * 2.0, 54.0)


func is_counting() -> bool:
	return _t < _count_end() or (not _bars.is_empty() and _bar_t < _bars_end())


## Jumps to the final numbers.
func skip() -> void:
	_t = maxf(_t, _count_end())
	_bar_t = maxf(_bar_t, _bars_end())


func _count_end() -> float:
	return COUNT_FROM + COUNT + 0.5


func _bars_end() -> float:
	return BAR_FROM + BAR * _bars.size() + 0.4


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	var delta := minf(_delta / maxf(Engine.time_scale, 0.01), 0.1)
	_t += delta
	if not _bars.is_empty():
		_bar_t += delta
	if _skin_row != null:
		_skin_row.visible = _bar_t >= _bars_end()
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_mouse = event.position / _s
		mouse_default_cursor_shape = Control.CURSOR_ARROW if _cell_at(_mouse).is_empty() else Control.CURSOR_POINTING_HAND
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if not _cell_at(event.position / _s).is_empty():
			screen.open_tab("Scoreboard")
		else:
			skip()


func _cell_at(at: Vector2) -> Dictionary:
	for c in _cells:
		if (c[0] as Rect2).has_point(at):
			return c[1]
	return {}


func _get_tooltip(at: Vector2) -> String:
	var r := _cell_at(at / _s)
	return "" if r.is_empty() else PostGameScreen.breakdown(r)


func _make_custom_tooltip(text: String) -> Object:
	return DarkRelay.tooltip(text)


# ---------------------------------------------------------------- drawing

func _text(font: Font, at: Vector2, text: String, fs: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	draw_string_outline(font, at, text, align, w, fs, 6, Color(DarkRelay.VOID, 0.55 * col.a), TextServer.JUSTIFICATION_NONE, TextServer.DIRECTION_AUTO, TextServer.ORIENTATION_HORIZONTAL, _s)
	draw_string(font, at, text, align, w, fs, col, TextServer.JUSTIFICATION_NONE, TextServer.DIRECTION_AUTO, TextServer.ORIENTATION_HORIZONTAL, _s)


## The biggest size up to `fs` that fits `text` in `room`.
func _fits(font: Font, text: String, fs: int, room: float) -> int:
	while fs > 11 and PostGameScreen._text_w(font, text, fs) > room:
		fs -= 1
	return fs


## 0 to 1 as something that starts at `from` seconds comes in.
func _in(from: float) -> float:
	return ease(clampf((_t - from) / 0.45, 0.0, 1.0), 0.35)


## Every number in `text` at `k` of its way up from zero.
func count_up(text: String, k: float) -> String:
	if k >= 1.0:
		return text
	var out := ""
	var at := 0
	for m in _digits.search_all(text):
		var v := m.get_string().replace(",", "").to_float() * k
		out += text.substr(at, m.get_start() - at) + ("%.1f" % v if "." in m.get_string() else PostGameScreen.fmt(floorf(v)))
		at = m.get_end()
	return out + text.substr(at)


func _count_at(i: int) -> float:
	return ease(clampf((_t - COUNT_FROM - 0.15 * i) / COUNT, 0.0, 1.0), 0.3)


func _panel_rect() -> Rect2:
	var h := 76.0
	if screen.ranked_text != "":
		h += 56.0
	if not _bars.is_empty():
		h += 90.0 * _bars.size()
	elif screen._xp_phase != "":
		h += 48.0
	if not _skins.is_empty():
		h += 100.0
	return Rect2(_size.x - SIDE + 10.0 - PANEL_W, 138.0, PANEL_W, h + 12.0)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * _s)
	if _flat:
		_draw_flat()
	var w := _size.x
	var h := _size.y
	var dark := Color(0.024, 0.035, 0.07)
	_shade(Rect2(0, 0, w * 0.44, h), Color(dark, 0.84), Color(dark, 0.0), false)
	_shade(Rect2(0, h - 330.0, w, 330.0), Color(dark, 0.0), Color(dark, 0.92), true)
	_shade(Rect2(0, 0, w, 130.0), Color(dark, 0.5), Color(dark, 0.0), true)
	_draw_result()
	_draw_lead()
	if screen._xp_phase != "" or screen.ranked_text != "":
		_draw_account()
	_draw_players()
	var line: Array = screen.foot_line()
	var foot_at := foot()
	_text(DarkRelay.ui_font(), Vector2(SIDE - 10.0, foot_at.position.y + 34.0), line[0], 17, line[1])
	draw_set_transform(Vector2.ZERO)


func _shade(r: Rect2, a: Color, b: Color, down: bool) -> void:
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([a, a, b, b] if down else [a, b, b, a]))


## No scene to show: the Voyager's own art.
func _draw_flat() -> void:
	draw_rect(Rect2(Vector2.ZERO, _size), DarkRelay.VOID)
	var d := PostGameScreen._voyager(str(lead.get("champion", "")))
	var art: Texture2D = AbilityIcons.splash(d) if d != null else null
	if art != null:
		var k := maxf(_size.x / art.get_width(), _size.y / art.get_height())
		var full := art.get_size() * k
		draw_texture_rect(art, Rect2((_size - full) * 0.5, full), false, Color(0.8, 0.8, 0.86))


## The result, and each team's kills.
func _draw_result() -> void:
	var look := screen.result_look()
	var a := _in(0.0)
	_text(DarkRelay.ui_font(600), Vector2(SIDE, 66), "%s, %s" % [screen.map_name, PostGameScreen.clock(screen.match_seconds)], 18, Color(DarkRelay.SIGNAL, 0.85 * a))
	var big := DarkRelay.display_font(true)
	_text(big, Vector2(SIDE - 3.0 - 30.0 * (1.0 - a), 156), look[0], _fits(big, look[0], 96, 560.0), Color(look[1], a))
	var x := SIDE
	for t: int in screen._team_ids():
		var kills := 0
		for r in screen.rows:
			if int(r.team) == t:
				kills += int(r.kills)
		var col := Game.team_color(t).lightened(0.3)
		var n := str(kills)
		_text(big, Vector2(x, 222), count_up(n, _count_at(0)), 42, Color(col, a))
		x += PostGameScreen._text_w(big, n, 42) + 14.0
		var who := Game.team_name(t)
		_text(DarkRelay.ui_font(600), Vector2(x, 217), who, 18, Color(DarkRelay.SIGNAL, a))
		x += PostGameScreen._text_w(DarkRelay.ui_font(600), who, 18) + 24.0


## The one in front: name, K / D / A and the three things it did best.
func _draw_lead() -> void:
	if lead.is_empty():
		return
	var top := minf(326.0, _size.y - 218.0 - 424.0)
	var a := _in(0.35)
	var head := DarkRelay.display_font(true)
	var x := SIDE - 24.0 * (1.0 - a)
	var tag := ["MVP", DarkRelay.GOLD] if lead.get("mvp", false) else ["ACE", PostGameScreen.COL_ACE] if lead.get("ace", false) else []
	if not tag.is_empty():
		var chip := Rect2(x, top, 62, 30)
		draw_style_box(_outline(Color(tag[1], a)), chip)
		_text(DarkRelay.ui_font(700), chip.position + Vector2(0, 21), tag[0], 16, Color(tag[1], a), HORIZONTAL_ALIGNMENT_CENTER, chip.size.x)
	var d := PostGameScreen._voyager(str(lead.get("champion", "")))
	var title: String = d.display_name if d != null else str(lead.name)
	_text(head, Vector2(x, top + 84.0), title, _fits(head, title, 52, 440.0), Color(Color.WHITE, a))
	var under := PackedStringArray()
	if str(lead.name) != title:
		under.append(str(lead.name))
	if screen._is_me(lead):
		if under.is_empty():
			under.append("You")
		else:
			under[0] += " (You)"
	if d != null and d.title != "":
		under.append(d.title)
	_text(DarkRelay.ui_font(600), Vector2(x, top + 117.0), ", ".join(under), 19, Color(DarkRelay.SIGNAL, 0.9 * a))
	_text(head, Vector2(x, top + 164.0), count_up(_kda(lead), _count_at(0)), 36, Color(Color.WHITE, a))
	var y := top + 186.0
	var i := 0
	for m in MatchStats.top_reasons(lead, 3):
		var b := _in(0.6 + 0.15 * i)
		var r := Rect2(SIDE - 24.0 * (1.0 - b), y, 440, 62)
		_box(&"inset", r, b)
		_text(DarkRelay.ui_font(600), r.position + Vector2(20, 38), PostGameScreen.REASONS.get(m, m), 18, Color(DarkRelay.SIGNAL, b))
		_text(head, r.position + Vector2(20, 42), count_up(screen._reason_value(lead, m), _count_at(i + 1)), 32, Color(DarkRelay.GOLD, b), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 40.0)
		y += 72.0
		i += 1


func _outline(col: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(DarkRelay.VOID, 0.7 * col.a)
	box.border_color = col
	box.set_border_width_all(1)
	box.set_corner_radius_all(4)
	return box


## A part of the ship panel style. The glass stays dark enough to read on.
func _box(part: StringName, r: Rect2, a := 1.0) -> void:
	if part == &"inset":
		draw_rect(r.grow(-2.0), Color(DarkRelay.VOID, 0.6 * a))
	ShipBox.draw_part(get_canvas_item(), part, r, Color(1, 1, 1, a))


## Level, mastery and season, each filling after the one before it.
func _draw_account() -> void:
	var a := _in(0.5)
	var p := _panel_rect()
	var box := DarkRelay.window_style()
	box.modulate.a = a
	draw_style_box(box, p)
	var head := DarkRelay.display_font(true)
	var x := p.position.x + 28.0
	var room := p.size.x - 56.0
	var y := p.position.y + 44.0
	_text(head, Vector2(x, y), "Your Match", 24, Color(DarkRelay.SIGNAL, a))
	ShipBox.draw_part(get_canvas_item(), &"divider", Rect2(x, y + 12.0, room, 8), Color(1, 1, 1, a))
	y += 32.0
	if screen.ranked_text != "":
		_text(DarkRelay.ui_font(700), Vector2(x, y + 24.0), screen.ranked_text, _fits(DarkRelay.ui_font(700), screen.ranked_text, 18, room), Color(screen.ranked_color, a))
		y += 56.0
	if _bars.is_empty():
		if screen._xp_phase != "":
			_text(DarkRelay.ui_font(), Vector2(x, y + 20.0), screen.xp_message(), 17, Color(DarkRelay.TEXT_2, a))
		return
	for i in _bars.size():
		var bar: Dictionary = _bars[i]
		var k := ease(clampf((_bar_t - BAR_FROM - BAR * i) / BAR, 0.0, 1.0), 0.45)
		var fill: float = lerpf(bar.from, bar.to, k)
		var stepped: bool = not bar.up
		if bar.up:
			# To the end, then on from the start.
			var road: float = (1.0 - bar.from) + bar.to
			var gone := road * k
			stepped = gone >= 1.0 - bar.from
			fill = gone - (1.0 - bar.from) if stepped else bar.from + gone
		var title: String = bar.name if stepped else bar.was
		var gain := "+%s XP" % PostGameScreen.fmt(bar.gain * k)
		_text(DarkRelay.ui_font(600), Vector2(x, y + 20.0), gain, 17, Color(DarkRelay.GOOD, a), HORIZONTAL_ALIGNMENT_RIGHT, room)
		_text(head, Vector2(x, y + 20.0), title, _fits(head, title, 20, room - 110.0), Color(DarkRelay.SIGNAL, a))
		var rail := Rect2(x, y + 31.0, room, 15)
		ShipBox.draw_part(get_canvas_item(), &"bar", rail, Color(1, 1, 1, a))
		if fill > 0.004:
			ShipBox.draw_part(get_canvas_item(), &"fill", Rect2(rail.position + Vector2(3, 3), Vector2((rail.size.x - 6.0) * clampf(fill, 0.0, 1.0), 9)), Color((BARS[i % BARS.size()] as Color).lightened(0.1), a))
		if stepped and k > 0.0 and bar.won != "":
			_text(DarkRelay.ui_font(600), Vector2(x, y + 68.0), bar.won, _fits(DarkRelay.ui_font(600), bar.won, 15, room), Color(DarkRelay.GOLD, a * smoothstep(0.5, 1.0, k)))
		y += 90.0


static func _kda(r: Dictionary) -> String:
	return "%d / %d / %d" % [r.kills, r.deaths, r.assists]


## Everyone along the bottom, a team at a time.
func _draw_players() -> void:
	_cells.clear()
	var teams := screen._team_ids()
	var count := screen.rows.size()
	if count == 0:
		return
	var left := SIDE - 10.0
	var space := 30.0
	var wide := _size.x - left * 2.0
	var cell := minf(230.0, (wide - space * (teams.size() - 1)) / count)
	var used := cell * count + space * (teams.size() - 1)
	var x := left + (wide - used) * 0.5
	var y := _size.y - 196.0
	var a := _in(0.9)
	var head := DarkRelay.display_font()
	# One size for everyone's numbers.
	var small := 16
	for r in screen.rows:
		small = mini(small, _fits(DarkRelay.ui_font(600), _kda(r), 16, cell - 89.0))
	for t: int in teams:
		for r in screen.rows:
			if int(r.team) != t:
				continue
			var box := Rect2(x, y + 20.0 * (1.0 - a), cell - 9.0, STRIP_H)
			_cells.append([box, r])
			_box(&"inset", box, a)
			if box.has_point(_mouse):
				draw_rect(box, Color(DarkRelay.UI_LINE, 0.10))
			draw_rect(Rect2(box.position.x, box.end.y - 3.0, box.size.x, 3.0), Color(Game.team_color(t), a))
			PostGameScreen.draw_voyager(self, str(r.champion), Rect2(box.position + Vector2(10, 13), Vector2(54, 54)))
			var tx := box.position.x + 74.0
			var room := box.end.x - 6.0 - tx
			var d := PostGameScreen._voyager(str(r.champion))
			var who: String = d.display_name if d != null else str(r.name)
			var tint := DarkRelay.GOLD if screen._is_me(r) else DarkRelay.SIGNAL
			_text(head, Vector2(tx, box.position.y + 37.0), who, _fits(head, who, 17, room), Color(tint, a))
			_text(DarkRelay.ui_font(600), Vector2(tx, box.position.y + 59.0), _kda(r), small, Color(DarkRelay.SIGNAL, 0.85 * a))
			var tag := "MVP" if r.get("mvp", false) else "ACE" if r.get("ace", false) else ""
			if tag != "":
				var chip := Rect2(box.position.x + 10.0, box.position.y + 51.0, 54, 16)
				draw_rect(chip, Color(DarkRelay.VOID, 0.85 * a))
				draw_string(DarkRelay.ui_font(700), chip.position + Vector2(0, 13), tag, HORIZONTAL_ALIGNMENT_CENTER, chip.size.x, 13, Color(DarkRelay.GOLD if tag == "MVP" else PostGameScreen.COL_ACE, a))
			x += cell
		x += space
