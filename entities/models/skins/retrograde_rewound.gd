extends "res://entities/models/retrograde.gd"
## Rewound (Flagship), a skin for Retrograde: pivots of its own, the same in
## every form. The mesh hangs on them
## (tools/voyager_meshes/skins/retrograde_rewound.py). Both rings are the
## default's: `_halo` behind his back, `_band` round the planet.

## Where each loose piece of armor drifts to from its home, and how it turns
## there: left shoulder, right shoulder, left breastplate, right breastplate,
## left thigh, right thigh.
const DRIFT := [
	[Vector3(0.09, 0.07, 0.01), Vector3(0.1, 0.2, -0.35)],
	[Vector3(-0.09, 0.06, 0.02), Vector3(0.2, -0.2, 0.3)],
	[Vector3(0.08, 0.02, 0.07), Vector3(-0.12, 0.3, -0.1)],
	[Vector3(-0.08, 0.01, 0.08), Vector3(0.1, -0.3, 0.12)],
	[Vector3(0.09, -0.01, 0.03), Vector3(0.0, 0.2, 0.18)],
	[Vector3(-0.09, 0.0, 0.03), Vector3(0.1, -0.2, -0.18)],
]
## How far out they hang in each form (0 home, 1 drifted). In form 1 those
## that are left hang loose; the others are gone.
const LOOSE := [0.0, 0.16, 0.85, 0.0]

## The six pieces, in DRIFT's order. `_bit_home` is where each belongs.
var _bits: Array[Node3D] = []
var _bit_home: Array[Vector3] = []
## The lower half of each coat tail. rotation.x swings it back (positive).
var _tail_l2: Node3D
var _tail_r2: Node3D


func _build() -> void:
	super()
	for at: Array in [[arm_l, Vector3(0.05, 0.02, 0)], [arm_r, Vector3(-0.05, 0.02, 0)],
			[torso, Vector3(0.10, 0.43, 0.11)], [torso, Vector3(-0.10, 0.43, 0.11)],
			[leg_l, Vector3(0.05, -0.19, 0.03)], [leg_r, Vector3(-0.05, -0.19, 0.03)]]:
		_bits.append(pivot(at[1], at[0]))
		_bit_home.append(at[1])
	_tail_l2 = pivot(Vector3(0.03, -0.30, -0.10), _tail_l)
	_tail_r2 = pivot(Vector3(-0.03, -0.30, -0.10), _tail_r)
	acts_recall = true


const QUARTERS := ["shards/s1", "shards/s2", "shards/s3", "shards/s4"]


var _restart_clock := false


func _pose(delta: float) -> void:
	if time > 0.0 and not dying:
		hips.scale = Vector3.ONE
		if _restart_clock and delta > 0.0:
			_clock = 0.0
			_spin = 0.0
			_restart_clock = false
	super(delta)
	if time <= 0.0 or dying:
		return
	var run := minf(stride_scale, 1.0)
	var still := idle_weight()
	var calm := 0.0 if stunned else 1.0 - maxf(cast_env(), maxf(ease01(windup_blend), ease01(attack_kick / 0.46)))
	var breath := sin(time * 2.24)
	var twitch := sin(23.0 * time) * pow(maxf(0.0, sin(3.4 * time)), 4.0)
	# The shoulder slips and retraces the same arc, down to the wrist.
	var slip := flourish() * (1.0 - absf(2.0 * flourish_t() - 1.0))
	var beat := gait_wave()
	var lag := gait_wave(-0.65)
	var loose := 0.0
	var left := Vector3.ZERO
	var right := Vector3.ZERO
	var chest := Vector3.ZERO
	var gaze := Vector3.ZERO
	match form:
		1:
			loose = 0.22 + 0.13 * twitch + 0.31 * slip
			var hitch := maxf(0.0, beat)
			hips.position.y -= (0.038 + 0.036 * hitch) * calm
			# Only shorten the lift of the returning boot, never its planted stride.
			leg_r.position.y *= 1.0 - 0.74 * calm
			chest = Vector3(0.44 + 0.17 * hitch + 0.16 * slip, -0.18 + 0.12 * lag, 0.24 + 0.09 * beat + 0.20 * slip)
			gaze = Vector3(0.08 - 0.2 * run, 0.23 * breath, -0.11 + 0.06 * twitch)
			left = Vector3(-1.12 - 0.26 * lag, -0.45, -0.2)
			right = Vector3(-0.41 + 0.14 * beat, 0, -0.12 - 0.09 * twitch)
			# Counter the spin on the snapped arc so its weight hangs to the right.
			var snag := 0.16 * sin(time * 2.3) + 0.11 * twitch - 0.43 * slip
			var broken := Basis.from_euler(Vector3(-0.24, 0.13, snag))
			var radius := _halo.basis.get_scale().x
			_halo.basis = _halo.basis.orthonormalized().slerp(broken, calm) * radius
			_halo.position += Vector3(-0.10, -0.12 + 0.045 * twitch, -0.08) * calm * _ring_shown
		2:
			loose = clampf(0.52 + 0.47 * breath + 0.3 * slip, 0.0, 1.0)
			# Reverse just the upper beat twice per stride.
			var echo := sin(gait_phase + 0.85 * sin(3.0 * gait_phase)) * run
			chest = Vector3(0.14 + 0.12 * run, 0.25 * echo, 0.14 * echo + 0.27 * slip)
			gaze = Vector3(0.41 * still, 0.53 * sin(time * 1.37) * still, -0.15 * echo)
			left = Vector3(-1.24 + 0.18 * breath + 0.57 * echo, -0.18, 0.18)
			right = Vector3(-1.14 - 0.19 * breath - 0.62 * echo + 0.69 * slip, 0.2, -0.24)
		_:
			chest = Vector3(-0.06 + 0.21 * run, -0.32 * beat, 0.17 * lag + 0.28 * slip)
			gaze = Vector3(-0.12, 0.32 * beat + 0.24 * breath, -0.12 * lag)
			left = Vector3(-0.43 - 0.83 * lag, 0.18, 0.53 + 0.26 * breath)
			right = Vector3(-0.56 + 0.84 * lag + 0.58 * slip, -0.21, -0.62 + 0.21 * breath)
			leg_l.position.y *= 1.0 + 0.49 * calm
			leg_r.position.y *= 1.0 + 0.49 * calm
	hang_loose(loose)
	torso.rotation = torso.rotation.lerp(chest, calm)
	head.rotation = head.rotation.lerp(gaze, calm)
	_arm(arm_l, left, calm)
	_arm(arm_r, right, calm)
	_tail_l2.rotation = Vector3(0.14 * run + 0.18 * lag + 0.26 * cast_env(), 0, 0.08 + 0.09 * breath)
	_tail_r2.rotation = Vector3(0.14 * run - 0.18 * lag + 0.28 * attack_kick, 0, -0.08 + 0.09 * breath)


func _recall_pose(w: float) -> void:
	if time <= 0.0 or not props.has("shards"):
		return
	var dial: Node3D = props["shards"]
	var t := recall_t
	var rise := 1.0 - smoothstep(0.61, 1.49, recall_left)
	var close := 1.0 - smoothstep(0.08, 0.63, recall_left)
	var appear := smoothstep(0.0, 0.32, t) * w
	dial.visible = appear > 0.001 and close < 0.999
	dial.position = Vector3(0, 0.88 * rise * w, 0)
	dial.rotation.x = 1.24 * rise * w
	dial.scale = Vector3(1.0 - 0.81 * close, 1.0, 1.0 - 0.99 * close) * appear if dial.visible else Vector3.ONE
	for i in 4:
		var quarter: Node3D = props[QUARTERS[i]]
		var gap := (1.0 - smoothstep(0.09 * i, 0.70 + 0.09 * i, t)) * w
		var sx := 1.0 if i < 2 else -1.0
		var sz := 1.0 if i == 0 or i == 3 else -1.0
		quarter.position = Vector3(sx, 0.08, sz) * (0.34 * gap)
		quarter.rotation.y = sx * sz * 0.36 * gap
	var minute: Node3D = props["shards/minute"]
	var hour: Node3D = props["shards/hour"]
	minute.rotation.y = (t * 3.7 + rise * TAU) * w
	hour.rotation.y = (t * 0.68 + 1.73) * w
	hips.visible = rise * w < 0.986
	if fx != null:
		fx.visible = hips.visible
	hips.scale = Vector3.ONE
	if w <= 0.0:
		return
	# Travel backwards round a circle tangent to the starting mark.
	var progress := clampf((t - 0.74) / maxf(t + recall_left - 2.3, 1.0), 0.0, 1.0)
	var angle := TAU * progress * (0.73 + 0.27 * progress)
	var stepping := smoothstep(0.0, 0.09, progress) * (1.0 - smoothstep(0.91, 1.0, progress))
	var stride_back := sin(4.0 * angle) * stepping
	var high := cos(4.0 * angle) * stepping
	var age := 1.0 - progress
	var size := 1.0 - 0.84 * rise * w
	var center := Vector3(0.32 * (cos(angle) - 1.0), hip_height + 0.055 - 0.036 * age + 0.03 * absf(high), -0.32 * sin(angle))
	hips.position = hips.position.lerp(center, w)
	hips.basis = hips.basis.orthonormalized().slerp(Basis(Vector3.UP, angle), w) * size
	torso.rotation = torso.rotation.lerp(Vector3(0.46 * age - 0.06, -0.21 * stride_back, 0.14 * high), w)
	head.rotation = head.rotation.lerp(Vector3(0.24 * age - 0.21, -0.47 * stepping, 0.14 * high), w)
	leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.16 * stride_back, w)
	leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.16 * stride_back, w)
	leg_l.position.y += w * maxf(0.0, high) * (0.07 + 0.12 * progress)
	leg_r.position.y += w * maxf(0.0, -high) * (0.07 + 0.12 * progress)
	_arm(arm_l, Vector3(-0.38 - 0.47 * stride_back, 0.1, 0.29 + 0.81 * progress), w)
	_arm(arm_r, Vector3(-0.25 + 0.47 * stride_back, -0.1, -0.23 - 0.86 * progress), w)
	_tail_l2.rotation.x += 0.26 * stride_back * w
	_tail_r2.rotation.x -= 0.26 * stride_back * w


func _death_extra(d: float) -> void:
	# Scrub the same fall back to its midpoint, hesitate, then lower gently.
	var hit := smoothstep(0.0, 0.37, d)
	var rewind := smoothstep(0.37, 0.59, d)
	var rest := smoothstep(0.70, 0.99, d)
	var play := 0.74 * hit - 0.31 * rewind + 0.57 * rest
	super(play)
	_dial_l.rotation.x = _clock * 2.2 + 0.5
	var doubt := rewind * (1.0 - rest)
	head.rotation.x -= 0.45 * doubt
	head.rotation.y += 0.55 * sin(3.0 * PI * clampf((d - 0.56) / 0.24, 0.0, 1.0)) * doubt
	arm_l.rotation.x -= 0.71 * doubt
	arm_r.rotation.z += 0.45 * doubt
	_tail_l2.rotation = Vector3(-0.09, 0, 0.18) * hit
	_tail_r2.rotation = Vector3(-0.09, 0, -0.18) * hit
	hang_loose(LOOSE[clampi(form, 1, 3)] * (1.0 - smoothstep(0.0, 0.49, play)))


func on_revive() -> void:
	_restart_clock = true
	_ring_shown = 1.0
	ring_away = false
	_blend_left = 0.0
	super()
	_recall_pose(0.0)


## Puts every piece `out` of the way from home (0) to its drifted place (1).
func hang_loose(out: float) -> void:
	for i in 6:
		var bob := 0.012 * sin(time * 1.1 + i * 1.7) * out
		_bits[i].position = _bit_home[i] + DRIFT[i][0] * out + Vector3(0, bob, 0)
		_bits[i].rotation = DRIFT[i][1] * out
