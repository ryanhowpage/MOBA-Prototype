class_name SpectatorHud
extends CanvasLayer
## The screen of an online spectator (net/client_world.gd builds it when the
## server welcomes us with no Voyager). Read-only, like the player HUD: the
## top bar, minimap, kill feed, Tab scoreboard and post-game screen, plus
## what only a spectator needs:
##   - a list of every Voyager down the left side, grouped by team. Click one,
##     or press its number (1-9, then 0 for the tenth), to follow it;
##   - free camera: Space, or pan with the arrow keys, WASD or the screen edge
##     (panning stops following);
##   - V steps through the fog of war: all teams (no fog), then each team's
##     own vision, so a caster can show what one side knows;
##   - a panel for the followed Voyager: level, health, mana, score, gold and
##     items;
##   - O: the auto director, which follows the Voyager in the biggest fight
##     (enemies close by, low health, recent deaths) and only cuts away when
##     another fight is clearly bigger and the shot has run a few seconds.
##     Picking a Voyager or panning hands the camera back;
##   - I: the gold graph, each team's net worth lead over the match (one lead
##     line in 5v5, each team against the average in 3v3v3);
##   - U: hide the whole HUD for a clean broadcast shot (U again brings it
##     back).
## The server sends a spectator every unit with no fog. Team vision is worked
## out on this client from the units' positions (core/vision.gd), the same
## rules the server uses, so it can differ from the server's for a moment.

const LIST_WIDTH := 250.0
const ROW_H := 24.0
const FOLLOW_SIZE := Vector2(460, 104)
const COL_DIM := Color(0.72, 0.74, 0.8)
const NUMBER_KEYS := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0]
## The director looks for fights this often (seconds), this far around each
## Voyager, holds a shot at least this long, and cuts only to a fight this
## much bigger.
const DIRECTOR_EVERY := 0.5
const FIGHT_RADIUS := 14.0
const DIRECTOR_HOLD := 4.0
const DIRECTOR_MARGIN := 1.35
## The gold graph samples every this many seconds and keeps this many points.
const GOLD_EVERY := 5.0
const GOLD_POINTS := 360
const GRAPH_SIZE := Vector2(404, 150)

## The CameraRig to drive (client_world.gd sets it).
var cam: CameraRig = null
## The Voyager being followed, or null for the free camera.
var following = null

var _top: TopBar
var _minimap: Minimap
var _feed: KillFeed
var _scores: Scoreboard
var _list: Control
var _follow_panel: Control
var net: DedicatedServer
var _status: Label
var _help: Label
var _post_game: PostGameScreen
## Voyagers in list order (team by team), rebuilt every frame.
var _order: Array = []
## The auto director is driving the camera.
var director := false
var _director_left := 0.0
var _shot_time := 0.0
var _shot_score := 0.0
var _graph: Control
## [match seconds, {team: net worth}] samples for the gold graph.
var gold_history: Array = []
var _gold_left := 0.0


func _ready() -> void:
	net = get_tree().root.get_node_or_null(DedicatedServer.NODE_NAME)
	_top = TopBar.new()
	add_child(_top)
	var bar := TopBar.bar_size()
	_anchor(_top, 0.5, 0.0, 0.5, 0.0, -bar.x / 2.0, 0, bar.x / 2.0, bar.y)

	_status = _label(15)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_anchor(_status, 0.5, 0.0, 0.5, 0.0, -300, bar.y + 6, 300, bar.y + 28)

	_minimap = Minimap.new()
	add_child(_minimap)
	if Game.lanes.size() > 1:
		_anchor(_minimap, 1.0, 1.0, 1.0, 1.0, -246, -246, -16, -16)
	else:
		_anchor(_minimap, 1.0, 1.0, 1.0, 1.0, -286, -112, -16, -16)

	_feed = KillFeed.new()
	_feed.centered = false
	add_child(_feed)
	_anchor(_feed, 1.0, 0.0, 1.0, 0.0, -420, 16, -16, 186)

	_list = Control.new()
	_list.draw.connect(_draw_list)
	_list.gui_input.connect(_on_list_input)
	add_child(_list)
	_anchor(_list, 0.0, 0.0, 0.0, 0.0, 16, 16, 16 + LIST_WIDTH, 16 + 400)

	_follow_panel = Control.new()
	_follow_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_follow_panel.draw.connect(_draw_follow)
	add_child(_follow_panel)
	_anchor(_follow_panel, 0.5, 1.0, 0.5, 1.0, -FOLLOW_SIZE.x / 2.0, -16 - FOLLOW_SIZE.y - 22, FOLLOW_SIZE.x / 2.0, -38)

	_help = _label(13)
	_help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_help.modulate = Color(1, 1, 1, 0.75)
	_help.text = "1-9, 0 or click a name: follow   Space, arrows or WASD: free camera   O: auto director   V: vision   I: gold graph   U: hide HUD   Tab: scoreboard   Esc: leave"
	_anchor(_help, 0.0, 1.0, 1.0, 1.0, 16, -30, -270, -8)

	_graph = Control.new()
	_graph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_graph.visible = false
	_graph.draw.connect(_draw_graph)
	add_child(_graph)
	_anchor(_graph, 1.0, 0.0, 1.0, 0.0, -16 - GRAPH_SIZE.x, 196, -16, 196 + GRAPH_SIZE.y)

	_scores = Scoreboard.new()
	_scores.visible = false
	add_child(_scores)
	_anchor(_scores, 0.5, 0.5, 0.5, 0.5, -Scoreboard.WIDTH / 2.0, -100, Scoreboard.WIDTH / 2.0, 100)

	Game.match_ended.connect(_on_match_ended)
	(func() -> void: notice("Spectating %s" % Game.map_name(), DarkRelay.UI_LINE)).call_deferred()


func _process(delta: float) -> void:
	_order = _voyagers()
	if following != null and not is_instance_valid(following):
		following = null
	_sample_gold(delta)
	if director:
		_shot_time += delta
		_director_left -= delta
		if _director_left <= 0.0:
			_director_left = DIRECTOR_EVERY
			_direct()
	if cam != null:
		# Panning by key or screen edge takes the camera off the Voyager
		# (and away from the director).
		if (following != null or director) and _panning():
			set_follow(null)
		cam.follow = following
		cam.locked = following != null
	var rows := _order.size() + Scoreboard.display_teams().size()
	_list.custom_minimum_size = Vector2(LIST_WIDTH, rows * ROW_H + 8)
	_list.offset_bottom = _list.offset_top + rows * ROW_H + 8
	_list.queue_redraw()
	_follow_panel.visible = following != null
	_follow_panel.queue_redraw()
	var shot := "following " + _name_of(following) if following != null else "free camera"
	if director:
		shot = "auto director" + (", " + _name_of(following) if following != null else "")
	var delay := net.display_spectator_delay if net != null else 0.0
	var delay_text := "off" if delay == 0.0 else "%s s" % str(delay).trim_suffix(".0")
	_status.text = "Spectating   %s   Vision: %s   Delay: %s" % [shot, vision_label(), delay_text]
	if _graph.visible:
		_graph.queue_redraw()
	_scores.visible = Input.is_action_pressed("scoreboard")
	if _post_game != null:
		_post_game.visible = not _scores.visible


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return
	var k: int = event.physical_keycode
	var i := NUMBER_KEYS.find(k)
	if i >= 0 and not event.ctrl_pressed and not event.alt_pressed:
		if i < _order.size():
			set_follow(_order[i])
		get_viewport().set_input_as_handled()
	elif k == KEY_O:
		set_director(not director)
		get_viewport().set_input_as_handled()
	elif k == KEY_I:
		_graph.visible = not _graph.visible
		get_viewport().set_input_as_handled()
	elif k == KEY_U:
		set_hud_hidden(visible)
		get_viewport().set_input_as_handled()
	elif k == KEY_SPACE:
		set_follow(null)
		get_viewport().set_input_as_handled()
	elif k == KEY_V:
		cycle_vision()
		get_viewport().set_input_as_handled()


## Follows `c` (a Voyager), or frees the camera where it is (null). Either
## way the camera is ours again, so the director stops.
func set_follow(c) -> void:
	if director:
		director = false
		notice("Auto director off", DarkRelay.UI_LINE)
	following = c
	if c == null and cam != null:
		cam.follow = null
		cam.locked = false


## Turns the auto director on (it picks a shot right away) or off (the
## camera stays on whoever it was following).
func set_director(on: bool) -> void:
	director = on
	_shot_score = 0.0
	_shot_time = DIRECTOR_HOLD
	_director_left = 0.0
	notice("Auto director %s" % ("on" if on else "off"), DarkRelay.UI_LINE)
	if on:
		_direct()


## Hides every panel for a clean shot, or brings them back.
func set_hud_hidden(hide_it: bool) -> void:
	visible = not hide_it
	if not hide_it:
		notice("HUD shown (U hides it)", DarkRelay.UI_LINE)


## How much is going on around Voyager `c`: enemy Voyagers close by count
## most, then nearby allies (only once there are enemies), missing health
## and anyone dead or dying in the area. 0 is a quiet lane.
static func fight_score(c, units: Array) -> float:
	if c == null or not is_instance_valid(c) or not c.alive:
		return 0.0
	var enemies := 0
	var allies := 0
	var hurt: float = 1.0 - c.hp / maxf(c.max_hp, 1.0)
	for u in units:
		if u == c or not is_instance_valid(u) or not u.is_champion or not u.alive:
			continue
		if Game.flat_dist(u.global_position, c.global_position) > FIGHT_RADIUS:
			continue
		if u.team == c.team:
			allies += 1
		else:
			enemies += 1
		hurt += 1.0 - u.hp / maxf(u.max_hp, 1.0)
	if enemies == 0:
		return 0.0
	return enemies * 2.0 + allies + hurt * 1.5


## The director's pick: the Voyager in the biggest fight, kept for
## DIRECTOR_HOLD seconds and replaced only by a fight DIRECTOR_MARGIN times
## bigger (or when ours ends). With no fight anywhere it stays where it is,
## or picks the first living Voyager.
func _direct() -> void:
	var best = null
	var best_score := 0.0
	for c in _order:
		var sc := fight_score(c, _order)
		if sc > best_score:
			best = c
			best_score = sc
	var current := fight_score(following, _order) if following != null and is_instance_valid(following) else 0.0
	_shot_score = current
	var cut := false
	if best != null and best != following:
		if following == null or current <= 0.0:
			cut = true
		elif _shot_time >= DIRECTOR_HOLD and best_score > current * DIRECTOR_MARGIN:
			cut = true
	if best == null and (following == null or not following.alive):
		for c in _order:
			if c.alive:
				best = c
				cut = c != following
				break
	if cut and best != null:
		following = best
		_shot_time = 0.0
		_shot_score = best_score


## Adds a gold graph point every GOLD_EVERY seconds of match time.
func _sample_gold(delta: float) -> void:
	_gold_left -= delta
	if _gold_left > 0.0 or _order.is_empty():
		return
	_gold_left = GOLD_EVERY
	var row := {}
	for t in Scoreboard.display_teams():
		row[t] = Scoreboard.team_gold(t)
	gold_history.append([Game.match_time, row])
	if gold_history.size() > GOLD_POINTS:
		gold_history.pop_front()


## The lines the gold graph draws: {team: [leads]}. Two teams: one line, the
## first team's lead (negative when behind). More: each team against the
## average of all of them.
func gold_lines() -> Dictionary:
	var teams: Array = Scoreboard.display_teams()
	var out := {}
	if teams.size() == 2:
		out[teams[0]] = gold_history.map(func(s): return float(s[1].get(teams[0], 0) - s[1].get(teams[1], 0)))
		return out
	for t in teams:
		out[t] = gold_history.map(func(s):
			var sum := 0.0
			for tt in teams:
				sum += s[1].get(tt, 0)
			return float(s[1].get(t, 0)) - sum / teams.size())
	return out


## Steps the fog through all teams, then each team in play.
func cycle_vision() -> void:
	var options: Array = [-1]
	options.append_array(Scoreboard.display_teams())
	var at := options.find(Game.spectate_team)
	Game.spectate_team = options[(at + 1) % options.size()]
	notice("Vision: %s" % vision_label(), DarkRelay.UI_LINE)


func vision_label() -> String:
	return "all teams" if Game.spectate_team < 0 else Game.team_name(Game.spectate_team)


## A line in the kill feed (server notices, vision changes).
func notice(text: String, col := Color(0.85, 0.87, 0.92)) -> void:
	if _feed != null and text != "":
		_feed.add_line(text, col)


## Every Voyager, team by team in display order, then by net id.
func _voyagers() -> Array:
	var out: Array = []
	for t in Scoreboard.display_teams():
		var team: Array = []
		for u in Game.units:
			if is_instance_valid(u) and u.is_champion and u.team == t:
				team.append(u)
		team.sort_custom(func(a, b) -> bool: return a.get_meta("net_id", 0) < b.get_meta("net_id", 0))
		out.append_array(team)
	return out


func _panning() -> bool:
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return false
	for k in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_W, KEY_A, KEY_S, KEY_D]:
		if Input.is_key_pressed(k):
			return true
	return false


static func _name_of(c) -> String:
	if c == null or not is_instance_valid(c):
		return ""
	var who: String = c.player_name if str(c.player_name) != "" else c.unit_name
	return who if who == c.unit_name else "%s (%s)" % [who, c.unit_name]


# ------------------------------------------------------------- drawing

func _draw_list() -> void:
	var font := _list.get_theme_default_font()
	var box := DarkRelay.panel_style(Color(DarkRelay.UI_LINE, 0.5), 1, 10)
	box.bg_color.a = 0.82
	_list.draw_style_box(box, Rect2(Vector2.ZERO, _list.size))
	var y := 4.0
	var n := 0
	for t in Scoreboard.display_teams():
		var col := Game.team_color(t)
		var out := Game.eliminated.has(t)
		_list.draw_string(font, Vector2(10, y + 17), Game.team_name(t) + (" (out)" if out else ""),
			HORIZONTAL_ALIGNMENT_LEFT, LIST_WIDTH - 20, 13, col.lightened(0.25))
		y += ROW_H
		for c in _order:
			if c.team != t:
				continue
			var key := str((n + 1) % 10) if n < 10 else " "
			if c == following:
				_list.draw_rect(Rect2(4, y + 1, LIST_WIDTH - 8, ROW_H - 2), Color(col, 0.28))
			var name_col := Color(1, 1, 1) if c.alive else COL_DIM
			_list.draw_string(font, Vector2(10, y + 17), key, HORIZONTAL_ALIGNMENT_LEFT, 14, 13, COL_DIM)
			_list.draw_string(font, Vector2(28, y + 17), SpectatorHud._short(_name_of(c), 22),
				HORIZONTAL_ALIGNMENT_LEFT, 150, 14, name_col)
			var score := "%d  %d/%d/%d" % [c.level, c.kills, c.deaths, c.assists]
			if not c.alive and c.respawn_left > 0.0:
				score = "%ds" % int(ceilf(c.respawn_left))
			_list.draw_string(font, Vector2(170, y + 17), score, HORIZONTAL_ALIGNMENT_RIGHT, LIST_WIDTH - 180, 13, COL_DIM)
			y += ROW_H
			n += 1


func _draw_follow() -> void:
	var c = following
	if c == null or not is_instance_valid(c):
		return
	var font := _follow_panel.get_theme_default_font()
	var w := FOLLOW_SIZE.x
	var col := Game.team_color(c.team)
	var box := DarkRelay.panel_style(Color(col, 0.7), 1, 10)
	box.bg_color.a = 0.86
	_follow_panel.draw_style_box(box, Rect2(Vector2.ZERO, FOLLOW_SIZE))
	_follow_panel.draw_string(font, Vector2(14, 24), _name_of(c), HORIZONTAL_ALIGNMENT_LEFT, w - 120, 17, col.lightened(0.3))
	_follow_panel.draw_string(font, Vector2(w - 110, 24), "level %d" % c.level, HORIZONTAL_ALIGNMENT_RIGHT, 96, 15, Color(1, 1, 1))
	_bar(Vector2(14, 34), w - 28, c.hp / maxf(c.max_hp, 1.0), Color(0.35, 0.85, 0.4),
		"%d / %d" % [int(c.hp), int(c.max_hp)] if c.alive else "respawn %ds" % int(ceilf(maxf(c.respawn_left, 0.0))))
	if c.uses_mana():
		_bar(Vector2(14, 52), w - 28, c.net_mana_ratio, Color(0.35, 0.6, 1.0), "")
	var items: Array = []
	for slot in Inventory.ITEM_SLOTS:
		var it = c.inventory.get_slot(slot) if c.inventory != null else null
		if it != null:
			items.append(it.display_name if "display_name" in it and str(it.display_name) != "" else str(it.id))
	var line := "%d/%d/%d   %d CS   %s gold" % [c.kills, c.deaths, c.assists, c.cs, Scoreboard.fmt_gold(Scoreboard.net_worth(c))]
	_follow_panel.draw_string(font, Vector2(14, 78), line, HORIZONTAL_ALIGNMENT_LEFT, w - 28, 13, Color(1, 1, 1))
	_follow_panel.draw_string(font, Vector2(14, 96), ", ".join(items) if not items.is_empty() else "no items yet",
		HORIZONTAL_ALIGNMENT_LEFT, w - 28, 12, COL_DIM)


func _draw_graph() -> void:
	var font := _graph.get_theme_default_font()
	var box := DarkRelay.panel_style(Color(DarkRelay.UI_LINE, 0.5), 1, 10)
	box.bg_color.a = 0.84
	_graph.draw_style_box(box, Rect2(Vector2.ZERO, GRAPH_SIZE))
	var teams: Array = Scoreboard.display_teams()
	var title := "Gold lead" if teams.size() == 2 else "Gold against the average"
	_graph.draw_string(font, Vector2(12, 20), title, HORIZONTAL_ALIGNMENT_LEFT, 200, 14, Color(1, 1, 1))
	var lines := gold_lines()
	var plot := Rect2(12, 30, GRAPH_SIZE.x - 24, GRAPH_SIZE.y - 42)
	var mid := plot.position.y + plot.size.y / 2.0
	_graph.draw_line(Vector2(plot.position.x, mid), Vector2(plot.end.x, mid), Color(1, 1, 1, 0.25), 1.0)
	if gold_history.size() < 2:
		_graph.draw_string(font, Vector2(12, mid - 6), "Gathering data...", HORIZONTAL_ALIGNMENT_CENTER, plot.size.x, 12, COL_DIM)
		return
	var peak := 500.0
	for t in lines:
		for v in lines[t]:
			peak = maxf(peak, absf(v))
	var n: int = gold_history.size()
	for t in lines:
		var pts := PackedVector2Array()
		var vals: Array = lines[t]
		for i in n:
			pts.append(Vector2(plot.position.x + plot.size.x * i / float(n - 1),
				mid - (vals[i] / peak) * plot.size.y / 2.0))
		var col := Game.team_color(t)
		if teams.size() == 2:
			# One line: the first team's color above the middle, the
			# other's below.
			col = Game.team_color(teams[0]) if vals[-1] >= 0.0 else Game.team_color(teams[1])
		_graph.draw_polyline(pts, col, 2.0, true)
	var now: float = lines[lines.keys()[0]][-1]
	var lead_text := ""
	if teams.size() == 2:
		var ahead: int = teams[0] if now >= 0.0 else teams[1]
		lead_text = "%s +%s" % [Game.team_name(ahead), Scoreboard.fmt_gold(int(absf(now)))]
		_graph.draw_string(font, Vector2(GRAPH_SIZE.x - 232, 20), lead_text, HORIZONTAL_ALIGNMENT_RIGHT, 220, 13,
			Game.team_color(ahead).lightened(0.25))
	_graph.draw_string(font, Vector2(plot.end.x - 120, plot.end.y + 10), "±%s" % Scoreboard.fmt_gold(int(peak)),
		HORIZONTAL_ALIGNMENT_RIGHT, 120, 10, COL_DIM)


func _bar(at: Vector2, w: float, ratio: float, col: Color, text: String) -> void:
	_follow_panel.draw_rect(Rect2(at, Vector2(w, 12)), Color(0, 0, 0, 0.6))
	_follow_panel.draw_rect(Rect2(at, Vector2(w * clampf(ratio, 0.0, 1.0), 12)), col)
	if text != "":
		var font := _follow_panel.get_theme_default_font()
		_follow_panel.draw_string(font, at + Vector2(0, 11), text, HORIZONTAL_ALIGNMENT_CENTER, w, 11, Color(1, 1, 1))


static func _short(s: String, n: int) -> String:
	return s if s.length() <= n else s.left(n - 1) + "…"


func _on_list_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	var y := 4.0
	for t in Scoreboard.display_teams():
		y += ROW_H
		for c in _order:
			if c.team != t:
				continue
			if event.position.y >= y and event.position.y < y + ROW_H:
				set_follow(c)
				_list.accept_event()
				return
			y += ROW_H


# ------------------------------------------------------------ match end

func _on_match_ended(winner_team: int) -> void:
	var rows: Array = net.final_stats if net != null and not net.final_stats.is_empty() \
		else MatchStats.summary_rows(winner_team)
	_post_game = PostGameScreen.new()
	_post_game.winner_team = winner_team
	_post_game.online = true
	_post_game.my_team = -1
	_post_game.match_seconds = Game.match_time
	var sizes := {}
	for r in rows:
		sizes[r.team] = sizes.get(r.team, 0) + 1
	_post_game.map_name = MatchSetup.map_name(sizes.values().max() if not sizes.is_empty() else 1, Game.map_id)
	if net != null:
		_post_game.next_draft_in = net.results_time
	_post_game.set_rows(rows)
	add_child(_post_game)
	var h := _post_game.height()
	_anchor(_post_game, 0.5, 0.5, 0.5, 0.5, -PostGameScreen.WIDTH / 2.0, -h / 2.0, PostGameScreen.WIDTH / 2.0, h / 2.0)


# --------------------------------------------------------------- helpers

func _label(font_size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _anchor(c: Control, al: float, at: float, ar: float, ab: float, ol: float, ot: float, o_r: float, ob: float) -> void:
	c.anchor_left = al
	c.anchor_top = at
	c.anchor_right = ar
	c.anchor_bottom = ab
	c.offset_left = ol
	c.offset_top = ot
	c.offset_right = o_r
	c.offset_bottom = ob
