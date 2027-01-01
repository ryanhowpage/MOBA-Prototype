class_name PostGameScreen
extends Control
## The post-game lobby screen, shown when a match ends (single player and
## online). Victory or defeat, the map and match length, the MVP (the
## winning team's best player) with the three things that earned it, the ACE
## (the best player on a losing team, named on the MVP card and badged in
## silver in the table), and a table of every champion's stats grouped
## by team: K/D/A, KDA, CS, gold earned, damage to champions (split into
## kinetic, energy and true), damage taken, mitigated, healing, shielding,
## crowd control, tower and objective takedowns, wards and MVP score. The best
## value in each column is gold. Hover a row for its full breakdown. Hold Tab
## for the classic scoreboard (items and spells). Read-only.
##
## The Gold tab shows where everyone's gold came from, and pointing at a
## player's gold opens a card with each source (ui/gold_sources.gd).
##
## In a match it opens on the Summary (ui/results_summary.gd), which covers the
## whole window and has the same tabs. Online, a match the server recorded also
## has a Top Plays tab (ui/top_plays_view.gd), which then draws the tabs.
##
## Rows come from MatchStats.summary_rows(): built locally offline, sent by
## the server online (DedicatedServer.final_stats), so everyone sees the same.

## Design size. The whole screen is drawn in these units and scaled up to fill
## a larger window (fit_screen), so it reads the same at 720p and 1440p.
const WIDTH := 1240.0
## Added on the right for the report flags (online).
const FLAG_COL := 32.0
const MAX_SCALE := 1.45
const HERO_H := 168.0
const HEAD_H := 28.0
const TEAM_H := 30.0
const ROW_H := 34.0
const FOOT_H := 56.0
## The account XP strip under the table (signed-in players, online).
const XP_H := 52.0
## Seconds to wait for the Top Plays before showing the table instead.
const PLAYS_WAIT := 10.0
## Seconds a server notice stays.
const NOTICE_TIME := 8.0
## Seconds the XP bar takes to fill.
const XP_FILL := 1.4
## Where the MVP's half of the hero banner starts.
const MVP_X := 520.0
const COL_GOLD := DarkRelay.GOLD
## The ACE badge: the best player on a losing team (silver, next to gold MVP).
const COL_ACE := Color(0.78, 0.84, 0.95)
const COL_DIM := DarkRelay.TEXT_2
const COL_WIN := Color(0.6, 0.85, 1.0)
const COL_LOSS := Color(1.0, 0.55, 0.5)
## Damage type colors for the split bar: kinetic, energy, true.
const DMG_COLORS := [DarkRelay.KINETIC_TEXT, DarkRelay.ENERGY_TEXT, DarkRelay.TRUE_TEXT]

## Columns: header, x, width, key used to find the column's best value.
## Numbers are right-aligned in their column so the digits line up.
const COLUMNS := [
	["Voyager", 20.0, 212.0, ""],
	["Lvl", 232.0, 34.0, "level"],
	["K / D / A", 270.0, 86.0, ""],
	["KDA", 356.0, 44.0, "kda"],
	["CS", 402.0, 42.0, "farm"],
	["Gold", 448.0, 66.0, "gold_earned"],
	["Damage To Voyagers", 522.0, 190.0, "damage"],
	["Taken", 716.0, 66.0, "taken"],
	["Mitigated", 784.0, 74.0, "damage_mitigated"],
	["Healing", 860.0, 66.0, "healing"],
	["Shielding", 928.0, 72.0, "shielding"],
	["CC", 1002.0, 44.0, "cc_seconds"],
	["Towers", 1048.0, 56.0, "towers"],
	["Obj.", 1104.0, 34.0, "objectives"],
	["Wards", 1138.0, 48.0, "wards"],
	["Score", 1186.0, 38.0, "score"],
]

## Readable names for MVP reasons (MvpRules metric names).
const REASONS := {
	"kda": "KDA", "kill_participation": "Kill Participation", "damage": "Damage To Voyagers",
	"frontline": "Damage Soaked", "support": "Healing And Shielding Allies",
	"objectives": "Towers And Objectives", "gold": "Gold Earned", "farm": "Farm",
	"crowd_control": "Crowd Control", "vision": "Vision",
}

static var _voyagers := {}  # resource path -> ChampionData or null

var rows: Array = []
var winner_team := -1
## The viewer's champion id (net id online, instance id offline), for "(You)".
var me_id := -1
var my_team := 0
var map_name := ""
var match_seconds := 0.0
var online := false
## Online: seconds until the server goes back to the lobby (counts down).
var next_draft_in := -1.0
var _replaying := false

## "" (no strip), "wait", "none" or "done": the XP this match paid.
var _xp_phase := ""
var _xp_until := 0
var _xp := {}
var _xp_time := 0.0

## Ranked matches: what happened to the player's rank. "" otherwise.
var ranked_text := ""
var ranked_color := DarkRelay.TEXT_2
## The match came from a queue: its server closes after it.
var from_queue := false

var _best := {}
## Online: a flag beside every other player opens the report window. Rows then
## carry "player" (who played it, "" for a bot), "left" and "person"
## (Reports.person_on: {} without a checked sign-in).
var reporting := false

var _flag_rects := []  ## [Rect2 in pixels, row]
var _row_rects := []  ## [Rect2, row] for hover tooltips
var _gold_rects := []  ## [Rect2 in design units, row]: pointing there opens the gold card
var _mouse := Vector2(-1, -1)
## Without the Top Plays: the Gold tab is open instead of the scoreboard.
var _gold_tab := false
var _panel: ShipBox
## WIDTH, and the flag column when there is one.
var _w := WIDTH
var _s := 1.0  ## Design units to pixels (fit_screen).
var _buttons: HBoxContainer
var _key_version := Keybinds.version
## The Top Plays tab, or null when the match has none to show.
var plays: TopPlaysView = null
## The dark layer behind the screen.
var dimmer: CanvasItem = null
var _net: DedicatedServer
var _last_usec := 0
## The server notice at the bottom: [text, color, until (ticks msec)].
var _notice := ["", Color.WHITE, 0]
## Single player: show the Change Voyager button (off in the Practice Range).
var can_change_voyager := true

## A new player's next match (core/first_matches.gd), 0 outside the plan. From
## 2 on, a short summary opens in the table's place.
var next_match := 0
var _summary: FirstMatchResults = null

## The Summary over the whole window, or null without one (add_summary()).
var summary: ResultsSummary = null
var _reveal: UnlockReveal = null

## The Summary opened or closed: the HUD behind it stays away meanwhile.
signal summary_changed(open: bool)
## Single player footer buttons (the restart and champion_select keys and
## Esc still work).
signal play_again_pressed
signal change_voyager_pressed
signal main_menu_pressed


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	mouse_exited.connect(func() -> void: _mouse = Vector2(-1, -1))
	_panel = DarkRelay.window_style()
	_panel.bg_color.a = 0.97
	_compute_best()
	if not online:
		_build_buttons()
	if next_match > 1:
		_build_summary()
	if summary != null:
		_start_summary()
	fit_screen()


## Opens on the Summary. Called before the screen is in the tree, once it
## has its rows. A new player's first matches keep their own short summary.
func add_summary() -> void:
	if next_match > 1 or rows.is_empty():
		return
	summary = ResultsSummary.new()
	summary.screen = self


func _start_summary() -> void:
	add_child(summary)
	move_child(summary, 0)
	summary.skin_pressed.connect(show_reveal)
	summary.visibility_changed.connect(func() -> void: summary_changed.emit(summary.visible))


func in_summary() -> bool:
	return summary != null and summary.visible


## Opens the tab with this name: "Summary" or one of tab_names().
func open_tab(tab: String) -> void:
	if summary != null:
		summary.visible = tab == "Summary"
	if plays != null:
		plays.show_tab(TopPlaysView.SUMMARY if tab == "Summary" else tab_names().find(tab))
		if tab == "Top Plays":
			_open_clips()
	elif tab != "Summary":
		_gold_tab = tab == "Gold"
	fit_screen()
	queue_redraw()


## A skin this match opened, in its place.
func show_reveal(skin: String) -> void:
	if _reveal != null:
		return
	_reveal = UnlockReveal.make(skin, "Back To Results")
	_reveal.closed.connect(func() -> void:
		_reveal.queue_free()
		_reveal = null
		fit_screen())
	add_child(_reveal)
	fit_screen()


func _build_summary() -> void:
	var mine := rows.filter(func(r: Dictionary) -> bool: return int(r.id) == me_id)
	_summary = FirstMatchResults.make(mine[0] if not mine.is_empty() else {}, next_match)
	add_child(_summary)
	var back := _button(_buttons, "Show Summary", "PostGameSummary", "Back to how you did and what your next match adds.")
	_buttons.move_child(back, 0)
	back.hide()
	var swap := func(table: bool) -> void:
		_summary.visible = not table
		back.visible = table
		fit_screen()
		queue_redraw()
	_summary.table_pressed.connect(swap.bind(true))
	back.pressed.connect(swap.bind(false))


func _build_buttons() -> void:
	var row := HBoxContainer.new()
	row.name = "PostGameButtons"
	_buttons = row
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 8)
	add_child(row)
	var again := _button(row, "Play Again", "PostGamePlayAgain", "")
	DarkRelay.make_primary(again)
	if next_match > 1:
		again.text = "Play Match %d" % next_match
		again.custom_minimum_size.x = 240
	again.pressed.connect(func() -> void: play_again_pressed.emit())
	if can_change_voyager:
		var change := _button(row, "Change Voyager", "PostGameChangeVoyager", "")
		change.pressed.connect(func() -> void: change_voyager_pressed.emit())
	_refresh_shortcuts()
	var menu := _button(row, "Main Menu", "PostGameMainMenu", "Back to the main menu.")
	menu.pressed.connect(func() -> void: main_menu_pressed.emit())


func _button(row: HBoxContainer, text: String, node_name: String, tip: String) -> Button:
	var b := Button.new()
	b.text = text
	b.name = node_name
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", DarkRelay.FS_BODY)
	b.custom_minimum_size = Vector2(150, DarkRelay.H_MD)
	row.add_child(b)
	return b


## Sets the rows and works out each column's best value.
func set_rows(new_rows: Array) -> void:
	rows = new_rows
	_w = WIDTH + (FLAG_COL if reporting else 0.0)
	_compute_best()
	fit_screen()
	queue_redraw()


## Centers the screen in the window at the largest scale that fits (up to
## MAX_SCALE).
func fit_screen() -> void:
	if not is_inside_tree():
		return
	var view := get_viewport_rect().size
	var h := height()
	_s = clampf(minf((view.x - 32.0) / _w, (view.y - 24.0) / h), 0.5, MAX_SCALE)
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	size = Vector2(_w, h) * _s
	position = ((view - size) * 0.5).round()
	if plays != null:
		plays.visible = not in_summary()
		plays.fit(_s)
	if summary != null:
		summary.position = -position
		summary.fit(_summary_view(view))
	if _reveal != null:
		_reveal.position = -position
		_reveal.size = view
	if dimmer != null:
		dimmer.self_modulate.a = 0.0 if in_summary() else 1.0
	if _summary != null:
		_summary.scale = Vector2.ONE * _s
		_summary.position = Vector2(FirstMatchResults.SIDE, HERO_H + 16.0) * _s
		_summary.size = Vector2(_w - FirstMatchResults.SIDE * 2.0, h - HERO_H - FOOT_H - 24.0)
	if _buttons != null:
		var want := _buttons.get_combined_minimum_size()
		_buttons.size = want
		if in_summary():
			var foot := summary.foot()
			var k := summary.view_scale()
			_buttons.scale = Vector2.ONE * k * foot.size.y / want.y
			_buttons.position = foot.end * k - position - want * _buttons.scale
			return
		# Full size buttons, unless a small window leaves the footer no room.
		var fit := minf(1.0, FOOT_H * _s / (want.y + DarkRelay.SP_2))
		_buttons.scale = Vector2.ONE * fit
		_buttons.position = Vector2(size.x - 20.0 * _s - want.x * fit, size.y - FOOT_H * _s * 0.5 - want.y * fit * 0.5)


## The window without the strip a replay keeps at its bottom.
func _summary_view(view: Vector2) -> Vector2:
	if get_tree().root.has_node(NodePath(ReplayPlayer.NODE_NAME)):
		view.y -= ReplayPlayer.STRIP_HEIGHT
	return view


func height() -> float:
	var body := HEAD_H + _team_ids().size() * TEAM_H + rows.size() * ROW_H
	if plays != null:
		body = TopPlaysView.TAB_H + maxf(body, TopPlaysView.BODY_H)
	elif has_tabs():
		body += TopPlaysView.TAB_H
	return HERO_H + body + FOOT_H + (XP_H if _xp_phase != "" else 0.0)


## The tabs over the table, in order, after the Summary when there is one
## (TopPlaysView.SUMMARY). Gold only when the match recorded it.
func tab_names() -> Array:
	var out := ["Scoreboard"]
	if plays != null:
		out.push_front("Top Plays")
	if GoldSources.known(rows):
		out.append("Gold")
	return out


## True while there is a choice of tabs (never over a new player's summary).
func has_tabs() -> bool:
	return (tab_names().size() > 1 or summary != null) and (_summary == null or not _summary.visible)


func showing_gold() -> bool:
	return plays.tab == TopPlaysView.GOLD if plays != null else _gold_tab and has_tabs()


## Opens the Gold tab, or goes back to the scoreboard.
func show_gold(on: bool) -> void:
	_gold_tab = on
	if plays != null:
		plays.show_tab(TopPlaysView.GOLD if on else TopPlaysView.SCOREBOARD)
	fit_screen()
	queue_redraw()


## Adds the Top Plays, which the server is still cutting, and opens on them
## when there is no Summary. Without any, or if they never come, the table
## takes over.
func follow_top_plays(net: DedicatedServer) -> void:
	if not net.top_plays_coming and net.top_plays.is_empty():
		return
	_net = net
	plays = TopPlaysView.new()
	plays.screen = self
	add_child(plays)
	if dimmer != null:
		plays.cut(dimmer)
	if summary != null:
		plays.tab = TopPlaysView.SUMMARY if summary.visible else TopPlaysView.GOLD if _gold_tab else TopPlaysView.SCOREBOARD
		move_child(plays, 0)
		summary.show_tabs()
	fit_screen()
	net.top_plays_changed.connect(_on_top_plays)
	get_tree().create_timer(PLAYS_WAIT, true, false, true).timeout.connect(_on_plays_late)
	if not net.top_plays.is_empty():
		_on_top_plays()


func _on_top_plays() -> void:
	if plays == null:
		return
	if _net.top_plays.is_empty():
		_drop_plays()
	elif summary == null or plays.tab == TopPlaysView.PLAYS:
		_open_clips()


## Hands the match scene over to the Top Plays. Only once someone wants to see
## them: the Summary's scene needs it until then.
func _open_clips() -> void:
	if plays.clips == null and not _net.top_plays.is_empty():
		var world := Game.world as ClientWorld
		if world == null:
			_drop_plays()
			return
		var player := world.open_clips()
		player.clips = _net.top_plays
		player.noticed.connect(show_notice)
		plays.start(player)
		fit_screen()


## A server notice, in place of the hints for a while.
func show_notice(text: String, col: Color) -> void:
	_notice = [text, col, Time.get_ticks_msec() + int(NOTICE_TIME * 1000.0)]


func _on_plays_late() -> void:
	if plays != null and plays.clips == null and _net.top_plays.is_empty():
		_drop_plays()


func _drop_plays() -> void:
	_gold_tab = plays.tab == TopPlaysView.GOLD
	material = null
	if dimmer != null:
		dimmer.material = null
	plays.queue_free()
	plays = null
	if summary != null:
		summary.show_tabs()
	fit_screen()


## Shows the account XP this match paid, once the account service has it.
func follow_account(match_id: String) -> void:
	if match_seconds < 8 * 60:
		_xp_phase = "short"
		return
	_xp_phase = "wait"
	_xp_until = Time.get_ticks_usec() + 20000000
	var last := await AccountProgress.after_match(self, match_id)
	if not is_inside_tree():
		return
	_xp = last
	_xp_phase = "none" if last.is_empty() else "done"
	if summary != null and not last.is_empty():
		summary.show_account(last, AccountProgress.current())
	_xp_time = 0.0


## Shows what a ranked match did to our rank, once the account service has it.
func follow_ranked(match_id: String) -> void:
	ranked_text = "Ranked: adding up your points…"
	var last := await RankedClient.instance(get_tree()).after_match(match_id)
	if is_inside_tree():
		show_ranked(last)


func show_ranked(last: Dictionary) -> void:
	from_queue = true
	ranked_text = "Ranked: your points will show in the main menu."
	if not last.is_empty():
		ranked_text = RankedClient.result_text(last)
		ranked_color = COL_WIN if last.get("outcome") == "win" else COL_LOSS


## A delayed viewer leaving can shorten the wait after the screen opens.
func follow_results(net: DedicatedServer) -> void:
	_replaying = net.replaying
	if _replaying:
		return
	next_draft_in = net.results_left()
	net.lobby_received.connect(_sync_results)


func _sync_results(info: Dictionary) -> void:
	if info.get("results_left", -1.0) >= 0.0:
		next_draft_in = minf(next_draft_in, info.results_left)


func _refresh_shortcuts() -> void:
	_key_version = Keybinds.version
	var again: Button = _buttons.get_node("PostGamePlayAgain")
	var tip := "Opens Voyager select with your new choices." if next_match > 2 else "Same Voyager, new match."
	again.tooltip_text = "%s Key: %s" % [tip, Keybinds.label("restart")]
	var change: Button = _buttons.get_node_or_null("PostGameChangeVoyager")
	if change != null:
		change.tooltip_text = "Back to Voyager select. Key: %s" % Keybinds.label("champion_select")


func _process(delta: float) -> void:
	if _buttons != null and _key_version != Keybinds.version:
		_refresh_shortcuts()
	# The Top Plays speed time up and stop it; the countdown isn't part of them.
	var now := Time.get_ticks_usec()
	if plays != null and _last_usec > 0:
		delta = (now - _last_usec) / 1000000.0
	_last_usec = now
	if next_draft_in > 0.0:
		next_draft_in = maxf(0.0, next_draft_in - delta)
	if _xp_phase == "wait" and now >= _xp_until:
		_xp_phase = "none" # The poll continues in case the report arrives late.
	if _xp_phase == "done":
		_xp_time += delta
	if visible:
		fit_screen()
		queue_redraw()


func _team_ids() -> Array:
	var out := []
	for r in rows:
		if not out.has(int(r.team)):
			out.append(int(r.team))
	# Blue, Green, Red: the order the top bar and scoreboard use.
	var rank := [Game.TEAM_BLUE, Game.TEAM_GREEN, Game.TEAM_RED]
	out.sort_custom(func(a, b) -> bool: return rank.find(a) < rank.find(b))
	# The viewer's team first.
	if out.has(my_team):
		out.erase(my_team)
		out.push_front(my_team)
	return out


## Value of a column for a row (what is compared for the gold highlight).
static func column_value(r: Dictionary, key: String) -> float:
	match key:
		"kda":
			return float(r.kills + r.assists) / maxf(1.0, r.deaths)
		"farm":
			return float(r.cs + r.monsters)
		"damage":
			return MatchStats._sum(r.damage_to_champions)
		"taken":
			return MatchStats._sum(r.damage_taken)
		"wards":
			return float(r.wards_placed + r.wards_destroyed)
		"":
			return 0.0
	return float(r.get(key, 0.0))


func _compute_best() -> void:
	_best = {}
	for col in COLUMNS:
		var key: String = col[3]
		if key == "":
			continue
		var b := 0.0
		for r in rows:
			b = maxf(b, column_value(r, key))
		_best[key] = b


static func team_name(t: int) -> String:
	if Game.is_team(t):
		return "%s Team" % Game.team_name(t)
	return "Team %d" % (t + 1)


static func fmt(v: float) -> String:
	var n := int(roundf(v))
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


static func clock(seconds: float) -> String:
	var t := int(seconds)
	return "%d:%02d" % [t / 60, t % 60]


# ---------------------------------------------------------------- drawing

## Text in design units, rendered sharp at the screen's scale.
func _text(font: Font, at: Vector2, text: String, fs: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	draw_string(font, at, text, align, w, fs, col, TextServer.JUSTIFICATION_NONE, TextServer.DIRECTION_AUTO, TextServer.ORIENTATION_HORIZONTAL, _s)


static func _text_w(font: Font, text: String, fs: int) -> float:
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x


func _scoreboard_hint() -> String:
	var action := "spectate_scoreboard" if my_team < 0 else "scoreboard"
	return "Hold %s: Items And Spells   " % Keybinds.label(action)


func _draw() -> void:
	_row_rects.clear()
	_flag_rects.clear()
	_gold_rects.clear()
	if in_summary() or (plays != null and plays.full):
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * _s)
	var h := height()
	draw_style_box(_panel, Rect2(0, 0, _w, h))
	var font := get_theme_default_font()
	_draw_hero(font)
	if plays == null and has_tabs():
		TopPlaysView.draw_tabs(self, Vector2(0, HERO_H), 1 if _gold_tab else 0, _mouse)
	var table_y := HERO_H + (TopPlaysView.TAB_H if has_tabs() else 0.0)
	if showing_gold():
		GoldSources.draw_table(self, font, table_y)
	elif (plays == null or plays.tab == TopPlaysView.SCOREBOARD) and (_summary == null or not _summary.visible):
		_draw_table(font, table_y)
	if _xp_phase != "":
		_draw_xp(font, h - FOOT_H - XP_H)
	draw_line(Vector2(12, h - FOOT_H), Vector2(_w - 12, h - FOOT_H), Color(DarkRelay.HULL_EDGE, 0.9), 1.0)
	var line := foot_line()
	_text(font, Vector2(20, h - FOOT_H * 0.5 + 5), line[0], 14, line[1])
	if ranked_text != "":
		_text(DarkRelay.ui_font(700), Vector2(20, h - FOOT_H * 0.5 + 6), ranked_text, 17, ranked_color, HORIZONTAL_ALIGNMENT_RIGHT, _w - 40)
	var pointed := _gold_at(_mouse)
	if not pointed.is_empty():
		GoldSources.draw_card(self, font, pointed[0], pointed[1])
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The line at the bottom: a server notice, or the keys and the countdown. [text, color]
func foot_line() -> Array:
	if Time.get_ticks_msec() < _notice[2]:
		return [_notice[0], _notice[1]]
	var hint := _scoreboard_hint().strip_edges()
	if plays != null and plays.clips != null and plays.tab == TopPlaysView.PLAYS:
		hint = "Space: Next Play      " + hint
	elif not _gold_rects.is_empty() and ranked_text == "" and not in_summary():
		hint += "      Point At Gold To See Where It Came From"
	if online:
		if not _replaying:
			hint += "      " + ("Back To The Main Menu Soon" if from_queue else "Next Draft In %d s" % int(ceilf(next_draft_in)) if next_draft_in > 0.0 else "Back To The Lobby Soon")
		hint += "      Esc Opens The Menu"
	return [hint, COL_DIM]


## A row's gold, where pointing opens its card.
func _note_gold(rect: Rect2, r: Dictionary) -> void:
	if not r.get("gold_by_source", {}).is_empty():
		_gold_rects.append([rect, r])


## [rect, row] of the gold at `at` (design units), or [].
func _gold_at(at: Vector2) -> Array:
	for g in _gold_rects:
		if (g[0] as Rect2).has_point(at):
			return g
	return []


## Every Voyager's numbers, by team, from `y` down.
func _draw_table(font: Font, y: float) -> void:
	var caps := DarkRelay.ui_font(700)
	for i in COLUMNS.size():
		var col: Array = COLUMNS[i]
		var align := HORIZONTAL_ALIGNMENT_RIGHT
		if i == 0 or i == 6:
			align = HORIZONTAL_ALIGNMENT_LEFT
		elif i == 2:
			align = HORIZONTAL_ALIGNMENT_CENTER
		_text(caps, Vector2(col[1], y + 19), col[0], DarkRelay.FS_MICRO, DarkRelay.TEXT_3, align, col[2])
	y += HEAD_H
	for t in _team_ids():
		var team_rows := rows.filter(func(r) -> bool: return int(r.team) == t)
		_draw_team_head(font, t, team_rows, y)
		var top := y
		y += TEAM_H
		for i in team_rows.size():
			_draw_row(font, team_rows[i], y, i)
			y += ROW_H
		# The team's color is an edge down its rows, never a fill.
		draw_rect(Rect2(8, top + 4, 3, y - top - 6), Game.team_color(t))


## What the XP strip says until there is XP to show.
func xp_message() -> String:
	match _xp_phase:
		"wait":
			return "Adding up your account XP…"
		"short":
			return "Matches under 8 minutes give no account XP."
	return "No account XP from this match."


## Your account level, its bar filling up, and what the match paid.
func _draw_xp(font: Font, y: float) -> void:
	draw_line(Vector2(12, y), Vector2(_w - 12, y), Color(DarkRelay.HULL_EDGE, 0.9), 1.0)
	var bold := DarkRelay.ui_font(700)
	var base := y + XP_H * 0.5 + 5.0
	if _xp_phase != "done":
		_text(font, Vector2(20, base), xp_message(), 14, COL_DIM)
		return
	var state := AccountProgress.current()
	var x := 20.0
	var badge: String = state.get("badge", {}).get("id", "")
	if BadgeIcon.known(badge):
		BadgeIcon.draw_on(self, badge, Rect2(x, y + 7, 38, 38))
		x += 46.0
	var level := int(_xp.get("level", 1))
	var up := level > int(_xp.get("level_before", level))
	var fill := XpBar.ratio_of(state)
	var start := 0.0 if up else maxf(0.0, fill - float(_xp.get("xp", 0)) / maxf(1.0, float(state.get("need", 1))))
	var t := ease(clampf(_xp_time / XP_FILL, 0.0, 1.0), 0.4)
	var label := "Level %d" % level
	_text(bold, Vector2(x, base), label, 18, DarkRelay.SIGNAL)
	x += _text_w(bold, label, 18) + 14.0
	XpBar.draw_on(self, Rect2(x, y + XP_H * 0.5 - 5, 260, 10), lerpf(start, fill, t))
	x += 274.0
	var need := "%d / %d" % [state.get("into", 0), state.get("need", 0)]
	_text(font, Vector2(x, base), need, 13, COL_DIM)
	x += _text_w(font, need, 13) + 22.0
	var gain := "+%d XP" % _xp.get("xp", 0)
	_text(bold, Vector2(x, base), gain, 18, DarkRelay.UI_LINE)
	x += _text_w(bold, gain, 18) + 14.0
	var won := PackedStringArray()
	if up:
		won.append("Level Up!")
	var season: Dictionary = _xp.get("season", {})
	if season.get("tier", 0) > season.get("tier_before", 0):
		won.append("Season Tier %d" % season.tier)
	if _xp.get("keys", 0) > 0:
		won.append("+" + ProfileChip.keys_text(int(_xp.keys)))
	var chapters = _xp.get("chapters")
	if chapters is Array:
		for chapter: Dictionary in chapters:
			won.append("Chapter Done: %s" % chapter.name)
	var missions: int = _xp.get("missions", []).size()
	if missions > 0:
		won.append("%d Mission%s Done" % [missions, "" if missions == 1 else "s"])
	var mastery: Dictionary = _xp.get("mastery", {})
	if mastery.get("rank", 0) > mastery.get("rank_before", 0):
		won.append("Mastery %d" % mastery.rank)
	if _xp.get("credits", 0) > 0:
		won.append("+%d Credits" % _xp.credits)
	var pulse := 0.75 + 0.25 * absf(cos(_xp_time * 2.0)) if _xp_time < 6.0 else 1.0
	var won_text := "   ".join(won)
	# The breakdown gives way when there is a lot to celebrate.
	var parts := ProfileScreen.parts_text(_xp)
	if x + _text_w(font, parts, 13) + 20.0 < _w - 20.0 - _text_w(bold, won_text, 16):
		_text(font, Vector2(x, base), parts, 13, COL_DIM)
	_text(bold, Vector2(20, base), won_text, 16, Color(COL_GOLD, pulse), HORIZONTAL_ALIGNMENT_RIGHT, _w - 40)


## "Victory", "Defeat" or the winner for a spectator, and its color.
func result_look() -> Array:
	if winner_team < 0:
		return ["Match Over", COL_LOSS]
	if my_team < 0:
		# A spectator has no side: name the winner instead.
		return ["%s Wins" % Game.team_name(winner_team), COL_WIN]
	return ["Victory", COL_WIN] if winner_team == my_team else ["Defeat", COL_LOSS]


## The banner on top: the result and the teams' kills on the left, the MVP
## over their splash art on the right.
func _draw_hero(font: Font) -> void:
	var title: String = result_look()[0]
	var tone: Color = result_look()[1]
	var mvp := MatchStats.mvp_of(rows)
	_draw_hero_art(mvp)
	# The result's color washes in from the left edge.
	draw_polygon(PackedVector2Array([Vector2(12, 3), Vector2(MVP_X, 3), Vector2(MVP_X, HERO_H), Vector2(2, HERO_H), Vector2(2, 13)]),
		PackedColorArray([Color(tone, 0.20), Color(tone, 0.0), Color(tone, 0.0), Color(tone, 0.08), Color(tone, 0.20)]))
	draw_line(Vector2(2, HERO_H), Vector2(_w - 2, HERO_H), Color(DarkRelay.HULL_EDGE, 0.9), 1.0)
	_text(font, Vector2(28, 36), "%s   ·   %s" % [map_name, clock(match_seconds)], 14, COL_DIM)
	var big := DarkRelay.display_font(true)
	var fs := 64
	while fs > 36 and _text_w(big, title, fs) > MVP_X - 60.0:
		fs -= 4
	_text(big, Vector2(26, 94), title, fs, tone)
	var x := 28.0
	for t in _team_ids():
		var kills := 0
		for r in rows:
			if int(r.team) == t:
				kills += int(r.kills)
		var col := Game.team_color(t).lightened(0.25)
		var n := str(kills)
		_text(big, Vector2(x, 144), n, 34, col)
		x += _text_w(big, n, 34) + 10
		_text(DarkRelay.ui_font(700), Vector2(x, 131), team_name(t), 13, col)
		var under := "Kills  ·  Winner" if t == winner_team else "Kills"
		_text(font, Vector2(x, 146), under, 12, COL_DIM)
		x += maxf(_text_w(DarkRelay.ui_font(700), team_name(t), 13), _text_w(font, under, 12)) + (18 if _team_ids().size() > 2 else 26)
	_draw_mvp(font, mvp)


## The MVP's splash art across the right half of the banner, faded into the
## panel on the left and at the bottom so the text over it stays readable.
func _draw_hero_art(r: Dictionary) -> void:
	var path: String = r.get("champion", "")
	var d := _voyager(path)
	var tex: Texture2D = AbilityIcons.splash(d) if d != null else null
	if tex == null:
		return
	var left := MVP_X + 60.0
	var right := _w - 2.0
	var top := 3.0
	var cut := 9.0
	var pts := PackedVector2Array([Vector2(left, top), Vector2(right - cut, top), Vector2(right, top + cut), Vector2(right, HERO_H), Vector2(left, HERO_H)])
	# Cover: full art width, cropped around the head and shoulders.
	var v_span := (HERO_H - top) / (right - left) * float(tex.get_width()) / float(tex.get_height())
	var v0 := clampf(0.36 - v_span * 0.5, 0.0, 1.0 - v_span)
	var uvs := PackedVector2Array()
	for p in pts:
		uvs.append(Vector2((p.x - left) / (right - left), v0 + (p.y - top) / (HERO_H - top) * v_span))
	draw_colored_polygon(pts, Color(0.92, 0.92, 0.95), uvs, tex)
	var bg := Color(DarkRelay.UI_BG, 1.0)
	var clear := Color(bg, 0.0)
	draw_polygon(PackedVector2Array([Vector2(left - 1, top), Vector2(left + 330, top), Vector2(left + 330, HERO_H), Vector2(left - 1, HERO_H)]),
		PackedColorArray([bg, clear, clear, bg]))
	draw_polygon(PackedVector2Array([Vector2(left, HERO_H - 60), Vector2(right, HERO_H - 60), Vector2(right, HERO_H), Vector2(left, HERO_H)]),
		PackedColorArray([clear, clear, Color(bg, 0.85), Color(bg, 0.85)]))


## The MVP's name, line and the three things that earned it, then the ACE.
func _draw_mvp(font: Font, r: Dictionary) -> void:
	var x := MVP_X
	if r.is_empty():
		_text(font, Vector2(x, 92), "No MVP This Match", DarkRelay.FS_SUB, COL_DIM)
		return
	var bold := DarkRelay.ui_font(700)
	draw_rect(Rect2(x, 23, 42, 19), COL_GOLD)
	_text(bold, Vector2(x, 37), "MVP", 12, DarkRelay.VOID, HORIZONTAL_ALIGNMENT_CENTER, 42)
	_text(font, Vector2(x + 52, 37), "%s   ·   %s" % [r.get("class", ""), team_name(int(r.team))], 13, Game.team_color(int(r.team)).lightened(0.3))
	var head := DarkRelay.display_font(true)
	var name_text: String = r.name + ("  (You)" if _is_me(r) else "")
	var name_fs := 34
	while name_fs > 14 and _text_w(head, name_text, name_fs) > _w - 20.0 - x:
		name_fs -= 2
	_text(head, Vector2(x, 76), name_text, name_fs, Color.WHITE)
	_text(font, Vector2(x, 102), "%d / %d / %d      Score %.1f" % [r.kills, r.deaths, r.assists, r.score], 16, DarkRelay.SIGNAL)
	var cx := x
	for m in MatchStats.top_reasons(r, 3):
		var what: String = REASONS.get(m, m)
		var value := _reason_value(r, m)
		var vw := _text_w(bold, value, 13)
		var w := _text_w(font, what, 13) + vw + 28
		var chip := Rect2(cx, 118, w, 28)
		draw_rect(chip, Color(DarkRelay.VOID, 0.82))
		draw_rect(chip, Color(COL_GOLD, 0.55), false, 1.0)
		_text(font, Vector2(cx + 10, 137), what, 13, DarkRelay.SIGNAL)
		_text(bold, Vector2(cx + w - 10 - vw, 137), value, 13, COL_GOLD)
		cx += w + 8
	for other in rows:
		if other.get("ace", false):
			var ace: String = "%s%s" % [other.name, "  (You)" if _is_me(other) else ""]
			var aw := _text_w(bold, ace, 13)
			var chip := Rect2(_w - 20 - aw - 58, 22, aw + 58, 24)
			draw_rect(chip, Color(DarkRelay.VOID, 0.82))
			draw_rect(chip, Color(COL_ACE, 0.5), false, 1.0)
			_text(bold, chip.position + Vector2(10, 17), "ACE", 12, COL_ACE)
			_text(bold, chip.position + Vector2(46, 17), ace, 13, Game.team_color(int(other.team)).lightened(0.3))
			break


## The figure behind an MVP reason, for its chip.
func _reason_value(r: Dictionary, metric: String) -> String:
	match metric:
		"kda":
			return "%.1f" % column_value(r, "kda")
		"kill_participation":
			var team_kills := 0
			for o in rows:
				if int(o.team) == int(r.team):
					team_kills += int(o.kills)
			return "%d%%" % mini(100, roundi(100.0 * (r.kills + r.assists) / maxf(1.0, team_kills)))
		"damage":
			return fmt(column_value(r, "damage"))
		"frontline":
			return fmt(column_value(r, "taken") + r.damage_mitigated)
		"support":
			return fmt(r.healing_allies + r.shielding_allies)
		"objectives":
			return "%d + %d" % [r.towers, r.objectives]
		"gold":
			return fmt(r.gold_earned)
		"farm":
			return str(int(column_value(r, "farm")))
		"crowd_control":
			return "%.1f s" % r.cc_seconds
		"vision":
			return str(int(column_value(r, "wards")))
	return ""


func _is_me(r: Dictionary) -> bool:
	return int(r.id) == me_id


## The Voyager at a resource path, or null. Kept, so the screen doesn't look
## the file up again each time it draws.
static func _voyager(path: String) -> ChampionData:
	if not _voyagers.has(path):
		_voyagers[path] = load(path) as ChampionData if path != "" and ResourceLoader.exists(path) else null
	return _voyagers[path]


## A Voyager's portrait (AbilityIcons.portrait), from its resource path.
static func draw_voyager(on: CanvasItem, path: String, rect: Rect2) -> void:
	on.draw_rect(rect, DarkRelay.HULL)
	var d := _voyager(path)
	if d != null:
		on.draw_texture_rect(AbilityIcons.portrait(d), rect, false)
	on.draw_rect(rect, Color(DarkRelay.HULL_EDGE, 1.0), false, 1.0)


## A team's heading: its name in its color, then its totals.
func _draw_team_head(font: Font, t: int, team_rows: Array, y: float) -> void:
	var gold := 0.0
	var dmg := 0.0
	var towers := 0
	for r in team_rows:
		gold += r.gold_earned
		dmg += column_value(r, "damage")
		towers += int(r.towers)
	var bold := DarkRelay.ui_font(700)
	_text(bold, Vector2(20, y + 21), team_name(t), DarkRelay.FS_BODY, Game.team_color(t).lightened(0.3))
	_text(font, Vector2(20 + _text_w(bold, team_name(t), DarkRelay.FS_BODY) + 16, y + 21),
		"%s Gold   ·   %s Damage   ·   %d Tower Takedowns" % [fmt(gold), fmt(dmg), towers], 12, COL_DIM)


## A row's background, portrait, name, badges and report flag.
func _draw_who(font: Font, r: Dictionary, y: float, i: int) -> void:
	var player: String = r.get("player", "")
	var rect := Rect2(12, y, _w - 24, ROW_H)
	_row_rects.append([Rect2(rect.position * _s, rect.size * _s), r])
	if i % 2 == 0:
		draw_rect(rect, Color(DarkRelay.INSET, 0.75))
	if _is_me(r):
		draw_rect(rect, Color(1, 1, 1, 0.09))
	if r.get("mvp", false):
		draw_rect(rect, Color(COL_GOLD, 0.10))
	var base := y + 22
	var c0: Array = COLUMNS[0]
	draw_voyager(self, r.get("champion", ""), Rect2(c0[1], y + 3, ROW_H - 6, ROW_H - 6))
	var badge := "MVP" if r.get("mvp", false) else ("ACE" if r.get("ace", false) else "")
	var name_text: String = r.name + ("  (You)" if _is_me(r) else "")
	var card: Array = r.get("card", [])
	var account: String = card[0] if card.size() >= 3 and BadgeIcon.known(card[0]) else ""
	var room: float = c0[2] - 38.0 - (36.0 if badge != "" else 0.0) - (24.0 if account != "" else 0.0)
	var name_font := DarkRelay.ui_font(600)
	# The row is highlighted too, so a long name goes without "(You)".
	if _text_w(name_font, name_text, 15) > room:
		name_text = r.name
	if player != "":
		_text(font, Vector2(c0[1] + 38, y + 29), player + (" (Left)" if r.get("left", false) else ""), DarkRelay.FS_MICRO, COL_DIM, HORIZONTAL_ALIGNMENT_LEFT, room)
		var person: Dictionary = r.get("person", {})
		if reporting and not _is_me(r) and not person.is_empty():
			var flag := Rect2(_w - 40, y + 5, 24, 24)
			var pixels := Rect2(flag.position * _s, flag.size * _s)
			_flag_rects.append([pixels, r])
			Reports.draw_flag(self, flag, person, pixels.has_point(get_local_mouse_position()))
	_text(name_font, Vector2(c0[1] + 38, y + 16 if player != "" else base), name_text, 15, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, room)
	var nw := minf(_text_w(name_font, name_text, 15), room)
	if account != "":
		BadgeIcon.draw_on(self, account, Rect2(c0[1] + 42 + nw, y + 7, 20, 20))
		nw += 24.0
	if badge != "":
		_text(DarkRelay.ui_font(700), Vector2(c0[1] + 45 + nw, base), badge, DarkRelay.FS_MICRO, COL_GOLD if badge == "MVP" else COL_ACE)


func _draw_row(font: Font, r: Dictionary, y: float, i: int) -> void:
	_draw_who(font, r, y, i)
	_note_gold(Rect2(COLUMNS[5][1], y, COLUMNS[5][2] + 6.0, ROW_H), r)
	var base := y + 22
	_cell(font, 1, base, str(r.level), "level", r)
	_cell(font, 2, base, "%d / %d / %d" % [r.kills, r.deaths, r.assists], "", r)
	_cell(font, 3, base, "%.1f" % column_value(r, "kda"), "kda", r)
	_cell(font, 4, base, str(int(column_value(r, "farm"))), "farm", r)
	_cell(font, 5, base, fmt(r.gold_earned), "gold_earned", r)
	_draw_damage(font, r, y)
	_cell(font, 7, base, fmt(column_value(r, "taken")), "taken", r)
	_cell(font, 8, base, fmt(r.damage_mitigated), "damage_mitigated", r)
	_cell(font, 9, base, fmt(r.healing), "healing", r)
	_cell(font, 10, base, fmt(r.shielding), "shielding", r)
	_cell(font, 11, base, "%.0f s" % r.cc_seconds, "cc_seconds", r)
	_cell(font, 12, base, str(r.towers), "towers", r)
	_cell(font, 13, base, str(r.objectives), "objectives", r)
	_cell(font, 14, base, str(int(column_value(r, "wards"))), "wards", r)
	_cell(font, 15, base, "%.1f" % r.score, "score", r)


## One number in column `i`: gold when it is the best in the match, dim when
## there is nothing to show.
func _cell(font: Font, i: int, base: float, text: String, key: String, r: Dictionary) -> void:
	var col: Array = COLUMNS[i]
	var v := column_value(r, key)
	var tint := DarkRelay.SIGNAL
	if key != "" and _best.get(key, 0.0) > 0.0 and is_equal_approx(v, _best[key]):
		tint = COL_GOLD
	elif key != "" and is_zero_approx(v):
		tint = DarkRelay.TEXT_3
	_text(font, Vector2(col[1], base), text, 14, tint, HORIZONTAL_ALIGNMENT_CENTER if i == 2 else HORIZONTAL_ALIGNMENT_RIGHT, col[2])


## Total damage to champions, with a bar split by damage type, scaled to the
## best total in the match.
func _draw_damage(font: Font, r: Dictionary, y: float) -> void:
	var col: Array = COLUMNS[6]
	var total := column_value(r, "damage")
	var best: float = _best.get("damage", 0.0)
	var tint := COL_GOLD if best > 0.0 and is_equal_approx(total, best) else (DarkRelay.TEXT_3 if is_zero_approx(total) else DarkRelay.SIGNAL)
	_text(font, Vector2(col[1], y + 22), fmt(total), 14, tint, HORIZONTAL_ALIGNMENT_RIGHT, 56)
	var bar := Rect2(col[1] + 68, y + 13, col[2] - 68, 8)
	draw_rect(bar, Color(DarkRelay.HULL_EDGE, 0.6))
	if best <= 0.0:
		return
	var x := bar.position.x
	for k in 3:
		var w: float = bar.size.x * float(r.damage_to_champions[k]) / best
		if w > 0.0:
			draw_rect(Rect2(x, bar.position.y, w, bar.size.y), DMG_COLORS[k])
			x += w


func _flag_at(at: Vector2) -> Dictionary:
	for f in _flag_rects:
		if (f[0] as Rect2).has_point(at):
			return f[1]
	return {}


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_mouse = event.position / _s
		return
	if not event is InputEventMouseButton or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
		return
	if plays == null and has_tabs():
		if summary != null and TopPlaysView.tab_rect(TopPlaysView.SUMMARY).has_point(event.position / _s - Vector2(0, HERO_H)):
			accept_event()
			open_tab("Summary")
			return
		for i in tab_names().size():
			if TopPlaysView.tab_rect(i).has_point(event.position / _s - Vector2(0, HERO_H)):
				accept_event()
				show_gold(i == 1)
				return
	var r := _flag_at(event.position)
	if r.is_empty():
		return
	accept_event()
	if not Reports.was_sent(r.person):
		var path: String = r.get("champion", "")
		Social.open_report(r.person.merged({"voyager": load(path) if ResourceLoader.exists(path) else null, "team": int(r.team)}))


func _get_tooltip(at: Vector2) -> String:
	var flagged := _flag_at(at)
	if not flagged.is_empty():
		return Reports.tooltip(flagged.person)
	# The gold card says it better, and the Gold tab has its own numbers.
	if showing_gold() or not _gold_at(at / _s).is_empty():
		return ""
	for e in _row_rects:
		if (e[0] as Rect2).has_point(at):
			return breakdown(e[1])
	return ""


## Every number for one row, for its hover tooltip.
static func breakdown(r: Dictionary) -> String:
	var lines := []
	lines.append("%s (%s)" % [r.name, r.get("class", "")])
	var card: Array = r.get("card", [])
	if card.size() >= 3:
		var title := BadgeIcon.title(card[0], card[1])
		if card[2] > 0:
			lines.append("Account Level %d" % card[2])
		if title != "":
			lines.append(title)
		if card.size() > 3 and Cosmetics.item_name("title", card[3]) != "":
			lines.append(Cosmetics.item_name("title", card[3]))
	lines.append("Damage To Voyagers: %s  (%s Kinetic, %s Energy, %s True)" % [
		fmt(column_value(r, "damage")), fmt(r.damage_to_champions[0]), fmt(r.damage_to_champions[1]), fmt(r.damage_to_champions[2])])
	lines.append("Total Damage: %s   To Structures: %s" % [fmt(r.damage_total), fmt(r.damage_to_structures)])
	lines.append("Damage Taken: %s  (%s Kinetic, %s Energy, %s True)   Mitigated: %s" % [
		fmt(column_value(r, "taken")), fmt(r.damage_taken[0]), fmt(r.damage_taken[1]), fmt(r.damage_taken[2]), fmt(r.damage_mitigated)])
	lines.append("Healing: %s (%s On Allies)   Shielding: %s (%s On Allies)" % [
		fmt(r.healing), fmt(r.healing_allies), fmt(r.shielding), fmt(r.shielding_allies)])
	lines.append("Minions: %d   Monsters: %d   Gold Earned: %s" % [r.cs, r.monsters, fmt(r.gold_earned)])
	lines.append("Towers: %d   Objectives: %d   Wards Placed: %d   Wards Destroyed: %d" % [
		r.towers, r.objectives, r.wards_placed, r.wards_destroyed])
	var extras := "Largest Spree: %d   Largest Multi-Kill: %d   Time Dead: %s" % [
		r.largest_spree, r.largest_multi_kill, clock(r.time_dead)]
	if r.get("first_blood", false):
		extras += "   First Blood"
	lines.append(extras)
	var parts: Dictionary = r.get("parts", {})
	var bits := []
	for m in parts:
		if parts[m] > 0.0:
			bits.append("%s %.1f" % [REASONS.get(m, m), parts[m]])
	lines.append("MVP Score %.1f: %s" % [r.get("score", 0.0), ", ".join(bits)])
	return "\n".join(lines)
