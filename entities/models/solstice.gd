extends ChampionModel
## Solstice, Mage: Halcyon's timekeeper, day on one side and night on the
## other. Her robe and body are split down the middle, warm gold on her right
## and deep night blue on her left, with a half crown of sun rays on one side
## of the head and a crescent on the other. A small sun and a crescent moon
## float at her shoulders. Her stance shows on them: by Day the sun rides high
## and blazes while the moon sinks and dims; by Night they trade places; in
## her dual stance (Solstice) both blaze and circle her. Each spell has its
## own hand-made pose:
##   Q Sunbolt: the gold hand snaps out flat at the target and the sun darts
##              to her palm; the night hand pulls back to the hip.
##   W Noon: one gold arm stabs straight up and the sun leaps to the zenith,
##           flaring; chin up, the night arm low and out.
##   E Twilight: she folds behind the night sleeve, crouched, the moon
##               swinging in front of her face and the sun dimming.
##   R Solstice: stretches up tall with both arms spread level, chest open,
##               head back, the sun and moon flung out to her two hands
##               before they start to circle.

var _sun: Node3D
var _moon: Node3D
var _sun_mat: StandardMaterial3D
var _moon_mat: StandardMaterial3D
var _ray_mat: StandardMaterial3D
var _crescent_mat: StandardMaterial3D
var _robe: Node3D
var _orbit := 0.0
var _night := 0.0
var _dual := 0.0
# Free to swing: the helmet's veil, the two calendar stoles and the hip dial.
var _veil: Node3D
var _stole_l: Node3D
var _stole_r: Node3D
var _dial: Node3D


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "crumple"
	humanoid({"hip": 0.98, "hip_w": 0.11, "leg_w": 0.12, "torso_w": 0.4, "torso_h": 0.54, "torso_d": 0.25, "head_r": 0.15, "arm_w": 0.1})
	# Motion: unhurried as the turning sky, a slow deep breath and an even
	# step; now and then one long sigh, the sun dipping as the moon lifts. Bolts
	# turn her shoulders; every spell turns through her like a day turning.
	motion_style({
		"breath_rate": 1.4, "breath": 1.6, "sway_rate": 0.8, "sway": 1.0,
		"fidget": "sigh", "fidget_every": 11.0, "fidget_len": 3.2,
		"bounce": 0.1, "hip_roll": 0.3, "swagger": 0.9, "nod": 0.1, "tilt": 0.1,
		"atk_lean": 0.4, "atk_twist": 0.4, "atk_recoil": 0.1, "atk_follow": 3.3,
		"cast_snap": 2.0, "cast_accent": "twist", "cast_amp": 0.34,
	})
	stride = 0.45
	arm_swing = 0.25
	var day := DarkRelay.glow_mat(Color(1.0, 0.8, 0.42), 1.1)
	var night := DarkRelay.hull_mat(Color(0.05, 0.07, 0.17))
	DarkRelay.add_rim(night, team_color, 0.04, 2.2)
	# Split torso: day on her right (-X), night on her left (+X).
	part(box(0.2, 0.56, 0.26), day, Vector3(-0.105, 0.44, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.2, 0.56, 0.26), night, Vector3(0.105, 0.44, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.02, 0.58, 0.27), mat_core, Vector3(0, 0.44, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Split robe to the floor.
	_robe = pivot(Vector3(0, 0.05, 0), hips)
	robe = _robe
	part(cyl(0.2, 0.34, 0.85, 12), mat_trim, Vector3(0, -0.4, 0), Vector3.ZERO, Vector3.ONE, _robe)
	part(box(0.33, 0.8, 0.02), day, Vector3(-0.08, -0.4, 0.24), Vector3(-12, 0, 0), Vector3(0.5, 1, 1), _robe)
	part(box(0.33, 0.8, 0.02), night, Vector3(0.08, -0.4, 0.24), Vector3(-12, 0, 0), Vector3(0.5, 1, 1), _robe)
	part(cyl(0.345, 0.35, 0.04, 12), mat_team, Vector3(0, -0.82, 0), Vector3.ZERO, Vector3.ONE, _robe)
	# Face: a warm eye and a cold eye.
	part(box(0.1, 0.035, 0.05), DarkRelay.glow_mat(Color(1.0, 0.85, 0.5), 3.0), Vector3(-0.06, 0.02, 0.13), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.1, 0.035, 0.05), mat_core, Vector3(0.06, 0.02, 0.13), Vector3.ZERO, Vector3.ONE, head)
	# Half crown: sun rays on the day side, a crescent on the night side.
	_ray_mat = DarkRelay.glow_mat(Color(1.0, 0.78, 0.35), 2.2)
	for i in 4:
		var a := deg_to_rad(-80 + i * 22)
		part(prism(0.04, 0.12, 0.02), _ray_mat, Vector3(sin(a) * 0.2, 0.08 + cos(a) * 0.2, -0.02), Vector3(0, 0, -rad_to_deg(a)), Vector3.ONE, head)
	_crescent_mat = DarkRelay.glow_mat(Color(0.55, 0.68, 1.0), 2.2)
	part(torus(0.17, 0.2, 18), _crescent_mat, Vector3(0.1, 0.18, -0.02), Vector3(90, 0, 0), Vector3(0.6, 1, 1), head)
	# Sleeves: one gold, one night.
	part(box(0.12, 0.2, 0.12), day, Vector3(0, -0.5, 0), Vector3.ZERO, Vector3.ONE, arm_r)
	part(box(0.12, 0.2, 0.12), night, Vector3(0, -0.5, 0), Vector3.ZERO, Vector3.ONE, arm_l)
	# The sun and the moon.
	_sun = pivot(Vector3(-0.62, 1.5, 0.1))
	_sun_mat = DarkRelay.glow_mat(Color(1.0, 0.8, 0.35), 4.0)
	part(sphere(0.14, 12), _sun_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _sun)
	for i in 8:
		var a := TAU * i / 8.0
		part(prism(0.05, 0.12, 0.02), _ray_mat, Vector3(sin(a) * 0.23, cos(a) * 0.23, 0), Vector3(0, 0, -rad_to_deg(a)), Vector3.ONE, _sun)
	_moon = pivot(Vector3(0.62, 1.5, 0.1))
	_moon_mat = DarkRelay.glow_mat(Color(0.7, 0.8, 1.0), 3.0)
	part(sphere(0.15, 12), _moon_mat, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, 0.4), _moon)
	part(sphere(0.14, 12), night, Vector3(0.07, 0.03, 0.03), Vector3.ZERO, Vector3(1, 1, 0.5), _moon)
	part(torus(0.2, 0.215, 18), mat_tint, Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, _moon)
	_veil = pivot(Vector3(0, -0.06, -0.15), head)
	_stole_l = pivot(Vector3(0.055, 0.0, 0.15), _robe)
	_stole_r = pivot(Vector3(-0.055, 0.0, 0.15), _robe)
	_dial = pivot(Vector3(0.2, 0.07, 0.06), hips)


func _pose(delta: float) -> void:
	pose_humanoid()
	var c = get_parent()
	var want_night := 1.0 if c != null and c.get("night_stance") != null and float(c.night_stance) > 0.0 else 0.0
	var want_dual := 1.0 if c != null and c.get("dual_time") != null and float(c.dual_time) > 0.0 else 0.0
	_night = move_toward(_night, want_night, delta * 3.0)
	_dual = move_toward(_dual, want_dual, delta * 3.0)
	if not dying:
		_orbit += delta * (0.6 + _dual * 2.4)
	var bob := sin(time * 0.8) * 0.05
	# Day: sun high and bright, moon low and dim. Night: the reverse.
	var sun_h := lerpf(1.75, 1.3, _night) + bob
	var moon_h := lerpf(1.3, 1.75, _night) - bob
	var sun_pos := Vector3(-0.62, sun_h, 0.1)
	var moon_pos := Vector3(0.62, moon_h, 0.1)
	if _dual > 0.0:
		# Both at once: they circle her, opposite each other.
		var ring := Vector3(sin(_orbit) * 0.7, 1.65 + bob, cos(_orbit) * 0.7)
		sun_pos = sun_pos.lerp(ring, _dual)
		moon_pos = moon_pos.lerp(Vector3(-ring.x, 1.65 - bob, -ring.z), _dual)
	_robe.rotation = Vector3(-move_blend * 0.1, 0.0, 0.0)
	arm_r.rotation = Vector3(-0.6 - windup_blend * 0.8 + attack_kick * 0.3, 0, -0.35)
	arm_l.rotation = Vector3(-0.6 - windup_blend * 0.3, 0, 0.35)
	if time > 0.0:
		# Gather the light on a wide backswing, then cast across the body.
		# The release wins even if the wind-up is still easing out.
		var strike := ease01(attack_kick / 0.81)
		var draw := ease01(windup_blend) * (1.0 - strike)
		var follow := sin(PI * attack_kick) * strike
		var rest := idle_weight()
		var run := minf(stride_scale, 1.0)
		var lag := sin(gait_phase - 0.72) * run
		var sigh := flourish()
		var drift := sin(time * 1.4) * rest
		arm_r.rotation = Vector3(-0.6 + 0.26 * step * run - 0.12 * drift, 0.0, -0.35 - 0.31 * sigh)
		arm_l.rotation = Vector3(-0.6 - 0.26 * step * run + 0.12 * drift, 0.0, 0.35 + 0.31 * sigh)
		torso.rotation.z += 0.07 * lag + 0.04 * drift
		head.rotation.y += 0.11 * sin(time * 0.8) * rest
		_veil.rotation = Vector3(0.09 + 0.26 * run + 0.09 * lag + 0.36 * follow, 0.16 * lag, 0.1 * drift - 0.29 * strike)
		_stole_l.rotation = Vector3(-0.12 * run - 0.17 * lag - 0.08 * sigh, 0.0, 0.09 * lag + 0.08 * drift)
		_stole_r.rotation = Vector3(-0.12 * run + 0.17 * lag - 0.15 * follow, 0.0, 0.11 * lag + 0.07 * drift)
		_dial.rotation = Vector3(-0.21 * lag - 0.28 * follow, 0.0, 0.08 * drift + 0.25 * strike)
		torso.rotation.y += -0.43 * draw + 0.46 * strike
		torso.rotation.x += -0.1 * draw + 0.18 * strike
		head.rotation.y += 0.25 * draw - 0.28 * strike
		_arm(arm_r, Vector3(-2.2, -0.43, -0.95), draw)
		_arm(arm_l, Vector3(-1.42, 0.0, -0.35), draw)
		_arm(arm_r, Vector3(-1.82 + 0.43 * follow, -0.14, 0.12), strike)
		_arm(arm_l, Vector3(0.7, 0.0, 0.71), strike)
		var sweep := Vector3(-0.29 * draw + 0.22 * strike, 0.2 * draw - 0.13 * follow, 0.6 * strike)
		sun_pos += sweep * maxf(1.0 - _night, _dual)
		moon_pos += Vector3(-sweep.x, sweep.y, sweep.z) * maxf(_night, _dual)
	var sun_on := maxf(1.0 - _night, _dual)
	var moon_on := maxf(_night, _dual)
	var sun_scale := lerpf(0.7, 1.15, sun_on)
	var moon_scale := lerpf(0.7, 1.15, moon_on)
	var sun_glow := lerpf(1.2, 4.5, sun_on)
	var moon_glow := lerpf(0.8, 3.6, moon_on)
	if cast_pulse > 0.0:
		var t := cast_t()
		var w := cast_env()
		var crest := sin(PI * clampf((t - 0.13) / 0.42, 0.0, 1.0))
		var trail := sin(PI * clampf((t - 0.16) / 0.76, 0.0, 1.0))
		_veil.rotation.x += 0.32 * trail
		_dial.rotation.z += 0.24 * trail
		_stole_l.rotation.x -= 0.16 * trail
		_stole_r.rotation.x -= 0.11 * trail
		match cast_key:
			"Q":
				# Sunbolt: the gold hand snaps out flat at the target, the sun
				# darts to the palm and rides the bolt out; night hand to hip.
				var snap := ease01(t / 0.17)
				_arm(arm_r, Vector3(-1.73 + 0.24 * crest, 0.0, 0.08), snap * w)
				_arm(arm_l, Vector3(0.45, 0.0, 0.3), snap * w)
				torso.rotation.y += (0.19 + 0.2 * crest) * snap * w
				torso.rotation.x += 0.1 * snap * w
				leg_r.rotation.x -= 0.25 * snap * w
				head.rotation.y -= 0.15 * snap * w
				sun_pos = sun_pos.lerp(Vector3(-0.24, 1.55, 0.75 + 0.49 * crest), snap * w)
				sun_glow += 4.0 * snap * w
			"W":
				# Noon: one gold arm stabs straight up, the sun leaps overhead
				# and flares; chin up, the night arm low and out to the side.
				var up := ease01(t / 0.18)
				_arm(arm_r, Vector3(-3.1, 0.0, 0.05), up * w)
				_arm(arm_l, Vector3(0.1, 0.0, 0.91 + 0.19 * crest), up * w)
				torso.rotation.z -= 0.12 * up * w
				torso.rotation.x -= 0.08 * up * w
				head.rotation.x -= 0.45 * up * w
				torso.rotation.y -= 0.21 * crest * w
				sun_pos = sun_pos.lerp(Vector3(-0.32 + 0.15 * crest, 2.29 + 0.19 * crest, 0.08), up * w)
				sun_scale = lerpf(sun_scale, 1.7, up * w)
				sun_glow += 6.0 * up * w
				moon_glow *= 1.0 - 0.6 * up * w
			"E":
				# Twilight: folds behind the night sleeve in a crouch, the moon
				# swinging in front of her face and the sun going dim.
				var wrap := ease01(t / 0.18)
				hips.position.y -= 0.058 * wrap * w
				torso.rotation.x += 0.32 * wrap * w
				torso.rotation.y += (0.38 + 0.25 * crest) * wrap * w
				head.rotation.x += 0.25 * wrap * w
				_arm(arm_l, Vector3(-1.75, 0.0, -1.0), wrap * w)
				_arm(arm_r, Vector3(-0.2, 0.0, 0.6), wrap * w)
				_robe.rotation.x += 0.05 * wrap * w
				moon_pos = moon_pos.lerp(Vector3(0.19 - 0.31 * crest, 1.46, 0.63), wrap * w)
				moon_scale = lerpf(moon_scale, 1.4, wrap * w)
				moon_glow += 3.0 * wrap * w
				sun_glow *= 1.0 - 0.8 * wrap * w
			"R":
				# Solstice: stretches up tall with both arms spread level,
				# chest open and head back; the sun and moon are flung out to
				# her hands, blazing, before they begin to circle her.
				var open := ease01(t / 0.18)
				torso.rotation.y += 0.21 * crest * w
				torso.rotation.x -= 0.22 * open * w
				head.rotation.x -= 0.5 * open * w
				_arm(arm_r, Vector3(-0.15, 0.0, -1.5), open * w)
				_arm(arm_l, Vector3(-0.15, 0.0, 1.5), open * w)
				_robe.rotation.x -= 0.05 * open * w
				sun_pos = sun_pos.lerp(Vector3(-1.08 - 0.15 * crest, 1.65 + 0.2 * crest, 0.35 * crest), open * w)
				moon_pos = moon_pos.lerp(Vector3(1.08 + 0.15 * crest, 1.65 - 0.2 * crest, -0.35 * crest), open * w)
				sun_scale = lerpf(sun_scale, 1.5, open * w)
				moon_scale = lerpf(moon_scale, 1.5, open * w)
				sun_glow += 5.0 * open * w
				moon_glow += 5.0 * open * w
	# Idle flourish (sigh): with her long breath day and night trade a little
	# height, the sun dipping as the moon lifts.
	var fw := flourish()
	sun_pos.y -= 0.12 * fw
	moon_pos.y += 0.12 * fw
	_sun.position = sun_pos
	_moon.position = moon_pos
	_sun.rotation.z = time * 0.6
	_sun.scale = Vector3.ONE * sun_scale
	_moon.scale = Vector3.ONE * moon_scale
	_sun_mat.emission_energy_multiplier = sun_glow
	_moon_mat.emission_energy_multiplier = moon_glow
	_ray_mat.emission_energy_multiplier = lerpf(0.8, 2.6, sun_on)
	_crescent_mat.emission_energy_multiplier = lerpf(0.8, 2.6, moon_on)


## Dusk: both lights sink past the shoulders, the second a beat later.
func _death_extra(d: float) -> void:
	var fold := ease01(d / 0.64)
	var settle := ease01((d - 0.29) / 0.55)
	var dusk := ease01((d - 0.06) / 0.62)
	_sun.position = _sun.position.lerp(Vector3(-0.43, 0.12, 0.36), dusk)
	_moon.position = _moon.position.lerp(Vector3(0.41, 0.1, 0.24), settle)
	# Pick the short arc once from the fall's start, even across a half-turn.
	var start_angle := (time - d * DEATH_TIME) * 0.6
	_sun.rotation.z = lerp_angle(start_angle, 0.0, dusk) if dusk < 1.0 else 0.0
	_sun.scale = _sun.scale.lerp(Vector3.ONE * 0.31, dusk)
	_moon.scale = _moon.scale.lerp(Vector3.ONE * 0.36, settle)
	_sun_mat.emission_energy_multiplier *= 1.0 - dusk
	_ray_mat.emission_energy_multiplier *= 1.0 - dusk
	_moon_mat.emission_energy_multiplier *= 1.0 - settle
	_crescent_mat.emission_energy_multiplier *= 1.0 - settle
	_veil.rotation = _veil.rotation.lerp(Vector3(-0.51, 0.0, 0.19), settle)
	_stole_l.rotation = _stole_l.rotation.lerp(Vector3(-0.74, 0.0, 0.26), fold)
	_stole_r.rotation = _stole_r.rotation.lerp(Vector3(-0.67, 0.0, -0.23), fold)
	_dial.rotation = _dial.rotation.lerp(Vector3(-0.49, 0.0, 0.23), fold)
	head.rotation.y *= 1.0 - fold
	torso.rotation.z *= 1.0 - fold
	hips.position.y = lerpf(hips.position.y, hip_height * 0.3, settle)
	_arm(arm_l, Vector3(-0.87, 0.0, 0.4), fold)
	_arm(arm_r, Vector3(-0.76, 0.0, -0.57), fold)


func _entrance_pose(w: float) -> void:
	if w <= 0.0:
		return
	var t := entrance_t
	# Turn the calendar through half a year, trading day and night.
	var turn := ease01((t - 0.1) / 0.49)
	var arc := PI * turn
	var drift := 0.045 * sin(5.0 * t)
	leg_l.rotation.z += 0.3 * w
	leg_r.rotation.z -= 0.3 * w
	hips.position.y -= 0.025 * w
	torso.rotation += Vector3(0.13 - 0.24 * turn, -0.41 + 0.63 * turn, 0.17 * cos(arc)) * w
	head.rotation.y += (0.4 - 0.69 * turn) * w
	_arm(arm_r, Vector3(-0.42, 0, -1.91 + 1.08 * turn), w)
	_arm(arm_l, Vector3(-0.42, 0, 0.71 + 1.31 * turn), w)
	var orbit := Vector3(-0.94 * cos(arc), 0.43 * sin(arc) - 0.35 * cos(arc) + drift, -0.48 * sin(arc))
	_sun.position = _sun.position.lerp(Vector3(0, 1.56, 0.28) + orbit, w)
	_sun.position.z -= 0.85 * sin(PI * w)
	_moon.position = _moon.position.lerp(Vector3(0, 1.56, 0.28) - orbit, w)
	_moon.position.y -= 0.34 * sin(PI * w)
	_veil.rotation.z += 0.31 * sin(PI * ease01((t - 0.23) / 0.62)) * w
