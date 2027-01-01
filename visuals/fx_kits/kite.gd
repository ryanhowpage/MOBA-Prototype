extends FxKit
## Kite's effects: her survey drones do the work. One flies out and hovers over
## what it hit, they draw a line of thrust to run along, blow everyone back with
## their jets and strafe the deck in turns, all on lime exhaust. What her kit
## keeps in the field (abilities/kits/kite_kit.gd) is drawn by drone_look() and
## thrust_look(); a skin overrides drone_body() and STRIP colors.

const LIME := ["4C8F00", "C2FF6A", "FFFFFF"]
const AMBER := ["B8640A", "FFD26A", "FFFFFF"]
## Jade hull, sand wings, lime lights: the drones that ride on her back.
const DRONE := ["33594C", "C4B596", "C2FF6A"]
const DUST := [Color("4A4F55"), Color("B9BFB2")]
const DECK := Color("59637A")


func _init() -> void:
	shader = preload("res://visuals/fx_kits/kite.gdshader")
	grounds = ["volley_run", "boost_wash", "recoil_ring", "strafe_box", "wingwash"]
	shapes = ["survey_drone"]


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"volley_run":
			PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(6, 0.35 * sc, 0.6 * sc, 1.6, 0.3), 0.45, 0.35, {"glow": 0.2})
		"boost_wash":
			# Her pack lights and the jet wash rolls away over the deck.
			FlameFx.light(root, LIME, FlameFx.ring(9, 0.5 * sc, 0.5 * sc, 1.25 * sc), 0.55)
			RayFx.light(root, LIME, [[Vector3(-0.32, 1.7, -0.25) * sc, Vector3(-0.1, -1.7, -0.1) * sc, 0.6 * sc, 0.0], [Vector3(0.32, 1.7, -0.25) * sc, Vector3(0.1, -1.7, -0.1) * sc, 0.6 * sc, 0.0]], 0.5, {"floor": 1.2 * sc, "flow": 6.0})
			PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(12, 0.5 * sc, 0.95 * sc, 4.2, 0.5), 0.75, 0.5, {"glow": 0.2})
			StrandFx.up(root, StrandFx.hoop(), LIME, _hoops(sc, 3), 0.5, {"climb": 3.0 * sc, "taper": 0.0, "swell": Vector2(1.0, 0.6)})
		"recoil_ring":
			# The drones drop to her side before they fire.
			FlameFx.light(root, LIME, FlameFx.ring(6, 0.5 * sc, 0.45 * sc, 0.8 * sc), 0.35)
		"strafe_box":
			# The swarm lifts off her back, up and out of view.
			var runs := []
			for i in 8:
				var a := TAU * i / 8.0
				var out := Vector3(cos(a), 0, sin(a) * 0.6)
				runs.append([Vector3(0, 1.3, 0) * sc, (out * 1.6 + Vector3(0, 1.6, 0)) * sc, (out * 1.1 + Vector3(0.5, 5.0, -1.0)) * sc, 0.03 * i, 0.55])
			FlockFx.fly(root, FlockFx.drone(), DRONE, runs, 0.42 * sc)
			PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(8, 0.5 * sc, 0.8 * sc, 2.4, 0.4), 0.6, 0.45, {"glow": 0.2})
		_:
			# Wingwash: a twist of air up the legs.
			StrandFx.up(root, StrandFx.helix(1.2, 1.25), LIME, _twist(sc), 0.55, {"spin": 9.0, "draw_time": 0.18, "wisp": 0.5})
			PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(5, 0.35 * sc, 0.5 * sc, 1.5, 0.25), 0.45, 0.3, {"glow": 0.2})


func _hoops(sc: float, count: int) -> Array:
	var out := []
	for i in count:
		out.append([Transform3D(Basis.from_scale(Vector3(0.85, 1, 0.85) * sc), Vector3(0, 0.15, 0)), 0.09 * i, 0.16 * sc])
	return out


func _twist(sc: float) -> Array:
	var out := []
	for i in 2:
		out.append([Transform3D(Basis(Vector3.UP, PI * i) * Basis.from_scale(Vector3(0.6, 1.0, 0.6) * sc), Vector3(0, 0.05, 0)), 0.0, 0.16 * sc])
	return out


## Drone Volley leaves on a jet of light.
func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "volley_run":
		return
	var sc := AbilityFx._scale(u)
	var way := AbilityFx.aim_dir(ev, u)
	var from := Vector3(0, 1.15 * sc, 0) + way * 0.4
	RayFx.light(root, LIME, [[from, way * 2.2 * sc, 0.55 * sc, 0.0]], 0.3, {"tip": 0.8, "taper": 0.6})
	AbilityFx.flash(root, from, rec.color, 1.0 * sc, 0.16)


## One survey drone with its burners lit.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	drone_body(node, rec, w * 1.7)
	RayFx.light(node, LIME, _jets(w * 1.7, 2.6), 60.0, {"tip": 0.9, "taper": 0.7, "flow": 6.0})
	node.add_child(AbilityFx.sprite(Color(LIME[1]), w * 1.1, "smoke", Vector3(0, 0, -w * 0.6)))


func _jets(size: float, far: float) -> Array:
	var out := []
	for s in [-1.0, 1.0]:
		out.append([Vector3(0.12 * s, 0, -0.42) * size, Vector3(0, 0, -far * size), size * 0.24, 0.0])
	return out


## The drone itself, nose toward +Z, `size` m wide, for as long as `node` lives.
func drone_body(node: Node3D, _rec: Dictionary, size: float) -> void:
	FlockFx.fly(node, FlockFx.drone(), DRONE, [[Vector3.ZERO, Vector3(0, 0, 0.02), Vector3(0, 0, 0.04), 0.0, 3600.0]], size, {"life": 3600.0, "bob": 0.0, "strength": 0.0})


## Outer glow, body and heart of the light under a hovering drone.
func drone_light(_rec: Dictionary) -> Array:
	return LIME


## How high a drone flies.
const HIGH := 1.5


## A drone out in the field, every frame. The circle under it is what it slows.
func drone_look(z: KiteKit.Drone, rec: Dictionary, delta: float) -> void:
	var look: Dictionary = z.get_meta("look", {})
	if look.is_empty():
		var body := Node3D.new()
		body.top_level = true
		z.add_child(body)
		body.global_position = z.global_position + Vector3(0, HIGH * 0.7, 0)
		drone_body(body, rec, 1.05)
		look.body = body
		look.beam = RayFx.light(z, drone_light(rec), [[Vector3(0, HIGH, 0), Vector3(0, -HIGH + 0.08, 0), 1.0, 0.0]], 3600.0, {"floor": 0.7, "tip": 0.5, "boil": 0.3, "flow": 3.0})
		look.floor = AbilityFx.ground_decal(z, Vector3.ZERO, rec, z.radius, Color(LIME[1]), "wingwash")
		var slows := AbilityData.new()
		slows.slow_pct = 0.1
		AbilityFx.mark_zone(look.floor, z.team, slows)
		look.t = 0.0
		z.set_meta("look", look)
	look.t += delta
	var b: Node3D = look.body
	var still: bool = z.state == KiteKit.Drone.HOVER
	# It banks after the spot it is told, so steps between snapshots don't show.
	var to := z.global_position + Vector3(0, HIGH + 0.12 * sin(look.t * 3.4), 0)
	var was := b.global_position
	b.global_position = was.lerp(to, 1.0 - exp(-delta * (8.0 if still else 22.0)))
	var way := b.global_position - was
	way.y = 0.0
	if way.length() > 0.02:
		b.rotation = Vector3(0, lerp_angle(b.rotation.y, atan2(way.x, way.z), minf(delta * 14.0, 1.0)), 0)
	elif still:
		b.rotation.y += delta * 0.9
	var home: bool = z.state == KiteKit.Drone.BACK
	look.beam.visible = not home
	# It dims in its last second.
	look.beam.power = clampf(z.left, 0.3, 1.0)
	look.floor.set_shader_parameter("fade", 0.0 if home else clampf(z.left, 0.35, 1.0))


## The line of thrust, every frame: as wide and as long as what speeds up.
func thrust_look(z: KiteKit.Thrust, rec: Dictionary, delta: float) -> void:
	if not z.has_meta("strip"):
		z.set_meta("strip", StripFx.lay(z, StripFx.THRUST, thrust_colors(rec), z.team, 0))
		z.set_meta("grown", 0.0)
	var strip: StripFx = z.get_meta("strip")
	# It is drawn out behind the drones as they go.
	var grown := minf(z.get_meta("grown") + delta * 24.0, z.length())
	z.set_meta("grown", grown)
	strip.fit(z.dir, z.radius * 2.0, grown + z.radius * 2.0, -z.radius)
	strip.fade(clampf(z.left / 0.4, 0.0, 1.0))


func thrust_colors(_rec: Dictionary) -> Array:
	return LIME


func moment(what: String, _ev: Dictionary, _u, _target, root: Node3D, rec: Dictionary) -> void:
	if what != "recall" and what != "home":
		return
	# It drops its load of light and turns for home.
	StrandFx.up(root, StrandFx.hoop(), drone_light(rec), [[Transform3D(Basis.from_scale(Vector3.ONE * 1.1), Vector3(0, HIGH, 0)), 0.0, 0.2]], 0.35, {"taper": 0.0, "swell": Vector2(0.3, 1.0)})
	PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(6, 0.3, 0.6, 1.8, 0.3), 0.45, 0.35, {"glow": 0.2})


## Recoil Blast: every jet fires at the deck at once.
func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	WaveFx.roll(root, LIME, [[r, 1.0, 0.0], [r * 0.96, 0.6, 0.1]], 0.5, {"depth": 0.12, "swell": Vector2(0.15, 1.0), "veil": 0.7})
	PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(18, r * 0.3, 1.25, r * 2.0, 0.9), 0.85, 0.6, {"glow": 0.2})
	FlameFx.light(root, LIME, FlameFx.ring(10, r * 0.34, 0.6, 1.0), 0.45)
	TossFx.fling(root, RiseFx.slab(), DECK, Color(LIME[1]), 12, Vector3(0, 0.15, 0), {"out": r * 1.7, "up": 3.4, "ring": r * 0.35, "size": 0.26, "life": 0.7, "heat": 0.25})
	# The drones are thrown back by their own blast, then climb away.
	var runs := []
	for i in 6:
		var a := TAU * (i + 0.5) / 6.0
		var way := Vector3(cos(a), 0, sin(a))
		runs.append([way * 0.4 + Vector3(0, 0.9, 0), way * r * 1.05 + Vector3(0, 0.2, 0), way * r * 0.75 + Vector3(0, 2.7 - 0.9 * maxf(way.z, 0.0), 0), 0.0, 0.7])
	FlockFx.fly(root, FlockFx.drone(), DRONE, runs, 0.46)


## Swarm Barrage: drones circle over the box and peel off in turns, each one
## swooping to the deck, firing, and climbing out the other side.
func fill(field, zone: Node3D, _rec: Dictionary) -> void:
	var r: float = field.ability.radius
	var from: float = field.ability.delay
	var last := maxf(field.ability.duration, 0.4) + from
	const TOP := 3.0
	const RUN := 0.8
	FlockFx.circle(zone, FlockFx.drone(), DRONE, 7, r * 0.85, TOP, 0.8, 0.44, 1.9, last, {"wide": Vector2(1.25, 1.0), "tail": 0.25})
	var runs := []
	var fires := []
	var puffs := []
	var shots := []
	var n := clampi(int((last - from) / 0.15), 3, 32)
	for i in n:
		var a := i * 2.39996
		var spot := Vector3(cos(a * 1.7), 0, sin(a * 1.7)) * r * 0.8 * sqrt(RiseFx.odd(i * 3 + 1))
		var in_ := Vector3(cos(a), 0, sin(a)) * r * 0.9 + Vector3(0, TOP, 0)
		var out := Vector3(cos(a + 2.6), 0, sin(a + 2.6)) * r * 0.9 + Vector3(0, TOP, 0)
		var low := spot + Vector3(0, 0.75, 0)
		var at := from * 0.4 + maxf(last - from - 0.35, 0.0) * i / n
		# Halfway along its run a drone is at `low`, over the spot it fires on.
		runs.append([in_, low * 2.0 - (in_ + out) * 0.5, out, at, RUN])
		var lands := at + RUN * 0.42
		var back := (in_ - low) * 0.42
		shots.append([spot + Vector3(back.x, back.y, back.z), -back, 0.36, lands - 0.04])
		fires.append([spot, 0.55, 0.75 * (1.0 - 0.3 * maxf(spot.z / maxf(r, 0.01), 0.0)), lands])
		puffs.append([spot + Vector3(0, 0.15, 0), Vector3(0, 0.8, 0), 0.95, lands])
	FlockFx.fly(zone, FlockFx.drone(), DRONE, runs, 0.5, {"life": last, "tail": 0.2, "thick": 0.6})
	RayFx.light(zone, AMBER, shots, 0.2, {"tip": 0.3, "taper": 0.3})
	PuffFx.burst(zone, DUST[0], DUST[1], puffs, 0.6, 0.45, {"glow": 0.2})
	FlameFx.light(zone, LIME, fires, 0.34)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground != "volley_run":
		return
	TossFx.fling(root, TossFx.shard(), Color("3A4038"), Color(AMBER[1]), 9, Vector3.ZERO, {"out": 4.0, "up": 2.6, "size": 0.13 * sc, "life": 0.55, "heat": 1.4})
	AbilityFx.flash(root, Vector3.ZERO, Color(AMBER[1]), 1.5 * sc, 0.16)
	PuffFx.burst(root, DUST[0], DUST[1], [[Vector3(0, -0.6, 0), Vector3(1.4, 0.8, 0), 0.8 * sc, 0.0], [Vector3(0, -0.6, 0), Vector3(-1.4, 0.7, 0), 0.8 * sc, 0.02], [Vector3(0, -0.5, -0.2), Vector3(0, 1.4, -0.5), 0.9 * sc, 0.0]], 0.5, 0.4, {"glow": 0.25})


## Basic attack: the drone that darts forward spits a pair of tracers.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	for s in [-1.0, 1.0]:
		var at := Vector3(0.09 * s, 0, 0.12)
		HandShots.streak(node, LIME, 1.3, 0.2, at, 9.0)
		PaneFx.up(node, PaneFx.shard(), LIME, [[Transform3D(Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3(0.12, 0.42, 1)), at), 0.0]], HandShots.FLIGHT, {"glass": 1.0, "edge": 1.4, "snap": 0.02})


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.hoop(f, LIME, 0.26, 0.2)
	HandShots.burst(f, LIME, 5, 0.4, 0.1, 0.16)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.burst(root, LIME, 7, 0.6, 0.12, 0.26, -0.6)
	TossFx.fling(root, TossFx.shard(), DECK, Color(LIME[1]), 5, Vector3.ZERO, {"size": 0.14, "out": 2.4, "up": 2.4, "life": 0.5})
	HandShots.hoop(root, LIME, 0.34, 0.22, 0.0)
