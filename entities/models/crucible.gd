extends ChampionModel
## Crucible, Warden: a heavy foundry worker in half-melted furnace plate with
## a glowing grill in the chest, crucible-ladle gauntlets still hot, and a
## slow ring of violet glass shards orbiting her waist. The ring spins faster
## and the grill flares on a cast; the ladles glow on a wind-up. Each spell
## has its own hand-made pose:
##   Q Ladle Sweep: both ladles locked together and swung flat from her left
##                  to her right like a shovel, the shoulders turning through
##                  it, the ring tipping with the swing.
##   W Forge Ward: leans hard to the left and hoists the left ladle up high
##                 to that side, tipping it to pour the ward down, the right
##                 arm low and back; the ring lifts to her chest.
##   E Quench: an underhand hurl, the right ladle flung from behind the hip up
##             past the shoulder as she steps into it, the bowl tipping to
##             throw its contents.
##   R Crucible: drops into a wide crouch and slams both ladles down in front
##               of her; the glass ring falls to the floor and spreads wide
##               around her as the grill blazes.
## Death: the glass ring stops, drops and lands tilted on the floor.

## Leg width passed to humanoid(), for the sole check in _foot_fit.
const LEG_W := 0.21

var _ring: Node3D
var _grill_mat: StandardMaterial3D
var _ladle_mat: StandardMaterial3D
## The ring's glass, kept for the sculpted mesh (art/voyager_meshes).
var _ring_mat: StandardMaterial3D
var _shard_mat: StandardMaterial3D
## Joints for what hangs: the leather apron in front, the heat-cloth skirt
## behind and the tongs on her right hip. Only the sculpted mesh uses them.
var _apron: Node3D
var _tail: Node3D
var _tongs: Node3D
var _spin := 0.0


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "side"
	death_side = -1.0
	humanoid({"hip": 0.95, "hip_w": 0.17, "leg_w": 0.21, "torso_w": 0.66, "torso_h": 0.62, "torso_d": 0.38, "head_r": 0.0, "arm_w": 0.17, "arm_len": 0.6})
	stride = 0.4
	# Motion: a foundry hand, slow and steady, hips rolling under the weight
	# of the plate; idle, she shifts onto one hip. The ladle swing coils
	# through the shoulders and holds; every spell braces her wide.
	motion_style({
		"breath_rate": 1.4, "breath": 1.4, "sway_rate": 0.7, "sway": 1.6,
		"fidget": "shift", "fidget_every": 9.5, "fidget_len": 2.2, "bounce": 0.5,
		"hip_roll": 0.9, "swagger": 0.8, "crouch": 0.1, "tilt": 0.3, "atk_lean": 0.6,
		"atk_twist": 0.8, "atk_follow": 2.4, "cast_snap": 2.1,
		"cast_accent": "brace", "cast_amp": 1.1,
	})
	# Small helmet with a slit.
	part(box(0.26, 0.3, 0.26), mat_hull, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, head)
	part(box(0.18, 0.03, 0.03), mat_core, Vector3(0, 0.02, 0.14), Vector3.ZERO, Vector3.ONE, head)
	# Pauldrons and the chest furnace grill.
	for side in [-1.0, 1.0]:
		part(sphere(0.2, 10), mat_hull, Vector3(0.42 * side, 0.74, 0), Vector3.ZERO, Vector3(1, 0.7, 1), torso)
	part(box(0.68, 0.05, 0.4), mat_team, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3.ONE, torso)
	_grill_mat = DarkRelay.glow_mat(tint, 1.8)
	for i in 3:
		part(box(0.32, 0.035, 0.03), _grill_mat, Vector3(0, 0.48 + i * 0.07, 0.2), Vector3.ZERO, Vector3.ONE, torso)
	# Ladle gauntlets: a bowl at each hand, glowing inside.
	_ladle_mat = DarkRelay.glow_mat(tint.lerp(DarkRelay.SIGNAL, 0.3), 1.5)
	for hand in [hand_l, hand_r]:
		part(cyl(0.17, 0.09, 0.14, 10), mat_hull, Vector3(0, -0.06, 0), Vector3.ZERO, Vector3.ONE, hand)
		part(cyl(0.14, 0.14, 0.01, 10), _ladle_mat, Vector3(0, 0.01, 0), Vector3.ZERO, Vector3.ONE, hand)
	# The orbiting glass ring with shards.
	_ring = pivot(Vector3(0, 1.0, 0), self)
	_ring_mat = glass_mat(DarkRelay.NEBULA.lightened(0.25), 0.55, 1.6)
	part(torus(0.82, 0.86, 32), _ring_mat, Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.5, 1), _ring)
	_shard_mat = glass_mat(DarkRelay.NEBULA.lightened(0.35), 0.85, 2.0)
	for i in 5:
		var a := i * TAU / 5.0
		part(prism(0.1, 0.18, 0.1), _shard_mat, Vector3(cos(a) * 0.84, 0, sin(a) * 0.84), Vector3(0, -rad_to_deg(a), 0), Vector3.ONE, _ring)
	_apron = pivot(Vector3(0, 0.15, 0.21), hips)
	_tail = pivot(Vector3(0, 0.15, -0.2), hips)
	_tongs = pivot(Vector3(-0.27, 0.1, -0.14), hips)


func _pose(delta: float) -> void:
	pose_humanoid()
	arm_l.rotation = Vector3(-0.35 - step * 0.2, 0, 0.32)
	arm_r.rotation = Vector3(-0.35 + step * 0.2 - attack_kick * 0.6, 0, -0.32)
	hand_l.rotation = Vector3.ZERO
	hand_r.rotation = Vector3.ZERO
	_spin += delta * (0.6 + cast_pulse * 4.0)
	_ring.rotation = Vector3(0, _spin, 0)
	_ring.position = Vector3(0, 1.0 + sin(time * 1.3) * 0.05, 0)
	_ring.scale = Vector3.ONE
	_grill_mat.emission_energy_multiplier = 1.8 + cast_pulse * 3.0
	_ladle_mat.emission_energy_multiplier = 1.5 + windup_blend * 2.0 + attack_kick * 1.5 + cast_pulse * 1.5
	var t := cast_t()
	var w := cast_env()
	match cast_key if cast_pulse > 0.0 else "":
		"Q":
			# Ladle Sweep: both ladles together, swung flat left to right.
			var cock := ease01(t / 0.05)
			var sweep := ease01((t - 0.04) / 0.13)
			var yaw := lerpf(0.75, -0.8, sweep) * cock
			torso.rotation.y += yaw * w
			_arm(arm_l, Vector3(-1.25, 0.0, -0.5), cock * w)
			_arm(arm_r, Vector3(-1.25, 0.0, 0.25), cock * w)
			hand_l.rotation.z = -0.5 * cock * w
			hand_r.rotation.z = 0.5 * cock * w
			hips.position.y -= 0.08 * cock * w
			leg_l.rotation.x -= 0.3 * w
			leg_r.rotation.x += 0.25 * w
			_ring.rotation.z = -0.35 * sweep * w
			_ring.rotation.x = 0.15 * sweep * w
		"W":
			# Forge Ward: leans hard to the left and hoists the ladle up high out
			# to that side, tipping it to pour the ward down over the ally; the
			# right arm hangs low and back to balance.
			var hoist := ease01(t / 0.09)
			var pour := ease01((t - 0.08) / 0.12)
			torso.rotation.z += 0.32 * hoist * w
			hips.position.x += 0.06 * hoist * w
			_arm(arm_l, Vector3(-2.4, 0.0, 0.85), hoist * w)
			hand_l.rotation.z = -1.1 * pour * w
			_arm(arm_r, Vector3(0.5, 0.0, -0.45), hoist * w)
			head.rotation.z += 0.2 * hoist * w
			head.rotation.x -= 0.3 * hoist * w
			leg_r.rotation.z = -0.18 * hoist * w
			_ring.position.y = lerpf(_ring.position.y, 1.35, hoist * w)
			_ring.scale = Vector3.ONE * (1.0 - 0.15 * hoist * w)
			_ring.rotation.x = -0.25 * hoist * w
		"E":
			# Quench: an underhand hurl from behind the hip, stepping in.
			var back := ease01(t / 0.05)
			var fling := ease01((t - 0.04) / 0.12)
			arm_r.rotation = arm_r.rotation.lerp(Vector3(lerpf(0.75, -2.0, fling), 0.0, -0.18), back * w)
			hand_r.rotation.x = -1.2 * fling * w
			_arm(arm_l, Vector3(0.35, 0.0, 0.5), back * w)
			torso.rotation.y += lerpf(-0.35, 0.3, fling) * back * w
			torso.rotation.x += lerpf(0.2, -0.12, fling) * back * w
			leg_l.rotation.x -= 0.45 * fling * w
			leg_r.rotation.x += 0.3 * fling * w
		"R":
			# Crucible: wide crouch, both ladles slammed down; the ring hits the floor.
			var lift := ease01(t / 0.06)
			var slam := ease01((t - 0.06) / 0.08)
			var arms := lerpf(-2.7, -0.95, slam) * lift
			_arm(arm_l, Vector3(arms, 0.0, 0.3), w)
			_arm(arm_r, Vector3(arms, 0.0, -0.3), w)
			hips.position.y -= 0.32 * slam * w
			leg_l.rotation = Vector3(-0.35 * slam * w + leg_l.rotation.x * (1.0 - w), 0, 0.3 * slam * w)
			leg_r.rotation = Vector3(0.1 * slam * w + leg_r.rotation.x * (1.0 - w), 0, -0.3 * slam * w)
			torso.rotation.x += (-0.2 * lift * (1.0 - slam) + 0.45 * slam) * w
			head.rotation.x -= 0.3 * slam * w
			var drop := ease01((t - 0.08) / 0.1)
			_ring.position.y = lerpf(_ring.position.y, 0.16, drop * w)
			_ring.scale = Vector3(1.0 + 0.9 * drop * w, 1.0, 1.0 + 0.9 * drop * w)
			_grill_mat.emission_energy_multiplier += 3.0 * slam * w
	# Shifting onto one hip, the shard ring tips the same way and drops a touch.
	var f := flourish()
	if f > 0.0:
		_ring.rotation.z -= 0.14 * f
		_ring.position.y -= 0.04 * f
	if cast_pulse > 0.0:
		_feet_on_floor()


## Keeps the soles on the floor when a cast pose sinks the hips: a leg that
## would push its foot through the floor swings out until it fits.
func _feet_on_floor() -> void:
	_foot_fit(leg_l)
	_foot_fit(leg_r)


func _foot_fit(leg: Node3D) -> void:
	# The sole's four corners (from ChampionModel.humanoid: toe 1.25, heel
	# 0.55 and half width 0.525 leg widths) must stay above the floor; if
	# one would dip below, the leg swings further the way it already leans
	# (a straight pair splits: left forward, right back) until the whole
	# sole clears, so the legs' average pitch, which tilts robes, stays even.
	var side := signf(leg.rotation.x)
	if side == 0.0:
		side = 1.0 if leg == leg_l else -1.0
	for i in 40:
		if _sole_low(leg) >= 0.0:
			return
		leg.rotation.x += 0.03 * side


## The lowest point of a leg's sole, in the model's frame.
func _sole_low(leg: Node3D) -> float:
	var b := hips.basis * Basis.from_euler(leg.rotation)
	var base := hips.position.y + (hips.basis * leg.position).y
	var low := INF
	for c in 4:
		var x := LEG_W * 0.525 * (1.0 if c % 2 == 0 else -1.0)
		var z := LEG_W * (1.25 if c < 2 else -0.55)
		low = minf(low, base + (b * Vector3(x, -hip_height, z)).y)
	return low


func _death_extra(d: float) -> void:
	# The ring stops, drops and lands tilted on the floor beside the body
	# (placed in the champion's frame, so the fall's own tip doesn't sink it).
	# The body as it falls (its tip and sink, without where it stands).
	var body := Transform3D(basis, Vector3(0.0, position.y, 0.0))
	var fall := ease01(d / 0.5)
	var start := body * Transform3D(Basis(Vector3.UP, _spin), Vector3(0, 1.0, 0))
	var rest := Transform3D(Basis.from_euler(Vector3(0.12, _spin, 0.08)), Vector3(0, 0.14, 0))
	_ring.transform = body.affine_inverse() * start.interpolate_with(rest, fall)
