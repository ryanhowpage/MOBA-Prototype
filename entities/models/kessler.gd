extends ChampionModel
## Kessler, Mage: a lean figure in a patched orbital suit, one oversized
## magnetic glove glowing cyan, and a ring of scrap pieces orbiting her
## torso. The ring spins faster and glows brighter with each Cascade shard.
## Each spell has its own hand-made pose:
##   Q Shrapnel Burst: the glove palm snaps out low and the scrap ring is
##                     blasted wide; the free forearm shields her visor.
##   W Scrap Field: crouches with both hands spread low, palms down, and the
##                  ring drops to the floor, flat and wide.
##   E Clear Orbit: the glove clamps to her chest and the ring cinches tight
##                  around her, spinning hard; the free hand thrown out.
##   R Kessler Syndrome: a low crouch with the glove fist punched straight
##                       up; the ring swells huge, tilts and wheels overhead.

var _ring: Node3D
var _scraps: Array[MeshInstance3D] = []
var _glove_mat: StandardMaterial3D
var _scrap_mat: StandardMaterial3D
var _spin := 0.0


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "side"
	death_side = 1.0
	humanoid({"hip": 0.88, "hip_w": 0.1, "leg_w": 0.11, "torso_w": 0.34, "torso_h": 0.46, "torso_d": 0.22, "head_r": 0.15, "arm_w": 0.08, "arm_len": 0.52})
	# Motion: lean and light, a loose shoulder swing on the walk; idle, she
	# cocks her head at the scrap ring. The glove shot knocks her back and
	# lingers; every spell kicks her back off the burst.
	motion_style({
		"breath_rate": 2.2, "breath": 0.8, "sway_rate": 1.2, "sway": 1.1,
		"fidget": "tilt", "fidget_every": 6.5, "fidget_len": 1.5, "bounce": 0.2,
		"hip_roll": 0.3, "swagger": 1.5, "nod": 0.1, "crouch": 0.05, "atk_lean": 0.1,
		"atk_twist": 0.4, "atk_recoil": 0.9, "atk_follow": 5.5, "cast_snap": 3.2,
		"cast_accent": "recoil", "cast_amp": 1.0,
	})
	# Two-tone livery in the own palette's second paint (ArtDirection.OWN).
	livery(["shoulders", "thighs", "bands"])
	# Helmet with a cyan visor slit and scorched foil patches on the suit.
	part(sphere(0.165, 12), mat_trim, Vector3(0, 0.01, 0), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.2, 0.04, 0.05), mat_core, Vector3(0, 0.02, 0.13), Vector3.ZERO, Vector3.ONE, head)
	var foil := DarkRelay.glow_mat(Color(0.75, 0.6, 0.35), 0.4)
	part(box(0.12, 0.1, 0.02), foil, Vector3(-0.08, 0.3, 0.12), Vector3(0, 0, 12), Vector3.ONE, torso)
	part(box(0.09, 0.08, 0.02), foil, Vector3(0.1, 0.15, -0.12), Vector3(0, 0, -8), Vector3.ONE, torso)
	part(box(0.34, 0.04, 0.22), mat_team, Vector3(0, 0.02, 0), Vector3.ZERO, Vector3.ONE, torso)
	# The magnetic glove on the right hand.
	_glove_mat = DarkRelay.glow_mat(Color("39D0FF"), 2.0)
	part(box(0.17, 0.15, 0.2), mat_hull, Vector3(0, -0.03, 0.03), Vector3.ZERO, Vector3.ONE, hand_r)
	part(cyl(0.06, 0.06, 0.02, 12), _glove_mat, Vector3(0, -0.03, 0.14), Vector3(90, 0, 0), Vector3.ONE, hand_r)
	# The scrap ring orbiting her torso.
	_scrap_mat = DarkRelay.glow_mat(Color(0.78, 0.84, 0.88), 0.8)
	_ring = pivot(Vector3(0, 1.15, 0), self)
	for i in 7:
		var ang := TAU * float(i) / 7.0
		var piece := part(box(0.07 + 0.03 * (i % 3), 0.05, 0.05 + 0.02 * (i % 2)), _scrap_mat if i % 2 == 0 else mat_trim,
			Vector3(cos(ang) * 0.5, 0.05 * sin(ang * 3.0), sin(ang) * 0.5), Vector3(20 * i, 35 * i, 10 * i), Vector3.ONE, _ring)
		_scraps.append(piece)


func _pose(delta: float) -> void:
	pose_humanoid()
	var champ = get_parent()
	var shards := 0
	if champ != null and "passive_stacks" in champ:
		shards = int(champ.passive_stacks)
	_spin += delta * (1.2 + 0.8 * float(shards) + cast_pulse * 3.0)
	_ring.rotation = Vector3(0.0, _spin, 0.25 * sin(time * 0.7))
	_ring.position = Vector3(0, 1.15, 0)
	_ring.scale = Vector3.ONE
	_scrap_mat.emission_energy_multiplier = 0.8 + 0.5 * float(shards) + cast_pulse * 2.0
	_glove_mat.emission_energy_multiplier = 2.0 + cast_pulse * 3.0 + attack_kick * 2.0
	arm_l.rotation = Vector3(-0.2, 0, 0.2)
	arm_r.rotation = Vector3(-0.6 - windup_blend * 0.8 - attack_kick * 0.6, 0, -0.25)
	if cast_pulse > 0.0:
		_cast_pose()
	# Cocking her head, the scrap ring tips with it.
	var f := _flourish()
	if f > 0.0:
		_ring.rotation.z += 0.3 * f
		_ring.position.y += 0.04 * f


## Strength of the motion style's idle flourish right now: 0 while moving,
## winding up, attacking or casting, or with no style.
func _flourish() -> float:
	if motion == null:
		return 0.0
	var cast_w := cast_env() if cast_pulse > 0.0 else 0.0
	return motion.fidget_env(time) * idle_weight() * (1.0 - windup_blend) * (1.0 - cast_w) * (1.0 - attack_kick)


## The ability poses, over the walk and idle. The ring hangs off the model
## itself, centered at chest height (y 1.15).
func _cast_pose() -> void:
	var t := cast_t()
	var w := cast_env()
	match cast_key:
		"Q":
			# Shrapnel Burst: the glove palm snaps out low, the ring blasts
			# wide and tips forward; her free forearm guards the visor.
			var blast := ease01(t / 0.08)
			_arm(arm_r, Vector3(-1.1, 0.0, 0.0), blast * w)
			_arm(arm_l, Vector3(-2.0, 0.0, -0.75), blast * w)
			torso.rotation.x += 0.2 * blast * w
			torso.rotation.y += 0.25 * blast * w
			head.rotation.x += 0.15 * blast * w
			leg_r.rotation.x -= 0.3 * w
			leg_l.rotation.x += 0.2 * w
			_ring.rotation.x = 0.45 * blast * w
			_ring.position.z = 0.25 * blast * w
			_ring.scale = Vector3.ONE * (1.0 + 1.4 * blast * w)
			_glove_mat.emission_energy_multiplier += 4.0 * blast * w
		"W":
			# Scrap Field: crouches with both hands spread low, palms down;
			# the ring drops to the floor in front of her, flat and wide.
			var down := ease01(t / 0.12)
			hips.position.y -= 0.2 * down * w
			torso.rotation.x += 0.4 * down * w
			head.rotation.x += 0.2 * down * w
			leg_l.rotation.x -= 0.45 * down * w
			leg_r.rotation.x += 0.3 * down * w
			_arm(arm_l, Vector3(-0.75, 0.0, 0.85), down * w)
			_arm(arm_r, Vector3(-0.75, 0.0, -0.85), down * w)
			_ring.rotation.z = lerpf(_ring.rotation.z, 0.0, down * w)
			_ring.position = _ring.position.lerp(Vector3(0.0, 0.12, 0.35), down * w)
			_ring.scale = Vector3.ONE * (1.0 + 1.0 * down * w)
		"E":
			# Clear Orbit: the glove clamps flat to her chest, the ring cinches
			# tight around her and spins hard; the free hand thrown out wide.
			var grip := ease01(t / 0.1)
			_arm(arm_r, Vector3(-1.35, 0.0, 0.85), grip * w)
			_arm(arm_l, Vector3(-0.35, 0.0, 1.4), grip * w)
			torso.rotation.x -= 0.12 * grip * w
			torso.rotation.y -= 0.2 * grip * w
			head.rotation.y += 0.45 * grip * w
			_ring.rotation.y += TAU * ease01(t * 1.6) * w
			_ring.rotation.z = lerpf(_ring.rotation.z, 0.0, grip * w)
			_ring.position.y -= 0.12 * grip * w
			_ring.scale = Vector3.ONE * (1.0 - 0.3 * grip * w)
			_scrap_mat.emission_energy_multiplier += 3.0 * grip * w
			_glove_mat.emission_energy_multiplier += 2.0 * grip * w
		"R":
			# Kessler Syndrome: drops into a low crouch and punches the glove
			# straight up; the ring swells huge, tilts and wheels overhead,
			# shaking with the cascade.
			var punch := ease01(t / 0.1)
			var shake := sin(time * 40.0) * 0.04 * punch
			hips.position.y -= 0.22 * punch * w
			leg_l.rotation.x -= 0.5 * punch * w
			leg_r.rotation.x += 0.4 * punch * w
			leg_l.rotation.z = 0.15 * punch * w
			leg_r.rotation.z = -0.15 * punch * w
			torso.rotation.x -= 0.1 * punch * w
			torso.rotation.z += (0.12 + shake) * punch * w
			head.rotation.x -= 0.5 * punch * w
			_arm(arm_r, Vector3(-3.05, 0.0, 0.1), punch * w)
			_arm(arm_l, Vector3(0.45, 0.0, 0.6), punch * w)
			_ring.position = _ring.position.lerp(Vector3(-0.15, 2.05, 0.0), punch * w)
			_ring.rotation.x = (0.55 + shake * 3.0) * punch * w
			_ring.rotation.y += TAU * 0.75 * ease01(t * 1.4) * w
			_ring.scale = Vector3.ONE * (1.0 + 2.0 * punch * w)
			_scrap_mat.emission_energy_multiplier += 4.0 * punch * w
			_glove_mat.emission_energy_multiplier += 6.0 * punch * w


func _death_extra(d: float) -> void:
	# The ring scatters and falls; the glove fades.
	_ring.scale = Vector3.ONE * (1.0 + d * 1.5)
	_ring.position.y = maxf(0.1, 1.15 - d * 1.1)
