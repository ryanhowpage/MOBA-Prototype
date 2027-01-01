extends Node
## Renders every Voyager's portrait art from its in-game model (the sculpted
## mesh when it has one) in a lit studio: a warm key light with soft shadows,
## two rim lights in the Voyager's own color, and a backdrop glowing in that
## color behind it (backdrop.gdshader), dressed in the menus' close-up
## materials (visuals/voyager_finish.gd). Three sets, all named after the data
## file (data/flashpoint.tres gives flashpoint.png):
##   art/portraits/<id>.png            128 px headshot: bot dropdowns, HUD
##                                     ally portraits, off-screen arrows,
##                                     scoreboards
##   art/portraits_broadcast/<id>.png  256 px headshot: Voyager select cards
##                                     and seats, stream draft overlay
##   art/splash/<id>.jpg               1024 x 576 hero shot from the knees up:
##                                     loading screen cards
## Needs a display, not --headless, e.g. under xvfb:
##   xvfb-run -s "-screen 0 1280x720x24" godot --path . res://tools/champion_portraits/portraits.tscn
## draws the 128 px set; add `-- broadcast` for the 256 px set, `-- splash`
## for splash art (any mix, e.g. `-- broadcast splash`), or `-- all`. Then run
## `godot --headless --path . --import` so Godot picks up new files.
## `-- only=epoch,lagrange` (or PORTRAITS_ONLY=epoch,lagrange) redraws just
## those; `-- out=/tmp/dir` writes somewhere else (for trying a look).
## `-- skins splash` draws the splash art of every skin in
## data/voyager_skins.json (art/splash/skins/<skin id>.jpg); `only=` takes skin
## ids then. The other two sets of skins need `out=`.
## `form=3` draws a Flagship skin as it looks in that form.
## After new splash art, draw its motion maps too: motion.gd next to this file.
## Re-run after adding a Voyager or changing a model. Every Voyager needs all
## three; tests/portraits_smoke.gd fails when one is missing.

const OUT_DIR := "res://art/portraits/"
const SIZE := 128
const BROADCAST_DIR := "res://art/portraits_broadcast/"
const BROADCAST_SIZE := 256
const SPLASH_DIR := "res://art/splash/"
const SPLASH_SIZE := Vector2i(1024, 576)
## Rendered this many times larger, then scaled down (cleaner edges than MSAA alone).
const SUPERSAMPLE := 2
## Neutral team color for the glowing team strips, so a portrait reads the
## same on any team's row.
const RIM := Color(0.62, 0.66, 0.78)
## How far the model turns from facing the camera (degrees).
const YAW := 24.0
## Voyagers whose weapon would cover them at YAW.
const YAWS := {"equinox": 0.0, "photon": 0.0, "sable": 0.0}
const SPLASH_YAW := 16.0
## Voyagers and skins whose weapon would cover them at SPLASH_YAW.
const SPLASH_YAWS := {"maser": 40.0, "photon": -30.0, "sable": -30.0, "shear": -12.0, "corvid_raven_court": 30.0, "equinox_day_and_night": 0.0}
## Skins whose idle animation covers the face or puts the best part away: they
## stand as they were sculpted.
const RESTS := [
	"albedo_mirror_queen", "bivouac_last_campfire", "cadence_siren_song", "coil_heavyweight",
	"drogue_owl_strike", "equinox_twin_blades", "goobler_pickle_king", "gyre_whirling_dancer",
	"hawser_world_anchor", "hush_silent_film", "ion_plasma_peacock", "meridian_star_atlas",
	"parsec_moon_rabbit", "payload_orbital_strike", "redshift_neon_ronin", "rivet_hammer_of_stars",
	"shear_samurai", "spall_mother_lode", "tachyon_before_the_bell", "torque_center_of_the_world",
	"umbra_total_eclipse", "wane_lunar_moth",
	"flyby_ugly_duckling", "gemini_comedy_and_tragedy", "stoker_salamander",
]
## How much of the key and rim light a skin gets, when it is so white that the
## full studio burns it out, or so dark and glossy that it turns silver.
const SKIN_LIGHT := {"corvid_raven_court": 0.3, "shear_barber": 0.62, "shear_cold_cut": 0.75, "rover_red_planet": 0.8, "roche_koi_pond": 0.8}

var _vp: SubViewport
var _cam: Camera3D
var _backdrop: MeshInstance3D
var _back_mat: ShaderMaterial
var _rims: Array[DirectionalLight3D] = []
var _key: DirectionalLight3D
var _out_override := ""
var _yaw_override := NAN
var _form := 1


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var sets: Array = []
	for which in ["portrait", "broadcast", "splash"]:
		if args.has(which) or args.has("all"):
			sets.append(which)
	if sets.is_empty():
		sets = ["portrait"]
	var only := OS.get_environment("PORTRAITS_ONLY").split(",", false)
	for arg in args:
		if arg.begins_with("only="):
			only = arg.substr(5).split(",", false)
		elif arg.begins_with("out="):
			_out_override = arg.substr(4)
		elif arg.begins_with("yaw="):
			_yaw_override = float(arg.substr(4))
		elif arg.begins_with("form="):
			_form = arg.substr(5).to_int()
	_build_studio()
	if args.has("skins"):
		for which in sets:
			if which != "splash" and _out_override == "":
				push_error("Skins have no %s set in the game; add out=" % which)
				continue
			for skin in VoyagerSkins.catalog():
				if only.is_empty() or only.has(skin):
					await _shoot(load("res://data/%s.tres" % VoyagerSkins.catalog()[skin]["voyager"]), which, skin)
		get_tree().quit()
		return
	var voyagers: Array = []
	for d in ChampionSelect.find_champions():
		if only.is_empty() or only.has(d.resource_path.get_file().get_basename()):
			voyagers.append(d)
	for which in sets:
		var count := 0
		for d in voyagers:
			if await _shoot(d, which):
				count += 1
		print("%d %s image(s)" % [count, which])
	get_tree().quit()


func _build_studio() -> void:
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = DarkRelay.HULL.darkened(0.5)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.52, 0.75)
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.ssao_enabled = true
	env.ssao_radius = 0.35
	env.ssao_intensity = 1.6
	env.glow_enabled = true
	env.glow_intensity = 0.65
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.08
	VoyagerFinish.reflect(env)
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)
	# Key: warm, high on the camera's left, casting soft shadows.
	_key = DirectionalLight3D.new()
	_key.rotation_degrees = Vector3(-38, -38, 0)
	_key.light_color = Color(1.0, 0.95, 0.88)
	_key.light_energy = 1.35
	_key.shadow_enabled = true
	_key.shadow_blur = 1.5
	_key.directional_shadow_max_distance = 12.0
	_vp.add_child(_key)
	# Fill: cool and low from the right, so the shadow side keeps its paint.
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-8, 40, 0)
	fill.light_color = Color(0.6, 0.66, 0.95)
	fill.light_energy = 0.4
	_vp.add_child(fill)
	# Two rims from behind, left and right, recolored to the Voyager's tint.
	for yaw in [150.0, -150.0]:
		var rim := DirectionalLight3D.new()
		rim.rotation_degrees = Vector3(-18, yaw, 0)
		rim.light_energy = 1.9
		_vp.add_child(rim)
		_rims.append(rim)
	_cam = Camera3D.new()
	_cam.fov = 30.0
	_cam.far = 60.0
	_vp.add_child(_cam)
	_cam.current = true
	_back_mat = ShaderMaterial.new()
	_back_mat.shader = load("res://tools/champion_portraits/backdrop.gdshader")
	_backdrop = MeshInstance3D.new()
	_backdrop.mesh = QuadMesh.new()
	_backdrop.material_override = _back_mat
	_backdrop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cam.add_child(_backdrop)


## Renders one image of Voyager `d`, in skin `skin` if given, for set `which`.
## Returns false when it has no model.
func _shoot(d: ChampionData, which: String, skin := "") -> bool:
	var id := d.resource_path.get_file().get_basename()
	var splash := which == "splash"
	var out_size := SPLASH_SIZE if splash else Vector2i.ONE * (BROADCAST_SIZE if which == "broadcast" else SIZE)
	_vp.size = out_size * SUPERSAMPLE * (1 if splash else 2)
	var m: ChampionModel = ChampionModel.create(d, RIM, skin)
	if m == null:
		print("skip ", d.display_name, " (no model)")
		return false
	VoyagerFinish.close_up(m)
	_vp.add_child(m)
	if _form > 1:
		m.set_form(_form)
	m.rotation_degrees.y = float(SPLASH_YAWS.get(skin, SPLASH_YAWS.get(id, SPLASH_YAW))) if splash else float(YAWS.get(id, YAW))
	if not is_nan(_yaw_override):
		m.rotation_degrees.y = _yaw_override
	_settle(m, 0 if RESTS.has(skin) else 30)
	var aspect := float(out_size.x) / float(out_size.y)
	_cam.keep_aspect = Camera3D.KEEP_HEIGHT
	if splash:
		_frame_splash(m, aspect)
	else:
		_frame(m)
	_light(d, id, aspect, splash)
	_light_skin(skin)
	for f in 2:
		await RenderingServer.frame_post_draw
	var img := _vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.resize(out_size.x, out_size.y, Image.INTERPOLATE_LANCZOS)
	var dir := _out_override if _out_override != "" else ProjectSettings.globalize_path(
			SPLASH_DIR if splash else (BROADCAST_DIR if which == "broadcast" else OUT_DIR))
	if _out_override != "":
		dir = dir.path_join(which)
	elif skin != "":
		dir = dir.path_join("skins")
	DirAccess.make_dir_recursive_absolute(dir)
	if skin != "":
		id = skin
	if splash:
		var path := dir.path_join(id + ".jpg")
		img.save_jpg(path, 0.9)
		# Left to Godot, a new picture is imported lossless, about 6 times bigger.
		# The import step fills in the rest of this file.
		if _out_override == "" and not FileAccess.file_exists(path + ".import"):
			FileAccess.open(path + ".import", FileAccess.WRITE).store_string(
					"[params]\n\ncompress/mode=1\ncompress/lossy_quality=0.85\n")
	else:
		_border(img, d.color_tint.darkened(0.2), maxi(1, out_size.x / 64))
		var path := dir.path_join(id + ".png")
		img.save_png(path)
		# The small set is also drawn at icon size, which needs mipmaps.
		if which == "portrait" and _out_override == "" and not FileAccess.file_exists(path + ".import"):
			FileAccess.open(path + ".import", FileAccess.WRITE).store_string("[params]\n\nmipmaps/generate=true\n")
	print("saved ", which, " ", id)
	m.queue_free()
	await get_tree().process_frame
	return true


## Runs the model's clock so it breathes into its idle stance. 0 frames keep
## the sculpted one (RESTS).
func _settle(m: ChampionModel, frames: int) -> void:
	if frames == 0:
		m.update_state(0.0, 0.0, 1.0, false, false)
	for f in frames:
		m.update_state(1.0 / 60.0, 0.0, 1.0, false, false)


## Lights and backdrop in `d`'s colors.
func _light(d: ChampionData, id: String, aspect: float, splash: bool) -> void:
	var tint := d.color_tint
	var rim_col := tint.lerp(Color.WHITE, 0.25)
	for r in _rims:
		r.light_color = rim_col
	_back_mat.set_shader_parameter("tint", tint)
	_back_mat.set_shader_parameter("accent", ArtDirection.accent(id))
	_back_mat.set_shader_parameter("base", DarkRelay.HULL.darkened(0.55))
	_back_mat.set_shader_parameter("aspect", aspect)
	_back_mat.set_shader_parameter("seed", float(id.hash() % 997) * 0.37)
	_back_mat.set_shader_parameter("center", Vector2(0.5, 0.34) if splash else Vector2(0.42, 0.32))
	# Pale Voyagers get a dimmer glow so a white body still stands off its backdrop.
	var pale := (1.0 - smoothstep(0.12, 0.35, tint.s)) * smoothstep(0.6, 0.9, tint.v)
	_back_mat.set_shader_parameter("glow", (1.0 if splash else 0.85) * lerpf(1.0, 0.5, pale))
	# The backdrop fills the frame from well behind the model.
	var dist := 30.0
	var h := 2.0 * dist * tan(deg_to_rad(_cam.fov * 0.5))
	(_backdrop.mesh as QuadMesh).size = Vector2(h * aspect * 1.02, h * 1.02)
	_backdrop.position = Vector3(0, 0, -dist)
	_backdrop.rotation = Vector3.ZERO


## A higher tier skin stands in front of its design's own color.
func _light_skin(skin: String) -> void:
	var share := float(SKIN_LIGHT.get(skin, 1.0))
	_key.light_energy = 1.35 * share
	for r in _rims:
		r.light_energy = 1.9 * share
	for end in ["", "_%d" % _form]:
		var path := "res://tools/voyager_meshes/skins/designs/%s%s.json" % [skin, end]
		if skin != "" and FileAccess.file_exists(path):
			var design: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
			if not design.has("bg"):
				continue
			var bg := Color(str(design["bg"]))
			for r in _rims:
				r.light_color = bg.lerp(Color.WHITE, 0.35)
			_back_mat.set_shader_parameter("tint", bg)
			_back_mat.set_shader_parameter("accent", bg.lightened(0.25))
			_back_mat.set_shader_parameter("glow", 0.8)


## Splash framing: the Voyager from about the knees up, centered, with head
## room for the glow. Wide, low bodies (portrait_span) are framed whole.
func _frame_splash(m: ChampionModel, aspect: float) -> void:
	var box := _bounds(m, m.transform)
	var top := box.end.y
	var floor_y := maxf(box.position.y, 0.0)
	var wide := m.get("portrait_span") != null
	# Frame from the head, with room above it for raised weapons, tanks and
	# gear up to about a quarter of the body's height; anything taller (a
	# long spear) runs out of the top instead of shrinking the Voyager.
	if m.head != null and not wide:
		var head_box := _bounds(m.head, m.head.global_transform)
		if head_box.size.y > 0.05:
			var head_top := head_box.end.y
			top = minf(top, head_top + head_box.size.y * 0.25 + (head_top - floor_y) * 0.3)
	var height := maxf(top - floor_y, 0.6)
	var low := floor_y + height * 0.32
	if wide:
		low = floor_y - height * 0.05
	var high := top + height * 0.1
	var span := high - low
	# Wide shells stay in frame side to side.
	if wide:
		span = maxf(span, box.size.x * 1.1 / aspect)
	var cx := box.get_center()
	var focus := Vector3(cx.x, (high + low) * 0.5, cx.z)
	if span > high - low:
		focus.y = high - span * 0.5
	var dist := span * 0.5 / tan(deg_to_rad(_cam.fov * 0.5))
	# A touch below eye level, looking slightly up: a hero angle.
	# (A long tail behind doesn't push the camera away.)
	var deep := maxf(box.size.z, 0.5) if wide else clampf(box.size.z, 0.5, span * 0.8)
	_cam.position = focus + Vector3(0, -dist * 0.04, dist + deep * 0.5)
	_cam.look_at(focus)
	_key.directional_shadow_max_distance = dist + 6.0


## Headshot framing: the camera on the model's head and shoulders. Models
## with a head pivot frame about three head-heights around it; models
## without one (orbs, walkers) frame the top half of the body.
func _frame(m: ChampionModel) -> void:
	var box := _bounds(m, m.transform)
	var top := box.end.y
	var height := maxf(top - maxf(box.position.y, 0.0), 1.0)
	var focus: Vector3
	var span: float
	var head_box := AABB()
	if m.head != null:
		head_box = _bounds(m.head, m.head.global_transform)
	# Wide, low bodies (Geyser's crawler) set portrait_span to frame the whole
	# shell from a little above instead of a head-and-shoulders crop.
	var wide = m.get("portrait_span")
	if wide != null:
		span = float(wide)
		focus = Vector3(box.get_center().x, top - span * 0.4, box.get_center().z)
		var d := span * 0.5 / tan(deg_to_rad(_cam.fov * 0.5)) + span * 0.35
		_cam.position = focus + Vector3(0, d * 0.45, d)
		_cam.look_at(focus)
		_key.directional_shadow_max_distance = d + 4.0
		return
	if head_box.size.y > 0.05:
		var hs := maxf(head_box.size.y, maxf(head_box.size.x, head_box.size.z))
		# About three head-heights: head in the upper third, shoulders below.
		span = clampf(hs * 3.2, 0.75, 1.15)
		var hc := head_box.get_center()
		focus = Vector3(hc.x, hc.y - span * 0.1, hc.z)
	else:
		span = clampf(height * 0.6, 0.9, 1.5)
		focus = Vector3(box.get_center().x, top - span * 0.46, box.get_center().z)
	# Distance from the face, not from the far side of a long weapon or shield.
	var dist := span * 0.5 / tan(deg_to_rad(_cam.fov * 0.5)) + span * 0.35
	_cam.position = focus + Vector3(0, dist * 0.06, dist)
	_cam.look_at(focus)
	_key.directional_shadow_max_distance = dist + 4.0


## A thin frame in the Voyager's color.
func _border(img: Image, col: Color, w: int) -> void:
	var n := img.get_width()
	img.fill_rect(Rect2i(0, 0, n, w), col)
	img.fill_rect(Rect2i(0, n - w, n, w), col)
	img.fill_rect(Rect2i(0, 0, w, n), col)
	img.fill_rect(Rect2i(n - w, 0, w, n), col)


func _bounds(node: Node, xf: Transform3D) -> AABB:
	var out := AABB()
	var first := true
	for c in node.get_children():
		if not (c is Node3D) or not (c as Node3D).visible:
			continue
		var cxf: Transform3D = xf * (c as Node3D).transform
		var b := _bounds(c, cxf)
		if c is MeshInstance3D and (c as MeshInstance3D).mesh != null:
			var mb: AABB = cxf * (c as MeshInstance3D).mesh.get_aabb()
			b = mb if b.size == Vector3.ZERO else b.merge(mb)
		if b.size == Vector3.ZERO:
			continue
		out = b if first else out.merge(b)
		first = false
	return out
