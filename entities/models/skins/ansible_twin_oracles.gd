extends "res://entities/models/ansible.gd"
## Twin Oracles, a skin for Ansible: one mask over her sealed helmet, a second
## held up on a stick in her left hand, and a bronze bowl of light on each side
## in place of the orbs (_orb_l, _orb_r). The light that joins them arcs over
## her head. The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

const EYES := Vector3(0, 0.05, 0.13)
const MASK_EYES := Vector3(0, 0.335, 0.045)

var _mask: Node3D  ## Her own mask with its laurel. It slides off forward (+Z).
var _laurel: Node3D  ## The gold leaves round that mask. Turns about Z.
var _eyes: Node3D  ## That mask's lit eyes. Scale Y to 0.1 and they close.
var _twin: Node3D  ## The second mask on its stick, in the left fist. Stands up along Y, face to +Z.
var _twin_eyes: Node3D  ## The second mask's lit eyes, half closed by nature. Scale Y to close.
var _apron_f: Node3D  ## Front cloth. Hangs from the belt, swings about X.
var _apron_b: Node3D  ## Back cloth.
var _sash: Node3D  ## The loose end of the sash behind her left shoulder. Swings about X and Z.
var _arc: Node3D  ## The light between the bowls: 1 m wide at rest, X follows the gap, Y is its height.


func _build() -> void:
	super()
	_mask = pivot(Vector3(0, 0, 0.02), head)
	_laurel = pivot(Vector3(0, 0.05, 0.0), _mask)
	_eyes = pivot(EYES, _mask)
	_twin = pivot(Vector3(0, -0.055, 0.02), hand_l)
	_twin_eyes = pivot(MASK_EYES, _twin)
	_apron_f = pivot(Vector3(0, 0.1, 0.12), hips)
	_apron_b = pivot(Vector3(0, 0.1, -0.12), hips)
	_sash = pivot(Vector3(-0.13, 0.66, -0.14), torso)
	_arc = pivot(Vector3.ZERO, _orbs)


func _pose(delta: float) -> void:
	super(delta)
	_orb_line.visible = false
	var gap := absf(_orb_l.position.x) * 1.36
	_orb_l.position.x = gap
	_orb_r.position.x = -gap
	_arc.scale = Vector3(gap * 2.0, 1.0, 1.0)
	if time <= 0.0:
		return
	var spell := cast_env() if cast_pulse > 0.0 else 0.0
	var busy := maxf(spell, maxf(windup_blend, attack_kick))
	# The bowls hang at her sides like scales instead of circling her.
	_orbs.rotation.y += -time * 1.2 + 0.2 * sin(time * 0.7)
	_orbs.position.y -= 0.3 * (1.0 - spell)
	_orbs.rotation.z = 0.05 * sin(time * 1.1)
	# At rest she holds the second mask up in front, and it always stands upright.
	if cast_pulse <= 0.0:
		arm_l.rotation.x -= 0.62 * (1.0 - 0.75 * busy) * (1.0 - 0.45 * move_blend)
		arm_l.rotation.z += 0.14
	var held := torso.basis * arm_l.basis * hand_l.basis
	_twin.basis = held.inverse() * Basis.from_euler(Vector3(0.05 * sin(time * 1.3), 0.34 + 0.1 * sin(time * 0.9), 0.06 * sin(time * 1.7)))
	var lag := sin(gait_phase - 0.6) * move_blend
	_apron_f.rotation = Vector3(-0.1 * absf(lag) - 0.05 * sin(time * 1.4), 0, 0.05 * lag)
	_apron_b.rotation = Vector3(0.16 * move_blend + 0.05 * sin(time * 1.4 + 1.0), 0, -0.05 * lag)
	_sash.rotation = Vector3(0.12 + 0.3 * move_blend + 0.06 * sin(time * 1.6), 0, 0.08 * lag)
