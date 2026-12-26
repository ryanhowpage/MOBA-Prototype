extends "res://entities/models/quasar.gd"
## Spiral Arm, a skin for Quasar: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

const GALAXY := preload("res://visuals/skins/quasar_spiral_arm.gdshader")
## Where the galaxy hangs behind her shoulders (torso space), and its size.
const GALAXY_AT := Vector3(0, 0.84, -0.47)
const GALAXY_R := 1.0

var _galaxy: Node3D  ## The galaxy behind her shoulders. It turns round its own Z.
var _crown: Node3D  ## The silver crown.
var _cape: Node3D  ## The cape.
var _disc: MeshInstance3D  ## The galaxy's light.
var _disc_mat: ShaderMaterial


func _build() -> void:
	super()
	_galaxy = pivot(GALAXY_AT, torso)
	_crown = pivot(Vector3(0, 0.14, 0), head)
	_cape = pivot(Vector3(0, 0.72, -0.24), torso)
	_disc_mat = ShaderMaterial.new()
	_disc_mat.shader = GALAXY
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * GALAXY_R * 2.0
	_disc = part(quad, _disc_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _galaxy)
	_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	acts_recall = true
	stride = 0.24
	foot_lift = 0.0
	lean = 0.0
	motion_style({
		"breath_rate": 1.35, "breath": 1.15, "sway_rate": 0.82, "sway": 0.5,
		"fidget": "tilt", "fidget_every": 7.6, "fidget_len": 2.2,
		"hip_roll": 0.08, "swagger": 0.12, "nod": 0.0, "tilt": 0.1,
		"atk_lean": 0.1, "atk_twist": 0.2, "atk_recoil": 0.9, "atk_follow": 3.0,
		"cast_snap": 1.7, "cast_accent": "recoil", "cast_amp": 0.55,
	})


func _pose(delta: float) -> void:
	scale = Vector3.ONE
	position.y = 0.0
	_galaxy.basis = Basis.IDENTITY
	super(delta)
	_place_galaxy()
	if time <= 0.0:
		return
	_crown.position = Vector3(0, 0.14, 0)
	_crown.rotation = Vector3.ZERO
	_cape.rotation = Vector3.ZERO
	if dying:
		return
	var c = get_parent()
	var beam := 0.0
	if c != null and c.get("beam_channel_left") != null:
		beam = ease01(float(c.beam_channel_left) / 0.28)
	var cast := cast_env() if cast_pulse > 0.0 else 0.0
	var free := 1.0 - maxf(maxf(beam, cast), ease01(maxf(windup_blend, attack_kick) * 3.0))
	var drift := move_blend
	var wave := time * 1.35
	var bank := sin(time * 1.65)
	var lag := sin(time * 1.65 - 0.85)
	hips.position = hips.position.lerp(Vector3(0.045 * bank, hip_height + 0.15 + 0.055 * sin(wave) + 0.07 * drift, 0), free)
	hips.rotation *= 1.0 - free
	leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.08 + 0.22 * drift, free)
	leg_r.rotation.x = lerpf(leg_r.rotation.x, -0.09 + 0.24 * drift, free)
	torso.rotation = torso.rotation.lerp(Vector3(-0.055 - 0.15 * drift, 0.12 * bank, -0.085 * bank), free)
	head.rotation = head.rotation.lerp(Vector3(-0.07 + 0.12 * drift, -0.19 * bank, 0.05 * bank), free)
	_arm(arm_l, Vector3(-0.52 + 0.9 * drift, 0.0, 0.73 + 0.12 * lag), free)
	_arm(arm_r, Vector3(-0.25 + 0.78 * drift, 0.0, -0.61 + 0.1 * lag), free)
	_cape.rotation = Vector3(0.12 + 0.42 * drift + 0.09 * sin(wave - 0.9) + 0.23 * cast + 0.16 * attack_kick, 0.11 * lag, 0.08 * lag)
	_galaxy.position += Vector3(-0.09 * lag, 0.06 * sin(wave - 1.2), -0.13 * drift) * free
	_galaxy.rotate_x(-0.13 * lag * free)
	# Reach behind the shoulder, carry the light forward and flick it up.
	var f := ease01(flourish() * 1.45) * free
	var t := flourish_t()
	var draw := smoothstep(0.29, 0.57, t)
	var toss := smoothstep(0.56, 0.71, t)
	_arm(arm_l, Vector3(0.92 - 2.47 * draw - 0.94 * toss, 0.0, 1.0 - 0.58 * draw + 0.28 * toss), f)
	_arm(arm_r, Vector3(0.16, 0.0, -0.94), f)
	torso.rotation.y += (0.45 - 0.72 * draw) * f
	head.rotation += Vector3(-0.42 * toss, 0.59, -0.14) * f
	_gaunt_mats[0].emission_energy_multiplier += 6.0 * f * (1.0 - toss)


## The galaxy goes where the default's rings go: a lens before her face for
## Lensing, and for Quasar tipped over in front of her, its core on the beam.
func _place_galaxy() -> void:
	var c = get_parent()
	var beam := 0.0
	if not dying and c != null and c.get("beam_channel_left") != null:
		beam = ease01(float(c.beam_channel_left) / 0.28)
	var lock := beam
	if cast_key == "R" and cast_pulse > 0.0:
		lock = ease01(cast_t() / 0.17) * maxf(cast_env(), beam)
	var lens := ease01(cast_t() / 0.17) * cast_env() if cast_key == "W" and cast_pulse > 0.0 else 0.0
	var tip := Vector3(deg_to_rad(-7.0), 0, 0)
	_galaxy.position = GALAXY_AT.lerp(Vector3(0, 0.9, 0.74), lens).lerp(Vector3(0, 0.52, 0.86), lock)
	_galaxy.rotation = tip.lerp(Vector3.ZERO, maxf(lens, lock))
	_galaxy.rotate_object_local(Vector3.BACK, -0.35 * _spin - 5.0 * lock * lock)
	_galaxy.scale = Vector3.ONE * (1.0 - 0.52 * lens - 0.42 * lock)
	_disc_mat.set_shader_parameter("power", _core_mat.emission_energy_multiplier / 3.0)
	_disc_mat.set_shader_parameter("lit", 1.0)


func _recall_pose(w: float) -> void:
	_disc_mat.set_shader_parameter("open", 1.0)
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		return
	var t := recall_t
	var lift := smoothstep(0.0, 0.94, t)
	var lid := smoothstep(0.42, 2.35, t)
	var reach := smoothstep(0.0, 0.72, t)
	var rise := smoothstep(1.5, 0.36, recall_left)
	var vanish := smoothstep(1.13, 0.31, recall_left)
	var close := smoothstep(0.68, 0.04, recall_left)
	var ripple := sin(2.4 * t)
	var angle := 1.28 + 0.10 * ripple + 1.61 * lid
	_arm(arm_l, Vector3(-angle, 0, 1.23 - 0.96 * lid), reach * w)
	_arm(arm_r, Vector3(-angle, 0, -1.23 + 0.96 * lid), reach * w)
	torso.rotation = torso.rotation.lerp(Vector3(-0.08 * (1.0 - rise), 0, 0.04 * ripple), w)
	head.rotation = head.rotation.lerp(Vector3(-0.58 * lift, 0, 0), w)
	_cape.rotation.x += (0.24 * lift + 0.11 * ripple) * w * (1.0 - rise)
	# Anchor the disc in model space so the narrowing torso cannot squash it.
	var body := hips.transform * torso.transform
	var center := (body * _galaxy.position).lerp(Vector3(0, 2.53 + 0.05 * ripple, -0.52 * (1.0 - lid)), lift * w)
	var thin := 1.0 - 0.997 * rise * w
	hips.position = hips.position.lerp(Vector3(0, 1.04 + 0.04 * ripple, 0), w)
	scale = Vector3(thin, 1.0 + w * (0.18 * rise * (1.0 - vanish) - 0.997 * vanish), thin)
	# Stretch the assembled skeleton so the hands stay on the sleeves.
	position.y = (center.y - 2.46 * scale.y) * smoothstep(0.0, 0.27, rise) * w
	if fx != null:
		fx.visible = rise * w < 0.65
	var turn := -0.35 * _spin
	var extra := 0.98 * t * t
	turn -= extra if recalling else wrapf(extra, -PI, PI) * w
	var tip := lerpf(-0.12, -PI * 0.5, lid * w)
	var axis := Basis(Vector3.RIGHT, tip) * Basis(Vector3.BACK, turn)
	var radius := maxf(0.001, 1.0 - close * w)
	_galaxy.transform = (transform * hips.transform * torso.transform).affine_inverse() * Transform3D(axis * radius, center)
	_disc_mat.set_shader_parameter("open", 1.0 - close * w)


func _death_extra(d: float) -> void:
	super(d)
	var sink := smoothstep(0.04, 0.83, d)
	var dim := smoothstep(0.08, 0.82, d)
	hips.position.y = lerpf(hip_height + 0.15, hip_height * 0.55, sink)
	_cape.rotation.x = 0.4 * sin(PI * sink) + 0.14 * sink
	_disc_mat.set_shader_parameter("lit", 1.0 - dim)
	var body := transform * hips.transform * torso.transform
	# However far she bows, the cape comes to rest over her back, hem down.
	var up := body.basis.y
	_cape.rotation.x += minf(1.5 - atan2(up.z, up.y) - _cape.rotation.x, 0.0) * smoothstep(0.35, 0.9, d)
	var center := Vector3(0, 1.95 - 1.28 * sink, -0.47)
	var turn := -0.3185 * (time - d * DEATH_TIME) - 0.4 * sink
	var axis := Basis(Vector3.RIGHT, -0.12 - 0.82 * sink) * Basis(Vector3.BACK, turn)
	_galaxy.transform = body.affine_inverse() * Transform3D(axis * maxf(0.001, 1.0 - dim), center)
	# The crown hangs in the air after the head bows, then rocks onto its rim.
	var release := smoothstep(0.32, 0.67, d)
	var fall := smoothstep(0.62, 0.96, d)
	var skull := body * head.transform
	var perch := Vector3(0.53 * release, 1.52 - 1.49 * fall, 0.52 * release)
	var rock := 0.33 * sin(PI * fall) - 0.09 * sin(TAU * fall)
	var crown := Transform3D(Basis(Vector3.FORWARD, rock), perch)
	_crown.transform = skull.affine_inverse() * (skull * _crown.transform).interpolate_with(crown, release)


func on_revive() -> void:
	super()
	_disc_mat.set_shader_parameter("lit", 1.0)
	_disc_mat.set_shader_parameter("open", 1.0)
	if fx != null:
		fx.visible = true
