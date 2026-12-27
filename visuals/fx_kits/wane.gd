extends FxKit
## Wane's effects: doors of starry night, a pool of dark and stars that fall.

## Behind the tear, its glow, its lip.
const NIGHT := ["0A0420", "8E50F0", "F0E6FF"]
## Glow, body and heart of a line or a ray of starlight.
const STARLIGHT := ["5A22B0", "B07CFF", "FBF6FF"]
## Tongues of night that sway like a dark fire.
const TONGUE := {"tongue": 1.0, "rag": 0.8}
const SILVER := Color("E8ECF4")
const VIOLET := Color("AE6BFF")
const FOG := [Color("120828"), Color("4B2590")]

static var _star_mesh: ArrayMesh


func _init() -> void:
	shader = preload("res://visuals/fx_kits/wane.gdshader")
	grounds = ["lightless", "shade_pool", "starfall", "eleventh_hour"]
	shapes = ["dark_star"]


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"shade_pool":
			RiftFx.open(root, NIGHT, RiftFx.ring(5, 0.7 * sc, 0.34 * sc, 1.2 * sc, 0.25), 0.6, TONGUE)
			PuffFx.burst(root, FOG[0], FOG[1], PuffFx.ring(7, 0.4 * sc, 0.9 * sc, 1.8, 0.3), 0.8, 0.6)
		"starfall":
			_door(root, sc)
		"eleventh_hour":
			_nightfall(root, sc)
		_:
			RiftFx.open(root, NIGHT, RiftFx.ring(5, 0.62 * sc, 0.26 * sc, 1.1 * sc, 0.45), 0.5, TONGUE)
			_stars(root, 5, Vector3(0, 0.9, 0) * sc, 0.16 * sc, 2.4, 2.6)


## She steps through a door in the night: tall, and full of stars.
func _door(root: Node3D, sc: float) -> void:
	RiftFx.open(root, NIGHT, [[Vector3(0, 0.02, -0.15), 1.15 * sc, Vector3(0, 2.5 * sc, 0), 0.0]], 0.75)
	StrandFx.up(root, StrandFx.helix(1.5, 0.55), STARLIGHT, [[Transform3D(Basis.from_scale(Vector3(0.85, 2.3, 0.85) * sc), Vector3.ZERO), 0.0, 0.13]], 0.65, {"spin": 5.0, "draw_time": 0.3})
	_stars(root, 8, Vector3(0, 1.1, 0) * sc, 0.17 * sc, 2.6, 2.2)


## The sun goes black over her head and the dark rolls out from under it.
func _nightfall(root: Node3D, sc: float) -> void:
	RiftFx.sun(root, NIGHT, [[Vector3(0, 3.1 * sc, -0.7), 1.7 * sc, Vector3.UP, 0.0]], 1.5, {"halo": 1.5})
	var beams := []
	for i in 9:
		var a := TAU * i / 9.0
		beams.append([Vector3(0, 3.1 * sc, -0.72) + Vector3(cos(a), sin(a), 0) * 0.85 * sc, Vector3(cos(a), sin(a), 0) * (1.3 if i % 2 == 0 else 0.8) * sc, 0.22 * sc, 0.12])
	RayFx.light(root, STARLIGHT, beams, 1.2, {"flow": 2.0, "tip": 0.8, "taper": 0.9, "foot": 0.02})
	RiftFx.open(root, NIGHT, RiftFx.ring(10, 1.25 * sc, 0.5 * sc, 2.1 * sc, 0.3, 0.08), 1.15, TONGUE)
	PuffFx.burst(root, FOG[0], FOG[1], PuffFx.ring(20, 0.9 * sc, 2.5 * sc, 8.0, 0.4, 0.05), 1.4, 0.55)
	var hoops := []
	for i in 2:
		hoops.append([Transform3D(Basis.from_scale(Vector3(4.2, 1, 4.2) * sc), Vector3(0, 0.35, 0)), 0.15 * i, 0.22])
	StrandFx.up(root, StrandFx.hoop(), STARLIGHT, hoops, 0.9, {"swell": Vector2(0.2, 1.0), "taper": 0.0, "wisp": 0.6})
	_stars(root, 12, Vector3(0, 2.2, -0.4) * sc, 0.2 * sc, 3.2, 1.8)


## Shade Pool and Starfall Step need the landing point.
func acted(ev: Dictionary, u, _root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "starfall":
		return
	var to := AbilityFx.blink_dest(ev, u.global_position)
	if not Game.viewer_sees_landing(u.team, to):
		return
	var out := AbilityFx.spawn_root(to, 1.2)
	if out != null:
		_door(out, AbilityFx._scale(u))


## Where she stood, the sky lets go of a star: it falls for the whole delay.
func warn(area, tel: Node3D, _rec: Dictionary) -> void:
	var wait := maxf(area.delay, 0.1)
	var fall := Node3D.new()
	tel.add_child(fall)
	fall.position = Vector3(2.2, 9.5, -4.2)
	var way := fall.position.normalized()
	var big: float = clampf(area.radius * 0.45, 0.7, 1.4)
	RiseFx.up(fall, star(), VIOLET, SILVER, [[Transform3D(Basis.from_scale(Vector3.ONE * big), Vector3(0, -big * 0.5, 0)), 0.0]], 60.0, 1.6)
	RayFx.light(fall, STARLIGHT, [[-way * 0.2, way * 4.2, big * 1.1, 0.0]], 60.0, {"flow": -9.0, "tip": 0.7, "taper": 0.8, "foot": 0.03})
	fall.create_tween().tween_property(fall, "position", Vector3(0, 0.3, 0), wait).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	# Small stars stand on the rim and wait for it.
	var r: float = area.radius * 0.72
	var marks := []
	for i in 8:
		var a := TAU * i / 8.0
		marks.append([Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3.ONE * 0.34), Vector3(cos(a) * r, 0.12, sin(a) * r)), wait * 0.6 * i / 8.0])
	RiseFx.up(tel, star(), VIOLET, SILVER, marks, wait + 0.15, 1.2)


func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	RayFx.light(root, STARLIGHT, [RayFx.column(Vector3(0, 0, -0.1), r * 0.8, r * 3.2)], 0.55, {"flow": 8.0, "tip": 0.8, "taper": 0.4, "floor": r * 0.75})
	# Night splits open around the crater, and the star breaks in pieces.
	RiftFx.open(root, NIGHT, RiftFx.ring(9, r * 0.62, r * 0.24, r * 0.95, 0.55, 0.03), 0.85, TONGUE)
	RiseFx.up(root, star(), VIOLET, SILVER, RiseFx.ring(7, r * 0.45, Vector3(0.62, 0.62, 0.62), 0.6, 0.02), 0.75, 1.2)
	_stars(root, 16, Vector3(0, 0.4, 0), 0.26, 4.6, 5.0)
	StrandFx.up(root, StrandFx.hoop(), STARLIGHT, [[Transform3D(Basis.from_scale(Vector3(r, 1, r) * 0.8), Vector3(0, 0.3, 0)), 0.0, 0.25], [Transform3D(Basis.from_scale(Vector3(r, 1, r) * 0.6), Vector3(0, 0.8, 0)), 0.06, 0.16]],
		0.5, {"swell": Vector2(0.25, 1.0), "taper": 0.0})
	PuffFx.burst(root, FOG[0], FOG[1], PuffFx.ring(9, r * 0.4, r * 0.6, 2.4, 0.9, 0.05), 0.9, 0.5)


## Shade Pool: the deck opens on the night sky. Slits of dark stand around the
## rim and fog spills over it for as long as it lasts.
func fill(field, zone: Node3D, _rec: Dictionary) -> void:
	var r: float = field.ability.radius
	var from: float = field.ability.delay
	var last := maxf(field.ability.duration, 0.3)
	RiftFx.open(zone, NIGHT, RiftFx.ring(11, r * 0.80, 0.30, 1.25, 0.25, from), last, TONGUE)
	var fog := []
	var waves := maxi(int(last / 0.9), 1)
	for i in waves:
		for p: Array in PuffFx.disc(8, r * 0.78, r * 0.62, 0.55, from + i * 0.9):
			fog.append(p)
	PuffFx.burst(zone, FOG[0], FOG[1], fog, minf(last, 1.7), 0.42, {"rise": 0.12, "grow": 1.5})


## A dead star: a black heart in a burning rim, dragging the light behind it.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	var back := Vector3.FORWARD
	RayFx.light(node, STARLIGHT, [[Vector3(0, 0, 0.1), back * 3.4, w * 1.5, 0.0]], 60.0, {"flow": 8.0, "tip": 0.75, "taper": 0.7, "foot": 0.05})
	RiftFx.open(node, NIGHT, [[Vector3(0, 0, -0.1), w * 0.75, back * 2.4, 0.0]], 60.0, {"rag": 0.9})
	RiftFx.sun(node, NIGHT, [[Vector3.ZERO, w * 1.15, Vector3.UP, 0.0]], 60.0, {"halo": 1.3})
	TrackFx.shot(node, 1.5, _leave_dark, 0.7)


func _leave_dark(root: Node3D, way: Vector3, n: int) -> void:
	var side := way.cross(Vector3.UP) * (0.22 if n % 2 == 0 else -0.22)
	RiftFx.open(root, NIGHT, [[side, 0.22, Vector3(0, 0.95, 0) - way * 0.35, 0.0]], 0.55)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground == "shade_pool":
		return
	# It goes out in the target's chest and the dark cracks away from it.
	var cracks := []
	for i in 6:
		var a := TAU * i / 6.0 + 0.4
		var way := Vector3(cos(a), sin(a) * 0.9, 0.25 * sin(a * 2.0))
		cracks.append([way * 0.22 * sc, 0.22 * sc, way * (0.95 + 0.35 * RiseFx.odd(i)) * sc, 0.02 * i])
	RiftFx.open(root, NIGHT, cracks, 0.5)
	RiftFx.sun(root, NIGHT, [[Vector3(0, 0, 0.1), 0.75 * sc, Vector3.UP, 0.0]], 0.4, {"halo": 1.4})
	_stars(root, 7, Vector3.ZERO, 0.2 * sc, 3.4, 2.6, -0.95 * sc)


## Dark Adaptation: the night looks back. An eye opens over whoever didn't
## see her, and its light falls on them.
func struck(_ev: Dictionary, _u, target, root: Node3D, _rec: Dictionary) -> bool:
	var sc := AbilityFx._scale(target)
	var at := Vector3(0, 2.75 * sc, -0.55)
	RiftFx.open(root, NIGHT, [[at - Vector3(1.05 * sc, 0, 0), 0.85 * sc, Vector3(2.1 * sc, 0, 0), 0.0]], 1.15, {"rag": 0.25, "halo": 0.7})
	var iris := Transform3D(Basis(Vector3.RIGHT, PI / 2.0 - 0.8) * Basis.from_scale(Vector3.ONE * 0.27 * sc), at + Vector3(0, 0.02, 0.12))
	StrandFx.up(root, StrandFx.hoop(), STARLIGHT, [[iris, 0.12, 0.17 * sc]], 0.85, {"taper": 0.0, "swell": Vector2(0.3, 1.0)})
	RayFx.light(root, STARLIGHT, [[Vector3(0, 0.1, -0.2), at - Vector3(0, 0.45, -0.2), 1.1 * sc, 0.12]], 0.75, {"flow": 3.0, "taper": 0.75, "tip": 0.2, "foot": 0.25, "boil": 0.4, "power": 0.55})
	RiftFx.open(root, NIGHT, RiftFx.ring(5, 0.75 * sc, 0.2 * sc, 0.75 * sc, 0.3, 0.12), 0.6, TONGUE)
	return true


func _stars(root: Node3D, count: int, at: Vector3, size: float, out: float, up: float, deck := 0.05) -> void:
	TossFx.fling(root, star(), VIOLET, SILVER, count, at, {"size": size * 1.6, "out": out, "up": up, "life": 0.95, "heat": 1.0, "metal": 0.0, "gravity": 6.0, "drag": 2.0, "deck": deck})


## A star with six long points, one unit tall, standing on its lowest.
static func star() -> ArrayMesh:
	if _star_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var mid := Vector3(0, 0.5, 0)
		for axis: Vector3 in [Vector3.UP, Vector3.DOWN, Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
			var a := axis.cross(Vector3(axis.z, axis.x, axis.y)) * 0.10
			var b := axis.cross(a.normalized()) * 0.10
			var tip := mid + axis * (0.5 if axis.y != 0.0 else 0.34)
			for c in [[a, b], [b, -a], [-a, -b], [-b, a]]:
				RiseFx._face(st, [mid + axis * 0.03 + c[0], tip, mid + axis * 0.03 + c[1]])
		_star_mesh = st.commit()
	return _star_mesh


## Basic attack: a small dark star that drinks the light it passes.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	RayFx.light(node, STARLIGHT, [[Vector3(0, 0, 0.05), Vector3(0, 0, -1.25), 0.4, 0.0]], HandShots.FLIGHT, {"flow": 8.0, "tip": 0.75, "taper": 0.75, "foot": 0.05})
	RiftFx.open(node, NIGHT, [[Vector3(0, 0, -0.05), 0.2, Vector3(0, 0, -0.85), 0.0]], HandShots.FLIGHT, {"rag": 0.9})
	RiftFx.sun(node, NIGHT, [[Vector3.ZERO, 0.4, Vector3.UP, 0.0]], HandShots.FLIGHT, {"halo": 1.2})
	AbilityFx.particles(node, {"tex": "star", "col": Color(1.4, 1.3, 1.8), "sphere": 0.12, "amount": 7, "life": 0.45, "speed": 0.3, "spread": 180.0, "size": 0.1, "world": true})


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.hoop(f, STARLIGHT, 0.32, 0.26)
	PuffFx.burst(f, FOG[0], FOG[1], HandShots.puffs(5, 0.26, 0.8, 1.3), 0.35, 0.6)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	# It tears a slit in the dark that snaps shut.
	RiftFx.open(root, NIGHT, [[Vector3(-0.12, -0.4, 0.1), 0.3, Vector3(0.25, 0.85, 0), 0.0]], 0.35, {"rag": 0.9})
	_stars(root, 6, Vector3.ZERO, 0.11, 2.2, 1.6, -1.0)
	HandShots.burst(root, STARLIGHT, 6, 0.5, 0.12, 0.26, -0.6)
