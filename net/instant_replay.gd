class_name InstantReplay
extends CanvasLayer
## Shows a moment of the match again on the broadcast while the match goes on
## (the Relay Spectator). The live messages are on a tape (net/live_tape.gd);
## play() rewinds the real 3D match to the picked moment, as a replay file does
## (net/replay_player.gd), and at its end, or on back_to_live(), runs quickly
## through what was missed. A gold band sweeps over the picture both ways. Viewers
## see a frame, a Replay badge with the speed and, for a kill, who did it. ui/control_window.gd has the buttons.

const SPEEDS := [0.25, 0.5, 1.0]
## Seconds Last 10 Seconds and a click on the timeline show.
const RECENT := 10.0
## Seconds shown before and after a kill.
const LEAD := 6.0
const TAIL := 2.0
## The kill card.
const CARD := Vector2(486, 122)
## Seconds the band takes to cover the picture, and again to uncover it.
const SWEEP := 0.35
const SLANT := 360.0
## The logo's violet.
const BAND_EDGE := Color("7650E8")
## A key picks its moment at the first press and plays it at a second one
## within this many seconds, so a slip never reaches the viewers.
const ARM_SECONDS := 4.0
const ARMS := {"recent": "spectate_replay_recent", "kill": "spectate_replay_kill"}
const ARM_TITLES := {"recent": "Last 10 Seconds", "kill": "Last Kill"}

var hud: SpectatorHud
var net: DedicatedServer
## The picked moment, {from, to, kill} in seconds of tape; `kill` is one of
## TopPlays.kills or {}. Empty until something is picked.
var clip := {}
## The moment on the air: picking the next one leaves it alone.
var shown := {}
var speed := 0.5
## The key pressed once, "recent" or "kill", or "".
var armed := ""
var _arm_left := 0.0
var _tape: LiveTape = null
var _pos := 0.0
var _next := 0
## The moment being run up to out of sight, or -1. INF: all the way to live.
var _landing := -1.0
## The caster's own view, to go back to.
var _view := {}
var _veil := ColorRect.new()
var _art := Control.new()
var _last_usec := 0
## The band's way over the picture: 0 to 0.5 covers the last picture (_still),
## where it waits until the match has landed; 1 is gone.
var _wipe := 1.0
var _still: Texture2D
var _band := Control.new()
var _mark: Texture2D


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	_veil.color = DarkRelay.VOID
	_veil.modulate.a = 0.0
	for c: Control in [_veil, _art, _band]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_art.draw.connect(_draw_art)
	_band.draw.connect(_draw_band)
	_band.hide()
	_art.hide()


func _exit_tree() -> void:
	# The match went away under it.
	if on_air():
		_tape.on_air = false
		_landing = -1.0
		Audio.hushed = false
		Engine.time_scale = 1.0


func on_air() -> bool:
	return _tape != null and _tape.on_air


## Whether there is a match on the tape that is still going.
func ready_to_play() -> bool:
	return net != null and net.tape != null and net.tape.start >= 0.0 and net.winner_team < 0 \
		and net.lobby.get("phase", "") == DedicatedServer.PHASE_MATCH and _world() != null


func kills() -> Array:
	return net.tape.kills() if net != null and net.tape != null else []


## Seconds of tape: the first picture and live.
func start() -> float:
	return net.tape.start if ready_to_play() else 0.0


func live() -> float:
	return net.tape.now() if ready_to_play() else 0.0


## How far the broadcast is behind the match, in seconds.
func behind() -> float:
	return live() - at()


## Where the broadcast is on the tape.
func at() -> float:
	return clampf(_pos, start(), live()) if on_air() and _landing != INF else live()


## The last ten seconds, or the ten before the referee's pause.
func pick_recent() -> void:
	var end := minf(live(), net.tape.index.paused_since()) if ready_to_play() else 0.0
	pick_at(end - RECENT)


func pick_at(t: float) -> void:
	_disarm()
	t = clampf(t, start(), maxf(start(), live() - 1.0))
	clip = {"from": t, "to": minf(t + RECENT, live()), "kill": {}}


func pick_kill(kill: Dictionary) -> void:
	_disarm()
	clip = {"from": maxf(start(), kill.at - LEAD), "to": kill.at + TAIL, "kill": kill}


func pick_last_kill() -> void:
	if not kills().is_empty():
		pick_kill(kills().back())


## "0.5x", "1x"
static func speed_text(s: float) -> String:
	return "%sx" % str(s).trim_suffix(".0")


## A key on the keyboard, `what` from ARMS.
func press_key(what: String) -> void:
	if not ready_to_play() or (what == "kill" and kills().is_empty()):
		return
	if armed == what:
		play()
		return
	if what == "kill":
		pick_last_kill()
	else:
		pick_recent()
	armed = what
	_arm_left = ARM_SECONDS
	hud.notice("%s is picked. Press %s again to play it" % [ARM_TITLES[what], Keybinds.short_label(ARMS[what], "the key")])


## Forgets the key pressed once, and what the Control Window says about it.
func _disarm() -> void:
	if armed != "":
		armed = ""
		hud.notice("")


## One press of a Stream Deck's key, which says what it does: pick and play.
func play_recent() -> void:
	pick_recent()
	play()


func play_last_kill() -> void:
	if not kills().is_empty():
		pick_last_kill()
		play()


func set_speed(s: float) -> void:
	speed = s
	if on_air():
		_apply_speed()


## Puts the picked moment on the air (the last ten seconds if none is).
func play() -> void:
	_disarm()
	if not ready_to_play():
		return
	if clip.is_empty():
		pick_recent()
	if not on_air():
		_tape = net.tape
		if not _tape.cut.is_connected(_cut):
			_tape.cut.connect(_cut)
		_tape.on_air = true
		_view = {"who": hud.following, "director": hud.director, "at": hud.cam.looking_at() if hud.cam != null else Vector3.ZERO,
			"gold": hud.gold_history.duplicate()}
	_sweep()
	shown = clip
	_go(shown.from, shown.from)
	var kill: Dictionary = shown.kill
	if not kill.is_empty():
		var by = _world().unit(kill.by)
		hud.set_follow(by if by is Champion else null)
		if hud.following == null and hud.cam != null:
			hud.cam.look_at_point(Vector3(kill.x, 0.0, kill.z))


## Runs quickly through what the match did meanwhile and joins it again.
func back_to_live() -> void:
	if on_air() and _landing != INF:
		_sweep()
		_restore_view()
		_go(_tape.now(), INF)


func _process(delta: float) -> void:
	# In real time, whatever the replay's speed.
	var now := Time.get_ticks_usec()
	var hidden := on_air() and _landing >= 0.0
	var real := (now - _last_usec) / 1000000.0
	_last_usec = now
	if armed != "":
		_arm_left -= minf(real, 0.25)
		if _arm_left <= 0.0:
			_disarm()
	_veil.modulate.a = 1.0 if hidden else 0.0 if _wipe < 1.0 else move_toward(_veil.modulate.a, 0.0, 6.0 * real)
	_move_band(real, hidden)
	_art.visible = on_air() and _landing < 0.0
	if not on_air() or _world() == null:
		return
	_art.queue_redraw()
	# delta is already scaled by Engine.time_scale.
	_pos += delta
	_feed()
	if _landing == INF:
		if _pos >= _tape.now():
			_join()
	elif _landing >= 0.0:
		if _pos >= _landing:
			_land(-1.0)
	elif _pos >= minf(shown.to, _tape.now()):
		back_to_live()


## Rewinds the match to a little before `t` and runs up to `landing` out of
## sight, so that shots and zones already in the air are there.
func _go(t: float, landing: float) -> void:
	_pos = maxf(_tape.start, t - ReplayPlayer.PRE_ROLL)
	_show(_pos)
	_world().fixed_rate = _tape.tick_rate()
	_land(landing if landing > _pos else -1.0)


func _show(t: float) -> void:
	var state := _tape.index.state_at(t)
	net.load_replay_state(state)
	_world().rewind_to(state)
	_next = _tape.index.packed.first_after(t)


func _feed() -> void:
	var messages := _tape.index.packed
	while _next < messages.size() and float(messages.at(_next)[0]) <= _pos:
		_next += 1
		_tape.feed(net, messages.at(_next - 1))


func _land(t: float) -> void:
	_landing = t
	Audio.hushed = t >= 0.0
	_apply_speed()


func _apply_speed() -> void:
	Engine.time_scale = ReplayPlayer.PRE_ROLL_SPEED if _landing >= 0.0 else speed


## Starts the band over the picture as it is now.
func _sweep() -> void:
	_wipe = 0.0
	_still = null
	if DisplayServer.get_name() != "headless":
		_still = ImageTexture.create_from_image(get_viewport().get_texture().get_image())
	_band.show()
	_band.queue_redraw()


func _move_band(real: float, hidden: bool) -> void:
	if _wipe >= 1.0:
		return
	# A slow frame, such as the one that rewinds, doesn't skip the band.
	var step := 0.5 * minf(real, 0.05) / SWEEP
	_wipe = minf(_wipe + step, 0.5) if _wipe < 0.5 or hidden else minf(_wipe + step, 1.0)
	if _wipe >= 0.5:
		_still = null
	_band.visible = _wipe < 1.0
	_band.queue_redraw()


## The result can't wait for a replay: straight to where the match is.
func _cut() -> void:
	_wipe = 1.0
	_still = null
	_band.hide()
	if _landing != INF:
		_restore_view()
	if _world() != null:
		_show(_tape.now())
	_join()


func _join() -> void:
	_tape.on_air = false
	_landing = -1.0
	Audio.hushed = false
	Engine.time_scale = 1.0
	if _world() != null:
		_world().resume_live()
	hud.gold_history = _view.get("gold", [])
	_view = {}


func _restore_view() -> void:
	var who = _view.who
	hud.set_follow(who if is_instance_valid(who) else null)
	if hud.following == null and hud.cam != null:
		hud.cam.look_at_point(_view.at)
	if _view.director:
		hud.set_director(true)


func _world() -> ClientWorld:
	var w = Game.world
	return w if w is ClientWorld and is_instance_valid(w) and w._started else null


# --------------------------------------------------------------- on the air

## "Flashpoint takes down Drogue at 2:48"
func kill_line(kill: Dictionary) -> String:
	var victim = _world().unit(kill.victim) if _world() != null else null
	return "%s takes down %s at %s" % [kill.name, victim.unit_name if victim != null else "an enemy", ReplayPlayer._clock(kill.clock)]


## Drawn for a 1920 px wide stream; smaller windows shrink it.
func _draw_art() -> void:
	var k := minf(1.0, _art.size.x / 1920.0)
	var full := _art.size / k
	_art.draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
	_art.draw_rect(Rect2(Vector2(3, 3), full - Vector2(6, 6)), DarkRelay.GOLD, false, 6.0)
	_art.draw_style_box(_box(DarkRelay.GOLD), Rect2(40, 40, 152, 58))
	var big := DarkRelay.display_font(true)
	_art.draw_string(big, Vector2(40, 81), "Replay", HORIZONTAL_ALIGNMENT_CENTER, 152, 34, DarkRelay.VOID)
	var pace := speed_text(speed)
	_art.draw_string_outline(big, Vector2(208, 79), pace, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, 6, DarkRelay.VOID)
	_art.draw_string(big, Vector2(208, 79), pace, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, DarkRelay.SIGNAL)
	var kill: Dictionary = shown.get("kill", {})
	if kill.is_empty():
		return
	var col := Game.team_color(kill.team)
	var r := Rect2(Vector2(40, full.y - 40 - CARD.y), CARD)
	_art.draw_style_box(_box(Color(DarkRelay.VOID, 0.94)), r)
	_art.draw_rect(Rect2(r.position, Vector2(5, r.size.y)), col)
	var face := Rect2(r.position + Vector2(18, 15), Vector2(92, 92))
	var by = _world().unit(kill.by) if _world() != null else null
	if by is Champion and by.data != null:
		_art.draw_texture_rect(AbilityIcons.face(by.data), face, false)
	_art.draw_rect(face, col, false, 2.0)
	var x := face.end.x + 18.0
	var room := r.end.x - x - 16.0
	var font := DarkRelay.ui_font()
	_art.draw_string(big, Vector2(x, r.position.y + 56), FollowPanel._fit(big, kill.player if kill.player != "" else kill.name, 30, room),
		HORIZONTAL_ALIGNMENT_LEFT, room, 30, col.lightened(0.25))
	_art.draw_string(font, Vector2(x, r.position.y + 88), FollowPanel._fit(font, kill_line(kill), 19, room), HORIZONTAL_ALIGNMENT_LEFT, room, 19, DarkRelay.SIGNAL)


## Gold with violet edges, from the left: ahead of it is the picture it leaves,
## behind it the one it brings.
func _draw_band() -> void:
	var size := _band.size
	var k := size.y / 1080.0
	var w := size.x / k
	_band.draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
	if _still != null:
		_band.draw_texture_rect(_still, Rect2(0, 0, w, 1080), false)
	const EDGE := 40.0
	var reach := w + SLANT + EDGE * 2.0
	# The foot of the band's front edge, and of its back edge.
	var front := -SLANT - EDGE + reach * minf(1.0, _wipe * 2.0)
	var back := -SLANT - EDGE + reach * maxf(0.0, _wipe * 2.0 - 1.0)
	for part: Array in [[back - EDGE, front + EDGE, BAND_EDGE], [back, front, DarkRelay.GOLD]]:
		_band.draw_colored_polygon(PackedVector2Array([Vector2(part[0] + SLANT, 0), Vector2(part[1] + SLANT, 0),
			Vector2(part[1], 1080), Vector2(part[0], 1080)]), part[2])
	if _mark == null:
		_mark = RelayLogo.mark_texture(280.0)
	# The words ride along and stand in the middle when all is covered.
	var x := w / 2.0 + (_wipe - 0.5) * reach
	_band.draw_texture_rect(_mark, Rect2(x - 140, 330, 280, 280), false)
	_band.draw_string(DarkRelay.display_font(true), Vector2(x - 400, 730), "Replay" if _landing != INF and on_air() else "Live",
		HORIZONTAL_ALIGNMENT_CENTER, 800, 130, DarkRelay.VOID)


func _box(col: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = col
	box.set_corner_radius_all(10)
	box.corner_detail = 1
	return box
