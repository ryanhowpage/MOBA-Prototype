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
	_embers.visible = form >= 3 and _level() >= 18
	var t := cast_t()
	var env := cast_env() if cast_pulse > 0.0 else 0.0
	var key := cast_key if cast_pulse > 0.0 else ""
	var hit := ease01(attack_kick / 0.82)
	var wind := windup_blend * (1.0 - ease01(attack_kick / 0.4))
	var pace := minf(stride_scale, 1.0)
	var breath := sin(time * 1.6)
	var quiet := idle_weight()

	# The head rides against the hull's rock, so it seems to look ahead.
	_snout.rotation = Vector3(
		0.03 * breath * quiet + 0.05 * absf(sin(gait_phase)) * pace - 0.7 * _body.rotation.x + 0.16 * hit - 0.1 * wind,
		0.16 * sin(time * 0.47) * sin(time * 0.31) * quiet - 0.6 * _body.rotation.y,
		-0.7 * _body.rotation.z)
	var bite := 0.03 + 0.03 * breath * quiet + 0.32 * wind + 0.12 * hit
	# How far the wings close (0 as built, 1 folded back), how high they are held and the tail's lift.
	var fold := 0.35 * pace + 0.25 * hit
	var lift := 0.05 * breath * quiet + 0.09 * sin(gait_phase * 2.0) * pace + 0.12 * wind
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
	_wings(fold, lift)
	# The tail swings after the body and never stops moving.
	_tail_way = lerpf(_tail_way, -1.6 * _body.rotation.y - 1.4 * _body.rotation.z, 1.0 - exp(-delta * 6.0))
	var sway := sin(time * 1.1) * (0.12 + 0.1 * pace)
	_tail.rotation = Vector3(tail + 0.03 * breath, sway * 0.6 + _tail_way * 0.5, 0)
	_tail_b.rotation = Vector3(tail * 0.6, sin(time * 1.1 - 0.7) * 0.14 + _tail_way * 0.6, 0)
	_tail_c.rotation = Vector3(tail * 0.4, sin(time * 1.1 - 1.4) * 0.2 + _tail_way * 0.7, 0)


func _wings(fold: float, lift: float) -> void:
	for side: float in [1.0, -1.0]:
		var arm := _wing_l if side > 0.0 else _wing_r
		var hand := _hand_l if side > 0.0 else _hand_r
		arm.rotation = Vector3(0, 0.75 * fold * side, (lift - 0.1 * fold) * side)
		hand.rotation = Vector3(0, 0.5 * fold * side, (1.6 * lift - 0.75 * fold) * side)


## Recall: it walks a circle no wider than itself, sinks onto its ore, folds up
## and sleeps, jaw shut, until the beam arrives.
func _recall_pose(w: float) -> void:
	_pile.visible = w > 0.01
	if not _pile.visible:
		return
	_pile.scale = Vector3(1, w, 1)
	var down := w * ease01(recall_t / 1.2)
	var breath := sin(time * 1.3)
	_body.position.y += (-0.2 + 0.015 * breath) * down
	_body.rotation.x += 0.08 * down
	_snout.rotation = _snout.rotation.lerp(Vector3(0.42 + 0.03 * breath, 0.38, 0.12), down)
	_jaw.rotation.x = lerpf(_jaw.rotation.x, -0.1, down)
	_wings(lerpf(0.0, 0.9, down), -0.3 * down)
	_tail.rotation = _tail.rotation.lerp(Vector3(-0.1, 0.25, 0), down)
	_tail_b.rotation = _tail_b.rotation.lerp(Vector3(0, 0.55, 0), down)
	_tail_c.rotation = _tail_c.rotation.lerp(Vector3(0, 0.7, 0), down)
	_clamp_arm.rotation.x += 0.35 * down
	_drill_arm.rotation.x += 0.3 * down


## The level of whoever wears it (0 on a menu): the wing edges light with the
## ultimate's third rank.
func _level() -> int:
	var up := get_parent()
	while up != null and not "level" in up:
		up = up.get_parent()
	return int(up.level) if up != null else 0


## Death: the fire goes out, the wings fold and the head goes down.
func _death_extra(d: float) -> void:
	super(d)
	var sag := ease01(d / 0.6)
	_embers.visible = false
	_snout.rotation = Vector3(0.55 * sag, 0.12 * sag, 0.1 * sag)
	_jaw.rotation.x = 0.35 * sin(PI * clampf(d / 0.75, 0.0, 1.0)) + 0.08 * sag
	_wings(sag, -0.45 * sag)
	_tail.rotation = Vector3(-0.3 * sag, 0, 0)
	_tail_b.rotation = Vector3(-0.1 * sag, 0.25 * sag, 0)
	_tail_c.rotation = Vector3(0, 0.45 * sag, 0)
