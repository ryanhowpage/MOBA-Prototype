extends ChampionModel
## Lumen, Enchanter: a small floating medical drone, the shortest champion
## on the roster. A dark sphere with side fins, one large pale-gold eye, a
## tilted ring of light and three orbiting nanite motes. The eye brightens on
## a wind-up and pulses on release; on a cast the ring spins fast and grows
## and the motes swing wide.

const HOVER := 1.15

var _drone: Node3D
var _ring_pivot: Node3D
var _ring: Node3D
var _motes: Array[Node3D] = []
var _eye: MeshInstance3D
var _eye_mat: StandardMaterial3D
var _shadow: MeshInstance3D
var _ring_spin := 0.0
var _mote_spin := 0.0


func _build() -> void:
	# Each ability has its own pose at the end of _pose().
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "power_down"
	# Team-lit ground disc, so a small hovering drone still reads from above.
	var disc_mat := DarkRelay.glow_mat(team_color, 1.2)
	disc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	disc_mat.albedo_color.a = 0.35
	_shadow = part(torus(0.36, 0.44, 24), disc_mat, Vector3(0, 0.04, 0), Vector3.ZERO, Vector3(1, 0.04, 1))

	_drone = pivot(Vector3(0, HOVER, 0))
	part(sphere(0.4, 18), mat_hull, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _drone)
	# Fins on both sides and a short antenna on top.
	for side in [-1.0, 1.0]:
		part(prism(0.22, 0.3, 0.06), mat_hull, Vector3(0.44 * side, 0.02, -0.04), Vector3(0, 0, -90 * side), Vector3.ONE, _drone)
		part(box(0.04, 0.02, 0.14), mat_tint, Vector3(0.4 * side, 0.12, 0.12), Vector3.ZERO, Vector3.ONE, _drone)
	part(cyl(0.03, 0.04, 0.16, 6), mat_trim, Vector3(0, 0.46, 0), Vector3.ZERO, Vector3.ONE, _drone)
	part(sphere(0.04, 8), mat_tint, Vector3(0, 0.56, 0), Vector3.ZERO, Vector3.ONE, _drone)
	# One big eye on the front with a thin bezel.
	_eye_mat = DarkRelay.glow_mat(tint.lerp(DarkRelay.SIGNAL, 0.4), 1.6)
	_eye = part(cyl(0.17, 0.17, 0.06, 18), _eye_mat, Vector3(0, 0.03, 0.36), Vector3(90, 0, 0), Vector3.ONE, _drone)
	part(torus(0.19, 0.24, 18), mat_tint, Vector3(0, 0.03, 0.35), Vector3(90, 0, 0), Vector3.ONE, _drone)

	# Tilted ring of light.
	_ring_pivot = pivot(Vector3(0, -0.02, 0), _drone)
	_ring_pivot.rotation_degrees = Vector3(0, 0, -12)
	_ring = pivot(Vector3.ZERO, _ring_pivot)
	var ring_mat := DarkRelay.glow_mat(tint, 0.7)
	part(torus(0.66, 0.71, 40), ring_mat, Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.5, 1), _ring)
	for i in 4:
		var a := TAU * i / 4.0
		part(box(0.08, 0.04, 0.04), mat_core, Vector3(cos(a) * 0.69, 0, sin(a) * 0.69), Vector3(0, -rad_to_deg(a), 0), Vector3.ONE, _ring)

	# Three nanite motes.
	for i in 3:
		var m := pivot(Vector3.ZERO, _drone)
		part(sphere(0.045, 8), mat_core, Vector3(0.6, 0, 0), Vector3.ZERO, Vector3.ONE, m)
		_motes.append(m)


func _pose(delta: float) -> void:
	var bob := sin(time * 2.4) * 0.07
	_drone.position.y = HOVER + bob
	_drone.rotation.x = move_blend * 0.3 - attack_kick * 0.15
	_shadow.scale = Vector3(1.0 - bob, 0.04, 1.0 - bob)

	_eye_mat.emission_energy_multiplier = 1.4 + windup_blend * 2.5 + attack_kick * 3.0 + cast_pulse * 3.0
	var eye_s := 1.0 + attack_kick * 0.25 + cast_pulse * 0.2
	_eye.scale = Vector3(eye_s, 1.0, eye_s)

	_ring_spin += delta * (1.2 + cast_pulse * 9.0 + windup_blend * 1.5)
	_ring.rotation.y = _ring_spin
	var rs := 1.0 + cast_pulse * 0.35
	_ring_pivot.scale = Vector3(rs, 1.0, rs)

	_mote_spin += delta * (1.8 + cast_pulse * 4.0)
	var spread := 1.0 + cast_pulse * 0.6 + move_blend * -0.15
	for i in _motes.size():
		var m: Node3D = _motes[i]
		m.rotation = Vector3(0.5 * sin(i * 2.1), _mote_spin + TAU * i / 3.0, 0.35 * cos(i * 1.7))
		m.scale = Vector3.ONE * spread

	# Joints only the ability poses move start from rest each frame.
	_drone.rotation.z = 0.0
	_drone.rotation.y = 0.0
	_ring_pivot.rotation.x = 0.0
	# Each ability has its own pose over the cast pulse.
	var t := cast_t()
	var env := cast_env()
	match cast_key if cast_pulse > 0.0 else "":
		"Q":
			# Glint: dips its nose and fires, rocking back on the shot.
			var shot := ease01((t - 0.2) / 0.12)
			_drone.rotation.x += lerpf(0.45, -0.2, shot) * env
		"W":
			# Nanite Mend: banks into a roll as the motes stream out.
			_drone.rotation.z += 0.5 * env
			_drone.position.y += 0.12 * env
		"E":
			# Halo Field: the ring stands up behind it like a halo.
			_ring_pivot.rotation.x = 1.2 * env
			_drone.position.y += 0.2 * env
		"R":
			# Mass Reboot: climbs high and turns a full circle.
			_drone.position.y += 0.6 * sin(PI * clampf(t / 0.8, 0.0, 1.0))
			_drone.rotation.y = TAU * ease01(t * 1.3) * env


## Death: the drone's lift fails and it drops to the floor, ring askew.
func _death_extra(d: float) -> void:
	var fall := ease01(d / 0.45)
	_drone.position.y = lerpf(HOVER, 0.28, fall) + 0.08 * sin(PI * clampf((d - 0.45) / 0.2, 0.0, 1.0))
	_ring_pivot.rotation.x = 0.7 * fall
