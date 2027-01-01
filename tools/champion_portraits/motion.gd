extends "res://tools/champion_portraits/portraits.gd"
## Draws the motion map of every splash picture (art/splash/motion/<Voyager or
## skin id>.jpg): a small gray picture that tells ui/splash_motion.gd which
## parts of the still move, and how. It is read off the same 3D model, in the
## same pose and frame as the still (portraits.gd), so nothing is marked by hand:
## the swing of every joint comes from the Voyager's own idle animation.
##
##   xvfb-run -s "-screen 0 1280x720x24" godot --path . res://tools/champion_portraits/motion.tscn
## draws the Voyagers, `-- skins` every skin, `only=` and `out=` work as in
## portraits.gd, and so does `form=3`: a Flagship skin's map has to show the same
## form as its still. `part=2/4` draws the second quarter, to split the work.
## Then run `godot --headless --path . --import`.
## Lily of the Valley keeps her older still, which stands like Knell's own, so
## her map is a copy of Knell's: her idle now hides the face behind the staff.
## Redraw a map whenever its splash picture is redrawn. It prints "MISMATCH"
## when the map's outline doesn't sit on the still.
##
## The map is 3 x 3 panels of 192 x 108, each one number per pixel:
##   cosine x | cosine y | sine x      the idle swing (gray = none)
##   sine y   | soft     | glow        cape, tail and hair; lights
##   body     | near     | fire        the Voyager; how near; fire and gas

const DIR := "res://art/splash/motion/"
const PANEL := Vector2i(192, 108)
## Drawn twice as large, then averaged.
const FINER := 2
## The biggest swing a map can hold, as a share of the picture's width.
const MOST := 0.011
## An idle is made this strong, so a Voyager that barely breathes still does.
const LEAST := 0.0045
const MOST_BOOST := 3.0
## How far (map pixels) the border between two parts is softened.
const BLUR := 4
## Samples of the idle over one breath.
const SAMPLES := 16
## Variables of the model scripts that hold something soft.
const SOFT := "cape|cloak|robe|skirt|hair|scarf|ribbon|banner|flag|tentacle|antenna|coat|tassel|plume|mane|braid|veil|sash|tendril|strand|feather|frond|tail|hose|cable"

var _still_env: Environment
var _plain_env := Environment.new()
var _world: WorldEnvironment
var _soft := RegEx.create_from_string("(?i)(^|_)(%s)s?(_|$)" % SOFT)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var only := PackedStringArray()
	var part := [1, 1]
	for arg in args:
		if arg.begins_with("only="):
			only = arg.substr(5).split(",", false)
		elif arg.begins_with("out="):
			_out_override = arg.substr(4)
		elif arg.begins_with("form="):
			_form = arg.substr(5).to_int()
		elif arg.begins_with("part="):
			part = Array(arg.substr(5).split("/")).map(func(s: String) -> int: return int(s))
	_build_studio()
	_world = _vp.find_children("*", "WorldEnvironment", false, false)[0]
	_still_env = _world.environment
	_plain_env.background_mode = Environment.BG_COLOR
	_plain_env.background_color = Color.BLACK
	# Numbers, not colors: no tone curve, and room below 0 and above 1.
	_vp.use_hdr_2d = true
	_vp.msaa_3d = Viewport.MSAA_DISABLED
	_vp.size = PANEL * FINER
	var jobs := []
	if args.has("skins"):
		for skin: String in VoyagerSkins.catalog():
			jobs.append([load("res://data/%s.tres" % VoyagerSkins.catalog()[skin]["voyager"]), skin])
	else:
		for d: ChampionData in ChampionSelect.find_champions():
			jobs.append([d, ""])
	var count := 0
	for i in jobs.size():
		var d: ChampionData = jobs[i][0]
		var id: String = jobs[i][1] if jobs[i][1] != "" else d.resource_path.get_file().get_basename()
		if i % int(part[1]) == int(part[0]) - 1 and (only.is_empty() or only.has(id)):
			if await _map(d, id, jobs[i][1]):
				count += 1
	print("%d motion map(s)" % count)
	get_tree().quit()


func _map(d: ChampionData, id: String, skin: String) -> bool:
	var m := ChampionModel.create(d, RIM, skin)
	if m == null:
		print("skip ", id, " (no model)")
		return false
	_vp.add_child(m)
	if _form > 1:
		m.set_form(_form)
	var voyager := d.resource_path.get_file().get_basename()
	m.rotation_degrees.y = float(SPLASH_YAWS.get(skin, SPLASH_YAWS.get(voyager, SPLASH_YAW)))
	_settle(m, 0 if RESTS.has(skin) else 30)
	_cam.keep_aspect = Camera3D.KEEP_HEIGHT
	_frame_splash(m, float(SPLASH_SIZE.x) / SPLASH_SIZE.y)
	_light(d, voyager, float(SPLASH_SIZE.x) / SPLASH_SIZE.y, true)
	_light_skin(skin)
	# The fire's own share of the picture: with it, less the one without.
	_world.environment = _still_env
	var bright := await _grab()
	var fire: PackedFloat32Array = []
	fire.resize(PANEL.x * PANEL.y)
	if m.fx != null:
		m.fx.visible = false
		var dark := await _grab()
		for i in fire.size():
			fire[i] = clampf((bright[i].get_luminance() - dark[i].get_luminance()) * 2.5, 0.0, 1.0)
	# What is drawn, and where every bone of it is now.
	var parts := _drawn_parts(m)
	var rest := parts.map(_places)
	var cosine := rest.map(func(r: Array) -> Array: return r.map(func(_t) -> Projection: return _none()))
	var sine := rest.map(func(r: Array) -> Array: return r.map(func(_t) -> Projection: return _none()))
	var period := TAU / (m.motion.breath_rate if m.motion != null else 2.2)
	for k in SAMPLES:
		var turn := TAU * k / SAMPLES
		for p in parts.size():
			var now := _places(parts[p])
			for b in now.size():
				var moved := Projection((now[b] as Transform3D) * (rest[p][b] as Transform3D).affine_inverse())
				cosine[p][b] = _add(cosine[p][b], moved, cos(turn) * 2.0 / SAMPLES)
				sine[p][b] = _add(sine[p][b], moved, sin(turn) * 2.0 / SAMPLES)
		for f in 8:
			m.update_state(period / SAMPLES / 8.0, 0.0, 1.0, false, false)
	# Back to the pose of the still, as far as the drawn mesh goes: a second
	# model, since an idle can't be wound back.
	m.free()
	m = ChampionModel.create(d, RIM, skin)
	_vp.add_child(m)
	if _form > 1:
		m.set_form(_form)
	m.rotation_degrees.y = float(SPLASH_YAWS.get(skin, SPLASH_YAWS.get(voyager, SPLASH_YAW)))
	_settle(m, 0 if RESTS.has(skin) else 30)
	if m.fx != null:
		m.fx.visible = false
	parts = _drawn_parts(m)
	if parts.size() != rest.size():
		print("MISMATCH ", id, ": its parts change as it idles")
		return false
	var mats := _dress(m, parts, rest, cosine, sine)
	_backdrop.visible = false
	_world.environment = _plain_env
	var passes := []
	for n in 3:
		for mat: ShaderMaterial in mats:
			mat.set_shader_parameter("pass_id", n)
		passes.append(await _grab())
	_backdrop.visible = true
	m.queue_free()
	var off := _off_still(bright, skin, id)
	_save(id, passes, fire)
	print("%s %s off=%.3f" % ["MISMATCH" if off > 0.06 else "saved", id, off])
	return true


static func _none() -> Projection:
	return Projection(Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO)


static func _add(to: Projection, what: Projection, k: float) -> Projection:
	return Projection(to.x + what.x * k, to.y + what.y * k, to.z + what.z * k, to.w + what.w * k)


## Projections as the shader takes an array of them.
static func _floats(list: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for p: Projection in list:
		for col: Vector4 in [p.x, p.y, p.z, p.w]:
			out.append_array([col.x, col.y, col.z, col.w])
	return out


## The next picture, averaged down to one panel.
func _grab() -> Array[Color]:
	for f in 2:
		await RenderingServer.frame_post_draw
	var img := _vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBAF)
	# Reading halfway between two pixels averages them.
	img.resize(PANEL.x, PANEL.y, Image.INTERPOLATE_BILINEAR)
	var out: Array[Color] = []
	out.assign(Array(img.get_data().to_color_array()))
	return out


func _drawn_parts(m: ChampionModel) -> Array:
	return m.find_children("*", "MeshInstance3D", true, false).filter(func(mi: MeshInstance3D) -> bool:
		return mi.mesh != null and mi.layers != 0 and mi.is_visible_in_tree())


## Where a part's bones are (or the part itself), in the world.
func _places(mi: MeshInstance3D) -> Array:
	var bones := mi.get_node_or_null(mi.skeleton) as Skeleton3D
	if mi.skin == null or bones == null:
		return [mi.global_transform]
	var out := []
	for i in mi.skin.get_bind_count():
		out.append(bones.global_transform * bones.get_bone_global_pose(i) * mi.skin.get_bind_pose(i))
	return out


## Puts motion.gdshader on every surface, knowing how its bones swing.
func _dress(m: ChampionModel, parts: Array, rest: Array, cosine: Array, sine: Array) -> Array:
	var soft_nodes := {}
	for p in m.get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE and _soft.search(p["name"]) != null:
			var v = m.get(p["name"])
			for n in (v if v is Array else [v]):
				if n is Node3D:
					soft_nodes[n] = true
	var box := _bounds(m, m.transform)
	var mid := -(_cam.global_transform.affine_inverse() * box.get_center()).z
	var deep := clampf(box.size.length() * 0.5, 0.3, 1.5)
	var mats := []
	for p in parts.size():
		var mi: MeshInstance3D = parts[p]
		var boned: bool = mi == (m.sculpted.body if m.sculpted != null else null)
		var hangs := PackedVector4Array()
		for b in rest[p].size():
			var n: Node = m.sculpted.drivers[b] if boned else mi
			var top: Node3D = null
			while n != null and n != m:
				if soft_nodes.has(n):
					top = n
				n = n.get_parent()
			var at: Vector3 = top.global_position if top != null else Vector3.ZERO
			hangs.append(Vector4(at.x, at.y, at.z, 1.0 if top != null else 0.0))
		for s in mi.mesh.get_surface_count():
			var was := mi.get_active_material(s)
			var mat := ShaderMaterial.new()
			mat.shader = load("res://tools/champion_portraits/motion.gdshader")
			mat.set_shader_parameter("boned", boned)
			mat.set_shader_parameter("swing_a", _floats(cosine[p]))
			mat.set_shader_parameter("swing_b", _floats(sine[p]))
			mat.set_shader_parameter("hangs", hangs)
			mat.set_shader_parameter("near_far", Vector2(mid - deep, mid + deep))
			var lit: bool = was is BaseMaterial3D and (was as BaseMaterial3D).emission_enabled and was.emission_energy_multiplier * was.emission.get_luminance() > 0.25
			mat.set_shader_parameter("glow", 1.0 if lit else 0.0)
			mats.append(mat)
			mi.set_surface_override_material(s, mat)
		mi.material_override = null
	return mats


## How far the picture just drawn is from the still in the game (0: the same).
func _off_still(now: Array[Color], skin: String, id: String) -> float:
	var file := SPLASH_DIR + ("skins/" if skin != "" else "") + id + ".jpg"
	var img := Image.load_from_file(ProjectSettings.globalize_path(file))
	if img == null:
		return 1.0
	img.resize(PANEL.x, PANEL.y, Image.INTERPOLATE_TRILINEAR)
	var sum := 0.0
	for y in PANEL.y:
		for x in PANEL.x:
			sum += absf(now[y * PANEL.x + x].linear_to_srgb().clamp().get_luminance() - img.get_pixel(x, y).get_luminance())
	return sum / now.size()


func _save(id: String, passes: Array, fire: PackedFloat32Array) -> void:
	var w := PANEL.x
	var h := PANEL.y
	var n := w * h
	var body := PackedFloat32Array()
	body.resize(n)
	var maps: Array = []
	for i in 6:
		var map := PackedFloat32Array()
		map.resize(n)
		maps.append(map)
	# cosine x, cosine y, sine x, sine y, soft, near: each times the share of
	# the pixel the Voyager covers, which the background's 0 already did.
	for i in n:
		var share: float = passes[2][i].r
		body[i] = clampf(share, 0.0, 1.0)
		for c in 3:
			maps[c][i] = (passes[0][i][c] - 0.5 * share) * 0.25
		maps[3][i] = (passes[1][i].r - 0.5 * share) * 0.25
		maps[4][i] = passes[1][i].g
		maps[5][i] = passes[2][i].g
	var size := []
	for i in n:
		if body[i] > 0.5:
			size.append(Vector2(maps[0][i], maps[1][i] * h / w).length() + Vector2(maps[2][i], maps[3][i] * h / w).length())
	size.sort()
	var strong: float = size[int(size.size() * 0.95)] if not size.is_empty() else 0.0
	var boost := clampf(LEAST / maxf(strong, 0.00001), 1.0, MOST_BOOST)
	# A wilder idle is turned down as a whole, so its parts still fit together.
	boost = minf(boost, MOST * 0.85 / maxf(strong, 0.00001))
	# Each number runs on past the Voyager's edge, fading out, so the edge
	# moves with it instead of tearing.
	var halo := _spread(body, body)
	for i in maps.size():
		maps[i] = _spread(maps[i], body)
		# Two parts that swing apart share a soft border, or the picture would
		# fold over where they meet.
		if i < 5:
			maps[i] = _blur(maps[i])
	var img := Image.create_empty(w * 3, h * 3, false, Image.FORMAT_L8)
	for y in h:
		for x in w:
			var i := y * w + x
			var fade := halo[i]
			var a := Vector2(maps[0][i], maps[1][i]) * boost
			var b := Vector2(maps[2][i], maps[3][i]) * boost
			a = a.limit_length(MOST) * fade
			b = b.limit_length(MOST) * fade
			var out := [
				a.x / MOST * 0.5 + 0.5, a.y / MOST * 0.5 + 0.5, b.x / MOST * 0.5 + 0.5,
				b.y / MOST * 0.5 + 0.5, maps[4][i] * fade, passes[1][i].b,
				body[i], maps[5][i] * fade, fire[i],
			]
			for p in 9:
				var v := clampf(out[p], 0.0, 1.0)
				img.set_pixel(x + w * (p % 3), y + h * (p / 3), Color(v, v, v))
	var dir := _out_override if _out_override != "" else ProjectSettings.globalize_path(DIR)
	DirAccess.make_dir_recursive_absolute(dir)
	var path := dir.path_join(id + ".jpg")
	img.save_jpg(path, 0.9)
	if _out_override == "" and not FileAccess.file_exists(path + ".import"):
		FileAccess.open(path + ".import", FileAccess.WRITE).store_string(
				"[params]\n\ncompress/mode=1\ncompress/lossy_quality=0.85\n")


func _blur(map: PackedFloat32Array) -> PackedFloat32Array:
	var img := Image.create_from_data(PANEL.x, PANEL.y, false, Image.FORMAT_RF, map.to_byte_array())
	img.resize(PANEL.x / BLUR, PANEL.y / BLUR, Image.INTERPOLATE_TRILINEAR)
	img.resize(PANEL.x, PANEL.y, Image.INTERPOLATE_CUBIC)
	return img.get_data().to_float32_array()


## `map` (already weighted by `body`) divided by the coverage, with the empty
## pixels filled from their neighborhood at ever coarser sizes. Given `body`
## for both, it returns how near the Voyager is instead: 1 on it, 0 some 14
## pixels away.
func _spread(map: PackedFloat32Array, body: PackedFloat32Array) -> PackedFloat32Array:
	var w := PANEL.x
	var h := PANEL.y
	var whole := map == body
	var top := Image.create_from_data(w, h, false, Image.FORMAT_RF, map.to_byte_array())
	var share := Image.create_from_data(w, h, false, Image.FORMAT_RF, body.to_byte_array())
	var out := PackedFloat32Array()
	out.resize(map.size())
	var left := PackedFloat32Array()
	left.resize(map.size())
	left.fill(1.0)
	for step in [1, 4, 12]:
		var t := top
		var s := share
		if step > 1:
			t = top.duplicate()
			s = share.duplicate()
			for img: Image in [t, s]:
				img.resize(w / step, h / step, Image.INTERPOLATE_TRILINEAR)
				img.resize(w, h, Image.INTERPOLATE_CUBIC)
		var td := t.get_data().to_float32_array()
		var sd := s.get_data().to_float32_array()
		for i in out.size():
			if whole:
				# The widest step alone is a soft halo; the Voyager itself is full.
				out[i] = maxf(out[i], clampf(sd[i] * (1.0 if step == 1 else 1.6), 0.0, 1.0))
				continue
			var have := clampf(sd[i] * 4.0, 0.0, 1.0) * left[i]
			if sd[i] > 0.01:
				out[i] += td[i] / sd[i] * have
				left[i] -= have
	return out
