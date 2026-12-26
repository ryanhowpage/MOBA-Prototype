extends "res://entities/models/lumen.gd"
## Guardian Angel, a skin for Lumen, in three forms: a paper ornament, a
## porcelain angel, an angel of light. The default's _fins are the first pair of
## wings. Pivots of its own, for the animators (a form that has nothing on one
## leaves it empty):
##   _up[i], _low[i]   form 3: the wings above and below the first pair (right,
##                then left, like _fins), from their roots; rotation.z flaps
##   _halo        the halo over it: a ring, a gold hoop with rays
##   _hands       form 3: the halo of eight hands behind it; turn it round Z
##   _gown        the gown under it, from its waist

var _up: Array[Node3D] = []
var _low: Array[Node3D] = []
var _halo: Node3D
var _hands: Node3D
var _gown: Node3D


func _build() -> void:
	super()
	for side in [-1.0, 1.0]:
		_up.append(pivot(Vector3(0.24 * side, 0.22, -0.20), _drone))
		_low.append(pivot(Vector3(0.26 * side, -0.20, -0.18), _drone))
	_halo = pivot(Vector3(0, 0.56, -0.04), _drone)
	_hands = pivot(Vector3(0, 0.06, -0.30), _drone)
	_gown = pivot(Vector3(0, -0.24, 0), _drone)
	acts_recall = true
	death_style = "power_down"
	motion_style({
		"breath_rate": 1.31, "breath": 0.54, "sway_rate": 0.91, "sway": 0.45,
		"fidget": "bob", "fidget_every": 7.0, "fidget_len": 2.6,
		"bounce": 0.0, "hip_roll": 0.0, "swagger": 0.8, "nod": 0.3, "crouch": 0.2, "tilt": 0.2,
		"atk_lean": 0.4, "atk_recoil": 0.3, "atk_follow": 3.6,
		"cast_snap": 3.2, "cast_accent": "rise", "cast_amp": 1.2,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	_drone.scale = Vector3.ONE
	_tool_l.position = Vector3(0.26, -0.24, 0.17)
	_tool_r.position = Vector3(-0.26, -0.24, 0.17)
	var run := move_blend
	var action := maxf(maxf(attack_kick, windup_blend), cast_env())
	var free := 1.0 - ease01(4.0 * action)
	var sway := sin(time * 1.32)
	var paper := form == 1
	var porcelain := form == 2
	var phase := time * 1.65 + 0.36 * sin(time * 2.4)
	var stroke := sin(time * 3.4) * run
	var clasp := ease01(flourish() * 2.5)
	var shelter := smoothstep(0.2, 0.48, flourish_t()) * ease01(flourish() * 1.7)
	var rock := 0.15 * sway + 0.24 * gait_wave(-0.71) if paper else 0.051 * sway
	_drone.rotation = _drone.rotation.lerp(Vector3(0.14 * run + 0.18 * clasp, -0.24 * shelter, rock), free)
	_drone.position.y = lerpf(_drone.position.y, HOVER + 0.042 * sway + 0.096 * stroke, free)
	_drone.position.x = lerpf(_drone.position.x, -0.064 * sway, free)
	_tool_l.rotation.z += free * (0.47 if paper else 0.13)
	_tool_r.rotation.z -= free * (0.47 if paper else 0.13)
	_prayer(clasp)
	for i in 2:
		var q := -1.0 if i == 0 else 1.0
		var beat := 0.13 * sin(phase) + 0.42 * stroke
		var tuck := 0.14
		if paper:
			beat = 0.035 * stroke
			tuck = 0.0
		elif porcelain:
			tuck = 0.74 + 0.14 * sway
			beat *= 0.59
		_fins[i].rotation = _fins[i].rotation.lerp(Vector3(0, q * tuck, q * beat), free)
		_up[i].rotation = Vector3(0, q * 0.11, q * (0.18 * sin(phase + 0.74) + 0.37 * stroke + 0.41 * action))
		_low[i].rotation = Vector3(0, q * 0.13, q * (0.16 * sin(phase - 0.78) + 0.33 * sin(time * 3.4 - 0.45) * run + 0.3 * action))
	# One wing comes forward over the joined hands, the other counterbalances.
	_fins[1].rotation = _fins[1].rotation.lerp(Vector3(-0.17, -1.75, 0.41), shelter)
	_fins[0].rotation.z -= 0.24 * shelter
	_halo.rotation = Vector3(0.05 * sway + 0.13 * clasp, 0, -0.4 * rock)
	_hands.rotation.z = 0.19 * time
	_gown.rotation = Vector3(0.42 * run + 0.074 * stroke, 0, -0.54 * rock)


func _prayer(w: float) -> void:
	for i in 2:
		var q := -1.0 if i == 0 else 1.0
		var arm := _tool_l if i == 1 else _tool_r
		arm.position = arm.position.lerp(Vector3(0.175 * q, -0.16, 0.2), w)
		arm.rotation = arm.rotation.lerp(Vector3(-0.74, -0.86 * q, -0.24 * q), w)


func _fold_wings(i: int, top: float, middle: float, bottom: float) -> void:
	var q := -1.0 if i == 0 else 1.0
	_up[i].rotation = _up[i].rotation.lerp(Vector3(0.17, -2.0 * q, -0.63 * q), top)
	_fins[i].rotation = _fins[i].rotation.lerp(Vector3(0.14, -2.23 * q, -0.16 * q), middle)
	_low[i].rotation = _low[i].rotation.lerp(Vector3(-0.16, -2.02 * q, 0.57 * q), bottom)


func _recall_pose(w: float) -> void:
	var palms: Node3D = props["hands"]
	palms.visible = w > 0.0
	props["paper"].visible = false
	_shadow.visible = true
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		return
	var bow := ease01(recall_t / 0.87)
	var gather := ease01((recall_t - 0.56) / 1.63)
	var lift := ease01((1.5 - recall_left) / 1.38)
	var vanish := ease01((1.34 - recall_left) / 0.66)
	var release := ease01((0.72 - recall_left) / 0.72)
	var spread := 0.55 - 0.92 * gather + 0.96 * release
	var pulse := 0.025 * sin(recall_t * 2.35)
	palms.scale = Vector3.ONE * maxf(0.002, w * ease01(recall_t / 0.91))
	palms.position.y = 0.86 * lift + 0.03 * gather
	props["hands/l"].rotation = Vector3(0, 0.42, -spread - pulse)
	props["hands/r"].rotation = Vector3(0, -0.42, spread + pulse)
	_drone.position = _drone.position.lerp(Vector3(0, HOVER - 0.32 * gather + 0.86 * lift + pulse, 0), w)
	_drone.rotation = _drone.rotation.lerp(Vector3(0.49 * bow, 0, 0), w)
	_drone.scale = Vector3.ONE * lerpf(1.0, (1.0 - 0.43 * gather) * (1.0 - 0.997 * vanish), w)
	_prayer(bow * w)
	for i in 2:
		_fold_wings(i, gather * w, gather * w, gather * w)
	_gown.rotation.x = lerpf(_gown.rotation.x, -0.47 * bow, w)
	_halo.rotation.x += 0.16 * bow * w
	_shadow.visible = vanish * w < 0.9
	if fx != null:
		fx.visible = w * gather < 0.78


func _death_extra(d: float) -> void:
	transform = Transform3D.IDENTITY
	var kneel := ease01((d - 0.13) / 0.39)
	var bow := ease01((d - 0.4) / 0.31)
	var flat := ease01((d - 0.51) / 0.2)
	var change := ease01((d - 0.62) / 0.11)
	var draft := sin(PI * ease01((d - 0.76) / 0.21))
	_drone.position = Vector3(0, HOVER - 0.65 * kneel - 0.46 * bow, 0.22 * bow)
	_drone.rotation = Vector3(0.28 * kneel + 1.29 * bow, 0, 0)
	_drone.scale = Vector3(1.0 - 0.34 * flat, 1.0 - 0.31 * kneel, 1.0 - 0.96 * flat) * (1.0 - 0.997 * change)
	_prayer(ease01(d / 0.22))
	for i in 2:
		var t := d - 0.075 * i
		_fold_wings(i, ease01(t / 0.2), ease01((t - 0.12) / 0.23), ease01((t - 0.25) / 0.21))
	_gown.rotation = Vector3(0.64 * kneel * (1.0 - bow), 0, 0)
	_halo.rotation = Vector3(0.36 * kneel * (1.0 - bow), 0, 0)
	_hands.rotation.z = 0.66 * kneel
	_shadow.visible = d < 0.45
	_shadow.scale = Vector3(1.0 - kneel * 0.86, 0.04, 1.0 - kneel * 0.86)
	_tag.rotation = Vector3.ZERO
	_antenna.rotation = Vector3.ZERO
	_ring.rotation = Vector3.ZERO
	for m in _motes:
		m.scale = Vector3.ONE * maxf(0.002, 1.0 - kneel)
		m.rotation = Vector3.ZERO
	if fx != null:
		fx.visible = d < 0.4
	var paper: Node3D = props["paper"]
	paper.visible = change > 0.0
	paper.position = Vector3(0, 0, 0.22)
	paper.rotation.y = PI
	paper.scale = Vector3.ONE * maxf(0.001, 2.17 * change)
	var wing: Node3D = paper.get_node("wing")
	wing.rotation.z = 0.94 * draft


func on_revive() -> void:
	super()
	for m in _motes:
		m.scale = Vector3.ONE
	_recall_pose(0.0)
