extends ChampionModel
## Bloom, Enchanter (own palette: linen robe, terracotta work coat, walnut leather,
## pink blossoms): a hooded figure in a respirator carrying a glass
## greenhouse dome on its back, plants glowing inside, with spore puffs
## drifting around. The filters and spores flare on a cast. Bloom walks with
## a short, careful gardener's step, minding the dome. Each spell has its
## own hand-made pose:
##   Q Graft: leans in and reaches out with the right hand as if setting a
##            cutting, and one spore floats off the fingertips toward the
##            ally.
##   W Spore Cloud: bows deep so the dome tips forward and puffs, every spore
##                  bursting up and out, arms swept back for balance.
##   E Bark Weave: crosses the forearms in front of the chest and weaves them
##                 over and under, the spores pulling in close round the
##                 body like bark.
##   R Verdant Ring: drops to one knee and presses both palms to the ground;
##                   the spores sweep out low in a wide ring and the plants
##                   in the dome shoot up.
## Death: the plants wilt in the dome and the spores sink to the ground.

var _dome: Node3D
var _spores: Array[Node3D] = []
var _filter_mat: StandardMaterial3D
var _plant_mat: StandardMaterial3D
var _plants: Array[Node3D] = []
## Loose cloth and gear to swing: the coat's two tails (his left and right),
## the front apron, the tip of the hood and the watering can under the dome.
var _coat_l: Node3D
var _coat_r: Node3D
var _apron: Node3D
var _hood: Node3D
var _can: Node3D


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "kneel"
	humanoid({"hip": 0.85, "torso_w": 0.44, "torso_h": 0.55, "torso_d": 0.3, "head_r": 0.17, "arm_len": 0.58})
	# A short, careful step that keeps the dome steady.
	stride = 0.42
	foot_lift = 0.05
	arm_swing = 0.25
	lean = 0.08
	# Motion: a careful gardener, light quick breaths behind the respirator,
	# small steps with the head bobbing to keep the dome level; idle, it nods
	# at its plants. Every spell sways the dome off to the side.
	motion_style({
		"breath_rate": 2.4, "breath": 0.9, "sway_rate": 1.3, "sway": 0.7,
		"fidget": "nod", "fidget_every": 6.0, "fidget_len": 1.6, "bounce": 0.1,
		"hip_roll": 0.2, "swagger": 0.5, "nod": 0.3, "crouch": 0.15, "tilt": 0.1,
		"atk_lean": 0.3, "atk_twist": -0.3, "atk_follow": 3.2, "cast_snap": 2.2,
		"cast_accent": "sway", "cast_amp": 0.8,
	})
	# Own palette (ArtDirection.OWN): a linen robe under a terracotta work
	# coat, walnut leather straps and pink blossoms, on a linen-weave surface.
	var coat := paint2()
	var blossom := DarkRelay.glow_mat(ArtDirection.accent(voyager_id), 1.2)
	# Long coat skirt to the knees, with a linen apron down the front.
	part(cyl(0.24, 0.34, 0.6, 8), coat, Vector3(0, -0.15, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.26, 0.62, 0.05), mat_hull, Vector3(0, -0.14, 0.27), Vector3(-9, 0, 0), Vector3.ONE, torso)
	# Coat body: side panels and shoulders over the linen shirt.
	for s in [-1.0, 1.0]:
		part(box(0.13, 0.5, 0.32), coat, Vector3(0.17 * s, 0.44, 0), Vector3.ZERO, Vector3.ONE, torso)
		part(box(0.04, 0.5, 0.33), mat_trim, Vector3(0.1 * s, 0.44, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Leather strap across the chest.
	part(box(0.06, 0.56, 0.33), mat_trim, Vector3(0.02, 0.45, 0), Vector3(0, 0, 32), Vector3.ONE, torso)
	# Hood and respirator with two filter lights.
	part(cyl(0.08, 0.21, 0.32, 8), coat, Vector3(0, 0.1, -0.02), Vector3(-10, 0, 0), Vector3.ONE, head)
	part(box(0.16, 0.12, 0.1), mat_trim, Vector3(0, -0.06, 0.15), Vector3.ZERO, Vector3.ONE, head)
	_filter_mat = DarkRelay.glow_mat(tint, 2.2)
	for s in [-1.0, 1.0]:
		part(cyl(0.045, 0.045, 0.05, 8), _filter_mat, Vector3(0.09 * s, -0.08, 0.2), Vector3(90, 0, 0), Vector3.ONE, head)
	# Seed cartridges on the belt.
	for i in 4:
		part(cyl(0.025, 0.025, 0.1, 6), mat_tint, Vector3(-0.15 + i * 0.1, 0.22, 0.17), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.46, 0.04, 0.31), mat_team, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Greenhouse dome on the back.
	_dome = pivot(Vector3(0, 0.62, -0.32), torso)
	part(cyl(0.3, 0.3, 0.08, 12), mat_trim, Vector3(0, -0.25, 0), Vector3.ZERO, Vector3.ONE, _dome)
	part(sphere(0.3, 14), glass_mat(tint, 0.18), Vector3(0, 0.0, 0), Vector3.ZERO, Vector3(1, 1.15, 1), _dome)
	_plant_mat = DarkRelay.glow_mat(tint, 1.4)
	for i in 4:
		var a := TAU * i / 4.0 + 0.4
		var sprout := pivot(Vector3(cos(a) * 0.12, -0.21, sin(a) * 0.12), _dome)
		part(cyl(0.0, 0.06, 0.26 + i * 0.04, 5), _plant_mat, Vector3(0, 0.13 + i * 0.02, 0), Vector3(0, 0, 0), Vector3.ONE, sprout)
		if i % 2 == 0:
			part(sphere(0.045, 8), blossom, Vector3(0, 0.27 + i * 0.04, 0), Vector3.ZERO, Vector3.ONE, sprout)
		_plants.append(sprout)
	# Drifting spore puffs.
	var spore_mat := glass_mat(tint, 0.7)
	for i in 4:
		var sp := pivot(Vector3.ZERO, self)
		part(sphere(0.06, 8), spore_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, sp)
		_spores.append(sp)
	# Swing pivots, last so no other node's number shifts.
	_coat_l = pivot(Vector3(0.12, 0.2, -0.1), hips)
	_coat_r = pivot(Vector3(-0.12, 0.2, -0.1), hips)
	_apron = pivot(Vector3(0, 0.24, 0.16), hips)
	_hood = pivot(Vector3(0, 0.22, -0.05), head)
	_can = pivot(Vector3(0.1, -0.33, -0.2), _dome)


func _pose(_delta: float) -> void:
	pose_humanoid()
	arm_l.rotation.x += -windup_blend * 0.8 - attack_kick * 0.6
	_filter_mat.emission_energy_multiplier = 1.8 + windup_blend * 2.0 + cast_pulse * 4.0
	_plant_mat.emission_energy_multiplier = 1.2 + cast_pulse * 3.0
	_dome.rotation = Vector3.ZERO
	var spread := 0.75 + cast_pulse * 0.4
	var height := 1.1
	var bob := 0.35
	var puff := 1.0 + cast_pulse
	var grow := 1.0
	var t := cast_t()
	var w := cast_env()
	match cast_key if cast_pulse > 0.0 else "":
		"Q":
			# Graft: leaning in, the right hand reaching out to set a cutting.
			var reach := ease01(t / 0.1)
			_arm(arm_r, Vector3(-1.3, 0.0, 0.1), reach * w)
			_arm(arm_l, Vector3(-0.3, 0.0, 0.35), reach * w)
			torso.rotation.x += 0.28 * reach * w
			torso.rotation.y += 0.2 * reach * w
			head.rotation.x += 0.15 * reach * w
			leg_r.rotation.x -= 0.35 * reach * w
			leg_l.rotation.x += 0.2 * reach * w
			_dome.rotation.x = 0.15 * reach * w
		"W":
			# Spore Cloud: a deep bow; the dome tips forward and puffs.
			var bow := ease01(t / 0.1)
			torso.rotation.x += 0.75 * bow * w
			head.rotation.x -= 0.3 * bow * w
			hips.position.y -= 0.05 * bow * w
			hips.position.z -= 0.08 * bow * w
			_arm(arm_l, Vector3(0.75, 0.0, 0.45), bow * w)
			_arm(arm_r, Vector3(0.75, 0.0, -0.45), bow * w)
			leg_l.rotation.x -= 0.15 * bow * w
			leg_r.rotation.x += 0.15 * bow * w
			_dome.rotation.x = 0.35 * bow * w
			var burst := ease01((t - 0.06) / 0.25)
			spread = lerpf(spread, 2.0, burst * w)
			height = lerpf(height, 1.9, burst * w)
			puff += 1.0 * burst * w
		"E":
			# Bark Weave: forearms crossed and woven; spores pull in tight.
			var cross := ease01(t / 0.09)
			var weave := sin(t * TAU * 3.0) * 0.18 * cross
			_arm(arm_l, Vector3(-1.4 + weave, 0.0, -0.62), cross * w)
			_arm(arm_r, Vector3(-1.4 - weave, 0.0, 0.62), cross * w)
			torso.rotation.x += 0.1 * cross * w
			leg_l.rotation.x -= 0.2 * cross * w
			hips.position.y -= 0.04 * cross * w
			spread = lerpf(spread, 0.4, cross * w)
			bob = lerpf(bob, 0.5, cross * w)
			height = lerpf(height, 0.9, cross * w)
		"R":
			# Verdant Ring: one knee down, both palms pressed to the ground.
			var kneel := ease01(t / 0.12)
			hips.position.y -= 0.3 * kneel * w
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -1.0, kneel * w)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.85, kneel * w)
			torso.rotation.x += 0.45 * kneel * w
			head.rotation.x -= 0.1 * kneel * w
			_arm(arm_l, Vector3(-0.85, 0.0, 0.22), kneel * w)
			_arm(arm_r, Vector3(-0.85, 0.0, -0.22), kneel * w)
			var ring := ease01((t - 0.1) / 0.2)
			spread = lerpf(spread, 2.6, ring * w)
			height = lerpf(height, 0.18, ring * w)
			bob = lerpf(bob, 0.04, ring * w)
			grow = 1.0 + 0.8 * ring * w
	# Nodding at its plants, the spores drift in close round the dome.
	var f := flourish()
	height += 0.12 * f
	spread -= 0.2 * f
	for i in _spores.size():
		var a := time * 0.7 + TAU * i / _spores.size()
		_spores[i].position = Vector3(cos(a) * spread, height + sin(time * 1.3 + i * 1.7) * bob, sin(a) * spread)
		_spores[i].scale = Vector3.ONE * puff
	if cast_key == "Q" and cast_pulse > 0.0:
		# One spore floats off the fingertips toward the ally.
		var hand := (hips.transform * torso.transform * arm_r.transform * hand_r.transform).origin
		var drift := ease01((t - 0.08) / 0.5)
		_spores[0].position = _spores[0].position.lerp(hand + Vector3(0, 0.1 * drift, 1.6 * drift), w)
	for i in _plants.size():
		_plants[i].rotation = Vector3.ZERO
		_plants[i].scale = Vector3(1.0, grow + 0.15 * sin(time * 2.0 + i) * (grow - 1.0), 1.0)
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
	# The plants wilt and the spores sink to the ground.
	# The body as it falls (its tip and sink, without where it stands).
	var body := Transform3D(basis, Vector3(0.0, position.y, 0.0))
	var wilt := ease01(d / 0.7)
	for i in _plants.size():
		_plants[i].rotation = Vector3(0.9 * wilt, 0, (0.6 if i % 2 == 0 else -0.6) * wilt)
		_plants[i].scale = Vector3(1.0, 1.0 - 0.4 * wilt, 1.0)
	# (Placed in the champion's frame, so the forward slump can't sink them.)
	var inv := body.affine_inverse()
	for sp in _spores:
		var at := body * sp.position
		at.y = lerpf(at.y, 0.06, wilt)
		sp.position = inv * at
		sp.scale = Vector3.ONE * (1.0 - 0.5 * wilt)
