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
var _fins: Array[Node3D] = []
# Free to swing: the two small surgical arms, the antenna and the triage tag.
var _tool_l: Node3D
var _tool_r: Node3D
var _antenna: Node3D
var _tag: Node3D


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
	# Motion: a busy little medic, humming with a quick light pulse and drifting
	# on its hover; every few seconds it bobs up for a self check, eye blinking
	# bright and motes swinging wide. Shots nudge it back; every spell lifts it.
	motion_body = _drone
	motion_style({
		"breath_rate": 3.2, "breath": 1.3, "sway_rate": 1.8, "sway": 1.2,
		"fidget": "bob", "fidget_every": 5.5, "fidget_len": 1.4,
		"bounce": 0.2, "hip_roll": 0.3, "swagger": 0.8, "nod": 0.3, "crouch": 0.2, "tilt": 0.2,
		"atk_lean": 0.4, "atk_recoil": 0.3, "atk_follow": 5.5,
		"cast_snap": 3.2, "cast_accent": "rise", "cast_amp": 1.2,
	})
	part(sphere(0.4, 18), mat_hull, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _drone)
	# Fins on both sides and a short antenna on top.
	for side in [-1.0, 1.0]:
		var fin := pivot(Vector3(0.36 * side, 0.02, -0.04), _drone)
		part(prism(0.22, 0.3, 0.06), mat_hull, Vector3(0.08 * side, 0, 0), Vector3(0, 0, -90 * side), Vector3.ONE, fin)
		_fins.append(fin)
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

	# Pivots for the sculpted mesh, last so the nodes before keep their numbers.
	_tool_l = pivot(Vector3(0.26, -0.24, 0.17), _drone)
	_tool_r = pivot(Vector3(-0.26, -0.24, 0.17), _drone)
	_antenna = pivot(Vector3(0, 0.39, -0.07), _drone)
	_tag = pivot(Vector3(-0.31, -0.25, -0.03), _drone)


func _pose(delta: float) -> void:
	var bob := sin(time * 2.4) * 0.07
	_drone.position.y = HOVER + bob
	_drone.rotation.x = move_blend * 0.3 - attack_kick * 0.15
	_shadow.scale = Vector3(1.0 - bob, 0.04, 1.0 - bob)

	_eye_mat.emission_energy_multiplier = 1.4 + windup_blend * 2.5 + attack_kick * 3.0 + cast_pulse * 3.0
	var eye_s := 1.0 + attack_kick * 0.25 + cast_pulse * 0.2
	_eye.scale = Vector3(eye_s, 1.0, eye_s)

	# How hard each ability spins the ring and the motes (Glint holds the
	# ring still as a lens; Mass Reboot spins everything).
	var ring_boost := 0.0
	var mote_boost := 0.0
	match cast_key:
		"W":
			ring_boost = 2.0
			mote_boost = 9.0
		"E":
			ring_boost = 7.0
			mote_boost = 1.0
		"R":
			ring_boost = 12.0
			mote_boost = 7.0
	_ring_spin += delta * (1.2 + cast_pulse * ring_boost + windup_blend * 1.5)
	_ring.rotation.y = _ring_spin
	_mote_spin += delta * (1.8 + cast_pulse * mote_boost)

	# Joints only the ability poses move start from rest each frame.
	_drone.rotation.z = 0.0
	_drone.rotation.y = 0.0
	_drone.position.x = 0.0
	_drone.position.z = 0.0
	_ring_pivot.position = Vector3(0, -0.02, 0)
	_ring_pivot.rotation = Vector3(0, 0, deg_to_rad(-12.0))
	_ring_pivot.scale = Vector3.ONE
	for i in _fins.size():
		_fins[i].rotation = Vector3(0, 0, sin(time * 3.0 + i * PI) * 0.06)
	var spread := 1.0 - move_blend * 0.15
	var tilt := 0.0
	# Idle flourish (bob): a self check, the eye blinking bright and the motes
	# swinging out wide.
	var fw := flourish()
	spread *= 1.0 + 0.5 * fw
	_eye_mat.emission_energy_multiplier += 1.8 * fw
	# Each ability has its own pose over the cast pulse.
	var t := cast_t()
	var env := cast_env()
	match cast_key if cast_pulse > 0.0 else "":
		"Q":
			# Glint: the ring flips upright in front of the eye like a lens,
			# the nose dips and fires through it, rocking back on the shot
			# with the fins swept back.
			var aim := ease01(t / 0.08)
			var shot := ease01((t - 0.1) / 0.06)
			_ring_pivot.rotation = Vector3(PI * 0.5 * aim * env, 0, deg_to_rad(-12.0) * (1.0 - aim * env))
			_ring_pivot.position.z += 0.5 * aim * env
			_ring_pivot.scale = Vector3.ONE * (1.0 - 0.45 * aim * env)
			_drone.rotation.x += lerpf(0.4 * aim, -0.3, shot) * env
			_drone.position.z -= 0.18 * shot * env
			_fins[0].rotation.y -= 0.9 * shot * env
			_fins[1].rotation.y += 0.9 * shot * env
			spread *= 1.0 - 0.4 * env
		"W":
			# Nanite Mend: banks hard and slides toward the ally, the ring
			# rolled with it, and the motes stream far out in a wide arc.
			var bank := ease01(t / 0.12)
			_drone.rotation.z += 0.6 * bank * env
			_drone.rotation.y += 0.5 * bank * env
			_drone.position.x += 0.25 * bank * env
			_drone.position.y += 0.12 * bank * env
			_ring_pivot.rotation.z -= 0.75 * bank * env
			_fins[0].rotation.z += 0.6 * bank * env
			_fins[1].rotation.z += 0.6 * bank * env
			spread *= 1.0 + 1.3 * bank * env
			tilt = 0.9 * bank * env
		"E":
			# Halo Field: the ring lifts up over the drone as a wide halo and
			# the drone ducks under it, fins folding up and the motes drawn
			# in tight to shield it.
			var lift := ease01(t / 0.12)
			_ring_pivot.position.y += 0.6 * lift * env
			_ring_pivot.rotation.z = deg_to_rad(-12.0) * (1.0 - lift * env)
			_ring_pivot.scale = Vector3(1.0 + 0.45 * lift * env, 1.0, 1.0 + 0.45 * lift * env)
			_drone.position.y -= 0.2 * lift * env
			_drone.rotation.x -= 0.25 * lift * env
			_fins[0].rotation.z += 1.0 * lift * env
			_fins[1].rotation.z -= 1.0 * lift * env
			spread *= 1.0 - 0.5 * lift * env
		"R":
			# Mass Reboot: climbs high and turns a full circle, the ring
			# flung out huge and level, fins flared wide and the motes
			# spinning far out around it.
			var up := ease01(t / 0.18)
			_drone.position.y += 0.6 * sin(PI * clampf(t / 0.85, 0.0, 1.0))
			_drone.rotation.y = TAU * ease01(t * 1.3) * env
			_ring_pivot.rotation.z = deg_to_rad(-12.0) * (1.0 - up * env)
			_ring_pivot.scale = Vector3.ONE * (1.0 + 1.1 * up * env)
			_fins[0].rotation.z -= 0.8 * up * env
			_fins[1].rotation.z += 0.8 * up * env
			spread *= 1.0 + 1.6 * up * env
	for i in _motes.size():
		var m: Node3D = _motes[i]
		m.rotation = Vector3(0.5 * sin(i * 2.1) + tilt, _mote_spin + TAU * i / 3.0, 0.35 * cos(i * 1.7))
		m.scale = Vector3.ONE * spread


## Death: the drone's lift fails and it drops to the floor, ring askew.
func _death_extra(d: float) -> void:
	var fall := ease01(d / 0.45)
	_drone.position.y = lerpf(HOVER, 0.28, fall) + 0.08 * sin(PI * clampf((d - 0.45) / 0.2, 0.0, 1.0))
	_ring_pivot.rotation.x = 0.7 * fall
