extends ChampionModel
## Chorus, Enchanter: a floating comms mast with no legs, hovering over a
## small pod, crowned with three dish petals around a glowing central node.
## Pink sound rings pulse outward on every attack and cast.

const HOVER := 0.45

var _mast: Node3D
var _crown: Node3D
var _node_mat: StandardMaterial3D
var _rings: Array[MeshInstance3D] = []
var _ring_mats: Array[StandardMaterial3D] = []
var _ring_age: Array[float] = [9.0, 9.0, 9.0]
var _ring_next := 0


func _build() -> void:
	# Each ability has its own pose at the end of _pose().
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "power_down"
	var disc_mat := DarkRelay.glow_mat(team_color, 1.2)
	disc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	disc_mat.albedo_color.a = 0.35
	part(torus(0.3, 0.38, 24), disc_mat, Vector3(0, 0.04, 0), Vector3.ZERO, Vector3(1, 0.04, 1))
	_mast = pivot(Vector3(0, HOVER, 0))
	part(sphere(0.24, 12), mat_hull, Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.7, 1), _mast)
	part(torus(0.2, 0.25, 16), mat_team, Vector3(0, 0, 0), Vector3.ZERO, Vector3(1, 0.4, 1), _mast)
	part(cyl(0.05, 0.08, 1.3, 8), mat_hull, Vector3(0, 0.75, 0), Vector3.ZERO, Vector3.ONE, _mast)
	for i in 3:
		part(torus(0.07, 0.1, 10), mat_tint, Vector3(0, 0.4 + i * 0.3, 0), Vector3.ZERO, Vector3(1, 0.5, 1), _mast)
	_crown = pivot(Vector3(0, 1.45, 0), _mast)
	_node_mat = DarkRelay.glow_mat(tint.lerp(DarkRelay.SIGNAL, 0.4), 2.2)
	part(sphere(0.11, 10), _node_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _crown)
	for i in 3:
		var petal := pivot(Vector3.ZERO, _crown)
		petal.rotation.y = TAU * i / 3.0
		part(cyl(0.26, 0.05, 0.06, 12), mat_hull, Vector3(0, 0.12, 0.24), Vector3(40, 0, 0), Vector3.ONE, petal)
		part(cyl(0.015, 0.015, 0.2, 4), mat_tint, Vector3(0, 0.08, 0.12), Vector3(55, 0, 0), Vector3.ONE, petal)
	for i in 3:
		var m := DarkRelay.glow_mat(tint, 2.0)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var r := part(torus(0.5, 0.56, 32), m, Vector3(0, 1.45, 0), Vector3.ZERO, Vector3(1, 0.1, 1), _mast)
		r.visible = false
		_rings.append(r)
		_ring_mats.append(m)


func on_attack() -> void:
	super.on_attack()
	_emit_ring()


func on_cast(kind: String) -> void:
	super.on_cast(kind)
	_emit_ring()


func _emit_ring() -> void:
	_ring_age[_ring_next] = 0.0
	_ring_next = (_ring_next + 1) % _rings.size()


func _pose(delta: float) -> void:
	_mast.position.y = HOVER + sin(time * 2.0) * 0.06
	_mast.rotation.x = move_blend * 0.15 + sin(time * 1.3) * 0.02
	_crown.rotation.y += delta * (0.6 + cast_pulse * 6.0)
	_node_mat.emission_energy_multiplier = 2.0 + windup_blend * 3.0 + cast_pulse * 4.0 + sin(time * 3.0) * 0.4
	for i in _rings.size():
		_ring_age[i] += delta
		var a := _ring_age[i] / 0.8
		_rings[i].visible = a < 1.0
		if a < 1.0:
			var s := 0.4 + a * 2.6
			_rings[i].scale = Vector3(s, 0.1, s)
			_ring_mats[i].albedo_color.a = 1.0 - a
			_ring_mats[i].emission_energy_multiplier = 2.5 * (1.0 - a)

	# Joints only the ability poses move start from rest each frame.
	_crown.rotation.x = 0.0
	_mast.rotation.z = 0.0
	_crown.scale = Vector3.ONE
	# Each ability has its own pose over the cast pulse.
	var t := cast_t()
	var env := cast_env()
	match cast_key if cast_pulse > 0.0 else "":
		"Q":
			# Uplink: the mast springs up and the crown whirls.
			_mast.position.y += 0.3 * sin(PI * clampf(t / 0.6, 0.0, 1.0))
			_crown.rotation.y += delta * 12.0 * env
		"W":
			# Patch Note: the mast bows toward the ally it mends.
			_mast.rotation.x += 0.4 * env
			_crown.rotation.x += 0.3 * env
		"E":
			# Feedback: rears back, then snaps forward as the blast leaves.
			var snap := ease01((t - 0.25) / 0.12)
			_mast.rotation.x += lerpf(-0.35, 0.3, snap) * env
			_crown.scale = Vector3.ONE * (1.0 + 0.4 * snap * env)
		"R":
			# Broadcast: rises high, the crown opening wide and swaying.
			_mast.position.y += 0.45 * env
			_mast.rotation.z += sin(time * 6.0) * 0.08 * env
			_crown.scale = Vector3.ONE * (1.0 + 0.6 * env)


## Death: the mast loses its hover, drops onto its pod and the crown stops.
func _death_extra(d: float) -> void:
	var fall := ease01(d / 0.45)
	_mast.position.y = lerpf(HOVER, 0.12, fall)
	_crown.scale = Vector3.ONE * (1.0 - 0.3 * fall)
