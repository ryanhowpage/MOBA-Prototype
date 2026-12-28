extends "res://entities/models/magnetar.gd"
## Black Heart, a skin for Magnetar in three forms (Iron Cage, Bent Cage,
## Crushed Star). The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins/magnetar_black_heart.py) and rest at zero turn;
## they carry something in every form unless the line says otherwise.
## Magnetar's own _core is the star, _fields the thin lines of force round it.

const BEND := preload("res://visuals/skins/magnetar_black_heart_bend.gdshader")
const BARS := 8

var _cage: Node3D  ## The whole cage, round the star (it moves with the head).
var _bars: Array[Node3D] = []  ## Its eight iron bars, hinged at the bottom ring: bar i stands at 45 * i degrees from +X toward +Z, turned so that a positive x turn leans it outward and a negative one in over the star.
var _cap: Node3D  ## The ring that holds the bars at the top, with its hook. Lift or drop it.
var _chain_l: Node3D  ## The broken chain hanging from the collar at the left: turn x and z.
var _chain_r: Node3D  ## The right one.
var _lock: Node3D  ## The padlock on the breast: turn z. Form 3: what is left of it.
var _rib_l: Node3D  ## Forms 2 and 3: the bars that tore out of his back at the left and bend toward the star, from their root: turn z to spread them (positive), y to fold. Empty in form 1.
var _rib_r: Node3D  ## The right ones (negative z spreads them).

var _bend: MeshInstance3D  ## Form 3: the light bent round the star.
var _bend_mat: ShaderMaterial


func _build() -> void:
	super()
	_cage = pivot(Vector3.ZERO, head)
	for i in BARS:
		var a := TAU * i / BARS
		var bar := pivot(Vector3(cos(a) * 0.17, -0.215, sin(a) * 0.17), _cage)
		bar.rotation.y = PI * 0.5 - a
		_bars.append(bar)
	_cap = pivot(Vector3(0, 0.30, 0), _cage)
	_chain_l = pivot(Vector3(0.20, 0.62, 0.13), torso)
	_chain_r = pivot(Vector3(-0.20, 0.62, 0.13), torso)
	_lock = pivot(Vector3(0, 0.47, 0.19), torso)
	_rib_l = pivot(Vector3(0.09, 0.45, -0.19), torso)
	_rib_r = pivot(Vector3(-0.09, 0.45, -0.19), torso)
	_bend_mat = ShaderMaterial.new()
	_bend_mat.shader = BEND
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.78
	_bend = part(quad, _bend_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, head)
	_bend.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bend.visible = false
	acts_recall = true
	motion_style({
		"breath_rate": 2.18, "breath": 1.36, "sway_rate": 0.95, "sway": 0.7,
		"fidget": "chest", "fidget_every": 8.6, "fidget_len": 2.4,
		"bounce": 0.88, "hip_roll": 0.85, "swagger": 1.31, "nod": -0.32,
		"tilt": 0.32, "atk_lean": 0.3, "atk_recoil": 0.2,
		"atk_follow": 4.5, "cast_snap": 2.2, "cast_accent": "dip", "cast_amp": 0.9,
	})


func _on_form() -> void:
	super()
	_bend.visible = form == 3


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	hips.scale = Vector3.ONE
	_cage.scale = Vector3.ONE
	_cap.position.y = 0.30
	_core.position = Vector3.ZERO
	_bend.visible = form == 3
	var bent := 1.0 if form == 2 else 0.0
	var cold := 1.0 if form == 3 else 0.0
	var beat := pow(0.5 + 0.5 * sin(2.18 * time), 3.0)
	var free := 1.0 - maxf(cast_env(), ease01(2.7 * maxf(windup_blend, attack_kick)))
	var strain := 0.16 * bent + 0.31 * cold
	var pull := move_blend + strain
	var lag := gait_wave(-0.87)
	var strike := sin(PI * attack_kick) + sin(PI * cast_t()) * cast_env()
	var u := flourish_t()
	var pop := (ease01((u - 0.13) / 0.11) - ease01((u - 0.59) / 0.24)) * idle_weight() * free
	var recoil := sin(PI * ease01((u - 0.81) / 0.17)) * idle_weight() * free
	torso.rotation.x += (0.07 + 0.55 * strain + 0.11 * move_blend - 0.1 * beat) * free
	torso.rotation.z += (0.13 * bent - 0.12 * lag - 0.17 * pop) * free
	head.position.y += (0.071 * beat - 0.19 * strain - 0.04 * move_blend) * free
	head.rotation.z += 0.21 * pop - 0.17 * recoil - 0.09 * lag
	_arm(arm_l, Vector3(-0.83 - 0.49 * pull - 0.41 * lag - 0.39 * beat - 0.42 * pop, -0.23, 0.58 - 0.51 * pull + 0.4 * pop), free)
	_arm(arm_r, Vector3(-0.65 - 0.4 * pull - 0.42 * beat + 0.47 * lag, 0.26, -0.62 + 0.49 * pull), free)
	_core.scale *= 0.9 + 0.34 * beat - 0.13 * cold + 0.24 * recoil
	_bend.scale = Vector3.ONE * (0.92 + 0.19 * beat + 0.22 * strike)
	_cage.rotation = Vector3(0.06 * lag, 0.21 * sin(time * 1.09) + 0.27 * strike, -0.18 * bent)
	_cap.position.y += 0.065 * beat + 0.09 * pop - 0.044 * recoil
	_chain_l.rotation = Vector3(-0.14 + 0.17 * lag, 0, -0.35 * beat - 0.46 * pull + 0.48 * pop)
	_chain_r.rotation = Vector3(-0.12 - 0.14 * lag, 0, 0.29 * beat + 0.46 * pull)
	_lock.rotation.z = -0.4 * lag + 0.16 * sin(time * 2.18 - 0.53) + 0.38 * recoil
	var wing := 0.22 + 0.29 * beat + 0.28 * strike - 0.39 * pull
	_rib_l.rotation = Vector3(0, -0.21 * pull, wing + 0.16 * lag)
	_rib_r.rotation = Vector3(0, 0.21 * pull, -wing + 0.13 * lag)
	for i in BARS:
		var a := TAU * i / BARS
		var bar := _bars[i]
		var flex := 0.29 * beat - 0.11 - 0.21 * cold + 0.2 * strike
		if i == 3:
			flex -= 0.6 * bent
		bar.position = Vector3(0.17 * cos(a), -0.215, 0.17 * sin(a))
		bar.rotation = Vector3(flex + 0.036 * sin(time * 2.18 - a), PI * 0.5 - a, 0)
		if i == 1:
			bar.position += Vector3(0.61, 0.27, 0.23) * pop
			bar.rotation.x += 0.93 * pop - 0.39 * recoil
			bar.rotation.z = -0.83 * pop


func _recall_pose(w: float) -> void:
	if time <= 0.0:
		return
	var cage: Node3D = props["cage"]
	var rings: Node3D = props["cage/rings"]
	cage.visible = false
	cage.transform = Transform3D.IDENTITY
	rings.transform = Transform3D.IDENTITY
	_core.layers = 0
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		return
	var t := recall_t
	var u := clampf(t / maxf(0.1, t + recall_left - 1.5), 0.0, 1.0)
	var grip := ease01(t / 0.46)
	var shut := ease01((t - 0.46) / 0.53)
	var pulse := sin(3.1 * t + 1.47 * t * t)
	var crush := 0.23 * ease01((u - 0.36) / 0.085) + 0.27 * ease01((u - 0.57) / 0.081)
	crush += 0.22 * ease01((u - 0.74) / 0.073) + 0.28 * ease01((u - 0.91) / 0.09)
	var point := ease01((u - 0.81) / 0.19)
	var rise := ease01((0.73 - recall_left) / 0.62)
	var wink := ease01((0.41 - recall_left) / 0.32)
	_arm(arm_l, Vector3(-2.51 + 0.48 * crush, -0.28, 0.48 - 0.59 * shut), grip * w)
	_arm(arm_r, Vector3(-2.51 + 0.48 * crush, 0.28, -0.48 + 0.59 * shut), grip * w)
	_cage.rotation *= 1.0 - w
	_cap.position.y = lerpf(_cap.position.y, 0.31 + 0.06 * pulse - 0.32 * crush, w)
	for i in BARS:
		var a := TAU * i / BARS
		var fold := ease01((u - 0.19 - 0.068 * i) / 0.13)
		var close := shut if i == 1 or i == 3 else fold
		var bar := _bars[i]
		bar.position = bar.position.lerp(Vector3(cos(a) * 0.17, -0.215, sin(a) * 0.17), w)
		bar.rotation = bar.rotation.lerp(Vector3(0.21 * grip + 0.15 * pulse - 0.73 * close, PI * 0.5 - a, 0), w)
	_rib_l.rotation.z = lerpf(_rib_l.rotation.z, -0.86 * crush, w)
	_rib_r.rotation.z = lerpf(_rib_r.rotation.z, 0.86 * crush, w)
	torso.rotation = torso.rotation.lerp(Vector3(0.65 * crush, 0.13 * pulse, 0.1 * pulse), w)
	head.position = head.position.lerp(Vector3(0, 1.02 - 0.56 * crush, 0.08), w)
	hips.position = hips.position.lerp(Vector3(0, 0.97 + 0.5 * crush + 0.8 * rise, 0), w)
	hips.scale = Vector3.ONE * (1.0 - 0.996 * crush * w)
	# The forms have different orb effects. When they have all folded
	# away, expose the one incandescent sphere they share.
	var radius := lerpf(1.1 + 0.34 * pulse, 0.67 + 0.16 * sin(PI * rise), point)
	_core.scale = _core.scale.lerp(Vector3.ONE * radius * (1.0 - 0.997 * wink), w) / hips.scale.x
	if point * w > 0.48:
		SculptedBody.show_part(_core)
		_core_mat.emission_energy_multiplier = 12.0
		if fx != null:
			fx.visible = false
		_bend.visible = false


func _death_extra(d: float) -> void:
	super(d)
	position.y = 0.0
	rotation = Vector3.ZERO
	var skip := sin(PI * ease01(d / 0.11)) + 0.72 * sin(PI * ease01((d - 0.13) / 0.07))
	var burst := ease01((d - 0.23) / 0.12)
	var fall := ease01((d - 0.36) / 0.18)
	var land := clampf((d - 0.4) / 0.26, 0.0, 1.0)
	var rock := clampf((d - 0.66) / 0.34, 0.0, 1.0)
	var tip := 0.45 * sin(rock * TAU * 2.3) * pow(1.0 - rock, 1.65)
	var bounce := sin(PI * ease01((d - 0.66) / 0.13))
	hips.rotation = Vector3.ZERO
	hips.position = Vector3(0, 0.97 + 0.08 * burst - 0.87 * fall, 0)
	hips.scale = Vector3.ONE * (1.0 - 0.70 * fall)
	torso.rotation = Vector3(0.18 * skip - 0.27 * burst + 1.34 * fall, 0, 0)
	head.position = Vector3(0, 1.03 - 0.22 * fall, 0)
	head.rotation = Vector3.ZERO
	arm_l.rotation = Vector3(-0.94, 0, 0.39 + 1.51 * burst - 1.32 * fall)
	arm_r.rotation = Vector3(-0.94, 0, -0.39 - 1.51 * burst + 1.32 * fall)
	leg_l.rotation = Vector3(1.26 * fall, 0, 0.36 * fall)
	leg_r.rotation = Vector3(1.26 * fall, 0, -0.36 * fall)
	_core.scale = Vector3.ONE * (0.93 + 0.46 * skip + 0.67 * burst) * (1.0 - 0.995 * fall)
	_bend.scale = _core.scale
	_bend.visible = form == 3 and fall < 0.91
	if fx != null:
		fx.visible = fall < 0.91
	_cage.rotation = Vector3.ZERO
	_cage.scale = Vector3.ONE * (1.0 - 0.995 * fall)
	_cap.position.y = 0.3 + 0.24 * burst
	_chain_l.rotation = Vector3(0, 0, burst - 1.53 * fall)
	_chain_r.rotation = -_chain_l.rotation
	_lock.rotation.z = 0.34 * skip
	_rib_l.rotation = Vector3(0, 0, burst - 0.8 * fall)
	_rib_r.rotation = -_rib_l.rotation
	for i in BARS:
		var a := TAU * i / BARS
		_bars[i].position = Vector3(0.17 * cos(a), -0.215, 0.17 * sin(a))
		_bars[i].rotation = Vector3(0.31 * skip + 1.46 * burst, PI * 0.5 - a, 0)
	# Lift the centre just enough to keep the rocking rim on the floor.
	var cage: Node3D = props["cage"]
	var rings: Node3D = props["cage/rings"]
	cage.visible = fall > 0.001
	cage.scale = Vector3.ONE * maxf(0.001, 1.59 * fall)
	cage.position.y = 1.62 * (1.0 - land * land) + 0.13 * bounce + 0.49 * absf(sin(tip))
	rings.rotation = Vector3(0.13 * bounce, 0.76 * land + 0.21 * rock, tip)


func on_revive() -> void:
	super()
	_recall_pose(0.0)
