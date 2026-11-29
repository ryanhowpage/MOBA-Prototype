extends Node3D
## Renders the main menu key art (art/menu/*.jpg) from the game's own champion
## models (entities/models/) and ability effects (visuals/ability_fx.gd with
## the recipes in visuals/fx_catalog.gd), so the art always matches what
## players see in a match. Needs a window (not --headless), e.g. under xvfb:
##   godot --path . --resolution 1920x1080 res://tools/menu_art/render_menu_art.tscn
## Optional: -- out=/tmp/menu_art  only=2,4
## Writes one JPG per slide in SLIDES, then quits. The main menu used to show
## them as a slideshow; it now plays teamfight clips (ui/menu_key_art.gd,
## recorded by tests/teamfight_capture.gd), so these stills are for posters,
## store pages and the like.
##
## Every slide keeps the middle of the frame calm and dark (the menu column sits
## there) and puts one team on each side: blue on the left, red on the right.

const BLUE := Color(0.3, 0.55, 1.0)
const RED := Color(1.0, 0.32, 0.28)

## One entry per slide. Champions are [file id, x, z, yaw degrees, pose];
## poses are idle, move, windup, attack or cast. Effects are
## [recipe key, kind, position, size] with kind decal, nova, pillar, ring,
## burst or beam (beam takes an end position in place of a size).
const SLIDES := [
	{
		"file": "menu_01_faceoff",
		"cam": [Vector3(0, 1.9, 10.5), Vector3(0, 1.6, 0)],
		"blue": [["flashpoint", -3.2, 1.2, 60, "cast"], ["beepis", -4.7, -0.6, 70, "windup"], ["regolith", -2.6, -2.6, 50, "idle"]],
		"red": [["rime", 3.1, 1.0, -60, "cast"], ["shear", 4.5, -0.2, -75, "move"], ["monolith", 2.7, -3.0, -45, "idle"]],
		"fx": [["flashpoint:R", "decal", Vector3(-3.2, 0, 1.2), 2.3], ["flashpoint:Q", "burst", Vector3(-2.9, 1.2, 1.2), 1.4],
			["rime:R", "decal", Vector3(3.1, 0, 1.0), 2.3], ["rime:Q", "burst", Vector3(2.7, 1.2, 1.0), 1.4],
			["beepis:Q", "beam", Vector3(-4.5, 1.25, -0.6), Vector3(-1.2, 1.4, 0.2)]],
		"sky": [Color("1B2D6B"), Color("6B1F2A")],
	},
	{
		"file": "menu_02_supernova",
		"cam": [Vector3(0.5, 1.6, 10.5), Vector3(0, 1.8, 0)],
		"blue": [["corona", -3.3, 0.6, 55, "cast"], ["coil", -4.8, -1.6, 65, "attack"], ["kite", -2.4, -2.8, 40, "move"]],
		"red": [["null", 3.5, 0.8, -60, "attack"], ["ion", 4.7, -1.2, -70, "cast"], ["breach", 2.5, -3.2, -40, "move"]],
		"fx": [["corona:R", "nova", Vector3(-3.3, 1.2, 0.6), 1.6], ["corona:R", "decal", Vector3(-3.3, 0, 0.6), 3.0],
			["ion:W", "decal", Vector3(4.7, 0, -1.2), 2.4], ["ion:Q", "burst", Vector3(4.5, 1.3, -1.2), 1.3],
			["null:R", "ring", Vector3(3.5, 0, 0.8), 2.4], ["coil:Q", "beam", Vector3(-4.6, 1.2, -1.6), Vector3(-2.1, 0.6, 0.6)]],
		"sky": [Color("2A2470"), Color("5C1A3A")],
	},
	{
		"file": "menu_03_bastion",
		"cam": [Vector3(0, 2.4, 10.5), Vector3(0, 1.3, 0)],
		"blue": [["cordon", -3.0, 1.0, 70, "cast"], ["lumen", -4.3, -0.6, 60, "cast"], ["bloom", -2.8, -2.6, 55, "idle"]],
		"red": [["bulkhead", 3.0, 0.8, -65, "windup"], ["chorus", 4.4, -0.8, -70, "cast"], ["vesper", 2.9, -2.8, -55, "attack"]],
		"fx": [["cordon:R", "decal", Vector3(-3.0, 0, 1.0), 2.4], ["lumen:R", "pillar", Vector3(-4.3, 0, -0.6), 1.0],
			["bloom:R", "decal", Vector3(-2.8, 0, -2.6), 1.8], ["chorus:R", "ring", Vector3(4.4, 0, -0.8), 2.6],
			["chorus:R", "burst", Vector3(4.4, 1.4, -0.8), 1.2], ["vesper:R", "beam", Vector3(2.6, 1.3, -2.8), Vector3(-1.4, 1.1, -1.6)]],
		"sky": [Color("153A5C"), Color("4A1F55")],
	},
	{
		"file": "menu_04_salvage",
		"cam": [Vector3(0, 1.9, 10.5), Vector3(0, 1.4, 0)],
		"blue": [["salvor", -3.1, 0.8, 60, "cast"], ["keel", -4.6, -1.0, 70, "move"], ["glass", -2.4, -2.4, 45, "attack"]],
		"red": [["ballast", 3.2, 0.8, -60, "windup"], ["rivet", 4.7, -0.8, -70, "attack"], ["kite", 2.6, -2.8, -45, "cast"]],
		"fx": [["salvor:Q", "beam", Vector3(-2.9, 1.3, 0.8), Vector3(-1.0, 1.0, 1.4)], ["salvor:R", "decal", Vector3(-3.1, 0, 0.8), 2.0],
			["ballast:R", "nova", Vector3(3.2, 1.0, 0.8), 1.4], ["ballast:R", "decal", Vector3(3.2, 0, 0.8), 2.4],
			["rivet:Q", "ring", Vector3(4.7, 0, -0.8), 2.0], ["glass:Q", "burst", Vector3(-2.1, 1.2, -2.4), 1.0]],
		"sky": [Color("143F4F"), Color("5A3416")],
	},
	{
		"file": "menu_05_breach",
		"cam": [Vector3(0.3, 2.3, 10.5), Vector3(0, 1.5, 0)],
		"blue": [["breach", -3.1, 0.6, 65, "attack"], ["vesper", -4.7, -1.4, 70, "windup"], ["rime", -2.4, -2.8, 45, "idle"]],
		"red": [["corona", 3.3, 0.6, -60, "cast"], ["flashpoint", 4.6, -1.2, -70, "attack"], ["regolith", 2.6, -3.0, -45, "move"]],
		"fx": [["breach:R", "decal", Vector3(-3.1, 0, 0.6), 2.2], ["breach:Q", "burst", Vector3(-2.7, 1.0, 0.6), 1.4],
			["corona:Q", "pillar", Vector3(3.3, 0, 0.6), 1.0], ["corona:Q", "decal", Vector3(3.3, 0, 0.6), 2.4],
			["vesper:Q", "beam", Vector3(-4.5, 1.3, -1.4), Vector3(-1.4, 1.3, -0.6)], ["flashpoint:Q", "burst", Vector3(4.3, 1.2, -1.2), 1.2]],
		"sky": [Color("1A2F66"), Color("6A2A1C")],
	},
]

const SKY_SHADER := """
shader_type sky;

uniform vec3 left_col : source_color;
uniform vec3 right_col : source_color;
uniform vec3 haze_col : source_color;
uniform vec3 void_col : source_color;
uniform float seed = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 6; i++) { v += a * noise(p); p *= 2.03; a *= 0.5; }
	return v;
}

void sky() {
	vec3 d = EYEDIR;
	vec2 p = vec2(atan(d.x, -d.z), d.y) * 2.2 + seed;
	float warp = fbm(p * 1.3 + 4.0);
	float h = fbm(p + warp * 1.1);
	float cloud = smoothstep(0.42, 0.9, h);
	float side = clamp(d.x * 1.6 * 0.5 + 0.5, 0.0, 1.0);
	vec3 tint = mix(left_col, right_col, smoothstep(0.25, 0.75, side));
	vec3 col = void_col;
	col = mix(col, haze_col, cloud * 0.55);
	col += tint * cloud * 0.9 * (0.35 + 0.65 * abs(side - 0.5) * 2.0);
	// A bright band along the horizon so silhouettes stand out.
	col += mix(tint, haze_col, 0.5) * exp(-abs(d.y - 0.02) * 9.0) * 0.45;
	// Stars, fewer where the nebula is thick.
	vec2 sp = p * 70.0;
	vec2 cell = floor(sp);
	float s = hash(cell + seed);
	vec2 c = vec2(hash(cell + 7.1), hash(cell + 3.3)) * 0.8 + 0.1;
	float star = step(0.93, s) * (1.0 - smoothstep(0.03, 0.09, length(fract(sp) - c)));
	col += vec3(0.8, 0.85, 1.0) * star * (1.0 - cloud) * 1.4;
	COLOR = col;
}
"""

const DECK_SHADER := """
shader_type spatial;
render_mode shadows_disabled;

uniform vec3 hull : source_color;
uniform vec3 seam : source_color;
uniform vec3 left_col : source_color;
uniform vec3 right_col : source_color;
varying vec3 wp;

void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 g = abs(fract((wp.xz + vec2(1.0, 0.0)) / 2.0) - 0.5);
	float line = 1.0 - smoothstep(0.0, 0.012, min(0.5 - g.x, 0.5 - g.y));
	vec2 big = abs(fract((wp.xz + vec2(4.0, 0.0)) / 8.0) - 0.5);
	float seam_big = 1.0 - smoothstep(0.0, 0.006, min(0.5 - big.x, 0.5 - big.y));
	float fade = exp(-length(wp.xz - vec2(0.0, 2.0)) * 0.09);
	vec3 side = mix(left_col, right_col, smoothstep(-2.0, 2.0, wp.x));
	ALBEDO = hull;
	ROUGHNESS = 0.38;
	METALLIC = 0.45;
	EMISSION = seam * line * 0.35 + side * (line * 0.12 + seam_big * 0.5) * fade;
}
"""

var _out := "res://art/menu"
var _only: PackedInt32Array = []
var _cam: Camera3D
var _env: Environment
var _sky_mat: ShaderMaterial
var _deck_mat: ShaderMaterial
var _stage: Node3D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("only="):
			for s in a.substr(5).split(","):
				_only.append(int(s))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	Game.world = self
	_build_world()
	_run.call_deferred()


func _build_world() -> void:
	_sky_mat = ShaderMaterial.new()
	_sky_mat.shader = Shader.new()
	_sky_mat.shader.code = SKY_SHADER
	_sky_mat.set_shader_parameter("haze_col", DarkRelay.NEBULA.darkened(0.35))
	_sky_mat.set_shader_parameter("void_col", DarkRelay.VOID)
	var sky := Sky.new()
	sky.sky_material = _sky_mat
	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.5, 0.5, 0.85)
	_env.ambient_light_energy = 0.45
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.glow_enabled = true
	_env.glow_intensity = 1.0
	_env.glow_strength = 1.1
	_env.glow_bloom = 0.04
	_env.glow_hdr_threshold = 0.9
	_env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	_env.ssr_enabled = true
	_env.fog_enabled = true
	_env.fog_light_color = DarkRelay.NEBULA.darkened(0.6)
	_env.fog_density = 0.012
	_env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 25, 0)
	sun.shadow_enabled = true
	sun.light_color = Color(0.72, 0.8, 1.0)
	sun.light_energy = 0.7
	add_child(sun)
	# Rim lights from behind, one per team side.
	for side in [-1.0, 1.0]:
		var rim := DirectionalLight3D.new()
		rim.rotation_degrees = Vector3(-20, 180 + side * 35.0, 0)
		rim.light_color = BLUE.lightened(0.2) if side < 0 else RED.lightened(0.2)
		rim.light_energy = 0.9
		rim.light_specular = 0.0
		rim.light_cull_mask = 1
		add_child(rim)

	var deck := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 50)
	deck.mesh = pm
	_deck_mat = ShaderMaterial.new()
	_deck_mat.shader = Shader.new()
	_deck_mat.shader.code = DECK_SHADER
	_deck_mat.set_shader_parameter("hull", DarkRelay.HULL.darkened(0.35))
	_deck_mat.set_shader_parameter("seam", DarkRelay.HULL_EDGE)
	_deck_mat.set_shader_parameter("left_col", BLUE)
	_deck_mat.set_shader_parameter("right_col", RED)
	deck.material_override = _deck_mat
	deck.layers = 2
	add_child(deck)
	_build_relay()

	_cam = Camera3D.new()
	_cam.fov = 34.0
	var attrs := CameraAttributesPractical.new()
	attrs.dof_blur_far_enabled = true
	attrs.dof_blur_far_distance = 24.0
	attrs.dof_blur_far_transition = 14.0
	attrs.dof_blur_amount = 0.025
	_cam.attributes = attrs
	add_child(_cam)
	_cam.current = true


## The relay mast far behind the fight, in the calm middle of the frame, and
## one tower per team on the horizon.
func _build_relay() -> void:
	var root := Node3D.new()
	root.position = Vector3(0, 0, -34)
	add_child(root)
	var body := DarkRelay.hull_mat(DarkRelay.HULL.darkened(0.3))
	DarkRelay.add_rim(body, DarkRelay.NEBULA, 0.08, 1.2)
	_part(root, ChampionModel.cyl(0.25, 0.7, 11.0, 6), body, Vector3(0, 5.5, 0))
	_part(root, ChampionModel.cyl(2.2, 2.8, 0.9, 6), body, Vector3(0, 0.45, 0))
	var glow := DarkRelay.glow_mat(DarkRelay.UI_LINE, 2.0)
	for i in 2:
		_part(root, ChampionModel.torus(1.3 - i * 0.4, 1.38 - i * 0.4, 48), glow, Vector3(0, 4.0 + i * 2.6, 0), Vector3(10 - i * 14, 0, 4))
	_part(root, ChampionModel.sphere(0.28), DarkRelay.glow_mat(DarkRelay.SIGNAL, 5.0), Vector3(0, 11.2, 0))
	for side in [-1.0, 1.0]:
		var team := BLUE if side < 0 else RED
		var t := Node3D.new()
		t.position = Vector3(side * 13.0, 0, -44)
		add_child(t)
		var tb := DarkRelay.hull_mat(DarkRelay.HULL.darkened(0.3))
		DarkRelay.add_rim(tb, team, 0.07, 1.4)
		_part(t, ChampionModel.cyl(0.9, 1.5, 6.0, 6), tb, Vector3(0, 3.0, 0))
		_part(t, ChampionModel.cyl(1.6, 1.1, 0.8, 6), tb, Vector3(0, 6.4, 0))
		_part(t, ChampionModel.sphere(0.45), DarkRelay.glow_mat(team, 4.0), Vector3(0, 7.3, 0))


func _part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)


func _run() -> void:
	for i in SLIDES.size():
		if not _only.is_empty() and not (i + 1) in _only:
			continue
		await _render(SLIDES[i], i)
	get_tree().quit()


func _render(s: Dictionary, index: int) -> void:
	if _stage != null:
		_stage.queue_free()
		for fx in get_tree().get_nodes_in_group("ability_fx"):
			fx.queue_free()
		await get_tree().process_frame
	_stage = Node3D.new()
	add_child(_stage)
	_sky_mat.set_shader_parameter("left_col", s.sky[0])
	_sky_mat.set_shader_parameter("right_col", s.sky[1])
	_sky_mat.set_shader_parameter("seed", float(index) * 3.7)
	_cam.position = s.cam[0]
	_cam.look_at(s.cam[1])

	var cast: Array = []
	for team in [["blue", BLUE], ["red", RED]]:
		for c in s[team[0]]:
			var m := _spawn(c[0], team[1], Vector3(c[1], 0, c[2]), c[3])
			if m != null:
				cast.append([m, c[4]])
	# Run the clock so moving legs are mid-stride and idles breathe.
	for f in 40:
		_tick(cast)
		await get_tree().process_frame
	# Slow the clock right down: effects are tweens and particles timed in
	# game seconds, and a software renderer can take longer than their whole
	# life to draw one frame. This keeps them near their brightest moment.
	Engine.time_scale = 0.03
	for c in cast:
		if c[1] == "attack":
			c[0].on_attack()
		elif c[1] == "cast":
			c[0].on_cast("area")
	for fx in s.fx:
		_effect(fx)
	for f in 8:
		_tick(cast)
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	Engine.time_scale = 1.0
	var img := get_viewport().get_texture().get_image()
	var path := ProjectSettings.globalize_path(_out.path_join(s.file + ".jpg"))
	img.save_jpg(path, 0.9)
	print("wrote ", path)


func _tick(cast: Array) -> void:
	for c in cast:
		var m: ChampionModel = c[0]
		m.update_state(1.0 / 60.0, 4.0 if c[1] == "move" else 0.0, 4.0, c[1] == "windup", false)


func _spawn(id: String, team_col: Color, pos: Vector3, yaw: float) -> ChampionModel:
	var data: ChampionData = load("res://data/%s.tres" % id)
	var m := ChampionModel.create(data, team_col)
	if m == null:
		push_warning("no model for " + id)
		return null
	_stage.add_child(m)
	m.position = pos
	m.rotation_degrees.y = yaw
	# A soft light in the champion's own color, so each one pops off the deck.
	var l := OmniLight3D.new()
	l.light_color = data.color_tint
	l.light_energy = 1.4
	l.omni_range = 3.2
	l.position = pos + Vector3(0, 1.6, 1.2)
	_stage.add_child(l)
	return m


func _effect(fx: Array) -> void:
	var rec := FxCatalog.recipe(fx[0])
	var pos: Vector3 = fx[2]
	var root := Node3D.new()
	root.add_to_group("ability_fx")
	_stage.add_child(root)
	match fx[1]:
		"decal":
			var m := AbilityFx.ground_decal(root, pos, rec, fx[3], rec.accent, rec.ground if rec.ground != "" else "sigil")
			m.set_shader_parameter("intensity", 1.3)
		"nova":
			AbilityFx.nova(root, pos, rec.color, fx[3], 0.9)
			AbilityFx.burst(root, pos, rec, fx[3] * 0.6)
		"pillar":
			AbilityFx.pillar(root, pos + Vector3(0, 0, -0.5), rec.color.darkened(0.25), 5.0, fx[3] * 0.4, 1.2)
			AbilityFx.burst(root, pos + Vector3(0, 0.4, 0), rec, 0.9)
		"ring":
			AbilityFx.shock_ring(root, pos, rec.color, fx[3], 0.6)
			AbilityFx.burst(root, pos + Vector3(0, 1.0, 0), rec, 0.8)
		"burst":
			AbilityFx.burst(root, pos, rec, fx[3])
			AbilityFx.flash(root, pos, rec.accent, fx[3] * 0.9, 0.4)
		"beam":
			AbilityFx.beam(pos, fx[3], rec.color, 0.8, 0.06)
			AbilityFx.flash(root, fx[3], rec.accent, 0.9, 0.4)
