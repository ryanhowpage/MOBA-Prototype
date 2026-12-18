class_name RefereeMatchReplay
extends CanvasLayer
## A free overhead camera. Only the terrain comes from the current arena.
## Unit state, effects and clocks all belong to the isolated replay timeline.

var net: DedicatedServer
var timeline := RefereeTimeline.new()
var _map := Control.new()
var _slider := HSlider.new()
var _toggle := Button.new()
var _status := Label.new()
var _clock := Label.new()
var _center := Vector2.ZERO
var _zoom := 1.0
var _cursor := 0.0
var _duration := -1.0
var _playing := true
var _request := 0
var _requested_at := -1.0
var _retry_at := 0
var _loaded := false
var _painted_at := -1.0
var _failed := false


func _ready() -> void:
	layer = 30
	# SpectatorHud skips its hotkeys while this group has a member.
	add_to_group(&"referee_match_replay")
	var backdrop := ColorRect.new()
	backdrop.color = DarkRelay.VOID
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var header := HBoxContainer.new()
	column.add_child(header)
	var title := Label.new()
	title.text = "  Match Replay    •    Drag to pan, scroll to zoom"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	header.add_child(_status)
	var reset := Button.new()
	reset.text = "Fit Map"
	reset.pressed.connect(_reset_camera)
	header.add_child(reset)
	_map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map.clip_contents = true
	column.add_child(_map)
	_map.draw.connect(_draw_map)
	_map.gui_input.connect(_camera_input)
	var controls := HBoxContainer.new()
	column.add_child(controls)
	controls.add_child(_toggle)
	_toggle.text = "Pause"
	_toggle.pressed.connect(_toggle_play)
	_slider.step = 0.01
	_slider.max_value = 0.0
	_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slider.value_changed.connect(_scrub)
	controls.add_child(_slider)
	controls.add_child(_clock)
	var live := Button.new()
	live.text = "Return To Live"
	controls.add_child(live)
	live.pressed.connect(close)
	for c: Control in [reset, _toggle, _slider, live]:
		c.focus_mode = Control.FOCUS_NONE
	net.referee_chunk.connect(_receive)
	net.replay_reset.connect(close)
	net.lobby_received.connect(_check_role)
	_process(0.0)


func _check_role(info: Dictionary) -> void:
	if not RefereeReplay.eligible(info, net.spectating, net.replaying):
		close()


func close() -> void:
	hide()
	set_process(false)
	_request = 0
	timeline = RefereeTimeline.new()
	queue_free()


func _toggle_play() -> void:
	if _cursor >= _duration and _duration >= 0.0:
		_cursor = 0.0
	_playing = not _playing
	_failed = false
	_toggle.text = "Pause" if _playing else "Play"


func _scrub(t: float) -> void:
	if _request != 0 and _requested_at != t:
		# Coalesce rapid drags without waiting for a superseded RPC timeout.
		_retry_at = mini(_retry_at, Time.get_ticks_msec() + 260)
	_cursor = t
	_playing = false
	_failed = false
	_toggle.text = "Play"
	_process(0.0)


func _contains_cursor() -> bool:
	return _loaded and _cursor >= timeline.start and (_cursor < timeline.end or timeline.end >= _duration)


func _process(delta: float) -> void:
	if not is_instance_valid(net) or not RefereeReplay.eligible(net.lobby, net.spectating, net.replaying):
		close()
		return
	if _failed:
		return
	if _playing and _contains_cursor():
		_cursor = minf(_cursor + delta, _duration)
		if _cursor >= _duration:
			_playing = false
			_toggle.text = "Replay"
	_slider.set_value_no_signal(_cursor)
	_clock.text = "%s / %s" % [ReplayPlayer._clock(_cursor), ReplayPlayer._clock(maxf(0, _duration))]
	if not _contains_cursor():
		_painted_at = -1.0
		_status.text = "Loading recording…"
		var now := Time.get_ticks_msec()
		if now >= _retry_at:
			_request = Time.get_ticks_usec()
			_requested_at = _cursor
			_retry_at = now + 2000
			net.rpc_review_chunk.rpc_id(1, _request, _cursor)
		return
	if _painted_at == _cursor:
		return
	_painted_at = _cursor
	timeline.seek(_cursor)
	_status.text = "Match %s   " % ReplayPlayer._clock(timeline.match_seconds)
	_map.queue_redraw()


func _receive(request: int, duration: float, packet: PackedByteArray) -> void:
	if request != _request or request == 0 or is_queued_for_deletion():
		return
	_request = 0
	_retry_at = Time.get_ticks_msec() + 260
	if _requested_at != _cursor:
		return
	if not timeline.load_chunk(packet):
		_status.text = "Recording unavailable"
		_failed = true
		_playing = false
		_toggle.text = "Retry"
		return
	_loaded = true
	_painted_at = -1.0
	# Freeze the upper bound on open. Live packets cannot move the scrubber.
	if _duration < 0.0:
		_duration = duration
		_slider.max_value = duration
	_process(0.0)


func _reset_camera() -> void:
	_center = Vector2.ZERO
	_zoom = 1.0
	_map.queue_redraw()


func _scale_map() -> float:
	var fit := _map.size / (Game.map_half.max(Vector2.ONE) * 2.1)
	return maxf(0.01, minf(fit.x, fit.y) * _zoom)


func _camera_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_center -= event.relative / _scale_map()
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var offset: Vector2 = event.position - _map.size * 0.5
		_center += offset / _scale_map()
		_zoom = clampf(_zoom * (1.25 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.8), 1.0, 16.0)
		_center -= offset / _scale_map()
	_center = _center.clamp(-Game.map_half, Game.map_half)
	_map.queue_redraw()


func _point(x: float, z: float) -> Vector2:
	return _map.size * 0.5 + (Vector2(x, z) - _center) * _scale_map()


func _draw_map() -> void:
	var scale_by := _scale_map()
	_map.draw_rect(Rect2(_point(-Game.map_half.x, -Game.map_half.y), Game.map_half * 2 * scale_by), DarkRelay.BUTTON_FILL)
	for lane in Game.lanes:
		var points := PackedVector2Array()
		for p in lane.points:
			points.append(_point(p.x, p.z))
		if points.size() > 1:
			_map.draw_polyline(points, DarkRelay.HULL_EDGE, maxf(2.0, lane.width * scale_by))
	for rock in Game.obstacles:
		_map.draw_circle(_point(rock.x, rock.y), rock.z * scale_by, Color("374058"))
	if Game.walls != null:
		for w in Game.walls.segments:
			_map.draw_line(_point(w.x, w.y), _point(w.z, w.w), Color("546681"), maxf(1, Game.walls.half * 2 * scale_by))
	for event in timeline.effects:
		var fx: Dictionary = event[1]
		var radius := clampf(float(fx.get("r", 1)), 0.5, 30) * scale_by
		var spot := _point(fx.x, fx.z)
		_map.draw_arc(spot, radius, 0, TAU, 32, Color(1, 0.83, 0.45, 0.6), 1.5)
		if _zoom >= 2 and fx.get("e") in ["cast", "npc_move", "npc_impact"]:
			var action := str(fx.get("mv", fx.get("st", ""))).capitalize()
			_map.draw_string(ThemeDB.fallback_font, spot + Vector2(5, 18), action, HORIZONTAL_ALIGNMENT_LEFT, 160, 13, Color("ffd781"))
	for champions in [false, true]:
		for id in timeline.rows:
			var d: Dictionary = timeline.units.get(id, {})
			var r: Array = timeline.rows[id]
			if d.is_empty() or (d.kind == "champion") != champions or not (int(r[6]) & DedicatedServer.FLAG_ALIVE):
				continue
			var pos := _point(r[1], r[2])
			var color := Game.team_color(d.team)
			var radius := clampf(scale_by * 0.55, 2, 6)
			if champions:
				radius *= 2.2
				var border := Color("ffd781") if int(r[6]) & DedicatedServer.FLAG_STUNNED else Color.BLACK
				_map.draw_circle(pos, radius + 2, border)
			_map.draw_circle(pos, radius, color)
			if champions or _zoom >= 4:
				var bar := pos - Vector2(16, radius + 7)
				_map.draw_rect(Rect2(bar, Vector2(32, 4)), Color.BLACK)
				_map.draw_rect(Rect2(bar, Vector2(32 * clampf(r[4] / maxf(r[5], 1), 0, 1), 4)), color)
				var label: String = d.ign if d.ign != "" else d.name
				_map.draw_string(ThemeDB.fallback_font, bar - Vector2(44, 3), label, HORIZONTAL_ALIGNMENT_CENTER, 120, 13)
