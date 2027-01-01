extends "res://entities/models/regolith.gd"
## Regolith's Dragonworks skin (Flagship): the mining rig rebuilt as a dragon.
## A neck and a head with a jaw on hinges stand where the cab was, the ore
## moves the fins along its back, and the later forms open two wings (an arm
## and a hand each) and a tail of three links. The rig, the clamp and the
## drill are his own and move as they always do.

## Rest places, in the body's space (a jaw in the head's, a wing's hand in the
## wing's, a tail link in the one before it). The mesh is built round these.
const HEAD := Vector3(0, 0.99, 0.06)
const JAW := Vector3(0, -0.045, 0.02)
const WING := Vector3(0.35, 0.91, -0.45)
const HAND := Vector3(0.52, 0.52, -0.09)
const TAIL := [Vector3(0, 0.14, -0.5), Vector3(0.12, -0.2, -0.42), Vector3(0.36, -0.13, -0.22)]

var _snout: Node3D
var _jaw: Node3D
var _wing_l: Node3D
var _wing_r: Node3D
var _hand_l: Node3D
var _hand_r: Node3D
var _tail: Node3D
var _tail_b: Node3D
var _tail_c: Node3D
## The ore it sleeps on, shown for the recall only.
var _pile: Node3D
var _nuggets: Array[MeshInstance3D] = []
## Shown while the wing edges burn (Core Drill's third rank).
var _embers: Node3D
var _tail_way := 0.0


func _build() -> void:
	super()
	_snout = pivot(HEAD, _body)
	_jaw = pivot(JAW, _snout)
	_wing_l = pivot(WING, _body)
	_wing_r = pivot(WING * Vector3(-1, 1, 1), _body)
	_hand_l = pivot(HAND, _wing_l)
	_hand_r = pivot(HAND * Vector3(-1, 1, 1), _wing_r)
	_tail = pivot(TAIL[0], _body)
	_tail_b = pivot(TAIL[1], _tail)
	_tail_c = pivot(TAIL[2], _tail_b)
	_embers = pivot(Vector3.ZERO, _body)
	_embers.visible = false
	_pile = pivot()
	# Lit a little from inside, so the skin's paint leaves them alone.
	var ore := DarkRelay.hull_mat(Color("8A6636"))
	ore.emission_enabled = true
	ore.emission = Color("2E1E0A")
	var raw := DarkRelay.glow_mat(Color("FFC24A"), 1.4)
	for i in 9:
		var a := TAU * i / 9.0 + 0.2
		var far := 0.62 + 0.2 * RiseFx.odd(i)
		var size := 0.34 + 0.2 * RiseFx.odd(i + 20)
		var lump := part(RiseFx.rock(), ore, Vector3(sin(a) * far, -0.06, cos(a) * far), Vector3(0, i * 77.0, 0), Vector3(size * 1.5, size, size * 1.5), _pile)
		_nuggets.append(lump)
		if i % 3 == 0:
			_nuggets.append(part(RiseFx.crystal(), raw, Vector3(sin(a + 0.35) * far * 1.05, 0, cos(a + 0.35) * far * 1.05), Vector3(24.0 * cos(a), 0, -24.0 * sin(a)), Vector3(0.16, 0.4, 0.16), _pile))
	_pile.visible = false
	acts_recall = true


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	_leg_l.position.x = 0.36
	_leg_r.position.x = -0.36
	_leg_l.rotation.y = 0.0
	_leg_r.rotation.y = 0.0
	_embers.visible = not dying and form == 3 and _level() >= 18
	var t := cast_t()
	var env := cast_env() if cast_pulse > 0.0 else 0.0
	var key := cast_key if cast_pulse > 0.0 else ""
	var hit := ease01(attack_kick / 0.82)
	var wind := windup_blend * (1.0 - ease01(attack_kick / 0.4))
	var pace := minf(stride_scale, 1.0)
	var free := (1.0 - env) * (1.0 - wind) * (1.0 - hit)
	var awake := ease01(time / 0.32) * free * (1.0 - ease01(death_t / 0.22))
	var rest := idle_weight() * awake
	var step := pace * awake
	var young := 1.0 if form == 1 else 0.0
	var proud := 1.0 if form == 2 else 0.0
	var heavy := 1.0 if form == 3 else 0.0
	var breath := sin(time * 1.55) + 0.35 * young * sin(time * 3.1)
	var look := sin(time * 1.24) + 0.35 * sin(time * 2.48)
	var scan := (0.42 + 0.24 * young - 0.15 * heavy) * look
	var sniff_t := fmod(time, 6.4)
	var sniff := ease01((sniff_t - 0.65) / 0.55) * (1.0 - ease01((sniff_t - 1.82) / 0.58))
	var yawn := awake * flourish() * (1.0 - ease01((flourish_t() - 0.65) / 0.32))
	sniff *= rest * (1.0 - yawn)
	var dip := sniff * (0.9 + 0.1 * cos(13.0 * sniff_t))
	var sway := cos(gait_phase - 0.27) * step
	var land := cos(2.0 * gait_phase - 0.6) * step

	# Track a scent twice, then stretch the throat up as the jaws part.
	_body.position.y += (0.032 * breath - 0.032 * heavy) * rest - 0.055 * dip + 0.055 * yawn
	_body.position.x += 0.065 * look * rest
	_body.rotation.y += 0.21 * scan * rest + 0.105 * sway
	_body.rotation.x += 0.19 * dip - 0.105 * yawn + (0.1 + 0.055 * heavy) * step
	_body.rotation.z -= 0.06 * look * rest
	_clamp_arm.rotation.y += (0.17 + 0.1 * breath) * rest - 0.12 * sway
	_drill_arm.rotation.y -= (0.14 - 0.08 * breath) * rest + 0.12 * sway
	_clamp_arm.rotation.x += 0.21 * rest + 0.18 * sway - 0.24 * yawn
	_drill_arm.rotation.x += 0.16 * rest - 0.18 * sway - 0.2 * yawn
	_snout.rotation = Vector3(
		(0.08 - 0.23 * proud + 0.09 * heavy - 0.055 * breath) * rest + 0.64 * dip - 0.53 * yawn
		- 0.08 * land - 0.7 * _body.rotation.x + 0.16 * hit - 0.1 * wind,
		scan * rest * (1.0 - yawn) - (0.0 if key == "R" else 0.6 * _body.rotation.y) - 0.09 * sway,
		-0.7 * _body.rotation.z + (0.11 + 0.18 * young) * sin(time * 2.48) * rest)
	var bite := 0.055 + 0.045 * breath * rest + 0.32 * wind + 0.12 * hit + 0.54 * yawn
	var shake := sin(24.0 * time) * flourish() * ease01((flourish_t() - 0.48) / 0.28)
	var fold := (0.31 - 0.22 * proud + 0.12 * heavy) * rest + 0.54 * step + 0.25 * hit - 0.28 * yawn
	var lift := 0.09 * breath * rest + 0.13 * cos(gait_phase * 2.0 - 1.15) * step
	lift += 0.12 * wind + 0.23 * yawn + 0.14 * shake
	var tail := 0.0
	match key:
		"Q":
			fold = lerpf(fold, 1.0, env)
			lift -= 0.12 * env
			_snout.rotation.x += 0.2 * env
			bite += 0.1 * env
			tail = -0.15 * env
		"W":
			var down := ease01((t - 0.08) / 0.12)
			lift += (0.45 * (1.0 - down) - 0.2 * down) * env
			fold *= 1.0 - env
			bite += 0.45 * down * env
			_snout.rotation.x += (-0.3 * (1.0 - down) + 0.12 * down) * env
			tail = 0.3 * down * env
		"E":
			fold = lerpf(fold, 0.75, env)
			lift -= 0.2 * env
			_snout.rotation.x += 0.16 * env
		"R":
			var hop := sin(PI * clampf(t / 0.56, 0.0, 1.0))
			fold *= 1.0 - env
			lift += (0.6 * sin(PI * clampf(t / 0.3, 0.0, 1.0)) - 0.35 * hop) * env
			bite += 0.5 * env
			_snout.rotation.x -= 0.15 * hop
			tail = -0.3 * hop
	_jaw.rotation.x = minf(bite, 0.6)
	_wings(fold, lift, 1.0, 0.12 * step * sin(2.0 * gait_phase - 1.4) + 0.12 * shake)
	# A travelling wave runs from the hips out through the three links.
	_tail_way = time * 1.36
	_tail.rotation = Vector3(tail + 0.07 * breath * rest + 0.1 * step,
			0.24 * sin(_tail_way) * rest + 0.36 * cos(gait_phase - 0.6) * step, 0)
	_tail_b.rotation = Vector3(tail * 0.6 + 0.08 * land,
			0.23 * sin(_tail_way - 0.8) * rest + 0.29 * cos(gait_phase - 1.1) * step, 0)
	_tail_c.rotation = Vector3(tail * 0.4, 0.35 * sin(_tail_way - 1.6) * rest
			+ 0.35 * cos(gait_phase - 1.68) * step, 0.15 * breath * rest)


func _wings(fold: float, lift: float, weight := 1.0, flutter := 0.0) -> void:
	var arm := Vector3(0, 0.75 * fold, lift - 0.1 * fold)
	var hand := Vector3(0, 0.5 * fold, 1.6 * lift - 0.75 * fold + flutter)
	_wing_l.rotation = _wing_l.rotation.lerp(arm, weight)
	_wing_r.rotation = _wing_r.rotation.lerp(-arm, weight)
	_hand_l.rotation = _hand_l.rotation.lerp(hand, weight)
	_hand_r.rotation = _hand_r.rotation.lerp(-hand, weight)


# Turn the chassis and both independent treads together. Use the shortest
# way home on interruption so the sleeping dragon never spins backwards.
func _recall_pose(w: float) -> void:
	_pile.visible = w > 0.0
	_pile.scale = Vector3.ONE
	if w <= 0.0:
		return
	var t := recall_t
	var turn := TAU * ease01(t / 1.68)
	var step := sin(3.0 * turn) * sin(0.5 * turn)
	var down := ease01((t - 1.26) / 0.88)
	var tuck := ease01((t - 1.68) / 0.84)
	var sleep := ease01((t - 2.38) / 0.38)
	var rise := ease01(1.0 - recall_left / 1.5)
	var breath := sin((t - 2.6) * 2.1) * sleep
	var twitch := sin(PI * ease01((t - 3.53) / 0.32))
	var yaw := wrapf(turn, -PI, PI) * w
	var lift := 0.82 * rise
	_pile.scale.y = maxf(0.001, w * ease01(t / 0.55))
	var orbit := Vector3(0.18, 0, 0).rotated(Vector3.UP, yaw) * (w * sin(turn * 0.5))
	_body.position = _body.position.lerp(Vector3(0, 0.62 + 0.065 * absf(step)
			- 0.24 * down + 0.05 * breath + lift, 0), w) + orbit
	_body.rotation = _body.rotation.lerp(Vector3(0.08 + 0.24 * down - 0.045 * breath,
			-0.82 * down, -0.14 * step - 0.09 * down), w)
	_body.rotation.y += yaw
	_leg_l.position = _leg_l.position.lerp(Vector3(0.36, 0.62 + lift + 0.13 * maxf(step, 0), 0), w).rotated(Vector3.UP, yaw) + orbit
	_leg_r.position = _leg_r.position.lerp(Vector3(-0.36, 0.62 + lift + 0.13 * maxf(-step, 0), 0), w).rotated(Vector3.UP, yaw) + orbit
	_leg_l.rotation.y = yaw
	_leg_r.rotation.y = yaw
	_clamp_arm.rotation = _clamp_arm.rotation.lerp(Vector3(0.33, -0.55, 0) * down, w)
	_drill_arm.rotation = _drill_arm.rotation.lerp(Vector3(0.27, 0.55, 0) * down, w)
	_snout.rotation = _snout.rotation.lerp(Vector3(0.15 + 0.66 * tuck - 0.04 * breath,
			0.52 + 0.55 * tuck, 0.34 * tuck), w)
	_jaw.rotation.x = lerpf(_jaw.rotation.x, 0.16 * (1.0 - tuck), w)
	_wings(0.55 + 0.52 * down, -0.23 * down + 0.06 * breath + 0.09 * step, w)
	_hand_l.rotation.z += 0.32 * twitch * w
	# The sculpt already hooks toward +X. Negative yaw continues that arc.
	_tail.rotation = _tail.rotation.lerp(Vector3(0.11, -0.52, 0.17), w * ease01((t - 1.05) / 0.89))
	_tail_b.rotation = _tail_b.rotation.lerp(Vector3(0, -0.33, 0.2), w * ease01((t - 1.32) / 0.84))
	_tail_c.rotation = _tail_c.rotation.lerp(Vector3(0, -0.57 + 0.05 * breath, 0.08), w * tuck)
	_drill.rotation.z = lerp_angle(_drill.rotation.z, 3.0 * (time - t + 1.7), w * down)


## The level of whoever wears it (0 on a menu): the wing edges light with the
## ultimate's third rank.
func _level() -> int:
	var up := get_parent()
	while up != null and not "level" in up:
		up = up.get_parent()
	return int(up.level) if up != null else 0


# The shoulders give first. Hold the muzzle up for a last breath, then
# leave it still for the smoke, including during the shared late sink.
func _death_extra(d: float) -> void:
	super(d)
	_embers.visible = false
	var fold := ease01((d - 0.04) / 0.39)
	var inhale := sin(PI * ease01(d / 0.54))
	var drop := ease01((d - 0.39) / 0.29)
	_body.position.x *= 1.0 - fold
	_body.rotation = _body.rotation.lerp(Vector3(-0.11 * inhale, 0, 0), fold)
	_snout.rotation = _snout.rotation.lerp(Vector3(-0.31 * inhale + 0.74 * drop,
			0.32 * drop * death_side, 0.18 * drop), ease01(d / 0.18))
	_jaw.rotation.x = 0.06 + 0.4 * sin(PI * ease01((d - 0.16) / 0.52))
	_wings(-0.38, -0.42, fold)
	_tail.rotation = _tail.rotation.lerp(Vector3(-0.42, -0.22, 0), fold)
	_tail_b.rotation = _tail_b.rotation.lerp(Vector3(-0.18, -0.24, 0), drop)
	_tail_c.rotation = _tail_c.rotation.lerp(Vector3(0, -0.35, 0), ease01((d - 0.45) / 0.32))
	# Fold the tail against the chassis before the back lands.
	_tail.rotation.y -= 1.22 * ease01(d / 0.34)
	if form == 3:
		position.y += 0.075 * ease01((d - 0.23) / 0.25)
