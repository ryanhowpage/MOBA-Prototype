extends "res://entities/models/umbra.gd"
## Total Eclipse (Flagship), a skin for Umbra: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). The
## sun behind his disc is on Umbra's own _halo, the cape on his _mantle.

var _disk: Node3D  ## The moon that covers his sun: slide it along X (and a little Y) across his face.
var _cape: Node3D  ## The long cape at his shoulders. rotation.x swings it back (positive).
var _cape_l: Node3D  ## Its left half, from the shoulder. rotation.y folds it round him.
var _cape_r: Node3D  ## Its right half.


func _build() -> void:
	super()
	_disk = pivot(Vector3(0, 0.02, 0.10), head)
	_cape = pivot(Vector3(0, 0.62, -0.20), torso)
	_cape_l = pivot(Vector3(0.14, -0.02, 0), _cape)
	_cape_r = pivot(Vector3(-0.14, -0.02, 0), _cape)
	acts_recall = true
	death_style = "power_down"
	stride = 0.51
	foot_lift = 0.045
	lean = 0.0
	motion_style({
		"breath_rate": 0.93, "breath": 0.48, "sway_rate": 0.5, "sway": 0.26,
		"fidget": "chest", "fidget_every": 8.4, "fidget_len": 3.2,
		"bounce": 0.0, "hip_roll": 0.0, "swagger": 1.0, "nod": 0.0, "tilt": 0.0,
		"atk_lean": 0.3, "atk_twist": 0.9, "atk_recoil": 0.3, "atk_follow": 2.2,
		"cast_snap": 1.6, "cast_accent": "dip", "cast_amp": 1.8,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	hips.scale = Vector3.ONE
	var action := maxf(maxf(windup_blend, attack_kick), cast_env())
	var quiet := 1.0 - ease01(4.0 * action)
	var stage := float(form - 1) * 0.5
	var edge := 1.06 * (1.0 - stage)
	var u := flourish_t()
	var hand := ease01(flourish() * 1.84)
	var sweep := smoothstep(0.21, 0.8, u)
	var flare := hand * sin(PI * sweep)
	var late := gait_wave(-1.13)
	var drift := 0.03 * sin(time * 0.83)
	_disk.position = Vector3((drift + 0.08 * flare) * (1.0 - stage), 0.02 + 0.015 * flare, 0.10)
	_halo.rotation.z = lerpf(_halo.rotation.z, drift * (1.0 - stage), quiet)
	_halo.scale *= 1.0 + 0.24 * flare
	_cape.rotation = Vector3((0.28 + 0.22 * stage) * move_blend + drift + 0.19 * action, -0.16 * late, 0)
	_cape_l.rotation = Vector3(0.18 * late, -0.31 * edge, 0.09 * late + drift)
	_cape_r.rotation = Vector3(-0.18 * gait_wave(-1.65), 0.14 * edge, 0.09 * late - drift)
	if quiet <= 0.0 or dying:
		return
	# Narrow in profile at first contact, square and almost motionless at totality.
	hips.position.y = lerpf(hips.position.y, hip_height + 0.022, quiet)
	hips.rotation = hips.rotation.lerp(Vector3.ZERO, quiet)
	torso.rotation = torso.rotation.lerp(Vector3(0, edge * (1.0 - 0.42 * hand), -0.06 * edge), quiet)
	head.rotation = head.rotation.lerp(Vector3(-0.09 * hand, -0.66 * edge * (1.0 - 0.42 * hand), 0), quiet)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.17 + 0.1 * late, 0, 0.13 + 0.24 * stage), quiet)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.41 - 0.1 * late, 0, -0.13 - 0.24 * stage), quiet)
	reach_for(arm_r, Vector3(-0.47 + 0.72 * sweep, 0.88 + 0.04 * flare, 0.42), hand * quiet)
	for shoulder in _pauldrons:
		shoulder.rotation = shoulder.rotation.lerp(Vector3.ZERO, quiet)


func _shadow(on: bool) -> void:
	# Resolve the live sculpt every frame. A level-up can replace it mid-transit.
	if sculpted != null:
		if on:
			sculpted.body.material_override = mat_trim
		elif sculpted.body.material_override == mat_trim:
			sculpted.body.material_override = null
	if fx != null:
		fx.visible = not on


func _recall_pose(w: float) -> void:
	var sun: Node3D = props["sun"]
	var moon: Node3D = props["sun/moon"]
	sun.visible = w > 0.0
	if w <= 0.0:
		_shadow(false)
		return
	var dawn := ease01(recall_t / 0.74)
	var cover := ease01((recall_t - 0.43) / 3.38)
	var pass_by := ease01((1.5 - recall_left) / 1.32)
	var vanish := ease01((1.5 - recall_left) / 0.63)
	var rise := ease01((1.23 - recall_left) / 1.23)
	var weight := w * cover
	var size := 1.0 - 0.996 * vanish * w
	_shadow(weight > 0.59)
	# Angle the two discs together so the moon fully obscures the pale centre.
	sun.rotation = Vector3(-0.47, 0, 0)
	sun.scale = Vector3.ONE * maxf(0.002, w * dawn)
	sun.position = Vector3(0, 1.36 + 0.78 * rise, -0.63 + 0.20 * vanish) - sun.basis * Vector3(0, 1.72, -0.45)
	moon.position = Vector3(-1.15 * (1.0 - cover) + 1.06 * pass_by, 1.72, -0.4 + 0.12 * vanish)
	moon.scale = Vector3.ONE * (0.56 + 0.44 * cover - 0.41 * pass_by)
	hips.scale = Vector3(1.0 - 0.29 * weight, 1.0 - 0.23 * weight, 1.0 - 0.91 * weight) * size
	hips.position = hips.position.lerp(Vector3(0, 0.95 + 0.38 * vanish, -0.13 * cover), w)
	hips.rotation = hips.rotation.lerp(Vector3.ZERO, w)
	torso.rotation = torso.rotation.lerp(Vector3(0, 0.64 * (1.0 - cover), 0), w)
	head.rotation = head.rotation.lerp(Vector3(0.16 * cover, -0.35 * (1.0 - cover), 0), w)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.38 - 1.09 * cover, -0.78 * cover, 0.98 - cover), w)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.38 - 0.91 * cover, 0.79 * cover, cover - 0.98), w)
	_cape.rotation = _cape.rotation.lerp(Vector3.ZERO, w)
	_cape_l.rotation = _cape_l.rotation.lerp(Vector3(0, -0.79 * cover, 0), w)
	_cape_r.rotation = _cape_r.rotation.lerp(Vector3(0, 0.79 * cover, 0), w)
	_disk.position = _disk.position.lerp(Vector3(0, 0.02, 0.1), w)
	_halo.rotation = _halo.rotation.lerp(Vector3.ZERO, w)
	_halo.scale = _halo.scale.lerp(Vector3.ONE, w)
	for shoulder in _pauldrons:
		shoulder.rotation = shoulder.rotation.lerp(Vector3.ZERO, w)


func _death_extra(d: float) -> void:
	transform = Transform3D.IDENTITY
	var spark := ease01((d - 0.11) / 0.11)
	var recoil := ease01((d - 0.2) / 0.25)
	var grasp := ease01((d - 0.25) / 0.22)
	var buckle := ease01((d - 0.44) / 0.34)
	var fold := ease01((d - 0.56) / 0.35)
	var fade := ease01((d - 0.68) / 0.29)
	var edge := (3 - form) * 0.53 * (1.0 - recoil)
	hips.position = Vector3(-0.28 * buckle, 0.95 - 0.73 * buckle - 0.18 * fade, 0)
	hips.rotation = Vector3(1.29 * fold, 0, 0)
	leg_l.rotation = Vector3(1.41 * buckle - 1.29 * fold, -0.18 * buckle, 0)
	leg_r.rotation = Vector3(1.41 * buckle - 1.29 * fold, 0.18 * buckle, 0)
	torso.rotation = Vector3(0.29 * buckle, edge - 0.51 * recoil, 0.42 * recoil)
	head.rotation = Vector3(0.31 * recoil, -0.68 * edge - 0.56 * recoil, 0.22 * recoil)
	arm_l.rotation = Vector3(-0.22 - 0.71 * fold, 0, 0.32 + 0.38 * recoil)
	arm_r.rotation = Vector3(-0.37, 0, -0.24)
	reach_for(arm_r, Vector3(0.31, 0.63, 0.16), grasp)
	_cape.rotation = Vector3(-0.34 * fold, 0, 0.26 * buckle)
	_cape_l.rotation = Vector3.ZERO
	_cape_r.rotation = Vector3.ZERO
	_disk.position = Vector3(-0.04 * recoil, 0.02, 0.1)
	_halo.rotation = Vector3.ZERO
	_halo.scale = Vector3.ONE * (1.0 - 0.84 * buckle)
	_mantle.rotation = Vector3.ZERO
	_cone.rotation = Vector3.ZERO
	_charms.rotation = Vector3.ZERO
	for shoulder in _pauldrons:
		shoulder.rotation = Vector3.ZERO
	# The same sun that crossed his visor breaks through the shoulder seam.
	# As the figure folds, lay the two discs flat with their rims just offset.
	var sun: Node3D = props["sun"]
	var moon: Node3D = props["sun/moon"]
	sun.visible = spark > 0.0
	var at := hips.transform * torso.transform * Vector3(0.36, 0.72, 0.17)
	sun.rotation = Vector3(-0.55 - 1.02 * fold, 0, 0)
	sun.scale = Vector3.ONE * maxf(0.002, 0.15 * spark - 0.08 * grasp + 0.59 * fold)
	sun.position = at.lerp(Vector3(0, 0.034, 0.12), fold) - sun.basis * Vector3(0, 1.72, -0.45)
	moon.position = Vector3(-0.29 * fold, 1.72, -0.4)
	moon.scale = Vector3.ONE * maxf(0.002, 1.12 * fold)
	hips.scale = Vector3(1.0 - 0.68 * buckle, 1.0, 1.0 - 0.52 * buckle) * (1.0 - 0.997 * fade)
	_shadow(buckle > 0.32)


func on_revive() -> void:
	super()
	_recall_pose(0.0)
