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
##     items.
## The server sends a spectator every unit with no fog. Team vision is worked
## out on this client from the units' positions (core/vision.gd), the same
## rules the server uses, so it can differ from the server's for a moment.

const LIST_WIDTH := 250.0
const ROW_H := 24.0
const FOLLOW_SIZE := Vector2(460, 104)
const COL_DIM := Color(0.72, 0.74, 0.8)
const NUMBER_KEYS := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0]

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
var _status: Label
var _help: Label
var _post_game: PostGameScreen
## Voyagers in list order (team by team), rebuilt every frame.
var _order: Array = []


func _ready() -> void:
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
	_help.text = "1-9, 0 or click a name: follow   Space, arrows or WASD: free camera   V: vision   Tab: scoreboard   Wheel: zoom   Esc: leave"
	_anchor(_help, 0.0, 1.0, 1.0, 1.0, 16, -30, -270, -8)

	_scores = Scoreboard.new()
	_scores.visible = false
	add_child(_scores)
	_anchor(_scores, 0.5, 0.5, 0.5, 0.5, -Scoreboard.WIDTH / 2.0, -100, Scoreboard.WIDTH / 2.0, 100)

	Game.match_ended.connect(_on_match_ended)
	(func() -> void: notice("Spectating %s" % Game.map_name(), DarkRelay.UI_LINE)).call_deferred()


func _process(_delta: float) -> void:
	_order = _voyagers()
	if following != null and not is_instance_valid(following):
		following = null
	if cam != null:
		# Panning by key or screen edge takes the camera off the Voyager.
		if following != null and _panning():
			set_follow(null)
		cam.follow = following
		cam.locked = following != null
	var rows := _order.size() + Scoreboard.display_teams().size()
	_list.custom_minimum_size = Vector2(LIST_WIDTH, rows * ROW_H + 8)
	_list.offset_bottom = _list.offset_top + rows * ROW_H + 8
	_list.queue_redraw()
	_follow_panel.visible = following != null
	_follow_panel.queue_redraw()
	_status.text = "Spectating   %s   Vision: %s" % [
		"following " + _name_of(following) if following != null else "free camera", vision_label()]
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
	elif k == KEY_SPACE:
		set_follow(null)
		get_viewport().set_input_as_handled()
	elif k == KEY_V:
		cycle_vision()
		get_viewport().set_input_as_handled()


## Follows `c` (a Voyager), or frees the camera where it is (null).
func set_follow(c) -> void:
	following = c
	if c == null and cam != null:
		cam.follow = null
		cam.locked = false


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
	var net = get_tree().root.get_node_or_null(DedicatedServer.NODE_NAME)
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
