class_name InfallFx
extends Node3D
## What rides on Infall for the whole match, drawn from her kit's public state
## (abilities/kits/infall_kit.gd): the edge of Hot Disc on the floor, the shell
## of Slow Clock with the hits hanging on it, and the flash that warns her when
## her next ability could leave her almost dead. Also the look of her ring.

## Outer glow, the gas, the hottest light.
const GAS := [Color("9a3805"), Color("ff9a1e"), Color("ffe9b2")]
const TEAR := preload("res://visuals/shaders/infall_tear.gdshader")
const RING := preload("res://visuals/shaders/infall_ring.gdshader")
const SHELL := preload("res://visuals/shaders/infall_shell.gdshader")

var kit: InfallKit
var _reach: MeshInstance3D
var _reach_mat: ShaderMaterial
var _shell: MeshInstance3D
var _shell_mat: ShaderMaterial
var _up := 0.0
var _since := 0.0
## The skin and form these are painted for.
var _worn := []


func _ready() -> void:
	top_level = true
	_reach_mat = ShaderMaterial.new()
	_reach_mat.shader = preload("res://visuals/shaders/infall_reach.gdshader")
	_reach = _flat(_reach_mat, 4.5)
	add_child(_reach)
	_shell_mat = ShaderMaterial.new()
	_shell = MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.85
	ball.height = 2.3
	ball.radial_segments = 28
	ball.rings = 14
	_shell.mesh = ball
	_shell.position.y = 1.12
	_shell.material_override = _shell_mat
	_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shell.visible = false
	add_child(_shell)


func update(delta: float) -> void:
	var c := kit.c
	visible = c.alive and c.is_visible_in_tree() and not c.hidden_in_peak_drop()
	if not visible:
		return
	global_position = Vector3(c.global_position.x, 0.0, c.global_position.z)
	_dress()
	_reach_mat.set_shader_parameter("radius", kit.pnum("reach"))
	_reach_mat.set_shader_parameter("team_color", Game.team_color(c.team))
	# Only she is warned: what an enemy sees is her health bar.
	var low: bool = c == Game.player and c.hp < c.max_hp * InfallKit.LOW
	_reach_mat.set_shader_parameter("alarm", 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012) if low else 0.0)
	var held := kit.clock_left > 0.0 or kit.owed > 0.0
	_up = move_toward(_up, 1.0 if kit.clock_left > 0.0 else 0.45 if held else 0.0, delta * 4.0)
	_since = _since + delta if _up > 0.0 else 0.0
	_shell.visible = _up > 0.01
	if _shell.visible:
		_shell_mat.set_shader_parameter("up", _up)
		_shell_mat.set_shader_parameter("since", _since)
		_shell_mat.set_shader_parameter("marks", clampf(kit.owed / maxf(c.max_hp * 0.3, 1.0), 0.0, 1.0))


## Paints them for the skin she wears, and again when that changes form.
func _dress() -> void:
	var rec := FxCatalog.recipe("passive:infall", "", kit.c)
	var now := [rec.get("skin", ""), rec.get("skin_form", 1)]
	if now == _worn:
		return
	_worn = now
	var fx := FxKit.script_for(rec)
	fx.wear(rec)
	_shell_mat.shader = fx.shell_shader
	_shell_mat.set_shader_parameter("glow", SkinKit.toned(fx.heat[1]))
	_shell_mat.set_shader_parameter("mark", fx.mark)
	_shell_mat.set_shader_parameter("form", now[1])
	_reach_mat.set_shader_parameter("ember", SkinKit.toned(fx.ember))
	SkinKit.painting = null


## A square on the deck `half` m from its middle to its side.
static func _flat(mat: Material, half: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(half, half) * 2.0
	m.mesh = p
	m.position.y = 0.05
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


static func paint(mat: ShaderMaterial, heat: Array) -> ShaderMaterial:
	for i in 3:
		mat.set_shader_parameter(["deep", "mid", "hot"][i], SkinKit.toned(heat[i]))
	return mat


# ------------------------------------------------------------------ her ring

static func ring_look(z: InfallRing) -> Node3D:
	var mat := ShaderMaterial.new()
	var rec := FxCatalog.recipe("infall:R", "", z)
	var fx := FxKit.script_for(rec)
	fx.wear(rec)
	mat.shader = fx.ring_shader
	paint(mat, fx.heat)
	mat.set_shader_parameter("form", rec.get("skin_form", 1))
	var half := z.radius + 1.0
	mat.set_shader_parameter("size", half)
	mat.set_shader_parameter("radius", z.radius)
	mat.set_shader_parameter("team_color", Game.team_color(z.team))
	mat.set_shader_parameter("hostile", 1.0 if AbilityFx.is_hostile(z.team) else 0.0)
	var look := _flat(mat, half)
	look.name = "Ring"
	z.add_child(look)
	fx.ring_more(z, look, rec)
	SkinKit.painting = null
	return look


static func ring_update(look: Node3D, z: InfallRing, delta: float) -> void:
	var mat: ShaderMaterial = look.material_override
	var open := minf((z.total - z.left) / 0.3, 1.0)
	mat.set_shader_parameter("open", (1.0 - pow(1.0 - open, 3.0)) * clampf(z.left / 0.25, 0.0, 1.0))
	var f := maxf(0.0, float(look.get_meta("flare", 0.0)) - delta * 1.6)
	look.set_meta("flare", f)
	mat.set_shader_parameter("flare", f)
	mat.set_shader_parameter("spent", clampf(1.0 - z.left / maxf(z.total, 0.01), 0.0, 1.0))


## Somebody crossed the edge at `at`: the ring around `middle` flares there.
static func flare(middle: Vector3, at: Vector3) -> void:
	for z in KitZone.active:
		if z is InfallRing and z._look != null and Game.flat_dist(z.global_position, middle) < 0.2:
			z._look.set_meta("flare", 1.0)
			(z._look.material_override as ShaderMaterial).set_shader_parameter("flare_at", atan2(at.x - middle.x, at.z - middle.z))


# ---------------------------------------------------------------- torn strip

## A fan `deg` degrees wide around +Z, from `near` to `far` m out.
static func fan(near: float, far: float, deg: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 40
	var bands := 6
	for i in steps + 1:
		var a := deg_to_rad(deg) * (float(i) / steps - 0.5)
		for j in bands + 1:
			st.set_uv(Vector2(float(i) / steps, float(j) / bands))
			var r := lerpf(near, far, float(j) / bands)
			st.add_vertex(Vector3(sin(a) * r, 0.0, cos(a) * r))
	for i in steps:
		for j in bands:
			var k := i * (bands + 1) + j
			for n in [k, k + 1, k + bands + 1, k + 1, k + bands + 2, k + bands + 1]:
				st.add_index(n)
	return st.commit()


## The strip's sweep, which runs itself.
class Tear extends MeshInstance3D:
	var age := 0.0
	var mat: ShaderMaterial

	func _process(delta: float) -> void:
		age += delta
		mat.set_shader_parameter("age", age)
		if age > 0.75:
			queue_free()


## `fx` is the kit whose colors and shader it is drawn with.
static func tear(root: Node3D, dir: Vector3, reach: float, deg: float, fx: FxKit) -> Tear:
	var t := Tear.new()
	t.mesh = fan(0.35, reach, deg)
	t.mat = ShaderMaterial.new()
	t.mat.shader = fx.tear_shader
	paint(t.mat, fx.heat)
	t.material_override = t.mat
	t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t.extra_cull_margin = 1.0
	root.add_child(t)
	t.position.y = 0.45
	t.rotation.y = atan2(dir.x, dir.z)
	return t
