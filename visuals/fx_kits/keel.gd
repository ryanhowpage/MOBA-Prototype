extends FxKit
## Keel's effects: his anchor, its chain, and hull plates that rise as walls.

const STEEL := Color("5B7086")
const PLATE := Color("7FF0D0")
## Where the anchor lands: just behind whoever it hits, so both can be seen.
const SPOT := Vector3(-0.6, 0, -0.45)
const DECK := Color("59637A")


func _init() -> void:
	shader = preload("res://visuals/fx_kits/keel.gdshader")
	grounds = ["escort", "capstan", "bulwark", "anchor", "fleet"]


func _wall(root: Node3D, count: int, r: float, size: Vector3, life: float, delay := 0.0, turn := 0.0) -> void:
	RiseFx.up(root, RiseFx.plate(), STEEL, PLATE, RiseFx.ring(count, r, size, 0.1, delay, 0.0, turn), life, 0.9, 0.84)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"capstan":
			_coil(root, rec, 0.95 * sc, 0.8)
		"bulwark":
			# He leaps to the ally at once: only kicked-up plating stays behind.
			RiseFx.up(root, RiseFx.slab(), DECK, rec.color, RiseFx.ring(7, 0.7 * sc, Vector3(0.5, 0.5, 0.6) * sc, 0.6), 0.45, 0.9, 0.8)
		"anchor":
			_coil(root, rec, 0.8 * sc, 0.5)
		"fleet":
			_wall(root, 7, 1.35 * sc, Vector3(0.8, 1.05, 0.8) * sc, 0.9)
			_coil(root, rec, 0.8 * sc, 0.9)
		_:
			_wall(root, 4, 0.8 * sc, Vector3(0.55, 0.45, 0.6) * sc, 0.6)


## Buffs that reach an ally: plates rise around them and the chain goes taut.
func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	if rec.ground != "capstan":
		_wall(root, 5, 0.95 * sc, Vector3(0.78, 0.75, 0.7) * sc, 0.9)
	if AbilityFx._ok(src) and src != u:
		var chain := Chain.new()
		chain.from = src
		chain.to = u
		chain.color = rec.color
		chain.link = _link()
		AbilityFx.spawn_into_world(chain, Vector3.ZERO)
	return true


## The anchor hangs over the spot, then falls for the last moment.
func warn(area, tel: Node3D, rec: Dictionary) -> void:
	if area.ability == null or area.ability.stun_duration <= 0.0:
		return
	var a := _anchor(rec, area.radius)
	tel.add_child(a)
	a.position = SPOT + Vector3(0, 5.2, 0)
	a.scale = Vector3.ONE * 0.01
	var wait := maxf(area.delay - 0.16, 0.05)
	var tw := a.create_tween()
	tw.tween_property(a, "scale", Vector3.ONE, minf(0.2, wait * 0.5)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(a, "position:y", 5.8, wait).set_ease(Tween.EASE_OUT)
	tw.tween_property(a, "position:y", 0.0, 0.15).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


func land(area, root: Node3D, rec: Dictionary, mat: ShaderMaterial) -> void:
	var r: float = area.radius
	if AbilityFx.rim_for(area.ability)[1] == 0:
		# Anchor Drop's outer shockwave only slows: the deck ripples up.
		mat.set_shader_parameter("edge_color", AbilityFx.SLOW_EDGE)
		mat.set_shader_parameter("rim_style", 2)
		RiseFx.up(root, RiseFx.slab(), DECK, rec.color, RiseFx.ring(18, r * 0.82, Vector3(0.6, 0.38, 0.7), 0.5, 0.1), 0.5, 0.9, 0.8)
		return
	# The anchor stands buried in torn deck plating.
	var a := _anchor(rec, r)
	root.add_child(a)
	a.position = SPOT - Vector3(0, 0.28, 0)
	a.rotation = Vector3(-0.12, 0.45, 0.2)
	RiseFx.up(root, RiseFx.slab(), DECK, rec.color, RiseFx.ring(9, r * 0.52, Vector3(0.8, 0.85, 0.8), 0.6), 1.0, 0.9, 0.8)
	var tw := a.create_tween()
	tw.tween_property(a, "position:y", 0.1, 0.07)
	tw.tween_property(a, "position:y", -0.2, 0.1)
	tw.tween_interval(0.7)
	tw.tween_property(a, "position:y", -3.4, 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


## A ship's anchor, flukes down, a bit wider than half of `r`.
static func _anchor(rec: Dictionary, r: float) -> Node3D:
	var a := Node3D.new()
	var steel := DarkRelay.hull_mat(STEEL.lightened(0.25))
	var trim := DarkRelay.hull_mat(PLATE.darkened(0.25))
	var light := DarkRelay.glow_mat(rec.color, 1.6)
	var body := Node3D.new()
	body.scale = Vector3.ONE * clampf(r / 1.5, 0.8, 1.7)
	a.add_child(body)
	AbilityFx._mesh(body, AbilityFx._cyl(0.14, 2.1), steel, Vector3(0, 1.35, 0), Vector3.ZERO)
	AbilityFx._mesh(body, AbilityFx._box(Vector3(1.25, 0.17, 0.17)), trim, Vector3(0, 2.1, 0), Vector3.ZERO)
	var eye := TorusMesh.new()
	eye.inner_radius = 0.17
	eye.outer_radius = 0.30
	AbilityFx._mesh(body, eye, light, Vector3(0, 2.62, 0), Vector3(90, 0, 0))
	AbilityFx._mesh(body, AbilityFx._box(Vector3(0.36, 0.34, 0.3)), steel, Vector3(0, 0.33, 0), Vector3.ZERO)
	for s in [-1.0, 1.0]:
		# Three lengths of arm curve up to a broad fluke.
		for i in 3:
			var t := (i + 0.5) / 3.0
			var at := Vector3(s * (0.12 + 0.85 * sin(t * 1.5)), 0.28 + 0.62 * (1.0 - cos(t * 1.5)), 0)
			AbilityFx._mesh(body, AbilityFx._box(Vector3(0.40, 0.23 - 0.03 * i, 0.22)), steel, at, Vector3(0, 0, s * (10 + 52 * t)))
		var fluke := PrismMesh.new()
		fluke.size = Vector3(0.55, 0.62, 0.16)
		AbilityFx._mesh(body, fluke, trim, Vector3(s * 0.98, 1.06, 0), Vector3(0, 0, s * -24))
		AbilityFx._mesh(body, AbilityFx._box(Vector3(0.07, 0.40, 0.20)), light, Vector3(s * 0.96, 0.98, 0), Vector3(0, 0, s * -24))
	return a


## Chain links that wind up around the body.
func _coil(root: Node3D, rec: Dictionary, r: float, life: float) -> void:
	var links := []
	for i in 16:
		var a := TAU * i / 9.0
		var way := Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, PI / 2.0 * (i % 2))
		links.append([Transform3D(way, Vector3(cos(a) * r, 0.2 + 0.075 * i, sin(a) * r)), 0.012 * i])
	RiseFx.up(root, _link(), STEEL.lerp(rec.color, 0.45), rec.color, links, life, 0.5)


static var _link_mesh: ArrayMesh

## One oval link, long along Z.
static func _link() -> ArrayMesh:
	if _link_mesh == null:
		var ring := TorusMesh.new()
		ring.inner_radius = 0.10
		ring.outer_radius = 0.19
		ring.rings = 14
		ring.ring_segments = 7
		var st := SurfaceTool.new()
		st.append_from(ring, 0, Transform3D(Basis.from_scale(Vector3(0.8, 1.0, 1.35)), Vector3.ZERO))
		_link_mesh = st.commit()
	return _link_mesh


## A chain between two units for as long as the pull or the guard is fresh.
class Chain extends MultiMeshInstance3D:
	const PITCH := 0.36
	const LIFE := 0.75
	var from: Node3D
	var to: Node3D
	var color := Color.WHITE
	var link: Mesh
	var _t := 0.0

	func _ready() -> void:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = link
		mm.instance_count = 48
		mm.visible_instance_count = 0
		multimesh = mm
		var mat := DarkRelay.hull_mat(STEEL.lerp(color, 0.55))
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 0.5
		material_override = mat

	func _process(delta: float) -> void:
		_t += delta
		if _t > LIFE or not AbilityFx._ok(from) or not AbilityFx._ok(to):
			queue_free()
			return
		# Never points at someone the viewer can't see (fog, stealth, clouds).
		visible = AbilityFx.viewer_sees(from) and AbilityFx.viewer_sees(to)
		if not visible:
			return
		var a := from.global_position + Vector3(0, 1.1, 0)
		var b := to.global_position + Vector3(0, 1.0, 0)
		# Pays out from the caster, then reels in from the ally's end.
		var out := clampf(_t / 0.12, 0.0, 1.0) * clampf((LIFE - _t) / 0.15, 0.0, 1.0)
		var span := a.distance_to(b) * out
		var count := mini(int(span / PITCH), multimesh.instance_count)
		multimesh.visible_instance_count = count
		if count == 0:
			return
		var way := (b - a).normalized()
		var side := way.cross(Vector3.UP).normalized()
		if side.length_squared() < 0.5:
			side = Vector3.RIGHT
		var face := Basis(side, way.cross(side) * -1.0, way).orthonormalized()
		var inv := global_transform.affine_inverse()
		for i in count:
			var u := (i + 0.5) * PITCH
			var sag := sin(PI * u / maxf(span, 0.01)) * 0.12 * (1.0 - _t / LIFE)
			multimesh.set_instance_transform(i, inv * Transform3D(face * Basis(Vector3.BACK, PI / 2.0 * (i % 2)), a + way * u - Vector3(0, sag, 0)))
