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


func _pose(delta: float) -> void:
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
