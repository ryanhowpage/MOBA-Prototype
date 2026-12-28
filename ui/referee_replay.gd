class_name RefereeReplay
extends Control
## A second viewport photographs this referee's camera, including world effects.
## Playback only replaces the image in this panel. Live networking keeps running.

const HISTORY_MS := 10000
const SAMPLE_MS := 100
const MAX_WIDTH := 640
const MAX_HEIGHT := 360

var _capture := SubViewport.new()
var _camera := Camera3D.new()
var _history: Array[Dictionary] = []
var _clip: Array[Dictionary] = []
var _capture_generation := 0
var _encoder := -1
var _pending := {}
var _last_request := -SAMPLE_MS
var _index := -1
var _cursor_ms := 0.0
var _playing := false
var net: DedicatedServer
var full_button: Button
var replay_button := Button.new()
var _full: RefereeMatchReplay
var _panel := PanelContainer.new()
var _picture := TextureRect.new()
var _seek := HSlider.new()
var _toggle := Button.new()
var _clock := Label.new()


static func eligible(lobby: Dictionary, watching: bool, offline_replay: bool) -> bool:
	return watching and not offline_replay and lobby.get("referee", false) and lobby.get("in_match", false) \
		and lobby.get("comp", {}).get("draft", "") == Competition.FORMAT_TOURNAMENT


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_capture.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_capture.gui_disable_input = true
	add_child(_capture)
	_capture.add_child(_camera)
	_camera.current = true
	# Space belongs to the spectator camera after returning to live.
	replay_button.focus_mode = Control.FOCUS_NONE
	replay_button.text = "Instant Replay"
	replay_button.disabled = true
	add_child(replay_button)
	replay_button.position.x = 16
	replay_button.pressed.connect(open_clip)
	if net != null:
		full_button = Button.new()
		full_button.focus_mode = Control.FOCUS_NONE
		full_button.text = "Match Replay"
		add_child(full_button)
		full_button.pressed.connect(open_match)
		net.replay_reset.connect(_discard)
		net.lobby_received.connect(_role_changed)
	add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_panel.hide()
	var column := VBoxContainer.new()
	_panel.add_child(column)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	column.add_child(_picture)
	var controls := HBoxContainer.new()
	column.add_child(controls)
	controls.add_child(_toggle)
	_toggle.text = "Pause"
	_toggle.pressed.connect(_toggle_play)
	_seek.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_seek.step = 1
	controls.add_child(_seek)
	_seek.value_changed.connect(_scrub)
	controls.add_child(_clock)
	var live := Button.new()
	live.text = "Return To Live"
	controls.add_child(live)
	live.pressed.connect(close_clip)
	resized.connect(_layout)
	_layout()


func _role_changed(info: Dictionary) -> void:
	if not eligible(info, net.spectating, net.replaying):
		_discard()


func _discard() -> void:
	_capture_generation += 1
	_history.clear()
	close_clip()
	replay_button.disabled = true
	if is_instance_valid(_full):
		_full.close()


func open_match() -> void:
	if is_instance_valid(_full) or net == null or not eligible(net.lobby, net.spectating, net.replaying):
		return
	close_clip()
	_full = RefereeMatchReplay.new()
	_full.net = net
	add_child(_full)


func _layout() -> void:
	_picture.custom_minimum_size = Vector2(minf(MAX_WIDTH, size.x * 0.85), minf(MAX_HEIGHT, size.y * 0.65))
	_panel.reset_size()
	_panel.position = (size - _panel.size) * 0.5


func _process(delta: float) -> void:
	if _encoder >= 0 and WorkerThreadPool.is_task_completed(_encoder):
		_finish_encode()
	var stamp := Time.get_ticks_msec()
	if stamp - _last_request >= SAMPLE_MS and DisplayServer.get_name() != "headless":
		var source := get_viewport().get_camera_3d()
		var screen := get_viewport_rect().size
		if source != null and screen.x > 0 and screen.y > 0:
			_last_request = stamp
			var scale_factor := minf(MAX_WIDTH / screen.x, MAX_HEIGHT / screen.y)
			_capture.size = Vector2i((screen * scale_factor).round()).max(Vector2i.ONE)
			_camera.global_transform = source.get_camera_transform()
			_camera.keep_aspect = source.keep_aspect
			_camera.projection = source.projection
			_camera.size = source.size
			_camera.fov = source.fov
			_camera.near = source.near
			_camera.far = source.far
			_camera.frustum_offset = source.frustum_offset
			_camera.cull_mask = source.cull_mask
			_camera.environment = source.environment
			_camera.attributes = source.attributes
			_capture.render_target_update_mode = SubViewport.UPDATE_ONCE
			RenderingServer.frame_post_draw.connect(_capture_frame.bind(stamp, Game.match_time, _capture_generation), CONNECT_ONE_SHOT)
	if _playing and not _clip.is_empty():
		_cursor_ms = minf(_cursor_ms + delta * 1000.0, float(_clip.back().stamp))
		_show_cursor()
		if _cursor_ms >= float(_clip.back().stamp):
			_playing = false
			_toggle.text = "Replay"


func _capture_frame(stamp: int, seconds: float, generation: int) -> void:
	if generation != _capture_generation or not is_inside_tree() or is_queued_for_deletion():
		return
	var frame := _capture.get_texture().get_image()
	if frame != null and not frame.is_empty():
		_encode(frame, stamp, seconds)


# Keep one image in flight. Drain in order before replacing it or opening a
# clip. Only the private image and result travel to the worker.
func _encode(frame: Image, stamp: int, seconds: float) -> void:
	_finish_encode()
	_pending = {"stamp": stamp, "seconds": seconds, "generation": _capture_generation}
	_encoder = WorkerThreadPool.add_task(_compress.bind(frame, _pending))


static func _compress(frame: Image, result: Dictionary) -> void:
	result.jpg = frame.save_jpg_to_buffer(0.82)


func _finish_encode() -> void:
	if _encoder < 0:
		return
	WorkerThreadPool.wait_for_task_completion(_encoder)
	_encoder = -1
	if _pending.generation == _capture_generation:
		_remember(_pending.stamp, _pending.seconds, _pending.jpg)
	_pending = {}


func _exit_tree() -> void:
	_capture_generation += 1
	_finish_encode()


func _remember(stamp: int, seconds: float, bytes: PackedByteArray) -> void:
	_history.append({"stamp": stamp, "seconds": seconds, "jpg": bytes})
	while not _history.is_empty() and stamp - int(_history.front().stamp) > HISTORY_MS:
		_history.pop_front()
	replay_button.disabled = _history.size() < 2


func open_clip() -> void:
	_finish_encode()
	if _history.size() < 2:
		return
	_clip.assign(_history)
	_seek.min_value = _clip.front().stamp
	_seek.max_value = _clip.back().stamp
	_cursor_ms = _seek.min_value
	_index = -1
	_playing = true
	_toggle.text = "Pause"
	replay_button.hide()
	if full_button != null:
		full_button.hide()
	_panel.show()
	_layout()
	_show_cursor()


func close_clip() -> void:
	_playing = false
	_clip.clear()
	_index = -1
	_picture.texture = null
	_panel.hide()
	replay_button.show()
	if full_button != null:
		full_button.show()


func _toggle_play() -> void:
	if _clip.is_empty():
		return
	if _cursor_ms >= float(_clip.back().stamp):
		_cursor_ms = _clip.front().stamp
	_playing = not _playing
	_toggle.text = "Pause" if _playing else "Play"
	_show_cursor()


func _scrub(value: float) -> void:
	if _clip.is_empty():
		return
	_playing = false
	_toggle.text = "Play"
	_cursor_ms = value
	_show_cursor()


func _show_cursor() -> void:
	_seek.set_value_no_signal(_cursor_ms)
	var i := _clip.size() - 1
	while i > 0 and float(_clip[i].stamp) > _cursor_ms:
		i -= 1
	if i == _index:
		return
	_index = i
	var image := Image.new()
	if image.load_jpg_from_buffer(_clip[i].jpg) == OK:
		_picture.texture = ImageTexture.create_from_image(image)
	var seconds := int(_clip[i].seconds)
	_clock.text = "%d:%02d" % [seconds / 60, seconds % 60]
