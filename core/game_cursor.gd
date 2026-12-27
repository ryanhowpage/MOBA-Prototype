extends Node
## The game's own mouse cursors (Lit Hull style), as hardware cursors so they
## move with no lag. Autoloaded as GameCursor.
##
## Six looks, drawn by tools/cursors/gen_cursors.py into art/cursors/:
##   default      the arrow
##   attack       a red blade: the mouse is on something you can attack
##   ally         a green arrow with a shield: the mouse is on an ally
##   interact     a cyan arrow with a gold spark: a button, shop entry or
##                other clickable thing (also every Control that asks for the
##                pointing-hand shape)
##   target       a cyan reticle: an ability, ward, teleport or calldown is
##                being aimed
##   attack_move  a red bracket reticle: attack-move waits for its click
##
## How it switches: the arrow shape's image is swapped to the look that fits
## (only when it changes), so it works over the 3D world and over HUD panels
## alike. Text boxes and the shop's resize edges keep the system's I-beam and
## resize cursors.
##
## Size: 32 px at 1080p and 64 px at 4K (scaled with the screen height),
## times Settings > Video > Cursor Size. Settings > Video > Custom Cursor
## turns it all off (the system cursor comes back). Saved in its own file so
## it never fights the display settings file.
##
## Presentation only: it reads the player controller's state and never
## changes it. On a headless server or in --headless tests it does nothing.

const SETTINGS_PATH := "user://cursor_settings.cfg"
const LOOKS := ["default", "attack", "ally", "interact", "target", "attack_move"]
## Pre-drawn sizes in art/cursors (<look>_<size>.png); other sizes are
## resized from the next bigger one.
const DRAWN_SIZES := [32, 64, 128]
## Hotspot of each look on its 32-unit design grid (scaled with the size).
const HOTSPOTS := {
	"default": Vector2(2, 1.5), "attack": Vector2(2, 2), "ally": Vector2(2, 1.5),
	"interact": Vector2(2, 1.5), "target": Vector2(16, 16), "attack_move": Vector2(16, 16),
}
## Cursor size at 1080p, before the Settings scale.
const BASE_PX := 32.0
const SCALE_MIN := 50
const SCALE_MAX := 200
## Hardware cursors bigger than this misbehave on some systems.
const MAX_PX := 128
const MIN_PX := 16

signal settings_changed

## Settings > Video > Custom Cursor.
var enabled := true
## Settings > Video > Cursor Size, percent.
var scale_pct := 100
## Where the settings are saved (tests point it at a scratch file).
var settings_path := SETTINGS_PATH
## The look on the arrow shape right now ("" before the first frame).
var look := ""
## Size in pixels the images are built at.
var px := 0

var _images := {}
var _controller = null
var _active := false


func _init() -> void:
	# Loaded here, not in _ready: the Settings panel can be built before this
	# autoload is ready and reads these values.
	_load_settings()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_active = DisplayServer.get_name() != "headless"
	if not _active:
		set_process(false)
		return
	get_tree().node_added.connect(_on_node_added)
	get_tree().root.size_changed.connect(_rebuild)
	_rebuild()


## The size in pixels for a window `height` pixels tall at `pct` percent.
static func size_for(height: int, pct: int) -> int:
	var raw := BASE_PX * maxf(height, 1) / 1080.0 * pct / 100.0
	return clampi(roundi(raw / 2.0) * 2, MIN_PX, MAX_PX)


## The cursor image for `which` at `size` px: the pre-drawn file when there
## is one that size, else the next bigger one shrunk with Lanczos.
static func image_for(which: String, size: int) -> Image:
	var src: int = DRAWN_SIZES[-1]
	for s in DRAWN_SIZES:
		if s >= size:
			src = s
			break
	var tex := load("res://art/cursors/%s_%d.png" % [which, src]) as Texture2D
	if tex == null:
		return null
	var img := tex.get_image()
	if img == null:
		return null
	img = img.duplicate()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	if img.get_width() != size:
		img.resize(size, size, Image.INTERPOLATE_LANCZOS)
	return img


static func hotspot_for(which: String, size: int) -> Vector2:
	var h: Vector2 = HOTSPOTS.get(which, Vector2.ZERO) * (size / 32.0)
	return Vector2(clampf(roundf(h.x), 0, size - 1), clampf(roundf(h.y), 0, size - 1))


func set_enabled(on: bool) -> void:
	enabled = on
	_save_settings()
	_rebuild()
	settings_changed.emit()


func set_scale_pct(pct: int) -> void:
	scale_pct = clampi(pct, SCALE_MIN, SCALE_MAX)
	_save_settings()
	_rebuild()
	settings_changed.emit()


## Builds the images at the size the window and setting call for and puts
## them on (or takes them all off when the setting is off).
func _rebuild() -> void:
	if not _active:
		return
	if not enabled:
		_images.clear()
		px = 0
		look = ""
		Input.set_custom_mouse_cursor(null, Input.CURSOR_ARROW)
		Input.set_custom_mouse_cursor(null, Input.CURSOR_POINTING_HAND)
		return
	# The screen's height, not the window's: a cursor is as big on a windowed
	# game as on a fullscreen one.
	var size := size_for(DisplayServer.screen_get_size(DisplayServer.window_get_current_screen()).y, scale_pct)
	if size == px and not _images.is_empty():
		return
	px = size
	_images.clear()
	for which in LOOKS:
		var img := image_for(which, px)
		if img != null:
			_images[which] = img
	if _images.has("interact"):
		Input.set_custom_mouse_cursor(_images["interact"], Input.CURSOR_POINTING_HAND, hotspot_for("interact", px))
	look = ""
	_apply(_pick_look())


func _process(_delta: float) -> void:
	if enabled and not _images.is_empty():
		_apply(_pick_look())


func _apply(which: String) -> void:
	if which == look or not _images.has(which):
		return
	look = which
	Input.set_custom_mouse_cursor(_images[which], Input.CURSOR_ARROW, hotspot_for(which, px))


## Keeps the newest player controller (a new one is made each match).
func _on_node_added(node: Node) -> void:
	if node is PlayerController:
		_controller = node


## Which look fits right now. A clickable control under the mouse wins, then
## aiming, then a waiting attack-move, then the unit under the cursor.
func _pick_look() -> String:
	var hovered := get_viewport().gui_get_hovered_control()
	if hovered != null and _clickable(hovered):
		return "interact"
	var pc = _controller
	if pc == null or not is_instance_valid(pc) or not pc.is_inside_tree():
		return "default"
	# Combat looks never show over Settings or the post-game screen.
	if Audio.settings_open() or Game.game_over:
		return "default"
	return look_for_controller(pc)


## The look for player controller `pc`'s state (see _pick_look). Read through
## get() so it keeps working as the controller grows new aim modes.
static func look_for_controller(pc) -> String:
	if _aiming(pc):
		return "target"
	if pc.get("_awaiting_attack_move") == true:
		return "attack_move"
	var hover = pc.get("_hover")
	var champ = pc.get("champ")
	if hover == null or not is_instance_valid(hover) or champ == null or not is_instance_valid(champ):
		return "default"
	var t = hover.get("target")
	if t == null or not is_instance_valid(t):
		return "default"
	return "ally" if t.team == champ.team else "attack"


static func _aiming(pc) -> bool:
	var cast_aim = pc.get("_cast_aim")
	if cast_aim != null and is_instance_valid(cast_aim) and cast_aim.has_method("is_aiming") and cast_aim.is_aiming():
		return true
	var ward = pc.get("_ward_preview")
	if (ward != null and is_instance_valid(ward)) or pc.get("teleport_picking") == true:
		return true
	var calldown = pc.get("aimed_calldown")
	if calldown != null and int(calldown) >= 0:
		return true
	var champ = pc.get("champ")
	if champ != null and is_instance_valid(champ) and champ.has_method("is_charging") and champ.is_charging():
		return true
	return false


## True for an enabled button (or a Control asking for the hand) under the
## mouse: those get the "interact" look.
static func _clickable(c: Control) -> bool:
	if c.mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND:
		return true
	if c is BaseButton:
		return not (c as BaseButton).disabled
	return false


## Reads the settings file again (core/settings_sync.gd replaced it).
func reload() -> void:
	_load_settings()
	_rebuild()
	settings_changed.emit()


func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(settings_path) != OK:
		return
	enabled = bool(Display.setting(cfg, "cursor", "enabled", true))
	scale_pct = clampi(int(Display.setting(cfg, "cursor", "scale", 100)), SCALE_MIN, SCALE_MAX)


func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("cursor", "enabled", enabled)
	cfg.set_value("cursor", "scale", scale_pct)
	cfg.save(settings_path)
