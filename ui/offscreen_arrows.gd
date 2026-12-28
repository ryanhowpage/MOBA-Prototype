class_name OffscreenArrows
extends Control
## Settings > Camera "Off-screen ally arrows": for each ally in trouble
## (AllyWatch: low health and taking damage) who is off screen, an arrow on
## the screen edge points toward them, with their portrait and health. Covers
## the whole screen and never takes the mouse. Read-only.

## How far inside the screen edge the arrows sit (pixels).
const MARGIN := 46.0
const RADIUS := 17.0

## An ally was in trouble last frame, so arrows may be on screen.
var _drawn := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _process(_delta: float) -> void:
	var cam = Game.camera
	var trouble: bool = cam is CameraRig and cam.watch != null and not cam.watch.in_trouble().is_empty()
	# Once more after the last ally is safe, to clear the arrows.
	if trouble or _drawn:
		queue_redraw()
	_drawn = trouble


## [{unit, at (screen point on the edge), dir (unit vector)}] for each ally
## in trouble who is off screen right now.
func arrows() -> Array:
	var out := []
	if not (Display.camera_option("offscreen_arrows") or AllyPortraits.distress_call()):
		return out
	var cam = Game.camera
	if not (cam is CameraRig) or not is_instance_valid(cam) or cam.watch == null:
		return out
	var rect := get_viewport().get_visible_rect()
	for u in cam.watch.in_trouble():
		var a := OffscreenArrows.edge_arrow(cam, u.global_position, rect)
		if not a.is_empty():
			a["unit"] = u
			out.append(a)
	return out


## {at, dir} for an arrow toward world point `world` on the edge of `rect`
## (the viewport), or {} when it is on screen. A point behind the camera, or
## closer in front than its near plane, has no usable screen position
## (unproject_position mirrors or blows up there), so its direction comes
## from where it sits around the camera instead.
static func edge_arrow(cam: Camera3D, world: Vector3, rect: Rect2) -> Dictionary:
	var center := rect.size / 2.0
	var local: Vector3 = cam.global_transform.affine_inverse() * world
	var d: Vector2
	if -local.z <= cam.near:
		# Camera space: +X right, +Y up; screen Y runs down.
		d = Vector2(local.x, -local.y)
		if d.length() < 0.001:
			d = Vector2.DOWN
	else:
		var p: Vector2 = cam.unproject_position(world)
		if rect.grow(-8.0).has_point(p):
			return {}
		d = p - center
		if d.length() < 1.0:
			return {}
	var dir := d.normalized()
	var half := center - Vector2(MARGIN, MARGIN)
	var s := minf(half.x / maxf(absf(dir.x), 0.0001), half.y / maxf(absf(dir.y), 0.0001))
	return {"at": center + dir * s, "dir": dir}


func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 120.0)
	var red := Color(1.0, 0.25, 0.2).lerp(Color.WHITE, pulse * 0.35)
	for a in arrows():
		var u = a.unit
		var at: Vector2 = a.at
		var dir: Vector2 = a.dir
		var side := Vector2(-dir.y, dir.x)
		var tip := at + dir * (RADIUS + 14.0)
		draw_colored_polygon(PackedVector2Array([tip, at + dir * RADIUS + side * 9.0, at + dir * RADIUS - side * 9.0]), red)
		draw_circle(at, RADIUS + 2.0, red)
		draw_circle(at, RADIUS, DarkRelay.UI_BG)
		var tex: Texture2D = AbilityIcons.portrait(u.data) if u.get("data") != null else null
		if tex != null:
			draw_texture_rect(tex, Rect2(at - Vector2(RADIUS, RADIUS) * 0.8, Vector2(RADIUS, RADIUS) * 1.6), false)
		var share: float = clampf(u.hp / maxf(u.max_hp, 1.0), 0.0, 1.0)
		var bar := Rect2(at + Vector2(-RADIUS, RADIUS + 4.0), Vector2(RADIUS * 2.0, 4.0))
		draw_rect(bar, Color(0, 0, 0, 0.75))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * share, bar.size.y)), DarkRelay.BAD)
