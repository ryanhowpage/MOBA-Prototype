class_name StatusBody
extends Node3D
## What cold and fire do to a Voyager's own body. Something cold that slows it
## frosts the legs; a cold stun closes ice over the whole body, with crystals
## standing off it. A burn chars the paint, opens glowing cracks and raises
## flames off the body, and the soot smolders a moment after the fire is out.
## The signs of StatusFx stay as they are: this adds to them.
##
## StatusFx makes one for a Voyager (or a copy of one) the first time it needs
## it. It hangs on the sculpted skeleton, so it follows every pose and hides,
## falls and changes form with the body. The crust is one more draw of the same
## mesh, and only while it shows. Presentation only.

const SHADER := preload("res://visuals/shaders/status_body.gdshader")
## Voyagers whose slows and stuns are ice. Single abilities and items of others
## that are cold call Unit.chill() themselves.
const COLD := ["rime", "comet", "oort"]
## Off shows none (comparisons, the cost bench).
static var on := true
enum Cold { NONE, CHILLED, FROZEN }

## How far up the body a chill's frost climbs (a freeze covers all of it).
const CHILL_CLIMB := 0.42
## Seconds for each look to come and go.
const FREEZE_IN := 0.16
const THAW := 0.4
const CHAR_IN := 0.45
const SMOLDER := 1.8
const FIRE := ["C2410A", "FF9A2E", "FFF0B0"]
const ICE_LOW := Color("2F86C4")
const ICE_HIGH := Color("B9F1FF")
## Joints that carry a flame or a crystal.
const SPOTS := 5
const TONGUES := 3

var cold := Cold.NONE
var burning := false

var _unit: Node3D
var _skeleton: Skeleton3D
var _body: MeshInstance3D
var _sculpted: SculptedBody
var _skin: MeshInstance3D
var _mats: Array[ShaderMaterial] = []
var _sc := 1.0
var _tall := 2.0
var _ice := 0.0
var _thick := 0.0
var _soot := 0.0
var _ember := 0.0
var _flame := 0.0
## [bone, the way out from the body's middle, where on the bone], spread over the body.
var _spots: Array = []
var _flames: MultiMesh
var _smoke: CPUParticles3D
var _crystals: RiseFx.Pieces
var _crystal_at: Array = []
var _was := Vector3.INF
var _wind := Vector3.ZERO


## How cold `u` is now. The server sends a puppet's in its buff bits.
static func cold_of(u) -> Cold:
	return cold_of_living(u) if u.alive else Cold.NONE


## cold_of, also for one that is dying right now (MinionDeath.read).
static func cold_of_living(u) -> Cold:
	if u.puppet:
		var sx := int(u.get_meta("sx", 0))
		return Cold.FROZEN if sx & StatusFx.SX_FROZEN else Cold.CHILLED if sx & StatusFx.SX_CHILLED else Cold.NONE
	if u.freeze_until > Game.match_time and u.is_stunned():
		return Cold.FROZEN
	if u.chill_until > Game.match_time and (u.is_slowed() or u.is_stunned()):
		return Cold.CHILLED
	return Cold.NONE


## Whether what `src` does to an enemy is ice.
static func is_cold(src) -> bool:
	return src != null and is_instance_valid(src) and src.get("is_champion") == true and FxCatalog.champion_id(src) in COLD


## Hangs one on `u`'s body, or returns null if it has no sculpted body to cover.
static func for_unit(u) -> StatusBody:
	var m = u.get("model")
	if not on or not AbilityFx.enabled() or not (m is ChampionModel) or m.sculpted == null:
		return null
	var s := StatusBody.new()
	s.name = "StatusBody"
	s._unit = u
	s._skeleton = m.sculpted.skeleton
	s._body = m.sculpted.body
	s._sculpted = m.sculpted
	s._sc = clampf(u.radius / 0.55, 0.6, 2.5)
	s._tall = maxf(float(u.bar_height_offset) - 0.45, 1.0)
	s._skeleton.add_child(s)
	s._build_skin(u)
	s._find_spots()
	return s


func _build_skin(u) -> void:
	_skin = MeshInstance3D.new()
	_skin.name = "Crust"
	# The mesh with a surface per paint: the crust treats each by its own.
	_skin.mesh = _sculpted.painted_mesh()
	_skin.skin = _body.skin
	_skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var covered := ShaderMaterial.new()
	covered.shader = SHADER
	covered.set_shader_parameter("tall", _tall)
	# Its own team sees through a copy, and through what the copy wears.
	if u is Decoy and Game.player != null and is_instance_valid(Game.player) and Game.player.team == u.team:
		covered.set_shader_parameter("seen", 0.5)
	var bare := ShaderMaterial.new()
	bare.shader = SHADER
	bare.set_shader_parameter("bare", true)
	for i in _skin.mesh.get_surface_count():
		var mat := _sculpted.paint(i)
		var paint: bool = mat is BaseMaterial3D and not mat.emission_enabled
		if paint and mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			paint = u is Decoy
		_skin.set_surface_override_material(i, covered if paint else bare)
	_mats = [covered]
	add_child(_skin)
	_skin.skeleton = _skin.get_path_to(_skeleton)


## Joints far apart from each other, between the knees and the shoulders.
func _find_spots() -> void:
	var found := []
	for i in _skeleton.get_bone_count():
		var p := _skeleton.get_bone_global_pose(i).origin
		if p.y > _tall * 0.22 and p.y < _tall * 0.72 and Vector2(p.x, p.z).length() < 0.6 * _sc:
			found.append([i, p])
	var at: Array[Vector3] = []
	while _spots.size() < SPOTS and not found.is_empty():
		var best := 0
		var far := -1.0
		for k in found.size():
			# The first is the one nearest the chest.
			var d: float = 9.0 - found[k][1].distance_to(Vector3(0, _tall * 0.62, 0)) if at.is_empty() else INF
			for q in at:
				d = minf(d, q.distance_to(found[k][1]))
			if d > far:
				far = d
				best = k
		if not at.is_empty() and far < 0.12:
			break
		var p: Vector3 = found[best][1]
		var side := Vector3(p.x, 0, p.z)
		if side.length() < 0.06:
			var a := TAU * RiseFx.odd(_spots.size() * 3 + 2)
			side = Vector3(sin(a), 0, cos(a))
		_spots.append([found[best][0], side.normalized(), Vector3.ZERO])
		at.append(p)
		found.remove_at(best)
	# A body with few joints there (Zerus's cloud, a robe) takes the rest round
	# its middle.
	var chest := -1
	var nearest := INF
	for i in _skeleton.get_bone_count():
		var d := _skeleton.get_bone_global_pose(i).origin.distance_squared_to(Vector3(0, _tall * 0.5, 0))
		if d < nearest:
			nearest = d
			chest = i
	while _spots.size() < SPOTS and chest >= 0:
		var k := _spots.size()
		var side := Vector3(sin(k * 2.4), 0, cos(k * 2.4))
		var on := side * 0.24 * _sc + Vector3.UP * _tall * (0.3 + 0.09 * k)
		_spots.append([chest, side, _skeleton.get_bone_global_pose(chest).affine_inverse() * on])


## Where spot `i` is now.
func _spot(i: int) -> Vector3:
	return _skeleton.get_bone_global_pose(_spots[i][0]) * (_spots[i][2] as Vector3)


func _build_flames() -> void:
	_flames = MultiMesh.new()
	_flames.transform_format = MultiMesh.TRANSFORM_3D
	_flames.use_custom_data = true
	_flames.use_colors = true
	_flames.mesh = ModelFx._pieces(TONGUES)
	_flames.instance_count = _spots.size()
	var draw := MultiMeshInstance3D.new()
	draw.name = "Flames"
	draw.multimesh = _flames
	draw.material_override = ModelFx._material({"kind": "flame", "col": FIRE})
	draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	draw.custom_aabb = AABB(Vector3(-2, -0.5, -2) * _sc, Vector3(4, 4.5, 4) * _sc)
	add_child(draw)
	_smoke = AbilityFx.particles(self, {"tex": "smoke", "col": Color(0.10, 0.08, 0.08, 0.5), "add": false,
		"box": Vector3(0.28, 0.35, 0.28) * _sc, "pos": Vector3(0, _tall * 0.6, 0), "amount": 7, "life": 1.3, "speed": 0.7,
		"dir": Vector3.UP, "size": 0.42 * _sc, "grow": 2.0, "world": true})
	_smoke.emitting = false


## Ice standing off the joints, and a ring of it holding the feet.
func _build_crystals() -> void:
	var pieces := []
	_crystal_at.clear()
	for i in _spots.size():
		var bone: int = _spots[i][0]
		var out: Vector3 = (_spots[i][1] + Vector3.UP * (0.5 + 0.5 * RiseFx.odd(i))).normalized()
		var pose := _skeleton.get_bone_global_pose(bone).orthonormalized()
		var big := 0.48 * (0.75 + 0.5 * RiseFx.odd(i * 2)) * _sc
		var here := Transform3D(Basis(Quaternion(Vector3.UP, out)) * Basis.from_scale(Vector3(big * 0.34, big, big * 0.34)), _spot(i) + out * 0.05)
		_crystal_at.append([bone, pose.affine_inverse() * here])
		pieces.append([here, 0.03 * i])
	for p in RiseFx.ring(7, 0.44 * _sc, Vector3(0.26, 0.58, 0.26) * _sc, 0.42):
		_crystal_at.append([-1, p[0]])
		pieces.append(p)
	_crystals = RiseFx.up(self, RiseFx.crystal(), ICE_LOW, ICE_HIGH, pieces, 1.0e5, 0.35)
	_crystals.custom_aabb = AABB(Vector3(-2, -0.5, -2) * _sc, Vector3(4, 4, 4) * _sc)


## What the unit has now. Called by StatusFx every frame.
func set_state(now_cold: Cold, now_burning: bool) -> void:
	if now_cold == Cold.FROZEN and cold != Cold.FROZEN:
		_break_crystals()
		if not _spots.is_empty():
			_build_crystals()
	elif now_cold != Cold.FROZEN and cold == Cold.FROZEN:
		_shatter()
	cold = now_cold
	burning = now_burning
	if cold != Cold.NONE or burning:
		set_process(true)


func _process(delta: float) -> void:
	if not is_instance_valid(_unit) or not is_instance_valid(_body):
		queue_free()
		return
	# A body that is put away (Summit high in the air, a corpse that came apart)
	# takes its ice and flames along.
	visible = _body.visible
	var climb := 1.0 if cold == Cold.FROZEN else CHILL_CLIMB if cold == Cold.CHILLED else 0.0
	_ice = move_toward(_ice, climb, delta / (FREEZE_IN if climb > _ice else THAW))
	_thick = move_toward(_thick, 1.0 if cold == Cold.FROZEN else 0.0, delta / (FREEZE_IN if cold == Cold.FROZEN else THAW))
	_soot = move_toward(_soot, 1.0 if burning else 0.0, delta / (CHAR_IN if burning else SMOLDER))
	_ember = move_toward(_ember, 1.0 if burning else 0.0, delta / (0.25 if burning else SMOLDER * 0.7))
	# Ice puts the flames out.
	_flame = move_toward(_flame, 0.0 if not burning or cold == Cold.FROZEN else 1.0, delta / 0.25)
	var shown := _ice > 0.0 or _soot > 0.0
	_skin.visible = shown
	if shown:
		_skin.transparency = _body.transparency
		var m := _mats[0]
		m.set_shader_parameter("ice", _ice)
		m.set_shader_parameter("thick", _thick)
		m.set_shader_parameter("soot", _soot)
		m.set_shader_parameter("ember", _ember)
	_burn(delta)
	_hold_crystals()
	if not shown and _flame <= 0.0 and _crystals == null and cold == Cold.NONE and not burning:
		set_process(false)


func _burn(delta: float) -> void:
	if _flame <= 0.0 and _flames == null:
		return
	if _flames == null:
		_build_flames()
	_smoke.emitting = not burning and _soot > 0.35
	# They lean back as the body moves.
	var here := _unit.global_position
	if _was != Vector3.INF and delta > 0.0 and here.distance_squared_to(_was) < 4.0:
		_wind = _wind.lerp((here - _was) / delta * -0.05, 1.0 - exp(-delta * 9.0))
	_was = here
	for i in _spots.size():
		var at: Vector3 = _spot(i) + _spots[i][1] * 0.08 * _sc
		var odd := RiseFx.odd(i * 5 + 1)
		var wide := (0.36 + 0.12 * odd) * _sc
		var high := (0.70 + 0.30 * odd) * _sc
		_flames.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(wide, high, wide) if _flame > 0.0 else Vector3.ONE * 0.0001), at))
		_flames.set_instance_custom_data(i, Color(odd * 7.3, _flame, 1.0, 0.13 * _sc))
		_flames.set_instance_color(i, Color(_wind.x, _wind.y, _wind.z, 1.0))


func _hold_crystals() -> void:
	if _crystals == null:
		return
	for i in _crystal_at.size():
		if _crystal_at[i][0] >= 0:
			_crystals.multimesh.set_instance_transform(i, _skeleton.get_bone_global_pose(_crystal_at[i][0]).orthonormalized() * _crystal_at[i][1])


func _break_crystals() -> void:
	if _crystals != null:
		_crystals.queue_free()
		_crystals = null


## The ice breaks and its splinters drop.
func _shatter() -> void:
	_break_crystals()
	if not is_visible_in_tree():
		return
	AbilityFx.particles(self, {"tex": "shard", "col": ICE_HIGH, "sphere": 0.5 * _sc, "pos": Vector3(0, _tall * 0.5, 0), "amount": 18,
		"life": 0.5, "speed": 2.4, "gravity": Vector3(0, -9, 0), "size": 0.2 * _sc, "spin": true, "once": true, "world": true})
