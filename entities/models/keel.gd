extends ChampionModel
## Keel, Warden: a calm captain in a peaked cap and long coat with a teal
## stripe, carrying a grav anchor nearly Keel's height over the right
## shoulder, teal ring at the top and wide curved flukes at the bottom. The
## anchor swings forward on an attack. Standing still, the anchor rocks on
## his shoulder and he cocks his head. Each spell has its own hand-made pose:
##   Q Tow Cable: thrusts the anchor out level, flukes first, to hook the
##                ally, then heaves it back over the shoulder, leaning away.
##   W Brace: brings the anchor down across his chest like a barrier bar,
##            both hands on the shaft, legs set wide.
##   E Anchor Drop: a sidearm hammer swing, the anchor wound out to his
##                  right at hip height and whipped round in front of him,
##                  both hands on the ring, legs set wide.
##   R Last Line: hoists the anchor straight up overhead, ring to the sky and
##                blazing, chest out, the left arm thrown wide behind him to
##                cover the team.
## Death: the anchor slips off his shoulder and lands on the floor beside him.

var _anchor: Node3D
var _ring_mat: StandardMaterial3D
var _ring: MeshInstance3D
## The coat skirt hangs from these (his left, his right and the back): turn
## them to swing it. The legs push the cloth aside on their own.
var _coat_l: Node3D
var _coat_r: Node3D
var _coat_b: Node3D


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "back"
	humanoid({"hip": 0.95, "hip_w": 0.14, "torso_w": 0.48, "torso_h": 0.58, "torso_d": 0.3, "head_r": 0.15, "arm_len": 0.6})
	arm_swing = 0.2
	stride = 0.45
	# Motion: a sailor's rolling gait, hips and shoulders swaying like a
	# deck underfoot, a slow captain's breath; now and then he scans the
	# horizon. The anchor swing turns his whole body and follows through
	# long; every spell sinks him into it.
	motion_style({
		"breath_rate": 1.5, "breath": 1.2, "sway_rate": 0.7, "sway": 1.8,
		"fidget": "scan", "fidget_every": 9.0, "fidget_len": 2.6,
		"bounce": 0.3, "hip_roll": 0.8, "swagger": 1.3, "tilt": 0.4,
		"atk_lean": 0.5, "atk_twist": 0.6, "atk_follow": 2.8,
		"cast_snap": 2.0, "cast_accent": "dip",
	})
	# Long coat with a teal stripe.
	part(cyl(0.25, 0.36, 0.75, 8), mat_hull, Vector3(0, -0.2, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.05, 1.3, 0.02), mat_tint, Vector3(0.08, 0.1, 0.25), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.49, 0.04, 0.31), mat_team, Vector3(0, 0.36, 0), Vector3.ZERO, Vector3.ONE, torso)
	_coat_l = pivot(Vector3(0.17, 0.2, 0), hips)
	_coat_r = pivot(Vector3(-0.17, 0.2, 0), hips)
	_coat_b = pivot(Vector3(0, 0.2, -0.14), hips)
	# Peaked cap.
	part(cyl(0.17, 0.15, 0.1, 12), mat_trim, Vector3(0, 0.13, 0), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.26, 0.02, 0.14), mat_trim, Vector3(0, 0.09, 0.14), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.16, 0.025, 0.04), mat_core, Vector3(0, -0.01, 0.14), Vector3.ZERO, Vector3.ONE, head)
	# The anchor, carried over the right shoulder.
	_anchor = pivot(Vector3(-0.32, 0.72, 0), torso)
	part(cyl(0.05, 0.05, 1.6, 8), mat_hull, Vector3(0, -0.1, 0), Vector3.ZERO, Vector3.ONE, _anchor)
	_ring_mat = DarkRelay.glow_mat(tint, 1.6)
	_ring = part(torus(0.1, 0.15, 14), _ring_mat, Vector3(0, 0.75, 0), Vector3(90, 0, 0), Vector3(1, 1, 1), _anchor)
	part(box(0.5, 0.06, 0.06), mat_trim, Vector3(0, 0.45, 0), Vector3.ZERO, Vector3.ONE, _anchor)
	# Curved flukes: two angled arms ending in points.
	for s in [-1.0, 1.0]:
		part(box(0.42, 0.08, 0.08), mat_hull, Vector3(0.17 * s, -0.86, 0), Vector3(0, 0, 32 * s), Vector3.ONE, _anchor)
		part(prism(0.14, 0.16, 0.08), mat_tint, Vector3(0.36 * s, -0.68, 0), Vector3(0, 0, -20 * s), Vector3.ONE, _anchor)


func _pose(_delta: float) -> void:
	pose_humanoid()
	var still := idle_weight()
	arm_r.rotation = Vector3(-0.3, 0, -0.5)
	# Resting over the shoulder; idle, it rocks there and he cocks his head.
	var swing := attack_kick * 1.4 + windup_blend * -0.3
	var apos := Vector3(-0.32, 0.72, 0)
	var arot := Vector3(-0.5 + swing + sin(time * 0.7) * 0.06 * still, 0, -0.25)
	head.rotation.z = sin(time * 0.4) * 0.08 * still
	var ring := 1.0
	_ring_mat.emission_energy_multiplier = 1.4 + cast_pulse * 4.0
	var t := cast_t()
	var w := cast_env()
	match cast_key if cast_pulse > 0.0 else "":
		"Q":
			# Tow Cable: thrust out level, flukes first, then heaved back.
			var thrust := ease01(t / 0.09)
			var heave := ease01((t - 0.32) / 0.2)
			arot = arot.lerp(Vector3(lerpf(-1.57, 0.35, heave), 0.0, -0.05), thrust * w)
			apos = apos.lerp(Vector3(-0.36, lerpf(0.5, 0.72, heave), lerpf(0.66, 0.15, heave)), thrust * w)
			_arm(arm_r, Vector3(lerpf(-1.4, -0.5, heave), 0.0, -0.1), thrust * w)
			_arm(arm_l, Vector3(lerpf(-1.4, -0.6, heave), 0.0, -0.45), thrust * w)
			torso.rotation.x += (0.2 * thrust * (1.0 - heave) - 0.3 * heave) * w
			leg_l.rotation.x -= (0.35 * thrust * (1.0 - heave) - 0.2 * heave) * w
			leg_r.rotation.x += (0.25 * thrust * (1.0 - heave) + 0.25 * heave) * w
		"W":
			# Brace: the anchor across his chest like a bar, legs set wide.
			var bar := ease01(t / 0.1)
			arot = arot.lerp(Vector3(0.0, 0.0, PI * 0.5), bar * w)
			apos = apos.lerp(Vector3(-0.1, 0.45, 0.42), bar * w)
			_arm(arm_r, Vector3(-1.15, 0.0, 0.12), bar * w)
			_arm(arm_l, Vector3(-1.15, 0.0, -0.12), bar * w)
			hips.position.y -= 0.1 * bar * w
			leg_l.rotation = Vector3(leg_l.rotation.x * (1.0 - bar * w), 0, 0.2 * bar * w)
			leg_r.rotation = Vector3(leg_r.rotation.x * (1.0 - bar * w), 0, -0.2 * bar * w)
			torso.rotation.x += 0.1 * bar * w
			head.rotation.x += 0.1 * bar * w
		"E":
			# Anchor Drop: a sidearm hammer swing. He winds the anchor out to his
			# right, flukes trailing at hip height, then whips it round in front of
			# him with both hands on the ring, hips sinking into a wide stance.
			var wind := ease01(t / 0.07)
			var whip := ease01((t - 0.07) / 0.09)
			var yaw := lerpf(-1.25, 0.65, whip)
			var dir := Vector3(sin(yaw), 0.0, cos(yaw))
			arot = arot.lerp(Vector3(-1.57, yaw, 0.0), wind * w)
			apos = apos.lerp(Vector3(-0.15, 0.3, 0.32) + dir * 0.75, wind * w)
			torso.rotation.y += lerpf(-0.6, 0.5, whip) * wind * w
			torso.rotation.x += 0.15 * wind * w
			_arm(arm_r, Vector3(-0.95, 0.0, lerpf(-0.55, 0.25, whip)), wind * w)
			_arm(arm_l, Vector3(-0.95, 0.0, lerpf(-0.75, 0.05, whip)), wind * w)
			hips.position.y -= 0.12 * wind * w
			leg_l.rotation = Vector3(leg_l.rotation.x * (1.0 - wind * w), 0, 0.28 * wind * w)
			leg_r.rotation = Vector3(leg_r.rotation.x * (1.0 - wind * w), 0, -0.28 * wind * w)
		"R":
			# Last Line: hoisted straight up, ring blazing, left arm out wide behind.
			var hoist := ease01(t / 0.14)
			arot = arot.lerp(Vector3(0.0, 0.0, 0.0), hoist * w)
			apos = apos.lerp(Vector3(-0.3, 1.5, 0.05), hoist * w)
			_arm(arm_r, Vector3(-2.95, 0.0, -0.12), hoist * w)
			_arm(arm_l, Vector3(0.55, 0.0, 1.2), hoist * w)
			torso.rotation.x -= 0.18 * hoist * w
			head.rotation.x -= 0.35 * hoist * w
			leg_l.rotation = Vector3(leg_l.rotation.x * (1.0 - hoist * w), 0, 0.15 * hoist * w)
			leg_r.rotation = Vector3(leg_r.rotation.x * (1.0 - hoist * w), 0, -0.15 * hoist * w)
			ring = 1.0 + 1.0 * hoist * w
			_ring_mat.emission_energy_multiplier += 3.0 * hoist * w
	_anchor.position = apos
	_anchor.rotation = arot
	_ring.scale = Vector3.ONE * ring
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
	# The anchor slips off his shoulder and lands flat beside him (placed in
	# the champion's frame, so the fall doesn't swing it through the floor).
	# The body as it falls (its tip and sink, without where it stands).
	var body := Transform3D(basis, Vector3(0.0, position.y, 0.0))
	var fall := ease01((d - 0.1) / 0.55)
	var torso_tf := body * hips.transform * torso.transform
	var start := torso_tf * _anchor.transform
	var rest := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-0.65, 0.08, 0.1))
	var mid := start.interpolate_with(rest, fall)
	# Lifted on the way, so its long shaft swings clear of the floor.
	mid.origin.y += 0.7 * sin(PI * fall)
	_anchor.transform = torso_tf.affine_inverse() * mid
