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
var _coma_mat: ShaderMaterial
var _shards: Array[Node3D] = []
var _shard_mat: StandardMaterial3D
var _orbit := 0.0
var _crack_mat: StandardMaterial3D
## Portraits frame the whole comet, tail included (tools/champion_portraits).
var portrait_span := 1.9


func _build() -> void:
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
	# ice tail.
	_coma_mat = ShaderMaterial.new()
	_coma_mat.shader = _coma_shader()
	_coma_mat.set_shader_parameter("tint", accent)
	var cone := cyl(0.5, 0.3, 1.7, 16)
	cone.cap_top = false
	cone.cap_bottom = false
	_coma = part(cone, _coma_mat, Vector3(0, 0.02, -0.9), Vector3(-90, 0, 0), Vector3.ONE, _core)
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


func _pose(delta: float) -> void:
	var still := idle_weight()
	var stream := move_blend
	_orbit += delta * (1.4 + stream * 1.2)
	# Hover and bob; pitch into the move, the tail streaming back behind.
	_core.position = Vector3(0, HOVER + sin(time * 2.0) * 0.05 * (0.4 + still), 0)
	_core.rotation = Vector3(stream * 0.35 - attack_kick * 0.1, 0.0, sin(time * 1.3) * 0.05 * still)
	_spin.rotation = Vector3(0.0, sin(time * 0.7) * 0.25, sin(time * 0.9) * 0.08)
	_tail.rotation = Vector3(0.14 - stream * 0.2, sin(time * 1.6) * 0.3 * (1.0 - stream * 0.6), 0)
	_tail.scale = Vector3.ONE
	for i in _tail_bits.size():
		var seg: Node3D = _tail_bits[i]
		seg.rotation = Vector3(0.025 * (1.0 - stream) - 0.01 * stream, sin(time * 3.0 - i * 0.55) * (0.08 + 0.03 * i) * (1.0 - stream * 0.5), 0)
		seg.position = Vector3(0, 0, -0.2 if i > 0 else 0.0)
	for st in _streamers:
		st.scale = Vector3(1, 1.0 + stream * 0.8, 1)
	# The shards drift round in slow orbits; the right one jabs on attacks.
	for k in _shards.size():
		var side := -1.0 if k == 0 else 1.0
		var a := _orbit + k * PI
		_shards[k].position = Vector3(0.52 * side + sin(a) * 0.05, -0.04 + cos(a * 1.3) * 0.08, 0.12 + sin(a * 0.8) * 0.06)
		_shards[k].rotation = Vector3(0, 0, sin(a) * 0.3)
	_shards[0].position += Vector3(0.3, 0.02, 0.45) * (windup_blend * -0.4 + attack_kick)
	_shard_mat.emission_energy_multiplier = 1.1 + windup_blend * 3.0 + attack_kick * 3.0
	var glow := 2.0 + sin(time * 4.0) * 0.3
	var coma := 1.0 + sin(time * 2.5) * 0.03
	var t := cast_t()
	var w := cast_env()
	match cast_key if cast_pulse > 0.0 else "":
		"Q":
			# Ice Shard: rear back, then fire the right shard straight ahead
			# while the tail whips the other way.
			var cock := ease01(t / 0.04)
			var shot := ease01((t - 0.04) / 0.06)
			_core.rotation.x += (-0.35 * cock + 0.55 * shot) * w
			_core.position.z += (-0.12 * cock + 0.2 * shot) * w
			_shards[0].position += Vector3(0.3, 0.05, 1.1 * shot - 0.25 * cock) * w
			_tail.rotation.y -= 0.8 * shot * w
			glow += 3.0 * shot * w
		"W":
			# Coma Shell: the tail curls up and over like a shell, the coma
			# swells and both shards tuck in.
			var curl := ease01(t / 0.1)
			_tail.rotation.x = lerpf(_tail.rotation.x, 1.7, curl * w)
			for seg in _tail_bits:
				seg.rotation.x += 0.3 * curl * w
			for sh in _shards:
				sh.position = sh.position.lerp(sh.position * Vector3(0.6, 1.0, 0.6), curl * w)
			_core.position.y -= 0.08 * curl * w
			coma += 0.45 * curl * w
			glow += 2.0 * w
		"E":
			# Tail Spin: one full turn on the spot, the tail laid flat and
			# swept round wide.
			var spin := ease01(t / 0.5)
			_core.rotation.y += TAU * spin * w
			_core.rotation.z += 0.25 * sin(PI * spin) * w
			_tail.rotation.x = lerpf(_tail.rotation.x, 0.05, w)
			_tail.scale = Vector3.ONE * (1.0 + 0.35 * sin(PI * spin) * w)
			for k in _shards.size():
				_shards[k].position.x *= 1.0 + 0.6 * sin(PI * spin) * w
		"R":
			# Long Burn: pitched head-first, tail stretched long behind, the
			# cracks blazing.
			var go := ease01(t / 0.1)
			var stop := ease01((t - 0.85) / 0.15)
			var k2 := go * (1.0 - stop) * w
			_core.rotation.x += 0.7 * k2
			_core.position.y -= 0.15 * k2
			_tail.rotation.x = lerpf(_tail.rotation.x, 0.05, k2)
			_tail.scale = Vector3(1.0, 1.0, 1.0 + 0.9 * k2)
			for st in _streamers:
				st.scale.y *= 1.0 + 1.2 * k2
			for sh in _shards:
				sh.position = sh.position.lerp(Vector3(sh.position.x * 0.5, 0.0, -0.2), k2)
			coma += 0.2 * k2
			glow += 5.0 * w
	# Pulse flourish: the cracks beat bright in time with the swelling.
	glow += 2.5 * maxf(0.0, sin(TAU * 3.0 * (motion.fidget_t(time) if motion != null else 0.0))) * (motion.fidget_env(time) if motion != null else 0.0) * idle_weight() * (1.0 - minf(cast_pulse * 3.0, 1.0)) * (1.0 - windup_blend)
	if not dying:
		_coma.visible = true
		_coma_mat.set_shader_parameter("fade", 1.0)
		_crack_mat.emission_energy_multiplier = minf(glow, 7.0) * (0.25 if stunned else 1.0)
	_coma.scale = Vector3(coma, 1.0 + stream * 0.5, coma) * (1.0 + cast_pulse * 0.15)
	if stunned:
		_spin.rotation.z += sin(time * 9.0) * 0.2


## Death: the tail breaks up, its chunks tumbling loose and dropping, the
## coma fades and the nucleus sinks to the floor, its cracks guttering out.
func _death_extra(d: float) -> void:
	var fall := ease01(d / 0.6)
	_core.position.y = lerpf(HOVER, 0.32, fall)
	_core.rotation.x = 0.4 * fall
	for i in _tail_bits.size():
		var k := ease01((d - 0.05 - i * 0.04) / 0.35)
		var seg: Node3D = _tail_bits[i]
		seg.rotation = Vector3(0.6 * k, (0.7 if i % 2 == 0 else -0.7) * k, 0.4 * k)
		seg.position = Vector3(0.05 * k * (1 if i % 2 == 0 else -1), -0.12 * k, -0.2 if i > 0 else 0.0)
	for sh in _shards:
		sh.position.y = lerpf(sh.position.y, -0.75, fall)
	_coma.visible = d < 0.5
	_coma_mat.set_shader_parameter("fade", 1.0 - fall)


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
uniform float fade = 1.0;
void fragment() {
	float face = abs(dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = tint.rgb;
	// Fades out toward the open far end and where it meets the nucleus.
	float along = smoothstep(0.0, 0.55, UV.y) * smoothstep(1.0, 0.8, UV.y);
	ALPHA = pow(face, 2.5) * 0.35 * fade * along;
}
"""
	return _shader
