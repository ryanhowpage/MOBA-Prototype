class_name AllyPortraits
extends Control
## Settings > Camera "Ally portraits": your allies' portraits in a row above
## the minimap, or a column on the left or right screen edge (Settings >
## Camera > Portrait Position, Display.portrait_place; ui/hud.gd places it), in ally camera key order (AllyWatch.allies), each with a
## health bar and its key. Hold left-click on one to look at that ally
## (CameraRig.portrait_look); let go to look back. A portrait pulses red while
## that ally is in trouble and grays out while they are dead. Read-only: it
## only moves the camera. Hidden when the option is off or you have no allies.

const SLOT := 36.0
const GAP := 4.0
const BAR_H := 4.0
## Room for four allies: the most any mode has.
const MAX_ALLIES := 4
## One portrait with its health bar and key label.
const CELL_H := SLOT + BAR_H + 14.0
## The row's size (above the minimap).
const SIZE := Vector2(MAX_ALLIES * SLOT + (MAX_ALLIES - 1) * GAP, CELL_H)
## The column's size (on a screen edge).
const VSIZE := Vector2(SLOT, MAX_ALLIES * CELL_H + (MAX_ALLIES - 1) * GAP)

## True for a column (left or right edge), false for a row.
var vertical := false

var _held = null
var _rate := RedrawRate.new(60.0)
## The strip is drawn again only when _state() differs or a portrait pulses,
## and four times a second in case something else about it changed.
var _drawn := []
var _safety := RedrawRate.new(4.0)


## Lagrange's Distress Call (passive "station_keeping"): her player always
## gets the ally portraits and edge arrows, whatever Settings > Camera says.
static func distress_call() -> bool:
	var p = Game.player
	return p != null and is_instance_valid(p) and p.get("data") != null and p.data.passive != null \
		and p.data.passive.effect == "station_keeping"


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func _watch() -> AllyWatch:
	var cam = Game.camera
	return cam.watch if cam is CameraRig and is_instance_valid(cam) else null


func _allies() -> Array:
	var w := _watch()
	return w.allies().slice(0, MAX_ALLIES) if w != null else []


func _has_ally() -> bool:
	var w := _watch()
	if w == null or not is_instance_valid(w.champ):
		return false
	for u in Game.voyagers:
		if is_instance_valid(u) and u != w.champ and u.team == w.champ.team:
			return true
	return false


func _process(_delta: float) -> void:
	var on := (Display.camera_option("ally_portraits") or AllyPortraits.distress_call()) and _has_ally()
	if visible != on:
		visible = on
		if not on:
			_release()
	# Let go of a held portrait once the left button is up, even when it was
	# released outside the window or the game lost focus (Alt+Tab), when this
	# control never gets the release event (matching Minimap._process).
	if _held != null and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_release()
	if visible and _rate.due():
		var state := _state()
		if state != _drawn or _safety.due():
			_drawn = state
			queue_redraw()


## Everything the strip shows that can change.
func _state() -> Array:
	var w := _watch()
	var out := [size, vertical, _held, Display.camera_option("ally_keys")]
	for u in _allies():
		var trouble := w.is_in_trouble(u)
		out.append_array([u, u.get("data"), u.alive, snappedf(_share(u), 0.25 / SLOT), Game.team_color(u.team), _scanned(u),
			Engine.get_process_frames() if trouble else 0])  # it pulses
	return out


static func _share(u) -> float:
	return clampf(u.hp / maxf(u.max_hp, 1.0), 0.0, 1.0) if u.alive else 0.0


static func _scanned(u) -> bool:
	if Game.team_systems != null:
		return Game.team_systems.scanned_until.get(u, 0.0) > Game.match_time
	if is_instance_valid(Game.player) and Game.player.get("team_buffs") is Dictionary:
		return Game.player.team_buffs.get("scanned", {}).has(int(u.get_meta("net_id", 0)))
	return false


## The slot rectangle of ally `i`: a row right-aligned over the minimap, or
## a column from the top down.
func _slot_rect(i: int, count: int) -> Rect2:
	if vertical:
		return Rect2(0.0, i * (CELL_H + GAP), SLOT, SLOT)
	var row_w := count * SLOT + maxi(count - 1, 0) * GAP
	return Rect2(size.x - row_w + i * (SLOT + GAP), 0.0, SLOT, SLOT)


func _index_at(p: Vector2) -> int:
	var a := _allies()
	for i in a.size():
		if _slot_rect(i, a.size()).grow(1.0).has_point(p):
			return i
	return -1


## Leave the unused part of the strip open to world orders.
func _has_point(point: Vector2) -> bool:
	return _index_at(point) >= 0


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var i := _index_at(event.position)
			if i >= 0:
				_hold(_allies()[i])
				accept_event()
		else:
			_release()
			accept_event()


func _get_tooltip(at: Vector2) -> String:
	var i := _index_at(at)
	if i < 0:
		return ""
	var u = _allies()[i]
	return "%s\nHold left-click to look at them (%s)." % [u.overhead_name(), Keybinds.labels("camera_ally_%d" % (i + 1))]


func _hold(u) -> void:
	_held = u
	var cam = Game.camera
	if cam is CameraRig:
		cam.portrait_look = u


func _release() -> void:
	if _held == null:
		return
	_held = null
	var cam = Game.camera
	if cam is CameraRig:
		cam.portrait_look = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_EXIT_TREE or what == NOTIFICATION_APPLICATION_FOCUS_OUT \
			or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_release()


func _draw() -> void:
	var a := _allies()
	var w := _watch()
	var font := get_theme_default_font()
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 120.0)
	for i in a.size():
		var u = a[i]
		var r := _slot_rect(i, a.size())
		draw_rect(r, DarkRelay.UI_BG)
		var tex: Texture2D = AbilityIcons.portrait(u.data) if u.get("data") != null else null
		var tint := Color.WHITE if u.alive else Color(0.35, 0.35, 0.4)
		if tex != null:
			draw_texture_rect(tex, r.grow(-2.0), false, tint)
		var border: Color = Game.team_color(u.team)
		var width := 1.0
		if w != null and w.is_in_trouble(u):
			border = Color(1.0, 0.25, 0.2).lerp(Color.WHITE, pulse * 0.4)
			width = 3.0
		elif u == _held:
			border = DarkRelay.SIGNAL
			width = 2.0
		DrawShapes.frame(self, r, border, width)
		if _scanned(u):
			draw_string(font, r.position + Vector2(0, 11), "Scanned", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 10, Color.ORANGE)
		# Health bar under the portrait.
		var bar := Rect2(r.position.x, r.end.y + 2.0, r.size.x, BAR_H)
		draw_rect(bar, Color(0, 0, 0, 0.7))
		var share := _share(u)
		var hp_col := Color(0.35, 0.9, 0.45) if share > 0.35 else DarkRelay.BAD
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * share, bar.size.y)), hp_col)
		# Its camera key, small, under the bar.
		var key := Keybinds.short_label("camera_ally_%d" % (i + 1)) if Display.camera_option("ally_keys") else ""
		if key != "":
			draw_string(font, Vector2(r.position.x, bar.end.y + 11.0), key, HORIZONTAL_ALIGNMENT_CENTER,
				r.size.x, 10, Color(DarkRelay.SIGNAL, 0.7))
