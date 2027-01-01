class_name CardArt
extends Control
## A picture that fills its box like a photo in a frame: cut to the box's shape,
## with cut corners, and never stretched. Voyager select uses it for splash art,
## headshots and skins.
##
## Splash art is read on a worker thread (show_splash), so a screen with many
## cards opens without a wait and each picture appears once it is there. It moves
## when the setting for that is on.

## Looks for a picture of something that can't be picked: gray, then bright.
const PLAIN := Vector2(0.0, 1.0)
const TAKEN := Vector2(1.0, 0.34)
const BANNED := Vector2(1.0, 0.72)
const PICKED := Vector2(0.9, 0.42)
const LOCKED := Vector2(0.4, 0.42)
const LOCKED_CARD := Vector2(0.3, 0.5)

static var _looks := {}
## Pictures read so far stay here: path, then texture.
static var _art := {}

var picture: Texture2D:
	set(value):
		if picture != value:
			picture = value
			queue_redraw()
## The part of the picture to fill the box from, as shares of its size.
var part := Rect2(0, 0, 1, 1)
## Where the picture sits when its shape differs from the box: 0.5 is the middle.
var focus := Vector2(0.5, 0.3)
## Cut corners: top left, top right, bottom right, bottom left.
var corners := Vector4(7, 7, 7, 7)
var look := PLAIN:
	set(value):
		if look == value:
			return
		look = value
		SplashMotion.on(self, null)
		material = look_material(value)
		_move()
var _wanted := ""
var _voyager: ChampionData
var _skin := ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	material = look_material(PLAIN)
	resized.connect(queue_redraw)


func _ready() -> void:
	set_process(_wanted != "" and picture == null)


static func look_material(shade: Vector2) -> ShaderMaterial:
	if shade == PLAIN:
		return AbilityIcons.sharp_material()
	if not _looks.has(shade):
		var m: ShaderMaterial = AbilityIcons.sharp_material().duplicate()
		m.set_shader_parameter("gray", shade.x)
		m.set_shader_parameter("bright", shade.y)
		_looks[shade] = m
	return _looks[shade]


## Shows `d`'s splash art in `skin` once it is read.
func show_splash(d: ChampionData, skin := "") -> void:
	# The Voyager stands in the middle of the wide picture.
	part = Rect2(0.3145, 0.0, 0.3711, 1.0)
	var path := splash_path(d, skin)
	if path == _wanted:
		return
	_wanted = path
	_voyager = d
	_skin = skin
	_move()
	set_process(false)
	if path == "":
		picture = AbilityIcons.broadcast_portrait(d)
		part = Rect2(0, 0, 1, 1)
	elif _art.has(path):
		picture = _art[path]
	elif DisplayServer.get_name() == "headless":
		picture = load(path)
	else:
		picture = null
		ResourceLoader.load_threaded_request(path)
		set_process(true)


## Splash art that isn't gray moves (Settings > Video > Animated Splash Art).
func _move() -> void:
	SplashMotion.on(self, _voyager if look == PLAIN else null, _skin)


static func splash_path(d: ChampionData, skin := "") -> String:
	if d == null:
		return ""
	var id := d.resource_path.get_file().get_basename()
	if not VoyagerSkins.entry(id, skin).is_empty():
		var worn := AbilityIcons.SPLASH_DIR + "skins/" + skin + ".jpg"
		if ResourceLoader.exists(worn):
			return worn
	var path := AbilityIcons.SPLASH_DIR + id + ".jpg"
	return path if ResourceLoader.exists(path) else ""


func _process(_delta: float) -> void:
	if not _art.has(_wanted):
		match ResourceLoader.load_threaded_get_status(_wanted):
			ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				return
			ResourceLoader.THREAD_LOAD_LOADED:
				_art[_wanted] = ResourceLoader.load_threaded_get(_wanted)
			_:
				_art[_wanted] = load(_wanted)
	set_process(false)
	picture = _art[_wanted]


## Lets go of the splash art (several MB each) when the screen closes.
static func forget() -> void:
	_art.clear()


## The box's outline with its cut corners.
static func outline(rect: Rect2, cut: Vector4) -> PackedVector2Array:
	var a := rect.position
	var b := rect.end
	return PackedVector2Array([
		Vector2(a.x, a.y + cut.x), Vector2(a.x + cut.x, a.y),
		Vector2(b.x - cut.y, a.y), Vector2(b.x, a.y + cut.y),
		Vector2(b.x, b.y - cut.z), Vector2(b.x - cut.z, b.y),
		Vector2(a.x + cut.w, b.y), Vector2(a.x, b.y - cut.w),
	])


func _draw() -> void:
	if picture == null or size.x < 1.0 or size.y < 1.0:
		return
	var have := part.size * picture.get_size()
	var k := maxf(size.x / have.x, size.y / have.y)
	var shown := size / k / picture.get_size()
	var from := part.position + (part.size - shown) * focus
	var points := outline(Rect2(Vector2.ZERO, size), corners)
	var uvs := PackedVector2Array()
	for p in points:
		uvs.append(from + p / size * shown)
	draw_colored_polygon(points, Color.WHITE, uvs, picture)
