class_name SunShadow
extends Node
## Fits the match sun's shadow map to the ground the camera shows.
##
## Godot's default cuts the view into four slices by distance and draws every
## shadow caster into each. The match camera looks down from high up, so all
## the ground it shows lies in one or two of them and the rest were drawn for
## nothing: more than half of all draw calls. This keeps one slice that ends
## just past the far edge of the visible ground, and softens it to the edge
## width the old slices had. A camera that sees too far (the horizon, or a
## spectator zoomed far out) gets the four slices back.

## Shadows reach this far below the deck, for pits and ledges (meters).
const BELOW := 3.0
## Farther than this, one slice would be coarser than the four.
const REACH := 70.0
## The end is rounded up to this step, so a gliding zoom doesn't make edges crawl.
const STEP := 0.5
## Radius (m) of the slice that held the ground at the normal zoom, and how
## many times sharper one slice is, having the whole shadow map to itself.
const OLD_RADIUS := 34.9
const SHARPER := 2.0

var sun: DirectionalLight3D
var _end := -1.0


static func fit(light: DirectionalLight3D) -> void:
	var s := SunShadow.new()
	s.name = "SunShadow"
	s.sun = light
	# After the camera has moved this frame (CameraRig, 100).
	s.process_priority = 101
	light.add_child(s)
	s._four_slices()


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or not sun.shadow_enabled:
		return
	var size := get_viewport().get_visible_rect().size
	var end := visible_end(cam, size)
	# Shrinks only by more than a step, so a shaking camera can't flip it back and forth.
	if end <= _end and end >= _end - STEP:
		return
	_end = end
	if end >= REACH:
		_four_slices()
		return
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = end
	# The end is out of sight, so nothing needs to fade out before it.
	sun.directional_shadow_fade_start = 1.0
	sun.shadow_blur = clampf(SHARPER * OLD_RADIUS / slice_radius(cam, size, end), 1.0, SHARPER)


func _four_slices() -> void:
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = REACH
	sun.directional_shadow_fade_start = 0.8
	sun.shadow_blur = 1.0


## How deep into the view the farthest ground on screen lies, rounded up to
## STEP, or REACH when that is too far for one slice.
static func visible_end(cam: Camera3D, size: Vector2) -> float:
	if cam.projection != Camera3D.PROJECTION_PERSPECTIVE:
		return REACH
	var half := _half_view(cam, size)
	var b := cam.global_basis.orthonormalized()
	var end := 0.0
	for corner in [Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, -1)]:
		# Falls this many meters for each meter of depth.
		var drop: float = -(-b.z + b.x * half.x * corner.x + b.y * half.y * corner.y).y
		if drop <= 0.01:
			return REACH
		end = maxf(end, (cam.global_position.y + BELOW) / drop)
	return minf(REACH, ceilf(end / STEP) * STEP)


## Half the view's width and height at a depth of one meter.
static func _half_view(cam: Camera3D, size: Vector2) -> Vector2:
	var t := tan(deg_to_rad(cam.fov) * 0.5)
	var aspect := size.x / maxf(size.y, 1.0)
	return Vector2(t * aspect, t) if cam.keep_aspect == Camera3D.KEEP_HEIGHT else Vector2(t, t / aspect)


## Radius of the ball Godot fits round a slice from the camera to `end`.
static func slice_radius(cam: Camera3D, size: Vector2, end: float) -> float:
	return Vector2(_half_view(cam, size).length() * end, end * 0.5).length()
