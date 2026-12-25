class_name VoyagerCard
extends Control
## One Voyager in the Collection (ui/champion_browser.gd): a chamfered picture
## with the name over its foot, a lock and dim art when the player doesn't have
## it, and a glowing edge when it is picked. Big cards make up the card wall and
## show splash art with the class; small ones make up the strip under a
## Voyager's page and show the portrait.

signal pressed

const CUT := 9.0
## Pixels the splash art is cut and shrunk to, sharp on a card at twice its size.
const ART := Vector2i(264, 318)
## Card height for each pixel of width, big and small.
const TALL := 1.2
const TALL_SMALL := 1.13
const NAME_BAR := 23.0

var voyager: ChampionData
var big := true
var _pic: Texture2D
var _shut := false
var _picked := false
var _over := false
var _words := VBoxContainer.new()
static var _lock: Texture2D


static func make(d: ChampionData, on_wall: bool) -> VoyagerCard:
	var card := VoyagerCard.new()
	card.voyager = d
	card.big = on_wall
	card.name = ("Card_" if on_wall else "Tile_") + d.display_name
	card._build()
	return card


func _build() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tooltip_text = NewContent.tag_voyager("%s\n%s · %s" % [voyager.display_name, voyager.class_and_style(), voyager.faction], voyager)
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.add_theme_constant_override("separation", -2)
	_words.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_words.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_words)
	var nm := DarkRelay.label(voyager.display_name, DarkRelay.FS_BODY if big else DarkRelay.FS_SMALL, DarkRelay.SIGNAL)
	nm.add_theme_font_override("font", DarkRelay.ui_font(700 if big else 600))
	nm.clip_text = true
	_words.add_child(nm)
	if big:
		_words.offset_left = 11
		_words.offset_right = -6
		_words.offset_bottom = -7
		_words.add_child(DarkRelay.label(voyager.champion_class, DarkRelay.FS_SMALL, DarkRelay.TEXT_2))
		if NewContent.is_new_voyager(voyager):
			var pill := NewContent.badge(DarkRelay.FS_MICRO)
			pill.position = Vector2(8, 8)
			add_child(pill)
	else:
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_words.offset_bottom = -2
		_pic = AbilityIcons.portrait(voyager)
	mouse_entered.connect(_hover.bind(true))
	mouse_exited.connect(_hover.bind(false))


func set_width(w: float) -> void:
	custom_minimum_size = Vector2(w, roundf(w * (TALL if big else TALL_SMALL)))


## The picture on the card (null until load_art on a big one).
func art() -> Texture2D:
	return _pic


## Cuts the card's part out of the splash art. It is shrunk here because the
## splash art has no mipmaps, and the full picture isn't kept.
func load_art() -> void:
	var path := AbilityIcons.SPLASH_DIR + voyager.resource_path.get_file().get_basename() + ".jpg"
	var whole: Texture2D = load(path) if ResourceLoader.exists(path) else AbilityIcons.broadcast_portrait(voyager)
	var img := whole.get_image()
	if img == null:
		_pic = whole
	else:
		if img.is_compressed():
			img.decompress()
		var from := img.get_size()
		var wide := mini(from.x, roundi(from.y / TALL))
		img = img.get_region(Rect2i((from.x - wide) / 2, 0, wide, from.y))
		img.resize(ART.x, ART.y, Image.INTERPOLATE_LANCZOS)
		img.generate_mipmaps()
		_pic = ImageTexture.create_from_image(img)
	queue_redraw()


func show_state(shut: bool) -> void:
	_shut = shut
	queue_redraw()


func is_shut() -> bool:
	return _shut


func show_picked(on: bool) -> void:
	_picked = on
	queue_redraw()


func is_picked() -> bool:
	return _picked


func _hover(on: bool) -> void:
	_over = on
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pressed.emit()


func _draw() -> void:
	var box := Rect2(Vector2.ZERO, size)
	var tint := voyager.color_tint
	if _picked:
		for i in 4:
			draw_polyline(_outline(box.grow(1.0 + i * 1.5)), Color(tint, 0.34 - i * 0.08), 2.5, true)
	draw_colored_polygon(_corners(box), DarkRelay.INSET.lerp(tint, 0.12))
	var shade := Color.WHITE
	if _shut and not _picked:
		shade = Color(0.5, 0.52, 0.6) if _over else Color(0.36, 0.39, 0.48)
	elif not _over and not _picked:
		shade = Color(0.92, 0.92, 0.92)
	if _pic != null:
		# The portrait stops at the name bar; splash art goes under the name.
		var part := box if big else Rect2(0, 0, size.x, size.y - NAME_BAR)
		var points := _corners(box) if big else _corners(part, true)
		var uvs := PackedVector2Array()
		for p in points:
			uvs.append(_uv(p, part))
		draw_polygon(points, PackedColorArray([shade]), uvs, _pic)
	if big:
		var top := size.y * 0.52
		var full := size.y * 0.84
		var clear := Color(DarkRelay.VOID, 0.0)
		var dark := Color(DarkRelay.VOID, 0.94)
		draw_polygon([Vector2(0, top), Vector2(size.x, top), Vector2(size.x, full), Vector2(0, full)], [clear, clear, dark, dark])
		draw_colored_polygon([Vector2(0, full), Vector2(size.x, full), Vector2(size.x, size.y - CUT), Vector2(size.x - CUT, size.y), Vector2(CUT, size.y), Vector2(0, size.y - CUT)], dark)
	else:
		draw_colored_polygon([Vector2(0, size.y - NAME_BAR), Vector2(size.x, size.y - NAME_BAR), Vector2(size.x, size.y - CUT), Vector2(size.x - CUT, size.y), Vector2(CUT, size.y), Vector2(0, size.y - CUT)], DarkRelay.VOID)
	var line := tint if _picked else (Color(DarkRelay.UI_LINE, 0.8) if _over else DarkRelay.HULL_EDGE)
	draw_polyline(_outline(box.grow(-0.5)), line, 2.0 if _picked else 1.0, true)
	if _shut:
		if _lock == null:
			_lock = DarkRelay.glyph_icon("lock")
		var at := Vector2(size.x - 24, 10) if big else Vector2(size.x - 20, 6)
		draw_circle(at + Vector2(7, 7), 11.0, Color(DarkRelay.VOID, 0.6), true, -1.0, true)
		draw_texture(_lock, at)


## The portrait is square, so a small card crops its sides or its foot.
func _uv(p: Vector2, part: Rect2) -> Vector2:
	var uv := p / part.size
	if big:
		return uv
	var shape := part.size.x / part.size.y
	return Vector2(uv.x, uv.y / shape) if shape >= 1.0 else Vector2((uv.x - 0.5) * shape + 0.5, uv.y)


func _corners(r: Rect2, flat_foot := false) -> PackedVector2Array:
	var a := r.position
	var b := r.end
	var foot := 0.0 if flat_foot else CUT
	var out := PackedVector2Array([Vector2(a.x + CUT, a.y), Vector2(b.x - CUT, a.y), Vector2(b.x, a.y + CUT), Vector2(b.x, b.y - foot)])
	if foot > 0.0:
		out.append(Vector2(b.x - foot, b.y))
		out.append(Vector2(a.x + foot, b.y))
	out.append(Vector2(a.x, b.y - foot))
	out.append(Vector2(a.x, a.y + CUT))
	return out


func _outline(r: Rect2) -> PackedVector2Array:
	var out := _corners(r)
	out.append(out[0])
	return out
