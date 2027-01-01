extends "res://entities/models/wiretap.gd"
## Ghost In The Wires, a skin for Wiretap: a telegraph pole, then a switchboard,
## then a coat drawn in light with nobody in it. The pivots hold parts of the
## skin's mesh (tools/voyager_meshes/skins/wiretap_ghost_in_the_wires.py). A
## pivot is empty in the forms that have no part for it.
## What the default pivots hold: _reel turns about Z in every form (the
## sounder's needle, the rotary dial, the ring of signal bars). _spool is the
## paper reel in form 1 and empty after. _tails and _tips are the ends of the
## paper tape in form 1 and empty after. _aerial, _coat_l, _coat_r and _coat_b
## are always empty. _jaw_l is the telegraph key's lever in form 1 (_jaw_r is
## empty then), both halves of the plug's tip in form 2, two prongs of light
## in form 3.

var _halo: Node3D  ## Form 3: the inner ring of dots and dashes in the head. Turns about Z, against _reel.
var _coat_tail_l: Node3D  ## All forms: the coat's left tail, from the belt. Swings back with +X, out with +Z.
var _coat_tail_r: Node3D  ## All forms: the right tail. Swings back with +X, out with -Z.
var _coat_end_l: Node3D  ## All forms: the lower half of each tail, on it.
var _coat_end_r: Node3D
var _lines: Array[Node3D] = []  ## All forms: three cords that hang from the back: left, right, middle.
var _line_ends: Array[Node3D] = []  ## All forms: the lower half of each cord, with its plug, on it.
var _screens: Array[Node3D] = []  ## Forms 2 and 3: three small screens on the back, the lowest first. Each may tilt and hop.
var _phones_ring: Node3D  ## Form 3: turns about Y and carries the three telephones round the body.
var _phones: Array[Node3D] = []  ## Form 3: the telephones themselves, each on _phones_ring facing out. Bob and shake.


func _build() -> void:
	super()
	_halo = pivot(Vector3.ZERO, _dial)
	_coat_tail_l = pivot(Vector3(0.12, 0.08, -0.05), hips)
	_coat_tail_r = pivot(Vector3(-0.12, 0.08, -0.05), hips)
	_coat_end_l = pivot(Vector3(0.05, -0.32, -0.05), _coat_tail_l)
	_coat_end_r = pivot(Vector3(-0.05, -0.32, -0.05), _coat_tail_r)
	for x: float in [0.15, -0.15, 0.0]:
		var line := pivot(Vector3(x, 0.30 if x != 0.0 else 0.22, -0.17), torso)
		_lines.append(line)
		_line_ends.append(pivot(Vector3(0, -0.34, -0.08), line))
	for i in 3:
		_screens.append(pivot(Vector3([0.0, 0.015, -0.01][i], [0.235, 0.405, 0.545][i], [-0.205, -0.195, -0.185][i]), torso))
	_phones_ring = pivot(Vector3(0, 0.30, 0), hips)
	for i in 3:
		var a := TAU * i / 3.0
		var phone := pivot(Vector3(sin(a) * 0.52, [0.06, -0.10, 0.18][i], cos(a) * 0.52), _phones_ring)
		phone.rotation.y = a
		_phones.append(phone)
	acts_recall = true


const HOOK := Vector3(-0.38, 0.845, 0.46)
const EAR := Vector3(-0.255, 1.69, 0.16)


func on_revive() -> void:
	_held_pose.clear()
	_held_parts.clear()
	_spin = 0.0
	_stream = 0.0
	super()
	_recall_pose(0.0)


# Blend the target, not the arm angles. The elbow still solves against the same pole.
func _receiver(target: Vector3, aim: Vector3, weight: float) -> void:
	var wrist := arm_r.transform * _fore_r.transform * hand_r.position
	var old := hand_r.basis.orthonormalized()
	_reach(arm_r, _fore_r, wrist.lerp(target, weight), Vector3(-0.7, -0.45, -0.6))
	_point_clamp(aim.normalized())
	hand_r.basis = old.slerp(hand_r.basis.orthonormalized(), weight)


func _key(t: float, at: float, length: float) -> float:
	return ease01((t - at) / 0.055) * (1.0 - ease01((t - at - length) / 0.065))


func _pose(delta: float) -> void:
	if dying and death_t == 0.0 and not _held_parts.has(_halo):
		_hold_pose()
		_held_parts.append_array([_halo, _reel, _spool, _phones_ring, _coat_tail_l, _coat_tail_r, _coat_end_l, _coat_end_r])
		_held_parts.append_array(_lines)
		_held_parts.append_array(_line_ends)
		_held_parts.append_array(_phones)
		_held_parts.append_array(_screens)
	super(delta)
	if time <= 0.0 or dying:
		return
	hips.scale = Vector3.ONE
	_phones_ring.scale = Vector3.ONE
	var pace := minf(stride_scale, 1.0)
	var busy := maxf(maxf(attack_kick, windup_blend), maxf(_listen, cast_env() if cast_pulse > 0.0 else 0.0))
	var calm := 0.0 if stunned else 1.0 - ease01(3.0 * busy)
	var listen_w := flourish() * ease01(flourish_t() / 0.21)
	var drift := sin(time * 1.83)
	var clerk := 1.0 if form == 2 else 0.0
	var ghost := 1.0 if form == 3 else 0.0
	var floating := ghost * calm
	var cycle := fposmod(time, 2.45)
	var tap := (_key(cycle, 0.14, 0.12) + _key(cycle, 0.47, 0.12) + _key(cycle, 0.83, 0.46)) * (1.0 - listen_w)
	var dial := ease01((cycle - 0.2) / 0.84) - ease01((cycle - 1.22) / 0.38)
	dial -= 0.11 * sin((cycle - 1.60) * 23.0) * _key(cycle, 1.54, 0.29)
	var skip := pow(maxf(0.0, sin(2.0 * gait_phase)), 8.0) * pace
	var lag := gait_wave(-0.82)
	if calm > 0.0:
		var h := Vector3(0.025 * step, 0.05 * step, -0.035 * step)
		h = h.lerp(Vector3(0.26 * pace, -0.34 * step, 0.12 * step), clerk)
		h = h.lerp(Vector3(0.14 * pace + 0.08 * drift, 0.21 * sin(1.1 * time), -0.14 * lag), ghost)
		torso.rotation = torso.rotation.lerp(h + Vector3(-0.09, 0.24, -0.15) * listen_w, calm)
		head.rotation = head.rotation.lerp(Vector3(0.13 * tap, -0.23 * dial * clerk, 0.09 * drift * ghost)
				+ Vector3(0.04, -0.46, -0.38) * listen_w, calm)
		hips.position.y = lerpf(hips.position.y, hip_height + 0.19 + 0.072 * drift + 0.065 * skip, floating)
		hips.position.x += 0.048 * skip * floating
		leg_l.rotation = leg_l.rotation.lerp(Vector3(0.16 + 0.35 * pace, 0, 0.1), floating)
		leg_r.rotation = leg_r.rotation.lerp(Vector3(0.32 + 0.15 * pace, 0, -0.08), floating)
		leg_l.position.y *= 1.0 - floating
		leg_r.position.y *= 1.0 - floating
		var left := Vector3(0.30, 0.015, 0.065 - 0.12 * step)
		var right := Vector3(-0.39, 0.31 - 0.078 * tap, 0.34 + 0.06 * step)
		left = left.lerp(Vector3(0.34, 0.25 - 0.17 * step, 0.22 - 0.27 * step), clerk)
		right = right.lerp(Vector3(-0.36, 0.31 + 0.15 * step, 0.23 + 0.26 * step), clerk)
		left = left.lerp(Vector3(0.53 + 0.08 * drift, 0.19, -0.21 * pace), ghost)
		right = right.lerp(Vector3(-0.54, 0.22 - 0.09 * drift, 0.18 - 0.34 * pace), ghost)
		var wrist := arm_l.transform * _fore_l.transform * hand_l.position
		left = left.lerp(Vector3(0.24, 0.79, 0.09), listen_w)
		_reach(arm_l, _fore_l, wrist.lerp(left, calm), Vector3(0.9, -0.22, -0.5))
		_receiver(right, Vector3(-0.14, 0.14 + clerk - 0.36 * tap, 1.0), calm)
		if form == 1:
			_jaw_l.rotation.x = 0.47 * tap * calm
			_reel.rotation.z = lerp_angle(_reel.rotation.z, -0.57 * tap, calm)
		elif form == 2:
			_reel.rotation.z = lerp_angle(_reel.rotation.z, -2.65 * dial * (1.0 - listen_w), calm)
	_halo.rotation.z = time * 1.42
	_phones_ring.rotation = Vector3(0.14 * drift, time * 1.27, 0.14 * cos(time * 1.83))
	var trail := 0.36 * pace + 0.20 * ghost + 0.15 * busy
	_coat_tail_l.rotation = _coat_l.rotation * 0.62 + Vector3(trail + 0.18 * lag, 0, 0.16 * ghost)
	_coat_tail_r.rotation = _coat_r.rotation * 0.62 + Vector3(trail - 0.18 * lag, 0, -0.16 * ghost)
	_coat_end_l.rotation = Vector3(0.29 * gait_wave(-1.32) + 0.15 * drift, 0, 0.08)
	_coat_end_r.rotation = Vector3(-_coat_end_l.rotation.x, 0, -0.08)
	for i in 3:
		var twitch := _key(cycle, 1.18 + 0.13 * i, 0.07) * clerk
		var swing := gait_wave(-0.55 - i * 0.47)
		_lines[i].rotation = Vector3(trail + 0.42 * twitch + 0.27 * swing, 0, 0.31 * lag + 0.12 * sin(time * 2.0 + i))
		_line_ends[i].rotation = Vector3(0.35 * swing - 0.53 * twitch, 0, 0.27 * sin(2.2 * time + i))
		_screens[i].rotation.x = -0.34 * twitch + 0.12 * swing
		_screens[i].scale = Vector3.ONE
		_phones[i].rotation.z = 0.19 * sin(3.2 * time + i * 2.0)
		_phones[i].position.y = (0.06 if i == 0 else (-0.10 if i == 1 else 0.18)) + 0.09 * sin(time * 2.1 + i * 2.0)
		_phones[i].scale = Vector3.ONE


func _recall_pose(w: float) -> void:
	if not props.has("phone"):
		return
	var table: Node3D = props["phone"]
	var handset: Node3D = props["phone/handset"]
	# Keep nonuniform stretch outside the skeleton. Rotated child bones
	# under an anisotropic hips transform would shear during the pull.
	scale = Vector3.ONE
	position = Vector3.ZERO
	table.position = Vector3.ZERO
	table.visible = w > 0.0
	table.scale = Vector3.ONE * (maxf(w, 0.001) if w > 0.0 else 1.0)
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		handset.position = HOOK
		handset.rotation = Vector3.ZERO
		return
	var t := recall_t
	var left := recall_left
	var ring := _key(t, 0.21, 0.47) + _key(t, 1.25, 0.43) + _key(t, 2.27, 0.46)
	var shake := ring * sin(t * 46.0)
	var answer := ease01((t - 2.72) / 0.56)
	var lift := ease01((t - 3.28) / 0.83)
	var drop := ease01((0.49 - left) / 0.31)
	var bounce := sin(PI * clampf((0.18 - left) / 0.15, 0.0, 1.0))
	var draw := ease01((1.5 - left) / 1.05)
	var up := lift * (1.0 - drop)
	var attention := ease01(t / 0.41) * (1.0 - lift)
	var bow := answer * (1.0 - lift)
	handset.position = HOOK.lerp(EAR, up) + Vector3(-0.19 * sin(PI * up), 0.033 * absf(shake) + 0.047 * bounce, 0)
	handset.rotation = Vector3(0, 0.24 * up, 1.29 * up + 0.21 * shake - 0.15 * bounce)
	hips.position = hips.position.lerp(Vector3(0, hip_height - 0.12 * bow, 0.04 * bow), w)
	hips.rotation = hips.rotation.lerp(Vector3.ZERO, w)
	torso.rotation = torso.rotation.lerp(Vector3(0.13 * attention + 0.57 * bow, -0.23 * attention, 0.07 * bow), w)
	head.rotation = head.rotation.lerp(Vector3(0.54 * attention - 0.25 * bow - 0.12 * ring,
			-0.51 * attention, 0.17 * ring + 0.28 * lift + 0.045 * sin(4.1 * t)), w)
	var target := (hips.transform * torso.transform).affine_inverse() * handset.position
	var ready := Vector3(-0.41 - 0.09 * ring, 0.21 + 0.15 * ring, 0.19)
	_receiver(ready.lerp(target, answer), Vector3(-0.16, 0.1 + lift, 0.8 - 0.6 * lift), w)
	_jaw_l.rotation.y = lerpf(_jaw_l.rotation.y, 0.38 * (1.0 - answer), w)
	_jaw_r.rotation.y = -_jaw_l.rotation.y
	_phones_ring.scale = Vector3.ONE * (1.0 - 0.999 * w * answer)
	# Draw the coat out to a single vertical filament before the hook catches it.
	var thin := ease01((1.5 - left) / 0.75)
	var short := ease01((1.1 - left) / 0.65)
	var width := 1.0 - 0.95 * thin * w
	scale = Vector3(width, 1.0 + 0.16 * thin * w, width)
	position = (EAR - scale * hips.position) * w * draw
	table.position = -position / scale
	table.scale /= scale
	hips.scale = Vector3.ONE * (1.0 - 0.999 * short * w)
	if fx != null:
		fx.visible = w * draw < 0.94


func _death_extra(d: float) -> void:
	# Unplug, hold the outline for a beat, then let it fold straight down.
	var grasp := ease01(d / 0.22)
	var pull := ease01((d - 0.22) / 0.15)
	var fall := ease01((d - 0.53) / 0.36)
	var flat := ease01((d - 0.71) / 0.28)
	var snap := sin(PI * clampf((d - 0.36) / 0.17, 0.0, 1.0))
	position = Vector3.ZERO
	rotation = Vector3.ZERO
	scale = Vector3.ONE
	hips.position = Vector3(0, hip_height - 0.74 * fall, 0)
	hips.rotation = Vector3(0, 0.24 * pull, 0)
	hips.scale = Vector3.ONE
	scale = Vector3(1.0 + 0.24 * flat, 1.0 - 0.84 * flat, 1.0 + 0.2 * flat)
	torso.rotation = Vector3(-0.17 * snap + 0.82 * fall, -0.29 * grasp, -0.14 * pull)
	head.rotation = Vector3(0.26 * grasp - 0.45 * snap + 0.48 * fall, 0.47 * grasp, 0.36 * pull)
	leg_l.rotation = Vector3(-1.29 * fall, 0, 0.33 * fall)
	leg_r.rotation = Vector3(-1.47 * fall, 0, -0.45 * fall)
	var cord := Vector3(0.15, 0.30, -0.17)
	_lines[0].rotation = Vector3(-0.28 * pull, 0, 1.35 * pull)
	var grip := cord + _lines[0].basis * _line_ends[0].position
	var hand := KEYS_AT.lerp(grip, grasp).lerp(Vector3(0.64, 0.04, 0.21), fall)
	_reach(arm_l, _fore_l, hand, Vector3(0.85, 0.04, -0.56))
	_reach(arm_r, _fore_r, CLAMP_AT.lerp(Vector3(-0.55, 0.02, 0.13), pull), Vector3(-0.7, -0.45, -0.6))
	_point_clamp(Vector3(-0.6, 0.7 - pull, 0.5).normalized())
	hand_l.rotation = Vector3(-0.52 * grasp, 0, -0.4 * pull)
	_jaw_l.rotation = Vector3(0, 0.38 * pull, 0)
	_jaw_r.rotation = -_jaw_l.rotation
	_reel.rotation.z = -1.8 * pull
	_halo.rotation.z = 2.2 * pull
	_spool.rotation.z = 0.8 * pull
	_phones_ring.rotation = Vector3(0, 1.4 * pull, 0)
	_phones_ring.scale = Vector3.ONE
	for i in 3:
		var out := ease01((d - 0.06 - 0.105 * i) / 0.18)
		_screens[i].scale = Vector3.ONE * (1.0 - 0.999 * out)
		_screens[i].rotation.x = 0.8 * out
		_phones[i].scale = _screens[i].scale
		_phones[i].position.y = 0.11 - 0.58 * out
		_phones[i].rotation.z = 0.84 * out
		if i > 0:
			_lines[i].rotation = Vector3(0.59 * fall, 0, -0.34 * snap)
		_line_ends[i].rotation = Vector3(0.48 * fall, 0, -0.66 * snap)
	_coat_tail_l.rotation = Vector3(0.95 * fall, 0, 0.77 * fall)
	_coat_tail_r.rotation = Vector3(1.12 * fall, 0, -0.69 * fall)
	_coat_end_l.rotation = Vector3(0.61 * flat, 0, 0.24 * flat)
	_coat_end_r.rotation = Vector3(0.74 * flat, 0, -0.26 * flat)
	for i in 2:
		_tails[i].rotation = Vector3(1.55 * fall, 0, 0.35 * snap)
		_tips[i].rotation = Vector3(0.78 * fall, 0, 0)
	_release_pose(ease01(d / 0.17))
