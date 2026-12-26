extends "res://entities/models/geyser.gd"
## Old Faithful, a skin for Geyser: a fountain that walks. A carved river face
## is his head, and three more look out from the bowl. The pivots hold parts of
## the skin's mesh (tools/voyager_meshes/skins). Form 1 has the stand and bowl,
## form 2 adds the faces' water, form 3 the river god on `_god`.

var _pool: Node3D  ## Every form: the water in the big bowl. Drops on Y when the fountain stops.
var _stand: Node3D  ## The pillar and upper bowl standing in it (forms 1 and 2, empty in form 3).
var _top: Node3D  ## What crowns the stand: a stone bud (form 1), a jet of water (form 2).
var _faces: Array[Node3D] = []  ## Every form: the carved faces: left, right, back. Scale z a little to breathe.
var _eyes: Array[Node3D] = []  ## Forms 2 and 3: the open eyes of each face, last his own. Scale y to 0 to shut them.
var _spouts: Array[Node3D] = []  ## Forms 2 and 3: the water out of each mouth, same order. Scale y to 0 to stop it.
var _god: Node3D  ## Form 3: the river god from the waist up. Rises and sinks on Y.
var _god_head: Node3D  ## Form 3: the head, on the neck.
var _crown: Node3D  ## Form 3: the crown of spray, on the head. Turns about Y.
var _hair: Node3D  ## Form 3: long falling water down the back, from the head.
var _god_arm_l: Node3D  ## Form 3: arms from the shoulder. The left one holds the jar.
var _god_arm_r: Node3D
var _jar: Node3D  ## Form 3: the jar on the left arm, and what it pours.


func _build() -> void:
	super()
	_pool = pivot(Vector3(0, 0.36, 0), _body)
	_stand = pivot(Vector3(0, 0.34, 0), _body)
	_top = pivot(Vector3(0, 0.27, 0), _stand)
	for i in 3:
		var a := deg_to_rad([90.0, -90.0, 180.0][i])
		_faces.append(pivot(Vector3(sin(a) * 0.6, 0.2, cos(a) * 0.68), _body))
		_faces[i].rotation.y = a
		_eyes.append(pivot(Vector3(0, 0.05, 0.08), _faces[i]))
		_spouts.append(pivot(Vector3(0, -0.06, 0.09), _faces[i]))
	_eyes.append(pivot(Vector3(0, 0.06, 0.12), head))
	_spouts.append(pivot(Vector3(0, -0.07, 0.15), head))
	_god = pivot(Vector3(0, 0.36, -0.06), _body)
	_god_head = pivot(Vector3(0, 0.43, 0.01), _god)
	_crown = pivot(Vector3(0, 0.15, 0), _god_head)
	_hair = pivot(Vector3(0, 0.05, -0.07), _god_head)
	_god_arm_l = pivot(Vector3(0.135, 0.31, 0), _god)
	_god_arm_r = pivot(Vector3(-0.135, 0.31, 0), _god)
	_jar = pivot(Vector3(0.12, -0.12, 0.16), _god_arm_l)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var live := 1.0 - ease01(death_t / 0.5) if dying else 1.0
	var spell := cast_env() * live if cast_pulse > 0.0 else 0.0
	_pool.position.y = 0.36 + 0.006 * sin(time * 2.1) + 0.02 * spell - 0.12 * (1.0 - live)
	_top.scale = Vector3(1, (1.0 + 0.05 * sin(time * 5.0) + 0.5 * spell) * maxf(live, 0.02), 1) if form == 2 else Vector3.ONE
	for i in _spouts.size():
		_spouts[i].scale = Vector3(1, 1.0 + 0.03 * sin(time * 9.0 + i), 1) * maxf(live, 0.02)
		_eyes[i].scale.y = maxf(live, 0.03)
	_god.position.y = 0.36 + 0.02 * sin(time * 1.3) + 0.06 * spell - 0.5 * (1.0 - live)
	_god.rotation = Vector3(-0.05 * spell, 0.06 * sin(time * 0.7), 0.03 * sin(time * 0.9))
	_god_head.rotation = Vector3(0.05 * sin(time * 0.8), 0.14 * sin(time * 0.5), 0)
	_crown.rotation.y = time * 0.5
	_hair.rotation = Vector3(0.07 * sin(time * 1.2) + 0.2 * move_blend, 0, 0.05 * sin(time * 0.9))
	_god_arm_l.rotation = Vector3(0, 0, 0.05 * sin(time * 0.9)) + Vector3(-0.2, 0, 0.1) * spell
	_god_arm_r.rotation = Vector3(-0.9 * spell - 0.7 * attack_kick, 0, -0.06 * sin(time * 0.9 + 1.0) - 0.3 * spell)
