extends FxKit
## Lodestar's effects: compass stars, and the starlight she steers by.

const STAR := ["D9960F", "FFE27A", "FFFFF2"]
const WARD := ["1C9FA8", "9FFCFF", "FFFFFF"]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/lodestar.gdshader")
	grounds = ["true_heading", "starline", "guiding", "polaris", "north_star"]
	shapes = ["guide_star"]


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"starline":
			_star(root, Vector3(0, 1.25 * sc, 0), 1.5 * sc, 0.4, {"spin": 5.0})
			_fling(root, Vector3(0, 1.25 * sc, 0), 6, 0.3 * sc)
		"guiding":
			_star(root, Vector3(0, 2.1 * sc, 0), 0.95 * sc, 0.7, {"spin": 3.0})
			_circlet(root, 0.8 * sc, 0.3 * sc, 0.6, STAR)
		"polaris":
			_star(root, Vector3(0, 2.2 * sc, 0), 1.0 * sc, 0.6, {"spin": 4.0})
			RayFx.light(root, STAR, [RayFx.column(Vector3.ZERO, 0.8 * sc, 3.4 * sc)], 0.45, {"tip": 0.8, "floor": 0.9 * sc, "boil": 0.3})
		"north_star":
			# A star rises out of her and climbs away to where it will hang.
			_star(root, Vector3(0, 1.9 * sc, 0), 1.9 * sc, 0.7, {"spin": 4.0})
			RayFx.light(root, STAR, [RayFx.column(Vector3.ZERO, 1.6 * sc, 9.0)], 0.6, {"floor": 1.4 * sc, "boil": 0.4})
			_circlet(root, 1.2 * sc, 0.25 * sc, 0.7, STAR)
		_:
			_star(root, Vector3(0, 2.2 * sc, 0), 0.8 * sc, 0.6, {"spin": 2.0})


## True North: a small star stays over her shoulder and keeps turning.
func idle(root: Node3D, _rec: Dictionary, champ) -> void:
	var sc := AbilityFx._scale(champ)
	var at := Node3D.new()
	at.position = Vector3(-0.55, 1.95, -0.25) * sc
	root.add_child(at)
	_star(at, Vector3.ZERO, 0.42 * sc, 36000.0, {"spin": 1.1, "glass": 0.6})


## Starline: a star with a comet's tail, that leaves its constellation behind.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	var big := maxf(w, 0.45) * 2.3
	var front := _star(node, Vector3.ZERO, big, 60.0, {"spin": 9.0, "snap": 0.05})
	front.rotation.x = PI / 2.0
	RayFx.light(node, STAR, [[Vector3(0, 0, 0.1), Vector3(0, 0, -2.6), big * 0.55, 0.0]], 60.0, {"tip": 0.9, "taper": 0.75, "boil": 0.7, "flow": -9.0, "foot": 0.0})
	var path := StarPath.new()
	path.kit = self
	node.add_child(path)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground == "starline":
		_star(root, Vector3.ZERO, 1.7 * sc, 0.45, {"spin": 6.0})
	_fling(root, Vector3.ZERO, 7, 0.3 * sc)


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	match rec.ground:
		"polaris":
			_ward(root, sc)
			if AbilityFx._ok(src) and src != u:
				StrandFx.cord(src, u, 0.6, STAR, [], 0.2)
		"north_star":
			_star(root, Vector3(0, 2.1 * sc, 0), 0.8 * sc, 0.7, {"spin": 4.0})
			_circlet(root, 0.85 * sc, 0.9 * sc, 0.8, STAR)
		_:
			_star(root, Vector3(0, 2.2 * sc, 0), 0.8 * sc, 0.8, {"spin": 3.0})
			_circlet(root, 0.8 * sc, 0.25 * sc, 0.6, STAR)
	return true


## Polaris Ward: a star comes down, and its constellation closes round them.
func _ward(root: Node3D, sc: float) -> void:
	var down := Node3D.new()
	down.position.y = 4.2 * sc
	root.add_child(down)
	_star(down, Vector3.ZERO, 1.05 * sc, 1.2, {"spin": 5.0})
	down.create_tween().tween_property(down, "position:y", 2.15 * sc, 0.22).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	RayFx.light(root, STAR, [RayFx.column(Vector3.ZERO, 1.3 * sc, 6.0)], 0.55, {"floor": 1.3 * sc, "boil": 0.3})
	# Seven stars, joined up, lean in over their shoulders.
	var stars := []
	var lines := []
	var dots := []
	for i in 7:
		var a := TAU * i / 7.0
		dots.append(Vector3(sin(a) * 0.95, 0.55 + 0.75 * (i % 2), cos(a) * 0.95) * sc)
	for i in 7:
		for k in 2:
			var turn := Basis(Vector3.UP, TAU * i / 7.0 + PI / 2.0 * k)
			stars.append([Transform3D(turn * Basis.from_scale(Vector3(0.42, 0.42, 1) * sc), dots[i]), 0.14 + 0.03 * i])
		lines.append([_line(dots[i], dots[(i + 1) % 7]), 0.17 + 0.03 * i, 0.12])
	PaneFx.up(root, star_mesh(), WARD, stars, 0.95, {"unfold": 1.0, "glass": 0.9})
	StrandFx.up(root, StrandFx.line(), WARD, lines, 0.9, {"draw_time": 0.08, "taper": 0.0})
	for k in 3:
		var beam := []
		var a := TAU * (k * 2 + 1) / 7.0
		beam.append([_line(dots[(k * 2 + 1) % 7], Vector3(sin(a) * 0.1, 2.0 * sc, cos(a) * 0.1)), 0.3, 0.08])
		StrandFx.up(root, StrandFx.line(), WARD, beam, 0.7, {"draw_time": 0.1})


func dress(thing, root: Node3D, rec: Dictionary) -> bool:
	if not thing is Construct:
		return false
	if rec.ground == "guiding" and thing.kind == "link":
		_link(thing)
		return true
	if rec.ground == "north_star" and thing.kind == "star":
		_beacon(thing, root)
	return false


## Guiding Link: beads of starlight run down a line that sags when slack.
func _link(thing: Construct) -> void:
	if not AbilityFx._ok(thing.caster) or not AbilityFx._ok(thing.target):
		return
	var id := thing.get_instance_id()
	var cord := StrandFx.cord(thing.caster, thing.target, thing.delay + thing.duration, STAR, [], 0.24)
	if cord == null:
		return
	cord.held = func() -> bool: return is_instance_id_valid(id)
	cord.sag = 0.25
	var over := Rider.new()
	over.who = thing.target
	over.cord = cord
	over.life = thing.delay + thing.duration
	_star(over, Vector3.ZERO, 0.6, over.life, {"spin": 2.2, "leave": 0.05})
	AbilityFx.spawn_into_world(over, thing.target.global_position)


## North Star: starlight pours down for as long as it hangs there, four rays
## of a compass turn as wide as it will stun, and it goes out in a nova.
func _beacon(thing: Construct, root: Node3D) -> void:
	var r: float = thing.ability.radius if thing.ability != null else 2.5
	var life: float = thing.delay + thing.duration
	RayFx.light(root, STAR, [RayFx.column(Vector3.ZERO, 1.5, 12.0, 0.1)], life, {"floor": r * 0.7, "boil": 0.6, "power": 0.75, "flow": -4.0})
	RayFx.light(root, STAR, [RayFx.column(Vector3.ZERO, 3.2, 12.0)], 0.5, {"boil": 0.5})
	_star(root, Vector3(0, 2.2, 0), 2.3, life, {"spin": 1.2, "leave": 0.05, "glass": 0.7})
	var dial := Turn.new()
	root.add_child(dial)
	var rays := []
	for i in 4:
		var a := TAU * i / 4.0
		rays.append([Vector3(0, 2.0, 0), Vector3(sin(a) * r * 0.95, -1.85, cos(a) * r * 0.95), 0.55 if i % 2 == 0 else 0.35, 0.15])
	RayFx.light(dial, STAR, rays, life, {"tip": 0.25, "taper": -0.7, "boil": 0.4, "power": 0.6})
	# A ring of small stars marks the edge, one lit after the other.
	var stars := []
	for i in 12:
		var a := TAU * i / 12.0
		var size := 0.5 if i % 3 == 0 else 0.3
		stars.append([Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(size, size, 1)), Vector3(sin(a) * r, 0.35, cos(a) * r)), 0.1 + 0.04 * i])
	PaneFx.up(root, star_mesh(), STAR, stars, life, {"unfold": 1.0, "glass": 0.9, "leave": 0.05})
	var end := LastLight.new()
	end.thing = thing
	end.team = thing.team
	end.total = thing.delay + thing.duration
	end.r = r
	end.kit = self
	AbilityFx.spawn_into_world(end, Vector3(thing.global_position.x, 0, thing.global_position.z))


## The star going out: what stuns whoever is still under it.
func _nova(root: Node3D, r: float) -> void:
	_star(root, Vector3(0, 1.5, 0), r * 1.7, 0.5, {"spin": 3.0, "snap": 0.1})
	RayFx.light(root, STAR, [RayFx.column(Vector3.ZERO, r * 1.1, 11.0)], 0.6, {"floor": r, "boil": 0.4})
	var rays := []
	for i in 16:
		var a := TAU * i / 16.0
		rays.append([Vector3(0, 1.4, 0), Vector3(sin(a) * r, -0.9, cos(a) * r) * (0.98 if i % 4 == 0 else 0.8), 0.6 if i % 4 == 0 else 0.35, 0.0])
	RayFx.light(root, STAR, rays, 0.55, {"tip": 0.5, "boil": 0.4})
	var ring := []
	for i in 12:
		var a := TAU * i / 12.0
		ring.append([Transform3D(PaneFx.facing(Vector3(sin(a), 0.35, cos(a))) * Basis.from_scale(Vector3(0.7, 0.7, 1)), Vector3(sin(a), 0.7, cos(a)) * r * Vector3(0.8, 1, 0.8)), 0.04])
	PaneFx.up(root, star_mesh(), STAR, ring, 0.9, {"unfold": 1.0, "glass": 0.9, "edge": 1.3})
	StrandFx.up(root, StrandFx.hoop(), STAR, [[Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.3, 0)), 0.0, 0.3]], 0.5, {"swell": Vector2(0.2, 1.0), "taper": 0.0})


# ---------------------------------------------------------------- pieces

## A compass star `size` wide around `at`: two panes crossed, so it is a star
## from every side.
func _star(root: Node3D, at: Vector3, size: float, life: float, look := {}) -> PaneFx.Panes:
	var pieces := []
	for k in 2:
		pieces.append([Transform3D(Basis(Vector3.UP, PI / 2.0 * k + 0.4) * Basis.from_scale(Vector3(size, size, 1)), Vector3.ZERO), 0.0])
	var star := PaneFx.up(root, star_mesh(), STAR, pieces, life, {"unfold": 1.0, "glass": 0.85, "edge": 1.3}.merged(look, true))
	star.position = at
	star.tall += at.y
	var glow := AbilityFx.sprite(Color(STAR[1], 0.5 if size > 0.5 else 0.25), size * 1.0, "dot", Vector3.ZERO)
	star.add_child(glow)
	if life < 60.0:
		var tw := glow.create_tween()
		tw.tween_interval(life * 0.6)
		tw.tween_property(glow.material_override, "albedo_color:a", 0.0, life * 0.4)
	return star


## A ring of light with stars set in it.
func _circlet(root: Node3D, r: float, y: float, life: float, colors: Array) -> void:
	StrandFx.up(root, StrandFx.hoop(), colors, [[Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, y, 0)), 0.0, 0.14]], life, {"swell": Vector2(0.3, 1.0), "taper": 0.0, "beads": 6.0})
	var stars := []
	for i in 6:
		var a := TAU * i / 6.0
		stars.append([Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(0.34, 0.34, 1)), Vector3(sin(a) * r, y + 0.12, cos(a) * r)), 0.05 + 0.03 * i])
	PaneFx.up(root, star_mesh(), colors, stars, life, {"unfold": 1.0, "glass": 0.9, "spin": 1.5})


## Little stars thrown off `at`.
func _fling(root: Node3D, at: Vector3, count: int, size: float) -> void:
	PaneFx.up(root, star_mesh(), STAR, PaneFx.splinters(count, at, size), 0.6, {"unfold": 1.0, "fly": 4.5, "glass": 0.9, "edge": 1.3})


static func _line(a: Vector3, b: Vector3) -> Transform3D:
	var way := b - a
	var far := maxf(way.length(), 0.01)
	return Transform3D(Basis(Quaternion(Vector3.UP, way / far)) * Basis.from_scale(Vector3(1, far, 1)), a)


## A compass star: four long points and four short, one unit tall.
static func star_mesh() -> ArrayMesh:
	var corners := []
	for i in 16:
		var a := TAU * i / 16.0
		var r: float = [0.5, 0.105, 0.24, 0.105][i % 4]
		corners.append(Vector2(sin(-a), cos(a)) * r)
	return PaneFx._made("compass_star", corners, 0.022)


## Basic attack: a four-pointed star on a straight bearing.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	_star(node, Vector3(0, 0, 0.1), 0.62, HandShots.FLIGHT, {"spin": 7.0, "snap": 0.02}).rotation.x = PI / 2.0
	HandShots.streak(node, STAR, 1.25, 0.3, Vector3(0, 0, 0.15), 9.0)
	RayFx.light(node, STAR, [[Vector3(0, 0, 0.1), Vector3(0, 0, 0.5), 0.1, 0.0]], HandShots.FLIGHT, {"foot": 0.0, "tip": 0.9, "taper": 0.9, "boil": 0.0})


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.burst(f, STAR, 6, 0.4, 0.1, 0.2)
	HandShots.hoop(f, STAR, 0.3, 0.26)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	var points := []
	for i in 8:
		var a := PI / 4.0 * i
		points.append([Vector3.ZERO, Basis(Vector3.RIGHT, -0.6) * Vector3(cos(a), sin(a), 0) * (0.75 if i % 2 == 0 else 0.32), 0.15, 0.0])
	RayFx.light(root, STAR, points, 0.28, {"tip": 0.9, "taper": 0.85, "boil": 0.1})
	_fling(root, Vector3.ZERO, 5, 0.2)



## Leaves a star every stride and joins it to the last one, wherever the
## viewer can see: an enemy's path through the fog stays hidden.
class StarPath extends SkinKit.Trail:
	const STEP := 1.15
	var kit
	var _last := Vector3.INF
	var _dot := Vector3.INF
	var _n := 0
	var _team := -1

	func _ready() -> void:
		var n := get_parent()
		while n != null and not "team" in n:
			n = n.get_parent()
		if n != null:
			_team = n.team

	func _advance(_delta: float) -> void:
		var here := global_position
		if _last == Vector3.INF:
			_last = here
		var way := here - _last
		way.y = 0.0
		if way.length() < STEP:
			return
		_last = here
		_n += 1
		var side := way.normalized().cross(Vector3.UP) * (0.34 if _n % 2 == 0 else -0.34) * (0.6 + 0.6 * RiseFx.odd(_n))
		var dot := here - way * 0.5 + side + Vector3(0, 0.25 * RiseFx.odd(_n * 3), 0)
		var before := _dot
		_dot = dot
		if not is_visible_in_tree() or (_team >= 0 and not Game.viewer_sees_landing(_team, dot)):
			_dot = Vector3.INF
			return
		var root := AbilityFx.spawn_root(dot, 1.0)
		if root == null:
			return
		var stars := []
		for k in 2:
			stars.append([Transform3D(Basis(Vector3.UP, PI / 2.0 * k + _n) * Basis.from_scale(Vector3(0.6, 0.6, 1)), Vector3.ZERO), 0.0])
		PaneFx.up(root, kit.star_mesh(), STAR, stars, 0.8, {"unfold": 1.0, "glass": 0.9, "edge": 1.3, "spin": 2.0})
		if before != Vector3.INF:
			StrandFx.up(root, StrandFx.line(), STAR, [[kit._line(before - dot, Vector3.ZERO), 0.0, 0.11]], 0.7, {"taper": 0.0})


## The linked ally's star, over their head for as long as the cord holds.
class Rider extends Node3D:
	var who
	var cord: StrandFx.Cord
	var life := 1.0
	var _t := 0.0

	func _ready() -> void:
		# Never a frame over someone the viewer can't see.
		_process(0.0)

	func _process(delta: float) -> void:
		_t += delta
		if not AbilityFx._ok(who) or not is_instance_valid(cord) or _t > life:
			queue_free()
			return
		visible = AbilityFx.viewer_sees(who)
		global_position = who.global_position + Vector3(0, 2.35 * AbilityFx._scale(who) + 0.06 * sin(_t * 3.0), 0)


## Turns slowly, like a compass finding its heading.
class Turn extends Node3D:
	func _process(delta: float) -> void:
		rotation.y += delta * 0.55


## Waits out the star and sets off its nova (not if it was taken away early).
class LastLight extends Node3D:
	var thing
	var team := 0
	var total := 1.0
	var r := 2.5
	var kit
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		if is_instance_valid(thing):
			# It is put in its place only after it is built.
			global_position = Vector3(thing.global_position.x, 0, thing.global_position.z)
			if not thing.is_queued_for_deletion():
				return
		if _t >= total - 0.15 and Game.viewer_sees_landing(team, global_position):
			var root := AbilityFx.spawn_root(global_position, 1.1)
			if root != null:
				kit._nova(root, r)
		queue_free()
