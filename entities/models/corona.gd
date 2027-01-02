extends ChampionModel
## Corona, Mage: a figure in a long coat that flares wide at the hem, holding
## a framed lantern at arm's length with a tiny white-gold sun inside and
## solar arcs licking around it. The lantern thrusts out and flares on an
## attack. Standing still, the lantern sways on its handle and she glances
## down at it. Each spell has its own hand-made pose:
##   Q Sunspot: swings the lantern low and tips it forward, pouring the
##              sunspot onto the ground, the left palm smoothing over it.
##   W Coronal Drop: the left hand stabs up to the sky, then drags down to
##                   point where the drop will land, the head following;
##                   the lantern is pulled back to the hip.
##   E Flux Shield: hugs the lantern to her chest in both hands, shoulders
##                  hunched over it, and its solar arcs swell into a cage
##                  around her.
##   R Supernova: gathers the lantern in low, then bursts: arms flung wide,
##                head thrown back, the coat flaring and the sun swelling to
##                three times its size.
## Death: the lantern slips to her side, its sun shrinking to a spark and
## the arcs falling still.

## Leg width passed to humanoid(), for the sole check in _foot_fit.
const LEG_W := 0.15

var _coat: MeshInstance3D
var _robe: Node3D
var _lantern: Node3D
var _sun: MeshInstance3D
var _sun_mat: StandardMaterial3D
var _arcs: Node3D
var _arc_spin := 0.0
# Loose pieces of the sculpted body, free for animations to swing: the hood's
# long tip, the ring of sun filters (front of the left hip) and the logbook (right hip).
var _hood_tip: Node3D
var _filters: Node3D
var _logbook: Node3D


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "crumple"
	humanoid({"hip": 0.95, "torso_w": 0.4, "torso_h": 0.55, "torso_d": 0.26, "head_r": 0.15, "arm_len": 0.6})
	arm_swing = 0.25
	# Motion: unhurried and upright, the coat rolling at the hips and the
	# head held level over the lantern; idle, she rolls her neck. Attacks
	# push her back off the flare; every spell lifts her tall.
	motion_style({
		"breath_rate": 2.0, "breath": 1.1, "sway_rate": 0.9, "sway": 1.3,
		"fidget": "stretch", "fidget_every": 8.0, "fidget_len": 2.8, "hip_roll": 0.6,
		"swagger": 1.1, "nod": -0.6, "tilt": 0.2, "atk_twist": 0.3,
		"atk_recoil": 0.5, "atk_follow": 4.5, "cast_snap": 2.8,
		"cast_accent": "rise", "cast_amp": 1.1,
	})
	# Long flared coat, gold lining at the hem.
	# (On a hip pivot, so the coat follows the legs and keeps them inside.)
	_robe = pivot(Vector3.ZERO, hips)
	robe = _robe
	_coat = part(cyl(0.22, 0.48, 0.95, 10), mat_hull, Vector3(0, -0.32, -0.02), Vector3.ZERO, Vector3.ONE, _robe)
	part(torus(0.43, 0.48, 20), mat_tint, Vector3(0, -0.79, -0.02), Vector3.ZERO, Vector3(1, 0.4, 1), _robe)
	part(cyl(0.1, 0.24, 0.16, 10), mat_trim, Vector3(0, 0.7, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.42, 0.04, 0.27), mat_team, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Hood shadow and narrow gold visor.
	part(cyl(0.06, 0.19, 0.3, 8), mat_hull, Vector3(0, 0.06, -0.03), Vector3(-8, 0, 0), Vector3.ONE, head)
	part(box(0.18, 0.03, 0.05), mat_core, Vector3(0, 0.0, 0.13), Vector3.ZERO, Vector3.ONE, head)
	# The lantern in the right hand.
	_lantern = pivot(Vector3(0, -0.12, 0), hand_r)
	part(box(0.26, 0.04, 0.26), mat_trim, Vector3(0, 0.15, 0), Vector3.ZERO, Vector3.ONE, _lantern)
	part(box(0.26, 0.04, 0.26), mat_trim, Vector3(0, -0.15, 0), Vector3.ZERO, Vector3.ONE, _lantern)
	for x in [-0.11, 0.11]:
		for z in [-0.11, 0.11]:
			part(box(0.03, 0.3, 0.03), mat_trim, Vector3(x, 0, z), Vector3.ZERO, Vector3.ONE, _lantern)
	_sun_mat = DarkRelay.glow_mat(tint.lerp(DarkRelay.SIGNAL, 0.55), 3.0)
	_sun = part(sphere(0.08, 10), _sun_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _lantern)
	_arcs = pivot(Vector3.ZERO, _lantern)
	for i in 2:
		part(torus(0.17, 0.19, 16), mat_tint, Vector3.ZERO, Vector3(60 * i + 30, 40 * i, 0), Vector3(1, 0.5, 1), _arcs)
	_hood_tip = pivot(Vector3(0, 0.175, -0.19), head)
	_filters = pivot(Vector3(0.135, 0.2, 0.135), torso)
	_logbook = pivot(Vector3(-0.21, 0.17, -0.05), torso)


func _pose(_delta: float) -> void:
	pose_humanoid()
	var still := idle_weight()
	# Lantern held out at arm's length, kept hanging level under its handle;
	# standing still it sways a little and she glances down at it.
	arm_r.rotation = Vector3(-1.35 - attack_kick * 0.2, -0.25, -0.1)
	_lantern.rotation = Vector3(1.35 + attack_kick * 0.2, 0, sin(time * 1.4) * 0.12 * still)
	var glance := still * pow(maxf(0.0, sin(time * 0.45)), 2.0)
	head.rotation = Vector3(0.12 * glance, -0.25 * glance, 0)
	_coat.scale = Vector3(1.0 + move_blend * 0.05, 1.0, 1.0 + move_blend * 0.12)
	_robe.rotation = Vector3(-move_blend * 0.12, 0, 0)
	_arcs.scale = Vector3.ONE
	var flare := 1.0 + windup_blend * 0.4 + attack_kick * 0.6 + cast_pulse * 0.6
	_sun_mat.emission_energy_multiplier = 2.5 + windup_blend * 2.0 + attack_kick * 3.0 + cast_pulse * 4.0
	if not dying:
		_arc_spin = 1.5 * time + TAU * ease01(cast_t()) if cast_pulse > 0.0 else 1.5 * time
	_arcs.rotation = Vector3(0, _arc_spin, 0)
	var t := cast_t()
	var w := cast_env()
	var drift := sin(PI * ease01((t - 0.17) / 0.56))
	var echo := sin(16.0 * (t - 0.17)) * ease01(t / 0.17) * w * (1.0 - t)
	if time > 0.0 and not dying:
		var run := minf(stride_scale, 1.0)
		var lag := sin(gait_phase - 0.8) * run
		var fire := attack_kick
		var load_arm := windup_blend * (1.0 - fire)
		var breathe := sin(time * 1.4) * still
		arm_r.rotation.x += 0.36 * load_arm - 0.27 * fire + 0.14 * lag + 0.08 * breathe
		arm_r.rotation.y += 0.36 * load_arm + 0.31 * fire
		arm_l.rotation.z += 0.21 + 0.51 * fire
		torso.rotation.y += 0.26 * load_arm - 0.27 * fire
		torso.rotation.x += 0.16 * fire - 0.08 * load_arm
		head.rotation.y += 0.22 * fire - 0.28 * load_arm
		_lantern.rotation.x = -arm_r.rotation.x - torso.rotation.x + 0.26 * sin(PI * fire) - 0.13 * lag
		_lantern.rotation.z += 0.13 * lag + 0.14 * load_arm
		_hood_tip.rotation = Vector3(0.32 * run + 0.15 * echo, 0, 0.19 * lag - 0.35 * torso.rotation.y)
		_filters.rotation = Vector3(-0.27 * lag + 0.23 * echo, 0, 0.11 * breathe + 0.14 * fire)
		_logbook.rotation = Vector3(0.34 * lag - 0.21 * echo, 0, -0.18 * sin(PI * fire) - 0.08 * breathe)
		_robe.rotation.z = 0.055 * lag + 0.08 * echo
	match cast_key if cast_pulse > 0.0 else "":
		"Q":
			# Sunspot: the lantern swung low and tipped to pour it on the ground.
			var swing := ease01(t / 0.1)
			var tip := ease01((t - 0.06) / 0.1)
			_arm(arm_r, Vector3(-0.7, -0.1, -0.15), swing * w)
			_lantern.rotation.x = lerpf(_lantern.rotation.x, 0.7 + (0.97 - 0.26 * drift) * tip, swing * w)
			_arm(arm_l, Vector3(-0.99 + 0.21 * drift, 0.0, -0.36 + 0.82 * drift), swing * w)
			torso.rotation.x += (0.32 + 0.08 * drift) * swing * w
			torso.rotation.y -= 0.24 * tip * w
			head.rotation.x += 0.3 * swing * w
			hips.position.y -= 0.06 * swing * w
			flare += 0.6 * tip * w
		"W":
			# Coronal Drop: the left hand stabs to the sky, then drags down to aim.
			var up := ease01(t / 0.084)
			var down := ease01((t - 0.08) / 0.12)
			_arm(arm_l, Vector3(lerpf(-3.0, -1.46 + 0.24 * drift, down), 0.0, lerpf(0.47, 0.1, down)), up * w)
			head.rotation.x = lerpf(head.rotation.x, lerpf(-0.6, 0.15, down), up * w)
			torso.rotation.x += lerpf(-0.2, 0.15, down) * up * w
			torso.rotation.y += (-0.23 + 0.41 * down) * up * w
			_arm(arm_r, Vector3(0.35, 0.0, -0.2), up * w)
			_lantern.rotation.x = lerpf(_lantern.rotation.x, -0.35, up * w)
		"E":
			# Flux Shield: the lantern hugged to her chest; its arcs swell into a cage.
			var hug := ease01(t / 0.15)
			_arm(arm_r, Vector3(-1.0, 0.0, 0.7), hug * w)
			_arm(arm_l, Vector3(-1.05, 0.0, -0.75), hug * w)
			_lantern.rotation.x = lerpf(_lantern.rotation.x, 1.0, hug * w)
			_lantern.rotation.z = lerpf(_lantern.rotation.z, -0.7, hug * w)
			torso.rotation.x += (0.31 - 0.17 * drift) * hug * w
			leg_l.rotation.z += 0.26 * hug * w
			leg_r.rotation.z -= 0.26 * hug * w
			head.rotation.x += 0.25 * hug * w
			hips.position.y -= 0.05 * hug * w
			_arcs.scale = Vector3.ONE * (1.0 + (3.7 + 0.51 * drift) * ease01((t - 0.04) / 0.14) * w)
		"R":
			# Supernova: gather low, then burst, arms flung wide, coat flaring.
			var gather := ease01(t / 0.06) * (1.0 - ease01((t - 0.07) / 0.06))
			var burst := ease01((t - 0.07) / 0.1)
			_arm(arm_r, Vector3(-0.55, -0.1, 0.35), gather * w)
			_arm(arm_l, Vector3(-0.6, 0.0, -0.35), gather * w)
			_arm(arm_r, Vector3(-2.02 + 0.32 * drift, 0.0, -1.39), burst * w)
			_arm(arm_l, Vector3(-2.02 + 0.32 * drift, 0.0, 1.39), burst * w)
			_lantern.rotation.x = lerpf(_lantern.rotation.x, 1.88 - 0.28 * drift, burst * w)
			torso.rotation.x += (0.3 * gather - 0.3 * burst) * w
			head.rotation.x += (0.3 * gather - 0.55 * burst) * w
			hips.position.y += (-0.05 * gather + 0.04 * burst) * w
			_coat.scale = _coat.scale.lerp(Vector3(1.42 + 0.14 * drift, 0.96, 1.42 + 0.14 * drift), burst * w)
			_arcs.scale = Vector3.ONE * (1.0 + 1.8 * burst * w)
			flare += 2.4 * burst * w
	if time > 0.0 and not dying and act == "flare" and act_t < 0.35:
		# The shield can break mid-hug or long after the cast has faded.
		# Lead with the breastbone, then fling the lantern past the shoulder.
		var lift := ease01(act_t / 0.08) * (1.0 - ease01((act_t - 0.13) / 0.22))
		var spread := ease01(act_t / 0.12) * (1.0 - ease01((act_t - 0.17) / 0.18))
		var trail := sin(TAU * ease01(act_t / 0.35))
		torso.rotation.x = lerpf(torso.rotation.x, -0.21, lift)
		torso.rotation.y -= 0.24 * lift
		head.rotation.x = lerpf(head.rotation.x, -0.32, lift)
		_arm(arm_l, Vector3(-0.32, 0.0, 1.44), lift)
		_arm(arm_r, Vector3(-0.57, 0.0, -1.68), spread)
		_lantern.rotation.x = lerpf(_lantern.rotation.x, 0.57, spread)
		_lantern.rotation.z = lerpf(_lantern.rotation.z, 1.68 - 0.44 * trail, spread)
		_robe.rotation.z += 0.15 * trail
	# Rolling her neck, she circles the lantern with it and the sun brightens.
	var f := flourish()
	if f > 0.0:
		_lantern.rotation.z += 0.18 * sin(TAU * flourish_t()) * f
		flare += 0.25 * f
	_sun.scale = Vector3.ONE * flare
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
	# The lantern slips to her side; its sun shrinks to a spark, arcs still.
	var slip := ease01(d / 0.5)
	var swing := sin(PI * ease01((d - 0.33) / 0.43))
	hips.position.y = lerpf(hips.position.y, hip_height * 0.3, slip)
	torso.rotation.z *= 1.0 - slip
	head.rotation.y *= 1.0 - slip
	_robe.rotation.z = 0.0
	_hood_tip.rotation = Vector3(-0.24 * slip, 0, 0.19 * swing)
	_filters.rotation = Vector3(-0.32 * slip, 0, 0.25 * swing)
	_logbook.rotation = Vector3(0.27 * slip, 0, -0.23 * swing)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.15, 0.0, -0.35), slip)
	_lantern.rotation = _lantern.rotation.lerp(Vector3(0.2 - 0.43 * swing, 0.0, 0.5 + 0.32 * swing), slip)
	_sun.scale = Vector3.ONE * lerpf(1.0, 0.2, ease01(d / 0.9))
	_arcs.rotation = Vector3(0, _arc_spin, 0)
	if skin_id == "corona_sun_king":
		return
	# Knees give first. Send the feet behind her as the shoulders pitch
	# forward, then let the lantern hand slide out beside the hood.
	var fold := ease01(d / 0.51)
	var fall := ease01((d - 0.24) / 0.49)
	var impact := sin(PI * ease01((d - 0.73) / 0.15))
	# Roll the pelvis with the hem so waist-mounted panels follow it too.
	var pitch := 1.69 * fold
	hips.rotation.x = pitch
	leg_l.rotation = Vector3(-0.18 * fold, 0, 0.18 * fold)
	leg_r.rotation = Vector3(-0.21 * fold, 0, -0.14 * fold)
	# Leave room for the wide sun hat and the ball in the left hand.
	var beach := skin_id == "corona_sun_block"
	var reach := 1.42 if beach else 1.63
	torso.rotation.x = reach * fall - pitch - 0.08 * impact
	head.rotation = Vector3(0.12 * fall, -0.63 * fall, 0)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(0.14 if beach else -0.18, 0, 0.79), fall)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.52, 0, -1.30), fall)
	_fade_glow(1.0 - ease01(d / 0.72))


func fit_robe() -> void:
	super()
	if not dying or skin_id in ["corona_sun_king", "corona_desert_queen"]:
		return
	# The flared hem follows the shins, then spreads flat on contact.
	var settle := ease01((death_t - 0.08) / 0.43)
	# Match the support height of the rigid glass panels or the sun hat.
	var hem := -0.10
	if skin_id == "corona_stained_glass":
		hem = -0.21
	elif skin_id == "corona_sun_block":
		hem = -0.03
	# Lift the trailing edge over the heels until the chest lands.
	var trail := sin(PI * ease01((death_t - 0.13) / 0.58))
	_robe.rotation.x = hem * settle + 0.16 * trail
	_robe.scale = _robe.scale.lerp(Vector3(1.24, 1.0, 0.39), settle)


## Raise the little sun by its handle, then turn to share its light.
func _entrance_pose(w: float) -> void:
	if w <= 0.0:
		return
	var t := entrance_t
	leg_l.rotation.z += 0.34 * w
	leg_r.rotation.z -= 0.34 * w
	hips.position.y -= 0.03 * w * w
	var lift := ease01((t - 0.14) / 0.37)
	var drift := sin(4.6 * (t - 0.53))
	var swing := sin(10.0 * (t - 0.36)) * (1.0 - ease01((t - 0.46) / 0.62))
	torso.rotation += Vector3(0.17 - 0.29 * lift, -0.31 * lift, -0.14 * lift) * w
	head.rotation += Vector3(0.17 - 0.34 * lift, -0.48 + 0.78 * ease01((t - 0.4) / 0.29), 0.09) * w
	_arm(arm_r, Vector3(-0.85 - 1.23 * lift, -0.15, -0.79 - 0.05 * drift), w)
	_arm(arm_l, Vector3(0.36, 0, 0.24 + 0.56 * lift), w)
	var wrist := torso.basis * arm_r.basis
	var hang := wrist.inverse() * Basis.from_euler(Vector3(0.32 * swing, 0, 0.08 * drift))
	_lantern.basis = _lantern.basis.slerp(hang, w)
	_robe.rotation.z += 0.07 * swing * w
