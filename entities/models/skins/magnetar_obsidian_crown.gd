extends "res://entities/models/magnetar.gd"
## Obsidian Crown, a skin for Magnetar: pivots and moves of its own. The
## pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). Her head
## is a shell of cut black glass round the default's core, an iron crown hangs
## over it and never touches, and hanging blades of glass are her coat.

const BLADES := 9

var _face: Node3D  ## The glass plates round the core. Scale it up and they part.
var _crown: Node3D  ## The iron crown in the air over her head.
var _shard_l: Node3D  ## Glass shoulders, their roots on this pivot.
var _shard_r: Node3D
## Blades of glass round the waist, from the front round her left and back.
## Each hangs along its own -Y and faces +Z: rotation.x < 0 swings it outward.
var _blade: Array[Node3D] = []


func _build() -> void:
	super()
	_face = pivot(Vector3(0, -0.02, 0), head)
	_crown = pivot(Vector3(0, 0.3, 0), head)
	_shard_l = pivot(Vector3(0.24, 0.66, 0), torso)
	_shard_r = pivot(Vector3(-0.24, 0.66, 0), torso)
	for i in BLADES:
		var a := TAU * i / BLADES
		var b := pivot(Vector3(sin(a) * 0.215, 0.085, cos(a) * 0.17), torso)
		b.rotation = Vector3(-0.13, a, 0)
		_blade.append(b)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var run := minf(stride_scale, 1.0)
	var push := sin(PI * cast_t()) * cast_env() if cast_pulse > 0.0 else 0.0
	var kick := ease01(attack_kick)
	# It shies away from her whenever she comes near it.
	_crown.position = Vector3(0.012 * sin(time * 1.3), 0.3 + 0.018 * sin(time * 1.7) + 0.1 * push + 0.04 * kick, -0.03 * run)
	_crown.rotation = Vector3(-0.08 * run + 0.03 * sin(time * 1.1), 0.25 * time, 0.04 * sin(time * 0.9))
	_face.scale = Vector3.ONE * (1.0 + 0.02 * sin(time * 2.6) + 0.16 * push + 0.07 * kick)
	_shard_l.rotation = Vector3(0, 0, 0.03 * sin(time * 1.9) + 0.22 * push)
	_shard_r.rotation = Vector3(0, 0, -0.03 * sin(time * 1.9 + 0.4) - 0.22 * push)
	for i in BLADES:
		var a := TAU * i / BLADES
		# The blade over a leg that swings goes with it.
		var leg := leg_l if sin(a) > 0.0 else leg_r
		var ahead := cos(a)
		var swing := maxf(-leg.rotation.x * ahead, 0.0) * (0.75 if absf(sin(a)) > 0.1 else 1.0)
		if absf(sin(a)) <= 0.1:
			swing = maxf(-minf(leg_l.rotation.x, leg_r.rotation.x), 0.0) * 0.8
		_blade[i].rotation = Vector3(-0.13 - swing - 0.4 * push - 0.03 * sin(time * 2.0 - i), a, 0)
