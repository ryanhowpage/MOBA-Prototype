extends ChampionModel
## Solstice, Mage: Halcyon's timekeeper, day on one side and night on the
## other. Her robe and body are split down the middle, warm gold on her right
## and deep night blue on her left, with a half crown of sun rays on one side
## of the head and a crescent on the other. A small sun and a crescent moon
## float at her shoulders. Her stance shows on them: by Day the sun rides high
## and blazes while the moon sinks and dims; by Night they trade places; in
## her dual stance (Solstice) both blaze and circle her. Each spell has its
## own move (ability_anims): a throw for Sunbolt, a planted cast for Noon, a
## spin for Twilight and both arms raised for Solstice.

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


func _build() -> void:
	ability_anims = {"Q": "throw:r", "W": "plant:l", "E": "spin", "R": "raise"}
	death_style = "crumple"
	humanoid({"hip": 0.98, "hip_w": 0.11, "leg_w": 0.12, "torso_w": 0.4, "torso_h": 0.54, "torso_d": 0.25, "head_r": 0.15, "arm_w": 0.1})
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


func _pose(delta: float) -> void:
	pose_humanoid()
	var c = get_parent()
	var want_night := 1.0 if c != null and c.get("night_stance") != null and float(c.night_stance) > 0.0 else 0.0
	var want_dual := 1.0 if c != null and c.get("dual_time") != null and float(c.dual_time) > 0.0 else 0.0
	_night = move_toward(_night, want_night, delta * 3.0)
	_dual = move_toward(_dual, want_dual, delta * 3.0)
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
	_sun.position = sun_pos + Vector3(0, cast_pulse * 0.2, 0)
	_moon.position = moon_pos + Vector3(0, cast_pulse * 0.2, 0)
	_sun.rotation.z = time * 0.6
	var sun_on := maxf(1.0 - _night, _dual)
	var moon_on := maxf(_night, _dual)
	_sun.scale = Vector3.ONE * lerpf(0.7, 1.15, sun_on)
	_moon.scale = Vector3.ONE * lerpf(0.7, 1.15, moon_on)
	_sun_mat.emission_energy_multiplier = lerpf(1.2, 4.5, sun_on) + cast_pulse * 2.0
	_moon_mat.emission_energy_multiplier = lerpf(0.8, 3.6, moon_on) + cast_pulse * 2.0
	_ray_mat.emission_energy_multiplier = lerpf(0.8, 2.6, sun_on)
	_crescent_mat.emission_energy_multiplier = lerpf(0.8, 2.6, moon_on)
	_robe.rotation.x = -move_blend * 0.1
	arm_r.rotation = Vector3(-0.6 - windup_blend * 0.8 + attack_kick * 0.3, 0, -0.35)
	arm_l.rotation = Vector3(-0.6 - windup_blend * 0.3, 0, 0.35)
