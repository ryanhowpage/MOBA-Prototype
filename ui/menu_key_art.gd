class_name MenuKeyArt
extends Control
## The main menu's background: a slideshow of key art (art/menu/*.jpg) that
## crossfades from one piece to the next while each one drifts and zooms
## slowly. The pictures are rendered from the game's own champion models and
## ability effects by tools/menu_art/render_menu_art.gd; re-run it after a
## model changes and the menu picks the new pictures up.
##
## Each slide puts the blue team on the left and the red team on the right and
## keeps the middle dark, where the menu column sits. A dark band behind the
## column, sized in pixels from the column's own width, keeps the menu text
## readable at any window size. A caption in the bottom corner names the
## champions on screen. Presentation only.
##
## The slow zoom runs in a vertex shader (ZOOM_SHADER), not through the
## Control's scale: Godot snaps Control transforms to whole pixels, so scaling
## the TextureRect made the picture creep in one-pixel jumps and look shaky.
## The shader moves it by fractions of a pixel, so the drift is smooth.

## Seconds a slide shows before the next one starts fading in.
const HOLD := 7.0
## Seconds the crossfade takes.
const FADE := 1.8
## How far each slide zooms in over its time on screen (0.06 = 6%).
const ZOOM := 0.06

## Picture, then the champions in it (data/<id>.tres), blue side first.
const SLIDES := [
	["res://art/menu/menu_01_faceoff.jpg", ["flashpoint", "beepis", "regolith"], ["rime", "shear", "monolith"]],
	["res://art/menu/menu_02_supernova.jpg", ["corona", "coil", "kite"], ["null", "ion", "breach"]],
	["res://art/menu/menu_03_bastion.jpg", ["cordon", "lumen", "bloom"], ["bulkhead", "chorus", "vesper"]],
	["res://art/menu/menu_04_salvage.jpg", ["salvor", "keel", "glass"], ["ballast", "rivet", "kite"]],
	["res://art/menu/menu_05_breach.jpg", ["breach", "vesper", "rime"], ["corona", "flashpoint", "regolith"]],
]

## Zooms the picture about `pivot` (in the rect's local pixels) by `zoom`,
## below the pixel snapping, so the motion stays sub-pixel smooth.
const ZOOM_SHADER := """
shader_type canvas_item;
uniform float zoom = 1.0;
uniform vec2 pivot = vec2(0.0);
void vertex() {
	VERTEX = pivot + (VERTEX - pivot) * zoom;
}
"""

static var _zoom_shader: Shader = null

## The menu column this art sits behind; the readability band follows its width.
var column: Control = null

var _slides: Array = []   ## [texture, caption] for each slide that loaded.
var _front: TextureRect
var _back: TextureRect
var _band: TextureRect
var _caption: Label
var _index := 0
var _time := 0.0   ## Seconds since the front slide started fading in.
var _clock := 0.0
var _fading := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for s in SLIDES:
		var tex = load(s[0]) if ResourceLoader.exists(s[0]) else null
		if tex is Texture2D:
			_slides.append([tex, _names(s[1]) + "   vs   " + _names(s[2])])
	var void_bg := ColorRect.new()
	void_bg.color = DarkRelay.VOID
	void_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	void_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(void_bg)
	_back = _picture()
	_front = _picture()
	_band = _make_band()
	add_child(_shade_bottom())
	_caption = Label.new()
	_caption.add_theme_font_size_override("font_size", 15)
	_caption.add_theme_color_override("font_color", Color(DarkRelay.SIGNAL, 0.75))
	_caption.add_theme_color_override("font_outline_color", Color(DarkRelay.VOID, 0.9))
	_caption.add_theme_constant_override("outline_size", 6)
	_caption.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_caption.position = Vector2(24, -40)
	_caption.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_caption)
	if _slides.is_empty():
		_front.visible = false
		_back.visible = false
		return
	_index = randi() % _slides.size()
	_show(_front, _index)
	_back.modulate.a = 0.0
	resized.connect(_layout)
	_layout.call_deferred()


func _names(ids: Array) -> String:
	var out: PackedStringArray = []
	for id in ids:
		var d = load("res://data/%s.tres" % id)
		out.append(d.display_name if d != null else String(id).capitalize())
	return ", ".join(out)


func _picture() -> TextureRect:
	var t := TextureRect.new()
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _zoom_shader == null:
		_zoom_shader = Shader.new()
		_zoom_shader.code = ZOOM_SHADER
	var m := ShaderMaterial.new()
	m.shader = _zoom_shader
	t.material = m
	add_child(t)
	return t


## Sets how far `t` has zoomed in (1.0 = not at all).
func _set_zoom(t: TextureRect, z: float) -> void:
	(t.material as ShaderMaterial).set_shader_parameter("zoom", z)


## Zoom of `t` right now (for tests).
func zoom_of(t: TextureRect) -> float:
	return float((t.material as ShaderMaterial).get_shader_parameter("zoom"))


func _set_pivot(t: TextureRect) -> void:
	(t.material as ShaderMaterial).set_shader_parameter("pivot", size * Vector2(t.get_meta("pivot_x", 0.5), 0.5))


## Dark band down the middle, behind the menu column: solid under the column,
## fading out toward the champions on each side.
func _make_band() -> TextureRect:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.3, 0.5, 0.7, 1.0])
	var c := DarkRelay.VOID
	g.colors = PackedColorArray([Color(c, 0.0), Color(c, 0.62), Color(c, 0.78), Color(c, 0.62), Color(c, 0.0)])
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
	var w := minf(size.x, col_w * 2.6)
	_band.position = Vector2((size.x - w) * 0.5, 0)
	_band.size = Vector2(w, size.y)
	for t in [_front, _back]:
		_set_pivot(t)


func _show(t: TextureRect, i: int) -> void:
	t.texture = _slides[i][0]
	# Alternate the side each slide drifts toward.
	t.set_meta("pivot_x", 0.35 if i % 2 == 0 else 0.65)
	_set_pivot(t)
	_set_zoom(t, 1.0)
	t.set_meta("t0", _clock)
	_caption.text = _slides[i][1]


func _process(delta: float) -> void:
	if _slides.is_empty():
		return
	_time += delta
	_clock += delta
	# A slide is on screen for its fade in, its hold and the next one's fade.
	var life := HOLD + FADE * 2.0
	for t in [_front, _back]:
		if t.modulate.a > 0.0:
			_set_zoom(t, 1.0 + ZOOM * minf((_clock - float(t.get_meta("t0", _clock))) / life, 1.0))
	if _slides.size() < 2:
		return
	if not _fading and _time >= HOLD + FADE:
		_next()


## Starts the crossfade to the next slide: the new one fades in on top.
func _next() -> void:
	_fading = true
	_index = (_index + 1) % _slides.size()
	var old := _front
	_front = _back
	_back = old
	move_child(_front, _back.get_index() + 1)
	_show(_front, _index)
	_front.modulate.a = 0.0
	_time = 0.0
	_caption.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(_front, "modulate:a", 1.0, FADE).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_caption, "modulate:a", 1.0, FADE * 0.6).set_delay(FADE * 0.4)
	tw.chain().tween_callback(func() -> void:
		_back.modulate.a = 0.0
		_fading = false)


## Jumps straight to slide `i` (for screenshots and tests).
func show_slide(i: int) -> void:
	if _slides.is_empty():
		return
	_index = posmod(i, _slides.size())
	_show(_front, _index)
	_front.modulate.a = 1.0
	_back.modulate.a = 0.0
	_time = 0.0


func slide_count() -> int:
	return _slides.size()
