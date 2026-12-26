extends "res://entities/models/quasar.gd"
## Galaxy Eater, a skin for Quasar in three forms (Hungry Spark, Swallowed
## Stars, Spiral Galaxy). The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins/quasar_galaxy_eater.py) and rest at zero turn.
## Quasar's own _core is the star in her chest, _rings[0] the thin ring behind
## her head in every form, _sash the torn end of cloth at her left hip.

const DISC := preload("res://visuals/skins/quasar_galaxy_eater_disc.gdshader")
## Where the galaxy turns: round her waist, leaning a little.
const GALAXY_AT := Vector3(0, 0.10, 0)
const GALAXY_LEAN := Vector3(0.20, 0, -0.16)
const GALAXY_R := 0.88

var _maw: Node3D  ## The mouth round the star in her chest, facing +Z: teeth in every form. Scale it to open and close.
var _stars: Node3D  ## Form 2: the stars she swallowed, on a ring round her shoulders; form 3: five of them, loose. Turn y. Empty in form 1.
var _galaxy: Node3D  ## Form 3 only: the middle of the galaxy round her waist; its Y axis is the disc's. Turn it round its own Y (rotate_object_local).
var _arms: Array[Node3D] = []  ## Form 3 only: the galaxy's four spiral arms of stars, each round the middle: turn y to wind them, scale or move them out to let them fly.
var _crown: Node3D  ## The tip of the hood; forms 2 and 3: a crown of star points on it.
var _cape: Node3D  ## The torn cloak, from the shoulders: turn x to blow it back (positive).
var _sleeve_l: Node3D  ## The hanging end of the left sleeve, from the wrist.
var _sleeve_r: Node3D  ## The right one.

var _disc: MeshInstance3D  ## The galaxy's haze, on _galaxy.
var _disc_mat: ShaderMaterial


func _build() -> void:
	super()
	_maw = pivot(Vector3(0, 0.46, 0.14), torso)
	_stars = pivot(Vector3(0, 0.60, 0), torso)
	_galaxy = pivot(GALAXY_AT, torso)
	_galaxy.rotation = GALAXY_LEAN
	for i in 4:
		_arms.append(pivot(Vector3.ZERO, _galaxy))
	_crown = pivot(Vector3(0, 0.12, 0), head)
	_cape = pivot(Vector3(0, 0.66, -0.17), torso)
	_sleeve_l = pivot(Vector3(0, 0.12, 0), hand_l)
	_sleeve_r = pivot(Vector3(0, 0.12, 0), hand_r)
	_disc_mat = ShaderMaterial.new()
	_disc_mat.shader = DISC
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * GALAXY_R * 2.0
	_disc = part(plane, _disc_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _galaxy)
	_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_disc.visible = false
	acts_recall = true
	stride = 0.49
	foot_lift = 0.072
	motion_style({
		"breath_rate": 2.4, "breath": 0.69, "sway_rate": 1.3, "sway": 0.55,
		"fidget": "tilt", "fidget_every": 7.7, "fidget_len": 2.2,
		"bounce": 0.22, "hip_roll": 0.26, "swagger": 0.53, "nod": -0.25,
		"atk_lean": 0.1, "atk_twist": 0.2, "atk_recoil": 0.9, "atk_follow": 3.0,
		"cast_snap": 1.7, "cast_accent": "recoil", "cast_amp": 0.55,
	})


func _on_form() -> void:
	super()
	_disc.visible = form == 3


func _pose(delta: float) -> void:
	if time > 0.0:
		hips.scale = Vector3.ONE
		torso.scale = Vector3.ONE
		head.scale = Vector3.ONE
		arm_l.scale = Vector3.ONE
		arm_r.scale = Vector3.ONE
		_cape.scale = Vector3.ONE
		_galaxy.scale = Vector3.ONE
	super(delta)
	if time <= 0.0:
		return
	props["stars"].visible = false
	props["spark"].visible = false
	if fx != null:
		fx.visible = true
	if sculpted != null:
		sculpted.stiff[arm_l] = 0.0
		sculpted.stiff[arm_r] = 0.0
	var t := time if not dying else 0.0
	var free := (1.0 - cast_env()) * (1.0 - attack_kick) * (1.0 - windup_blend) if not dying else 0.0
	var walk := move_blend * free
	var still := idle_weight() * free
	var nibble := flourish() * free * (1.0 - recall_w)
	var lean := still * (1.0 - nibble)
	var sniff := pow(maxf(0.0, sin(4.6 * t)), 4.0)
	var lag := gait_wave(-0.91)
	var flutter := sin(t * 3.4)
	_stars.rotation.y = t * (0.57 if form == 3 else 1.2)
	_galaxy.basis = Basis.from_euler(GALAXY_LEAN) * Basis(Vector3.UP, t * 0.69)
	_maw.scale = Vector3.ONE * (1.0 + 0.09 * flutter + 0.25 * cast_env())
	_crown.rotation.z = 0.13 * lag + 0.048 * flutter
	_cape.rotation = Vector3(0.16 + 0.49 * walk + 0.11 * flutter, 0.16 * lag, 0)
	_sleeve_l.rotation.x = 0.16 * flutter - 0.34 * lag
	_sleeve_r.rotation.x = -0.16 * flutter + 0.34 * lag
	for i in 4:
		var part_arm := _arms[i]
		part_arm.position = Vector3.ZERO
		part_arm.scale = Vector3.ONE
		part_arm.rotation.y = 0.16 * sin(t * 1.9 - i * 1.35) - walk * (0.22 + 0.085 * i)
	if form == 1:
		hips.position.y += 0.048 * sniff * lean + 0.13 * absf(gait_wave()) * walk
		torso.rotation.x += (0.16 + 0.17 * sniff) * lean + 0.23 * walk
		head.rotation += Vector3(-0.32 * sniff, 0.62 * sin(t * 2.9), 0.2 * flutter) * lean
		arm_l.rotation.x += 0.51 * lag
		arm_r.rotation.x -= 0.51 * lag
	elif form == 2:
		_belly((lean + 0.72 * walk) * (1.0 - recall_w))
		head.rotation.x += 0.25 * lean
		torso.rotation.z += 0.12 * lag
	else:
		var turn := 0.72 * sin(t * 0.83)
		hips.rotation.y += turn * (lean + walk)
		hips.position.y += (0.12 + 0.035 * sin(t * 2.3)) * walk
		leg_l.rotation *= 1.0 - 0.93 * walk
		leg_r.rotation *= 1.0 - 0.93 * walk
		arm_l.rotation.z += 0.63 * (lean + walk)
		arm_r.rotation.z -= 0.63 * (lean + walk)
		_galaxy.rotation.z += 0.26 * turn * walk
	if nibble > 0.0:
		var ft := flourish_t()
		var glance := sin(PI * ease01((ft - 0.24) / 0.39))
		head.rotation.y = lerpf(head.rotation.y, -0.93 * glance, nibble)
		props["stars"].visible = true
		props["stars/b"].visible = false
		props["stars/c"].visible = false
		_eat(props["stars/a"], arm_l, Vector3(0.76, 1.84, 0.36), ft, nibble)


func _belly(w: float) -> void:
	_arm(arm_l, Vector3(-1.02, -0.93, -0.12), w)
	_arm(arm_r, Vector3(-1.16, 0.94, 0.14), w)
	arm_l.scale = Vector3.ONE * (1.0 - 0.26 * w)
	arm_r.scale = arm_l.scale


func _eat(star: Node3D, arm: Node3D, at: Vector3, phase: float, w: float) -> void:
	var take := ease01(phase / 0.32)
	var bite := ease01((phase - 0.53) / 0.28)
	var swallow := ease01((phase - 0.77) / 0.17)
	star.visible = swallow < 1.0
	var chest := hips.transform * torso.transform
	var mouth := chest * _maw.position
	var palm := at.lerp(mouth + Vector3(0, 0, 0.16), bite)
	palm.y += 0.16 * sin(bite * PI)
	var span := chest.affine_inverse() * palm - arm.position
	var weight := w * take * (1.0 - ease01((phase - 0.79) / 0.21))
	if sculpted != null:
		sculpted.stiff[arm] = maxf(sculpted.stiff[arm], weight)
	var hand := hand_l if arm == arm_l else hand_r
	var reach := Basis(Quaternion(Vector3.DOWN, span.normalized())).scaled(Vector3.ONE * span.length() / hand.position.length())
	arm.transform = arm.transform.interpolate_with(Transform3D(reach, arm.position), weight)
	star.position = (palm + Vector3(0, 0.077, 0.079)).lerp(mouth, swallow)
	star.rotation.z = phase * 4.0
	star.scale = Vector3.ONE * maxf(0.001, 1.65 * w * (1.0 - swallow))
	_maw.scale *= 1.0 + 0.49 * w * (bite - swallow)


func _spark_at(y: float, size: float) -> void:
	var dot: Node3D = props["spark"]
	dot.visible = size > 0.001
	dot.position = Vector3(0, y, 0.08)
	dot.scale = Vector3.ONE * maxf(0.001, size)


func _recall_pose(w: float) -> void:
	if time <= 0.0 or w <= 0.0 or dying:
		return
	var t := recall_t
	var left := recall_left
	var dab := sin(PI * ease01((t - 2.84) / 0.73))
	var hic := sin(PI * ease01((t - 3.59) / 0.37))
	var turn := ease01((t - 3.95) / maxf(0.56, t + left - 5.32))
	var feet := ease01((1.5 - left) / 0.49)
	var hands := ease01((1.18 - left) / 0.39)
	var gulp := ease01((0.93 - left) / 0.43)
	var burp := ease01((0.46 - left) / 0.46)
	hips.position = hips.position.lerp(Vector3(0, hip_height + 0.19 * hic + 0.34 * feet + 1.51 * burp, 0), w)
	hips.rotation = hips.rotation.lerp(Vector3(0, TAU * turn, 0), w)
	torso.rotation = torso.rotation.lerp(Vector3(-0.34 * hic, 0, 0), w)
	head.rotation = head.rotation.lerp(Vector3(0.19 - 0.55 * hic, 0.49 * cos(t * 2.35) * (1.0 - turn), 0), w)
	_arm(arm_l, Vector3(-0.4 - 0.52 * turn, 0, 0.34 + 0.68 * turn), w)
	_arm(arm_r, Vector3(-0.4 - 1.94 * dab, 0.66 * dab, -0.34 - 0.68 * turn), w)
	arm_l.scale = arm_l.scale.lerp(Vector3.ONE, w)
	arm_r.scale = arm_r.scale.lerp(Vector3.ONE * (1.0 - 0.36 * dab), w)
	props["stars"].visible = t < 2.91
	_eat(props["stars/a"], arm_l, Vector3(0.74, 1.85, 0.37), t / 1.23, w)
	_eat(props["stars/b"], arm_r, Vector3(-0.12, 1.91, 0.55), (t - 1.21) / 0.96, w)
	_eat(props["stars/c"], arm_r, Vector3(-0.71, 1.49, 0.37), (t - 2.15) / 0.74, w)
	_galaxy.rotate_object_local(Vector3.UP, TAU * 1.6 * turn * w)
	_stars.rotation.y += TAU * turn * w
	for i in 4:
		_arms[i].rotation.y -= (0.76 + i * 0.37) * turn * w
		_arms[i].scale = Vector3.ONE * (1.0 - 0.79 * turn * w)
	# Pull the hem in first. Keep the upper body at full size until the
	# sleeves have followed the feet into the centre.
	var lower := 1.0 - 0.95 * feet * w
	hips.scale = Vector3.ONE * lower
	torso.scale = Vector3.ONE * (1.0 - 0.989 * gulp * w) / lower
	arm_l.scale *= 1.0 - 0.96 * hands * w
	arm_r.scale *= 1.0 - 0.96 * hands * w
	_cape.scale = Vector3.ONE * (1.0 - 0.94 * feet * w)
	_spark_at(1.36 + 1.51 * burp - 0.105 * sin(TAU * burp), w * ease01((0.89 - left) / 0.34) * (1.55 + 0.52 * sin(PI * burp)))
	if fx != null:
		fx.visible = gulp * w < 0.57


func _death_extra(d: float) -> void:
	transform = Transform3D.IDENTITY
	var hold := ease01(d / 0.13)
	var one := sin(PI * clampf(d / 0.24, 0.0, 1.0))
	var two := sin(PI * clampf((d - 0.23) / 0.26, 0.0, 1.0))
	var pop := ease01((d - 0.49) / 0.16)
	var burst := ease01((d - 0.41) / 0.31)
	var fall := clampf((d - 0.57) / 0.22, 0.0, 1.0)
	var bounce := sin(PI * clampf((d - 0.79) / 0.15, 0.0, 1.0))
	var y := 1.35 - 1.247 * fall * fall + 0.17 * bounce
	hips.position = Vector3(0, lerpf(hip_height, y, pop), 0)
	hips.rotation = Vector3.ZERO
	leg_l.rotation = Vector3.ZERO
	leg_r.rotation = Vector3.ZERO
	_robe.rotation = Vector3.ZERO
	torso.rotation = Vector3(0.23 * hold - 0.49 * two, 0, 0)
	head.rotation = Vector3(0.28 * hold - 0.41 * pop, 0, 0)
	var fling := ease01((d - 0.395) / 0.105)
	_belly(hold * (1.0 - fling))
	_arm(arm_l, Vector3(-0.32, 0, 1.84), fling)
	_arm(arm_r, Vector3(-0.32, 0, -1.84), fling)
	var swell := 1.0 + 0.19 * one + 0.41 * two
	_maw.scale = Vector3.ONE * swell * swell
	torso.scale = Vector3.ONE * swell
	var size := 1.0 - 0.991 * pop
	hips.scale = Vector3.ONE * size
	_galaxy.scale = Vector3.ONE * (1.0 - 0.68 * pop)
	for i in 4:
		var a := TAU * i / 4.0 + 0.53 * burst
		var spread := Vector3(cos(a), 0.21 * sin(3.0 * a), sin(a))
		_arms[i].position = spread * 1.19 * burst * (1.0 - ease01((burst - 0.985) / 0.015)) / (size * _galaxy.scale.x)
		_arms[i].scale = Vector3.ONE * (1.0 - 0.999 * burst) / (size * _galaxy.scale.x)
	_spark_at(y, ease01((d - 0.44) / 0.14) * (1.0 + 1.28 * (1.0 - fall) + 0.34 * bounce))
	if fx != null:
		fx.visible = pop < 0.52


func on_revive() -> void:
	super()
	props["stars"].visible = false
	props["spark"].visible = false
	if fx != null:
		fx.visible = true
