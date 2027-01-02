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
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "side"
	death_side = -1.0
	humanoid({"hip": 0.95, "hip_w": 0.17, "leg_w": 0.21, "torso_w": 0.66, "torso_h": 0.62, "torso_d": 0.38, "head_r": 0.0, "arm_w": 0.17, "arm_len": 0.6})
	stride = 0.53
	foot_lift = 0.096
	# Motion: a foundry hand, slow and steady, hips rolling under the weight
	# of the plate; idle, she shifts onto one hip. The ladle swing coils
	# through the shoulders and holds; every spell braces her wide.
	motion_style({
		"breath_rate": 1.4, "breath": 1.4, "sway_rate": 0.7, "sway": 1.6,
		"fidget": "shift", "fidget_every": 9.5, "fidget_len": 2.2, "bounce": 0.5,
		"hip_roll": 0.9, "swagger": 0.8, "crouch": 0.1, "tilt": 0.3, "atk_lean": 0.6,
		"atk_twist": 0.49, "atk_follow": 2.25, "cast_snap": 1.65,
		"cast_accent": "brace", "cast_amp": 0.38,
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


func _pose(_delta: float) -> void:
	pose_humanoid()
	arm_l.rotation = Vector3(-0.35 - step * 0.2, 0, 0.32)
	arm_r.rotation = Vector3(-0.35 + step * 0.2 - attack_kick * 0.6, 0, -0.32)
	hand_l.rotation = Vector3.ZERO
	hand_r.rotation = Vector3.ZERO
	var t := cast_t()
	var w := cast_env()
	# Complete a full extra orbit through each cast. No accumulated angle
	# survives an interrupted cast or depends on the number of frames.
	_spin = 0.6 * time
	if cast_pulse > 0.0:
		_spin += TAU * ease01(t)
	_ring.rotation = Vector3(0, _spin, 0)
	_ring.position = Vector3(0, 1.0 + sin(time * 1.3) * 0.05, 0)
	_ring.scale = Vector3.ONE
	_grill_mat.emission_energy_multiplier = 1.8 + cast_pulse * 3.0
	_ladle_mat.emission_energy_multiplier = 1.5 + windup_blend * 2.0 + attack_kick * 1.5 + cast_pulse * 1.5
	# Bind the mesh in the original neutral pose.
	if time <= 0.0 or dying:
		return
	_carry()
	match cast_key if cast_pulse > 0.0 else "":
		"Q":
			# Lift level, then roll both lips forward together at the 0.25 s hit.
			var lift := ease01(t / 0.31) * w
			var tip := ease01((t - 0.26) / 0.29)
			var drain := ease01((t - 0.55) / 0.28)
			var drive := ease01(t / 0.21) * w
			var lean_in := (-0.12 + 0.44 * tip - 0.08 * drain) * drive
			torso.rotation.x += lean_in
			head.rotation.x -= 0.68 * lean_in
			hips.position.z += (0.075 * tip - 0.035) * drive
			leg_l.rotation.x -= 0.21 * drive
			leg_r.rotation.x += 0.25 * drive
			var reach := -1.73 - 0.19 * tip + 0.26 * drain
			_arm(arm_l, Vector3(reach, 0.0, -0.13), lift)
			_arm(arm_r, Vector3(reach, 0.0, 0.13), lift)
			var wrist := -reach - lean_in + 1.29 * tip + 0.12 * drain
			hand_l.rotation = hand_l.rotation.lerp(Vector3(wrist, 0, 0.13), lift)
			hand_r.rotation = hand_r.rotation.lerp(Vector3(wrist, 0, -0.13), lift)
			_ring.rotation.x += 0.24 * ease01((t - 0.33) / 0.34) * w
		"W":
			# Forge Ward: raise the full bowl outside the shoulder first.
			# Keep the counterweight low and pour over the raised lip.
			var raise := ease01(t / 0.145) * w
			var pour := ease01((t - 0.105) / 0.095)
			var drain := ease01((t - 0.2) / 0.57)
			torso.rotation.z -= (0.075 + 0.115 * drain) * raise
			hips.position.x += 0.068 * raise
			_arm(arm_l, Vector3(-2.63 + 0.32 * drain, 0, 0.86 - 0.12 * drain), raise)
			hand_l.rotation = hand_l.rotation.lerp(Vector3(-0.37 * pour, 0, -1.14 * pour), raise)
			_arm(arm_r, Vector3(0.56, 0.0, -0.63), raise)
			head.rotation.y += 0.46 * raise
			head.rotation.x -= 0.17 * raise
			leg_l.rotation.z += 0.32 * raise
			leg_r.rotation.z -= 0.20 * raise
			_ring.position.y = lerpf(_ring.position.y, 1.42 - 0.16 * drain, raise)
			_ring.scale = Vector3.ONE * (1.0 - 0.13 * raise)
			_ring.rotation.x -= 0.22 * raise
		"E":
			# Quench: drive the right shoulder under the throw, then turn
			# the wrist through the release while the opposite arm trails.
			var draw := ease01(t / 0.078) * w
			var hurl := ease01((t - 0.05) / 0.14)
			var roll := ease01((t - 0.13) / 0.12)
			var finish := ease01((t - 0.19) / 0.48)
			_arm(arm_r, Vector3(0.73 - 2.64 * hurl - 0.42 * finish, 0, -0.57 + 0.22 * hurl), draw)
			hand_r.rotation.x = lerpf(hand_r.rotation.x, 0.6 * hurl - 1.54 * roll, draw)
			_arm(arm_l, Vector3(0.74 * hurl, 0.0, 0.91), draw)
			torso.rotation.y += (-0.42 + 0.92 * hurl) * draw
			torso.rotation.x += (0.38 - 0.57 * hurl + 0.31 * finish) * draw
			head.rotation.y -= 0.32 * draw * hurl
			leg_l.rotation.x -= 0.47 * hurl * w
			leg_r.rotation.x += 0.31 * hurl * w
			_ring.rotation.x += (0.31 - 0.53 * hurl) * draw
		"R":
			# Lift together, strike, then let the weight hang while the
			# wave spreads. The glass settles a beat after the metal.
			var lift := ease01(t / 0.092)
			var slam := ease01((t - 0.085) / 0.109)
			var shock := sin(PI * ease01((t - 0.2) / 0.29))
			var rise := ease01((t - 0.32) / 0.55)
			var force := slam * w
			var arms := -2.68 + 1.96 * slam - 0.23 * shock - 0.27 * rise
			var wide := 0.73 - 0.47 * slam + 0.44 * rise
			_arm(arm_l, Vector3(arms, 0.0, wide), lift * w)
			_arm(arm_r, Vector3(arms, 0.0, -wide), lift * w)
			hand_l.rotation.x = lerpf(hand_l.rotation.x, -0.62 * slam, lift * w)
			hand_r.rotation.x = lerpf(hand_r.rotation.x, -0.62 * slam, lift * w)
			var plant := ease01(t / 0.19) * w
			leg_l.rotation = leg_l.rotation.lerp(Vector3(-0.54, 0, 0.64), plant)
			leg_r.rotation = leg_r.rotation.lerp(Vector3(0.66, 0, -0.64), plant)
			torso.rotation.x += (-0.21 * lift + 0.83 * slam - 0.31 * rise) * w
			head.rotation.x -= 0.35 * force
			var drop := ease01((t - 0.087) / 0.113) * w
			_ring.position.y = lerpf(_ring.position.y, 0.15 + 0.09 * shock, drop)
			var radius := 1.0 + (0.72 + 0.2 * ease01((t - 0.2) / 0.27)) * drop
			_ring.scale = Vector3(radius, 1.0, radius)
			_grill_mat.emission_energy_multiplier += 3.0 * force
	if cast_pulse > 0.0:
		var support := ease01(t / 0.15) * w
		hips.position.y -= minf(_sole_low(leg_l), _sole_low(leg_r)) * support
	_workwear(t, w)


func _carry() -> void:
	# An inspection of the left bowl while shifting onto the other hip.
	var f := flourish()
	var trail := sin(gait_phase - 0.42) * minf(stride_scale, 1.0)
	var breath := sin(time * 1.4) * idle_weight()
	arm_l.rotation.x = -0.35 - trail * 0.29 - 0.056 * breath - 0.74 * f
	arm_r.rotation.x = -0.35 + trail * 0.29 - 0.056 * breath
	arm_l.rotation.z += 0.19 * f
	head.rotation.y += 0.41 * f
	head.rotation.x += 0.32 * f
	_ring.rotation.z -= 0.14 * f + 0.047 * trail
	_ring.position.y -= 0.04 * f
	# Counter-rotate the wrists to carry both ladles mouth-up.
	var grip := ease01(time / 0.3)
	hand_l.rotation.x = -0.73 * arm_l.rotation.x * grip
	hand_r.rotation.x = -0.73 * arm_r.rotation.x * grip
	hand_l.rotation.z = -0.23 * grip
	hand_r.rotation.z = 0.23 * grip
	var load_up := ease01(windup_blend) * (1.0 - ease01(attack_kick))
	var hit := ease01(attack_kick)
	var over := sin(PI * ease01((1.0 - attack_kick) / 0.72)) if attack_kick > 0.28 else 0.0
	_arm(arm_r, Vector3(0.61, 0.0, -0.88), load_up)
	_arm(arm_r, Vector3(-1.44 - 0.39 * over, 0.0, -0.26 + 0.42 * over), hit)
	hand_r.rotation.x += -0.68 * load_up - 0.84 * hit
	arm_l.rotation.z += 0.43 * hit
	arm_l.rotation.x -= 0.42 * load_up
	torso.rotation.y += 0.18 * hit - 0.21 * load_up
	torso.rotation.x += 0.17 * hit
	head.rotation.y += 0.30 * load_up - 0.24 * hit


func _workwear(t: float, w: float) -> void:
	# The wide leather apron rides the leading thigh. Cloth clears the rear
	# boot, while the loose tongs swing through with a longer lag.
	var sc := minf(stride_scale, 1.0)
	var swing := sin(gait_phase - 0.61) * sc
	var drag := sin(TAU * t) * w if cast_pulse > 0.0 else 0.0
	var middle := (leg_l.rotation.x + leg_r.rotation.x) * 0.5
	var spread := (leg_l.rotation.x - leg_r.rotation.x) * 0.5
	# Round the handoff between thighs while keeping the cloth outside both.
	var clearance := 0.22 * sc
	var extent := sqrt(spread * spread + clearance * clearance)
	var front := minf(0.0, middle - extent)
	var back := maxf(0.0, middle + extent)
	_apron.rotation = Vector3(front * 0.89 - 0.07 * swing * swing, -0.08 * swing, 0.09 * drag)
	_tail.rotation = Vector3(back * 0.96 + 0.14 * sc + 0.13 * absf(drag), 0.13 * swing, -0.13 * drag)
	_tongs.rotation = Vector3(-0.41 * swing + 0.37 * drag, 0, -0.13 * sc - 0.23 * attack_kick)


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
	# Lose the grip on the stance before the top-heavy plate rolls over.
	var buckle := ease01(d / 0.36)
	var fall := ease01((d - 0.24) / 0.47)
	var settle := ease01((d - 0.6) / 0.34)
	var land := sin(PI * ease01((d - 0.65) / 0.22)) if d < 0.87 else 0.0
	# The low shoulder braces forward. The other ladle falls across the
	# chest and bounces once before its rim comes to rest on the floor.
	_arm(arm_l, Vector3(-1.3, 0.0, -0.51), buckle)
	_arm(arm_r, Vector3(-0.76 - 0.85 * fall, 0.0, -0.94 + 1.58 * settle - 0.26 * land), buckle)
	hand_r.rotation.x = -0.45 * fall + 0.29 * land
	hand_l.rotation.x = -0.38 * fall
	head.rotation.x = 0.42 * buckle - 0.22 * land
	torso.rotation.x = 0.28 * buckle - 0.19 * settle
	torso.rotation.z *= 1.0 - buckle
	hips.position.y = lerpf(hips.position.y, hip_height - 0.25, buckle)
	_apron.rotation.x = -0.45 * buckle
	_tail.rotation = Vector3(0.41 * fall, 0.0, 0.32 * settle)
	_tongs.rotation = Vector3(-0.55 * fall, 0.0, 1.07 * settle - 0.33 * land)
	# Decelerate from the orbit speed, then let the glass tip and settle.
	var angle := 0.6 * (time - d * DEATH_TIME) + 0.22 * buckle
	angle = lerp_angle(angle, 0.0, settle)
	var body := Transform3D(basis, Vector3(0.0, position.y, 0.0))
	var drop := ease01((d - 0.1) / 0.49)
	var center := Vector3(0.0, 1.0 + sin(time * 1.3) * 0.05, 0.0)
	var orbit := Transform3D(Basis(Vector3.UP, angle), center)
	var rest := Transform3D(Basis.from_euler(Vector3(0.10, angle, 0.06)), Vector3(-0.16, 0.16 + 0.09 * land, 0.0))
	_ring.transform = body.affine_inverse() * (body * orbit).interpolate_with(rest, drop)


## Knock the ladles together, then frame the furnace with a broad raised V.
func _entrance_pose(w: float) -> void:
	if w <= 0.0:
		return
	var t := entrance_t
	leg_l.rotation.z += 0.51 * w
	leg_r.rotation.z -= 0.51 * w
	hips.position.y -= 0.068 * w * w
	var open := ease01((t - 0.26) / 0.32)
	var heat := sin(4.8 * (t - 0.6))
	torso.rotation.x += (0.21 - 0.38 * open + 0.03 * heat) * w
	head.rotation.x += (0.24 - 0.19 * open) * w
	var arc := -0.58 + 1.59 * open
	var pitch := -1.36 - 1.22 * open - 0.05 * heat
	_arm(arm_l, Vector3(pitch, 0, arc), w)
	_arm(arm_r, Vector3(pitch, 0, -arc), w)
	_ring.position.y += (0.29 * ease01((t - 0.32) / 0.37) + 0.04 * heat) * w
	_ring.rotation.z += (0.34 * open + 0.07 * heat) * w
	_apron.rotation.x -= 0.16 * sin(PI * open) * w
