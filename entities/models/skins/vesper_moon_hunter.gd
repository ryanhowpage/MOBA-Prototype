extends "res://entities/models/vesper.gd"
## Moon Hunter (Flagship): Vesper with a bow round her cannon and a moon at her
## back. Pivots of its own, for the animators (_pose_bow, _pose_moon and the cape
## in _pose() move them already; build on that or replace it):
##   _moon    the moon, behind her shoulders. It leans back, so the game camera
##            sees its face and it doesn't stand in front of her from behind.
##   _nock    where the bowstring is held, on the cannon. Sliding it back along
##            the barrel (-Z) draws the bow; the string follows.
##   _limb_l  the bow's two blades, turning where they leave the clamp on the
##   _limb_r  barrel (rotation.y): they flex as the string comes back.
##   _cape    the cape, from under the mantle.
##   _shards  the ring of moon shards round the moon, from ultimate rank 3 on.

const MOON_AT := Vector3(0, 1.0, -0.56)
const MOON_LEAN := -0.36
const CAPE_AT := Vector3(0, 0.625, -0.205)
const LIMB_AT := Vector3(0.09, 0, 1.17)
const NOCK_AT := Vector3(0, 0.075, 0.42)
## How far the string comes back at full draw (m).
const DRAW := 0.27
const FLEX := 0.17
## The level the ultimate can reach rank 3 at.
const SHARDS_LEVEL := 18

var _moon: Node3D
var _nock: Node3D
var _limb_l: Node3D
var _limb_r: Node3D
var _cape: Node3D
var _shards: Node3D
var _moon_mat: ShaderMaterial
var _pull := 0.0
var _shard_size := 0.0


func _build() -> void:
	super()
	_moon_mat = ShaderMaterial.new()
	_moon_mat.shader = preload("res://visuals/skins/moon_hunter_moon.gdshader")
	_moon = pivot(MOON_AT, torso)
	_moon.rotation.x = MOON_LEAN
	_nock = pivot(NOCK_AT, _gun)
	_shards = pivot(Vector3.ZERO, _moon)
	_limb_l = pivot(LIMB_AT, _gun)
	_limb_r = pivot(LIMB_AT * Vector3(-1, 1, 1), _gun)
	_cape = pivot(CAPE_AT, torso)
	acts_recall = true
	death_style = "kneel"
	stride = 0.53
	foot_lift = 0.14
	motion_style({
		"breath_rate": 1.55, "breath": 0.8, "sway_rate": 0.83, "sway": 0.45,
		"fidget": "tilt", "fidget_every": 7.2, "fidget_len": 1.2,
		"bounce": 0.16, "swagger": 0.38, "nod": -0.4, "crouch": 0.54,
		"atk_recoil": 1.0, "atk_follow": 2.6,
		"cast_snap": 1.8, "cast_accent": "recoil", "cast_amp": 0.8,
	})


func _pose(delta: float) -> void:
	super(delta)
	_pose_bow()
	_cape.rotation = _scarf.rotation
	if time > 0.0:
		var action := maxf(windup_blend, attack_kick)
		if cast_pulse > 0.0:
			action = maxf(action, cast_env())
		_hunt(1.0 - ease01(action * 2.8))
	_pose_moon(delta)


## Rise out of the gunner's brace between shots. Keep the shared planted
## stride, with a staggered stance only when the boots come to rest.
func _hunt(w: float) -> void:
	if w <= 0.0:
		return
	var run := minf(stride_scale, 1.0)
	var rest := 1.0 - run
	var phase := fposmod(time, 5.6)
	var listen := ease01((phase - 0.65) / 0.36) - ease01((phase - 2.3) / 0.85)
	var draw := flourish() * (1.0 - ease01((flourish_t() - 0.57) / 0.08))
	var breath := sin(time * 1.55)
	var step := gait_wave(-0.5)
	hips.position.y = lerpf(hips.position.y, gait_hip() - 0.022 * rest, w)
	hips.position.z -= 0.055 * rest * w
	hips.position.x -= 0.043 * rest * w
	leg_l.rotation.x = lerpf(leg_l.rotation.x, leg_pose().x - 0.24 * rest, w)
	leg_r.rotation.x = lerpf(leg_r.rotation.x, leg_pose(PI).x + 0.16 * rest, w)
	_knee_l.rotation.x *= 1.0 - w
	_knee_r.rotation.x *= 1.0 - w
	_foot_r.rotation.x *= 1.0 - w
	torso.rotation.x = lerpf(torso.rotation.x, 0.07 + 0.25 * run + 0.025 * breath, w)
	torso.rotation.y += w * (rest * (-0.32 + 0.19 * listen) - 0.21 * draw)
	head.rotation += w * Vector3(-0.21 * run - 0.1 * listen * rest,
			rest * (0.14 + 0.72 * listen) - 0.06 * step, -0.16 * rest * listen)
	_gun.position = _gun.position.lerp(Vector3(-0.14, 0.39 + 0.035 * breath + 0.12 * draw, 0.23), w)
	_gun.rotation = _gun.rotation.lerp(Vector3(0.21 - 0.52 * run - 0.2 * draw,
			1.02 - 0.67 * run + 0.045 * step, -0.42 + 0.2 * run), w)
	_bipod.rotation.x = lerpf(_bipod.rotation.x, -1.45, w)
	_cape.rotation += w * Vector3(0.42 * run + 0.08 * breath, 0.18 * step, 0.12 * gait_wave(-1.3))
	hold_gun()
	if draw > 0.0:
		_nock.position.z -= DRAW * 0.49 * draw * w
		_limb_l.rotation.y += FLEX * 0.49 * draw * w
		_limb_r.rotation.y -= FLEX * 0.49 * draw * w
		_hold(arm_l, 1.0, _nock.position, REACH_L, w * draw)


## The string comes back with the wind-up and snaps home on the release.
func _pose_bow() -> void:
	_pull = windup_blend * (1.0 - ease01(attack_kick))
	if cast_pulse > 0.0:
		var t := cast_t()
		match cast_key:
			"Q":
				_pull = 1.0 - ease01((t - 0.03) / 0.08) if t < 0.2 else 0.0
			"E":
				# Plucked again and again while she is up.
				_pull = 0.55 * absf(sin(t * 17.0)) * cast_env()
			"R":
				_pull = ease01(t / 0.1) * (1.0 - ease01((t - 0.115) / 0.05))
	# It shivers after it is let go.
	var ring := 0.05 * sin(time * 90.0) * attack_kick * attack_kick
	_nock.position = NOCK_AT + Vector3(0, 0, -DRAW * _pull + ring)
	var flex := FLEX * _pull - ring * 0.6
	_limb_l.rotation.y = flex
	_limb_r.rotation.y = -flex


## The moon hangs still in the air while she leans, and lines up behind the
## barrel for the ultimate.
func _pose_moon(delta: float) -> void:
	var lean := Vector3(MOON_LEAN - 0.7 * torso.rotation.x, -0.6 * torso.rotation.y, -torso.rotation.z)
	var spot := MOON_AT + Vector3(0, 0.02 * sin(time * 1.1), -0.10 * move_blend)
	var glow := 1.0 + 0.06 * sin(time * 1.6) + 0.35 * attack_kick
	if cast_pulse > 0.0 and cast_key == "R":
		var t := cast_t()
		var line := ease01((t - 0.2) / 0.3) * cast_env()
		lean.x = lerpf(lean.x, _gun.rotation.x, line)
		lean.y = lerpf(lean.y, _gun.rotation.y, line)
		spot = spot.lerp(Vector3(_gun.position.x, 0.72, MOON_AT.z - 0.02), line)
		glow += 0.9 * ease01(t / 0.12) * cast_env()
	_moon.position = spot
	_moon.rotation = lean
	_moon.scale = Vector3.ONE
	_moon_mat.set_shader_parameter("power", glow)
	var unit := get_parent()
	var full := unit != null and int(unit.get("level") if unit.get("level") != null else 0) >= SHARDS_LEVEL and form >= 3
	_shard_size = move_toward(_shard_size, 1.0 if full else 0.0, delta * 1.5)
	_shards.rotation.z = fmod(time * 0.35, TAU)
	# Full size at rest: the mesh is made in that pose.
	_shards.scale = Vector3.ONE * (maxf(_shard_size, 0.001) if time > 0.0 else 1.0)


## The moon sets: it sinks behind her as she goes down, and its light goes out.
func _death_extra(d: float) -> void:
	# Right knee strikes first. The other boot stays forward as she
	# bows over the weapon, which remains in both hands.
	var drop := ease01((d - 0.06) / 0.42)
	var bow := ease01((d - 0.38) / 0.46)
	var impact := sin(PI * ease01((d - 0.4) / 0.21))
	position.y = 0.0
	rotation.x = 0.0
	hips.position = Vector3(-0.04 * (1.0 - drop), 0.88 - 0.025 * impact, 0)
	hips.rotation = Vector3.ZERO
	leg_l.rotation = Vector3(-0.24, 0, 0)
	leg_r.rotation = Vector3(0.16, 0, 0)
	_fold(drop)
	torso.rotation = Vector3(0.07 + 0.18 * drop + 0.49 * bow + 0.12 * impact, -0.32, -0.12 * bow)
	head.rotation = Vector3(0.52 * bow - 0.18 * impact, 0.14 * (1.0 - bow), 0)
	_gun.position = Vector3(-0.14, 0.39 - 0.19 * bow, 0.23)
	_gun.rotation = Vector3(0.21 - 0.34 * bow, 1.02 + 0.39 * bow, -0.42 - 0.6 * bow)
	hold_gun()
	_bipod.rotation.x = -1.45
	_shards.rotation.z = 0.46 * ease01(d / 0.8)
	_limb_l.rotation.y = 0.0
	_limb_r.rotation.y = 0.0
	var ground := Transform3D(Basis(Vector3.UP, rotation.y), Vector3(position.x, 0.0, position.z))
	var set_ := ease01((d - 0.05) / 0.75)
	var from := transform * hips.transform * torso.transform
	# Upright behind where she stood, whatever the body does.
	var hang := ground * Transform3D(Basis(Vector3.RIGHT, MOON_LEAN), Vector3(0, lerpf(1.75, -0.75, set_), -0.62))
	_moon.transform = from.affine_inverse() * hang
	_moon_mat.set_shader_parameter("power", 1.0 - 0.75 * set_)
	_nock.position = NOCK_AT
	_cape.rotation = Vector3(0.32 * impact - 0.52 * bow, 0, -0.18 * drop)


func _recall_pose(w: float) -> void:
	if not props.has("stag"):
		return
	var stag: Node3D = props["stag"]
	var neck: MeshInstance3D = props["stag/neck"]
	var t := recall_t
	var appear := ease01((t - 0.48) / 0.55)
	stag.visible = w * appear > 0.0
	neck.material_override.set_shader_parameter("show", w * appear)
	if w <= 0.0:
		return
	# The mine at her feet comes along.
	_mine.scale *= maxf(1.0 - w, 0.01)
	var call := ease01(t / 0.32) - ease01((t - 0.88) / 0.43)
	var arrive := ease01((t - 0.55) / 1.54)
	var dip := ease01((t - 1.46) / 0.55) - ease01((t - 2.67) / 0.67)
	var vault := ease01((t - 2.05) / 0.93)
	var over := sin(PI * vault)
	var seated := ease01((t - 2.51) / 0.46)
	var ride := ease01((t - 2.9) / 0.86)
	var gather := ease01((1.5 - recall_left) / 0.34)
	var leap := ease01((1.17 - recall_left) / 0.52)
	var flight := ease01((1.19 - recall_left) / 1.19)
	var beat := (1.17 - recall_left) * 12.0
	var breath := sin(3.1 * t) * ride * (1.0 - gather)
	var paw := sin(PI * ease01(fposmod(maxf(0.0, t - 3.4), 1.85) / 0.73)) * (1.0 - gather)
	var approach := sin(PI * arrive)
	var trot := sin(arrive * TAU * 1.6) * approach
	var height := 0.025 * absf(trot) - 0.07 * dip - 0.075 * (gather - leap)
	height += 0.51 * leap + 0.36 * flight + 0.065 * sin(beat) * leap
	stag.position = Vector3(-0.59 + 0.59 * ride - 0.39 * flight, height, -1.0 + 1.0 * arrive + 0.29 * flight)
	stag.rotation = Vector3(-0.28 * leap * (1.0 - flight) + 0.045 * breath,
			0.24 * approach - 0.63 * ride, 0)
	neck.rotation = Vector3(0.62 * dip + 0.1 * breath + 0.2 * gather - 0.15 * leap, 0.24 * paw, 0)
	props["stag/leg_fl"].rotation.x = 0.33 * trot - 0.55 * paw - leap * (0.46 + 0.62 * cos(beat))
	props["stag/leg_fr"].rotation.x = -0.33 * trot - leap * (0.4 + 0.65 * cos(beat - 0.83))
	props["stag/leg_bl"].rotation.x = -0.29 * trot + leap * (0.42 + 0.68 * cos(beat - 1.16))
	props["stag/leg_br"].rotation.x = 0.29 * trot + leap * (0.47 + 0.61 * cos(beat - 1.87))

	# Spring from the near boot, carrying the far leg high over the rump.
	var saddle := stag.transform * Vector3(0, 1.24 + 0.025 * breath, -0.1)
	var crouch := ease01((t - 1.73) / 0.31) * (1.0 - vault)
	var seat := Vector3(0, 0.88 - 0.11 * crouch, 0).lerp(saddle, vault)
	seat.y += 0.54 * over
	hips.position = hips.position.lerp(seat, w)
	hips.rotation.y = lerpf(hips.rotation.y, stag.rotation.y * vault, w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-0.42 * crouch - 0.84 * vault, 0, 0.55 * vault), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(0.85 * over - 0.84 * vault, 0, -1.42 * over - 0.55 * vault), w)
	_knee_l.rotation.x = lerpf(_knee_l.rotation.x, 0.79 * crouch + 1.18 * vault, w)
	_knee_r.rotation.x = lerpf(_knee_r.rotation.x, 0.86 * over + 1.18 * vault, w)
	torso.rotation = torso.rotation.lerp(Vector3(-0.12 * call + 0.4 * crouch + 0.32 * over + 0.13 * seated + 0.32 * gather,
			-0.28 * dip + 0.16 * seated, 0.22 * over), w)
	head.rotation = head.rotation.lerp(Vector3(-0.22 * call - 0.18 * gather, -0.66 * (1.0 - vault), 0.1 * call), w)
	_gun.position = _gun.position.lerp(Vector3(-0.16, 0.41, 0.24), w)
	_gun.rotation = _gun.rotation.lerp(Vector3(0.12 - 0.44 * gather - 0.33 * crouch, 1.19 + 0.22 * vault, -0.81), w)
	hold_gun()
	# The open hand comes up to the mask while the stock stays in her right.
	var whistle := head.transform * Vector3(0.02, -0.12, 0.18)
	var toward := whistle - SHOULDER
	arm_l.position = arm_l.position.lerp(SHOULDER + toward.normalized() * clampf(toward.length() - REACH_L, -SHOULDER_GIVE, SHOULDER_GIVE), call * w)
	reach_for(arm_l, whistle, call * w)
	_cape.rotation.x += (0.57 * over + 0.24 * seated + 0.63 * leap + 0.09 * breath) * w
	_cape.rotation.z += (0.51 * over + 0.16 * sin(beat - 0.6) * leap) * w
