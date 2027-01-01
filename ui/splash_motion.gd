class_name SplashMotion
extends Node
## Makes a picture that shows splash art move: SplashMotion.on(rect, voyager,
## skin) after its texture is set. The Voyager breathes, its cape and hair
## sway, its lights and fire flicker, and clouds and light move behind it
## (ui/splash_motion.gdshader). What moves comes from the picture's motion map
## in art/splash/motion/, drawn by tools/champion_portraits/motion.gd; a
## picture without one stays still.
##
## The still shows at once. Its map is read on a worker thread and the motion
## fades in once it is there, so no screen opens later for it. Settings > Video >
## Animated Splash Art turns it off. Presentation only.

const DIR := "res://art/splash/motion/"
const SHADER := preload("res://ui/splash_motion.gdshader")
const NAME := "SplashMotion"
## Seconds the motion takes to fade in.
const FADE := 0.8
## The longest step of the clock (s): after a hitch the picture goes on where
## it was instead of jumping.
const MOST_STEP := 0.05

## Tests only: a headless run animates too.
static var when_headless := false
## Maps read so far, by path.
static var _maps := {}

var _item: CanvasItem
var _path := ""
var _material := ShaderMaterial.new()
## What the picture is drawn with while it stands still.
var _still: Material
var _clock := 0.0
var _alive := 0.0
var _muted := false
var _asked := false


## Animates `item`, which shows `d`'s splash art in `skin`, or returns null when
## that picture has no motion map. Call it again when the picture changes.
static func on(item: CanvasItem, d: ChampionData, skin := "") -> SplashMotion:
	var old := item.get_node_or_null(NAME) as SplashMotion
	var path := map_of(d, skin)
	if old != null and old._path == path:
		return old
	if old != null:
		old._stand_still()
		item.remove_child(old)
		old.queue_free()
	if path == "" or (DisplayServer.get_name() == "headless" and not when_headless):
		return null
	var made := SplashMotion.new()
	made.name = NAME
	made._item = item
	made._path = path
	made._still = item.material
	# Ten on one screen don't breathe in step.
	made._clock = float(absi(path.hash()) % 1000) * 0.1
	item.add_child(made)
	return made


## The motion map that belongs to AbilityIcons.splash(d, skin), or "".
static func map_of(d: ChampionData, skin := "") -> String:
	if d == null:
		return ""
	var id := d.resource_path.get_file().get_basename()
	if not VoyagerSkins.entry(id, skin).is_empty() and ResourceLoader.exists(AbilityIcons.SPLASH_DIR + "skins/" + skin + ".jpg"):
		id = skin
	var path := DIR + id + ".jpg"
	return path if ResourceLoader.exists(path) else ""


func _ready() -> void:
	_material.shader = SHADER
	_material.set_shader_parameter("clock", _clock)
	Display.splash_motion_changed.connect(_on_setting)


func _exit_tree() -> void:
	# A read that was asked for has to be picked up.
	if _asked and not _maps.has(_path):
		_maps[_path] = ResourceLoader.load_threaded_get(_path)


## Gray and dim, for a player who is still loading.
func mute(on_: bool, still: Material) -> void:
	_still = still
	_muted = on_
	_material.set_shader_parameter("muted", 1.0 if on_ else 0.0)
	if not moving():
		_item.material = still


func moving() -> bool:
	return _item != null and _item.material == _material


func _on_setting(on_: bool) -> void:
	if not on_:
		_stand_still()


func _stand_still() -> void:
	_alive = 0.0
	if moving():
		_item.material = _still


func _process(delta: float) -> void:
	if not Display.splash_motion or not _item.is_visible_in_tree():
		return
	if not moving():
		if not _read():
			return
		_material.set_shader_parameter("motion", _maps[_path])
		_item.material = _material
	_clock += minf(delta, MOST_STEP)
	_material.set_shader_parameter("clock", _clock)
	if _alive < 1.0:
		_alive = minf(1.0, _alive + minf(delta, MOST_STEP) / FADE)
		_material.set_shader_parameter("alive", smoothstep(0.0, 1.0, _alive))


## True once the map is in memory.
func _read() -> bool:
	if _maps.has(_path):
		return _maps[_path] != null
	if not _asked:
		_asked = ResourceLoader.load_threaded_request(_path) == OK
		return false
	if ResourceLoader.load_threaded_get_status(_path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return false
	_maps[_path] = ResourceLoader.load_threaded_get(_path)
	return _maps[_path] != null
