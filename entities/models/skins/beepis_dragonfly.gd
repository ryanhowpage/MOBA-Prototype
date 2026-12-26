extends "res://entities/models/beepis.gd"
## Dragonfly, a skin for Beepis: pivots and idle moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

## Four glass wings: upper left, upper right, lower left, lower right.
## rotation.y beats one forward and back (left: negative goes forward),
## rotation.z lifts it (left: positive).
var _wings: Array[Node3D] = []
var _goggles: Node3D  ## Both compound eyes, bridge and feelers, over the helmet.
var _tail: Array[Node3D] = []  ## The long abdomen: five joints, each a child of the one before. rotation.x curls it up (positive).

const TAIL: Array[Vector3] = [Vector3(0, 0.2, -0.17), Vector3(0, 0.15, -0.33), Vector3(0, 0.07, -0.48), Vector3(0, -0.02, -0.62), Vector3(0, -0.095, -0.77)]


func _build() -> void:
	super()
	for at: Vector3 in [Vector3(0.055, 0.63, -0.265), Vector3(-0.055, 0.63, -0.265), Vector3(0.055, 0.49, -0.275), Vector3(-0.055, 0.49, -0.275)]:
		_wings.append(pivot(at, _torso))
	_goggles = pivot(Vector3(0, 0.87, 0.03), _torso)
	for i in TAIL.size():
		_tail.append(pivot(TAIL[i] - (TAIL[i - 1] if i > 0 else Vector3.ZERO), _tail[i - 1] if i > 0 else _torso))
	acts_recall = true


func _pose(delta: float) -> void:
	super(delta)
	# The wings rest with a slow breath, shiver now and then, and blur when he moves.
	var shiver := pow(maxf(sin(time * 0.8), 0.0), 18.0)
	var beat := 0.05 * sin(time * 1.6) + (0.10 * shiver + 0.24 * move_blend + 0.2 * attack_kick) * sin(time * 46.0)
	for i in _wings.size():
		var side := 1.0 if i % 2 == 0 else -1.0
		var turn := beat if i < 2 else -beat
		_wings[i].rotation = Vector3(0, side * (0.10 + turn), side * (0.05 * sin(time * 1.6 + i) - 0.12 * move_blend))
	for i in _tail.size():
		_tail[i].rotation = Vector3(0.05 * sin(time * 1.4 - i * 0.7) + 0.09 * move_blend, 0.035 * sin(time * 0.9 - i * 0.6), 0)
	_goggles.rotation.z = 0.05 * sin(time * 0.7)
	if time <= 0.0:
		return
	_hips.rotation = Vector3.ZERO
	var free := 1.0 - ease01(maxf(maxf(windup_blend, attack_kick), cast_pulse) * 4.0)
	var dart := fmod(time, 3.2)
	var across := ease01((dart - 0.32) / 0.13) - 1.8 * ease01((dart - 1.47) / 0.19) + 0.8 * ease01((dart - 2.42) / 0.12)
	var scan := across * (1.0 - move_blend)
	var drive := ease01(move_blend)
	var glide := fmod(time, 0.98)
	var zip := ease01(glide / 0.12) - ease01((glide - 0.64) / 0.31)
	var wipe := flourish()
	var rub := sin(4.0 * TAU * motion.fidget_t(time))
	_hips.position = _hips.position.lerp(Vector3(0.21 * scan, 1.15 + 0.13 * drive + 0.07 * absf(scan) + 0.024 * sin(time * 6.0), drive * (0.26 * zip - 0.11)), free)
	_torso.rotation = _torso.rotation.lerp(Vector3(0.09 + drive * (0.27 + 0.23 * zip) + 0.19 * wipe, 0.33 * scan, -0.16 * scan), free)
	_leg_l.rotation.x = lerpf(_leg_l.rotation.x, 0.34 + 0.67 * drive, free)
	_leg_r.rotation.x = lerpf(_leg_r.rotation.x, 0.14 + 0.78 * drive, free)
	_leg_l.position.y *= 1.0 - free
	_leg_r.position.y *= 1.0 - free
	_goggles.rotation.z += (0.17 * scan - 0.13 * rub * wipe) * free
	# Bring the grips together across the lenses. The courier rig solves both elbows.
	var carry := Vector3(-0.08, 0.34, 0.26).lerp(Vector3(-0.36, 0.19, 0.08), drive)
	var barrel := Vector3(0.09, 0.58, -0.14).lerp(Vector3(0.49 + 0.16 * zip, -2.81, 0.28), drive)
	_gun.position = _gun.position.lerp(carry.lerp(Vector3(-0.08 + 0.09 * rub, 0.91, 0.39), wipe), free)
	_gun.rotation = _gun.rotation.lerp(barrel.lerp(Vector3(0, 1.53, 0.19 * rub), wipe), free)
	for i in _wings.size():
		var side := 1.0 if i % 2 == 0 else -1.0
		var stroke := sin(time * 53.0 - (1.6 if i >= 2 else 0.0))
		_wings[i].rotation += Vector3(0, side * (0.16 * stroke + 0.31 * drive), side * (0.18 + 0.24 * stroke))
	for i in _tail.size():
		_tail[i].rotation.x += 0.075 - drive * 0.09
		_tail[i].rotation.y += 0.085 * sin(time * 5.2 - i * 0.65) - 0.13 * scan


func _recall_pose(w: float) -> void:
	var ripple: Node3D = props["ripple"]
	var leave := ease01((1.0 - recall_left) / 0.43) * w
	_hips.visible = leave < 0.995
	_hips.scale = Vector3.ONE * maxf(0.01, 1.0 - leave)
	if fx != null:
		fx.visible = _hips.visible
	ripple.visible = leave > 0.22
	ripple.scale = Vector3.ONE
	ripple.position = Vector3.ZERO
	if w <= 0.0:
		return
	var lift := ease01((recall_t - 0.68) / 0.74)
	var middle := recall_t / maxf(0.1, recall_t + recall_left - 1.0)
	var dart := ease01((middle - 0.30) / 0.052) - 2.0 * ease01((middle - 0.50) / 0.065) + ease01((middle - 0.71) / 0.045)
	var look := ease01((middle - 0.74) / 0.14)
	var flick := sin(recall_t * 67.0) * leave * (1.0 - leave)
	_hips.position = _hips.position.lerp(Vector3(0.63 * dart + flick, 1.04 + 0.44 * lift + 0.04 * sin(6.0 * recall_t) + 0.34 * leave, 0), w)
	_torso.rotation = _torso.rotation.lerp(Vector3(0.26 - 0.78 * look, 0.64 * dart, -0.32 * dart), w)
	_gun.rotation = _gun.rotation.lerp(Vector3(0.4, 1.01, -0.27), w)
	_gun.position = _gun.position.lerp(Vector3(-0.12, 0.25, 0.25), w)
	_leg_l.rotation.x = lerpf(_leg_l.rotation.x, 0.7 * lift, w)
	_leg_r.rotation.x = lerpf(_leg_r.rotation.x, 0.43 * lift, w)
	var phase := 4.0 * recall_t + 16.0 * pow(minf(recall_t, 1.6), 2) + 55.2 * maxf(0, recall_t - 1.6)
	for i in _wings.size():
		var side := 1.0 if i % 2 == 0 else -1.0
		var beat := sin(phase - (1.3 if i >= 2 else 0.0))
		_wings[i].rotation = _wings[i].rotation.lerp(Vector3(0, side * (0.29 * beat - 0.15), side * (0.29 + 0.66 * beat)), w)
	var rise := ease01((0.85 - recall_left) / 0.85)
	ripple.position.y = (0.32 + 0.62 * rise) * w
	ripple.scale = Vector3(1.0 + 0.72 * rise, 1, 1).lerp(Vector3.ONE, 1.0 - w)


func _death_extra(d: float) -> void:
	super(d)
	scale = Vector3.ONE
	rotation.x = 0.0
	var fall := ease01((d - 0.18) / 0.64)
	var rock := sin(d * 14.0) * (1.0 - fall)
	_hips.position = Vector3(0.33 * rock, 1.19 - 0.84 * fall, -0.24 * fall)
	_hips.rotation = Vector3(1.53 * fall, 0.26 * fall, 0.48 * rock)
	_leg_l.rotation.x = 0.32 * (1.0 - fall)
	_leg_r.rotation.x = 0.16 * (1.0 - fall)
	for i in _wings.size():
		var side := 1.0 if i % 2 == 0 else -1.0
		var stop := ease01((d - 0.055 * i) / 0.1)
		var fold := ease01((d - 0.24 - i * 0.03) / 0.36)
		var last := 1.0 - ease01((d - 0.79) / 0.19) if i == 0 else 0.0
		# Fold along the spine. The upper pair starts 31 degrees higher.
		var closed := -1.59 if i < 2 else -0.89
		var sweep := lerpf(0.18, -0.38, fold) + 0.97 * last * fold
		var roll := lerpf(0.17, closed + 0.71 * last, fold)
		_wings[i].rotation = _wings[i].rotation.lerp(Vector3(0, side * sweep, side * roll), stop)
	for i in _tail.size():
		_tail[i].rotation = _tail[i].rotation.lerp(Vector3(-1.14 if i == 0 else 0.1, -0.12, 0), fall)
	_goggles.rotation.z *= 1.0 - fall


func on_revive() -> void:
	super()
	_recall_pose(0.0)
