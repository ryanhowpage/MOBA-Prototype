class_name MenuKeyArt
extends Control
## The main menu's background: looping clips of real bot teamfights
## (art/menu/loops/*.ogv) that crossfade from one fight to the next. The clips
## are recorded from the game itself by tests/teamfight_capture.gd with
## cine=1 (a low camera drifting around the fight, no HUD or health bars);
## re-record them after big visual changes and list the files in CLIPS.
##
## A dark band behind the menu column, sized in pixels from the column's own
## width, keeps the menu text readable at any window size. A caption in the
## bottom-right corner names the map and the Voyagers in the fight. Presentation only.

## Seconds the crossfade between two clips takes.
const FADE := 1.6

## Clip, then its caption: the map, then the Voyagers on each side.
const CLIPS := [
	["res://art/menu/loops/prime_01_lagrange.ogv", "Relay Prime   ·   Lagrange, Tachyon   Vs   Sable, Photon"],
	["res://art/menu/loops/delta_02_three_teams.ogv", "The Delta   ·   Mirage, Oort, Equinox   Vs   Parsec, Perihelion"],
	["res://art/menu/loops/prime_02_corvid.ogv", "Relay Prime   ·   Lagrange, Comet   Vs   Corvid, Cinder"],
	["res://art/menu/loops/prime_03_tower.ogv", "Relay Prime   ·   Lagrange   Vs   Ferrite, Redshift"],
	["res://art/menu/loops/prime_04_quasar.ogv", "Relay Prime   ·   Ferrite, Tachyon   Vs   Quasar, Comet"],
]

## The menu column this art sits behind; the readability band follows its width.
var column: Control = null

var _clips: Array = []   ## [stream, caption] for each clip that loaded.
var _pending: Array[int] = []
var _front: VideoStreamPlayer
var _back: VideoStreamPlayer
var _band: TextureRect
var _caption: Label
var _index := 0
var _fading := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	var first = load(CLIPS[0][0]) if ResourceLoader.exists(CLIPS[0][0]) else null
	if first is VideoStream:
		_clips.append([first, CLIPS[0][1]])
	for i in range(1, CLIPS.size()):
		var path: String = CLIPS[i][0]
		if ResourceLoader.exists(path) and ResourceLoader.load_threaded_request(path) == OK:
			_pending.append(i)
	var void_bg := ColorRect.new()
	void_bg.color = DarkRelay.VOID
	void_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	void_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(void_bg)
	_back = _player()
	_front = _player()
	_band = _make_band()
	add_child(_shade_bottom())
	_caption = Label.new()
	_caption.add_theme_font_size_override("font_size", DarkRelay.FS_BODY)
	_caption.add_theme_color_override("font_color", Color(DarkRelay.SIGNAL, 0.75))
	_caption.add_theme_color_override("font_outline_color", Color(DarkRelay.VOID, 0.9))
	_caption.add_theme_constant_override("outline_size", 6)
	_caption.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_caption.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_caption.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_caption.position = Vector2(-24, -40)
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_caption)
	# The empty label already has a minimum width. Pin its right edge,
	# not its initial left edge, before the first clip supplies text.
	_caption.offset_right = -24.0
	resized.connect(_layout)
	_layout.call_deferred()
	if _clips.is_empty():
		_front.visible = false
		_back.visible = false
		return
	_start(_front, _index)
	_back.modulate.a = 0.0


func _exit_tree() -> void:
	# Pair outstanding requests with get even if the player leaves immediately.
	for i in _pending:
		ResourceLoader.load_threaded_get(CLIPS[i][0])
	_pending.clear()


func _player() -> VideoStreamPlayer:
	var v := VideoStreamPlayer.new()
	v.expand = true
	v.volume_db = -80.0
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# One clip alone just loops; with more, _process starts the next one.
	v.finished.connect(func() -> void:
		if v == _front and _clips.size() < 2:
			v.play())
	add_child(v)
	return v


## Dark band from the left edge, behind the left-anchored menu column:
## solid under the column, fading out toward the fight on the right.
func _make_band() -> TextureRect:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	var c := DarkRelay.VOID
	g.colors = PackedColorArray([Color(c, 0.82), Color(c, 0.66), Color(c, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 256
	gt.height = 1
	var t := TextureRect.new()
	t.texture = gt
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(t)
	return t


## A soft shade along the bottom edge so the caption reads.
func _shade_bottom() -> TextureRect:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(DarkRelay.VOID, 0.0), Color(DarkRelay.VOID, 0.7)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 1
	gt.height = 64
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	var t := TextureRect.new()
	t.texture = gt
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	t.offset_top = -120
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _layout() -> void:
	var col_w := 420.0
	if column != null and is_instance_valid(column):
		col_w = maxf(col_w, column.size.x)
	var right := col_w
	if column != null and is_instance_valid(column):
		right = column.global_position.x - global_position.x + col_w
	var w := minf(size.x, right + col_w * 0.9)
	_band.position = Vector2.ZERO
	_band.size = Vector2(w, size.y)
	for v in [_front, _back]:
		_cover(v)


## Sizes `v` to cover the whole menu at the clip's aspect ratio, centered
## (the edges that don't fit are cut off, never stretched).
func _cover(v: VideoStreamPlayer) -> void:
	var tex := v.get_video_texture()
	var aspect := 16.0 / 9.0
	if tex != null and tex.get_height() > 0:
		aspect = float(tex.get_width()) / tex.get_height()
	var s := Vector2(size.x, size.x / aspect)
	if s.y < size.y:
		s = Vector2(size.y * aspect, size.y)
	v.size = s.ceil()
	v.position = ((size - s) * 0.5).floor()


func _start(v: VideoStreamPlayer, i: int) -> void:
	v.stream = _clips[i][0]
	v.play()
	_cover(v)
	_caption.text = _clips[i][1]


func _process(_delta: float) -> void:
	for pending_index in range(_pending.size() - 1, -1, -1):
		var i := _pending[pending_index]
		var path: String = CLIPS[i][0]
		var status := ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		_pending.remove_at(pending_index)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			var stream := ResourceLoader.load_threaded_get(path) as VideoStream
			if stream != null:
				_clips.append([stream, CLIPS[i][1]])
				if _clips.size() == 1:
					_front.show()
					_back.show()
					_back.modulate.a = 0.0
					_start(_front, 0)
	if _clips.size() < 2 or _fading or not _front.is_playing():
		return
	var length := _front.get_stream_length()
	if length > 0.0 and _front.stream_position >= length - FADE:
		_next()


## Starts the crossfade to the next clip: the new one fades in on top.
func _next() -> void:
	_fading = true
	_index = (_index + 1) % _clips.size()
	var old := _front
	_front = _back
	_back = old
	# Keep the old clip just above the backdrop so neither player climbs past the shades and caption.
	move_child(_back, 1)
	_start(_front, _index)
	_front.modulate.a = 0.0
	_caption.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(_front, "modulate:a", 1.0, FADE).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_caption, "modulate:a", 1.0, FADE * 0.6).set_delay(FADE * 0.4)
	tw.chain().tween_callback(func() -> void:
		_back.stop()
		_back.modulate.a = 0.0
		_fading = false)


## Jumps straight to clip `i`, `at` seconds in (for screenshots and tests).
func show_clip(i: int, at := 0.0) -> void:
	if _clips.is_empty():
		return
	_index = posmod(i, _clips.size())
	_back.stop()
	_back.modulate.a = 0.0
	_start(_front, _index)
	if at > 0.0:
		_front.stream_position = at
	_front.modulate.a = 1.0
	_fading = false


func clip_count() -> int:
	return _clips.size()


## Length in seconds of clip `i`, once it has started playing (for tests).
func clip_length() -> float:
	return _front.get_stream_length()


## The player showing the current clip (for tests).
func front_player() -> VideoStreamPlayer:
	return _front
