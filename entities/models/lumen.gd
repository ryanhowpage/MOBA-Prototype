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
	acts_entrance = true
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
		"atk_lean": 0.4, "atk_recoil": 0.3, "atk_follow": 3.6,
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


var _beam_yaw := 0.0


func _pose(_delta: float) -> void:
	var bob := sin(time * 2.4) * 0.07
	_drone.position.y = HOVER + bob
	_drone.rotation.x = move_blend * 0.3 - attack_kick * 0.15
	_shadow.scale = Vector3(1.0 - bob, 0.04, 1.0 - bob)

	_eye_mat.emission_energy_multiplier = 1.4 + windup_blend * 2.5 + attack_kick * 3.0 + cast_pulse * 3.0
	var eye_s := 1.0 + attack_kick * 0.25 + cast_pulse * 0.2
	_eye.scale = Vector3(eye_s, 1.0, eye_s)

	# Whole turns finish at the idle angle, including a second cast
	# immediately after a release. The lens keeps its normal idle speed.
	var cycle := ease01(cast_t()) if cast_pulse > 0.0 else 0.0
	_ring_spin = time * 1.2
	_mote_spin = time * 1.8
	if cast_key == "W" or cast_key == "R":
		_mote_spin += TAU * cycle
	if cast_key == "E" or cast_key == "R":
		_ring_spin += TAU * cycle
	_ring.rotation.y = _ring_spin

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
	var fw := 0.0 if dying else flourish()
	spread *= 1.0 + 0.5 * fw
	_eye_mat.emission_energy_multiplier += 1.8 * fw
	if time > 0.0:
		var bank := sin(time * 2.15) * move_blend
		var pull := windup_blend * (1.0 - ease01(attack_kick * 3.0))
		var fire := ease01(attack_kick * 1.5)
		var rock := sin(PI * attack_kick)
		var check := fw * sin(TAU * flourish_t())
		_drone.position += Vector3(0.1 * bank, 0.11 * pull + 0.13 * fw, -0.18 * pull + 0.24 * fire - 0.14 * rock)
		_drone.rotation += Vector3(0.21 * pull - 0.17 * rock, 0.46 * check, -0.31 * bank + 0.18 * check)
		_ring_pivot.rotation.z += 0.36 * pull - 0.38 * fire + 0.29 * check
		_ring_pivot.scale *= 1.0 - 0.15 * pull + 0.19 * fire
		_tool_l.rotation = Vector3(0.23 * move_blend - 0.36 * fw, -0.16 * fw, 0.15 * rock)
		_tool_r.rotation = Vector3(0.3 * move_blend - 0.22 * pull, 0.27 * fw, 0.17 * pull)
		_antenna.rotation = Vector3(-0.46 * move_blend + 0.28 * rock, 0, -0.32 * check + 0.16 * bank)
		_tag.rotation = Vector3(0.39 * move_blend - 0.46 * rock, 0, -0.25 * bank + 0.47 * check)
		_fins[0].rotation.z -= 0.54 * fire
		_fins[1].rotation.z += 0.54 * fire
		spread += 0.27 * fire + 0.15 * move_blend
	# Each ability has its own pose over the cast pulse.
	var t := cast_t()
	var env := cast_env()
	var lag := ease01((t - 0.09) / 0.16) * sin(TAU * (t - 0.09)) * env
	_tag.rotation.z += 0.56 * lag
	_antenna.rotation.x += 0.39 * lag
	match cast_key if cast_pulse > 0.0 else "":
		"Q":
			# Glint: the ring flips upright in front of the eye like a lens,
			# the nose dips and fires through it, rocking back on the shot
			# with the fins swept back.
			var aim := ease01(t / 0.14)
			var shot := ease01((t - 0.1) / 0.06)
			_ring_pivot.rotation = Vector3(PI * 0.5 * aim * env, 0, deg_to_rad(-12.0) * (1.0 - aim * env))
			_ring_pivot.position.z += 0.5 * aim * env
			_ring_pivot.scale = Vector3.ONE * (1.0 - 0.45 * aim * env)
			_drone.rotation.x += lerpf(0.4 * aim, -0.3, shot) * env
			_drone.position.z -= 0.18 * shot * env
			_fins[0].rotation.y -= 0.9 * shot * env
			_fins[1].rotation.y += 0.9 * shot * env
			# Fold the long needle down and in before the lens locks.
			_tool_l.rotation = _tool_l.rotation.lerp(Vector3(0.41, -0.19, -0.22), aim * env)
			_tool_r.rotation = _tool_r.rotation.lerp(Vector3(0.64, 0.34, 0.25), aim * env)
			spread *= 1.0 + 0.17 * aim * env
		"W":
			# Nanite Mend: banks hard and slides toward the ally, the ring
			# rolled with it, and the motes stream far out in a wide arc.
			var bank := ease01(t / 0.16)
			_tool_l.rotation.x -= (0.57 + 0.19 * lag) * bank * env
			_tool_r.rotation.y += 0.26 * bank * env
			_drone.rotation.z += (0.58 + 0.17 * lag) * bank * env
			_drone.rotation.y += 0.5 * bank * env
			_drone.position.x += (0.37 + 0.1 * lag) * bank * env
			_drone.position.y += 0.12 * bank * env
			_ring_pivot.rotation.z -= 0.75 * bank * env
			_fins[0].rotation.z += (0.58 + 0.17 * lag) * bank * env
			_fins[1].rotation.z += (0.58 + 0.17 * lag) * bank * env
			spread *= 1.0 + 1.3 * bank * env
			tilt = 0.9 * bank * env
		"E":
			# Halo Field: the ring lifts up over the drone as a wide halo and
			# the drone ducks under it, fins folding up and the motes drawn
			# in tight to shield it.
			var lift := ease01(t / 0.16)
			_tool_l.rotation += Vector3(0.23, -0.18, -0.37) * lift * env
			_tool_r.rotation += Vector3(0.36, 0.18, 0.37) * lift * env
			_ring_pivot.position.y += (0.68 + 0.08 * lag) * lift * env
			_ring_pivot.rotation.z = deg_to_rad(-12.0) * (1.0 - lift * env)
			_ring_pivot.scale = Vector3(1.0 + 0.45 * lift * env, 1.0, 1.0 + 0.45 * lift * env)
			_drone.position.y -= 0.2 * lift * env
			_drone.rotation.x -= 0.25 * lift * env
			_fins[0].rotation.z += 1.0 * lift * env
			_fins[1].rotation.z -= 1.0 * lift * env
			spread *= 1.0 - 0.17 * lift * env
		"R":
			# Mass Reboot: climbs high and turns a full circle, the ring
			# flung out huge and level, fins flared wide and the motes
			# spinning far out around it.
			var up := ease01(t / 0.18)
			_drone.position.y += (0.57 + 0.12 * lag) * up * env
			_drone.rotation.y = TAU * ease01(t / 0.86)
			_tool_l.rotation.z += 0.87 * up * env
			_tool_r.rotation.z -= 0.87 * up * env
			_antenna.rotation.z += 0.56 * lag
			_ring_pivot.rotation.z = deg_to_rad(-12.0) * (1.0 - up * env)
			_ring_pivot.scale = Vector3.ONE * (1.0 + 1.1 * up * env)
			_fins[0].rotation.z -= 0.8 * up * env
			_fins[1].rotation.z += 0.8 * up * env
			spread *= 1.0 + 1.6 * up * env
	if time > 0.0 and not dying and hold == "beam" and hold_w > 0.0:
		# Keep the needle on the current patient, including a redirected beam.
		# Reuse the last heading through the release when the zone is gone.
		var beam := (kit as LumenKit).beam() if kit is LumenKit else null
		if is_instance_valid(beam) and is_instance_valid(beam.host) and is_inside_tree():
			var target := to_local(beam.host.global_position)
			if target.x * target.x + target.z * target.z > 0.001:
				_beam_yaw = atan2(target.x, target.z)
			else:
				_beam_yaw = 0.0
		elif hold_t <= _delta or kit == null:
			_beam_yaw = cast_yaw
		var lean := ease01(hold_w)
		var reach := Vector3(sin(_beam_yaw), 0.0, cos(_beam_yaw))
		var bank_angle := -0.32 * reach.x
		_drone.position = _drone.position.lerp(Vector3(0, HOVER + 0.08 + bob * 0.4, 0) + 0.31 * reach, lean)
		_drone.rotation = _drone.rotation.lerp(Vector3(0.34, _beam_yaw, bank_angle), lean)
		_tool_l.rotation.x = lerpf(_tool_l.rotation.x, -0.81, lean)
		_tool_r.rotation.x = lerpf(_tool_r.rotation.x, -0.45, lean)
		_ring_pivot.rotation.z = lerpf(_ring_pivot.rotation.z, -0.34 - bank_angle, lean)
		_fins[0].rotation.z = lerpf(_fins[0].rotation.z, 0.43 + bank_angle, lean)
		_fins[1].rotation.z = lerpf(_fins[1].rotation.z, -0.43 + bank_angle, lean)
		tilt = lerpf(tilt, 0.55, lean)
	for i in _motes.size():
		var m: Node3D = _motes[i]
		m.rotation = Vector3(0.5 * sin(i * 2.1) + tilt, _mote_spin + TAU * i / 3.0, 0.35 * cos(i * 1.7))
		m.scale = Vector3.ONE * spread


## Death: the drone's lift fails and it drops to the floor, ring askew.
func _death_extra(d: float) -> void:
	# The generic power-down lowers and squashes the whole model, including
	# its floor disc. Land the hull independently and fan the tools clear.
	position.y = 0.0
	rotation = Vector3.ZERO
	scale = Vector3.ONE
	var fall := ease01((d - 0.09) / 0.43)
	var rebound := sin(PI * clampf((d - 0.52) / 0.18, 0.0, 1.0))
	var settle := ease01((d - 0.45) / 0.32)
	_drone.position = Vector3(0.1 * fall, lerpf(HOVER, 0.435, fall * fall) + 0.1 * rebound, 0)
	_drone.rotation = Vector3(0.21 * fall * (1.0 - settle), 0.2 * fall, -0.08 * rebound)
	_tool_l.rotation = Vector3(-0.36 * fall, 0.49 * fall, 0.76 * fall)
	_tool_r.rotation = Vector3(-0.32 * fall, -0.58 * fall, -0.73 * fall)
	_antenna.rotation = Vector3(-0.52 * settle, 0, 0.25 * rebound)
	_tag.rotation = Vector3(0.41 * settle, 0, -0.52 * fall)
	_ring_pivot.rotation.x = 0.37 * fall
	_shadow.scale = Vector3(1.0 - 0.25 * fall, 0.04, 1.0 - 0.25 * fall)
	# Coast to a halt relative to the instant of power loss.
	var start := time - d * DEATH_TIME
	var coast := d * (1.0 - 0.5 * d) * DEATH_TIME
	_ring.rotation.y = lerp_angle((start + coast) * 1.2, 0.0, settle)
	for i in _motes.size():
		var m := _motes[i]
		m.rotation.y = lerp_angle((start + coast) * 1.8, 0.0, settle) + TAU * i / 3.0
		m.rotation.x *= 1.0 - settle
		m.rotation.z *= 1.0 - settle
	for i in _fins.size():
		_fins[i].rotation.z = (0.48 if i == 0 else -0.48) * fall
	if skin_id == "lumen_lucky_goldfish":
		return
	# Face down. The loose ring rocks on its rim, then settles around the hull.
	var pitch := 1.56 * ease01((d - 0.06) / 0.51) - 0.12 * rebound
	_drone.rotation = Vector3(pitch, 0.29 * fall, 0)
	_drone.position.y += (0.22 if skin_id == "lumen_jellyfish" else 0.164) * ease01(d / 0.48)
	var rim := 0.68 * sin(PI * ease01((d - 0.03) / 0.69))
	_ring_pivot.rotation = Vector3(rim - pitch, 0, -0.21 * (1.0 - fall))
	_ring_pivot.position = _drone.basis.inverse() * Vector3(0, -0.02 - (_drone.position.y - 0.075) * settle, 0)
	_eye.scale.z *= 1.0 - 0.99 * ease01(d / 0.31)
	_fade_glow(1.0 - ease01(d / 0.34))


## Dip under the halo and roll it upright around the eye for a diagnostic scan.
func _entrance_pose(w: float) -> void:
	var t := entrance_t
	var dip := sin(PI * ease01(t / 0.36))
	var rise := ease01((t - 0.13) / 0.36)
	var roll := ease01((t - 0.19) / 0.37)
	var check := sin(PI * ease01((t - 0.41) / 0.33))
	_drone.position += Vector3(-0.22 * dip, -0.21 * dip + 0.16 * rise + 0.042 * sin(t * 6.0), 0.0) * w
	_drone.rotation += Vector3(0.36 * dip, -0.58 * dip + 0.31 * check, 0.59 * dip - 0.24 * rise) * w
	_ring_pivot.rotation.x += (1.35 * roll + 0.2 * check) * w
	_ring_pivot.scale *= 1.0 + (0.33 * roll + 0.09 * check) * w
	_fins[0].rotation.z -= 0.77 * rise * w
	_fins[1].rotation.z += 0.77 * rise * w
	_tool_l.rotation.z += 0.71 * roll * w
	_tool_r.rotation.z -= 0.71 * roll * w
	_antenna.rotation.z += (0.46 * dip - 0.31 * check) * w
	for mote in _motes:
		mote.scale *= 1.0 + (0.46 * rise + 0.14 * check) * w
