extends FxKit
## Ballast's effects: freight. Deck plates buckle under the landing, hull
## plates slam up around whoever is under his plating, cast-iron weights hold
## a field down, and the crates he leaves standing burst into their cargo.

const IRON := Color("4B525E")
const OLIVE := Color("6F6B38")
const LAMP := Color("FFDF78")
const EDGE := Color("C89A4A")
const DECK := Color("59637A")
const CARGO := Color("9A5A30")
const DUST := [Color("6A604F"), Color("CDC1A6")]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/ballast.gdshader")
	grounds = ["second_haul", "heave", "hull_plates", "dead_weight", "jettison"]


func _dust(root: Node3D, count: int, r: float, size: float, out: float, up: float, life := 0.8, thick := 0.5) -> void:
	PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(count, r, size, out, up), life, thick, {"dense": 0.15})


func _buckle(root: Node3D, count: int, r: float, size: Vector3, lean: float, life: float, delay := 0.0) -> void:
	RiseFx.up(root, RiseFx.slab(), DECK, EDGE, RiseFx.ring(count, r, size, lean, delay), life, 0.25, 0.86)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"heave", "jettison":
			# He heaves: the deck cracks under his feet.
			_buckle(root, 7, 0.75 * sc, Vector3(0.5, 0.5, 0.6) * sc, 0.6, 0.5)
			_dust(root, 7, 0.5 * sc, 0.7 * sc, 2.4, 0.7, 0.7)
		"hull_plates":
			RiseFx.up(root, RiseFx.plate(), OLIVE, EDGE, RiseFx.ring(7, 1.2 * sc, Vector3(0.85, 1.25, 0.85) * sc, -0.1, 0.0, 0.0), 0.75, 0.3, 0.88)
			_dust(root, 8, 1.1 * sc, 0.7 * sc, 1.5, 0.4, 0.7)
		"dead_weight":
			_dust(root, 6, 0.7 * sc, 0.6 * sc, 1.6, 0.3, 0.6)
		_:
			# Second Haul heals him: a rope of light winds up the frame.
			StrandFx.up(root, StrandFx.helix(1.6, 0.75), StrandFx.tint(LAMP),
				[[Transform3D(Basis.from_scale(Vector3(1.05, 1.9, 1.05) * sc)), 0.0, 0.30],
				[Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(1.05, 1.9, 1.05) * sc)), 0.05, 0.18]], 0.75, {"spin": 4.0, "climb": 0.7, "draw_time": 0.3})


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	match rec.ground:
		"hull_plates":
			# Everyone in reach is pinned: clamping plates slam up along the rim.
			RiseFx.up(root, RiseFx.plate(), IRON, EDGE, RiseFx.ring(12, r * 0.84, Vector3(1.15, 0.95, 1.0), -0.3, 0.03, 0.1), 0.85, 0.4, 0.86)
			_dust(root, 12, r * 0.75, 0.8, 0.9, 0.3, 0.8, 0.4)
		"jettison":
			# The container bursts: crates tumble out over the torn deck.
			_buckle(root, 7, r * 0.45, Vector3(1.1, 1.25, 1.1), 0.5, 0.95)
			_buckle(root, 11, r * 0.80, Vector3(1.15, 0.8, 1.1), 0.7, 0.85, 0.06)
			GearFx.crates(root, CARGO, IRON.lightened(0.15), 7, Vector3(0, 0.6, -0.5),
				{"out": 3.0, "up": 6.6, "size": 0.42, "life": 1.1, "heat": 0.0, "ring": 0.6, "spin": 5.0, "aim": Vector3(0, 0, -0.55)})
			TossFx.fling(root, TossFx.shard(), IRON, LAMP, 14, Vector3(0, 0.5, 0), {"out": 5.0, "up": 5.0, "size": 0.3, "life": 0.9, "heat": 0.3})
			_dust(root, 18, r * 0.5, 1.7, 4.4, 1.3, 1.05, 0.42)
		_:
			_buckle(root, 5, r * 0.40, Vector3(1.0, 0.95, 1.0), 0.5, 0.7)
			_buckle(root, 9, r * 0.78, Vector3(1.0, 0.65, 0.95), 0.7, 0.65, 0.05)
			TossFx.fling(root, TossFx.shard(), DECK, LAMP, 9, Vector3(0, 0.3, 0), {"out": 3.2, "up": 4.2, "size": 0.24, "life": 0.75, "heat": 0.2})
			_dust(root, 15, r * 0.55, 1.35, 3.2, 0.8, 0.85, 0.4)


## Cast-iron weights sit on the rim and the air itself falls.
func fill(field, zone: Node3D, _rec: Dictionary) -> void:
	var r: float = field.ability.radius
	var from: float = field.ability.delay
	var last := maxf(field.ability.duration, 0.3)
	RiseFx.up(zone, GearFx.weight(), IRON, LAMP, RiseFx.ring(8, r * 0.82, Vector3(0.62, 0.72, 0.62), 0.0, from, 0.12), last, 0.55, 0.74)
	PuffFx.burst(zone, DUST[0], DUST[1], PuffFx.ring(12, r * 0.72, 0.9, -0.8, 0.0, from), 1.0, 0.45, {"rise": 0.0})
	# Hoops of light sink and press everyone into the deck.
	var hoops := []
	for i in clampi(int((last - 0.2) / 0.42), 1, 12):
		hoops.append([Transform3D(Basis.from_scale(Vector3(r * 0.62, 1, r * 0.62)), Vector3(0, 2.1, 0)), from + 0.42 * i, 0.34])
	StrandFx.up(zone, StrandFx.hoop(), StrandFx.tint(LAMP), hoops, 0.6, {"climb": -3.3, "strength": 0.8})
	AbilityFx.particles(zone, {"tex": "spark", "col": Color(LAMP, 0.9), "size": 0.16, "amount": 30, "life": 0.5, "box": Vector3(r * 0.62, 0.2, r * 0.62),
		"pos": Vector3(0, 2.3, 0), "dir": Vector3.DOWN, "spread": 0.0, "speed": 3.2, "gravity": Vector3(0, -7, 0)})


## Hull plates ride along at his feet while the shield holds.
func acted(ev: Dictionary, u, _root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "hull_plates":
		return
	# The cast aura is capped at 2.5 s. Armor lasts until the actual shield ends.
	var life := float(ev.get("dur", 3.0))
	var sc := AbilityFx._scale(u)
	var root := OrbitFx.wear(u, "BallastPlating", life, true)
	RiseFx.up(root, RiseFx.plate(), OLIVE, EDGE, RiseFx.ring(7, 0.95 * sc, Vector3(0.7, 0.68, 0.7) * sc, 0.06, 0.6, 0.0), life - 0.4, 0.3, 0.86)


func dash(u, rec: Dictionary) -> bool:
	var big: float = 1.25 if rec.ground == "jettison" else 1.0
	GearFx.wake(u, 0.75, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP) * (0.34 if n % 2 == 0 else -0.34)
		RiseFx.up(root, RiseFx.slab(), DECK, LAMP, [[Transform3D(Basis(Vector3.UP, atan2(way.x, way.z) + PI + side.x) * Basis(Vector3.RIGHT, 0.5)
			* Basis.from_scale(Vector3(0.6, 0.42, 0.6) * big), side), 0.0]], 0.45, 0.5, 0.88)
		PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(3, 0.25, 0.75 * big, 0.9, 0.5), 0.75, 0.5))
	return true


## The swing carries on through everyone around the target.
func struck(_ev: Dictionary, u, _target, root: Node3D, rec: Dictionary) -> bool:
	var r: float = u.data.passive.radius if u.get("data") != null and u.data.passive != null else 1.5
	AbilityFx.ground_flash(root, rec, r + 0.3, AbilityFx.DAMAGE_EDGE)
	_buckle(root, 7, r * 0.82, Vector3(0.85, 0.6, 0.8), 0.65, 0.55)
	StrandFx.up(root, StrandFx.arc(4.4), StrandFx.tint(LAMP), [[Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.85, 0)), 0.0, 0.36],
		[Transform3D(Basis.from_scale(Vector3(r * 0.8, 1, r * 0.8)), Vector3(0, 0.98, 0)), 0.03, 0.18]], 0.32, {"spin": -9.0, "draw_time": 0.12})
	TossFx.fling(root, GearFx.rivet(), IRON, LAMP, 7, Vector3(0, 0.8, 0), {"out": 3.4, "up": 3.2, "size": 0.2, "life": 0.6, "heat": 0.4})
	_dust(root, 11, r * 0.5, 1.0, 2.6, 0.5, 0.6, 0.4)
	return true


# ------------------------------------------------------- the crates he drops

## What his file reports (BallastKit): a crate landing or bursting looks as the
## landings above do, so a skin only has to change land().
func moment(what: String, ev: Dictionary, u, _target, root: Node3D, rec: Dictionary) -> void:
	match what:
		"q_land", "r_land", "r_more":
			var spot := Spot.new()
			spot.radius = float(ev.get("r", 1.8))
			var gm := AbilityFx.ground_flash(root, rec, spot.radius, rec.accent)
			AbilityFx.mark_zone(gm, u.team if is_instance_valid(u) else int(ev.get("tm", 0)), null)
			land(spot, root, rec, gm)
		"haul":
			if AbilityFx._ok(u) and AbilityFx.viewer_sees(u):
				dash(u, rec)
		"pickup":
			# The load is back on his shoulders: straps of light pull it up.
			_dust(root, 7, 0.5, 0.7, 1.6, 0.5, 0.6)
			StrandFx.up(root, StrandFx.helix(1.6, 0.75), StrandFx.tint(LAMP), [[Transform3D(Basis.from_scale(Vector3(0.8, 1.7, 0.8))), 0.0, 0.26]], 0.6, {"spin": 5.0, "climb": 1.2, "draw_time": 0.2})


func moment_life(_what: String) -> float:
	return 1.4


## The crate itself, one unit wide, standing on its origin.
func crate_model() -> Node3D:
	var out := Node3D.new()
	var at := Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0))
	GearFx.prop(out, GearFx.crate(), CARGO, at)
	GearFx.prop(out, GearFx.crate_frame(), IRON.lightened(0.15), at)
	return out


## Everything of BallastKit.Crate `z`, built the first time it is drawn.
func crate(z) -> CrateLook:
	var out := CrateLook.new()
	out.kit = self
	out.body = Node3D.new()
	out.body.add_child(crate_model())
	out.lamp = GearFx.prop(out.body, GearFx.crate_frame(), LAMP, Transform3D(Basis.from_scale(Vector3.ONE * 1.05), Vector3(0, 0.5, 0)), 3.0, LAMP)
	out.lamp.visible = false
	out.body.rotation.y = 0.5 * RiseFx.odd(z.serial)
	z.add_child(out)
	out.add_child(out.body)
	var by = z.caster if is_instance_valid(z.caster) else z
	var rec := FxCatalog.recipe("ballast:E" if z.kind == "weight" else "ballast:Q", "", by)
	var a := AbilityData.new()
	a.radius = z.radius
	if z.kind == "weight":
		a.duration = z.left
		a.slow_pct = 0.35
		out.floor_mat = AbilityFx.ground_decal(out, Vector3.ZERO, rec, z.radius, Game.team_color(z.team), rec.ground)
		AbilityFx.mark_zone(out.floor_mat, z.team, a)
		out.floor_mat.set_shader_parameter("intensity", 0.8)
		var field := Spot.new()
		field.ability = a
		fill(field, out, rec)
	elif z.flying():
		a.slow_pct = 0.45
		out.warning = AbilityFx.ground_decal(out, Vector3.ZERO, rec, z.radius, AbilityFx.DAMAGE_EDGE, rec.ground)
		AbilityFx.mark_zone(out.warning, z.team, a)
	elif z.kind == "crate":
		out.stand(z)
	return out


## Stands in for the area or the field that land() and fill() read.
class Spot extends RefCounted:
	var radius := 1.0
	var ability: AbilityData = null


## Moves the crate through the air, stands it on the deck and blinks it.
class CrateLook extends Node3D:
	var kit: FxKit
	var body: Node3D
	var lamp: MeshInstance3D
	var floor_mat: ShaderMaterial = null
	var warning: ShaderMaterial = null
	var fuse_mat: ShaderMaterial = null
	var _lit := 0.0

	## The ring that says whose crate is in the way.
	func stand(z) -> void:
		add_child(ArtDirection.team_ring(z.team, Game.team_color(z.team), float(z.info.get("w", 0.55)) * 1.3))

	func follow(z, delta: float) -> void:
		visible = Game.viewer_sees_landing(z.team, z.global_position)
		var wide := float(z.info.get("w", 0.55)) * 2.0
		body.scale = Vector3.ONE * wide
		if z.flying():
			var k: float = clampf((z.total - z.left) / maxf(float(z.info.t), 0.05), 0.0, 1.0)
			var from: Vector3 = Vector3(float(z.info.x), 0.0, float(z.info.z)) - z.global_position
			body.position = from.lerp(Vector3.ZERO, k) + Vector3(0, 1.4 * (1.0 - k) + 1.9 * sin(PI * k), 0)
			body.rotation.x = -TAU * (1.0 - k)
			if warning != null:
				warning.set_shader_parameter("progress", k)
			return
		body.position = Vector3.ZERO
		body.rotation.x = 0.0
		if warning != null:
			# Down: only the crate in the way is left, ringed in its team.
			warning = null
			for part in get_children():
				if part is MeshInstance3D:
					part.queue_free()
			stand(z)
		if floor_mat != null and z.left < 0.4:
			floor_mat.set_shader_parameter("fade", clampf(z.left / 0.4, 0.0, 1.0))
		if int(z.info.get("s", 1)) != 2:
			return
		if fuse_mat == null:
			var by = z.caster if is_instance_valid(z.caster) else z
			var rec := FxCatalog.recipe("ballast:R", "", by)
			var a := AbilityData.new()
			a.stun_duration = 0.75
			fuse_mat = AbilityFx.ground_decal(self, Vector3(0, 0.01, 0), rec, float(z.info.get("b", 2.4)), AbilityFx.STUN_EDGE, rec.ground)
			AbilityFx.mark_zone(fuse_mat, z.team, a)
		_lit += delta
		fuse_mat.set_shader_parameter("progress", clampf(_lit / 0.6, 0.0, 1.0))
		# Three blinks, each quicker than the last.
		lamp.visible = fmod(_lit * (3.0 + 5.0 * _lit), 1.0) < 0.5
