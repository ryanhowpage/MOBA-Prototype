extends Node
## The sun's shadow map covers all the ground the camera shows, at every zoom
## and window shape, in one slice (visuals/sun_shadow.gd).
var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + message)
	if not ok:
		failures += 1


func _run() -> void:
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	SunShadow.fit(sun)
	add_child(sun)
	var cam := CameraRig.new()
	add_child(cam)
	cam.set_process(false)
	var fit: SunShadow = sun.get_node("SunShadow")
	for size in [Vector2(1920, 1080), Vector2(3440, 1440), Vector2(1280, 960)]:
		var short := []
		for zoom in [0.35, 0.6, 1.0, 1.24, 1.5, 2.0]:
			cam.zoom = zoom
			cam._apply()
			var end := SunShadow.visible_end(cam, size)
			if _deepest(cam, size) > end:
				short.append(zoom)
		_check(short.is_empty(), "%s: no ground on screen is past the shadows' end %s" % [size, short])
	for zoom in [0.6, 1.0, 1.5]:
		cam.zoom = zoom
		cam._apply()
		fit._process(0.0)
		_check(sun.directional_shadow_mode == DirectionalLight3D.SHADOW_ORTHOGONAL and sun.directional_shadow_max_distance < SunShadow.REACH,
			"zoom %.1f draws the shadows once, to %.1f m" % [zoom, sun.directional_shadow_max_distance])
		_check(sun.shadow_blur >= 1.0 and sun.shadow_blur <= SunShadow.SHARPER, "with edges as soft as before (%.2f)" % sun.shadow_blur)
	cam.rotation_degrees.x = -10.0
	fit._process(0.0)
	_check(sun.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS and sun.directional_shadow_max_distance == SunShadow.REACH,
		"a camera that sees the horizon gets the four slices")
	cam.rotation_degrees.x = -57.0
	sun.set_shadow(false)
	fit._process(0.0)
	_check(sun.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, "nothing changes while shadows are off")
	sun.set_shadow(true)
	fit._process(0.0)
	_check(sun.directional_shadow_mode == DirectionalLight3D.SHADOW_ORTHOGONAL, "switching shadows on fits them again")
	print("SMOKE %s" % ("OK" if failures == 0 else "FAILED"))
	get_tree().quit(1 if failures else 0)


## The greatest depth of the deck (y = 0) seen through the view's edge.
func _deepest(cam: Camera3D, size: Vector2) -> float:
	var t := tan(deg_to_rad(cam.fov) * 0.5)
	var deepest := 0.0
	for i in 21:
		for y in [-1.0, 1.0]:
			var ray := cam.global_basis * Vector3((i / 10.0 - 1.0) * t * size.x / size.y, y * t, -1.0)
			deepest = maxf(deepest, -cam.global_position.y / ray.y)
	return deepest
