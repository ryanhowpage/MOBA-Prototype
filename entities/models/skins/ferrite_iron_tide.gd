extends "res://entities/models/ferrite.gd"
## Iron Tide, a Flagship skin for Ferrite. First the rusted statue from the
## harbor wall, then the same statue with black filings climbing it, then a
## sea lord of liquid iron. His horseshoe magnet is a trident's head from the
## second form on: it rides on _magnet and moves as the magnet does.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins); each
## form fills only its own.

var _gull: Node3D  ## Form 1: the gull on his left shoulder, at its feet.
var _gull_head: Node3D
var _tide_l: Node3D  ## Forms 2 and 3: the filings that stand up on his shoulders, at their root.
var _tide_r: Node3D
var _wave: Node3D  ## Forms 2 and 3: the wave of filings at his back, hinged at the hips. Negative x lifts it.
var _crest: Node3D  ## Its curling top.
var _crown: Node3D  ## Form 3: the trident crown.


func _build() -> void:
	super()
	_gull = pivot(Vector3(0.42, 0.80, 0.0), torso)
	_gull_head = pivot(Vector3(0, 0.150, 0.075), _gull)
	_tide_l = pivot(Vector3(0.40, 0.66, 0.0), torso)
	_tide_r = pivot(Vector3(-0.40, 0.66, 0.0), torso)
	_wave = pivot(Vector3(0, 0.10, -0.24), torso)
	_crest = pivot(Vector3(0, 0.46, -0.20), _wave)
	_crown = pivot(Vector3(0, 0.12, 0.0), head)
	acts_recall = true
	death_style = "power_down"
	stride = 0.53
	arm_swing = 0.24
	foot_lift = 0.09
	motion_style({
		"breath_rate": 1.24, "breath": 0.64, "sway_rate": 1.09, "sway": 0.52,
		"fidget": "tilt", "fidget_every": 5.8, "fidget_len": 2.37, "bounce": 0.0,
		"hip_roll": 0.12, "swagger": 0.54, "nod": 0.0, "atk_follow": 6.3,
		"cast_snap": 3.7, "cast_accent": "snap",
	})


func _pose(delta: float) -> void:
	if time > 0.0:
		_restore_iron()
	super(delta)
	if time <= 0.0:
		return
	var live := 1.0 - smoothstep(0.0, 0.5, death_t) if dying else 1.0
	var walk := minf(stride_scale, 1.0)
	var cast := cast_env() if cast_pulse > 0.0 else 0.0
	_gull.rotation = Vector3(0.10 * walk * sin(gait_phase * 2.0) - 0.25 * cast, 0.25 * sin(time * 0.5), -0.05 * walk * sin(gait_phase)) * live
	_gull_head.rotation = Vector3(0.12 * sin(time * 2.1), 0.7 * sin(time * 0.9) * absf(sin(time * 0.4)), 0) * live
	# Filings stand up when he casts or strikes, and breathe when he rests.
	var rise := 1.0 + (0.05 * sin(time * 1.7) + 0.30 * cast + 0.18 * attack_kick + 0.08 * windup_blend) * live
	_tide_l.scale = Vector3(1, rise, 1)
	_tide_r.scale = Vector3(1, rise, 1)
	_wave.rotation = Vector3(0.05 * sin(time * 1.1) + 0.12 * walk - 0.16 * cast, 0, 0.05 * walk * sin(gait_phase)) * live
	_crest.rotation = Vector3(0.10 * sin(time * 1.1 - 0.8) + 0.10 * walk * sin(gait_phase * 2.0) + 0.30 * cast, 0, 0) * live
	_crown.rotation = Vector3(0, 0, 0.02 * sin(time * 1.3)) * live
	if dying:
		return
	var free := 1.0 - ease01(4.0 * maxf(maxf(attack_kick, windup_blend), cast))
	var still := idle_weight() * free
	var lift := ease01(flourish() * 1.6) * still
	var swell := sin(time * 1.69)
	var grind := sin(time * 1.24) + 0.05 * sin(time * 13.4)
	var roll := gait_wave(-0.62)
	var pulse := fposmod(time * 0.32, 1.0)
	var crawl := smoothstep(0.05, 0.69, pulse) * (1.0 - smoothstep(0.74, 0.97, pulse))
	var shake := sin(pulse * 63.0) * smoothstep(0.59, 0.74, pulse) * (1.0 - smoothstep(0.82, 1.0, pulse))
	match form:
		1:
			torso.rotation = torso.rotation.lerp(Vector3(0.054 * grind + 0.055 * walk, -0.28 + 0.09 * step, -0.057 * roll), free)
			arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.15 + 0.12 * step, 0, -0.24), free)
			head.rotation.y += 0.36 * still
			_gull.rotation.z -= 0.12 * roll
		2:
			_wave.rotation.x -= 0.53 * crawl
			_crest.rotation.z += 0.39 * shake
			_tide_l.scale.y += free * (1.17 * crawl - 0.56)
			_tide_r.scale.y += free * (0.97 * crawl - 0.53 + 0.22 * shake)
			torso.rotation.z += free * (0.19 * shake + 0.14 * roll)
			arm_l.rotation.z += free * (0.31 + 0.74 * crawl + 0.26 * shake)
			arm_r.rotation.z -= free * (0.26 + 0.58 * crawl - 0.25 * shake)
		3:
			hips.rotation.z += free * (0.14 * roll + 0.045 * swell)
			torso.rotation.z += free * (0.15 * gait_wave(-1.53) + 0.09 * sin(time * 1.69 - 1.1))
			head.rotation.z -= free * (0.17 * roll + 0.1 * swell)
			_wave.rotation.x -= 0.26 * swell + 0.28 * gait_wave(-0.94)
			_crest.rotation.x += 0.39 * sin(time * 1.69 - 1.39)
			arm_r.rotation.z -= free * (0.46 + 0.29 * swell)
			arm_l.rotation.z += free * (0.39 - 0.21 * swell)
			# The prongs stay upright while the mantle rolls past them.
			var body := hips.transform * torso.transform
			var fixed := body.affine_inverse() * Transform3D(Basis.IDENTITY, Vector3(0, 1.52, -0.32))
			_magnet.transform = _magnet.transform.interpolate_with(fixed, still)
	var statue := maxf(lift, free * (1.0 - 0.57 * walk) if form == 1 else 0.0)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-1.43 - 0.26 * lift + 0.036 * grind, 0.78, 0.83), statue)
	hand_l.rotation.y = 1.92 * lift
	_tide_l.scale.y += 1.04 * lift
	_tide_r.scale.y += 0.55 * lift


func _restore_iron() -> void:
	hips.scale = Vector3.ONE
	arm_l.position = arm_r.position * Vector3(-1, 1, 1)
	arm_l.scale = Vector3.ONE
	arm_r.scale = Vector3.ONE
	head.scale = Vector3.ONE
	hand_l.rotation = Vector3.ZERO
	_magnet.scale = Vector3.ONE
	_gull.scale = Vector3.ONE


func _recall_pose(w: float) -> void:
	var tide: Node3D = props["tide"]
	tide.visible = w > 0.0
	props["pool"].visible = false
	props["trident"].visible = false
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		return
	var t := recall_t
	var beat := pow(0.5 - 0.5 * cos(5.32 * t), 2.0)
	var flood := ease01((1.5 - recall_left) / 0.52)
	var melt := ease01((1.29 - recall_left) / 0.57)
	var drain := ease01((0.74 - recall_left) / 0.74)
	var radius := maxf(0.002, w * ease01(t / 0.48) * (1.0 - 0.96 * drain))
	tide.scale = Vector3(radius, w * (1.0 - 0.91 * drain), radius)
	tide.position.y = 1.34 * drain
	tide.rotation.y = 0.21 * t + 0.42 * drain
	_surge(props["tide/a"], t, 0.0, 1.15, flood)
	_surge(props["tide/b"], t, 0.76, 1.89, flood)
	_surge(props["tide/c"], t, 1.77, 2.65, flood)
	torso.rotation = torso.rotation.lerp(Vector3(-0.09 * beat, -0.31, 0.04), w)
	head.rotation = head.rotation.lerp(Vector3(-0.16 * beat - 0.38 * flood, 0.49, 0), w)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-1.48 - 0.31 * beat - 0.82 * melt, 0.81, 0.79), w)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.2, 0, -0.26 - 0.44 * beat), w)
	hand_l.rotation.y = lerpf(hand_l.rotation.y, 1.84, w)
	_tide_l.scale.y = lerpf(_tide_l.scale.y, 0.65 + 1.39 * beat, w)
	_tide_r.scale.y = lerpf(_tide_r.scale.y, 0.65 + 1.14 * beat, w)
	_wave.rotation.x = lerpf(_wave.rotation.x, -0.44 * beat, w)
	hips.position.y = lerpf(hips.position.y, hip_height * (1.0 - melt), w)
	hips.scale = Vector3.ONE * (1.0 - 0.999 * melt * w)
	if fx != null:
		fx.visible = w * melt < 0.32


func _surge(ring: Node3D, t: float, lag: float, high: float, flood: float) -> void:
	var crest := pow(0.5 - 0.5 * cos(5.32 * (t - 0.35 * lag)), 2.0)
	var climb := ease01((t - lag) / 1.9)
	ring.scale.y = lerpf(0.04 + climb * (high + 0.88 * crest), 2.0 + high * 1.45, flood)
	ring.rotation.y = 0.21 * sin(2.66 * t - lag)


func _death_extra(d: float) -> void:
	transform = Transform3D.IDENTITY
	var pool: Node3D = props["pool"]
	var spear: Node3D = props["trident"]
	var spread := ease01(d / 0.49)
	var sag := ease01(d / 0.34)
	var run := ease01((d - 0.13) / 0.41)
	var sink := ease01((d - 0.23) / 0.45)
	var crown := ease01((d - 0.43) / 0.25)
	var tilt := ease01((d - 0.68) / 0.25)
	var angle := -0.49 * tilt - 0.076 * sin(PI * ease01((d - 0.74) / 0.19))
	pool.visible = true
	pool.scale = Vector3.ONE * maxf(0.002, spread)
	spear.visible = form != 1
	spear.rotation.z = angle
	spear.scale = Vector3.ONE * maxf(0.001, ease01((d - 0.17) / 0.36))
	hips.position = Vector3(0, hip_height * (1.0 - sink), 0)
	hips.rotation = Vector3.ZERO
	hips.scale = Vector3.ONE * (1.0 - 0.997 * sink)
	torso.rotation = Vector3(0.29 * sag, 0, 0.13 * run)
	head.rotation = Vector3(0.41 * run, 0, 0)
	head.scale = Vector3.ONE * (1.0 - 0.99 * crown)
	_magnet.scale = Vector3.ONE * (1.0 - 0.999 * run)
	_magnet.rotation = Vector3.ZERO
	_filings.rotation = Vector3.ZERO
	_gull.scale = Vector3.ONE * (1.0 - 0.998 * sag)
	_tide_l.scale.y = 1.0 - 0.97 * sag
	_tide_r.scale.y = 1.0 - 0.97 * sag
	arm_r.rotation = Vector3(-0.32 * sag, 0, -0.29 - 0.28 * run)
	arm_r.scale = Vector3(1.0 - 0.98 * run, 1.0 + 0.24 * sag, 1.0 - 0.98 * run)
	arm_l.rotation = Vector3(-0.35, 0, 0.39 + 0.32 * sag)
	if form == 1:
		# Leave the statue's real arm standing in the pool as its parent melts.
		var carrier := hips.transform * torso.transform
		var arm := Transform3D(Basis.from_euler(Vector3(-1.46 - 1.68 * sag, 0.51 * (1.0 - sag), 0.83 * (1.0 - sag))), carrier * arm_l.position)
		arm.origin = arm.origin.lerp(Vector3.ZERO, run)
		arm.basis = Basis(Vector3.BACK, angle) * arm.basis
		arm_l.transform = carrier.affine_inverse() * arm
	else:
		arm_l.scale = arm_r.scale
	_jaw.rotation.x = -0.24 * sag
	_tags.rotation = Vector3.ZERO
	_chain.rotation = Vector3.ZERO
	if fx != null:
		fx.visible = d < 0.45


func on_revive() -> void:
	super()
	_restore_iron()
	_recall_pose(0.0)
