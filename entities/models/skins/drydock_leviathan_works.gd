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
