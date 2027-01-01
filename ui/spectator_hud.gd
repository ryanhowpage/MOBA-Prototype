class_name SpectatorHud
extends CanvasLayer
## The screen of an online spectator (net/client_world.gd builds it when the
## server welcomes us with no Voyager). Read-only, like the player HUD: the
## top bar, minimap, kill feed, Tab scoreboard and post-game screen, plus
## what only a spectator needs:
##   - a broadcast-style scoreboard along the bottom (ui/spectator_scoreboard.gd):
##     every Voyager with portrait, level, health, K/D/A, CS and items, and
##     each team's kills, gold and towers. Click a row, or press its number
##     (1-9, then 0 for the tenth; shown on the row), to follow it;
##   - free camera: Space, or pan with the arrow keys, WASD or the screen edge
##     (panning stops following); Ctrl+Shift+wheel zooms much further than
##     the plain wheel (core/camera_rig.gd);
##   - V steps through the fog of war: all teams (no fog), then each team's
##     own vision, so a caster can show what one side knows;
##   - a panel for the followed Voyager (top left): level, health, mana,
##     abilities with cooldowns, score, gold and items (ui/follow_panel.gd);
##   - the neutral objectives and when they come back (ui/objective_board.gd);
##   - O: the auto director, which follows the Voyager in the biggest fight
##     (enemies close by, low health, recent deaths) and only cuts away when
##     another fight is clearly bigger and the shot has run a few seconds.
##     Picking a Voyager or panning hands the camera back;
##   - I: the gold graph, each team's net worth lead over the match (one lead
##     line in 5v5, each team against the average in 3v3v3);
##   - U: hide the whole HUD for a clean broadcast shot (U again brings it
##     back).
##   - F1 to F4: this map's saved cameras (core/shot_finder.gd).
## In the Relay Spectator (core/spectator_app.gd) this window is the Broadcast
## Window that OBS captures: one bar on top (ui/broadcast_bar.gd), no hints or
## messages, and the buttons in a Control Window of its own (C opens it,
## ui/control_window.gd).
## It also has the stats graphics and scenes: Team Stats, Player Card, Head To
## Head, Damage, Gold Story (in place of the small gold graph), As It Stands,
## Standings and Player Of The Match (ui/broadcast_graphics.gd).
## Every key here is a Spectator action in Settings > Key bindings (scope
## "spectate", core/keybinds.gd), rebindable apart from the player's keys;
## the letters above are the defaults.
## The server sends a spectator every unit with no fog. Team vision is worked
## out on this client from the units' positions (core/vision.gd), the same
## rules the server uses, so it can differ from the server's for a moment.

const FOLLOW_SIZE := FollowPanel.SIZE
const COL_DIM := Color(0.72, 0.74, 0.8)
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

var _instant_replay: RefereeReplay
var _panels := Control.new()
var _top: TopBar
var _minimap: Minimap
var _feed: KillFeed
var _scores: Scoreboard
var _board: SpectatorScoreboard
var _follow_panel: FollowPanel
var _objectives: ObjectiveBoard
## The Relay Spectator's Control Window, or null in the game itself.
var control: ControlWindow
## The Relay Spectator, live matches: shows moments again. Null otherwise.
var replay: InstantReplay
## The Relay Spectator's stats graphics and scenes. Null in the game itself.
var graphics: BroadcastGraphics
var _app := SpectatorApp.on()
var net: DedicatedServer
var _status: Label
var _help: Label
var _post_game: PostGameScreen
## Whether the HUD comes back when the results leave the Summary.
var _shown := true
## The match has ended: its ending or the results are showing.
var _over := false
var _final_rows: Array = []
var _match_label := ""
## Voyagers in number key order (team by team), rebuilt every frame.
var _order: Array = []
## The auto director is driving the camera.
var director := false
var _director_left := 0.0
var _shot_time := 0.0
var _graph: Control
## [match seconds, {team: net worth}] samples for the gold graph.
var gold_history: Array = []
var _gold_left := 0.0
## Keybinds.version the help line was written for.
var _help_version := -1
var _help_width := 0.0
## The broadcast stream bar (ui/stream_bar.gd) on its own canvas layer, so it
## stays when the HUD is hidden; the spectate_broadcast key switches it.
var _stream: StreamBar
var _stream_layer: CanvasLayer
var _stream_on := false
var _stream_set := false


func _ready() -> void:
	net = get_tree().root.get_node_or_null(DedicatedServer.NODE_NAME)
	_panels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panels)
	_fit_panels()
	_top = TopBar.new()
	_top.roster = false
	_panels.add_child(_top)
	var bar := TopBar.bar_size()
	_anchor(_top, 0.5, 0.0, 0.5, 0.0, -bar.x / 2.0, 0, bar.x / 2.0, bar.y)

	_status = _label(DarkRelay.FS_SMALL)
	_status.add_theme_stylebox_override("normal", _strip_style())
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_anchor(_status, 0.5, 0.0, 0.5, 0.0, -300, bar.y + 6, 300, bar.y + 28)

	_minimap = Minimap.new()
	_panels.add_child(_minimap)
	if Game.lanes.size() > 1:
		_anchor(_minimap, 1.0, 1.0, 1.0, 1.0, -246, -246, -16, -16)
	else:
		_anchor(_minimap, 1.0, 1.0, 1.0, 1.0, -286, -112, -16, -16)

	_feed = KillFeed.new()
	_feed.centered = false
	_panels.add_child(_feed)
	_anchor(_feed, 1.0, 0.0, 1.0, 0.0, -420, 16, -16, 186)

	_board = SpectatorScoreboard.new()
	_board.voyager_clicked.connect(set_follow)
	_panels.add_child(_board)

	_follow_panel = FollowPanel.new()
	_follow_panel.position = Vector2(16, 16)
	_panels.add_child(_follow_panel)
	_objectives = ObjectiveBoard.new()
	_panels.add_child(_objectives)

	_help = _label(13)
	_help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_help.add_theme_color_override("font_color", DarkRelay.TEXT_2)
	_help.add_theme_stylebox_override("normal", _strip_style())
	_anchor(_help, 0.0, 1.0, 1.0, 1.0, 16, -30, -16, -8)

	_graph = Control.new()
	_graph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_graph.visible = false
	_graph.draw.connect(_draw_graph)
	_panels.add_child(_graph)
	_anchor(_graph, 1.0, 0.0, 1.0, 0.0, -16 - GRAPH_SIZE.x, 196, -16, 196 + GRAPH_SIZE.y)

	_scores = Scoreboard.new()
	_scores.visible = false
	add_child(_scores)
	_anchor(_scores, 0.5, 0.5, 0.5, 0.5, -Scoreboard.WIDTH / 2.0, -100, Scoreboard.WIDTH / 2.0, 100)

	_stream_layer = CanvasLayer.new()
	_stream_layer.layer = 2
	add_child(_stream_layer)
	_stream = BroadcastBar.new() if _app else StreamBar.new()
	_stream.visible = false
	_stream_layer.add_child(_stream)

	if _app:
		for hint in [_top, _status, _help]:
			hint.hide()
		if net != null and not net.replaying:
			replay = InstantReplay.new()
			replay.hud = self
			replay.net = net
			add_child(replay)
		graphics = BroadcastGraphics.new()
		graphics.hud = self
		add_child(graphics)
		var deck := CasterDeck.new()
		deck.hud = self
		add_child(deck)
		# Its keys work here too.
		HowItWorks.instance(get_tree())
		control = ControlWindow.new()
		control.hud = self
		add_child(control)
		control.show()

	Game.match_ended.connect(_on_match_ended)
	(func() -> void: notice("Spectating %s" % Game.map_name(), DarkRelay.UI_LINE)).call_deferred()


func _process(delta: float) -> void:
	var can_rewind := not _app and net != null and not _over and RefereeReplay.eligible(net.lobby, net.spectating, net.replaying)
	if can_rewind and _instant_replay == null:
		_instant_replay = RefereeReplay.new()
		_instant_replay.net = net
		add_child(_instant_replay)
	elif not can_rewind and _instant_replay != null:
		_instant_replay.hide()
		_instant_replay.queue_free()
		_instant_replay = null
	_order = _voyagers()
	if following != null and not is_instance_valid(following):
		following = null
	# Instant replays show old scores. Keep the live graph on its own clock.
	if replay == null or not replay.on_air():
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
		# With the buttons in their own window the mouse is usually there.
		cam.edge_pan = control == null or not control.visible
	if _help_version != Keybinds.version:
		_help_version = Keybinds.version
		_help.autowrap_mode = TextServer.AUTOWRAP_OFF
		_help.text = help_text()
		_help_width = _help.get_minimum_size().x
	_fit_panels()
	_place_board()
	_place_stream()
	# A replay goes out with the score bar and its own notes only.
	var airing := replay != null and replay.on_air()
	for panel: Control in [_board, _minimap, _feed]:
		panel.visible = not airing
	if graphics != null and graphics.covers_scoreboard():
		_board.hide()
	_follow_panel.visible = following != null and not airing
	_follow_panel.champ = following
	_follow_panel.bonds = MatchBonds.with(following, _order) if following != null else []
	var world := get_parent() as ClientWorld
	if world != null:
		_follow_panel.cooldowns = world.watch_cooldowns.get(following.get_meta("net_id", 0), {}) if following != null else {}
		_objectives.rows = world.watch_objectives if not airing else []
	var shot := "Following " + _name_of(following) if following != null else "Free Camera"
	if director:
		shot = "Auto Director" + (", " + _name_of(following) if following != null else "")
	var delay := net.display_spectator_delay if net != null else 0.0
	var delay_text := "Off" if delay == 0.0 else "%s s" % str(delay).trim_suffix(".0")
	_status.text = "Spectating   %s   Vision: %s   Delay: %s" % [shot, vision_label(), delay_text]
	var half := _status.get_minimum_size().x * 0.5
	_status.offset_left = -half
	_status.offset_right = half
	if _graph.visible:
		_graph.queue_redraw()
	_scores.visible = not get_tree().has_group(&"referee_match_replay") \
		and not (get_viewport().gui_get_focus_owner() is LineEdit) \
		and InputMap.has_action("spectate_scoreboard") and Input.is_action_pressed("spectate_scoreboard")
	if _post_game != null:
		_post_game.visible = not _scores.is_visible_in_tree()


func _unhandled_input(event: InputEvent) -> void:
	if not ((event is InputEventKey or event is InputEventMouseButton) and event.pressed and not event.is_echo()):
		return
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return
	# The Full Match Replay overlay covers the live view: its keys stay out of it.
	if get_tree().has_group(&"referee_match_replay"):
		return
	for i in Keybinds.SPECTATE_FOLLOW.size():
		if Keybinds.pressed(event, Keybinds.SPECTATE_FOLLOW[i]):
			if i < _order.size():
				set_follow(_order[i])
			get_viewport().set_input_as_handled()
			return
	for i in Keybinds.SPECTATE_CAMERAS.size():
		if Keybinds.pressed(event, Keybinds.SPECTATE_CAMERAS[i]):
			go_to_camera(i)
			get_viewport().set_input_as_handled()
			return
	if replay != null and Keybinds.pressed(event, "spectate_replay_recent"):
		replay.press_key("recent")
	elif replay != null and Keybinds.pressed(event, "spectate_replay_kill"):
		replay.press_key("kill")
	elif replay != null and Keybinds.pressed(event, "spectate_live"):
		replay.back_to_live()
	elif control != null and Keybinds.pressed(event, "spectate_control"):
		control.show()
		control.grab_focus()
	elif graphics != null and _graphic_key(event):
		pass
	elif Keybinds.pressed(event, "spectate_director"):
		set_director(not director)
	elif Keybinds.pressed(event, "spectate_gold_graph"):
		toggle_graph()
	elif Keybinds.pressed(event, "spectate_hide_hud"):
		set_hud_hidden(visible)
	elif Keybinds.pressed(event, "spectate_free_camera"):
		set_follow(null)
	elif Keybinds.pressed(event, "spectate_vision"):
		cycle_vision()
	elif Keybinds.pressed(event, "spectate_broadcast"):
		set_stream_bar(not _stream_on)
	else:
		return
	get_viewport().set_input_as_handled()


## Brings up or takes down the stats graphic whose key this is.
func _graphic_key(event: InputEvent) -> bool:
	for what in BroadcastGraphics.ACTIONS:
		if Keybinds.pressed(event, BroadcastGraphics.ACTIONS[what]):
			graphics.press(what)
			return true
	return false


## The key reminder along the bottom, from the current Spectator binds.
func help_text() -> String:
	var k := func(action: String) -> String: return Keybinds.short_label(action, "-")
	var first: String = k.call(Keybinds.SPECTATE_FOLLOW[0])
	var last: String = k.call(Keybinds.SPECTATE_FOLLOW[Keybinds.SPECTATE_FOLLOW.size() - 1])
	var pan := "/".join(["spectate_pan_up", "spectate_pan_left", "spectate_pan_down", "spectate_pan_right"].map(k))
	return "%s-%s Or Click A Row: Follow   %s: Free Camera   %s: Pan   Ctrl+Shift+Wheel: Zoom   %s: Auto Director   %s: Vision   %s: Gold Graph   %s: Hide HUD   %s: Stream Bar   %s: Scoreboard   Esc Opens The Menu" % [
		first, last, k.call("spectate_free_camera"), pan, k.call("spectate_director"), k.call("spectate_vision"),
		k.call("spectate_gold_graph"), k.call("spectate_hide_hud"), k.call("spectate_broadcast"), k.call("spectate_scoreboard")]


## Shows or hides the stream bar (B).
func set_stream_bar(on: bool) -> void:
	_stream_on = on
	_stream_set = true
	notice(("Stream bar on (%s hides it)" if on else "Stream bar off (%s shows it)") % Keybinds.short_label("spectate_broadcast", "B"), DarkRelay.UI_LINE)


## Keep the side panels clear of the clock and leave room for the objectives,
## feed and graph above a five-row board. The replay strip and stream bar
## have separate canvas layers, so reserve their actual screen space.
func _fit_panels() -> void:
	var room := get_viewport().get_visible_rect().size
	if net != null and net.replaying:
		room.y -= ReplayPlayer.STRIP_HEIGHT
	room = room.max(Vector2.ONE)
	var fit := 1.0 if _app else minf(1.0, minf(room.x / 1700.0, room.y / 840.0))
	_panels.scale = Vector2.ONE * fit
	_panels.size = room / fit


## Feeds the stream bar and keeps it top center, with the match clock bar and
## the status line moved down under it while it shows.
func _place_stream() -> void:
	var c: Dictionary = net.lobby.get("comp", {}) if net != null else {}
	_stream.comp = c
	if not _stream_set:
		_stream_on = _app or StreamBar.wanted(c)
	if _stream is BroadcastBar and not _over:
		# The series moves on to its next game with the result.
		_match_label = _stream.label()
	# The Tab scoreboard and the post-game screen go over the bar.
	_stream.visible = _stream_on and not _scores.is_visible_in_tree() and _post_game == null
	var drop := 0.0
	if _stream_on:
		_stream.teams = Game.teams()
		_stream.match_label = net.match_name if net != null else ""
		var sz := BroadcastBar.size_for(Game.team_count) if _app else StreamBar.bar_size(Game.team_count)
		var w := get_viewport().get_visible_rect().size.x
		# Drawn for a 1920 px wide stream; smaller windows shrink it.
		var k := minf(1.0, w / 1920.0)
		_stream.size = sz
		_stream.scale = Vector2(k, k)
		_stream.position = Vector2((w - sz.x * k) / 2.0, 0)
		drop = sz.y * k / _panels.scale.y + 6.0
		if _app:
			drop += BroadcastBar.LABEL_H * k
	# The follow panel and kill feed step down when the bar would cover them.
	var left := _stream.position.x / _panels.scale.x if _stream_on else INF
	var push := drop + 10.0 if left < 16 + FOLLOW_SIZE.x + 8 else 16.0
	_follow_panel.position.y = push
	if _instant_replay != null:
		_instant_replay.replay_button.position.y = (push + _follow_panel.height()) * _panels.scale.y + 8
		_instant_replay.full_button.position = _instant_replay.replay_button.position + Vector2(0, _instant_replay.replay_button.size.y + 4)
	_objectives.position = Vector2(_panels.size.x - 16.0 - ObjectiveBoard.WIDTH, push)
	if _objectives.visible:
		push += _objectives.size.y + 8.0
	_feed.offset_top = push
	_feed.offset_bottom = push + 170
	_graph.offset_top = push + 180
	_graph.offset_bottom = push + 180 + GRAPH_SIZE.y
	var bar := TopBar.bar_size()
	_top.offset_top = drop
	_top.offset_bottom = drop + bar.y
	_status.offset_top = drop + bar.y + 6
	_status.offset_bottom = drop + bar.y + 28


## Centers the bottom scoreboard between the screen edges (clear of the
## minimap in the corner), shrinking it on narrow screens, and keeps the help
## line just above it.
func _place_board() -> void:
	_board.order = _order
	_board.following = following
	var full := SpectatorScoreboard.size_for(Scoreboard.display_teams(), _order)
	var vp := _panels.size
	# The minimap's corner (wider on one-lane maps), kept free on both sides
	# so the scoreboard stays centered.
	var corner := corner_width()
	var reserve := corner * 2.0
	var s := clampf((vp.x - reserve) / full.x, 0.55, 1.0)
	_board.size = full
	_board.scale = Vector2(s, s)
	var board_top := -full.y * s - 8.0
	_board.position = Vector2((vp.x - full.x * s) / 2.0, vp.y + board_top)
	# Measure the unwrapped line even when the previous window needed wrapping.
	var available := maxf(1.0, vp.x - 16.0 - corner)
	_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if _help_width > available else TextServer.AUTOWRAP_OFF
	var spare := maxf(0.0, (available - _help_width) * 0.5)
	_help.offset_left = 16.0 + spare
	_help.offset_right = -corner - spare
	_help.offset_bottom = board_top - 2.0
	_help.offset_top = _help.offset_bottom - maxf(20.0, _help.get_minimum_size().y)


func corner_width() -> float:
	return -_minimap.offset_left + 16.0


## Where the followed player's panel ends.
func follow_bottom() -> float:
	return (_follow_panel.position.y + _follow_panel.height()) * _panels.scale.y if _follow_panel.visible else 0.0


## Room under a graphic in the scoreboard's place, clear of a replay's bar.
func bottom_margin() -> float:
	return 8.0 + (ReplayPlayer.STRIP_HEIGHT if watching_replay() else 0.0)


## Playing a recorded match, not a live one.
func watching_replay() -> bool:
	return net != null and net.replaying


func match_over() -> bool:
	return _over


## Every player's post-game row, or [] before the match is over.
func final_rows() -> Array:
	return _final_rows


## What the server adds for the stats graphics (WatchFeed.stats).
func stats() -> Dictionary:
	var world := get_parent() as ClientWorld
	return world.watch_stats if world != null else {}


## Team `t`'s tournament name, or its color.
func team_name(t: int) -> String:
	return _stream.team_name(t)


## Each side's tournament name as the event service knows it.
func event_names() -> Array:
	return _stream.comp.get("team_names", [])


## "Upper Final · Game 2 · Best Of 3" of the match on screen.
func match_label() -> String:
	return _match_label


## Follows `c` (a Voyager), or frees the camera where it is (null). Either
## way the camera is ours again, so the director stops.
func set_follow(c) -> void:
	if director:
		director = false
		notice("Auto director off", DarkRelay.UI_LINE)
	following = c
	if c != null and graphics != null:
		graphics.pick(c)
	if c == null and cam != null:
		cam.follow = null
		cam.locked = false


## Looks at saved camera `i` of this map, if it has one.
func go_to_camera(i: int) -> void:
	var cameras := ShotFinder.cameras()
	if i >= cameras.size() or cam == null:
		return
	set_follow(null)
	cam.look_at_point(cameras[i].at)


## Keeps what the camera looks at now as this map's camera `i`.
func save_camera(i: int) -> void:
	if cam != null:
		ShotFinder.save_camera(i, cam.looking_at())
		notice("Camera %d saved for %s" % [i + 1, Game.map_name()], DarkRelay.UI_LINE)


func toggle_graph() -> void:
	_graph.visible = not _graph.visible


func graph_shown() -> bool:
	return _graph.visible


## Every Voyager in number key order.
func voyagers() -> Array:
	return _order.filter(func(c) -> bool: return is_instance_valid(c))


## Turns the auto director on (it picks a shot right away) or off (the
## camera stays on whoever it was following).
func set_director(on: bool) -> void:
	director = on
	if graphics != null and on:
		graphics.picked = null
	_shot_time = DIRECTOR_HOLD
	_director_left = 0.0
	notice("Auto director %s" % ("on" if on else "off"), DarkRelay.UI_LINE)
	if on:
		_direct()


## Hides every panel for a clean shot, or brings them back.
func set_hud_hidden(hide_it: bool) -> void:
	# The match ending hides the HUD itself and puts it back afterwards.
	if MatchEnding.playing != null:
		return
	_shown = not hide_it
	if _post_game == null or not _post_game.in_summary():
		visible = _shown
	if not hide_it:
		notice("HUD shown (%s hides it)" % Keybinds.label("spectate_hide_hud"), DarkRelay.UI_LINE)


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
	return leads(gold_history, Scoreboard.display_teams(), stats().get("out_at", []))


## The same for any `history` of [match second, {team: gold}]. With three teams,
## one knocked out at `out_at` stops there, and the others are compared with
## each other from then on.
static func leads(history: Array, teams: Array, out_at: Array = []) -> Dictionary:
	var out := {}
	if teams.size() == 2:
		out[teams[0]] = history.map(func(s): return float(s[1].get(teams[0], 0) - s[1].get(teams[1], 0)))
		return out
	for t in teams:
		out[t] = []
	for s in history:
		var playing := teams.filter(func(t: int) -> bool: return t >= out_at.size() or out_at[t] < 0 or s[0] <= out_at[t])
		var sum := 0.0
		for t in playing:
			sum += s[1].get(t, 0)
		for t in playing:
			out[t].append(float(s[1].get(t, 0)) - sum / playing.size())
	return out


## Steps the fog through all teams, then each team in play.
func cycle_vision() -> void:
	var options: Array = [-1]
	options.append_array(Scoreboard.display_teams())
	var at := options.find(Game.spectate_team)
	Game.spectate_team = options[(at + 1) % options.size()]
	notice("Vision: %s" % vision_label(), DarkRelay.UI_LINE)


func vision_label() -> String:
	return "All Teams" if Game.spectate_team < 0 else Game.team_name(Game.spectate_team)


## A line in the kill feed (server notices, vision changes).
func notice(text: String, col := Color(0.85, 0.87, 0.92)) -> void:
	if control != null:
		control.say(text)
	elif _feed != null and text != "":
		_feed.add_line(text, col)


## Every Voyager, team by team in display order, then by net id.
func _voyagers() -> Array:
	var out: Array = []
	for t in Scoreboard.display_teams():
		var team: Array = []
		for u in Game.voyagers:
			if is_instance_valid(u) and u.team == t:
				team.append(u)
		team.sort_custom(func(a, b) -> bool: return a.get_meta("net_id", 0) < b.get_meta("net_id", 0))
		out.append_array(team)
	return out


func _panning() -> bool:
	if get_tree().has_group(&"referee_match_replay"):
		return false
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return false
	for action in ["spectate_pan_up", "spectate_pan_down", "spectate_pan_left", "spectate_pan_right"]:
		if InputMap.has_action(action) and Input.is_action_pressed(action):
			return true
	return false


static func _name_of(c) -> String:
	if c == null or not is_instance_valid(c):
		return ""
	var who: String = c.player_name if str(c.player_name) != "" else c.unit_name
	return who if who == c.unit_name else "%s (%s)" % [who, c.unit_name]


# ------------------------------------------------------------- drawing

func _draw_graph() -> void:
	var font := _graph.get_theme_default_font()
	var box := DarkRelay.panel_style(Color(DarkRelay.UI_LINE, 0.5), 1, 10)
	box.bg_color.a = 0.84
	_graph.draw_style_box(box, Rect2(Vector2.ZERO, GRAPH_SIZE))
	var teams: Array = Scoreboard.display_teams()
	var title := "Gold Lead" if teams.size() == 2 else "Gold Against The Average"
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
		# A team that is out has a shorter line.
		for i in vals.size():
			pts.append(Vector2(plot.position.x + plot.size.x * i / float(n - 1),
				mid - (vals[i] / peak) * plot.size.y / 2.0))
		var col := Game.team_color(t)
		if teams.size() == 2:
			# One line: the first team's color above the middle, the
			# other's below.
			col = Game.team_color(teams[0]) if vals[-1] >= 0.0 else Game.team_color(teams[1])
		if pts.size() > 1:
			_graph.draw_polyline(pts, col, 2.0, true)
	if teams.size() == 2:
		var now: float = lines[teams[0]][-1]
		var ahead: int = teams[0] if now >= 0.0 else teams[1]
		var lead_text := "%s +%s" % [Game.team_name(ahead), Scoreboard.fmt_gold(int(absf(now)))]
		_graph.draw_string(font, Vector2(GRAPH_SIZE.x - 232, 20), lead_text, HORIZONTAL_ALIGNMENT_RIGHT, 220, 13,
			Game.team_color(ahead).lightened(0.25))
	_graph.draw_string(font, Vector2(plot.end.x - 120, plot.end.y + 10), "±%s" % Scoreboard.fmt_gold(int(peak)),
		HORIZONTAL_ALIGNMENT_RIGHT, 120, 10, COL_DIM)


# ------------------------------------------------------------ match end

func _on_match_ended(winner_team: int) -> void:
	var rows: Array = net.final_stats if net != null and not net.final_stats.is_empty() \
		else MatchStats.summary_rows(winner_team)
	_final_rows = rows
	_over = true
	var ending := MatchEnding.begin(get_tree(), winner_team)
	if ending == null:
		_show_post_game(winner_team, rows)
		return
	var shown := visible
	hide()
	ending.finished.connect(func(results: bool) -> void:
		visible = shown
		if results:
			_show_post_game(winner_team, rows))


func _show_post_game(winner_team: int, rows: Array) -> void:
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
		_post_game.follow_results(net)
	_post_game.set_rows(rows)
	_post_game.add_summary()
	# Results stay visible when the spectator hides the broadcast HUD.
	var results_layer := CanvasLayer.new()
	results_layer.layer = layer + 1
	add_child(results_layer)
	results_layer.add_child(_post_game)
	if net != null and not net.replaying:
		_post_game.follow_top_plays(net)
	if _post_game.plays != null or _post_game.summary != null:
		# The plays and the Summary hide this HUD, but not the scoreboard over the results.
		_scores.reparent(results_layer, false)
	if _post_game.summary != null:
		_shown = visible
		hide()
		_post_game.summary_changed.connect(func(open: bool) -> void:
			visible = _shown and not open and (_post_game.plays == null or _post_game.plays.clips == null))


## The scoreboard keeps the final numbers (ClientWorld.open_clips).
func freeze_scores() -> void:
	_scores.freeze()


## A replay jumped to another moment: what this HUD gathered after it is gone.
func rewound() -> void:
	_over = false
	if _post_game != null:
		if _post_game.summary != null:
			_scores.reparent(self, false)
			visible = _shown
		_post_game.get_parent().queue_free()
		_post_game = null
		_final_rows = []
	if graphics != null:
		graphics.rewound()
	_feed.clear_lines()
	if replay != null and replay.on_air():
		return
	while not gold_history.is_empty() and float(gold_history.back()[0]) > Game.match_time:
		gold_history.pop_back()
	_gold_left = 0.0


# --------------------------------------------------------------- helpers

## A dark strip behind a line of text, so it reads over any map.
func _strip_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(DarkRelay.VOID, 0.72)
	s.set_corner_radius_all(DarkRelay.R_CHIP)
	s.corner_detail = 1
	s.content_margin_left = DarkRelay.SP_3
	s.content_margin_right = DarkRelay.SP_3
	s.content_margin_top = 3
	s.content_margin_bottom = 3
	return s


func _label(font_size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panels.add_child(l)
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
