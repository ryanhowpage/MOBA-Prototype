extends ChampionModel
## Comet, Engage: no body at all, just the comet. A floating nucleus of dark
## rock-ice under a white frost crust, split by glowing cyan cracks, pouring
## a glowing coma cone and dragging a long tail of ice chunks and light streamers
## that streams out harder the faster he flies. Two loose ice shards orbit the
## nucleus and do the punching. A thin team-lit band rings the nucleus. Own
## palette and a frost-crackle surface (ArtDirection.OWN / SURFACE).
## Each spell has its own move:
##   Q Ice Shard: the nucleus rears back, then the front shard is fired
##                straight ahead while the tail whips the other way.
##   W Coma Shell: the tail curls up and over the nucleus like a shell, the
##                 coma swells and the shards tuck in close.
##   E Tail Spin: a full spin on the spot, the tail laid flat and dragged
##                round in a wide sweep.
##   R Long Burn: pitched head-first, the tail stretched long behind, the
##                cracks blazing.

const HOVER := 1.1
const TAIL_SEGS := 9

var _core: Node3D
var _spin: Node3D
var _tail: Node3D
## The old tow chain frozen into his left side: turn it to swing it.
var _tow: Node3D
var _tail_bits: Array[Node3D] = []
var _streamers: Array[MeshInstance3D] = []
var _coma: MeshInstance3D
var _shards: Array[Node3D] = []
var _shard_mat: StandardMaterial3D
var _orbit := 0.0
var _crack_mat: StandardMaterial3D
## Portraits frame the whole comet, tail included (tools/champion_portraits).
var portrait_span := 1.9


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "power_down"
	var crust := paint2()
	var ice := glass_mat(Color(0.8, 0.96, 1.0), 0.55, 0.5)
	var accent := ArtDirection.accent(voyager_id)
	_core = pivot(Vector3(0, HOVER, 0))
	_spin = pivot(Vector3.ZERO, _core)
	# A drifting nucleus: slow, deep heaves and a wide lazy roll in the
	# air, pitching hard into flight, the core pulsing now and then like a
	# heartbeat. Shard punches rock it back; every spell leans it in.
	motion_body = _core
	motion_style({
		"breath_rate": 1.8, "breath": 2.0, "sway_rate": 0.7, "sway": 1.9,
		"fidget": "pulse", "fidget_every": 9.5, "fidget_len": 2.0,
		"hip_roll": 0.1, "crouch": 0.6, "tilt": 0.3,
		"atk_lean": 0.4, "atk_recoil": 0.3, "atk_follow": 4.8,
		"cast_snap": 2.0, "cast_accent": "lean", "cast_amp": 1.6,
	})
	# The nucleus: lumpy dark rock-ice, frost crust on its leading face.
	part(sphere(0.36, 18), mat_hull, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.92, 1.05), _spin)
	part(sphere(0.24, 14), mat_hull, Vector3(0.2, 0.12, -0.12), Vector3.ZERO, Vector3(1.0, 0.85, 1.1), _spin)
	part(sphere(0.22, 14), mat_hull, Vector3(-0.18, -0.12, -0.08), Vector3.ZERO, Vector3(1.1, 0.9, 1.0), _spin)
	part(sphere(0.24, 16), crust, Vector3(0.06, 0.14, 0.12), Vector3.ZERO, Vector3(1.0, 0.7, 0.8), _spin)
	part(sphere(0.16, 12), crust, Vector3(-0.2, 0.2, 0.02), Vector3.ZERO, Vector3(1.0, 0.7, 1.0), _spin)
	part(sphere(0.13, 10), crust, Vector3(0.24, -0.16, 0.1), Vector3.ZERO, Vector3(1.0, 0.8, 1.0), _spin)
	# Glowing cracks through the crust, brightest across the front.
	_crack_mat = DarkRelay.glow_mat(accent.lerp(Color.WHITE, 0.3), 2.0)
	part(box(0.36, 0.03, 0.04), _crack_mat, Vector3(0.0, 0.04, 0.33), Vector3(0, 0, -12), Vector3.ONE, _spin)
	part(box(0.03, 0.22, 0.04), _crack_mat, Vector3(0.1, -0.06, 0.32), Vector3(0, 0, 18), Vector3.ONE, _spin)
	part(box(0.18, 0.03, 0.04), _crack_mat, Vector3(-0.15, -0.1, 0.29), Vector3(0, -20, 22), Vector3.ONE, _spin)
	part(box(0.03, 0.2, 0.04), _crack_mat, Vector3(0.3, 0.06, 0.12), Vector3(0, 70, -10), Vector3.ONE, _spin)
	# Team-lit band round the nucleus.
	part(torus(0.39, 0.42, 32), mat_team, Vector3(0, -0.04, 0), Vector3(8, 0, -6), Vector3(1, 0.6, 1), _spin)
	_tow = pivot(Vector3(0.29, -0.2, 0.02), _spin)
	# The coma: a glowing haze cone pouring back off the nucleus, under the
	# ice tail. ModelFx draws it and the streamers now, but the sculpted mesh
	# is matched against the list of parts.
	var coma_mat := ShaderMaterial.new()
	coma_mat.shader = _coma_shader()
	coma_mat.set_shader_parameter("tint", accent)
	var cone := cyl(0.5, 0.3, 1.7, 16)
	cone.cap_top = false
	cone.cap_bottom = false
	_coma = part(cone, coma_mat, Vector3(0, 0.02, -0.9), Vector3(-90, 0, 0), Vector3.ONE, _core)
	# The tail: ice chunks shrinking away behind, each trailing a streamer.
	_tail = pivot(Vector3(0, 0.04, -0.3), _core)
	var link := _tail
	# Tail chunks glow faintly (lit from the nucleus) so they stay loose ice
	# and are never blended into one body.
	var lit_ice := DarkRelay.glow_mat(Color(0.85, 0.96, 1.0), 0.45)
	var streak := DarkRelay.glow_mat(accent, 1.3)
	streak.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	streak.albedo_color.a = 0.55
	for i in TAIL_SEGS:
		var r := 0.15 - i * 0.012
		var seg := pivot(Vector3(0, 0, -0.2 if i > 0 else 0.0), link)
		_tail_bits.append(seg)
		var chunk_mat: Material = lit_ice if i % 2 == 0 else ice
		part(sphere(r, 10), chunk_mat, Vector3(0.08 * sin(i * 2.1), 0.07 * cos(i * 1.7), -0.05), Vector3(0, i * 37.0, i * 21.0), Vector3(0.8, 0.7, 1.15), seg)
		var st := part(cyl(r * 0.55, 0.0, 0.42, 6), streak, Vector3(0, 0, -0.22), Vector3(-90, 0, 0), Vector3.ONE, seg)
		_streamers.append(st)
		link = seg
	# Two loose ice shards orbiting the nucleus: the fists.
	_shard_mat = DarkRelay.glow_mat(accent, 1.1)
	for side in [-1.0, 1.0]:
		var sh := pivot(Vector3(0.52 * side, -0.04, 0.12), _core)
		part(prism(0.15, 0.28, 0.15), crust, Vector3.ZERO, Vector3(90, 0, 25 * side), Vector3.ONE, sh)
		part(prism(0.08, 0.16, 0.08), _shard_mat, Vector3(0, 0, 0.09), Vector3(90, 0, 25 * side), Vector3.ONE, sh)
		_shards.append(sh)
	hand_l = _shards[1]
	hand_r = _shards[0]
	# The nucleus stands in for a head (portrait framing, height checks).
	head = _spin


## Brake hard, sling the ice around the nucleus and fan out into a frozen wake.
func _entrance_pose(w: float) -> void:
	var t := entrance_t
	var bank := ease01((t - 0.11) / 0.41)
	var whip := sin(PI * ease01((t - 0.14) / 0.46))
	var drift := sin((t - 0.52) * 5.4) * bank
	_core.position += Vector3(0.14 * bank - 0.2 * whip, -0.24 + 0.29 * bank + 0.045 * drift, 0.08 * whip) * w
	_core.rotation.z += (0.49 - 0.76 * bank + 0.06 * drift) * w
	_spin.rotation.z -= (0.86 * bank + 0.24 * whip) * w
	_tow.rotation.z += (0.94 * sin(PI * ease01((t - 0.28) / 0.56)) - 0.34 * bank) * w
	var trail := ease01((t - 0.21) / 0.4)
	_tail.rotation = _tail.rotation.lerp(Vector3(0.12 + 0.39 * trail,
			-0.64 + 1.62 * trail + 0.12 * drift, 0.0), w)
	for i in _tail_bits.size():
		var lag := ease01((t - 0.22 - 0.042 * i) / 0.39)
		_tail_bits[i].rotation.y = lerpf(_tail_bits[i].rotation.y, 0.48 * (lag - trail)
				+ 0.045 * sin(6.0 * t - 0.7 * i), w)
	# One revolution in the portrait plane, then hold opposite corners.
	var angle := (TAU + 0.78) * bank + 0.07 * drift
	for i in _shards.size():
		var side := -1.0 if i == 0 else 1.0
		var radius := 0.48 + 0.22 * bank + 0.1 * whip
		var target := Vector3(cos(angle) * side * radius, sin(angle) * side * radius, 0.15)
		_shards[i].position = _shards[i].position.lerp(target, w)
		_shards[i].rotation.z += side * (0.82 * bank + 0.6 * whip) * w


func _pose(_delta: float) -> void:
	var still := idle_weight()
	var stream := move_blend
	# Keep the exported rest pose, then ease into the long hauling rhythm.
	var live := ease01(time / 0.4)
	var bank := sin(time * 2.35) * stream
	var pulse := flourish() * sin(TAU * 3.0 * flourish_t()) * live
	var pull := windup_blend * (1.0 - ease01(attack_kick * 3.0))
	var punch := ease01(attack_kick * 1.45)
	var follow := sin(PI * attack_kick)
	_orbit = time * 1.4
	_core.position = Vector3(0.09 * bank, HOVER + sin(time * 2.0) * 0.05 * (0.4 + still), 0)
	_core.position += Vector3(0.065 * pull - 0.09 * punch, 0.05 * pull, 0.13 * punch - 0.09 * pull)
	_core.rotation = Vector3(0.29 * stream - 0.16 * pull + 0.17 * punch,
			0.13 * bank + 0.22 * pull - 0.25 * punch, 0.05 * sin(time * 1.3) * still - 0.36 * bank)
	_spin.rotation = Vector3(0.09 * pulse, sin(time * 0.7) * 0.25, sin(time * 0.9) * 0.08 + 0.2 * follow)
	# The broken chain trails the bank and swings through after the hit.
	_tow.rotation = Vector3(0.18 * sin(time * 2.0) - 0.55 * stream + 0.4 * follow,
			0.35 * sin(time * 2.35 - 0.7) * stream, 0.21 * sin(time * 1.35) + 0.28 * pulse)
	_tail.rotation = Vector3(0.14 - stream * 0.2 + 0.16 * pull - 0.12 * follow,
			sin(time * 1.6) * 0.3 * (1.0 - stream * 0.6) - 0.22 * bank + 0.32 * follow, 0)
	if time > 0.0:
		_tail.position = Vector3(0, 0.04, -0.3)
	_tail.scale = Vector3(1, 1, 1.0 + 0.12 * stream - 0.12 * pull + 0.12 * punch)
	for i in _tail_bits.size():
		var seg: Node3D = _tail_bits[i]
		seg.rotation = Vector3(0.025 * (1.0 - stream) - 0.01 * stream, sin(time * 3.0 - i * 0.55) * (0.08 + 0.03 * i) * (1.0 - stream * 0.5), 0)
		seg.position = Vector3(0, 0, -0.2 if i > 0 else 0.0)
	# The shards drift in slow orbits. The right one jabs on attacks.
	for k in _shards.size():
		var side := -1.0 if k == 0 else 1.0
		var a := _orbit + k * PI
		_shards[k].position = Vector3(0.52 * side + sin(a) * 0.05, -0.04 + cos(a * 1.3) * 0.08, 0.12 + sin(a * 0.8) * 0.06)
		_shards[k].rotation = Vector3(0, 0, sin(a) * 0.3)
		_shards[k].position += Vector3(side * (0.08 * pulse + 0.065 * stream), 0.11 * side * bank, -0.16 * stream)
	_shards[0].position += Vector3(-0.24, 0.14, -0.26) * pull + Vector3(0.38, 0.06, 0.78) * punch
	_shards[0].rotation.y = -0.4 * pull + 0.45 * punch
	_shards[1].position += Vector3(0.15 * follow, 0, -0.24 * punch)
	_shard_mat.emission_energy_multiplier = 1.1 + windup_blend * 3.0 + attack_kick * 3.0
	var glow := 2.0 + sin(time * 4.0) * 0.3
	var t := cast_t()
	var w := cast_env()
	match cast_key if cast_pulse > 0.0 else "":
		"Q":
			# Ice Shard: rear back, then fire the right shard straight ahead
			# while the tail whips the other way.
			var cock := ease01(t / 0.07)
			var shot := ease01((t - 0.06) / 0.12)
			var snap := sin(PI * t) * w
			_core.rotation.x += (-0.38 * cock + 0.52 * shot) * w
			_core.rotation.z += 0.26 * snap
			_core.position.z += (-0.14 * cock + 0.23 * shot) * w
			_shards[0].position += Vector3(0.36 * shot, 0.16 * snap, (1.52 - 0.44 * t) * shot - 0.2 * cock) * w
			_tail.rotation.y -= 0.82 * snap
			_tow.rotation.x += 0.65 * snap
			glow += 3.0 * ease01((t - 0.04) / 0.06) * w
		"W":
			# Coma Shell: the tail curls up and over like a shell and both
			# shards tuck in.
			var curl := ease01(t / 0.17) * w
			_tail.rotation.x = lerpf(_tail.rotation.x, 1.23, curl)
			_tail.rotation.y = lerpf(_tail.rotation.y, 0.42 * cos(PI * t), curl)
			for seg in _tail_bits:
				seg.rotation = seg.rotation.lerp(Vector3(0.36, 0.04, 0), curl)
			for sh in _shards:
				sh.position = sh.position.lerp(sh.position * Vector3(0.78, 1.0, 0.6), curl)
				sh.position.y += 0.18 * curl
			_core.position.y -= 0.1 * curl
			_spin.rotation.z += 0.35 * sin(TAU * t) * curl
			glow += 2.0 * w
		"E":
			if time > 0.0:
				_tail_swing(t * cast_len)
		"R":
			# Long Burn: pitched head-first, tail stretched long behind, the
			# cracks blazing.
			var go := ease01(t / 0.16)
			var burn := go * w
			var roll := sin(TAU * t) * burn
			_core.rotation.x += (0.48 - 0.12 * t) * burn
			_core.rotation.z -= 0.62 * roll
			_core.position += Vector3(0.16 * roll, -0.18 * burn, 0.31 * burn)
			_tail.rotation.x = lerpf(_tail.rotation.x, -0.17, burn)
			_tail.rotation.y = lerpf(_tail.rotation.y, 0.24 * sin(TAU * t - 0.7), burn)
			_tail.scale.z += 0.76 * burn
			_tow.rotation.x -= 0.95 * burn
			for sh in _shards:
				sh.position = sh.position.lerp(Vector3(sh.position.x * (1.35 - 0.5 * t), 0.0, -0.42), burn)
			glow += 5.0 * w
	# Pulse flourish: the cracks beat bright in time with the swelling.
	glow += 2.5 * maxf(0.0, sin(TAU * 3.0 * (motion.fidget_t(time) if motion != null else 0.0))) * (motion.fidget_env(time) if motion != null else 0.0) * idle_weight() * (1.0 - minf(cast_pulse * 3.0, 1.0)) * (1.0 - windup_blend)
	if not dying:
		_crack_mat.emission_energy_multiplier = minf(glow, 7.0) * (0.25 if stunned else 1.0)
	if stunned:
		_spin.rotation.z += sin(time * 9.0) * 0.2


## The tail rests along -Z. Lead with the nucleus, then sweep the loose
## links from one edge of the aimed cone to the other in the horizontal plane.
func _tail_swing(seconds: float) -> void:
	var side := -1.0 if cast_yaw < 0.0 else 1.0
	var load_up := ease01(seconds / 0.07)
	var arc := ease01((seconds - 0.06) / 0.20)
	var release := ease01((seconds - 0.27) / 0.14)
	var weight := load_up * (1.0 - release)
	var whip := sin(PI * arc)
	var bank := side * (0.3 - 0.62 * arc) * weight
	_core.rotation.z += bank
	_core.rotation.y += 0.48 * bank
	_core.position.y += 0.11 * whip
	_tow.rotation.z -= 1.3 * bank
	# Movement keeps the dive through Long Burn and eases out after the dash.
	var dive := move_blend * weight
	_core.rotation.x += 0.28 * dive
	_core.position.z += 0.26 * dive
	_tow.rotation.x -= 0.9 * dive
	var yaw := cast_yaw - side * PI * (0.5 + arc)
	# Choose the return path from the cast direction once. Slerping directly
	# to a moving rest pose can reverse direction near a half turn.
	var rest_yaw := -side * TAU if absf(cast_yaw) < PI * 0.25 else 0.0
	var sweep_yaw := yaw * weight + rest_yaw * release
	var fold := sin(PI * release)
	var level := _core.basis.inverse().get_rotation_quaternion()
	var rest := _tail.quaternion.slerp(Quaternion.IDENTITY, weight)
	_tail.quaternion = Quaternion.IDENTITY.slerp(level, weight) * Quaternion(Vector3.UP, sweep_yaw) * rest
	_tail.position = _tail.position.lerp(Vector3.UP * 0.04 - _tail.basis.z.normalized() * 0.3, weight)
	_tail.scale.z += 0.32 * weight + 0.16 * whip - 0.35 * fold
	for i in _tail_bits.size():
		var lag := ease01((seconds - 0.26 - 0.006 * i) / 0.12)
		var curl := side * (0.105 * whip - 0.17 * sin(PI * lag))
		var seg := _tail_bits[i]
		seg.rotation = seg.rotation.lerp(Vector3(0.025 * whip + 0.21 * fold, curl, 0), load_up * (1.0 - lag))
	for sh in _shards:
		sh.position.x *= 1.0 + 0.45 * weight


## Death: the tail breaks up, its chunks tumbling loose and dropping, the
## coma fades and the nucleus sinks to the floor, its cracks guttering out.
func _death_extra(d: float) -> void:
	var fall := ease01(d / 0.44)
	var bounce := sin(PI * clampf((d - 0.44) / 0.2, 0.0, 1.0))
	_core.position = _core.position.lerp(Vector3(0, 0.36, 0), fall)
	_core.position.y += 0.09 * bounce
	_core.rotation = _core.rotation.lerp(Vector3.ZERO, fall)
	if skin_id == "comet_ski_jump":
		# Both skis slide out together instead of balancing on one tip.
		rotation = rotation.lerp(Vector3.ZERO, fall)
		_spin.rotation = _spin.rotation.lerp(Vector3.ZERO, fall)
	else:
		_spin.rotation = _spin.rotation.lerp(Vector3(0.22, 0, -0.78), fall)
	_tow.rotation = _tow.rotation.lerp(Vector3(-1.25 + 0.5 * bounce, 0, 0.35), fall)
	_tail.rotation = _tail.rotation.lerp(Vector3(0, -0.46, 0), fall)
	_tail.scale = Vector3.ONE
	for i in _tail_bits.size():
		# Offsets are relative to the previous link, so only the first drops to floor height.
		var k := ease01((d - 0.12 - i * 0.042) / 0.42)
		var side := 1.0 if i % 2 == 0 else -1.0
		var seg: Node3D = _tail_bits[i]
		seg.rotation = seg.rotation.lerp(Vector3(0, 0.18 * side, 0), k)
		var rest := Vector3(0, -0.28, -0.1) if i == 0 else Vector3(0.13 * side, -0.008, -0.22)
		seg.position = seg.position.lerp(rest, k)
	for i in _shards.size():
		var sh := _shards[i]
		var drop := ease01((d - 0.16 - 0.08 * i) / 0.42)
		var side := -1.0 if i == 0 else 1.0
		sh.position = sh.position.lerp(Vector3(0.64 * side, -0.27, 0.22 + 0.19 * i), drop)
		sh.rotation = sh.rotation.lerp(Vector3(0, 0.85 * side, 1.2), drop)


static var _shader: Shader


## Soft glowing haze: brightest where the cone faces the camera, fading to
## nothing at its silhouette, so it has no hard edge.
static func _coma_shader() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform vec4 tint : source_color = vec4(0.6, 0.95, 1.0, 1.0);
void fragment() {
	float face = abs(dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = tint.rgb;
	// Fades out toward the open far end and where it meets the nucleus.
	float along = smoothstep(0.0, 0.55, UV.y) * smoothstep(1.0, 0.8, UV.y);
	ALPHA = pow(face, 2.5) * 0.35 * along;
}
"""
	return _shader
