extends "res://entities/models/corona.gd"
## Corona in Sun Eater: a crown, a cape and, once she is a black hole, a disc
## of falling light where her head was. New joints for the animation:
##   _crown     the crown behind her hood; turn it round Z.
##   _cape      the cape at her shoulders, _cape_low its lower half.
##   _ring_a    the black hole (Black Hole form only): its Y axis is the disc's.
##   _ring_b    the second ring, round her waist (Black Hole form only).
##   _dwarf     the white dwarf she leaves behind, hidden until she dies.
## The hole and the ring are drawn by shaders (corona_sun_king_hole and _ring
## in visuals/skins); everything else is the sculpted mesh.

const HOLE := preload("res://visuals/skins/corona_sun_king_hole.gdshader")
const RING := preload("res://visuals/skins/corona_sun_king_ring.gdshader")
## Rest lean of the hole's disc and of the waist ring.
const DISC_TILT := Vector3(0.42, 0.0, -0.24)
const RING_TILT := Vector3(0.16, 0.0, 0.2)
## Level of the ultimate's third rank, when sparks start to fall into her.
const RANK_3 := 18

var _crown: Node3D
var _cape: Node3D
var _cape_low: Node3D
var _ring_a: Node3D
var _ring_b: Node3D
var _dwarf: Node3D
var _hole_mat: ShaderMaterial
var _ring_mat: ShaderMaterial
var _infall: Node3D
var _small: MeshInstance3D
var _spin := 0.0


func _build() -> void:
	super()
	_crown = pivot(Vector3(0, 0.075, -0.215), head)
	_cape = pivot(Vector3(0, 0.735, -0.15), torso)
	_cape_low = pivot(Vector3(0, -0.62, -0.17), _cape)
	_ring_a = pivot(Vector3(0, 0.105, 0), head)
	_hole_mat = ShaderMaterial.new()
	_hole_mat.shader = HOLE
	# As wide as the disc, so shadows and the outline of the body stay true.
	var quad := QuadMesh.new()
	quad.size = Vector2(1.3, 1.3)
	_plain(part(quad, _hole_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _ring_a))
	_ring_b = pivot(Vector3(0, 0.2, 0), hips)
	_ring_mat = ShaderMaterial.new()
	_ring_mat.shader = RING
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.36, 1.36)
	_plain(part(plane, _ring_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _ring_b))
	_dwarf = pivot(Vector3(0, 0.05, 0.1))
	_dwarf.visible = false
	_ring_a.visible = false
	_ring_b.visible = false


func _plain(mi: MeshInstance3D) -> void:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _on_form() -> void:
	_ring_a.visible = form == 3
	_ring_b.visible = form == 3
	_sparks()
	_seed()


## Red Giant: the star in her lantern is already a small black hole.
func _seed() -> void:
	if form == 2 and _small == null:
		var quad := QuadMesh.new()
		quad.size = Vector2(0.36, 0.36)
		var mat := ShaderMaterial.new()
		mat.shader = HOLE
		mat.set_shader_parameter("hole", 0.017)
		_small = part(quad, mat, Vector3.ZERO, Vector3(0.45, 0, -0.3), Vector3.ONE, _lantern)
		_plain(_small)
	if _small != null:
		_small.visible = form == 2


## Rank 3: sparks from all round her fall into the black hole.
func _sparks() -> void:
	var u := get_parent()
	var on: bool = form == 3 and u != null and int(u.get("level") if u.get("level") != null else 0) >= RANK_3
	if on and _infall == null and AbilityFx.enabled():
		_infall = AbilityFx.particles(_ring_a, {"tex": "spark", "col": Color(1.9, 1.25, 0.5, 1.0), "sphere": 0.95, "amount": 16, "life": 0.95,
			"speed": 0.0, "radial": -3.4, "gravity": Vector3.ZERO, "size": 0.055})
	elif not on and _infall != null:
		_infall.queue_free()
		_infall = null


func _pose(delta: float) -> void:
	super(delta)
	var run := minf(stride_scale, 1.0)
	var still := idle_weight()
	if not dying:
		_spin += delta * (0.22 if form < 3 else -0.35) * (1.0 + 4.0 * cast_pulse)
	_crown.rotation = Vector3(0, 0, _spin)
	_ring_a.rotation = DISC_TILT + Vector3(0.05 * sin(time * 0.7), 0, 0.05 * cos(time * 0.9))
	_ring_b.rotation = RING_TILT + Vector3(0.07 * sin(time * 0.6), 0, 0.07 * cos(time * 0.5))
	# The cape hangs level when she leans, streams when she runs and rolls at the hem.
	var wave := sin(time * 1.5) * 0.035 * still + sin(gait_phase - 0.6) * 0.05 * run
	_cape.rotation = Vector3(0.24 * run - 0.6 * torso.rotation.x + wave * 0.5, -0.4 * torso.rotation.y, wave * 0.4)
	_cape_low.rotation = Vector3(0.22 * run + wave * 1.6, 0, sin(time * 1.1 - 0.8) * 0.03 * still + sin(gait_phase - 1.4) * 0.05 * run)
	if form == 3 and int(time * 4.0) != int((time - delta) * 4.0):
		_sparks()


## She falls into herself: everything shrinks to a white dwarf the size of a
## marble, which drops, rolls and goes out.
func _death_extra(d: float) -> void:
	super(d)
	_cape.rotation = Vector3(0.1, 0, 0)
	_cape_low.rotation = Vector3.ZERO
	var fall := ease01((d - 0.42) / 0.26)
	hips.scale = Vector3.ONE * maxf(1.0 - fall, 0.001)
	hips.position.y = lerpf(hips.position.y, 0.5, fall)
	_dwarf.visible = d > 0.56
	if _dwarf.visible:
		var t := clampf((d - 0.6) / 0.4, 0.0, 1.0)
		var bounce := absf(cos(t * 8.0)) * exp(-t * 5.0)
		_dwarf.position = Vector3(0.42 * ease01(t) * death_side, 0.06 + 0.44 * bounce, 0.1 + 0.16 * t)
		_dwarf.scale = Vector3.ONE * (ease01((d - 0.56) / 0.06) * (1.0 - 0.75 * ease01((d - 0.84) / 0.16)))
	_hole_mat.set_shader_parameter("power", 1.0 - fall)
	_ring_mat.set_shader_parameter("power", 1.0 - fall)


func on_revive() -> void:
	super()
	hips.scale = Vector3.ONE
	_dwarf.visible = false
	_hole_mat.set_shader_parameter("power", 1.0)
	_ring_mat.set_shader_parameter("power", 1.0)
