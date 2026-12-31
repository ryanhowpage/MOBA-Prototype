class_name PostFx
extends RefCounted
## Match post-processing: a color grade per map, ambient occlusion at the
## quality the player picks, and a clean ink outline pass with a soft
## vignette (visuals/shaders/post_outline.gdshader).
##
## Settings (F10) > Video > Post-Processing (Display.post_quality) picks how
## much runs:
##   Off  - no ambient occlusion, no outline pass (cheapest; the grade stays).
##   Low  - fast half-size ambient occlusion and the outline pass.
##   High - the full ambient occlusion and the outline pass.
## The grade is a small 3D color lookup table applied in the tone-mapping
## step the match already runs, so it costs nothing and is on at every level.
##
## Pure presentation: nothing here touches the simulation, and a headless
## server never builds any of it (core/main.gd checks Game.presentation).

## Grade per map (MatchSetup.MAP_*; "" is the practice range and anything
## else). Values work on the final sRGB picture:
##   lift  - added to the shadows (fades out toward white): the shadow tint
##   gain  - multiplies the highlights: the highlight tint
##   sat   - saturation multiplier
## Relay Prime: warm lane light over cool steel shadows. The Spire: a cold,
## crisp climb, violet in the shadows. The Delta: sooty brown shadows, firelit
## highlights. Kept small so team colors stay true. PUNCH and VIBRANCE below
## come on top on every map.
const GRADES := {
	"prime": {"lift": Vector3(-0.006, 0.002, 0.016), "gain": Vector3(1.035, 1.01, 0.965), "sat": 1.03},
	"spire": {"lift": Vector3(0.008, -0.004, 0.024), "gain": Vector3(0.975, 1.0, 1.04), "sat": 0.97},
	"delta": {"lift": Vector3(0.01, 0.003, -0.006), "gain": Vector3(1.03, 1.005, 0.96), "sat": 1.0},
	"": {"lift": Vector3(0.0, 0.0, 0.008), "gain": Vector3(1.01, 1.0, 0.99), "sat": 1.0},
}
## Contrast on every map: tones above PIVOT get lighter, tones below it a little
## darker, black and white stay. Voyagers are darker than the lanes, so they
## stand out more, and so do bright effects.
const PUNCH := 0.2
const PIVOT := 0.4
## Extra color for the grayer tones; strong colors (teams, effects) stay.
const VIBRANCE := 0.2
## Lookup table size per side.
const LUT_SIZE := 32
## Ambient occlusion per Post-Processing level: [quality, half size, blur passes].
const AO_LEVELS := {
	1: [RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, true, 1],
	2: [RenderingServer.ENV_SSAO_QUALITY_MEDIUM, true, 2],
}
const SHADER := preload("res://visuals/shaders/post_outline.gdshader")

static var _luts := {}
## Map id -> [worker task, its layers once done], for tables started ahead.
static var _ahead := {}


## The grade settings for map `id`.
static func grade(id: String) -> Dictionary:
	return GRADES.get(id, GRADES[""])


## One sRGB color through map `id`'s grade (what the lookup table stores).
static func graded(c: Color, id: String) -> Color:
	var g := grade(id)
	var v := Vector3(c.r, c.g, c.b)
	var lift: Vector3 = g["lift"]
	var gain: Vector3 = g["gain"]
	# Lift fades out toward white, gain fades out toward black.
	v = v + lift * (Vector3.ONE - v)
	v = v * (Vector3.ONE + (gain - Vector3.ONE) * v)
	v += 4.0 * PUNCH * (v - Vector3.ONE * PIVOT) * v * (Vector3.ONE - v)
	var luma := v.dot(Vector3(0.2126, 0.7152, 0.0722))
	v = Vector3(luma, luma, luma).lerp(v, float(g["sat"]))
	luma = v.dot(Vector3(0.2126, 0.7152, 0.0722))
	var gray := 1.0 - clampf(2.0 * (v[v.max_axis_index()] - v[v.min_axis_index()]), 0.0, 1.0)
	v = Vector3(luma, luma, luma).lerp(v, 1.0 + VIBRANCE * gray)
	return Color(clampf(v.x, 0.0, 1.0), clampf(v.y, 0.0, 1.0), clampf(v.z, 0.0, 1.0))


## Map `id`'s grade as a 3D lookup texture, built once and shared. Each texel
## stores the grade of its own center, so linear sampling returns the exact
## grade (no half-texel drift in the shadows or highlights).
static func lut(id: String) -> ImageTexture3D:
	var key: String = id if GRADES.has(id) else ""
	if _luts.has(key):
		return _luts[key]
	var n := LUT_SIZE
	var layers: Array[Image] = []
	if _ahead.has(key):
		var job: Array = _ahead[key]
		WorkerThreadPool.wait_for_task_completion(job[0])
		layers.assign(job[1])
		_ahead.erase(key)
	else:
		layers = _lut_layers(key)
	var tex := ImageTexture3D.new()
	tex.create(Image.FORMAT_RGB8, n, n, n, false, layers)
	_luts[key] = tex
	return tex


## Starts working out map `id`'s table on a worker thread (MatchPrefetch), so
## it is ready when the map asks for it.
static func prepare(id: String) -> void:
	var key: String = id if GRADES.has(id) else ""
	if _luts.has(key) or _ahead.has(key):
		return
	var job := [-1, []]
	job[0] = WorkerThreadPool.add_task(func() -> void: job[1] = _lut_layers(key), false, "Map grade")
	_ahead[key] = job


## The table's slices along blue.
static func _lut_layers(key: String) -> Array[Image]:
	var n := LUT_SIZE
	var layers: Array[Image] = []
	for zi in n:
		var data := PackedByteArray()
		data.resize(n * n * 3)
		var b := (zi + 0.5) / n
		var i := 0
		for yi in n:
			var g := (yi + 0.5) / n
			for xi in n:
				var c := graded(Color((xi + 0.5) / n, g, b), key)
				data[i] = int(round(c.r * 255.0))
				data[i + 1] = int(round(c.g * 255.0))
				data[i + 2] = int(round(c.b * 255.0))
				i += 3
		layers.append(Image.create_from_data(n, n, false, Image.FORMAT_RGB8, data))
	return layers


## Puts map `id`'s grade on the match environment.
static func apply_grade(env: Environment, id: String) -> void:
	env.adjustment_enabled = true
	env.adjustment_color_correction = lut(id)


## Ambient occlusion for Post-Processing `level` (Display.POST_*): off at 0,
## and the engine-wide quality for the levels that run it.
static func apply_ambient_occlusion(env: Environment, level: int) -> void:
	env.ssao_enabled = level > 0
	if AO_LEVELS.has(level):
		var q: Array = AO_LEVELS[level]
		RenderingServer.environment_set_ssao_quality(q[0], q[1], 0.5, q[2], 50.0, 300.0)


## The full-screen outline and vignette pass, added under `parent`. Shown at
## Low and High, hidden at Off (see sync()).
static func outline_pass(parent: Node) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.render_priority = Material.RENDER_PRIORITY_MIN
	mat.set_shader_parameter("ink", ArtDirection.INK)
	var mi := MeshInstance3D.new()
	mi.name = "PostOutline"
	mi.mesh = quad
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	# The quad is placed in the vertex shader; never cull it.
	mi.custom_aabb = AABB(Vector3(-1e5, -1e5, -1e5), Vector3(2e5, 2e5, 2e5))
	parent.add_child(mi)
	return mi


## Applies Post-Processing `level` to a match: ambient occlusion on `env` and
## the outline pass `outline` (either may be null).
static func sync(env: Environment, outline: MeshInstance3D, level: int) -> void:
	if env != null:
		apply_ambient_occlusion(env, level)
	if outline != null:
		outline.visible = level > 0
