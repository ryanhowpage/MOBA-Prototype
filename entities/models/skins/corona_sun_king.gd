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

	acts_recall = true
	arm_swing = 0.09
	lean = 0.04
	motion_style({
		"breath_rate": 1.4, "breath": 1.0, "sway_rate": 0.8, "sway": 0.8,
		"fidget": "shift", "fidget_every": 6.8, "fidget_len": 2.6, "hip_roll": 0.3,
		"swagger": 0.35, "nod": -0.3, "tilt": 0.2, "atk_twist": 0.3,
		"atk_recoil": 0.5, "atk_follow": 4.5, "cast_snap": 2.8,
		"cast_accent": "rise", "cast_amp": 1.1,
	})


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
	if time <= 0.0:
		_cape.rotation = Vector3(-0.6 * torso.rotation.x, -0.4 * torso.rotation.y, 0)
		_cape_low.rotation = Vector3(0, 0, sin(-0.8) * 0.03 * still)
		return
	if form == 3 and int(time * 4.0) != int((time - delta) * 4.0):
		_sparks()
	if dying:
		return

	var calm := (1.0 - windup_blend) * (1.0 - attack_kick) * (1.0 - cast_env()) if not stunned else 0.0
	var inspect := ease01(flourish() * 1.3)
	var tide := sin(time * 1.4)
	var bank := sin(gait_phase - 0.55) * run
	if form == 3:
		hips.position.y += (0.14 + 0.095 * tide) * calm
		_robe.rotation.x *= 1.0 - calm
		_ring_b.rotation.z += 0.16 * sin(time * 1.4 - 0.8) * calm
	torso.rotation.y += (0.18 - 0.43 * inspect - 0.16 * run) * calm
	torso.rotation.z += (0.07 - 0.1 * inspect + 0.045 * bank) * calm
	head.rotation = head.rotation.lerp(Vector3(-0.19 + 0.46 * inspect, -0.16 - 0.42 * inspect, -0.06), calm)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(0.14 + 0.47 * run, 0, 0.56 + 0.12 * tide + 0.21 * inspect), calm)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-1.2 - 0.64 * inspect + 0.06 * tide, -1.15 + 0.86 * inspect + 0.4 * run, 0), calm)
	_lantern.rotation = _lantern.rotation.lerp(Vector3(-arm_r.rotation.x + 0.09 * bank, 0, 0.11 * sin(time * 1.4 - 0.7)), calm)
	# A tooth clicks forward as she peers in, then settles back as she lowers it.
	_crown.rotation.z += inspect * (0.66 * ease01((flourish_t() - 0.32) / 0.14) - 0.09)
	var wake := cast_env() * 0.26 + attack_kick * 0.18
	var wave := 0.045 * tide * still + 0.09 * sin(gait_phase - 0.7) * run
	_cape.rotation = Vector3(0.44 * run - 0.6 * torso.rotation.x + wave + wake, -0.5 * torso.rotation.y, wave)
	_cape_low.rotation = Vector3(0.24 * run + 0.17 * sin(gait_phase - 1.9) * run + wake, 0,
			0.07 * sin(time * 1.4 - 1.1) * still + 0.16 * sin(gait_phase - 2.1) * run)


func _recall_pose(w: float) -> void:
	hips.scale = Vector3.ONE
	hips.visible = true
	_dwarf.visible = false
	if _small != null:
		_small.scale = Vector3.ONE
	if w <= 0.0 or time <= 0.0:
		return
	var gather := ease01(recall_t / 0.52)
	var lift := ease01((recall_t - 0.32) / 0.72)
	var bow := ease01((recall_t - 1.5) / 1.55)
	var fold := ease01((1.2 - recall_left) / 0.82)
	var rise := ease01((0.47 - recall_left) / 0.47)
	var pulse := sin(recall_t * 3.2) * (1.0 - ease01((1.7 - recall_left) / 0.5))
	var pitch := -1.12 - 1.26 * lift + 0.84 * bow + 0.045 * pulse
	# Mirrored shoulder rolls bring the palms together at the handle.
	var grip := asin((arm_l.position.x - 0.04) / -hand_l.position.y)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(pitch, 0, grip), w * gather)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(pitch, 0, -grip), w * gather)
	var lean_in := -0.18 * lift + 0.47 * bow + 0.68 * fold
	torso.rotation = torso.rotation.lerp(Vector3(lean_in, -0.18 * bow, 0), w)
	head.rotation = head.rotation.lerp(Vector3(-0.53 * lift + 0.72 * bow + 0.3 * fold, 0, 0), w)
	_lantern.rotation = _lantern.rotation.lerp(Vector3(-pitch - lean_in, 0, -grip), w * gather)
	_cape.rotation.x += (0.25 * lift - 0.39 * bow + 0.62 * fold) * w
	_cape_low.rotation.x += (0.12 * pulse + 0.38 * fold) * w
	var glow := ease01((recall_t - 0.6) / 1.9) * (1.0 + 0.1 * pulse) * w
	if form == 2 and _small != null:
		_small.scale = Vector3.ONE * (1.0 + 1.35 * glow)
	else:
		_sun.scale += Vector3.ONE * (2.3 * glow)
	_arcs.scale += Vector3.ONE * glow
	# Pin the lantern in model space while the shoulders curl around it.
	var anchor := Vector3(0, hip_height, 0)
	var reach := arm_r.transform * hand_r.transform * _lantern.position
	var target := anchor + Basis.from_euler(Vector3(lean_in - 0.68 * fold, -0.18 * bow, 0)) * reach
	hips.scale = Vector3.ONE * (1.0 - 0.999 * fold * w)
	_vanish()
	hips.position = hips.position.lerp(target - hips.basis * (torso.transform * reach), w)
	if recall_left < 0.73:
		_dwarf.visible = true
		_dwarf.position = target + Vector3.UP * (0.83 * rise)
		_dwarf.scale = Vector3.ONE * maxf(0.001, w * ease01((0.73 - recall_left) / 0.22) * (1.85 - 0.95 * rise))


## Nothing is left of her once she has folded up: the ink outline would stay
## as a black dot, because it does not shrink with the body.
func _vanish() -> void:
	hips.visible = hips.scale.x > 0.02


func _death_extra(d: float) -> void:
	super(d)
	var fall := ease01((d - 0.31) / 0.21)
	var shudder := sin(32.0 * d) * sin(PI * clampf(d / 0.52, 0.0, 1.0))
	hips.rotation.z += 0.24 * shudder
	hips.scale = Vector3.ONE * maxf(0.001, (1.0 + 0.09 * shudder) * (1.0 - fall))
	_vanish()
	hips.position = hips.position.lerp(Vector3(0, 0.72, 0.1), fall)
	if form == 3:
		var tide := sin((time - d * DEATH_TIME) * 1.4)
		hips.position.y += (0.14 + 0.095 * tide) * (1.0 - ease01(d * DEATH_TIME / 0.15))
	_cape.rotation = Vector3(0.1 + 0.55 * fall, 0, -0.2 * shudder)
	_cape_low.rotation = Vector3(0.4 * fall, 0, 0.26 * shudder)
	_ring_a.rotation = DISC_TILT + Vector3(0, 0, 0.4 * shudder)
	_ring_b.rotation = RING_TILT - Vector3(0, 0, 0.3 * shudder)
	_dwarf.visible = d > 0.42 and d < 0.98
	if _dwarf.visible:
		var t := clampf((d - 0.51) / 0.46, 0.0, 1.0)
		var bounce := 0.66 * maxf(0.0, 1.0 - 9.0 * t * t)
		bounce += 0.14 * sin(PI * clampf((t - 0.333) / 0.24, 0.0, 1.0))
		bounce += 0.045 * sin(PI * clampf((t - 0.573) / 0.14, 0.0, 1.0))
		var roll := ease01(t)
		_dwarf.position = Vector3(0.62 * roll * death_side, 0.06 + bounce, 0.1 + 0.28 * roll)
		_dwarf.rotation.z = -10.0 * roll * death_side
		_dwarf.scale = Vector3.ONE * maxf(0.001, ease01((d - 0.42) / 0.08) * (1.0 - ease01((d - 0.82) / 0.16)))
	_hole_mat.set_shader_parameter("power", 1.0 - fall)
	_ring_mat.set_shader_parameter("power", 1.0 - fall)


func on_revive() -> void:
	super()
	_spin = 0.0
	_crown.rotation = Vector3.ZERO
	hips.scale = Vector3.ONE
	hips.visible = true
	_dwarf.visible = false
	_hole_mat.set_shader_parameter("power", 1.0)
	_ring_mat.set_shader_parameter("power", 1.0)
