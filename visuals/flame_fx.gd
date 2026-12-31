class_name FlameFx
extends RefCounted
## Real fire for ability effects: tongues that shoot up off the deck, tear
## loose and burn out (visuals/shaders/fx_flame.gdshader). A fire is a list of
## tongues, each [where it stands, width, height, delay in seconds]. Every fire
## also throws embers, trails smoke and lights the deck under it, in the same
## soft sprites as the rest of the game's particles.

const SHADER := preload("res://visuals/shaders/fx_flame.gdshader")
## Light on the deck. It stays inside the fire, so it never looks like a wider hit.
const GLOW := 0.38
## A fire at least this tall also lights the ground around it (FxLights).
const LIT_TALL := 0.9

static var _quad: QuadMesh


## One fire: any number of tongues in one draw. `power` scales the whole fire.
class Fire extends MultiMeshInstance3D:
	var mat: ShaderMaterial
	var age := 0.0
	## When its last piece is over (RiseFx.over_by). It stops then: nothing draws or runs it.
	var ends := INF
	var life := 1.0
	## The light it throws on the deck.
	var glow: StandardMaterial3D
	## How high it reaches off the deck.
	var tall := 0.0
	var power := 1.0:
		set(v):
			power = v
			mat.set_shader_parameter("power", v)

	func _process(delta: float) -> void:
		age += delta
		if age > ends:
			RiseFx.stop_drawing(self)
			if glow != null:
				glow.albedo_color.a = 0.0  # a child, so it still shows
			set_process(false)
			return
		mat.set_shader_parameter("age", age)
		if glow != null:
			glow.albedo_color.a = GLOW * minf(power, 1.0) * minf(age / 0.12, 1.0) * (1.0 - smoothstep(0.35, 1.0, age / life))


## Lights `tongues` under `root`, each burning for `life` seconds (about; no
## two burn quite as long), in `colors`: the ragged edge, the body, the heart.
## A fire with a long `life` (a warning, a shot's tail) keeps throwing embers.
## A fire along a line (a burning trail) gives its floor's half size (x, z) as
## `bed`, so its light and embers fill that strip instead of a circle.
## Without `embers` it is the tongues alone, for a shape that isn't round (a
## trail, a blade) and throws its own.
static func light(root: Node3D, colors: Array, tongues: Array, life: float, bed := Vector2.ZERO, embers := true) -> Fire:
	colors = SkinKit.toned_all(colors)
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = Vector2(1, 1)
		_quad.center_offset = Vector3(0, 0.5, 0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _quad
	mm.instance_count = tongues.size()
	var reach := AABB()
	var ends := 0.0
	for i in tongues.size():
		var f: Array = tongues[i]
		var tall: float = f[2]
		# A tongue licks straight up unless it is given a direction.
		var axis: Vector3 = f[4] if f.size() > 4 else Vector3.UP
		var turn := Basis(Quaternion(Vector3.UP, axis))
		mm.set_instance_transform(i, Transform3D(turn * Basis.from_scale(Vector3(f[1], tall, f[1])), f[0]))
		var odd := RiseFx.odd(i)
		var when := Color(f[3], life * (0.85 + 0.3 * odd), odd * 9.7, tall * 0.45)
		mm.set_instance_custom_data(i, when)
		ends = RiseFx.over_by(ends, when)
		reach = reach.expand(f[0] + axis * tall * 1.6)
	var fire := Fire.new()
	fire.name = "Fire"
	fire.multimesh = mm
	fire.ends = maxf(ends, life)
	fire.custom_aabb = reach.grow(1.0)
	fire.tall = reach.end.y
	fire.life = maxf(life, 0.05)
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fire.mat = ShaderMaterial.new()
	fire.mat.shader = SHADER
	fire.mat.set_shader_parameter("deep", Color(colors[0]))
	fire.mat.set_shader_parameter("mid", Color(colors[1]))
	fire.mat.set_shader_parameter("hot", Color(colors[2]))
	fire.material_override = fire.mat
	root.add_child(fire)
	if fire.tall >= LIT_TALL:
		var wide := maxf(reach.size.x, reach.size.z) * 0.5
		FxLights.flash(fire, Vector3(reach.get_center().x, 0, reach.get_center().z), Color(colors[1]), wide, life, 0.8)
	if embers:
		_embers(fire, colors, tongues, life, bed)
	return fire


## What makes it a fire and not a drawing of one: embers and a few bright
## sparks riding the heat, smoke off the top and a glow on the deck. They are
## the fire's children, so they end with it.
static func _embers(fire: Fire, colors: Array, tongues: Array, life: float, bed: Vector2) -> void:
	var wide := 0.0
	var tall := 0.0
	var axis := Vector3.UP
	for f: Array in tongues:
		wide = maxf(wide, Vector2(f[0].x, f[0].z).length() + f[1] * 0.25)
		tall += f[2] / tongues.size()
		if f.size() > 4:
			axis = f[4]
	var up := axis == Vector3.UP
	var steady := life > 5.0
	var secs := clampf(life, 0.45, 0.9)
	var mid := Color(colors[1])
	var hot := Color(colors[2])
	var n := clampi(tongues.size() * 3, 8, 36)
	var embers := {"tex": "dot", "col": _bright(Color(colors[0]).lerp(mid, 0.5), 1.4), "size": clampf(tall * 0.06, 0.06, 0.13), "amount": n,
		"life": secs * 1.25, "dir": axis, "spread": 22.0, "speed": tall * 1.5, "gravity": axis * tall * 1.2, "damping": 0.4}
	var sparks := {"tex": "spark", "col": _bright(mid, 1.5), "size": 0.05, "amount": maxi(n / 3, 4),
		"life": secs * 0.8, "dir": axis, "spread": 30.0, "speed": tall * 2.6, "gravity": -axis * tall * 1.5}
	var smoke := {"tex": "smoke", "col": Color(0.12, 0.09, 0.09, 0.5), "add": false, "size": clampf(tall * 0.42, 0.25, 0.45),
		"grow": 1.6, "amount": clampi(tongues.size(), 4, 14), "life": secs * 1.6, "dir": axis, "spread": 14.0,
		"speed": tall * 1.3, "gravity": axis * tall * 0.4}
	# No smoke over a warning: the floor has to stay readable.
	for s: Dictionary in [embers, sparks] if steady else [embers, sparks, smoke]:
		if bed != Vector2.ZERO:
			s["box"] = Vector3(bed.x, 0.05, bed.y)
		elif up:
			s["ring"] = [0.0, wide]
		else:
			s["sphere"] = wide
			s["world"] = true
		if steady:
			s["amount"] = maxi(s["amount"] / 2, 4)
		else:
			# Thrown over the first half of the burn, not all at once.
			s["once"] = true
		var p := AbilityFx.particles(fire, s)
		if not steady:
			p.explosiveness = 0.55
		if s == smoke:
			p.position = axis * tall * 0.6
	if up:
		var glow := AbilityFx.sprite(mid, wide * 2.0, "smoke", Vector3(0, 0.06, 0))
		glow.rotation.x = -PI / 2.0
		if bed != Vector2.ZERO:
			(glow.mesh as QuadMesh).size = bed * 2.0
		fire.add_child(glow)
		fire.glow = glow.material_override
		fire.glow.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
		fire.glow.albedo_color.a = 0.0


## A color pushed past white, so it blooms.
static func _bright(c: Color, by: float) -> Color:
	return Color(c.r * by, c.g * by, c.b * by, 1.0)


## `count` tongues standing in a ring `r` wide, uneven like a real fire. The
## ones nearest the camera (+Z) are lower, so they don't hide who is inside.
static func ring(count: int, r: float, width: float, height: float, delay := 0.0) -> Array:
	var out := []
	for i in count:
		var odd := RiseFx.odd(i + count)
		var a := TAU * (i + 0.35 * odd) / count
		out.append([Vector3(cos(a), 0, sin(a)) * r * (0.92 + 0.16 * odd), width * (0.85 + 0.3 * odd),
			height * (0.75 + 0.5 * RiseFx.odd(i * 3 + 1)) * (1.0 - 0.4 * maxf(sin(a), 0.0)), delay + 0.07 * odd])
	return out
