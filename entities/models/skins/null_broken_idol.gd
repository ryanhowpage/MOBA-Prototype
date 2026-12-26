extends "res://entities/models/null.gd"
## Broken Idol, a skin for Null: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). The
## stone mantle is in two halves, on Null's own _tail_l and _tail_r.

const STARS := 14
static var _star_mesh: ArrayMesh

var _halo: Node3D  ## Facing +Z: the gold sunburst, then what is left of it, then a ring of light.
var _shards_l: Node3D  ## The loose slabs behind the left shoulder, later that wing.
var _shards_r: Node3D  ## The right ones.
var _mask: Node3D  ## The marble face: whole, half, then a chip of the left cheek.

var _low_stars: MultiMeshInstance3D  ## Rank 3 of the ultimate: small stars that drift around the feet.


func _build() -> void:
	super()
	_halo = pivot(Vector3(0, 0.05, -0.16), head)
	_shards_l = pivot(Vector3(0.12, 0.5, -0.17), torso)
	_shards_r = pivot(Vector3(-0.12, 0.5, -0.17), torso)
	_mask = pivot(Vector3(0, 0, 0.12), head)
	acts_recall = true
	death_style = "forward"
	lean = 0.13
	foot_lift = 0.13
	motion_style({
		"breath_rate": 1.3, "breath": 0.13, "sway_rate": 0.7, "sway": 0.13,
		"fidget": "chest", "fidget_every": 6.6, "fidget_len": 1.25,
		"bounce": 0.1, "hip_roll": 0.1, "swagger": 0.5, "nod": -0.6, "crouch": 0.0,
		"atk_lean": 0.8, "atk_twist": 0.7, "atk_follow": 6.2,
		"cast_snap": 3.6, "cast_accent": "lean", "cast_amp": 0.55,
	})


func _pose(delta: float) -> void:
	super(delta)
	_drift_stars()
	if time <= 0.0:
		return
	_mask.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.12))
	_halo.position = Vector3(0, 0.05, -0.16)
	_shards_l.position = Vector3(0.12, 0.5, -0.17)
	_shards_r.position = Vector3(-0.12, 0.5, -0.17)
	var free := (form - 1) * 0.5
	var walk := minf(stride_scale, 1.0)
	var quiet := 1.0 - ease01(maxf(maxf(windup_blend, attack_kick), cast_pulse) * 3.0)
	var wake := ease01((flourish() - 0.52) * 3.0)
	var drift := free * sin(time * 1.65)
	# A votive hand and a low blade. The gaze catches, then releases.
	var rest := quiet * (1.0 - walk)
	hips.position.x += 0.046 * rest
	leg_l.rotation.z -= 0.064 * rest
	leg_r.rotation.z -= 0.064 * rest
	_blade.rotation *= 1.0 - rest
	var weight := gait_wave(PI * 0.5)
	var drag := gait_wave(-0.85)
	var thud := pow(absf(step), 4.0) * (1.0 - free * 0.75)
	torso.rotation = torso.rotation.lerp(Vector3(
			0.025 + 0.12 * walk + 0.09 * thud - 0.06 * wake,
			-0.24 * (1.0 - walk) - step * (0.10 + free * 0.16),
			0.092 * (1.0 - walk) - weight * (0.11 - free * 0.07)), quiet)
	head.rotation = head.rotation.lerp(Vector3(-0.08 - 0.14 * walk - 0.17 * wake,
			0.32 * (1.0 - walk) - 0.55 * wake + 0.10 * drift, -0.075 + 0.06 * drift), quiet)
	_arm(arm_l, Vector3(-2.12 - 0.32 * wake + 0.09 * drift, 0.35, 0.96).lerp(
			Vector3(-0.59 - step * (0.19 + free * 0.38), 0.18, 0.36), walk), quiet)
	_arm(arm_r, Vector3(-0.26 - 0.41 * walk + step * (0.14 + free * 0.22), -0.18, -0.39), quiet)
	_tail_l.rotation = _tail_l.rotation.lerp(Vector3(0.36 * walk + 0.19 * drag, 0, 0.05 * drift), quiet)
	_tail_r.rotation = _tail_r.rotation.lerp(Vector3(0.36 * walk - 0.19 * drag, 0, -0.05 * drift), quiet)
	var fan := 0.18 * drift + 0.14 * wake + 0.22 * windup_blend - 0.31 * attack_kick
	var lag := walk * 0.36 + 0.26 * cast_env()
	_shards_l.rotation = Vector3(0.18 * drag, lag, fan + 0.17 * drag)
	_shards_r.rotation = Vector3(-0.18 * drag, -lag, -fan + 0.17 * drag)
	_halo.rotation = Vector3(0, 0, 1.52 * sin(time * 0.62) if form == 3 else 0.42 * drift)


# Each piece recoils outward, hangs, then accelerates into its socket.
func _apart(start: float, seat: float) -> float:
	return ease01((recall_t - start) / 0.46) * (1.0 - pow(clampf(1.0 + (recall_t - seat) / 0.54, 0.0, 1.0), 3.0))


func _knock(seat: float) -> float:
	var t := clampf((recall_t - seat) / 0.32, 0.0, 1.0)
	return sin(TAU * t) * (1.0 - t) * (1.0 - t)


func _recall_pose(w: float) -> void:
	if w <= 0.0 or time <= 0.0:
		return
	var left := _apart(0.0, 1.22)
	var right := _apart(0.14, 1.95)
	var crown := _apart(0.0, 2.73)
	var face := _apart(0.24, 3.56)
	var jolt := _knock(1.22) - _knock(1.95) if form > 1 else 0.0
	var hit := _knock(2.73) + _knock(3.56)
	var seal := ease01((recall_t - 3.56) / 0.88)
	var lift := ease01(1.0 - recall_left / 1.5)
	var reach := 1.0 - seal
	var shimmer := 0.065 * sin((recall_t - 4.44) * 2.4) * seal * (1.0 - lift)
	_shards_l.position += Vector3(0.39, 0.28, -0.25) * left * w
	_shards_r.position += Vector3(-0.39, 0.13, -0.31) * right * w
	_shards_l.rotation = _shards_l.rotation.lerp(Vector3(0.22, 0.55, -0.72) * left, w)
	_shards_r.rotation = _shards_r.rotation.lerp(Vector3(-0.18, -0.55, 0.72) * right, w)
	_halo.position += Vector3(-0.43, 0.52, -0.22) * crown * w
	_halo.rotation = _halo.rotation.lerp(Vector3(0.46 * crown, -0.48 * crown, 1.5 * crown + shimmer), w)
	_mask.position += Vector3(0.54, 0.22 + sin(recall_t * 3.0) * 0.09, 0.51) * face * w
	_mask.rotation = Vector3(-0.49, 0.56, -0.42) * face * w
	hips.position = hips.position.lerp(Vector3(0, hip_height + 0.78 * lift - 0.09 * absf(hit), 0), w)
	hips.rotation = hips.rotation.lerp(Vector3(-0.13, 0, 0.09) * lift, w)
	torso.rotation = torso.rotation.lerp(Vector3(0.16 * reach - 0.22 * hit, -0.18 + 0.28 * jolt, 0.19 * jolt), w)
	head.rotation = head.rotation.lerp(Vector3(-0.21 + 0.28 * hit, 0.22 + 0.33 * face, 0), w)
	_arm(arm_l, Vector3(-2.27 + 1.02 * reach, 0.32, 0.92 + 0.30 * reach), w)
	_arm(arm_r, Vector3(-0.33 + 0.48 * reach, -0.18, -0.35 - 0.43 * reach), w)
	_tail_l.rotation *= 1.0 - w
	_tail_r.rotation *= 1.0 - w
	leg_l.rotation *= 1.0 - w
	leg_r.rotation *= 1.0 - w


func _death_extra(d: float) -> void:
	super(d)
	if _low_stars != null:
		_low_stars.hide()
	var sec := d * DEATH_TIME
	var buckle := ease01(sec / 0.57)
	var fall := pow(clampf((sec - 0.32) / 0.68, 0.0, 1.0), 2.0)
	var bounce := sin(PI * clampf((sec - 1.0) / 0.16, 0.0, 1.0))
	var tuck := buckle * (1.0 - fall)
	# Fold at the waist before the weight takes the shoulders down.
	rotation.x = PI * 0.5 * fall - 0.055 * bounce
	position.y = 0.16 * fall + 0.034 * bounce
	hips.position = Vector3(0, hip_height - 0.31 * tuck - 0.51 * fall, 0)
	leg_l.rotation = Vector3(-0.86 * tuck, 0, 0.16 * buckle)
	leg_r.rotation = Vector3(-0.74 * tuck, 0, -0.23 * buckle)
	torso.rotation = Vector3(0.53 * tuck, -0.24 * (1.0 - buckle), 0.09 * (1.0 - buckle))
	head.rotation = Vector3(0.33 * tuck, 0.32 * (1.0 - buckle), 0)
	_arm(arm_l, Vector3(-0.06, 0, 0.84), buckle)
	_arm(arm_r, Vector3(-0.02, 0, -0.68), buckle)
	_tail_l.rotation *= 1.0 - buckle
	_tail_r.rotation *= 1.0 - buckle
	_shards_l.rotation = _shards_l.rotation.lerp(Vector3(0.12, -0.22, -1.15), buckle)
	_shards_r.rotation = _shards_r.rotation.lerp(Vector3(0.09, 0.22, 1.07), buckle)
	_halo.rotation = _halo.rotation.lerp(Vector3(0, 0, -0.38), buckle)

	# Cancel the head's fall in the model parent's space. The face hangs for
	# a beat, rolls skyward, then drops beside the shoulder at 1.42 seconds.
	var peel := ease01(sec / 0.42)
	var turn := ease01((sec - 0.35) / 1.07)
	var drop := clampf((sec - 0.85) / 0.57, 0.0, 1.0)
	var settle := clampf((sec - 1.42) / 0.18, 0.0, 1.0)
	var rock := sin(TAU * settle) * (1.0 - settle)
	var at := Vector3(0.43 * peel + 0.38 * turn,
			1.46 + 0.16 * peel - 1.54 * drop * drop + 0.065 * absf(rock), 0.48 + 0.28 * turn)
	var angle := Vector3(-0.15 - (PI * 0.5 - 0.15) * turn + 0.39 * rock, 0.38, 0.26 * (1.0 - turn))
	var skull := transform * hips.transform * torso.transform * head.transform
	var loose := Transform3D(Basis.from_euler(angle), at)
	_mask.transform = skull.affine_inverse() * (skull * _mask.transform).interpolate_with(loose, peel)



## Open Sky at the level the ultimate's third rank opens (18): a ring of small
## stars around the feet. Made when it is first needed, so it is never part of
## the body the mesh stands in for.
func _drift_stars() -> void:
	var owner_ := get_parent()
	var on: bool = form == 3 and owner_ != null and "level" in owner_ and int(owner_.level) >= 18
	if _low_stars == null:
		if not on:
			return
		_low_stars = MultiMeshInstance3D.new()
		_low_stars.multimesh = MultiMesh.new()
		_low_stars.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		_low_stars.multimesh.mesh = _star()
		_low_stars.multimesh.instance_count = STARS
		_low_stars.material_override = DarkRelay.glow_mat(Color("DCE6FF"), 1.8)
		_low_stars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_low_stars)
	_low_stars.visible = on
	if not on:
		return
	for i in STARS:
		var odd := RiseFx.odd(i * 3 + 2)
		var a := TAU * i / STARS + time * (0.35 + 0.25 * odd)
		var r := 0.42 + 0.34 * RiseFx.odd(i * 5 + 1)
		var at := Vector3(cos(a) * r, 0.10 + 0.22 * odd + 0.05 * sin(time * 1.4 + i), sin(a) * r)
		var size := (0.035 + 0.045 * RiseFx.odd(i * 7)) * (0.75 + 0.25 * sin(time * 2.6 + i * 1.9))
		_low_stars.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, a + time) * Basis.from_scale(Vector3.ONE * size), at))


## A little four-pointed star with some depth, one unit from the middle to a tip.
static func _star() -> ArrayMesh:
	if _star_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 8:
			var p := []
			for k in 2:
				var a := TAU * (i + k) / 8.0
				p.append(Vector3(sin(a), cos(a), 0) * (1.0 if (i + k) % 2 == 0 else 0.26))
			for z in [0.2, -0.2]:
				for v: Vector3 in ([Vector3(0, 0, z), p[0], p[1]] if z > 0.0 else [Vector3(0, 0, z), p[1], p[0]]):
					st.add_vertex(v)
		st.generate_normals()
		_star_mesh = st.commit()
	return _star_mesh
