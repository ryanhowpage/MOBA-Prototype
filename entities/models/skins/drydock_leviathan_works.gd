extends "res://entities/models/drydock.gd"
## Leviathan Works, a Flagship skin for Drydock. First an old dry dock with a
## half-built ship on its blocks, then a dock that is itself a whale of steel,
## then an open dock with a small whale swimming free in a ring of sea water.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins); each
## form fills only its own.

## Rest places. The mesh is built round these.
const SHIP := Vector3(0, 0.99, -0.06)
const JAW := Vector3(0, -0.07, -0.02)
const FIN := Vector3(0.40, 0.60, -0.16)
const TAIL := [Vector3(0, 0.30, -0.24), Vector3(0, 0.30, -0.215), Vector3(0, 0.41, -0.02)]
## The free whale's lap: how far out, how high.
const LAP := 0.80
const DEEP := 1.42

var _ship: Node3D  ## Over the cab. Form 1: the half-built ship on its blocks. Form 3: the basin of water. Empty in form 2.
var _crane: Node3D  ## Form 1: the little dock crane behind it. rotation.y swings the jib.
var _bell: Node3D  ## The shift bell on the left front post, in every form. It swings.
var _jaw: Node3D  ## Form 2: the whale's lower jaw, at its hinge (in the head). Positive x opens it.
var _fin_l: Node3D  ## Form 2: side fins, at the shoulder. rotation.z lifts them (left: positive).
var _fin_r: Node3D
var _tail: Node3D  ## Form 2: the tail rising behind the back, three links, each in the one before.
var _tail_b: Node3D
var _tail_c: Node3D  ## The flukes.
var _ring: Node3D  ## Form 3: the ring of water, in the model's own space.
## Form 3: the whale that got away, in the model's own space, facing +Z.
## whale_place() is where it swims.
var _whale: Node3D
var _whale_tail: Node3D  ## Its tail, then its flukes: rotation.x beats them.
var _whale_fluke: Node3D
var _whale_fin_l: Node3D  ## Its long side fins. rotation.z lifts them (left: positive).
var _whale_fin_r: Node3D


func _build() -> void:
	super()
	_ship = pivot(SHIP, torso)
	_crane = pivot(Vector3(0, 0.92, -0.33), torso)
	_bell = pivot(Vector3(0.34, 0.78, 0.335), torso)
	_jaw = pivot(JAW, head)
	_fin_l = pivot(FIN, torso)
	_fin_r = pivot(FIN * Vector3(-1, 1, 1), torso)
	_tail = pivot(TAIL[0], torso)
	_tail_b = pivot(TAIL[1], _tail)
	_tail_c = pivot(TAIL[2], _tail_b)
	_ring = pivot(Vector3(0, DEEP, 0))
	_whale = pivot()
	_whale.transform = whale_place(0.0)
	_whale_tail = pivot(Vector3(0, 0.0, -0.17), _whale)
	_whale_fluke = pivot(Vector3(0, 0.005, -0.19), _whale_tail)
	_whale_fin_l = pivot(Vector3(0.085, -0.03, 0.08), _whale)
	_whale_fin_r = pivot(Vector3(-0.085, -0.03, 0.08), _whale)
	acts_recall = true
	death_style = "power_down"
	stride = 0.48
	foot_lift = 0.108
	arm_swing = 0.29
	motion_style({
		"breath_rate": 1.39, "breath": 0.81, "sway_rate": 1.28, "sway": 1.4,
		"fidget": "tilt", "fidget_every": 6.3, "fidget_len": 2.3, "bounce": 0.0,
		"hip_roll": 0.37, "swagger": 1.16, "nod": 0.08, "atk_follow": 5.9,
		"cast_snap": 3.6, "cast_accent": "snap",
	})


## Where the free whale is at `clock` seconds: a slow lap round the dock,
## rising and sinking through the ring of water.
static func whale_place(clock: float) -> Transform3D:
	var a := 0.62 + clock * 0.62
	var at := Vector3(sin(a) * LAP, DEEP + 0.10 * sin(clock * 0.9), cos(a) * LAP)
	return Transform3D(Basis(Vector3.UP, a + PI * 0.5) * Basis(Vector3.RIGHT, -0.12 * cos(clock * 0.9)) * Basis(Vector3.BACK, 0.22), at)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	hips.scale = Vector3.ONE
	_ring.scale = Vector3.ONE
	var live := 1.0 - smoothstep(0.0, 0.5, death_t) if dying else 1.0
	var walk := minf(stride_scale, 1.0)
	var cast := cast_env() if cast_pulse > 0.0 else 0.0
	_ship.rotation = Vector3(0.05 * sin(time * 1.1) + 0.05 * walk * sin(gait_phase * 2.0), 0, 0.05 * sin(time * 0.8) - 0.06 * walk * sin(gait_phase)) * live
	_crane.rotation = Vector3(0, 0.5 * sin(time * 0.5) + 0.8 * cast, 0) * live
	_bell.rotation = Vector3(0.10 * sin(time * 1.7) + 0.25 * walk * sin(gait_phase) + 0.3 * attack_kick, 0, 0.14 * sin(time * 1.3) + 0.12 * walk) * live
	_jaw.rotation = Vector3(0.05 + 0.05 * sin(time * 1.2) + 0.30 * cast + 0.12 * attack_kick, 0, 0) * live
	var flap := 0.10 * sin(time * 1.2) + 0.12 * walk * sin(gait_phase * 2.0) + 0.45 * cast
	_fin_l.rotation = Vector3(0, 0, flap) * live
	_fin_r.rotation = Vector3(0, 0, -flap) * live
	_tail.rotation = Vector3(0.05 * sin(time * 1.2 - 0.5) + 0.10 * cast, 0.10 * walk * sin(gait_phase), 0) * live
	_tail_b.rotation = Vector3(0.08 * sin(time * 1.2 - 1.1) - 0.14 * cast, 0.10 * walk * sin(gait_phase - 0.6), 0) * live
	_tail_c.rotation = Vector3(0.16 * sin(time * 1.2 - 1.8) - 0.35 * cast, 0, 0) * live
	if dying:
		return
	var beat := time * 2.4
	_ring.position.y = DEEP + 0.02 * sin(time * 1.4)
	_ring.rotation = Vector3(0.05 * sin(time * 0.9), time * 0.62, 0.05 * cos(time * 0.9))
	_whale.transform = whale_place(time)
	_whale_tail.rotation.x = 0.26 * sin(beat)
	_whale_fluke.rotation.x = 0.42 * sin(beat - 0.9)
	_whale_fin_l.rotation.z = 0.18 * sin(beat * 0.5)
	_whale_fin_r.rotation.z = -0.18 * sin(beat * 0.5)
	var free := 1.0 - ease01(4.0 * maxf(cast, maxf(attack_kick, windup_blend)))
	var pat := ease01(flourish() * 1.8) * free
	var touch := pat * (1.0 - smoothstep(0.47, 0.72, flourish_t()))
	var slap := sin(TAU * ease01((flourish_t() - 0.48) / 0.39)) * pat
	var roll := 0.115 * sin(time * 1.37) * idle_weight() + 0.21 * gait_wave(-0.88)
	torso.rotation.z += roll * free
	torso.rotation.x += free * (0.09 * cos(time * 1.37) + 0.15 * walk)
	head.rotation.y += free * (0.39 * sin(time * 1.83) if form == 2 else -0.45 * pat)
	head.rotation.x += free * (0.14 * sin(time * 2.44) - 0.27 * touch)
	arm_r.rotation.z -= free * (0.22 + 0.25 * gait_wave(-0.7))
	arm_l.rotation.z += free * (0.26 - 0.17 * gait_wave(-0.65))
	reach_for(arm_l, Vector3(0.26, 1.07 + 0.12 * cos(flourish_t() * 21.0), 0.19), touch)
	_ship.rotation.z += 0.19 * slap - 0.61 * roll
	_crane.rotation.x = 0.18 * sin(time * 1.55) + 0.23 * gait_wave(-0.42) + 0.29 * slap
	_bell.rotation.z -= 1.6 * roll
	_jaw.rotation.x += 0.19 * pow(maxf(0.0, sin(time * 1.67)), 3) + 0.17 * pat
	_tail.rotation.z = 0.21 * gait_wave(-0.66)
	_tail_b.rotation.x -= 0.34 * slap
	_tail_c.rotation.x -= 0.71 * slap
	_whale_tail.rotation.x += 0.48 * slap
	_whale_fluke.rotation.x += 0.69 * slap
	_whale.position.y += 0.14 * slap


func _recall_pose(w: float) -> void:
	var visitor: Node3D = props["whale"]
	var sea: Node3D = props["water"]
	visitor.visible = w > 0.0 and form != 3
	sea.visible = w > 0.0
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		return
	var t := recall_t
	var lap := ease01(t / 3.24)
	var angle := 0.63 + TAU * lap
	var belly := ease01((t - 2.79) / 0.89)
	var grip := ease01((t - 3.56) / 0.76)
	var dive := ease01((1.5 - recall_left) / 0.83)
	var follow := ease01((1.36 - recall_left) / 0.84)
	var pinch := ease01((0.87 - recall_left) / 0.55)
	var rise := ease01((0.49 - recall_left) / 0.49)
	var swell := sin(3.7 * t)
	var spread := ease01((t - 0.31) / 2.94)
	var width := maxf(0.002, w * spread * (1.0 - 0.87 * pinch))
	sea.scale = Vector3(width, 1.0 + 2.7 * pinch, width)
	sea.position.y = 0.83 * rise
	# Pull the three smaller ripples up to a point over the closing pool.
	for i in 3:
		var ripple := sea.get_child(i + 1) as Node3D
		ripple.position.y = 0.047 + (0.015 + i * 0.021) * pinch
	_ring.scale = Vector3.ONE * (1.0 - 0.999 * spread * w)
	hips.rotation.x = lerpf(hips.rotation.x, 2.97 * follow, w)
	hips.position = hips.position.lerp(Vector3(0.14 * sin(PI * follow), hip_height + 0.18 * sin(PI * follow) - 1.12 * follow, -0.34 * sin(PI * follow)), w)
	hips.scale = Vector3.ONE * (1.0 - 0.998 * w * ease01((follow - 0.36) / 0.64))
	torso.rotation = torso.rotation.lerp(Vector3(0.11 * grip, 0.29 * sin(angle), -0.12 * grip), w)
	head.rotation = head.rotation.lerp(Vector3(-0.23 + 0.42 * grip, 0.68 * sin(angle), 0.18 * belly), w)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.38 - 1.11 * grip + 0.09 * swell, 0.16 * grip, 0.46 - 0.31 * grip), w)
	hand_l.rotation.y = lerpf(hand_l.rotation.y, 0.96 * grip, w)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(0.29 * grip - 0.66 * follow, 0, -0.38 - 0.72 * dive), w)
	leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.44 * follow, w)
	leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.14 * follow, w)
	# Nose along the tangent, belly up on arrival. Carry the near fin at the claw.
	var facing := Basis(Vector3.UP, angle + PI * 0.5 - 2.2 * belly) * Basis(Vector3.RIGHT, 1.57 * dive - 0.21 * swell) * Basis(Vector3.BACK, PI * belly)
	var at := Vector3(0.93 * sin(angle), DEEP + 0.22 * sin(angle * 2.0), 0.93 * cos(angle))
	var claw := hips.transform * torso.transform * arm_l.transform * hand_l.position
	at = at.lerp(claw - facing * Vector3(0.22, -0.06, 0.07), grip)
	at += Vector3(-0.21 * sin(PI * dive), -0.64 * dive, -0.22 * dive)
	var size := 1.0 - 0.998 * ease01((dive - 0.53) / 0.47)
	visitor.transform = Transform3D(facing, at)
	visitor.scale = Vector3.ONE * maxf(0.001, w * size)
	props["whale/tail"].rotation.x = 0.48 * sin(t * 6.7)
	_whale.transform = _whale.transform.interpolate_with(Transform3D(facing, at), w)
	_whale.scale = Vector3.ONE * lerpf(1.0, size, w)
	if fx != null:
		fx.visible = w * follow < 0.42


func _death_extra(d: float) -> void:
	transform = Transform3D.IDENTITY
	var port := ease01(d / 0.29)
	var starboard := ease01((d - 0.21) / 0.33)
	var rest := ease01((d - 0.42) / 0.36)
	var drain := ease01(d / 0.59)
	var clang := sin(26.0 * d - 10.0 * d * d) * (1.0 - ease01((d - 0.27) / 0.69))
	hips.position = Vector3(0.11 * port, hip_height - 0.19 * port - 0.25 * starboard - 0.12 * rest, 0)
	hips.rotation = Vector3(0, 0, -0.22 * (port - starboard))
	leg_l.rotation = Vector3(1.27 * port, 0, 0.26 * port)
	leg_r.rotation = Vector3(1.24 * starboard, 0, -0.25 * starboard)
	torso.rotation = Vector3(0.22 * starboard + 0.21 * rest, 0, -1.11 * rest)
	head.rotation = Vector3(0.25 * drain, 0, -0.18 * rest)
	arm_l.rotation = Vector3(-0.42 * port, 0, 0.31 + 1.16 * rest)
	arm_r.rotation = Vector3(-0.77 * drain, 0, -0.22 - 0.46 * rest)
	hand_l.rotation = Vector3.ZERO
	_hook.rotation = Vector3(-0.26 * drain, 0, 0.29 * clang)
	_tags.rotation = Vector3(0, 0, 0.41 * rest)
	_ship.rotation = Vector3(0.16 * drain, 0, -0.24 * rest)
	_crane.rotation = Vector3(0.57 * rest, 0.43 * drain, 0)
	_bell.rotation = Vector3(0.84 * clang, 0, 1.06 * rest + 0.34 * clang)
	_jaw.rotation.x = 0.24 * (port - rest)
	_ring.position.y = lerpf(DEEP, 0.05, drain)
	_ring.rotation = Vector3(0, TAU * drain, 0)
	_ring.scale = Vector3.ONE * (1.0 - 0.998 * drain)
	_whale.transform = whale_place(time - death_t * DEATH_TIME + drain).interpolate_with(whale_place(0.0), drain)
	_whale.position.y -= (DEEP - 0.15) * drain
	_whale_tail.rotation = Vector3(0.46 * clang, 0, 0)
	_whale_fluke.rotation = Vector3(0.59 * clang, 0, 0)
	_whale_fin_l.rotation = Vector3.ZERO
	_whale_fin_r.rotation = Vector3.ZERO
	if fx != null:
		fx.visible = d < 0.61


func on_revive() -> void:
	super()
	_recall_pose(0.0)
