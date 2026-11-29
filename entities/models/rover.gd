extends ChampionModel
## Rover, Tank: a six-wheeled surface rover. A low, wide chassis on rocker bogies,
## a mast camera for a head, a solar panel deck and a dozer blade up front. No legs.
## First draft for a planned Voyager: no data file yet, so it is not in the roster.

var _body: Node3D
var _blade: Node3D
var _mast: Node3D
var _wheels: Array[Node3D] = []
var _roll: float = 0.0


func _build() -> void:
	_body = pivot(Vector3(0, 0.55, 0))
	part(box(0.9, 0.34, 1.2), mat_hull, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _body)
	part(box(0.92, 0.05, 1.22), mat_team, Vector3(0, -0.1, 0), Vector3.ZERO, Vector3.ONE, _body)
	part(box(1.0, 0.03, 0.8), mat_tint, Vector3(0, 0.2, -0.15), Vector3.ZERO, Vector3.ONE, _body)
	for i in 3:
		part(box(0.98, 0.035, 0.02), mat_trim, Vector3(0, 0.2, -0.4 + i * 0.25), Vector3.ZERO, Vector3.ONE, _body)
	for s in [-1.0, 1.0]:
		part(box(0.06, 0.08, 1.1), mat_trim, Vector3(0.5 * s, -0.16, 0), Vector3.ZERO, Vector3.ONE, _body)
		for i in 3:
			var w := pivot(Vector3(0.56 * s, -0.3, -0.46 + i * 0.46), _body)
			part(cyl(0.25, 0.25, 0.16, 12), mat_trim, Vector3.ZERO, Vector3(0, 0, 90), Vector3.ONE, w)
			part(cyl(0.1, 0.1, 0.18, 6), mat_tint, Vector3.ZERO, Vector3(0, 0, 90), Vector3.ONE, w)
			part(box(0.17, 0.48, 0.05), mat_hull, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, w)
			_wheels.append(w)
	_blade = pivot(Vector3(0, -0.12, 0.66), _body)
	part(box(1.1, 0.36, 0.08), mat_hull, Vector3(0, 0, 0.06), Vector3(-15, 0, 0), Vector3.ONE, _blade)
	part(box(1.1, 0.04, 0.1), mat_team, Vector3(0, -0.17, 0.11), Vector3.ZERO, Vector3.ONE, _blade)
	_mast = pivot(Vector3(0.18, 0.18, 0.4), _body)
	part(cyl(0.035, 0.045, 0.75, 8), mat_trim, Vector3(0, 0.37, 0), Vector3.ZERO, Vector3.ONE, _mast)
	head = pivot(Vector3(0, 0.8, 0), _mast)
	part(box(0.34, 0.16, 0.18), mat_hull, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, head)
	for s in [-1.0, 1.0]:
		part(cyl(0.05, 0.05, 0.04, 10), mat_core, Vector3(0.09 * s, 0, 0.1), Vector3(90, 0, 0), Vector3.ONE, head)
	part(cyl(0.01, 0.01, 0.5, 5), mat_trim, Vector3(-0.3, 0.42, -0.45), Vector3.ZERO, Vector3.ONE, _body)
	part(cyl(0.16, 0.05, 0.05, 12), mat_trim, Vector3(-0.3, 0.68, -0.45), Vector3(-30, 0, 0), Vector3.ONE, _body)


func _pose(_delta: float) -> void:
	_roll += _delta * move_blend * 9.0
	for w in _wheels:
		w.rotation.x = _roll
	_body.position.y = 0.55 + sin(time * 17.0) * 0.012 * move_blend
	_body.rotation.x = -move_blend * 0.05 + attack_kick * 0.1 - windup_blend * 0.08
	_blade.rotation.x = -windup_blend * 0.5 + attack_kick * 0.4 - cast_pulse * 0.5
	head.rotation.y = sin(time * 0.9) * 0.5 * (1.0 - move_blend)
	_mast.scale.y = 1.0 + cast_pulse * 0.15
