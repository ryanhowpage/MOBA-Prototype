extends Node
## Draws the places behind the skins (visuals/skin_stage.gd) and the skins' small
## pictures in them. Every skin set has one place, built here from simple shapes;
## skins without a set stand in the ship's dock. Nothing is made per skin: a new
## skin in a set needs only its card, and a new set needs one _p_ function and a
## line in PLACES. See README.md beside this file for how to run it.

## Skin set (voyager_skins.json "set") -> the place its skins stand in.
const PLACES := {
	"": "dock",
	"High Tide": "high_tide",
	"Winter Lights": "winter_lights",
	"Toy Shop": "toy_shop",
	"Iron Court": "iron_court",
	"Star Court": "star_court",
	"Lantern Night": "lantern_night",
	"Dust Line": "dust_line",
	"Garden Party": "garden_party",
	"Monster Matinee": "monster_matinee",
	"Midway": "midway",
	"The Loud Hours": "loud_hours",
	"Order Up": "order_up",
	"Myths From Home": "myths",
	"Odd Jobs": "odd_jobs",
	"Ring Road Grand Prix": "ring_road",
	"Game Day": "game_day",
	"Night Heist": "night_heist",
	"Storybook": "storybook",
}
## Places under an open sky, which also come at sunset and at night.
const OUTDOORS := ["high_tide", "garden_party", "dust_line", "myths", "odd_jobs"]
const OUT := "res://art/skin_places/"
const DATA := "res://data/skin_places.json"
const PLATE := Vector2i(2560, 1080)
const CARD := Vector2i(400, 225)

var vp: SubViewport
var root: Node3D
var cam: Camera3D
var env: Environment
var key: DirectionalLight3D
var rng := RandomNumberGenerator.new()
## What floats in the air: written down for a plate, where the game moves it,
## and drawn for a card.
var _drift := {}
var _is_plate := false
var _stage: SkinStage
const SKY := """
shader_type sky;
uniform vec3 top:source_color; uniform vec3 mid:source_color; uniform vec3 low:source_color;
uniform float stars=0.0; uniform vec3 sun_dir=vec3(0,0.2,-1); uniform vec3 sun:source_color=vec3(0); uniform float sun_r=0.06; uniform float halo=1.0; uniform float cloud=0.0;
float h(vec3 p){p=fract(p*0.3183+vec3(.1,.2,.3));p*=17.0;return fract(p.x*p.y*p.z*(p.x+p.y+p.z));}
float n(vec3 x){vec3 i=floor(x);vec3 f=fract(x);f=f*f*(3.0-2.0*f);return mix(mix(mix(h(i),h(i+vec3(1,0,0)),f.x),mix(h(i+vec3(0,1,0)),h(i+vec3(1,1,0)),f.x),f.y),mix(mix(h(i+vec3(0,0,1)),h(i+vec3(1,0,1)),f.x),mix(h(i+vec3(0,1,1)),h(i+vec3(1,1,1)),f.x),f.y),f.z);}
float fb(vec3 p){float v=0.0;float a=0.5;for(int i=0;i<5;i++){v+=a*n(p);p*=2.03;a*=0.5;}return v;}
void sky(){vec3 d=normalize(EYEDIR);float y=d.y;
 vec3 c=mix(low,mid,smoothstep(-0.02,0.22,y));c=mix(c,top,smoothstep(0.18,0.62,y));
 float f=fb(d*vec3(3.0,6.0,3.0)+4.0);c=mix(c,mix(mid,low,0.6)*1.25,cloud*smoothstep(0.48,0.78,f));
 float s=h(floor(d*230.0));c+=vec3(0.85,0.9,1.0)*step(0.9955,s)*stars*(0.3+h(floor(d*230.0)+9.0));
 float a=acos(clamp(dot(d,normalize(sun_dir)),-1.0,1.0));
 c+=sun*(1.0-smoothstep(sun_r*0.94,sun_r,a))*1.2+sun*exp(-a*5.0)*0.45*halo;COLOR=c;}
"""
const FLOOR := """
shader_type spatial;
uniform vec3 a:source_color; uniform vec3 b:source_color; uniform int kind=0; uniform float cell=1.0; uniform float gloss=0.2; uniform float fade=26.0; uniform vec3 far:source_color;
varying vec3 w;
float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 x){vec2 i=floor(x);vec2 f=fract(x);f=f*f*(3.0-2.0*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
float fb(vec2 p){float v=0.0;float a2=0.5;for(int i=0;i<5;i++){v+=a2*n(p);p*=2.1;a2*=0.5;}return v;}
void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){vec2 p=w.xz/cell;float g=fb(w.xz*1.7);vec3 c=mix(a,b,g);float r=1.0-gloss;
 if(kind==1){vec2 q=vec2(p.x,p.y*0.18+h(vec2(floor(p.x),3.0)));float e=min(fract(p.x),1.0-fract(p.x));float e2=min(fract(q.y),1.0-fract(q.y));c=mix(a,b,h(floor(q))*0.8+fb(vec2(p.x*9.0,p.y*0.6))*0.35);c*=smoothstep(0.0,0.035,e)*0.6+0.4;c*=smoothstep(0.0,0.008,e2)*0.5+0.5;}
 if(kind==2){float k=mod(floor(p.x)+floor(p.y),2.0);c=mix(a,b,k)*(0.88+0.2*g);}
 if(kind==3){vec2 q=p;q.x+=0.5*mod(floor(q.y),2.0);vec2 f=min(fract(q),1.0-fract(q));c=mix(a,b,h(floor(q)))*(0.75+0.45*g);c*=mix(0.45,1.0,smoothstep(0.01,0.05,min(f.x,f.y)));}
 if(kind==4){float s=sin(p.y*7.0+g*7.0+p.x*1.2);c=mix(a,b,0.5+0.5*s*0.5+g*0.3-0.15);}
 if(kind==5){float d=length(w.xz);float s=abs(fract(d*0.8)-0.5);c=mix(b,a,smoothstep(0.46,0.49,1.0-s));c=mix(c,b,0.0)+b*0.0;}
 float d=length(w.xz);c=mix(c,far,smoothstep(fade*0.35,fade,d));ALBEDO=c;ROUGHNESS=mix(r,1.0,smoothstep(4.0,fade,d));SPECULAR=0.5;}
"""


func _ready() -> void:
	_run.call_deferred()


## Arguments: plates, cards, or cards=id,id for some; part=1/4 draws a quarter.
func _run() -> void:
	var what := ""
	var only: PackedStringArray = []
	var part := [1, 1]
	for a in OS.get_cmdline_user_args():
		if a == "plates" or a.begins_with("plates=") or a.begins_with("cards"):
			what = a.get_slice("=", 0)
			if a.contains("="):
				only = a.get_slice("=", 1).split(",")
		elif a.begins_with("part="):
			part = [a.get_slice("=", 1).get_slice("/", 0).to_int(), a.get_slice("/", 1).to_int()]
	DirAccess.make_dir_recursive_absolute(OUT + "cards")
	if what == "plates":
		await _plates(only)
	else:
		var ids := VoyagerSkins.every().keys()
		for e: Dictionary in VoyagerSkins.every().values():
			if not e.voyager in ids:
				ids.append(e.voyager)
		for i in ids.size():
			if (only.is_empty() or ids[i] in only) and i % part[1] == part[0] - 1:
				await _card(ids[i])
	# A rendered run can hang while it quits.
	OS.kill(OS.get_process_id())


func _plates(only: PackedStringArray) -> void:
	for place: String in PLACES.values():
		if not only.is_empty() and not place in only:
			continue
		for mood in 3 if place in OUTDOORS else 1:
			var id: String = place + ["", "_sunset", "_night"][mood]
			_is_plate = true
			_open(PLATE, 11)
			_build(place, mood)
			_hero_camera()
			_note(id)
			await _save(OUT + id + ".jpg", 0.88)


## Writes down the light of a place, for the Voyager that stands in it.
func _note(id: String) -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	data.sets = PLACES
	data.looks[id] = {
		"key": key.light_color.to_html(false),
		"energy": snappedf(key.light_energy, 0.01),
		"turn": [roundf(key.rotation_degrees.x), roundf(key.rotation_degrees.y)],
		"ambient": env.ambient_light_color.to_html(false),
		"ambient_energy": snappedf(env.ambient_light_energy, 0.01),
		"drift": _drift,
	}
	var f := FileAccess.open(DATA, FileAccess.WRITE)
	f.store_string(JSON.stringify(data, "\t") + "\n")


## A skin, or a Voyager's default look, close up in its place: the same stage as
## in the game.
func _card(id: String) -> void:
	if _stage == null:
		vp = SubViewport.new()
		vp.size = CARD * 2
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(vp)
		_stage = SkinStage.new()
		_stage.stand = 0.5
		_stage.hold = 1.35
		_stage.zoom = 1.35
		_stage.size = CARD * 2
		vp.add_child(_stage)
	var skin := VoyagerSkins.every_entry(id)
	_stage.show_skin(load("res://data/%s.tres" % skin.get("voyager", id)), "" if skin.is_empty() else id)
	await get_tree().process_frame
	while not _stage.settled():
		await get_tree().process_frame
	await _write(OUT + "cards/" + id + ".jpg", 0.82, CARD)


## An empty stage of `size` pixels.
func _open(size: Vector2i, from: int) -> void:
	rng.seed = from
	_drift = {}
	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.size = size
	vp.msaa_3d = Viewport.MSAA_4X
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	root = Node3D.new()
	vp.add_child(root)
	env = Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.62, 0.85)
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_hdr_threshold = 1.0
	env.glow_bloom = 0.03
	env.ssao_enabled = true
	env.ssao_radius = 0.6
	env.ssao_intensity = 1.6
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.05
	VoyagerFinish.reflect(env)
	var world := WorldEnvironment.new()
	world.environment = env
	root.add_child(world)
	key = DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-38, -38, 0)
	key.light_color = Color(1, 0.95, 0.88)
	key.light_energy = 1.25
	key.shadow_enabled = true
	key.shadow_blur = 1.6
	key.directional_shadow_max_distance = 26.0
	root.add_child(key)
	cam = Camera3D.new()
	cam.fov = SkinStage.FOV
	cam.far = 300
	root.add_child(cam)
	cam.current = true


func _build(place: String, mood: int) -> void:
	call("_p_" + place)
	if mood == 1:
		sky("3a2a6e", "e0607a", "ffc27a", 0.2, "ffd9a0", Vector3(-0.35, 0.1, -1), 0.09, 0.6, 1.0)
		sun("ffb888", 1.25, Vector3(-24, -48, 0))
	elif mood == 2:
		sky("050a22", "14306a", "3f7fb0", 1.3, "dff0ff", Vector3(-0.4, 0.3, -1), 0.07, 0.4, 0.6)
		sun("a8c8ff", 0.75)
		env.ambient_light_energy = 0.34
	key.light_energy *= 0.8


func _hero_camera() -> void:
	cam.position = SkinStage.EYE
	cam.look_at(SkinStage.LOOK)
	_focus()


func _focus() -> void:
	var lens := CameraAttributesPractical.new()
	lens.dof_blur_far_enabled = true
	lens.dof_blur_far_distance = cam.position.z + 2.0
	lens.dof_blur_far_transition = 9.0
	lens.dof_blur_amount = 0.07
	cam.attributes = lens


func _save(path: String, quality: float) -> void:
	await _write(path, quality, PLATE)
	vp.queue_free()
	await get_tree().process_frame


func _write(path: String, quality: float, pixels: Vector2i) -> void:
	for i in 3:
		await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	if img.get_size() != pixels:
		img.resize(pixels.x, pixels.y, Image.INTERPOLATE_LANCZOS)
	img.save_jpg(path, quality)
	print("saved ", path)


# --- toolkit -------------------------------------------------------------
func C(h: String) -> Color:
	return Color(h)


func R(a: float, b: float) -> float:
	return rng.randf_range(a, b)


func mat(c: Color, glow := 0.0, rough := 0.7, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = Color(c, 1.0)
		m.emission_energy_multiplier = glow
	return m


func add(mesh: Mesh, at: Vector3, mt: Material, rot := Vector3.ZERO, sc := Vector3.ONE) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh
	i.material_override = mt
	i.position = at
	i.rotation_degrees = rot
	i.scale = sc
	root.add_child(i)
	return i


func box(at: Vector3, s: Vector3, mt: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = s
	return add(b, at, mt, rot)


func cyl(at: Vector3, r1: float, r2: float, h: float, mt: Material, rot := Vector3.ZERO, seg := 24) -> MeshInstance3D:
	var b := CylinderMesh.new()
	b.top_radius = r2
	b.bottom_radius = r1
	b.height = h
	b.radial_segments = seg
	return add(b, at, mt, rot)


func ball(at: Vector3, r: float, mt: Material, sc := Vector3.ONE) -> MeshInstance3D:
	var b := SphereMesh.new()
	b.radius = r
	b.height = r * 2
	b.radial_segments = 24
	b.rings = 12
	return add(b, at, mt, Vector3.ZERO, sc)


func ring(at: Vector3, r: float, w: float, mt: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var b := TorusMesh.new()
	b.inner_radius = r - w
	b.outer_radius = r + w
	b.rings = 48
	return add(b, at, mt, rot)


func sky(top: String, mid: String, low: String, stars := 0.0, sun := "", dir := Vector3(0, 0.2, -1), r := 0.06, cloud := 0.0, halo := 1.0) -> void:
	env.background_mode = Environment.BG_SKY
	var s := Sky.new()
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = SKY
	m.set_shader_parameter("top", C(top))
	m.set_shader_parameter("mid", C(mid))
	m.set_shader_parameter("low", C(low))
	m.set_shader_parameter("stars", stars)
	m.set_shader_parameter("cloud", cloud)
	m.set_shader_parameter("halo", halo)
	if sun != "":
		m.set_shader_parameter("sun", C(sun))
		m.set_shader_parameter("sun_dir", dir)
		m.set_shader_parameter("sun_r", r)
	s.sky_material = m
	env.sky = s
	env.ambient_light_color = C(mid).lerp(Color(0.75, 0.78, 0.95), 0.55)
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY


func ground(a: String, b: String, kind := 0, cell := 1.0, far := "", gloss := 0.2, fade := 30.0) -> void:
	var p := PlaneMesh.new()
	p.size = Vector2(160, 160)
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = FLOOR
	m.set_shader_parameter("a", C(a))
	m.set_shader_parameter("b", C(b))
	m.set_shader_parameter("kind", kind)
	m.set_shader_parameter("cell", cell)
	m.set_shader_parameter("gloss", gloss)
	m.set_shader_parameter("fade", fade)
	m.set_shader_parameter("far", C(far if far != "" else b))
	add(p, Vector3.ZERO, m)


func sun(c: String, e := 1.25, rot := Vector3(-38, -38, 0)) -> void:
	key.light_color = C(c)
	key.light_energy = e
	key.rotation_degrees = rot


func lamp(at: Vector3, c: String, e := 3.0, r := 8.0) -> void:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = C(c)
	l.light_energy = e
	l.omni_range = r
	root.add_child(l)


func bulbs(a: Vector3, b: Vector3, n: int, sag: float, cols: Array, r := 0.06, e := 3.0) -> void:
	for i in n + 1:
		var t := float(i) / n
		var p := a.lerp(b, t)
		p.y -= sag * 4.0 * t * (1.0 - t)
		ball(p, r, mat(C(cols[i % cols.size()]), e))
		if i < n:
			var u := float(i + 1) / n
			var q := a.lerp(b, u)
			q.y -= sag * 4.0 * u * (1.0 - u)
			var mid := (p + q) * 0.5
			var w := box(mid, Vector3(0.015, 0.015, p.distance_to(q)), mat(C("15131c")))
			w.look_at_from_position(mid, q)


func bits(n: int, lo: Vector3, hi: Vector3, r0: float, r1: float, cols: Array, e := 0.0, flat := false) -> void:
	if _is_plate and hi.y > 1.0:
		_drift = {"count": n, "size": [r0, r1], "colors": cols, "flat": flat, "falls": flat or cols == ["ffffff"]}
		return
	for i in n:
		var p := Vector3(R(lo.x, hi.x), R(lo.y, hi.y), R(lo.z, hi.z))
		var r := R(r0, r1)
		var m := mat(C(cols[i % cols.size()]), e)
		if flat:
			box(p, Vector3(r, r * 0.08, r * 1.5), m, Vector3(R(0, 360), R(0, 360), R(0, 360)))
		else:
			ball(p, r, m)


func shaft(at: Vector3, r0: float, r1: float, h: float, c: String, a: float, rot := Vector3.ZERO) -> void:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type spatial;render_mode unshaded,blend_add,cull_disabled,depth_draw_never,shadows_disabled;uniform vec3 c:source_color;uniform float a;void fragment(){float f=pow(abs(dot(NORMAL,VIEW)),2.0);ALBEDO=c*a*f*smoothstep(1.0,0.1,UV.y*2.0);}"
	m.set_shader_parameter("c", C(c))
	m.set_shader_parameter("a", a)
	var x := cyl(at, r1, r0, h, m, rot)
	(x.mesh as CylinderMesh).cap_top = false
	(x.mesh as CylinderMesh).cap_bottom = false
	x.cast_shadow = 0


func haze(c: String, d := 0.02) -> void:
	env.fog_enabled = true
	env.fog_light_color = C(c)
	env.fog_density = d
	env.fog_sky_affect = 0.0


func hills(c: String, z: float, h: float, n := 9, sc := 7.0) -> void:
	for i in n:
		ball(Vector3((i - n * 0.5) * sc * 1.1 + R(-2, 2), -sc * 0.45, z + R(-2, 2)), sc, mat(C(c)), Vector3(1.0, R(0.6, 1.0) * h, 0.5))


func pine(at: Vector3, h: float, c: String, snow := "") -> void:
	cyl(at + Vector3(0, h * 0.08, 0), h * 0.05, h * 0.05, h * 0.16, mat(C("3a2a22")))
	for i in 4:
		var y := h * (0.22 + i * 0.2)
		var r := h * 0.3 * (1.0 - i * 0.21)
		cyl(at + Vector3(0, y, 0), r, r * 0.25, h * 0.3, mat(C(c)), Vector3.ZERO, 9)
		if snow != "":
			cyl(at + Vector3(0, y + h * 0.05, 0), r * 0.86, r * 0.2, h * 0.22, mat(C(snow)), Vector3.ZERO, 9)


func palm(at: Vector3, h: float, lean := 12.0) -> void:
	var p := at
	for i in 8:
		var a := deg_to_rad(lean * i / 8.0 * 2.0)
		var q := p + Vector3(sin(a), cos(a), 0) * h / 8.0
		cyl((p + q) * 0.5, 0.13 - i * 0.008, 0.11 - i * 0.008, h / 7.4, mat(C("7a5a3c")), Vector3(0, 0, -rad_to_deg(a)), 8)
		p = q
	for i in 9:
		var yaw := i * 40.0
		for j in 4:
			var dir := Vector3(cos(deg_to_rad(yaw)), 0, sin(deg_to_rad(yaw)))
			var t := j + 0.5
			box(p + dir * t * 0.42 + Vector3(0, 0.22 * t - 0.11 * t * t, 0), Vector3(0.5, 0.03, 0.34 - j * 0.06), mat(C("2f8f4e").darkened(R(0, 0.25))), Vector3(0, -yaw, 22 - 26.0 * j))


func pumpkins(at: Array) -> void:
	for p: Vector3 in at:
		var r: float = p.y * 1.15
		for k in 7:
			var a := k * TAU / 7
			ball(p + Vector3(cos(a) * r * 0.35, 0, sin(a) * r * 0.35), r * 0.8, mat(C("f0802a"), 0, 0.45))
		cyl(p + Vector3(0, r * 0.9, 0), 0.05, 0.035, 0.16, mat(C("3f6a34")))
		for e in [-0.3, 0.3]:
			box(p + Vector3(e * r * 1.1, r * 0.2, r * 1.08), Vector3(r * 0.3, r * 0.3, 0.06), mat(C("ffe070"), 4), Vector3(0, 0, 45))
		box(p + Vector3(0, -r * 0.35, r * 1.1), Vector3(r * 0.95, r * 0.17, 0.06), mat(C("ffe070"), 4))
		lamp(p + Vector3(0, 0.1, 0.7), "ffa040", 1.6, 2.5)


# --- places: one per skin set -------------------------------------------
func _p_high_tide() -> void:
	sky("1a6fb4", "5cc3e0", "ffe3b0", 0, "fff2cc", Vector3(-0.35, 0.16, -1), 0.05, 0.5)
	sun("fff0cf", 1.45, Vector3(-42, -35, 0))
	ground("f3d9a0", "e2bd7c", 4, 1.2, "f0d090", 0.05, 22)
	var w := PlaneMesh.new()
	w.size = Vector2(200, 60)
	add(w, Vector3(0, 0.03, -37.5), mat(C("2aa6c4"), 0.05, 0.12, 0.25))
	for i in 5:
		box(Vector3(R(-8, 8), 0.05, -7.9 - i * 2.4), Vector3(R(14, 26), 0.04, 0.16 + i * 0.04), mat(C("f2fdff"), 0.25))
	palm(Vector3(3.5, 0, -4.6), 4.4, -9)
	palm(Vector3(-6.3, 0, -5.4), 5.0, 10)
	palm(Vector3(5.6, 0, -7), 5.4, -14)
	# lighthouse on a rock, a pier, a parasol
	ball(Vector3(-11, 0, -26), 3.2, mat(C("6d6a78")), Vector3(1.6, 0.6, 1))
	for i in 5:
		cyl(Vector3(-11, 2.4 + i * 1.5, -26), 1.15 - i * 0.13, 1.05 - i * 0.13, 1.5, mat(C("f6f2ea") if i % 2 else C("d8443c")))
	cyl(Vector3(-11, 10.2, -26), 0.6, 0.6, 1.0, mat(C("ffe9a0"), 3.0))
	cyl(Vector3(-11, 11.1, -26), 0.85, 0.05, 0.8, mat(C("d8443c")))
	cyl(Vector3(-4.0, 1.1, -2.8), 0.03, 0.03, 2.2, mat(C("f4efe2")), Vector3(0, 0, 8))
	for i in 8:
		var s := cyl(Vector3(-4.16, 2.2, -2.8), 0.001, 0.001, 0.01, mat(C("fff")))
		s.visible = false
	cyl(Vector3(-4.15, 2.25, -2.8), 1.35, 0.04, 0.5, mat(C("f2603f")), Vector3(0, 0, 8), 8)
	cyl(Vector3(-4.15, 2.29, -2.8), 0.85, 0.03, 0.42, mat(C("fff3dc")), Vector3(0, 0, 8), 8)
	ball(Vector3(-2.9, 0.28, -1.6), 0.28, mat(C("ffd23a"), 0, 0.35))
	bits(18, Vector3(-7, 0.02, -5), Vector3(5, 0.03, 1.6), 0.03, 0.07, ["fff6e8", "f3a6a0", "c9b48c"])


func _p_winter_lights() -> void:
	sky("0d1a3e", "27468a", "8fa9d8", 0.9, "dfe9ff", Vector3(-0.45, 0.34, -1), 0.045, 0.25, 0.5)
	sun("cfdcff", 0.95, Vector3(-40, -30, 0))
	haze("5f7fc0", 0.018)
	ground("e6eefc", "b9c9ea", 0, 1, "8fa6d8", 0.1, 26)
	hills("9db2e0", -46, 0.9)
	for i in 16:
		pine(Vector3(R(-17, 15), 0, R(-26, -9)), R(3.2, 6.5), "1f4a46", "dfe9fb")
	pine(Vector3(3.9, 0, -4.4), 4.6, "1c5a42")
	for i in 46:
		var t := R(0.12, 0.95)
		var a := R(0, TAU)
		var r := 4.6 * 0.31 * (1.0 - t) + 0.12
		ball(Vector3(3.9 + cos(a) * r, t * 4.4 + 0.3, -4.4 + sin(a) * r), 0.055, mat(C(["ffd66b", "ff6b5c", "7fe3ff", "ffd66b"][i % 4]), 3.5))
	ball(Vector3(3.9, 4.85, -4.4), 0.16, mat(C("ffe9a0"), 5))
	lamp(Vector3(3.4, 2, -3.2), "ffc46b", 3, 6)
	# cabins with lit windows
	for h in [[-7.2, -9.5, 1.0], [-12.5, -14.0, 1.2], [9.0, -12.0, 1.1]]:
		var s: float = h[2]
		var at := Vector3(h[0], 0, h[1])
		box(at + Vector3(0, 1.1 * s, 0), Vector3(3.6, 2.2, 2.6) * s, mat(C("5a3a2c")))
		for k in [-1, 1]:
			box(at + Vector3(k * 0.98 * s, 2.75 * s, 0), Vector3(2.5, 0.3, 3.1) * s, mat(C("eef3ff")), Vector3(0, 0, -k * 35))
		for k in [-0.95, 0.95]:
			box(at + Vector3(k * s, 1.2 * s, 1.32 * s), Vector3(0.75, 0.8, 0.05) * s, mat(C("ffcf70"), 2.6))
		lamp(at + Vector3(0, 1.3, 2.4), "ffb050", 4, 6)
	for x in [-4.9, -2.6]:
		cyl(Vector3(x, 1.35, -3.4), 0.05, 0.04, 2.7, mat(C("1d2233")))
		box(Vector3(x, 2.8, -3.4), Vector3(0.28, 0.4, 0.28), mat(C("ffd98a"), 3))
		cyl(Vector3(x, 3.1, -3.4), 0.26, 0.02, 0.2, mat(C("e8f0ff")), Vector3.ZERO, 4)
		lamp(Vector3(x, 2.7, -3), "ffc46b", 2.5, 5)
	bulbs(Vector3(-4.9, 2.75, -3.4), Vector3(-2.6, 2.75, -3.4), 10, 0.16, ["ff6b5c", "ffd66b", "7fe3ff", "6bf08a"], 0.045, 4)
	bits(150, Vector3(-7, 0.1, -9), Vector3(5, 5, 2.5), 0.012, 0.035, ["ffffff"], 0.9)


func _p_toy_shop() -> void:
	sky("3a2038", "6a3550", "b06a5a")
	sun("ffe6c4", 1.3, Vector3(-45, -32, 0))
	ground("c98a52", "a8693a", 1, 0.55, "7a4630", 0.45, 24)
	box(Vector3(0, 4, -10.5), Vector3(40, 8, 0.3), mat(C("2f6f8c")))
	for i in 30:
		box(Vector3(-20 + i * 1.35, 4, -10.32), Vector3(0.5, 8, 0.02), mat(C("3b83a3")))
	# shelves with toys
	for s in 3:
		var y := 1.5 + s * 1.45
		box(Vector3(-4, y, -9.6), Vector3(20, 0.14, 1.3), mat(C("8a5230")))
		for i in 13:
			var x := -13 + i * 1.5 + R(-0.2, 0.2)
			var c := C(["e8463c", "ffc23a", "3fb36a", "3a8ee0", "b36ad8", "ff8a3c"][rng.randi() % 6])
			var k := rng.randi() % 5
			if k == 0:
				ball(Vector3(x, y + 0.47, -9.5), 0.4, mat(c, 0, 0.3))
			elif k == 1:
				box(Vector3(x, y + 0.42, -9.5), Vector3(0.7, 0.7, 0.7), mat(c), Vector3(0, R(-25, 25), 0))
			elif k == 2:
				cyl(Vector3(x, y + 0.5, -9.5), 0.35, 0.05, 0.85, mat(c))
			elif k == 3:
				ball(Vector3(x, y + 0.36, -9.5), 0.33, mat(C("a86a3c")))
				ball(Vector3(x, y + 0.82, -9.5), 0.25, mat(C("b87a48")))
				for q in [-0.2, 0.2]:
					ball(Vector3(x + q, y + 1.02, -9.5), 0.09, mat(C("a86a3c")))
			else:
				for q in 3:
					ring(Vector3(x, y + 0.16 + q * 0.2, -9.5), 0.3 - q * 0.06, 0.1, mat(C(["e8463c", "ffc23a", "3a8ee0"][q])))
	# big blocks up front
	var blocks := [
		[-4.7, 0.55, -3.4, "e8463c", 12],
		[-3.45, 0.55, -3.9, "ffc23a", -8],
		[-4.15, 1.65, -3.6, "3a8ee0", 20],
		[3.5, 0.55, -3.4, "3fb36a", -14],
		[4.7, 0.55, -3.9, "b36ad8", 9],
		[4.1, 1.65, -3.7, "ff8a3c", -4]
	]
	for b in blocks:
		box(Vector3(b[0], b[1], b[2]), Vector3.ONE * 1.1, mat(C(b[3]), 0, 0.45), Vector3(0, b[4], 0))
		var f := box(Vector3(b[0], b[1], b[2]), Vector3(0.8, 0.8, 1.12), mat(C("fff1d6")), Vector3(0, b[4], 0))
		box(Vector3(b[0], b[1], b[2]), Vector3(0.5, 0.5, 1.15), mat(C(b[3])), Vector3(0, b[4], 45))
	ball(Vector3(-2.7, 0.45, -2.2), 0.45, mat(C("e8463c"), 0, 0.25))
	ring(Vector3(-2.7, 0.45, -2.2), 0.44, 0.05, mat(C("fff1d6")), Vector3(70, 0, 20))
	lamp(Vector3(-4, 5, -6), "ffcf8a", 5, 12)
	lamp(Vector3(4, 5, -6), "ffcf8a", 5, 12)
	bulbs(Vector3(-11, 6.4, -7.5), Vector3(9, 6.4, -7.5), 22, 0.8, ["ffe2a0"], 0.09, 3)


func _hall(wall: String, banner: String, trim: String, win: String) -> void:
	for x in [-7.2, -4.6, 4.4, 7.0]:
		for z in [-4.5, -9.0]:
			cyl(Vector3(x, 3.4, z), 0.42, 0.42, 6.8, mat(C(wall)), Vector3.ZERO, 10)
			cyl(Vector3(x, 0.25, z), 0.66, 0.6, 0.5, mat(C(wall).darkened(0.25)), Vector3.ZERO, 10)
			cyl(Vector3(x, 5.9, z), 0.42, 0.72, 0.5, mat(C(wall).lightened(0.1)), Vector3.ZERO, 10)
	box(Vector3(0, 5, -13), Vector3(40, 10, 0.6), mat(C(wall).darkened(0.35)))
	for i in 5:
		var x := -9.2 + i * 4.1
		box(Vector3(x, 4.3, -12.65), Vector3(1.5, 4.0, 0.1), mat(C(win), 1.6))
		cyl(Vector3(x, 6.3, -12.66), 0.75, 0.75, 0.1, mat(C(win), 1.6), Vector3(90, 0, 0))
		box(Vector3(x, 4.6, -12.55), Vector3(0.08, 5, 0.08), mat(C(wall).darkened(0.6)))
		for y in [3.2, 4.4, 5.6]:
			box(Vector3(x, y, -12.55), Vector3(1.5, 0.07, 0.08), mat(C(wall).darkened(0.6)))
		shaft(Vector3(x + 1.0, 2.9, -9.8), 0.8, 1.5, 7.5, win, 0.13, Vector3(38, 0, 12))
	for x in [-5.9, 5.7]:
		box(Vector3(x, 4.2, -4.6), Vector3(1.3, 3.1, 0.05), mat(C(banner)))
		box(Vector3(x, 4.2, -4.57), Vector3(0.9, 2.7, 0.04), mat(C(banner).lightened(0.12)))
		box(Vector3(x, 4.5, -4.54), Vector3(0.45, 0.45, 0.04), mat(C(trim), 0.3, 0.3, 0.6), Vector3(0, 0, 45))
		box(Vector3(x, 5.8, -4.6), Vector3(1.6, 0.08, 0.1), mat(C(trim), 0.2, 0.3, 0.7))


func _p_iron_court() -> void:
	sky("14141f", "2a2634", "4a3a3a")
	sun("ffe2bd", 1.1)
	ground("5c5a66", "474552", 3, 0.9, "26242e", 0.35, 22)
	haze("3a3040", 0.02)
	_hall("837c86", "8e2430", "e0b04a", "ffc98a")
	box(Vector3(0, 0.02, -5), Vector3(2.4, 0.03, 18), mat(C("8e2430")))
	for x in [-1.13, 1.13]:
		box(Vector3(x, 0.03, -5), Vector3(0.1, 0.03, 18), mat(C("e0b04a"), 0.1, 0.4, 0.5))
	for x in [-3.5, 3.2]:
		cyl(Vector3(x, 0.7, -3.0), 0.06, 0.05, 1.4, mat(C("2a2730"), 0, 0.4, 0.7))
		cyl(Vector3(x, 1.45, -3.0), 0.12, 0.32, 0.25, mat(C("2a2730"), 0, 0.4, 0.7))
		for k in 7:
			ball(Vector3(x + R(-0.14, 0.14), 1.62 + k * 0.09, -3.0 + R(-0.1, 0.1)), 0.16 - k * 0.02, mat(C("ff8a2a") if k < 4 else C("ffd070"), 4))
		lamp(Vector3(x, 1.9, -2.6), "ff9a40", 4, 7)
	bits(40, Vector3(-6, 0.5, -6), Vector3(4, 4.5, 2), 0.008, 0.02, ["ffc070"], 3)


func _p_star_court() -> void:
	sky("07061c", "241a5c", "6a3fa8", 1.4, "ffe6a8", Vector3(-0.5, 0.36, -1), 0.11, 0.7, 0.8)
	sun("fff0d0", 1.25)
	ground("20204a", "14142f", 0, 1, "2a1f5c", 0.8, 20)
	for r in [1.7, 2.6, 4.4]:
		ring(Vector3(0, 0.01, 0), r, 0.02, mat(C("ffd97a"), 1.6))
	for i in 24:
		var a := i * TAU / 24
		box(Vector3(cos(a) * 3.5, 0.012, sin(a) * 3.5), Vector3(0.5 if i % 2 else 1.1, 0.02, 0.025), mat(C("ffd97a"), 1.4), Vector3(0, -rad_to_deg(a), 0))
	for x in [-6.6, -4.2, 3.6, 6.0]:
		cyl(Vector3(x, 2.6, -5), 0.3, 0.26, 5.2, mat(C("e8e2f4"), 0, 0.3))
		cyl(Vector3(x, 0.15, -5), 0.5, 0.46, 0.3, mat(C("ffd97a"), 0.1, 0.3, 0.8))
		cyl(Vector3(x, 5.1, -5), 0.28, 0.5, 0.35, mat(C("ffd97a"), 0.1, 0.3, 0.8))
		ball(Vector3(x, 5.6, -5), 0.24, mat(C("fff0c0"), 3))
	ring(Vector3(-0.3, 3.2, -9), 3.9, 0.07, mat(C("ffd97a"), 0.8, 0.3, 0.8), Vector3(82, 0, 14))
	ring(Vector3(-0.3, 3.2, -9), 3.3, 0.05, mat(C("ffd97a"), 0.8, 0.3, 0.8), Vector3(64, 0, -24))
	ring(Vector3(-0.3, 3.2, -9), 2.7, 0.05, mat(C("ffd97a"), 0.8, 0.3, 0.8), Vector3(100, 0, 40))
	ball(Vector3(-0.3, 3.2, -9), 0.9, mat(C("ffc76a"), 2.2))
	ball(Vector3(-3.6, 4.9, -9), 0.4, mat(C("7fb0ff"), 0.3))
	ball(Vector3(2.7, 1.5, -8.6), 0.3, mat(C("ff8a6a"), 0.3))
	ball(Vector3(-9, 5.6, -18), 1.8, mat(C("b58af0"), 0.1))
	ring(Vector3(-9, 5.6, -18), 2.9, 0.25, mat(C("e0c8ff"), 0.3), Vector3(20, 0, 24))
	lamp(Vector3(0, 3.5, -7), "ffcf80", 5, 10)
	bits(70, Vector3(-7, 0.2, -8), Vector3(5, 5, 2), 0.008, 0.025, ["ffe9b0", "cfd8ff"], 3)


func _p_lantern_night() -> void:
	sky("150f33", "4a2a5e", "d8704a", 0.8, "ffe0a8", Vector3(0.1, 0.3, -1), 0.085, 0.5, 0.9)
	sun("ffd9ae", 1.05)
	ground("4a3f4a", "352c3a", 3, 0.7, "5a3040", 0.55, 22)
	haze("7a3f58", 0.015)
	for x in [-6.9, 6.4]:
		for z in [-5, -10, -16]:
			var at := Vector3(x * (1.0 + absf(z) * 0.03), 0, z)
			box(at + Vector3(0, 1.5, 0), Vector3(3.4, 3, 3.4), mat(C("4a2430")))
			box(at + Vector3(0, 1.4, 1.72), Vector3(2.4, 1.9, 0.05), mat(C("ffb860"), 1.5))
			for k in 5:
				box(at + Vector3(-1.0 + k * 0.5, 1.4, 1.77), Vector3(0.06, 1.9, 0.05), mat(C("3a1a22")))
			for t in 2:
				cyl(at + Vector3(0, 3.3 + t * 1.5, 0), 3.3 - t * 0.9, 1.5 - t * 0.6, 0.75, mat(C("2b3350")), Vector3(0, 45, 0), 4)
			box(at + Vector3(0, 4.1, 0), Vector3(2.2, 0.9, 2.2), mat(C("6a2c34")))
	# gate
	for x in [-2.9, 2.5]:
		cyl(Vector3(x, 2.1, -6.4), 0.2, 0.17, 4.2, mat(C("c8382c"), 0, 0.45))
	box(Vector3(-0.2, 4.25, -6.4), Vector3(7.4, 0.3, 0.42), mat(C("c8382c"), 0, 0.45))
	box(Vector3(-0.2, 4.5, -6.4), Vector3(7.9, 0.16, 0.6), mat(C("2a2030")))
	box(Vector3(-0.2, 3.5, -6.4), Vector3(6.2, 0.22, 0.26), mat(C("c8382c"), 0, 0.45))
	for i in 26:
		var p := Vector3(R(-7.5, 6), R(2.6, 7.5), R(-15, -3.4))
		if absf(p.x) < 1.3 and p.z > -5:
			continue
		ball(p, 0.26, mat(C(["ff9a3c", "ff6a3c", "ffc35a"][i % 3]), 2.2), Vector3(1, 1.2, 1))
		cyl(p + Vector3(0, 0.3, 0), 0.1, 0.1, 0.06, mat(C("3a1a22")))
		cyl(p - Vector3(0, 0.45, 0), 0.02, 0.03, 0.25, mat(C("ffc35a")))
	for p in [Vector3(-3.6, 1.5, -2.9), Vector3(3.2, 1.5, -2.9)]:
		cyl(p - Vector3(0, 0.75, 0), 0.16, 0.12, 1.5, mat(C("77707c")))
		box(p + Vector3(0, 0.15, 0), Vector3(0.42, 0.36, 0.42), mat(C("ffca70"), 2.6))
		cyl(p + Vector3(0, 0.45, 0), 0.52, 0.08, 0.26, mat(C("77707c")), Vector3(0, 45, 0), 4)
		lamp(p + Vector3(0, 0.3, 0.6), "ff9a4a", 3, 5)
	pumpkins([Vector3(-2.75, 0.3, -2.0), Vector3(-3.3, 0.2, -1.6), Vector3(2.5, 0.26, -2.1)])
	bits(30, Vector3(-6, 0.3, -5), Vector3(4.5, 4.6, 2.2), 0.05, 0.09, ["ff9a4a", "d8603a"], 0.1, true)


func _p_dust_line() -> void:
	sky("3a5a8a", "f0a05a", "ffd890", 0, "fff0c0", Vector3(-0.28, 0.1, -1), 0.075, 0.45, 1.0)
	sun("ffdca6", 1.5, Vector3(-28, -45, 0))
	ground("d8965a", "b8703e", 4, 1.6, "e8a868", 0.02, 34)
	haze("f0b070", 0.012)
	for m in [[-15, -40, 5, 9], [-6, -52, 7, 11], [12, -44, 6, 10], [22, -50, 8, 13], [-28, -48, 8, 12]]:
		cyl(Vector3(m[0], m[3] * 0.3, m[1]), m[2] * 1.3, m[2] * 0.9, m[3] * 0.6, mat(C("a8543a")), Vector3.ZERO, 9)
		cyl(Vector3(m[0], m[3] * 0.75, m[1]), m[2] * 0.85, m[2] * 0.75, m[3] * 0.35, mat(C("c46a44")), Vector3.ZERO, 9)
	for c in [[-4.6, -3.8, 2.6], [3.9, -5.0, 3.4], [-8.5, -10, 3.6], [7.6, -9, 2.8]]:
		var at := Vector3(c[0], 0, c[1])
		var h: float = c[2]
		var g := mat(C("4f8a52"))
		cyl(at + Vector3(0, h * 0.5, 0), 0.2, 0.19, h, g, Vector3.ZERO, 10)
		ball(at + Vector3(0, h, 0), 0.19, g)
		for k in [-1, 1]:
			var y := h * (0.5 if k < 0 else 0.62)
			cyl(at + Vector3(k * 0.35, y, 0), 0.12, 0.12, 0.5, g, Vector3(0, 0, 90), 8)
			cyl(at + Vector3(k * 0.6, y + 0.4, 0), 0.13, 0.12, 0.8, g, Vector3.ZERO, 8)
			ball(at + Vector3(k * 0.6, y + 0.8, 0), 0.12, g)
			ball(at + Vector3(k * 0.6, y, 0), 0.13, g)
	# town front
	for i in 5:
		var x := -13.5 + i * 3.1
		var h := R(2.8, 4.2)
		var c := C(["a8663c", "8a4f34", "c08a54", "96583a", "b0744a"][i])
		box(Vector3(x, h * 0.5, -15), Vector3(2.9, h, 2.6), mat(c))
		box(Vector3(x, h + 0.3, -13.7), Vector3(2.9, 1.2, 0.1), mat(c.lightened(0.12)))
		box(Vector3(x, 1.7, -13.1), Vector3(2.9, 0.1, 1.4), mat(C("6a3a26")))
		for k in [-0.7, 0.7]:
			box(Vector3(x + k, 2.5, -13.66), Vector3(0.55, 0.7, 0.06), mat(C("ffce80"), 1.0))
	for x in [-5.6, -4.2, -2.8]:
		cyl(Vector3(x, 0.5, -2.6), 0.06, 0.05, 1.0, mat(C("7a4a2e")), Vector3.ZERO, 8)
	for y in [0.45, 0.82]:
		box(Vector3(-4.2, y, -2.6), Vector3(3.1, 0.07, 0.07), mat(C("8a5636")), Vector3(0, 0, 1.5))
	for k in [[3.1, 0, -3.1], [3.9, 0, -2.9]]:
		cyl(Vector3(k[0], 0.48, k[2]), 0.34, 0.34, 0.96, mat(C("8a5230")), Vector3.ZERO, 14)
		for y in [0.2, 0.76]:
			ring(Vector3(k[0], y, k[2]), 0.34, 0.025, mat(C("3a3036"), 0, 0.4, 0.8))
	bits(60, Vector3(-7, 0.1, -7), Vector3(5, 2.5, 2), 0.008, 0.02, ["ffe0a0"], 0.6)


func _p_garden_party() -> void:
	sky("4a8ad0", "a8dcf0", "fdf3cf", 0, "fffbe0", Vector3(-0.4, 0.3, -1), 0.05, 0.8)
	sun("fff6dc", 1.45, Vector3(-46, -34, 0))
	ground("7cc25a", "5aa348", 0, 1, "8cc870", 0.02, 30)
	hills("6fb45a", -40, 0.9)
	hills("8cc874", -54, 1.3)
	for i in 9:
		var at := Vector3(R(-15, 13), 0, R(-22, -10))
		cyl(at + Vector3(0, 1, 0), 0.16, 0.12, 2, mat(C("7a5638")))
		for k in 5:
			ball(at + Vector3(R(-0.7, 0.7), R(2.2, 3.3), R(-0.6, 0.6)), R(0.7, 1.1), mat(C(["f4a6c4", "ffc3d8", "6ab35a", "82c46a"][(i + k) % 4 if i % 2 else 2 + (k % 2)])))
	# arch of flowers and hedges
	for i in 40:
		var a := PI * i / 39.0
		var p := Vector3(-0.1 + cos(a) * 2.35, 1.35 + sin(a) * 2.0, -4.2)
		if i < 1:
			p.y = 1.3
		ball(p + Vector3(R(-0.1, 0.1), R(-0.1, 0.1), R(-0.1, 0.1)), R(0.16, 0.26), mat(C(["5aa348", "4a9340"][i % 2])))
		ball(p + Vector3(R(-0.2, 0.2), R(-0.2, 0.2), 0.2), R(0.08, 0.14), mat(C(["ff7aa8", "ffffff", "ffd25a", "ff9a6a"][i % 4])))
	for x in [-2.45, 2.25]:
		for y in 8:
			ball(Vector3(x + R(-0.08, 0.08), y * 0.19, -4.2), 0.22, mat(C("4a9340")))
	for s in [-1, 1]:
		for i in 10:
			ball(Vector3(-0.1 + s * (3.2 + i * 0.62), 0.45, -4.5 - i * 0.16), 0.58, mat(C("3f8a3c").lightened(R(0, 0.12))))
	for i in 150:
		var p := Vector3(R(-7.5, 6.5), R(0.12, 0.34), R(-5, 1.5))
		if absf(p.x) < 1.2 and p.z > -3:
			continue
		ball(p, R(0.05, 0.1), mat(C(["ff7aa8", "ffffff", "ffd25a", "b58af0", "ff9a6a"][i % 5]), 0.05), Vector3(1, 0.6, 1))
		cyl(p * Vector3(1, 0.5, 1), 0.012, 0.012, p.y, mat(C("4a9340")), Vector3.ZERO, 5)
	for i in 7:
		var z := 1.2 - i * 0.95
		cyl(Vector3(R(-0.25, 0.25), 0.02, z), 0.55, 0.5, 0.06, mat(C("d8cfc0").darkened(R(0, 0.12))), Vector3.ZERO, 11)
	bits(26, Vector3(-6, 0.8, -4), Vector3(4.5, 4, 2), 0.04, 0.07, ["ffc3d8", "ffffff"], 0.1, true)


func _p_monster_matinee() -> void:
	sky("0a0a1e", "2a1f4e", "4f7a5a", 0.6, "e8f4d0", Vector3(-0.3, 0.33, -1), 0.12, 0.7, 0.8)
	sun("cfe0ff", 0.95)
	ground("2c3a34", "1d2628", 0, 1, "3a5a4c", 0.05, 24)
	haze("4a7a62", 0.016)
	# manor on the hill
	ball(Vector3(-5.6, -4.6, -22), 7, mat(C("1a2226")), Vector3(1.7, 1, 1))
	var d := mat(C("191a2a"))
	for t in [[-5.6, 4.4, 3.0, 4.2], [-8.0, 4.0, 1.5, 5.4], [-3.4, 4.0, 1.4, 4.6], [-6.6, 5.8, 1.2, 5.6]]:
		box(Vector3(t[0], t[1], -21), Vector3(t[2], t[3], 2), d)
		cyl(Vector3(t[0], t[1] + t[3] * 0.5 + 1.0, -21), t[2] * 0.82, 0.02, 2.0, mat(C("241f38")), Vector3(0, 45, 0), 4)
		for y in 3:
			box(Vector3(t[0], t[1] - 1.0 + y * 1.2, -19.95), Vector3(0.34, 0.6, 0.05), mat(C("ffd060"), 2.4))
	# bare trees
	for x in [-6.4, 4.6, 7.4, -10]:
		var z := R(-8, -5)
		var b := mat(C("15141f"))
		cyl(Vector3(x, 1.7, z), 0.24, 0.1, 3.4, b, Vector3(0, 0, R(-6, 6)), 8)
		for k in 9:
			var a := R(-70, 70)
			var h := R(1.7, 3.3)
			var l := R(0.8, 1.7)
			cyl(Vector3(x - sin(deg_to_rad(a)) * l * 0.5, h + cos(deg_to_rad(a)) * l * 0.5, z + R(-0.2, 0.2)), 0.06, 0.015, l, b, Vector3(R(-20, 20), 0, a), 6)
	for g in [[-4.4, -2.6, 8], [-3.2, -4.4, -6], [3.3, -3.2, -9], [4.7, -2.2, 6], [-5.9, -4.2, -4]]:
		var q := Vector3(g[0], 0, g[1])
		box(q + Vector3(0, 0.45, 0), Vector3(0.72, 0.9, 0.18), mat(C("6a7480")), Vector3(0, g[2] * 2, g[2]))
		cyl(q + Vector3(-g[2] * 0.0155, 0.9, 0), 0.36, 0.36, 0.18, mat(C("6a7480")), Vector3(90, g[2] * 2, 0))
	pumpkins([Vector3(-2.6, 0.3, -1.6), Vector3(2.5, 0.24, -1.9), Vector3(3.05, 0.17, -1.3)])
	for i in 9:
		var b2 := Vector3(R(-9, 3), R(4.5, 8), -15)
		for s in [-1, 1]:
			box(b2 + Vector3(s * 0.22, 0, 0), Vector3(0.5, 0.04, 0.16), mat(C("0c0b16")), Vector3(0, 0, s * 24))


func _p_midway() -> void:
	sky("1a1040", "6a2a78", "f07a6a", 0.5)
	sun("ffe0c8", 1.15)
	ground("b08058", "8f6244", 1, 0.6, "6a3850", 0.25, 26)
	haze("7a3a78", 0.012)
	var hub := Vector3(-7.4, 6.2, -19)
	for r in [5.0, 4.5]:
		ring(hub, r, 0.07, mat(C("ffd0e0"), 0.5), Vector3(90, 0, 0))
	for i in 12:
		var a := i * TAU / 12
		var q := hub + Vector3(cos(a), sin(a), 0) * 5.0
		box(hub + Vector3(cos(a), sin(a), 0) * 2.5, Vector3(5, 0.07, 0.07), mat(C("ffb0d0"), 0.4), Vector3(0, 0, rad_to_deg(a)))
		ball(q - Vector3(0, 0.55, -0.2), 0.45, mat(C(["ff5a6a", "ffd24a", "5ac8f0", "7adf8a"][i % 4]), 0.5))
		for k in 5:
			ball(hub + Vector3(cos(a + k * 0.105), sin(a + k * 0.105), 0.02) * 5.0, 0.09, mat(C("fff0b0"), 4))
	for s in [-1, 1]:
		cyl(hub + Vector3(s * 1.8, -3.1, -0.3), 0.18, 0.14, 7.2, mat(C("e8e0f0")), Vector3(0, 0, s * 30))
	# striped tents
	for t in [[5.6, -9.5, 2.6], [-3.4, -13, 2.4], [11, -15, 3.2]]:
		var at := Vector3(t[0], 0, t[1])
		var R0: float = t[2]
		for i in 16:
			var a := i * TAU / 16
			var c := mat(C("f5ead8") if i % 2 else C("d8344a"))
			box(at + Vector3(cos(a) * R0 * 0.97, 1.2, sin(a) * R0 * 0.97), Vector3(0.08, 2.4, R0 * 0.41), c, Vector3(0, -rad_to_deg(a), 0))
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 16:
			var a := i * TAU / 16 - TAU / 32
			var b := a + TAU / 16
			st.set_color(C("f5ead8") if i % 2 else C("d8344a"))
			for p in [Vector3(0, 1.9, 0), Vector3(cos(a) * R0 * 1.12, 0, sin(a) * R0 * 1.12), Vector3(cos(b) * R0 * 1.12, 0, sin(b) * R0 * 1.12)]:
				st.add_vertex(p)
		st.generate_normals()
		var mm := mat(C("ffffff"))
		mm.vertex_color_use_as_albedo = true
		mm.vertex_color_is_srgb = true
		mm.cull_mode = BaseMaterial3D.CULL_DISABLED
		add(st.commit(), at + Vector3(0, 2.4, 0), mm)
		ball(at + Vector3(0, 4.4, 0), 0.16, mat(C("ffd24a"), 2))
		lamp(at + Vector3(0, 1.6, 3.4), "ffb070", 3, 5)
	# booth
	box(Vector3(-4.5, 0.5, -3.6), Vector3(2.3, 1, 0.8), mat(C("d8344a")))
	for i in 6:
		box(Vector3(-5.45 + i * 0.38, 0.5, -3.19), Vector3(0.19, 1, 0.03), mat(C("f5ead8")))
	for x in [-5.55, -3.45]:
		cyl(Vector3(x, 1.5, -3.6), 0.05, 0.05, 3, mat(C("f5ead8")))
	for i in 7:
		box(Vector3(-5.5 + i * 0.335, 2.9, -3.3), Vector3(0.335, 0.06, 1.2), mat(C("d8344a") if i % 2 else C("f5ead8")), Vector3(22, 0, 0))
	for i in 5:
		ball(Vector3(-5.2 + i * 0.35, 2.1, -3.8), 0.17, mat(C(["ffd24a", "5ac8f0", "7adf8a", "ff8ab0", "b58af0"][i])))
	for i in 6:
		var q := Vector3(3.3 + R(-0.35, 0.35), 2.3 + R(-0.4, 0.5), -2.6 + R(-0.2, 0.2))
		ball(q, 0.24, mat(C(["ff5a6a", "ffd24a", "5ac8f0", "7adf8a", "b58af0", "ff8ab0"][i]), 0.1, 0.2), Vector3(1, 1.2, 1))
		var l := Vector3(3.3, 0.3, -2.6)
		var mid := (q + l) * 0.5
		var w := box(mid, Vector3(0.01, 0.01, q.distance_to(l)), mat(C("fff")))
		w.look_at_from_position(mid, q)
	box(Vector3(3.3, 0.16, -2.6), Vector3(0.3, 0.32, 0.3), mat(C("ffd24a")))
	bulbs(Vector3(-9, 5.2, -5), Vector3(-0.5, 4.9, -5.5), 18, 0.55, ["fff0b0", "ff8a9a", "8ae0ff"], 0.06, 4)
	bulbs(Vector3(-0.5, 4.9, -5.5), Vector3(8, 5.2, -5), 18, 0.55, ["fff0b0", "ff8a9a", "8ae0ff"], 0.06, 4)
	lamp(Vector3(-4.5, 2, -2.4), "ffc080", 2, 4)


func _p_loud_hours() -> void:
	sky("080612", "1a0e30", "3a1456")
	sun("ffd8f0", 1.0)
	ground("1c1628", "120e1c", 2, 1.0, "2a1040", 0.85, 18)
	haze("3a1a5c", 0.02)
	box(Vector3(0, 4.3, -9), Vector3(15, 6.4, 0.3), mat(C("0e0a18")))
	for x in 22:
		for y in 9:
			var v := 0.5 + 0.5 * sin(x * 0.6) * cos(y * 0.7 + x * 0.25)
			var c := C("ff2a8a").lerp(C("2ad8ff"), v)
			if rng.randf() < 0.9:
				box(Vector3(-7 + x * 0.667, 1.5 + y * 0.66, -8.8), Vector3(0.52, 0.52, 0.06), mat(c, 0.5 + 1.8 * v * rng.randf()))
	for s in [-1, 1]:
		for k in 3:
			var at := Vector3(s * 4.3 - 0.25, 0.75 + k * 1.45, -4.4)
			box(at, Vector3(1.7, 1.4, 1.1), mat(C("16131f"), 0, 0.5))
			for q in [-0.4, 0.4]:
				cyl(at + Vector3(q, 0, 0.57), 0.32, 0.32, 0.06, mat(C("2c2838"), 0, 0.4), Vector3(90, 0, 0))
				ball(at + Vector3(q, 0, 0.58), 0.12, mat(C("8a84a0"), 0, 0.3))
				ring(at + Vector3(q, 0, 0.6), 0.33, 0.018, mat(C("ff2a8a") if k % 2 else C("2ad8ff"), 3), Vector3(90, 0, 0))
	for i in 7:
		shaft(Vector3(-6 + i * 2.0, 3.6, -5.5), 0.08, 1.1, 7.4, ["ff2a8a", "2ad8ff", "b04aff"][i % 3], 0.55, Vector3(8, 0, (i - 3) * 9))
		box(Vector3(-6 + i * 2.0, 7.1, -5.5), Vector3(0.4, 0.4, 0.4), mat(C("fff"), 2))
	box(Vector3(0, 7.3, -5.5), Vector3(18, 0.12, 0.12), mat(C("4a4460"), 0, 0.3, 0.8))
	lamp(Vector3(-3.5, 2.5, -2), "ff2a8a", 5, 6)
	lamp(Vector3(3.2, 2.5, -2), "2ad8ff", 5, 6)
	for i in 30:
		var x := R(-8, 6.5)
		ball(Vector3(x, -0.1, 3.1), 0.01, mat(C("000")))
	bits(90, Vector3(-7, 0.3, -6), Vector3(5, 5, 2), 0.03, 0.055, ["ff5aa8", "5ae0ff", "ffe05a", "b58af0"], 0.8, true)


func _p_order_up() -> void:
	sky("2a1216", "5a2420", "a8502c")
	sun("fff0da", 1.3)
	ground("f2e6d4", "b8322c", 2, 0.8, "7a2a24", 0.6, 20)
	box(Vector3(0, 4, -8), Vector3(30, 8, 0.3), mat(C("f0dcc0")))
	for x in 44:
		for y in 4:
			box(Vector3(-13 + x * 0.6, 2.9 + y * 0.42, -7.83), Vector3(0.56, 0.38, 0.03), mat(C("3fa89a").lightened(R(0, 0.14)), 0, 0.3))
	# counter with stools
	box(Vector3(-3, 0.6, -4.4), Vector3(8, 1.2, 1), mat(C("c83a30"), 0, 0.4))
	box(Vector3(-3, 1.24, -4.35), Vector3(8.3, 0.12, 1.25), mat(C("f6f0e4"), 0, 0.2))
	for i in 3:
		box(Vector3(-3, 0.3 + i * 0.28, -3.88), Vector3(8, 0.05, 0.04), mat(C("d8dce4"), 0, 0.25, 0.9))
	for i in 5:
		cyl(Vector3(-6.3 + i * 1.5, 0.42, -3.2), 0.06, 0.06, 0.84, mat(C("d8dce4"), 0, 0.25, 0.9))
		cyl(Vector3(-6.3 + i * 1.5, 0.03, -3.2), 0.28, 0.2, 0.06, mat(C("d8dce4"), 0, 0.25, 0.9))
		cyl(Vector3(-6.3 + i * 1.5, 0.9, -3.2), 0.32, 0.32, 0.15, mat(C("2aa898"), 0, 0.35))
	# oven with fire
	ball(Vector3(4.6, 1.0, -6), 2.0, mat(C("b06a48")), Vector3(1, 1.1, 1))
	cyl(Vector3(4.6, 4.2, -6.3), 0.45, 0.4, 3.2, mat(C("a05a3c")))
	cyl(Vector3(4.45, 1.35, -4.25), 0.85, 0.85, 0.5, mat(C("2a1410"), 0), Vector3(90, 0, 0))
	cyl(Vector3(4.45, 1.3, -4.1), 0.62, 0.62, 0.3, mat(C("ff7a20"), 3), Vector3(90, 0, 0))
	cyl(Vector3(4.45, 1.15, -4.05), 0.38, 0.38, 0.3, mat(C("ffd060"), 4), Vector3(90, 0, 0))
	lamp(Vector3(4.2, 1.4, -3), "ff8a30", 5, 6)
	for i in 7:
		var x := -6.6 + i * 1.2
		cyl(Vector3(x, 1.34, -4.4), 0.3, 0.34, 0.05, mat(C("ffffff"), 0, 0.3))
		cyl(Vector3(x, 1.4, -4.4), 0.24, 0.2, 0.1, mat(C(["ffb84a", "e8603a", "8ac05a"][i % 3])))
		ball(Vector3(x, 1.5, -4.4), 0.1, mat(C(["d8342c", "ffe08a", "ffffff"][i % 3])))
	for i in 4:
		var x := -6.2 + i * 2.2
		cyl(Vector3(x, 4.0, -4.2), 0.01, 0.01, 2.2, mat(C("201418")))
		cyl(Vector3(x, 2.85, -4.2), 0.42, 0.12, 0.34, mat(C("c83a30"), 0, 0.35))
		ball(Vector3(x, 2.7, -4.2), 0.14, mat(C("ffe6b0"), 5))
		lamp(Vector3(x, 2.4, -3.8), "ffcf90", 2.0, 4)
	box(Vector3(-3.4, 5.6, -7.7), Vector3(5.4, 1.3, 0.1), mat(C("241418")))
	ring(Vector3(-5.4, 5.6, -7.6), 0.42, 0.05, mat(C("ffb030"), 4), Vector3(90, 0, 0))
	for i in 3:
		box(Vector3(-3.3 + i * 0.1, 5.95 - i * 0.36, -7.6), Vector3(2.9 - i * 0.5, 0.09, 0.06), mat(C("ff5a4a"), 4))


func _p_dock() -> void:
	# the home of the basic skins: the ship bay of the Voyager's own faction
	sky("070b18", "1a2748", "3a5a8c", 1.0, "8fc0ff", Vector3(-0.3, 0.2, -1), 0.22, 0.4, 0.5)
	sun("fff0e0", 1.2)
	ground("39435a", "2c3549", 3, 1.5, "1c2538", 0.45, 24)
	haze("24365c", 0.014)
	for x in [-7.6, 7.0]:
		box(Vector3(x, 3.5, -7), Vector3(1.2, 7, 1.2), mat(C("47536e"), 0, 0.45, 0.4))
		box(Vector3(x * 0.91, 3.5, -6.4), Vector3(0.1, 6.2, 0.1), mat(C("4fc3f7"), 3))
		for k in 5:
			box(Vector3(x, 1.0 + k * 1.3, -6.4), Vector3(1.35, 0.18, 0.12), mat(C("2a3550"), 0, 0.4, 0.5))
	box(Vector3(-0.3, 7.2, -7), Vector3(17, 1.2, 1.4), mat(C("47536e"), 0, 0.45, 0.4))
	box(Vector3(-0.3, 6.55, -6.5), Vector3(12.5, 0.08, 0.1), mat(C("4fc3f7"), 3))
	for c in [
		[-5.2, 0.5, -4, 1.0, "5a6886", 6], [-4.0, 0.4, -4.4, 0.8, "c88a3a", -14], [-5.0, 1.35, -4.1, 0.7, "c88a3a", 18], [3.7, 0.55, -4.0, 1.1, "5a6886", -8], [4.9, 0.4, -3.6, 0.8, "5a6886", 12]
	]:
		var s: float = c[3]
		box(Vector3(c[0], c[1], c[2]), Vector3(s * 1.2, s, s), mat(C(c[4]), 0, 0.5, 0.3), Vector3(0, c[5], 0))
		box(Vector3(c[0], c[1], c[2]), Vector3(s * 1.22, s * 0.12, s * 1.02), mat(C("1c2538"), 0, 0.5), Vector3(0, c[5], 0))
		box(Vector3(c[0], c[1] + s * 0.25, c[2]), Vector3(s * 0.35, s * 0.1, s * 1.04), mat(C("7fe3ff"), 2.5), Vector3(0, c[5], 0))
	for i in 9:
		for s in [-1, 1]:
			box(Vector3(s * 1.9, 0.02, 1.5 - i * 1.6), Vector3(0.1, 0.02, 0.7), mat(C("ffc94a"), 1.3))
	lamp(Vector3(-5, 3, -4), "7fc8ff", 3, 7)
	lamp(Vector3(4.6, 3, -4), "7fc8ff", 3, 7)


func _p_myths() -> void:
	sky("2a3a78", "6f8fd0", "ffe2b0", 0, "fff0c8", Vector3(-0.22, 0.17, -1), 0.07, 0.9, 1.0)
	sun("ffeccb", 1.35, Vector3(-36, -40, 0))
	ground("e6ddcc", "cfc2ab", 3, 1.3, "d8c8b0", 0.35, 18)
	haze("c8b8c8", 0.006)
	for x in [-7.4, -5.2, -3.4, 3.0, 4.8, 7.0]:
		var z := -4.0 - absf(absf(x) - 3.2) * 0.2
		cyl(Vector3(x, 0.2, z), 0.62, 0.56, 0.4, mat(C("d8ccb8")))
		cyl(Vector3(x, 2.7, z), 0.38, 0.32, 4.8, mat(C("f2eadc"), 0, 0.5))
		for k in 10:
			var a := k * TAU / 10
			cyl(Vector3(x + cos(a) * 0.34, 2.7, z + sin(a) * 0.34), 0.05, 0.045, 4.7, mat(C("fbf5ea")), Vector3.ZERO, 6)
		box(Vector3(x, 5.2, z), Vector3(1.05, 0.3, 1.05), mat(C("e0b04a"), 0.05, 0.35, 0.7))
	for s in [-1, 1]:
		box(Vector3(s * 5.35 - 0.1, 5.55, -4.4), Vector3(4.9, 0.5, 1.2), mat(C("efe6d6")))
		box(Vector3(s * 5.35 - 0.1, 5.56, -3.78), Vector3(4.9, 0.14, 0.04), mat(C("e0b04a"), 0.1, 0.35, 0.7))
	# peaks and a far temple in the clouds
	for m in [[-13, -38, 7, 11], [-4, -50, 9, 10], [9, -42, 8, 13], [21, -52, 10, 16], [-27, -54, 11, 15]]:
		cyl(Vector3(m[0], m[3] * 0.5 - 5, m[1]), m[2], 0.3, m[3], mat(C("7a86b0")), Vector3(0, R(0, 60), 0), 7)
		cyl(Vector3(m[0], m[3] * 0.86 - 5, m[1]), m[2] * 0.3, 0.3, m[3] * 0.3, mat(C("f6f2f8")), Vector3(0, R(0, 60), 0), 7)
	for i in 46:
		ball(Vector3(R(-26, 22), R(-1.6, 0.5), R(-34, -13)), R(1.4, 2.8), mat(C("fff3ea").darkened(R(0, 0.08)), 0.12), Vector3(1.7, 0.55, 1))
	for x in [-2.5, 2.3]:
		cyl(Vector3(x, 0.6, -2.9), 0.12, 0.16, 1.2, mat(C("b07a30"), 0, 0.35, 0.8))
		cyl(Vector3(x, 1.3, -2.9), 0.2, 0.5, 0.3, mat(C("c8903a"), 0, 0.3, 0.8), Vector3.ZERO, 20)
		for k in 8:
			ball(Vector3(x + R(-0.2, 0.2), 1.48 + k * 0.11, -2.9 + R(-0.14, 0.14)), 0.23 - k * 0.024, mat(C("ff8a2a") if k < 4 else C("ffd070"), 4))
		lamp(Vector3(x, 1.9, -2.4), "ffa040", 3, 5)
	ring(Vector3(0, 0.02, 0), 1.9, 0.03, mat(C("e0b04a"), 0.3, 0.3, 0.8))
	ring(Vector3(0, 0.02, 0), 2.2, 0.015, mat(C("e0b04a"), 0.3, 0.3, 0.8))
	bits(36, Vector3(-6, 0.4, -6), Vector3(4, 4.5, 2), 0.008, 0.02, ["ffe0a0"], 2.5)


func _p_odd_jobs() -> void:
	# A street corner with its works: shops, a crossing, cones and a van's ladder.
	sky("3f86cc", "9fd4ee", "fff0cf", 0, "fff6da", Vector3(-0.4, 0.28, -1), 0.05, 0.6)
	sun("fff2d8", 1.4, Vector3(-42, -36, 0))
	ground("7d8290", "6b707e", 0, 1, "9aa0aa", 0.1, 30)
	box(Vector3(0, 0.06, -7.2), Vector3(40, 0.14, 4.4), mat(C("c9c4ba")))
	for i in 9:
		box(Vector3(-7.6 + i * 1.5, 0.012, -1.6), Vector3(0.8, 0.02, 4.2), mat(C("f6f2e6")))
	var fronts := ["d8694a", "3f8fa8", "e0b04a", "7a9a5a", "b06a8a", "4a6fa8"]
	for i in 6:
		var x := -14.0 + i * 4.6
		var h := R(5.2, 7.6)
		var c := C(fronts[i])
		box(Vector3(x, h * 0.5, -11), Vector3(4.5, h, 3), mat(c))
		box(Vector3(x, h + 0.12, -10.9), Vector3(4.7, 0.3, 3.3), mat(c.darkened(0.3)))
		box(Vector3(x, 1.35, -9.47), Vector3(3.5, 1.9, 0.06), mat(C("bfe4f0"), 0.25, 0.15))
		box(Vector3(x + 1.2, 1.15, -9.43), Vector3(0.9, 2.1, 0.06), mat(c.darkened(0.45)))
		for k in 8:
			box(Vector3(x - 1.75 + k * 0.5, 2.65, -8.95), Vector3(0.5, 0.06, 1.15), mat(C("f8f2e4") if k % 2 else c.lightened(0.15)), Vector3(24, 0, 0))
		for a in [-1.2, 0.0, 1.2]:
			box(Vector3(x + a, 4.1, -9.47), Vector3(0.7, 1.0, 0.06), mat(C("fff0c0"), 0.3))
	for p in [Vector3(-3.3, 0, -2.4), Vector3(-4.3, 0, -3.0), Vector3(2.9, 0, -2.5)]:
		box(p + Vector3(0, 0.04, 0), Vector3(0.62, 0.08, 0.62), mat(C("f0702a")))
		cyl(p + Vector3(0, 0.45, 0), 0.24, 0.05, 0.8, mat(C("f0702a"), 0, 0.4))
		cyl(p + Vector3(0, 0.5, 0), 0.19, 0.13, 0.2, mat(C("fff8ec"), 0.1, 0.4))
	box(Vector3(-5.6, 0.75, -3.4), Vector3(1.9, 0.28, 0.08), mat(C("f6c23a")))
	for k in 5:
		box(Vector3(-6.3 + k * 0.36, 0.75, -3.35), Vector3(0.13, 0.3, 0.03), mat(C("2a2c36")), Vector3(0, 0, 28))
	for x in [-6.4, -4.8]:
		box(Vector3(x, 0.42, -3.4), Vector3(0.09, 0.85, 0.4), mat(C("e8e4da")))
	cyl(Vector3(3.9, 0.45, -3.3), 0.2, 0.2, 0.9, mat(C("d8342c"), 0, 0.35))
	ball(Vector3(3.9, 0.92, -3.3), 0.22, mat(C("d8342c"), 0, 0.35))
	cyl(Vector3(3.9, 0.6, -3.3), 0.09, 0.09, 0.62, mat(C("f0c24a"), 0, 0.35), Vector3(0, 0, 90))
	cyl(Vector3(5.0, 2.2, -4.2), 0.09, 0.07, 4.4, mat(C("3a4256")))
	box(Vector3(5.0, 4.0, -4.15), Vector3(0.5, 1.3, 0.4), mat(C("2a3040")))
	for k in 3:
		ball(Vector3(5.0, 4.42 - k * 0.42, -3.92), 0.15, mat(C(["ff4a3a", "ffc23a", "4ae07a"][k]), [0.2, 0.2, 4.0][k]))
	cyl(Vector3(-7.4, 1.9, -4.8), 0.1, 0.07, 3.8, mat(C("3a4256")))
	ball(Vector3(-7.4, 3.9, -4.8), 0.26, mat(C("fff2cc"), 0.6))
	for i in 7:
		ball(Vector3(-0.5 + i * 0.2, 5.4 + sin(i * 0.9) * 0.1, -28), R(1.2, 2.2), mat(C("ffffff"), 0.15), Vector3(1.6, 0.6, 1))


func _p_ring_road() -> void:
	# The start line of the Grand Prix: grandstands, a checkered arch and tire walls.
	sky("2a3f8a", "e8825a", "ffd28a", 0.1, "fff0c0", Vector3(-0.3, 0.13, -1), 0.07, 0.6, 1.0)
	sun("ffe0b4", 1.4, Vector3(-30, -42, 0))
	ground("4a4c58", "3c3e4a", 0, 1, "8a6a62", 0.15, 34)
	for i in 14:
		for k in 2:
			box(Vector3(-5.6 + i * 0.8, 0.012, -1.9 - k * 0.8), Vector3(0.8, 0.02, 0.8), mat(C("f8f6f0") if (i + k) % 2 else C("16171f")))
	for s in [-1, 1]:
		for i in 16:
			box(Vector3(s * (5.6 + i * 0.02), 0.07, 1.0 - i * 1.3), Vector3(0.5, 0.14, 1.3), mat(C("f6f2ec") if i % 2 else C("d8302c")))
		for i in 12:
			for y in 3:
				cyl(Vector3(s * (4.4 + i * 0.52) - 0.2, 0.15 + y * 0.27, -4.6 - i * 0.55), 0.33, 0.33, 0.25, mat(C("20222a") if (i + y) % 3 else C("e8e4dc"), 0, 0.8))
	for s in [-1, 1]:
		cyl(Vector3(s * 4.7 - 0.3, 2.9, -7.5), 0.16, 0.16, 5.8, mat(C("c8ccd8"), 0, 0.3, 0.7))
	for i in 24:
		for k in 3:
			box(Vector3(-5.2 + i * 0.42, 5.2 + k * 0.42, -7.5), Vector3(0.42, 0.42, 0.3), mat(C("f8f6f0") if (i + k) % 2 else C("16171f")))
	for i in 5:
		ball(Vector3(-1.5 + i * 0.62, 4.75, -7.3), 0.2, mat(C("ff3a2a"), 3.5))
	for s in [-1, 1]:
		for r in 6:
			box(Vector3(s * (10.5 + r * 1.0), 0.9 + r * 0.75, -16), Vector3(1.0, 0.16, 20), mat(C("6a7088")))
			for i in 24:
				ball(Vector3(s * (10.3 + r * 1.0), 1.35 + r * 0.75, -25 + i * 0.84), 0.24, mat(C(["e8463c", "ffc23a", "3a8ee0", "f0ece4", "3fb36a"][rng.randi() % 5])))
		box(Vector3(s * 14.5, 6.9, -16), Vector3(8, 0.2, 21), mat(C("d8302c")), Vector3(0, 0, s * -8))
	for i in 6:
		cyl(Vector3(-8.5 + i * 3.3, 3.9, -15), 0.04, 0.04, 4.0, mat(C("e8e4dc")))
		box(Vector3(-8.0 + i * 3.3, 5.5, -15), Vector3(1.0, 0.6, 0.04), mat(C(["ffc23a", "3a8ee0", "e8463c"][i % 3]), 0.1), Vector3(0, 20, 4))
	hills("7a4a62", -60, 0.7, 9, 11)
	bits(30, Vector3(-7, 0.1, -6), Vector3(5, 3, 2), 0.03, 0.05, ["ffe08a", "ffffff"], 0.3, true)


func _p_game_day() -> void:
	# The middle of a full stadium under its lights.
	sky("0e1c4a", "2f5aa8", "9fc8f0", 0.3)
	sun("f4f8ff", 1.4, Vector3(-48, -30, 0))
	ground("4fa24a", "3f8c3e", 0, 1, "3f8c3e", 0.02, 40)
	for i in 12:
		box(Vector3(0, 0.008, 1.5 - i * 2.4), Vector3(60, 0.01, 1.2), mat(C("5cb356")))
	for z in [-2.2, -9.0]:
		box(Vector3(0, 0.02, z), Vector3(40, 0.02, 0.14), mat(C("fbfbf4"), 0.1))
	ring(Vector3(0, 0.02, 0), 2.6, 0.06, mat(C("fbfbf4"), 0.1))
	for r in 9:
		box(Vector3(0, 1.3 + r * 0.72, -17 - r * 1.0), Vector3(50, 0.72, 1.0), mat(C("3a4a78").darkened(r * 0.04)))
		for i in 62:
			if rng.randf() < 0.86:
				ball(Vector3(-20 + i * 0.66 + R(-0.1, 0.1), 1.95 + r * 0.72, -16.8 - r * 1.0), 0.24, mat(C(["e8463c", "ffc23a", "3a8ee0", "f4f0e8", "3fb36a", "f08ab0"][rng.randi() % 6])))
	box(Vector3(0, 0.55, -15.9), Vector3(50, 1.1, 0.2), mat(C("1c2a5a")))
	for i in 12:
		box(Vector3(-16.5 + i * 3.0, 0.55, -15.78), Vector3(2.5, 0.7, 0.04), mat(C(["4fc3f7", "ffc23a", "ff6a5a"][i % 3]), 0.6))
	box(Vector3(-4.6, 8.9, -24), Vector3(7.6, 3.0, 0.5), mat(C("141a30")))
	for s in [-1, 1]:
		box(Vector3(-4.6 + s * 1.8, 8.9, -23.7), Vector3(2.7, 2.1, 0.06), mat(C("ffb83a") if s > 0 else C("4fc3f7"), 1.6))
	for s in [-1, 1]:
		cyl(Vector3(s * 9.5, 5.5, -20), 0.22, 0.16, 11, mat(C("c8ccd8"), 0, 0.3, 0.6))
		for x in 4:
			for y in 3:
				ball(Vector3(s * 9.5 - 1.2 + x * 0.8, 10.4 + y * 0.7, -19.7), 0.28, mat(C("ffffff"), 5))
		shaft(Vector3(s * 6.5, 6.2, -15), 0.5, 3.2, 11, "cfe4ff", 0.1, Vector3(18, 0, s * -28))
	for s in [-1, 1]:
		var p := Vector3(s * 4.2 - 0.3, 0, -5.2)
		cyl(p + Vector3(0, 2.1, 0), 0.07, 0.07, 4.2, mat(C("ffd23a"), 0, 0.3))
		box(p + Vector3(s * 0.45, 3.8, 0), Vector3(0.9, 0.6, 0.04), mat(C("ff6a5a")))
	bits(110, Vector3(-7, 0.3, -9), Vector3(5, 5, 2), 0.03, 0.06, ["ffd23a", "4fc3f7", "ff6a5a", "ffffff"], 0.3, true)


func _p_night_heist() -> void:
	# A rooftop above the city, a skylight open and the searchlights out.
	sky("060818", "141c48", "3a3a78", 1.1, "eaf0ff", Vector3(-0.42, 0.34, -1), 0.1, 0.35, 0.7)
	sun("bcd0ff", 1.0, Vector3(-38, -34, 0))
	ground("2c3146", "242839", 3, 1.1, "1a2040", 0.5, 16)
	haze("2a3470", 0.012)
	for z: float in [-34.0, -26.0, -19.0]:
		for i in 15:
			var w := R(2.0, 3.4)
			var h := R(4.0, 9.5) * (-z / 26.0)
			var x := -24.0 + i * 3.3 + R(-0.6, 0.6)
			var d := Vector3(x, h * 0.5 - 5.5, z)
			box(d, Vector3(w, h, 2.4), mat(C("141a36").lightened((z + 34.0) * -0.002 + 0.05)))
			for a in int(w / 0.5):
				for b in int(h / 0.75):
					if rng.randf() < 0.36:
						box(Vector3(x - w * 0.5 + 0.35 + a * 0.5, h - 5.9 - b * 0.75, z + 1.22), Vector3(0.24, 0.36, 0.03), mat(C(["ffd98a", "ffc060", "9fd8ff"][rng.randi() % 3]), 1.7))
	box(Vector3(0, 0.4, -7.6), Vector3(40, 0.8, 0.5), mat(C("3c4460")))
	box(Vector3(0, 0.84, -7.6), Vector3(40, 0.1, 0.7), mat(C("56607e")))
	# the skylight, lit from inside
	box(Vector3(-4.4, 0.2, -3.6), Vector3(3.0, 0.4, 2.2), mat(C("4a5372")))
	box(Vector3(-4.4, 0.43, -3.6), Vector3(2.7, 0.06, 1.9), mat(C("ffd890"), 1.8))
	for k in [-0.7, 0.0, 0.7]:
		box(Vector3(-4.4 + k, 0.48, -3.6), Vector3(0.07, 0.07, 2.0), mat(C("2a3048")))
	shaft(Vector3(-4.4, 2.2, -3.6), 1.9, 1.1, 3.8, "ffd890", 0.16)
	lamp(Vector3(-4.4, 1.2, -2.6), "ffd080", 3, 5)
	# water tower, vents, a neon sign
	for a in [-0.7, 0.7]:
		for b in [-0.6, 0.6]:
			cyl(Vector3(5.2 + a, 1.1, -6 + b), 0.07, 0.07, 2.2, mat(C("3a3048")))
	cyl(Vector3(5.2, 3.2, -6), 1.1, 1.1, 2.1, mat(C("6a4a42")), Vector3.ZERO, 16)
	cyl(Vector3(5.2, 4.6, -6), 1.25, 0.05, 0.8, mat(C("3c3450")), Vector3.ZERO, 16)
	for y in [2.5, 3.3, 4.0]:
		ring(Vector3(5.2, y, -6), 1.11, 0.03, mat(C("2a2438"), 0, 0.4, 0.7))
	box(Vector3(3.2, 0.45, -3.2), Vector3(1.1, 0.9, 0.9), mat(C("56607e"), 0, 0.45, 0.4))
	for k in 5:
		box(Vector3(3.2, 0.18 + k * 0.14, -2.73), Vector3(0.9, 0.05, 0.04), mat(C("2a3048")))
	for x in [-9.6, -7.2]:
		cyl(Vector3(x, 1.6, -8.2), 0.06, 0.06, 3.2, mat(C("2a3048")))
	box(Vector3(-8.4, 3.1, -8.2), Vector3(3.4, 1.5, 0.16), mat(C("10142a")))
	for k in 2:
		box(Vector3(-8.4, 3.1 + 0.66 * (1 - 2 * k), -8.08), Vector3(3.2, 0.06, 0.05), mat(C("ff3a9a"), 4))
	for k in 3:
		box(Vector3(-9.3 + k * 0.9, 3.1, -8.08), Vector3(0.5, 0.5, 0.05), mat(C("3ad8ff"), 3), Vector3(0, 0, 45))
	lamp(Vector3(-7.6, 2.4, -6), "ff3a9a", 4, 6)
	for s in [[-9, -30, 24], [3, -34, -20], [10, -28, -30]]:
		shaft(Vector3(s[0], 6.5, s[1]), 2.0, 0.2, 20, "bcd4ff", 0.2, Vector3(0, 0, s[2]))


func _p_storybook() -> void:
	# The pages of an open book, with the tale standing up out of them.
	sky("2a1f5e", "7a5ab8", "ffc8a8", 0.7, "fff0c8", Vector3(-0.35, 0.3, -1), 0.1, 0.8, 0.9)
	sun("fff0d8", 1.3, Vector3(-42, -36, 0))
	ground("f6ead0", "ecdcb8", 0, 1, "d8b8b0", 0.05, 24)
	haze("c89ac0", 0.008)
	box(Vector3(-0.1, 0.015, -8), Vector3(0.09, 0.03, 30), mat(C("b89a78")))
	for s in [-1, 1]:
		for i in 9:
			box(Vector3(s * (2.5 + (i % 3) * 0.16) - 0.1, 0.012, 1.4 - i * 0.72), Vector3(3.0 - (i % 3) * 0.35, 0.012, 0.09), mat(C("a88a72")))
	# paper hills and a castle, cut out and standing in rows
	for r in [[-20.0, "8a6ac0", 3.6], [-15.0, "b078b8", 2.6], [-11.0, "5aa88a", 1.5]]:
		for i in 9:
			cyl(Vector3(-14 + i * 3.5 + R(-0.5, 0.5), -0.6, r[0]), r[2] * 1.2, r[2] * 1.2, 0.16, mat(C(r[1]).lightened(R(0, 0.08))), Vector3(90, 0, 0), 40)
	var w := mat(C("f4e4d0"))
	var roof := mat(C("d8506a"))
	for t in [[-6.2, 3.6, 1.5, 4.4], [-7.9, 3.1, 1.0, 4.6], [-4.5, 3.1, 1.0, 4.6], [-6.2, 5.2, 0.9, 4.0]]:
		box(Vector3(t[0], t[1], -16.5), Vector3(t[2], t[3], 0.3), w)
		cyl(Vector3(t[0], t[1] + t[3] * 0.5 + 0.75, -16.5), t[2] * 0.68, 0.02, 1.5, roof)
		for y in 2:
			box(Vector3(t[0], t[1] - 0.2 + y * 1.3, -16.32), Vector3(0.28, 0.5, 0.04), mat(C("ffc85a"), 1.8))
		box(Vector3(t[0] + 0.3, t[1] + t[3] * 0.5 + 1.75, -16.5), Vector3(0.6, 0.3, 0.03), mat(C("ffd24a"), 0.2))
	# mushrooms, curled vines and giant books at the sides
	for m in [[-3.5, -3.2, 1.0, "e8463c"], [-4.5, -2.6, 0.6, "f08a3c"], [3.4, -3.0, 0.85, "b06ad8"], [4.3, -3.8, 1.3, "e8463c"], [-6.2, -4.6, 1.6, "3a8ee0"]]:
		var at := Vector3(m[0], 0, m[1])
		var k: float = m[2]
		cyl(at + Vector3(0, 0.5 * k, 0), 0.2 * k, 0.15 * k, k, mat(C("fbf0dc")))
		add(_dome(), at + Vector3(0, 0.9 * k, 0), mat(C(m[3]), 0, 0.4), Vector3.ZERO, Vector3(0.72, 0.62, 0.72) * k)
		for i in 7:
			var a := i * TAU / 7.0
			ball(at + Vector3(cos(a) * 0.55 * k, 1.13 * k, sin(a) * 0.55 * k), 0.085 * k, mat(C("fff8ec")))
	for b in [[4.6, 0.3, -6.0, "2f6f9c", 10], [4.7, 0.85, -6.1, "c8404a", -6], [4.5, 1.4, -6.0, "d8a03a", 14], [-8.0, 0.3, -6.6, "7a4aa0", -12], [-7.9, 0.85, -6.6, "3f8f6a", 7]]:
		var rot := Vector3(0, b[4], 0)
		var at := Vector3(b[0], b[1], b[2])
		box(at, Vector3(3.0, 0.5, 2.1), mat(C(b[3]), 0, 0.5), rot)
		box(at + Vector3(0, 0, 0.06), Vector3(2.85, 0.38, 2.1), mat(C("fbf0dc")), rot)
		box(at + Vector3(0, 0, 0.1), Vector3(0.3, 0.52, 2.1), mat(C("ffd24a"), 0.1, 0.3, 0.6), rot)
	for i in 9:
		ball(Vector3(R(-9, 7), R(4.2, 7.0), R(-15, -9)), 0.13, mat(C("ffe08a"), 3))
	for i in 6:
		var q := Vector3(R(-10, 6), R(5.0, 7.2), -13)
		for k in 4:
			ball(q + Vector3(k * 0.5 - 0.75, sin(k * 1.1) * 0.18, 0), 0.42, mat(C("fff4f0"), 0.15), Vector3(1, 1, 0.15))
	bits(60, Vector3(-7, 0.3, -7), Vector3(5, 5, 2), 0.012, 0.03, ["ffe6a0", "ffc8e8"], 2.5)


func _dome() -> SphereMesh:
	var d := SphereMesh.new()
	d.radius = 1.0
	d.height = 1.0
	d.is_hemisphere = true
	return d
