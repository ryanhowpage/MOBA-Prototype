class_name TopPlaysView
extends Control
## The results screen's Top Plays tab (ui/post_game_screen.gd): the tabs, a
## big player on the left and the match's best moments as cards on the right.
## The player is a hole in the screen: the moment plays in the match scene
## behind it (net/clip_player.gd). Full Screen shows nothing but the play, for
## clips and streams.
##
## Drawn in the results screen's design units.

const TAB_H := 40.0
const BODY_H := 428.0
const PAD := 20.0
const TAB_W := 140.0
const PLAYER := Rect2(PAD, TAB_H + 12.0, 718.0, 404.0)
const CARD_GAP := 10.0
## Seconds the mouse rests before the full screen's buttons fade.
const REST := 2.0

## In the order of PostGameScreen.tab_names(), after the Summary.
enum {SUMMARY = -1, PLAYS, SCOREBOARD, GOLD}

var screen: PostGameScreen
var clips: ClipPlayer = null
## Waiting for the server to cut the plays.
var waiting := true
var tab := PLAYS
var full := false
var _s := 1.0
var _mouse := Vector2(-1, -1)
var _moved_at := 0
var _hole: ShaderMaterial


func _ready() -> void:
	name = "TopPlaysView"
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_exited.connect(func() -> void: _mouse = Vector2(-1, -1))
	# Cuts the player's spot out of the panel and the dimmer behind it.
	_hole = ShaderMaterial.new()
	_hole.shader = preload("res://ui/top_plays_hole.gdshader")
	screen.material = _hole


## The dimmer behind the results gets the same hole.
func cut(dim: CanvasItem) -> void:
	dim.material = _hole


## The plays are here: starts the first one, unless the player has already
## gone to the scoreboard.
func start(player: ClipPlayer) -> void:
	waiting = false
	clips = player
	if tab == PLAYS:
		clips.play(0)


func show_tab(t: int) -> void:
	if t == tab:
		return
	tab = t
	if clips != null:
		if tab == PLAYS:
			clips.play(maxi(clips.index, 0))
		else:
			clips.stop()
	screen.fit_screen()


func set_full(on: bool) -> void:
	full = on and clips != null
	_moved_at = Time.get_ticks_msec()
	screen.fit_screen()


func next_play() -> void:
	if clips != null and tab == PLAYS and not clips.clips.is_empty():
		clips.play((clips.index + 1) % clips.clips.size())


## Called by the results screen whenever it lays itself out at scale `s`.
func fit(s: float) -> void:
	var view := get_viewport_rect().size
	if full:
		_s = view.y / 720.0
		position = -screen.position
		size = view
	else:
		_s = s
		position = Vector2(0, PostGameScreen.HERO_H * s)
		size = Vector2(screen._w, TAB_H + (BODY_H if tab == PLAYS else 0.0)) * s
	var open := Rect2()
	if clips != null and tab == PLAYS and clips.index >= 0 and screen.is_visible_in_tree():
		open = Rect2(Vector2.ZERO, view) if full else Rect2(screen.position + position + PLAYER.position * s, PLAYER.size * s)
	if clips != null:
		clips.view = open if open.has_area() else Rect2(Vector2.ZERO, view)
	_hole.set_shader_parameter("hole", Vector4(open.position.x / view.x, open.position.y / view.y, open.end.x / view.x, open.end.y / view.y))
	queue_redraw()


func _process(_delta: float) -> void:
	if full and not screen.is_visible_in_tree():
		set_full(false)


func card_rect(i: int) -> Rect2:
	var x := PLAYER.end.x + 16.0
	var h := (PLAYER.size.y - 2.0 * CARD_GAP) / 3.0
	return Rect2(x, PLAYER.position.y + i * (h + CARD_GAP), screen._w - PAD - x, h)


## The Summary's tab comes first, and its place stays empty without one.
static func tab_rect(i: int) -> Rect2:
	return Rect2(PAD + (i + 1) * TAB_W, 0, TAB_W, TAB_H)


## The player in design units: the whole window in full screen.
func player_rect() -> Rect2:
	return Rect2(Vector2.ZERO, size / _s) if full else PLAYER


func full_button() -> Rect2:
	var r := player_rect()
	var w := 130.0 if full else 100.0
	return Rect2(r.end.x - w - 14.0, r.end.y - 42.0, w, 28.0)


func pause_button() -> Rect2:
	var r := player_rect()
	return Rect2(r.position.x + 12.0, r.end.y - 42.0, 28.0, 28.0)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_mouse = event.position / _s
		_moved_at = Time.get_ticks_msec()
		return
	if not event is InputEventMouseButton or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	var at: Vector2 = event.position / _s
	if not full:
		if screen.summary != null and tab_rect(SUMMARY).has_point(at):
			screen.open_tab("Summary")
			return
		for i in screen.tab_names().size():
			if tab_rect(i).has_point(at):
				screen.open_tab(screen.tab_names()[i])
				return
	if clips == null or tab != PLAYS:
		return
	if full_button().has_point(at):
		set_full(not full)
	elif player_rect().has_point(at):
		clips.set_paused(not clips.is_idle())
	elif not full:
		for i in clips.clips.size():
			if card_rect(i).has_point(at):
				clips.play(i)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.is_echo() or not is_visible_in_tree() or clips == null or tab != PLAYS:
		return
	if event.physical_keycode == KEY_SPACE:
		next_play()
	elif full and event.is_action_pressed("main_menu"):
		set_full(false)
	else:
		return
	get_viewport().set_input_as_handled()


func _get_tooltip(at: Vector2) -> String:
	if clips == null or full or tab != PLAYS:
		return ""
	at /= _s
	return "Hides everything but the play, for clips and streams. Esc comes back." if full_button().has_point(at) else ""


# ---------------------------------------------------------------- drawing

func _text(font: Font, at: Vector2, text: String, fs: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	draw_string(font, at, text, align, w, fs, col, TextServer.JUSTIFICATION_NONE, TextServer.DIRECTION_AUTO, TextServer.ORIENTATION_HORIZONTAL, _s)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * _s)
	if not full:
		draw_tabs(self, Vector2.ZERO, tab, _mouse)
	if tab == PLAYS:
		_draw_player()
		if not full:
			for i in TopPlays.COUNT:
				_draw_card(i)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The strip of tabs at `at`, on this view or on the results screen itself.
## `mouse` is in the design units of `on`, which needs PostGameScreen's _text().
static func draw_tabs(on: Control, at: Vector2, open: int, mouse: Vector2) -> void:
	var results: PostGameScreen = on if on is PostGameScreen else on.screen
	var wide := results._w
	on.draw_rect(Rect2(at + Vector2(2, 0), Vector2(wide - 4, TAB_H)), DarkRelay.INSET)
	on.draw_line(at + Vector2(2, TAB_H), at + Vector2(wide - 2, TAB_H), Color(DarkRelay.HULL_EDGE, 0.9), 1.0)
	var names := results.tab_names()
	for i in range(SUMMARY if results.summary != null else 0, names.size()):
		var r := tab_rect(i)
		r.position += at
		var col := DarkRelay.SIGNAL if i == open or r.has_point(mouse) else DarkRelay.TEXT_2
		on._text(DarkRelay.ui_font(700), Vector2(r.position.x, r.position.y + 26), "Summary" if i == SUMMARY else names[i], DarkRelay.FS_BODY, col, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
		if i == open:
			on.draw_rect(Rect2(r.position.x, r.end.y - 3, r.size.x, 3), DarkRelay.UI_LINE)


func _draw_player() -> void:
	var r := player_rect()
	var font := get_theme_default_font()
	if clips == null or clips.index < 0:
		draw_rect(r, DarkRelay.VOID)
		_text(font, Vector2(r.position.x, r.get_center().y), "Finding The Top Plays…" if waiting else "", DarkRelay.FS_BODY, DarkRelay.TEXT_2, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
		draw_rect(r, DarkRelay.HULL_EDGE, false, 1.0)
		return
	if clips.is_landing():
		draw_rect(r, DarkRelay.VOID)
	var play: Dictionary = clips.clips[clips.index].play
	var shade := Color(DarkRelay.VOID, 0.92)
	var clear := Color(DarkRelay.VOID, 0.0)
	var top := r.end.y - 150.0
	draw_polygon(PackedVector2Array([Vector2(r.position.x, top), Vector2(r.end.x, top), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([clear, clear, shade, shade]))
	var controls := not full or clips.is_idle() or Time.get_ticks_msec() - _moved_at < REST * 1000.0
	var x := r.position.x + 14.0
	var y := r.end.y - (100.0 if controls else 74.0)
	draw_rect(Rect2(x, y, 3, 48), Game.team_color(int(play.team)))
	_text(DarkRelay.display_font(true), Vector2(x + 14, y + 25), play.title, DarkRelay.FS_TITLE, DarkRelay.GOLD)
	var who := who_of(play)
	_text(DarkRelay.ui_font(600), Vector2(x + 14, y + 45), who, DarkRelay.FS_BODY, DarkRelay.SIGNAL)
	if play.detail != "":
		var w := PostGameScreen._text_w(DarkRelay.ui_font(600), who, DarkRelay.FS_BODY)
		_text(font, Vector2(x + 24 + w, y + 45), play.detail, DarkRelay.FS_BODY, DarkRelay.TEXT_2)
	var bar := Rect2(r.position.x + 14, r.end.y - 14, r.size.x - 28, 3)
	if controls:
		_draw_pause(pause_button())
		var spent := "%s / %s" % [PostGameScreen.clock(clips.time()), PostGameScreen.clock(clips.length())]
		_text(DarkRelay.ui_font(600), Vector2(pause_button().end.x + 10, pause_button().end.y - 9), spent, DarkRelay.FS_SMALL, DarkRelay.SIGNAL)
		var b := full_button()
		var hot := b.has_point(_mouse)
		draw_rect(b, DarkRelay.HULL)
		draw_rect(b, DarkRelay.UI_LINE if hot else DarkRelay.HULL_EDGE, false, 1.0)
		_text(DarkRelay.ui_font(600), Vector2(b.position.x, b.position.y + 19), "Exit Full Screen" if full else "Full Screen", DarkRelay.FS_SMALL, DarkRelay.SIGNAL, HORIZONTAL_ALIGNMENT_CENTER, b.size.x)
		bar = Rect2(pause_button().end.x + 94, r.end.y - 30, b.position.x - pause_button().end.x - 112, 4)
	draw_rect(bar, Color(DarkRelay.SIGNAL, 0.25))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(clips.time() / maxf(clips.length(), 0.1), 0.0, 1.0), bar.size.y)), DarkRelay.UI_LINE)
	if not full:
		draw_rect(r, DarkRelay.HULL_EDGE, false, 1.0)


func _draw_pause(b: Rect2) -> void:
	var tint := DarkRelay.UI_LINE if b.has_point(_mouse) else DarkRelay.SIGNAL
	if clips.is_idle():
		draw_colored_polygon(PackedVector2Array([b.position + Vector2(8, 5), b.position + Vector2(23, 14), b.position + Vector2(8, 23)]), tint)
	else:
		draw_rect(Rect2(b.position + Vector2(7, 6), Vector2(5, 16)), tint)
		draw_rect(Rect2(b.position + Vector2(16, 6), Vector2(5, 16)), tint)


func _draw_card(i: int) -> void:
	var r := card_rect(i)
	if clips == null or i >= clips.clips.size():
		# Still on its way, or a match with fewer plays.
		draw_rect(r, Color(DarkRelay.INSET, 0.5))
		return
	var play: Dictionary = clips.clips[i].play
	var on := i == clips.index
	draw_rect(r, DarkRelay.HULL if on else DarkRelay.INSET)
	draw_rect(r, DarkRelay.UI_LINE if on or r.has_point(_mouse) else DarkRelay.HULL_EDGE, false, 1.0)
	var side := r.size.y - 36.0
	PostGameScreen.draw_voyager(self, str(play.data), Rect2(r.position + Vector2(16, 18), Vector2(side, side)))
	var x := r.position.x + side + 32.0
	var room := r.end.x - 14.0 - x
	_text(DarkRelay.display_font(true), Vector2(x, r.position.y + 42), play.title, DarkRelay.FS_SUB, DarkRelay.GOLD, HORIZONTAL_ALIGNMENT_LEFT, room - 60.0)
	_text(DarkRelay.ui_font(600), Vector2(x, r.position.y + 66), who_of(play), DarkRelay.FS_BODY, Game.team_color(int(play.team)).lightened(0.25), HORIZONTAL_ALIGNMENT_LEFT, room)
	_text(get_theme_default_font(), Vector2(x, r.position.y + 90), play.detail, DarkRelay.FS_SMALL, DarkRelay.TEXT_2, HORIZONTAL_ALIGNMENT_LEFT, room)
	_text(DarkRelay.ui_font(600), Vector2(x, r.position.y + 28), PostGameScreen.clock(play.clock), DarkRelay.FS_SMALL, DarkRelay.TEXT_2, HORIZONTAL_ALIGNMENT_RIGHT, room)


## "Vigil · Ryan", or just the Voyager for a bot.
static func who_of(play: Dictionary) -> String:
	var voyager := str(play.name).trim_suffix(" (Bot)")
	return voyager if str(play.player) == "" else "%s  ·  %s" % [voyager, play.player]
