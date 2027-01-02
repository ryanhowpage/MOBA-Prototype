extends ChampionModel
## Roche, Enchanter: a slender figure in a moon-gray suit with a smooth
## round helm, a broken ring of moon debris orbiting at the waist. The
## debris chips fill with silver-teal light as Roche's Tidal Mass grows,
## the ring spins faster on casts. She walks with a light, gliding step.
## Each spell has its own hand-made pose:
##   Q Fracture Line: the right hand rises high and chops straight down
##                    along the line, the ring flipping upright to slice
##                    along it.
##   W Turn the Tide: a half pirouette on her toes, the left arm held out
##                    level and swept from her side round to the front,
##                    the right palm on her chest; the ring tips after it.
##   E Tidebind: the left palm thrust out at the target, then clenched and
##               dragged back to her chest as she leans away, the ring
##               tipping toward the target.
##   R Roche Limit: drops to one knee and slaps both palms flat on the
##                  floor, then rises with both arms spread level to the
##                  sides; the ring sinks to the floor and flies out wide.
## Death: the ring collapses and the chips fall like rubble.

var _ring: Node3D
var _chips: Array[MeshInstance3D] = []
var _chip_mat: StandardMaterial3D
var _visor_mat: StandardMaterial3D
var _spin := 0.0
## Cloth and salvage that hang free (the sculpted mesh follows them).
var _tabard: Node3D
var _tail_l: Node3D
var _tail_r: Node3D
var _haul: Node3D

const SILVER := Color("E8F0F2")
const TIDE := Color("9FD4CF")
const CHIPS := 9


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "crumple"
	humanoid({"hip": 0.88, "hip_w": 0.12, "leg_w": 0.12, "torso_w": 0.36, "torso_h": 0.5, "torso_d": 0.22, "head_r": 0.155, "arm_w": 0.09, "arm_len": 0.55})
	# Motion: a light, gliding step, hips rolling like a tide; slow wide sways
	# at rest, and now and then a loose side-to-side drift with the debris ring
	# swinging after her. Every spell sways her off her line.
	motion_style({
		"breath_rate": 2.0, "breath": 0.9, "sway_rate": 0.6, "sway": 1.6,
		"fidget": "sway", "fidget_every": 8.5, "fidget_len": 2.4,
		"hip_roll": 0.6, "swagger": 1.2, "nod": -0.1, "tilt": 0.2,
		"atk_lean": 0.3, "atk_twist": 0.25, "atk_follow": 3.6,
		"cast_snap": 2.2, "cast_accent": "sway", "cast_amp": 1.4,
	})
	# A light, gliding step: low feet, a soft arm swing, barely leaning.
	stride = 0.5
	foot_lift = 0.05
	arm_swing = 0.22
	lean = 0.08
	# Smooth round helm with a crescent visor.
	_visor_mat = DarkRelay.glow_mat(TIDE, 1.8)
	part(box(0.22, 0.05, 0.03), _visor_mat, Vector3(0, 0.02, 0.15), Vector3(0, 0, 0), Vector3.ONE, head)
	part(box(0.14, 0.025, 0.03), _visor_mat, Vector3(0, -0.035, 0.15), Vector3(0, 0, 0), Vector3.ONE, head)
	part(sphere(0.17, 16), mat_trim, Vector3(0, 0.0, -0.01), Vector3.ZERO, Vector3(1, 1, 0.95), head)
	part(box(0.36, 0.035, 0.23), mat_team, Vector3(0, 0.26, 0), Vector3.ZERO, Vector3.ONE, torso)
	# A soft collar and a long tabard panel, moon-gray.
	part(cyl(0.16, 0.2, 0.08, 14), mat_tint, Vector3(0, 0.52, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.2, 0.42, 0.02), mat_tint, Vector3(0, -0.08, 0.125), Vector3.ZERO, Vector3.ONE, torso)
	# The broken debris ring: chips on a tilted orbit, one gap left open. Each
	# chip's tumble is fixed (not random) so the sculpted mesh can follow it.
	_ring = pivot(Vector3(0, 1.0, 0))
	_chip_mat = DarkRelay.glow_mat(TIDE, 1.0)
	for i in CHIPS:
		var ang := TAU * float(i) / float(CHIPS + 2)
		var chip := part(box(0.13, 0.08, 0.1), _chip_mat if i % 3 != 1 else mat_hull,
			Vector3(cos(ang) * 0.65, 0, sin(ang) * 0.65), Vector3(fmod(i * 23.0 + 7.0, 40.0), ang * 57.3, fmod(i * 31.0 + 11.0, 40.0)), Vector3.ONE * (0.8 + 0.1 * (i % 3)), _ring)
		_chips.append(chip)
	# Silver bracers.
	for hand in [hand_l, hand_r]:
		part(cyl(0.06, 0.06, 0.1, 10), DarkRelay.glow_mat(SILVER, 1.0), Vector3(0, 0.06, 0), Vector3.ZERO, Vector3.ONE, hand)
	# Last, so no node above changes its number: the front panel, the two back
	# tails and the netted moonstone on the right hip.
	_tabard = pivot(Vector3(0, 0.2, 0.13), hips)
	_tail_l = pivot(Vector3(0.08, 0.2, -0.12), hips)
	_tail_r = pivot(Vector3(-0.08, 0.2, -0.12), hips)
	_haul = pivot(Vector3(-0.18, 0.18, -0.03), hips)


func _pose(_delta: float) -> void:
	pose_humanoid()
	var champ = get_parent()
	var fill := 0.0
	if champ != null and champ.get("roche_bank") != null and champ.has_method("passive_value"):
		var cap: float = champ.passive_value("bank_cap")
		if cap > 0.0:
			fill = clampf(champ.roche_bank / cap, 0.0, 1.0)
	_chip_mat.emission_energy_multiplier = 0.8 + fill * 2.6 + cast_pulse * 2.0
	_visor_mat.emission_energy_multiplier = 1.4 + fill * 1.2
	var t := cast_t()
	var w := cast_env()
	var drive := ease01(t / 0.17) * w
	_spin = time * 0.9 + (TAU * ease01(t) if cast_pulse > 0.0 else 0.0)
	var tilt_x := 0.28
	var tilt_z := 0.12
	var wide := 1.0 + drive * 0.3
	var ring_y := 1.0 + sin(time * 1.6) * 0.04
	for i in _chips.size():
		_chips[i].position.y = sin(time * 2.0 + i * 1.3) * 0.05
	# A light, open stance; the right hand flicks shards on attacks.
	arm_l.rotation = Vector3(-0.2 - step * arm_swing, 0, 0.35)
	arm_r.rotation = Vector3(-0.35 + step * arm_swing - windup_blend * 1.0 - attack_kick * 0.6, 0, -0.3)
	if time > 0.0:
		var pace := sin(gait_phase - 0.7) * stride_scale
		var wave := flourish() * sin(TAU * flourish_t())
		var chase := ease01((t - 0.1) / 0.15) * sin(TAU * (t - 0.1)) * w
		var pull := windup_blend * (1.0 - ease01(attack_kick * 2.6))
		var strike := ease01(attack_kick * 1.45)
		var trail := sin(PI * attack_kick)
		torso.rotation += Vector3(-0.09 * pull + 0.2 * strike, -0.47 * pull + 0.51 * strike, 0.13 * wave)
		head.rotation.y += 0.36 * wave - 0.32 * strike
		arm_r.rotation = Vector3(-0.35 + step * arm_swing - 1.52 * pull - 1.4 * strike,
				-0.36 * strike + 0.6 * trail, -0.3 - 0.82 * pull - 0.39 * trail)
		arm_l.rotation += Vector3(-0.75 * pull + 0.4 * strike, 0, 0.7 * trail + 0.56 * flourish())
		tilt_z += 0.29 * pull - 0.36 * strike
		wide += 0.26 * trail
		# The net swings across the belt after the heavier cloth has turned.
		var drift := 0.26 * pace + 0.25 * wave + 0.48 * chase - 0.26 * trail
		var stream := 0.43 * move_blend + 0.19 * drive
		_tabard.rotation = Vector3(-0.12 * pace * pace - 0.13 * drive, 0.18 * drift, 0.23 * drift)
		_tail_l.rotation = Vector3(stream + 0.17 * pace, 0.32 * drift, drift + 0.19 * drive)
		_tail_r.rotation = Vector3(stream - 0.16 * pace, -0.28 * drift, 0.83 * drift - 0.21 * drive)
		_haul.rotation = Vector3(0.24 * pace - 0.25 * strike, 0, -0.6 * drift + 0.21 * chase)
	match cast_key if cast_pulse > 0.0 else "":
		"Q":
			# Fracture Line: a chop from high straight down along the line.
			var raise := ease01(t / 0.09)
			var chop := ease01((t - 0.09) / 0.105)
			_arm(arm_r, Vector3(lerpf(-2.92, -1.54 + 0.52 * sin(PI * t), chop), 0.0, lerpf(-0.15, 0.05, chop)), raise * w)
			_arm(arm_l, Vector3(0.62, 0.0, 0.81), raise * w)
			torso.rotation.x += (-0.15 * raise * (1.0 - chop) + 0.3 * chop) * w
			torso.rotation.y += 0.41 * chop * w
			head.rotation.x += 0.15 * chop * w
			leg_r.rotation.x -= 0.3 * chop * w
			leg_l.rotation.x += 0.25 * chop * w
			tilt_z = lerpf(tilt_z, PI * 0.5, chop * w)
			tilt_x = lerpf(tilt_x, 0.0, chop * w)
		"W":
			# Turn the Tide: a half pirouette on her toes, the left arm held out
			# level and swept round from her side to the front to hand out the
			# shield, the right palm laid on her chest; the ring tips after the arm.
			var turn := ease01(t / 0.12)
			var sweep := ease01((t - 0.075) / 0.35)
			hips.rotation.y += lerpf(-0.45, 0.54, sweep) * turn * w
			_tail_l.rotation.z += 0.48 * turn * w
			_tail_r.rotation.z += 0.36 * turn * w
			torso.rotation.y += lerpf(-0.7, 0.45, sweep) * turn * w
			head.rotation.y += lerpf(-0.4, 0.35, sweep) * turn * w
			hips.position.y += 0.025 * turn * w * idle_weight()
			torso.rotation.z -= 0.12 * turn * w
			_arm(arm_l, Vector3(lerpf(-0.15, -1.45, sweep), 0.0, lerpf(1.45, 0.25, sweep)), turn * w)
			_arm(arm_r, Vector3(-1.1, 0.0, 0.95), turn * w)
			leg_l.rotation.z = 0.12 * turn * w
			leg_r.rotation.x += 0.25 * turn * w
			tilt_z = lerpf(tilt_z, -0.67, ease01((t - 0.06) / 0.18) * w)
			tilt_x = lerpf(tilt_x, 0.35 * sweep, turn * w)
		"E":
			# Tidebind: left palm thrust out, then clenched and dragged back.
			var thrust := ease01(t / 0.145)
			var drag := ease01((t - 0.21) / 0.29)
			_arm(arm_l, Vector3(lerpf(-1.73, -0.94, drag), -0.34 * drag, lerpf(0.16, -0.25, drag)), thrust * w)
			torso.rotation.y -= 0.3 * thrust * w
			torso.rotation.x += (0.22 * thrust - 0.57 * drag) * w
			hips.position.z -= 0.05 * drag * w
			leg_l.rotation.x -= 0.3 * thrust * w
			leg_r.rotation.x += 0.15 * thrust * w
			_arm(arm_r, Vector3(0.35, 0.0, -1.01), thrust * w)
			tilt_x = lerpf(tilt_x, 0.75, thrust * w)
		"R":
			# Roche Limit: drops to one knee and slaps both palms flat on the
			# floor, then rises with both arms spread level to the sides; the ring
			# sinks to the floor with the slap and flies out wide as she rises.
			var slap := ease01(t / 0.175)
			var rise := ease01((t - 0.24) / 0.32)
			var kneel := slap * (1.0 - rise)
			hips.position.y -= 0.43 * kneel * w
			_tabard.rotation.x -= 0.93 * kneel * w
			_tail_l.rotation.x += 0.79 * kneel * w
			_tail_r.rotation.x += 0.79 * kneel * w
			torso.rotation.x += 1.32 * slap * (1.0 - rise) * w
			head.rotation.x += (0.25 * slap * (1.0 - rise) - 0.3 * rise) * w
			leg_l.rotation.x -= 0.9 * kneel * w
			leg_r.rotation.x += 0.45 * kneel * w
			_arm(arm_l, Vector3(lerpf(-1.33, -0.1, rise), 0.0, lerpf(0.15, 1.5, rise)), slap * w)
			_arm(arm_r, Vector3(lerpf(-1.33, -0.1, rise), 0.0, lerpf(-0.15, -1.5, rise)), slap * w)
			ring_y = lerpf(ring_y, lerpf(0.16, 0.92, rise), slap * w)
			wide = 1.0 + (0.2 * slap + 1.2 * rise) * w
			tilt_x = lerpf(tilt_x, 0.0, slap * w)
			tilt_z = lerpf(tilt_z, 0.0, slap * w)
	# Idle flourish (sway): the debris ring tips and swings after her like a
	# tide pulled by the moon.
	var fw := flourish()
	if fw > 0.0:
		tilt_z += 0.46 * sin(TAU * flourish_t()) * fw
		ring_y += 0.06 * fw
	_ring.position = Vector3(0, ring_y, 0)
	_ring.basis = Basis.from_euler(Vector3(tilt_x, 0, tilt_z)) * Basis(Vector3.UP, _spin) * Basis.from_scale(Vector3(wide, 1, wide))
	if cast_pulse > 0.0:
		_feet_on_floor()


## Keeps the soles on the floor when a cast pose sinks the hips: a leg that
## would push its foot through the floor swings out until it fits.
func _feet_on_floor() -> void:
	_foot_fit(leg_l)
	_foot_fit(leg_r)


func _foot_fit(leg: Node3D) -> void:
	var reach := hip_height * cos(leg.rotation.z)
	if reach <= 0.0:
		return
	var side := -1.0 if leg.rotation.x < 0.0 else 1.0
	# A few passes, since the tilted sole needs more room the further it swings.
	for i in 3:
		var room := hips.position.y + leg.position.y + 0.005 - 0.16 * absf(sin(leg.rotation.x)) - 0.1 * absf(sin(leg.rotation.z))
		if room >= reach * cos(leg.rotation.x):
			return
		leg.rotation.x = acos(clampf(room / reach, 0.0, 1.0)) * side


func _death_extra(d: float) -> void:
	# Level the orbit before landing. Stagger the chips and give each
	# one a short, low bounce instead of dragging rubble around the body.
	var level := ease01(d / 0.37)
	var stop := ease01(d / 0.57)
	var phase := (time - d * DEATH_TIME) * 0.9
	_ring.position = Vector3(0, 1.0 - position.y, 0)
	var tilt := Basis.from_euler(Vector3(0.28, 0, 0.12) * (1.0 - level))
	_ring.basis = tilt * Basis(Vector3.UP, lerp_angle(phase, 0.0, stop))
	for i in _chips.size():
		var impact := 0.46 + 0.041 * (i % 5)
		var drop := ease01((d - 0.13) / (impact - 0.13))
		var hop := sin(PI * clampf((d - impact) / 0.16, 0.0, 1.0))
		_chips[i].position.y = -0.934 * drop * drop + (0.055 + 0.025 * (i % 3)) * hop
	_tabard.rotation = Vector3(-0.91 * level, 0, 0.14 * stop)
	_tail_l.rotation = Vector3(1.04 * stop, 0, 0.4 * level)
	_tail_r.rotation = Vector3(0.92 * stop, 0, -0.45 * level)
	_haul.rotation = Vector3(0.26 * level, 0, -0.79 * stop)


## Scoop the moon fragments up into a slanted orbit between outstretched hands.
func _entrance_pose(w: float) -> void:
	if w <= 0.0:
		return
	var t := entrance_t
	leg_l.rotation.z += 0.31 * w
	leg_r.rotation.z -= 0.31 * w
	hips.position.y -= 0.022 * w * w
	var turn := ease01((t - 0.15) / 0.38)
	var orbit := ease01((t - 0.24) / 0.39)
	var ebb := sin(4.1 * (t - 0.64))
	torso.rotation += Vector3(0.24 - 0.36 * turn, -0.32 * turn, 0.18 * turn) * w
	head.rotation += Vector3(0.28 - 0.42 * turn, 0.59 * orbit, -0.16) * w
	# Keep the long moon staff low while the fragments rise past it.
	if skin_id == "roche_tides_of_time":
		_arm(arm_l, Vector3(-0.38, 0, 0.55 + 0.12 * turn), w)
	else:
		_arm(arm_l, Vector3(-0.65 - 1.55 * turn, 0, -0.19 + 1.17 * turn), w)
	_arm(arm_r, Vector3(-0.71 + 0.89 * turn, 0, 0.21 - 1.42 * turn), w)
	_ring.position.y += (0.34 * orbit + 0.06 * ebb) * w
	var bank := (0.69 + 0.08 * ebb) * orbit * w
	_ring.basis = Basis(Vector3.BACK, bank) * Basis(Vector3.RIGHT, -0.35 * orbit * w) * _ring.basis
	_tail_l.rotation.z += 0.48 * orbit * w
	_tail_r.rotation.z -= 0.27 * turn * w
