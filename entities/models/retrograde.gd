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
		"bounce": 0.12, "hip_roll": 0.18, "swagger": 1.25, "nod": -0.3, "crouch": 0.24,
		"atk_lean": 0.42, "atk_twist": 0.95, "atk_follow": 3.4,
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


func _pose(delta: float) -> void:
	pose_humanoid()
	var run := minf(stride_scale, 1.0)
	var still := idle_weight()
	var hush := 1.0 - ease01(death_t / 0.5) if dying else 1.0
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
	_arm(arm_l, Vector3(-1.32, 0.0, -0.34), read)
	head.rotation += Vector3(0.22, 0.30, 0.0) * read
	# Walk: a low, even prowl, hands trailing behind like the coat.
	arm_l.rotation += Vector3(0.24, 0.0, 0.16) * run
	arm_r.rotation += Vector3(0.24, 0.0, -0.16) * run
	head.rotation.x -= 0.12 * run

	# Attack: the ring comes round his right side and saws across the front.
	if not dying and (windup_blend > 0.0 or attack_kick > 0.0):
		var clear := 1.0 - ease01(cast_t() / 0.16) * cast_env()
		var wind := ease01(windup_blend) * (1.0 - attack_kick) * clear
		var hit := ease01(attack_kick / 0.75) * clear
		turn = 1.25 * wind + PI * 1.04 * hit
		out += 0.30 * wind + 0.62 * hit
		up += 0.10 * wind - 0.06 * hit
		flat = lerpf(flat, -1.32, maxf(0.35 * wind, hit))
		askew *= 1.0 - maxf(wind, hit)
		spin_rate += 9.0 * wind + 26.0 * hit
		_arm(arm_r, Vector3(-0.35, 0.0, -1.35), wind)
		_arm(arm_r, Vector3(-1.52, 0.0, -0.10), hit)
		_arm(arm_l, Vector3(0.55, 0.0, 0.55), maxf(wind, hit))
		leg_l.rotation.x -= 0.34 * hit * (1.0 - run)
		leg_r.rotation.x += 0.30 * hit * (1.0 - run)
		hips.position.y -= 0.05 * hit * (1.0 - run)
		glow += 1.4 * hit

	if cast_pulse > 0.0:
		var t := cast_t()
		var w := ease01(t / 0.12) * cast_env()
		match cast_key:
			"Q":
				# Hand to the ring behind his shoulder, then the whip forward.
				var whip := ease01((t - 0.10) / 0.18)
				turn = lerpf(turn, 1.5, w * whip)
				out += 0.3 * w * whip
				spin_rate += 24.0 * w
				_arm(arm_r, Vector3(lerpf(-3.0, -1.28, whip), 0.0, lerpf(-0.42, -0.06, whip)), w)
				_arm(arm_l, Vector3(lerpf(-1.25, 0.65, whip), 0.0, 0.42), w)
				torso.rotation += Vector3(lerpf(-0.16, 0.34, whip), lerpf(-0.55, 0.50, whip), 0.0) * w
				leg_l.rotation.x -= 0.46 * whip * w
				leg_r.rotation.x += 0.40 * whip * w
				hips.position.y -= 0.09 * whip * w
			"W":
				# Arrives folded up small, then opens like a hand let go.
				var open := ease01((t - 0.18) / 0.55)
				var fold := (1.0 - open) * ease01(cast_pulse * 6.0)
				hips.position.y -= 0.40 * fold
				leg_r.position.y += 0.15 * fold
				hips.rotation.y -= 1.5 * fold
				leg_l.rotation.x -= 1.05 * fold
				leg_r.rotation.x -= 0.45 * fold
				torso.rotation.x += 0.72 * fold
				head.rotation.x += 0.42 * fold
				_arm(arm_l, Vector3(-1.18, 0.0, -0.86), fold)
				_arm(arm_r, Vector3(-1.18, 0.0, 0.86), fold)
				var flare := sin(PI * open) * w
				_arm(arm_l, Vector3(-0.55, 0.0, 1.30), flare)
				_arm(arm_r, Vector3(-0.55, 0.0, -1.30), flare)
				size = lerpf(0.55, 1.0, open)
				spin_rate = -14.0 * w  # the only time it turns forward
				clock_rate += 30.0 * w
				glow += 2.0 * w
			"E":
				# A low slide, leaning back, arms crossed over the clock.
				hips.position.y -= 0.34 * w
				leg_l.rotation.x = lerpf(leg_l.rotation.x, -1.0, w)
				leg_r.rotation.x = lerpf(leg_r.rotation.x, -0.62, w)
				leg_r.rotation.z -= 0.16 * w
				leg_r.position.y += 0.15 * w
				torso.rotation.x = lerpf(torso.rotation.x, -0.34, w)
				torso.rotation.y += 0.32 * w
				head.rotation.x += 0.34 * w
				_arm(arm_l, Vector3(-1.28, 0.0, -0.74), w)
				_arm(arm_r, Vector3(-1.28, 0.0, 0.74), w)
				flat -= 0.45 * w
				up += 0.12 * w
				spin_rate += 18.0 * w
			"R":
				# One hand out, turning the dial back; the ring opens wide.
				var grip := ease01(t / 0.14) * cast_env()
				var dial := TAU * 0.8 * ease01((t - 0.10) / 0.7)
				_arm(arm_r, Vector3(-1.62 + 0.30 * cos(dial), 0.0, -0.02 + 0.34 * sin(dial)), grip)
				_arm(arm_l, Vector3(0.42, 0.0, 0.95), grip)
				torso.rotation += Vector3(-0.10, 0.34, 0.0) * grip
				leg_l.rotation.x += 0.26 * grip
				leg_r.rotation.x -= 0.30 * grip
				head.rotation.x += 0.16 * grip
				size = 1.0 + 0.34 * grip
				up += 0.16 * grip
				out += 0.06 * grip
				askew *= 1.0 - grip
				spin_rate += 14.0 * grip
				clock_rate += 34.0 * grip
				glow += 2.6 * grip

	# Return Path took the ring: gone from his back until it is home.
	var want := 0.0 if ring_away and not dying else 1.0
	_ring_shown = move_toward(_ring_shown, want, delta * (9.0 if want < 1.0 else 5.0))
	size *= ease01(_ring_shown)

	_spin = fposmod(_spin + spin_rate * hush * delta, TAU)
	_clock += clock_rate * hush * delta
	_place_ring(turn, out, up, flat, askew, size)
	# Everything on him turns the wrong way: counter-clockwise from the front.
	_hand_min.rotation.z = _clock * 1.6 + 0.7
	_hand_hour.rotation.z = _clock * 0.32 + 1.9
	# The dial he reads runs back a little faster under his eyes.
	_dial_l.rotation.x = _clock * 2.2 + 0.5 + 2.4 * read
	_dial_r.rotation.x = -_clock * 2.2 - 0.5
	_globe.basis = Basis.from_euler(PLANET_TILT) * Basis(Vector3.UP, -_clock * 0.55)
	_band.basis = Basis.from_euler(BAND_TILT + Vector3(0.05 * sin(time * 0.9), 0.0, 0.04 * sin(time * 0.62))) * Basis(Vector3.UP, _clock * 0.9)

	# Coat tails: trail behind the walk, swing out of a turn, stay off the legs.
	var trail := 0.10 + 0.30 * move_blend + 0.05 * sin(time * 1.1) * still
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

	if not dying:
		_glow_mat.emission_energy_multiplier = glow
	if stunned:
		head.rotation.z += sin(time * 5.0) * 0.12


## How far a leg turned `x` back pushes the cloth: never negative, no corner at 0.
static func _ease_off(x: float) -> float:
	return 0.5 * (x + sqrt(x * x + 0.02))


func _death_extra(d: float) -> void:
	# The clocks have stopped. The ring lets go, drops on its edge, rolls off
	# to one side and tips over flat; he goes down like a stopped pendulum.
	var side := death_side
	var drop := ease01(d / 0.20)
	var roll := ease01((d - 0.12) / 0.48)
	var tip := ease01((d - 0.44) / 0.26)
	var hop := sin(PI * clampf((d - 0.20) / 0.12, 0.0, 1.0)) * 0.07 + sin(PI * clampf((d - 0.70) / 0.12, 0.0, 1.0)) * 0.04
	var travel := 1.35 * roll
	var at := Vector3(travel * side, lerpf(lerpf(1.48, 0.58, drop), 0.05, tip) + hop, -0.42 - 0.30 * roll - 0.30 * tip)
	var lie := Basis(Vector3.RIGHT, -PI * 0.5 * tip) * Basis(Vector3.BACK, _spin - travel / 0.52 * side)
	var on_torso := (transform * hips.transform * torso.transform).affine_inverse() * Transform3D(lie, at)
	_halo.transform = _halo.transform.interpolate_with(on_torso, ease01(d / 0.12))
	# Stiff arms, and the planet's ring turns flat so it lies on the floor.
	var fall := ease01((d - 0.25) / 0.45)
	_arm(arm_l, Vector3(-0.30, 0.0, 0.62), fall)
	_arm(arm_r, Vector3(-0.10, 0.0, -0.95), fall)
	torso.rotation.x *= 1.0 - fall
	head.rotation = Vector3(0.10 * fall, 0.0, 0.34 * side * fall)
	_band.basis = _band.basis.orthonormalized().slerp(Basis.from_euler(Vector3(PI * 0.5, 0.0, 0.0)), fall)
	leg_l.rotation = Vector3(0.0, 0.0, 0.10 * fall)
	leg_r.rotation = Vector3(-0.12 * fall, 0.0, -0.08 * fall)
	hips.position.y = hip_height
	rotation.x = -PI * 0.5 * fall
	position.y = 0.17 * fall
	for t in [_tail_l, _tail_r]:
		t.rotation = Vector3(lerpf(t.rotation.x, -0.06, fall), 0.0, (0.20 if t == _tail_l else -0.20) * fall)
