extends ChampionModel
## Retrograde, Assassin (The Scions of Time): a thin, long-limbed figure in dark
## violet armor with ivory plates. In place of a head he has a small banded
## planet inside a tilted ring that turns the wrong way. A bladed ring floats
## behind his back; it is his weapon. Every clock on him (one on the chest, one
## on each forearm) runs backward. Long split coat tails.
##
## Idle: the ring hangs askew and he lifts a forearm to read its dial. Walk: a
## smooth prowl, coat tails trailing. Attack: the ring swings round his side and
## saws across in front of him. Q Return Path pulls the ring off his back and
## throws it (ring_away hides it until it is home); W Take It Back starts
## folded up and unfolds; E Cut Ahead is a low slide with crossed arms; R Walk
## It Back holds one hand out and turns it counter-clockwise while the ring
## grows behind him. Death: every clock stops, the ring drops, rolls off to one
## side and tips over, and he falls back stiff as a stopped pendulum.

const VIOLET := Color("C3A2FF")
const IVORY := Color("E8DFCA")
const BRASS := Color("C39A4A")
## Where the ring floats (its middle, from the torso's origin).
const RING_REST := Vector3(0.0, 0.50, -0.34)
## Middle of the chest: the ring shrinks to nothing there, out of sight.
const RING_HIDE := Vector3(0.0, 0.42, 0.0)
const PLANET_TILT := Vector3(0.0, 0.0, 0.24)
const BAND_TILT := Vector3(0.06, 0.0, 0.40)

## True while Return Path's ring is out: the one on his back is gone. Set by
## RetrogradeFx from the ring in flight, on the server and on clients alike.
var ring_away := false

var _glow_mat: StandardMaterial3D
var _halo: Node3D
var _globe: Node3D
var _band: Node3D
var _hand_min: Node3D
var _hand_hour: Node3D
var _dial_l: Node3D
var _dial_r: Node3D
var _tail_l: Node3D
var _tail_r: Node3D
var _spin := 0.0
var _clock := 0.0
## 1 ring on his back, 0 gone.
var _ring_shown := 1.0
var _tail_swing := 0.0
var _push_l := 0.0
var _push_r := 0.0
var _sink := 0.0
var _fall_spin := 0.0


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "back"
	humanoid({"hip": 0.98, "hip_w": 0.1, "leg_w": 0.12, "torso_w": 0.37, "torso_h": 0.48, "torso_d": 0.22, "head_r": 0.0, "arm_w": 0.09, "arm_len": 0.66})
	stride = 0.56
	arm_swing = 0.3
	lean = 0.2
	motion_style({
		"breath_rate": 1.7, "breath": 0.7, "sway_rate": 0.8, "sway": 1.35,
		"fidget": "scan", "fidget_every": 7.4, "fidget_len": 2.3,
		"bounce": 0.0, "hip_roll": 0.18, "swagger": 1.25, "nod": -0.3, "crouch": 0.24,
		"atk_lean": 0.0, "atk_twist": 0.0, "atk_recoil": 0.0, "atk_follow": 2.55,
		"cast_snap": 2.7, "cast_accent": "sway", "cast_amp": 0.34,
	})
	_glow_mat = DarkRelay.glow_mat(VIOLET, 1.7)
	var ivory := paint2(IVORY)
	var brass := accent_mat(BRASS)
	# Chest clock and team ring, belt.
	part(cyl(0.085, 0.085, 0.03, 20), ivory, Vector3(0, 0.46, 0.13), Vector3(90, 0, 0), Vector3.ONE, torso)
	part(torus(0.09, 0.108, 24), mat_team, Vector3(0, 0.46, 0.135), Vector3(90, 0, 0), Vector3.ONE, torso)
	part(torus(0.13, 0.16, 24), brass, Vector3(0, 0.03, 0), Vector3.ZERO, Vector3(1, 1, 0.8), torso)
	# The planet and its ring.
	head.position = Vector3(0, 0.875, 0.01)
	_globe = pivot(Vector3.ZERO, head)
	part(sphere(0.158, 20), mat_tint, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _globe)
	_band = pivot(Vector3.ZERO, head)
	part(torus(0.205, 0.31, 36), brass, Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.12, 1), _band)
	part(sphere(0.024, 8), _glow_mat, Vector3(0.262, 0, 0), Vector3.ZERO, Vector3.ONE, _band)
	# The bladed ring.
	_halo = pivot(RING_REST, torso)
	part(torus(0.36, 0.46, 40), ivory, Vector3.ZERO, Vector3(90, 0, 0), Vector3(1, 0.4, 1), _halo)
	part(torus(0.375, 0.395, 40), _glow_mat, Vector3.ZERO, Vector3(90, 0, 0), Vector3(1, 2.4, 1), _halo)
	for i in 8:
		var a := TAU * i / 8.0
		part(prism(0.07, 0.13, 0.02), mat_hull, Vector3(sin(a), cos(a), 0) * 0.5, Vector3(0, 0, -rad_to_deg(a)), Vector3.ONE, _halo)
	# Clock hands: the chest, then a dial on the outside of each forearm.
	_hand_min = pivot(Vector3(0, 0.46, 0.152), torso)
	part(box(0.012, 0.06, 0.008), brass, Vector3(0, 0.026, 0), Vector3.ZERO, Vector3.ONE, _hand_min)
	_hand_hour = pivot(Vector3(0, 0.46, 0.148), torso)
	part(box(0.014, 0.042, 0.008), brass, Vector3(0, 0.018, 0), Vector3.ZERO, Vector3.ONE, _hand_hour)
	_dial_l = pivot(Vector3(0.074, 0.16, 0), hand_l)
	part(box(0.008, 0.045, 0.009), brass, Vector3(0, 0.018, 0), Vector3.ZERO, Vector3.ONE, _dial_l)
	_dial_r = pivot(Vector3(-0.074, 0.16, 0), hand_r)
	part(box(0.008, 0.045, 0.009), brass, Vector3(0, 0.018, 0), Vector3.ZERO, Vector3.ONE, _dial_r)
	# Coat tails, hung from the back of the belt.
	_tail_l = pivot(Vector3(0.09, 0.02, -0.08), hips)
	_tail_r = pivot(Vector3(-0.09, 0.02, -0.08), hips)
	for t in [_tail_l, _tail_r]:
		part(box(0.17, 0.62, 0.03), mat_hull, Vector3(0, -0.32, -0.04), Vector3(7, 0, 0), Vector3.ONE, t)


## Puts the ring round him: `turn` (radians) carries it from his back (0) by
## his right side to his front (PI), `out` is its distance from his spine,
## `flat` tips its face toward the floor and `size` scales it.
func _place_ring(turn: float, out: float, up: float, flat: float, askew: float, size: float) -> void:
	var s := maxf(size, 0.001)
	var round_him := Basis(Vector3.UP, turn)
	var at := round_him * Vector3(0, 0, -out) + Vector3(0, up, 0)
	var face := round_him * Basis(Vector3.RIGHT, flat) * Basis(Vector3.UP, askew) * Basis(Vector3.BACK, _spin)
	_halo.transform = Transform3D(face.scaled(Vector3.ONE * s), RING_HIDE.lerp(at, ease01(s * 1.6)))


func on_revive() -> void:
	super.on_revive()
	_ring_shown = 1.0
	ring_away = false


# Keep the exact pose interrupted by a kill. The shared update clears
# attacks, casts and gait before asking the model for its first death frame.
var _last_hips: Transform3D
var _last_chest: Transform3D
var _last_head: Transform3D
var _last_left: Transform3D
var _last_right: Transform3D
var _last_leg_l: Transform3D
var _last_leg_r: Transform3D
var _last_tail_l: Transform3D
var _last_tail_r: Transform3D
var _last_band: Basis
var _last_ring: Transform3D
var _previous_pulse := 0.0
const BLEND := 0.13
var _joints: Array[Node3D] = []
var _from: Array[Transform3D] = []
var _blend_left := 0.0


func _remember() -> void:
	if _joints.is_empty():
		_joints.assign([hips, torso, head, arm_l, arm_r, leg_l, leg_r, _halo])
		_from.resize(_joints.size())
	for i in _joints.size():
		_from[i] = _joints[i].transform


func _pose(delta: float) -> void:
	if dying:
		if death_t == 0.0:
			_last_hips = hips.transform
			_last_chest = torso.transform
			_last_head = head.transform
			_last_left = arm_l.transform
			_last_right = arm_r.transform
			_last_leg_l = leg_l.transform
			_last_leg_r = leg_r.transform
			_last_tail_l = _tail_l.transform
			_last_tail_r = _tail_r.transform
			_last_band = _band.basis
			_last_ring = hips.transform * torso.transform * _halo.transform
			_blend_left = 0.0
			_previous_pulse = 0.0
		return
	# A cast that cuts into a swing or another cast starts from that pose.
	if cast_pulse > _previous_pulse and (_previous_pulse > 0.0 or windup_blend > 0.0 or attack_kick > 0.0):
		_remember()
		_blend_left = BLEND
	_previous_pulse = cast_pulse
	pose_humanoid()
	var run := minf(stride_scale, 1.0)
	var still := idle_weight()
	var spin_rate := 0.55 + 1.6 * run
	var clock_rate := 1.0
	var size := 1.0
	var turn := 0.0
	var out := -RING_REST.z
	var up := RING_REST.y + 0.022 * sin(time * 1.3) * still
	var flat := -0.10 - 0.10 * run
	var askew := 0.36 * (1.0 - run) + 0.05 * sin(time * 0.7)
	var glow := 1.7

	# Rest: weight on one leg, a hand half raised, the other loose behind him.
	arm_l.rotation += Vector3(-0.42, 0.0, 0.30) * still
	arm_r.rotation += Vector3(0.14, 0.0, -0.24) * still
	leg_l.rotation += Vector3(-0.045, 0.0, 0.05) * still
	leg_r.rotation += Vector3(0.045, 0.0, -0.05) * still
	torso.rotation.y += 0.12 * still
	head.rotation += Vector3(0.10, -0.2 + 0.12 * sin(time * 0.55), 0.06) * still
	# Now and then he lifts the left forearm to read its dial.
	var read := flourish()
	var study := ease01((flourish_t() - 0.18) / 0.38) * read
	_arm(arm_l, Vector3(-1.56, -0.44, -0.32), read)
	_arm(arm_r, Vector3(0.46, 0.0, -0.55), read)
	head.rotation += Vector3(0.36, 0.44, -0.16) * study
	torso.rotation.y -= 0.37 * read
	askew += 0.48 * study
	up += 0.12 * read
	if time > 0.0:
		var drift := sin(time * 1.25) * still
		flat += 0.15 * drift
		arm_l.rotation.x -= 0.16 * drift * (1.0 - read)
		torso.rotation.z += 0.045 * drift
	# Prowl under the ring, shoulders level and wrists streaming behind.
	arm_l.rotation += Vector3(0.43, 0.0, 0.26) * run
	arm_r.rotation += Vector3(0.43, 0.0, -0.26) * run
	head.rotation.x -= 0.19 * run
	torso.rotation.x += 0.11 * run
	flat -= 0.22 * run

	# Lead with the right palm. Pass the near rim through the target line,
	# then carry the disc all the way around the other shoulder.
	var casting := ease01(cast_t() / 0.16) * cast_env() if cast_pulse > 0.0 else 0.0
	var release := 1.0 - attack_kick
	var wind := ease01(windup_blend) * (1.0 - ease01(attack_kick * 3.0)) * (1.0 - casting)
	var sweep := ease01(attack_kick / 0.46) * (1.0 - casting)
	var cross := ease01((release - 0.09) / 0.52)
	var contact := (1.0 - ease01((release - 0.14) / 0.39)) * sweep
	var drive := (1.0 - run) * contact
	if wind + sweep > 0.0:
		turn = 1.70 * wind - (PI - 1.85 * cross) * sweep
		out += 0.52 * wind + 0.62 * sweep + 1.20 * contact
		up += 0.06 * wind - 0.25 * contact + 0.14 * cross * sweep
		flat = lerpf(flat, -1.49, 0.63 * wind + sweep)
		askew *= 1.0 - maxf(wind, sweep)
		spin_rate += 7.0 * wind + 22.0 * sweep
		torso.rotation += Vector3(0.14, -0.46, 0.12) * wind
		torso.rotation += Vector3(0.32 * contact, (0.19 + 0.73 * cross) * sweep, -0.13 * sweep)
		head.rotation.y -= torso.rotation.y * 0.65 * maxf(wind, sweep)
		_arm(arm_r, Vector3(-0.58, 0.0, -1.43), wind)
		_arm(arm_r, Vector3(-1.82 + 0.62 * cross, 0.24 + 0.64 * cross, -0.10), sweep)
		_arm(arm_l, Vector3(-0.82, 0.0, -0.48), wind)
		_arm(arm_l, Vector3(0.80, 0.0, 0.85), sweep)
		hips.position.z += 0.32 * drive - 0.06 * wind * (1.0 - run)
		leg_l.rotation.x -= 0.42 * drive
		leg_r.rotation.x += 0.39 * drive
		hips.position.y -= 0.073 * drive
		glow += 1.7 * sweep

	if cast_pulse > 0.0:
		var t := cast_t()
		var w := ease01(t / 0.12) * cast_env()
		match cast_key:
			"Q":
				var whip := ease01((t - 0.055) / 0.14)
				var pull := ease01(t / 0.065) * cast_env()
				turn = lerpf(turn, 1.35 + 1.52 * whip, pull)
				out += (0.38 + 0.60 * whip) * pull
				flat = lerpf(flat, -1.36, pull)
				spin_rate += 24.0 * w
				_arm(arm_r, Vector3(-2.82 + 1.0 * whip, 0.28 * whip, -0.95 + 0.88 * whip), pull)
				_arm(arm_l, Vector3(-1.12 + 1.96 * whip, 0.0, 0.72), pull)
				torso.rotation += Vector3(-0.13 + 0.48 * whip, -0.58 + 0.92 * whip, -0.16 * whip) * pull
				var throw_step := whip * w * (1.0 - run)
				leg_l.rotation.x -= 0.41 * throw_step
				leg_r.rotation.x += 0.38 * throw_step
				hips.position += Vector3(0.0, -0.07, 0.22) * throw_step
			"W":
				# Arrives folded up small, then opens like a hand let go.
				var open := ease01((t - 0.18) / 0.55)
				var fold := (1.0 - open) * w
				hips.position.y -= 0.27 * fold
				leg_r.position.y += 0.045 * fold
				hips.rotation.y -= 1.5 * fold
				leg_l.rotation.x -= 0.84 * fold
				leg_r.rotation.x -= 0.69 * fold
				torso.rotation.x += 0.72 * fold
				head.rotation.x += 0.42 * fold
				_arm(arm_l, Vector3(-1.15, -0.81, -0.25), fold)
				_arm(arm_r, Vector3(-1.06, 0.81, 0.25), fold)
				var flare := sin(PI * open) * w
				_arm(arm_l, Vector3(-0.55, 0.0, 1.30), flare)
				_arm(arm_r, Vector3(-0.55, 0.0, -1.30), flare)
				size += 0.23 * flare - 0.45 * fold
				up += 0.19 * flare
				torso.rotation.x -= 0.32 * flare
				spin_rate -= 14.0 * w  # the only time it turns forward
				clock_rate += 30.0 * w
				glow += 2.0 * w
			"E":
				# A low slide, leaning back, arms crossed over the clock.
				var glide := w * (1.0 - ease01((t - 0.24) / 0.6) * 0.24)
				hips.position.y -= 0.36 * glide
				hips.position.z += 0.19 * glide * (1.0 - run)
				leg_l.rotation.x = lerpf(leg_l.rotation.x, -1.13, glide)
				leg_r.rotation.x = lerpf(leg_r.rotation.x, -0.82, glide)
				leg_r.rotation.z -= 0.16 * w
				leg_r.position.y += 0.035 * glide
				torso.rotation.x = lerpf(torso.rotation.x, -0.56, glide)
				torso.rotation.y += (0.76 - 0.52 * t) * glide
				head.rotation.x += 0.34 * w
				_arm(arm_l, Vector3(-1.65, -0.98, -0.14), w)
				_arm(arm_r, Vector3(-1.36, 0.98, 0.14), w)
				flat -= 0.45 * w
				up += 0.12 * w
				spin_rate += 18.0 * w
			"R":
				# One hand out, turning the dial back; the ring opens wide.
				var grip := ease01(t / 0.14) * cast_env()
				var dial := PI * 0.90 * ease01((t - 0.10) / 0.64)
				# Roll about the reaching arm, not the hanging shoulder.
				var key := Basis(Vector3.BACK, dial) * Basis(Vector3.RIGHT, -1.94)
				arm_r.basis = arm_r.basis.slerp(key, grip)
				_arm(arm_l, Vector3(0.24, 0.0, 1.42), grip)
				torso.rotation += Vector3(-0.10, -0.24 + 0.36 * t, 0.0) * grip
				leg_l.rotation.x += 0.26 * grip
				leg_r.rotation.x -= 0.30 * grip
				head.rotation.x += 0.16 * grip
				size = 1.0 + (0.40 + 0.27 * ease01(t / 0.68)) * grip
				up += 0.24 * grip
				flat += 0.26 * grip
				out += 0.06 * grip
				askew *= 1.0 - grip
				spin_rate += 14.0 * grip
				clock_rate += 34.0 * grip
				glow += 2.6 * grip

	# Return Path took the ring: gone from his back until it is home.
	var want := 0.0 if ring_away else 1.0
	_ring_shown = move_toward(_ring_shown, want, delta * (9.0 if want < 1.0 else 5.0))
	size *= ease01(_ring_shown)
	if not ring_away and _ring_shown < 1.0:
		var catch := sin(PI * _ring_shown) * (1.0 - casting) * (1.0 - maxf(wind, sweep))
		_arm(arm_r, Vector3(-1.90, -0.45, -0.54), catch)
		torso.rotation += Vector3(-0.20, -0.36, 0.0) * catch
		turn += 1.1 * catch
		out += 0.32 * catch
		up += 0.18 * catch
		glow += 1.35 * catch

	_spin = fposmod(_spin + spin_rate * delta, TAU)
	_clock += clock_rate * delta
	_place_ring(turn, out, up, flat, askew, size)
	# Aim in model space so shoulder twist and the walking gait cannot
	# divert the blade. Strike targets stand 2.8 m away including radii.
	if sweep + wind > 0.0:
		var orbit := Basis(Vector3.UP, turn)
		var aim := orbit * Vector3(0.0, up, -out)
		var plane := orbit * Basis(Vector3.RIGHT, flat) * Basis(Vector3.BACK, _spin)
		var local := torso.transform.affine_inverse() * Transform3D(hips.basis.inverse(), Vector3.ZERO)
		var aimed := Transform3D(local.basis * plane * maxf(size, 0.001), local * aim)
		_halo.transform = _halo.transform.interpolate_with(aimed, maxf(wind, sweep))
	if _blend_left > 0.0:
		_blend_left = maxf(0.0, _blend_left - delta)
		var share := ease01(1.0 - _blend_left / BLEND)
		for i in _joints.size():
			_joints[i].transform = _from[i].interpolate_with(_joints[i].transform, share)
	# Everything on him turns the wrong way: counter-clockwise from the front.
	_hand_min.rotation.z = _clock * 1.6 + 0.7
	_hand_hour.rotation.z = _clock * 0.32 + 1.9
	# The dial he reads runs back a little faster under his eyes.
	_dial_l.rotation.x = _clock * 2.2 + 0.5 + 2.4 * read
	_dial_r.rotation.x = -_clock * 2.2 - 0.5
	_globe.basis = Basis.from_euler(PLANET_TILT) * Basis(Vector3.UP, -_clock * 0.55)
	_band.basis = Basis.from_euler(BAND_TILT + Vector3(0.05 * sin(time * 0.9), 0.0, 0.04 * sin(time * 0.62))) * Basis(Vector3.UP, _clock * 0.9)

	# Coat tails: trail behind the walk, swing out of a turn, stay off the legs.
	var trail := 0.10 + 0.50 * move_blend + 0.26 * sweep + 0.05 * sin(time * 1.1) * still
	_tail_swing = lerpf(_tail_swing, trail, 1.0 - exp(-delta * 7.0)) if delta > 0.0 else trail
	# Cloth gives: each tail follows the leg behind it a moment late, without
	# the snap of a leg that turns round.
	var follow := 1.0 - exp(-delta * 8.5) if delta > 0.0 else 1.0
	_push_l = lerpf(_push_l, _ease_off(leg_l.rotation.x) * 0.66, follow)
	_push_r = lerpf(_push_r, _ease_off(leg_r.rotation.x) * 0.66, follow)
	_sink = lerpf(_sink, maxf(0.0, hip_height - hips.position.y - 0.08), follow)
	var sink := _sink
	_tail_l.rotation = Vector3(_tail_swing + _push_l + sink * 1.7, 0.0, 0.05 + 0.10 * run + 0.35 * sink)
	_tail_r.rotation = Vector3(_tail_swing + _push_r + sink * 1.7, 0.0, -0.05 - 0.10 * run - 0.35 * sink)

	var ripple := 0.13 * sin(gait_phase - 0.9) * run
	_tail_l.rotation.z += ripple + 0.24 * sweep
	_tail_r.rotation.z += ripple - 0.24 * sweep
	_glow_mat.emission_energy_multiplier = glow
	if stunned:
		head.rotation.z += sin(time * 5.0) * 0.12


## How far a leg turned `x` back pushes the cloth: never negative, no corner at 0.
static func _ease_off(x: float) -> float:
	return 0.5 * (x + sqrt(x * x + 0.02))


func _death_extra(d: float) -> void:
	# The clockwork seizes; straighten once, tip as a unit and rebound.
	var lock := ease01(d / 0.23)
	var fall := ease01((d - 0.23) / 0.46)
	var rebound := sin(PI * clampf((d - 0.69) / 0.13, 0.0, 1.0))
	rotation.x = 0.09 * lock * (1.0 - fall) - PI * 0.5 * fall + 0.045 * rebound
	position.y = 0.17 * fall
	hips.transform = _last_hips.interpolate_with(Transform3D(Basis.IDENTITY, Vector3.UP * hip_height), lock)
	torso.transform = _last_chest
	torso.rotation *= 1.0 - lock
	head.transform = _last_head
	head.rotation = head.rotation.lerp(Vector3(0.10, 0.0, 0.34 * death_side), lock)
	_band.basis = _last_band.slerp(Basis.from_euler(Vector3(PI * 0.5, 0.0, 0.0)), fall)
	arm_l.transform = _last_left
	arm_r.transform = _last_right
	_arm(arm_l, Vector3(-0.30, 0.0, 0.62), lock)
	_arm(arm_r, Vector3(-0.10, 0.0, -0.95), lock)
	leg_l.transform = _last_leg_l
	leg_r.transform = _last_leg_r
	leg_l.position.y *= 1.0 - lock
	leg_r.position.y *= 1.0 - lock
	leg_l.rotation = leg_l.rotation.lerp(Vector3(0.0, 0.0, 0.10), lock)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(-0.12, 0.0, -0.08), lock)
	_tail_l.transform = _last_tail_l
	_tail_r.transform = _last_tail_r
	_tail_l.rotation = _tail_l.rotation.lerp(Vector3(-0.06, 0.0, 0.20), fall)
	_tail_r.rotation = _tail_r.rotation.lerp(Vector3(-0.06, 0.0, -0.20), fall)

	# Detach in model space after the parent transforms are final. The
	# vertical projection of the radius keeps the tipping rim on the floor.
	var drop := clampf(d / 0.23, 0.0, 1.0)
	var roll := ease01((d - 0.13) / 0.52)
	var tip := PI * 0.5 * ease01((d - 0.46) / 0.27)
	var hop := 0.075 * sin(PI * clampf((d - 0.23) / 0.12, 0.0, 1.0))
	hop += 0.035 * sin(PI * clampf((d - 0.73) / 0.10, 0.0, 1.0))
	var travel := 1.21 * roll * death_side
	var at := Vector3(travel, 0.035 + 0.54 * cos(tip) + hop, -0.42 - 0.48 * roll)
	at.y = lerpf(_last_ring.origin.y, at.y, drop * drop)
	var lie := Basis(Vector3.RIGHT, -tip) * Basis(Vector3.BACK, _spin - travel / 0.55)
	var loose := _last_ring.interpolate_with(Transform3D(lie, at), ease01(drop))
	loose.origin.y = at.y
	_halo.transform = (transform * hips.transform * torso.transform).affine_inverse() * loose
