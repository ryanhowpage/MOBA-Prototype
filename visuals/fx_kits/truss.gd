extends FxKit
## Truss's effects: a field engineer drawing in light and welding it solid.
## Blueprint lines stand up where something is about to be built, a welding
## arc jumps there from his hand, and what he builds goes off in lightning.
## The turret's bolt and pulse, the mine's blast and the Keystone's landing
## are in visuals/truss_fx.gd, which uses weld(), arcs() and blueprint() here.

const STEEL := Color("4E6E62")
const ARC := Color("4CFFC5")
const AMBER := Color("FFC43A")
const DECK := Color("59637A")
const DUST := [Color("56605C"), Color("C2CEC4")]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/truss.gdshader")
	grounds = ["dug_in", "arc_turret", "blast_wall", "tripwire", "keystone"]


static func dust(root: Node3D, puffs: Array, life := 0.8, thick := 0.4) -> void:
	PuffFx.burst(root, DUST[0], DUST[1], puffs, life, thick, {"dense": 0.15})


## Hot metal off a weld.
static func weld(root: Node3D, at: Vector3, n: int, out := 3.0, up := 3.2, delay := 0.0) -> void:
	TossFx.fling(root, TossFx.shard(), STEEL, AMBER, n, at, {"out": out, "up": up, "size": 0.12, "life": 0.55, "heat": 1.8, "delay": delay})


## Lightning standing around a spot, `r` wide and `tall` high.
static func arcs(root: Node3D, r: float, tall: float, count: int, life := 0.4) -> void:
	var up := []
	for i in count:
		var a := TAU * (i + 0.6 * RiseFx.odd(i)) / count
		var out := Vector3(sin(a), 0, cos(a))
		var lean := Basis(out.cross(Vector3.UP).normalized(), 0.35 - 0.7 * RiseFx.odd(i * 3))
		up.append([Transform3D(lean * Basis.from_scale(Vector3(1, tall * (0.7 + 0.5 * RiseFx.odd(i * 5)) * (1.0 - 0.35 * maxf(out.z, 0.0)), 1)),
			out * r * (0.85 + 0.15 * RiseFx.odd(i * 7))), 0.05 * RiseFx.odd(i * 2), 0.24])
	StrandFx.up(root, StrandFx.line(), StrandFx.tint(ARC), up, life, {"wriggle": 0.26, "wriggle_size": 3.2, "draw_time": 0.05})


## The drawing of a thing `wide` across and `tall`, line by line.
static func blueprint(root: Node3D, wide: float, tall: float, life: float) -> void:
	var posts := []
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		posts.append([Transform3D(Basis.from_scale(Vector3(1, tall, 1)), Vector3(sin(a), 0, cos(a)) * wide), 0.03 * i, 0.12])
	StrandFx.up(root, StrandFx.line(), StrandFx.tint(ARC), posts, life, {"draw_time": 0.18, "taper": 0.0})
	var hoops := []
	for i in 3:
		hoops.append([Transform3D(Basis.from_scale(Vector3(wide, 1, wide)), Vector3(0, tall * (0.06 + 0.46 * i), 0)), 0.06 + 0.07 * i, 0.12])
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(ARC), hoops, life - 0.1, {"draw_time": 0.18, "beads": 4.0, "bead_speed": 1.6})


## Adds to an Arc Turret's bolt in flight (`packet` moves with it), and to where
## it hits, flying `way`.
func rivet(_packet: Node3D) -> void:
	pass


func stuck(_root: Node3D, _way: Vector3) -> void:
	pass


## What a construct does all at once (TrussFx.shock), `r` wide. True when this
## is the whole picture.
func shock(_root: Node3D, _r: float, _cue: String) -> bool:
	return false


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	if rec.ground == "dug_in":
		# Dug In: his position closes around him.
		blueprint(root, 1.0 * sc, 1.9 * sc, 0.8)
		RiseFx.up(root, RiseFx.plate(), STEEL, AMBER, RiseFx.ring(6, 1.15 * sc, Vector3(0.75, 0.6, 0.7) * sc, 0.08, 0.05, 0.0), 0.8, 0.5, 0.86)
		return
	weld(root, Vector3(0, 1.1, 0) * sc, 8, 2.2, 2.8)
	AbilityFx.flash(root, Vector3(0, 1.1, 0) * sc, ARC, 1.2 * sc, 0.18)
	arcs(root, 0.55 * sc, 1.5 * sc, 4, 0.28)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	var from: Vector3 = root.global_position
	var to := Vector3(float(ev.get("px", from.x)) - from.x, 0, float(ev.get("pz", from.z)) - from.z).limit_length(float(ev.get("rng", 8.0)))
	# A mine is hidden: only his own side sees where it goes. The rest shows
	# where the viewer can see.
	if AbilityFx.is_hostile(u.team) if rec.ground == "tripwire" else not Game.viewer_sees_landing(u.team, from + to):
		return
	if to.length() > 0.6:
		_jump(root, Vector3(0, 1.2, 0), to + Vector3(0, 0.4, 0))
	var spot := AbilityFx.spawn_root(from + to, 1.6)
	if spot == null:
		return
	match rec.ground:
		"arc_turret":
			var a = AbilityFx._ability_of(u, "Q")
			blueprint(spot, 0.7, 1.35, (a.build_time if a != null else 0.5) + 0.25)
			_welding(spot, 0.5, 0.5)
		"blast_wall":
			var a = AbilityFx._ability_of(u, "W")
			_wall_lines(spot, AbilityFx.aim_dir(ev, u), float(ev.get("wall_length", a.wall_length if a != null else 5.0)), float(ev.get("dl", 0.4)) + 0.12)
		"tripwire":
			blueprint(spot, 0.45, 0.4, 0.6)
			weld(spot, Vector3(0, 0.2, 0), 6, 1.8, 2.4)
		"keystone":
			var wait := maxf(float(ev.get("dl", 1.0)), 0.3)
			blueprint(spot, 0.85, 2.9, wait)
			_welding(spot, 0.9, wait)
			RayFx.light(spot, StrandFx.tint(AMBER), [RayFx.column(Vector3.ZERO, 0.9, 10.0)], wait + 0.1, {"floor": 1.2})


## A welding arc from his hand to the work.
func _jump(root: Node3D, a: Vector3, b: Vector3) -> void:
	var way := b - a
	var turned := Basis(Quaternion(Vector3.UP, way.normalized())) * Basis.from_scale(Vector3(1, way.length(), 1))
	StrandFx.up(root, StrandFx.line(), StrandFx.tint(ARC), [[Transform3D(turned, a), 0.0, 0.32], [Transform3D(turned, a), 0.05, 0.16]], 0.3,
		{"wriggle": 0.15, "wriggle_size": 9.0, "draw_time": 0.05})


func _welding(root: Node3D, r: float, secs: float) -> void:
	var p := AbilityFx.particles(root, {"tex": "spark", "col": Color(AMBER, 1.0), "size": 0.10, "amount": 26, "life": 0.4, "ring": [r * 0.4, r],
		"pos": Vector3(0, 0.5, 0), "dir": Vector3.UP, "spread": 65.0, "speed": 3.4, "gravity": Vector3(0, -9, 0)})
	p.create_tween().tween_callback(p.set_emitting.bind(false)).set_delay(secs)


## The wall's posts and rails, drawn where it is about to come up.
func _wall_lines(root: Node3D, way: Vector3, long: float, life: float) -> void:
	var across := Vector3(-way.z, 0, way.x)
	var n := maxi(int(long), 3)
	var posts := []
	for i in n + 1:
		posts.append([Transform3D(Basis.from_scale(Vector3(1, 1.9, 1)), across * long * (float(i) / n - 0.5)), 0.02 * absf(i - n * 0.5), 0.13])
	StrandFx.up(root, StrandFx.line(), StrandFx.tint(ARC), posts, life, {"draw_time": 0.14, "taper": 0.0})
	var rails := []
	var along := Basis(Quaternion(Vector3.UP, across)) * Basis.from_scale(Vector3(1, long, 1))
	for y in [0.08, 1.0, 1.9]:
		rails.append([Transform3D(along, across * long * -0.5 + Vector3(0, y, 0)), 0.03, 0.13])
	StrandFx.up(root, StrandFx.line(), StrandFx.tint(ARC), rails, life, {"draw_time": 0.16, "taper": 0.0, "beads": 5.0, "bead_speed": 2.0})


## The Blast Wall slams up: dust and hot metal along its whole foot. `root`
## has the wall along its X axis.
func dress(thing, root: Node3D, rec: Dictionary) -> bool:
	if rec.ground != "blast_wall":
		return false
	var long: float = Game.flat_dist(thing.a, thing.b)
	var wait: float = 0.0 if thing._up else maxf(thing.delay, 0.0)
	var at := AbilityFx.spawn_root(Vector3((thing.a.x + thing.b.x) * 0.5, 0, (thing.a.z + thing.b.z) * 0.5), 1.4 + wait)
	if at == null or not Game.viewer_sees_landing(thing.team, at.global_position):
		return false
	var line: Vector3 = (thing.b - thing.a).normalized()
	var out := line.cross(Vector3.UP)
	var puffs := []
	var slabs := []
	for i in 14:
		var s := 1.0 if i % 2 == 0 else -1.0
		var x := long * ((i + 0.5) / 14.0 - 0.5)
		puffs.append([line * x + out * 0.35 * s + Vector3(0, 0.25, 0), out * s * 2.6 + Vector3(0, 0.6, 0), 1.2, wait])
		if i % 4 in [0, 3]:
			slabs.append([Transform3D(Basis(Vector3.UP, atan2(out.x * s, out.z * s)) * Basis(Vector3.RIGHT, 0.7) * Basis.from_scale(Vector3(0.95, 0.6, 0.9)), line * x + out * 0.6 * s), wait])
	dust(at, puffs)
	RiseFx.up(at, RiseFx.slab(), DECK, AMBER, slabs, 0.7, 0.3, 0.87)
	for k in [-0.3, 0.0, 0.3]:
		weld(at, line * long * k + Vector3(0, 0.4, 0), 6, 3.4, 4.4, wait)
	return false


func hit(root: Node3D, _rec: Dictionary, sc: float, _u, _src) -> void:
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(ARC), [[Transform3D(Basis(Vector3.RIGHT, 0.4) * Basis.from_scale(Vector3.ONE * 0.8 * sc)), 0.0, 0.22],
		[Transform3D(Basis(Vector3.BACK, 0.9) * Basis.from_scale(Vector3.ONE * 0.7 * sc), Vector3(0, 0.2, 0)), 0.04, 0.18]], 0.35, {"wriggle": 0.2, "wriggle_size": 3.5, "spin": 8.0})
	weld(root, Vector3.ZERO, 6, 2.6, 2.6)
