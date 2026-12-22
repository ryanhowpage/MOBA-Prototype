class_name ReactorModel
extends RefCounted
## Models of the two capture objectives (entities/capture_reactor.gd): The
## Delta's Reactor ("delta_reactor") and the Spire Beacon ("spire_beacon"),
## each with the deck it stands on. Presentation only. build() returns a
## Node3D named "Model" wearing its sculpted meshes (NpcSculpt,
## tools/npc_meshes); without them the simple parts below draw.
##
## The objective drives these nodes by name:
##   Core              the energy core; its material is the core light
##   Light0, Light1..  indicator lights, recolored with the state
##   Halo0, Halo1      Beacon: gimbal rings the objective spins about Y
##   Deck              floor plating, scaled to the capture radius
## Pivots for animation, at rest unless something moves them:
##   Fin0..Fin2        Reactor: containment arms, hinged at the plinth
##   Cap, Injector     Reactor: the crown over the core, the rod hanging in it
##   CageA, CageB      Reactor: two loose rings round the core
##   Claw0..Claw3      Beacon: the claws that hold the crystal

## Capture radius each deck is modeled at.
const DECK_RADIUS := {"delta_reactor": 6.0, "spire_beacon": 5.0}
const INK := 0.026
## The Relay gate's ancient alloy, with an outline fine enough for the
## sculpted details.
const LOOK := [PropLook.OBJECTIVE[0], PropLook.OBJECTIVE[1], PropLook.OBJECTIVE[2], INK]


## The model for mesh set `id`, its deck fitted to a ring `radius` m wide.
static func build(id: String, radius: float) -> Node3D:
	var model := Node3D.new()
	model.name = "Model"
	var paint := PropLook.body(LOOK[0], INK)
	var trim := PropLook.trim(LOOK[1], INK)
	if id == "spire_beacon":
		_beacon(model, paint, trim)
	else:
		_reactor(model, paint, trim)
	PropLook.soften(model, LOOK[2])
	NpcSculpt.apply(model, id, LOOK)
	var fit: float = radius / DECK_RADIUS[id]
	(model.get_node("Deck") as Node3D).scale = Vector3(fit, 1.0, fit)
	return model


## The materials of the model's indicator lights (Light0, Light1, ...).
static func lights(model: Node3D) -> Array[StandardMaterial3D]:
	var out: Array[StandardMaterial3D] = []
	for i in 3:
		out.append((model.find_child("Light%d" % i, true, false) as MeshInstance3D).material_override)
	return out


## Floor plating: a hex a step lighter than the map floor with a dark rim, so
## the capture area reads as a built platform. Flat enough to walk over.
static func _deck(model: Node3D, r: float, trim: Material) -> Node3D:
	var deck := _pivot(model, "Deck", Vector3.ZERO)
	var pad := _sharp(PropLook.part(deck, PropLook.cyl(r, r, 0.05, 6), PropLook.body(MapLook.DECK.lightened(0.12), 0.02), Vector3(0, 0.025, 0)))
	pad.name = "Pad"
	# A wider plate just under the pad, so only its rim shows.
	_sharp(PropLook.part(deck, PropLook.cyl(r + 0.18, r + 0.24, 0.07, 6), trim))
	return deck


## Three painted containment arms round a glowing core on a hex plinth, a
## crown over them, light strips on the arms and three floor conduits running
## out to the ring, all in the state color.
static func _reactor(model: Node3D, paint: Material, trim: Material) -> void:
	var r: float = DECK_RADIUS["delta_reactor"]
	var deck := _deck(model, r, trim)
	_sharp(PropLook.part(model, PropLook.cyl(1.1, 1.5, 0.6, 6), trim, Vector3(0, 0.3, 0)))
	_sharp(PropLook.part(model, PropLook.cyl(0.9, 1.05, 0.14, 6), paint, Vector3(0, 0.67, 0)))
	for i in 3:
		var a := TAU * i / 3.0
		var out := Vector3(cos(a), 0, sin(a))
		var fin := _pivot(model, "Fin%d" % i, out * 0.95 + Vector3(0, 0.6, 0))
		fin.rotation.y = -a
		PropLook.part(fin, PropLook.box(Vector3(0.28, 2.3, 0.9)), paint, Vector3(0, 1.05, 0))
		for y in [2.15, -0.05]:
			PropLook.part(fin, PropLook.box(Vector3(0.34, 0.16, 1.0)), trim, Vector3(0, y, 0))
		var strip := PropLook.light(DarkRelay.NEBULA)
		var lit := PropLook.part(fin, PropLook.box(Vector3(0.06, 1.7, 0.08)), strip, Vector3(-0.15, 1.05, 0), Vector3.ZERO, false)
		lit.name = "Light%d" % i
		# A floor conduit from the plinth out to the ring.
		var length := r - 1.9
		var mid := out * (1.55 + length * 0.5)
		var turn := Vector3(0, -rad_to_deg(a), 0)
		_sharp(PropLook.part(deck, PropLook.box(Vector3(length, 0.04, 0.16)), strip, mid + Vector3(0, 0.06, 0), turn, false))
		PropLook.part(deck, PropLook.box(Vector3(length + 0.2, 0.05, 0.36)), trim, mid + Vector3(0, 0.04, 0), turn)
	var cap := _pivot(model, "Cap", Vector3(0, 2.95, 0))
	_sharp(PropLook.part(cap, PropLook.cyl(0.75, 1.15, 0.22, 6), trim))
	_pivot(cap, "Injector", Vector3.ZERO)
	var core := PropLook.part(model, PropLook.ball(0.55), PropLook.light(DarkRelay.NEBULA, ArtDirection.CORE_ENERGY), Vector3(0, 1.8, 0), Vector3.ZERO, false)
	core.name = "Core"
	_pivot(model, "CageA", core.position)
	_pivot(model, "CageB", core.position)


## A slim tapered mast on a stepped octagonal base, a glowing crystal at its
## tip and two painted gimbal rings with lit pips round it. Slim so it never
## hides the lane fight around it.
static func _beacon(model: Node3D, paint: Material, trim: Material) -> void:
	_deck(model, DECK_RADIUS["spire_beacon"], trim)
	for i in 2:
		_sharp(PropLook.part(model, PropLook.cyl(1.25 - i * 0.45, 1.4 - i * 0.45, 0.3, 8), trim if i == 0 else paint, Vector3(0, 0.15 + i * 0.3, 0)))
	_sharp(PropLook.part(model, PropLook.cyl(0.1, 0.32, 4.6, 8), paint, Vector3(0, 2.9, 0)))
	_sharp(PropLook.part(model, PropLook.cyl(0.32, 0.2, 0.3, 8), trim, Vector3(0, 4.95, 0)))
	var strip := PropLook.light(DarkRelay.NEBULA)
	for k in 4:
		# Four strips that follow the mast's taper.
		var side := _pivot(model, "Side%d" % k, Vector3.ZERO)
		side.rotation.y = TAU * k / 4.0
		var lit := _sharp(PropLook.part(side, PropLook.box(Vector3(0.05, 3.6, 0.05)), strip, Vector3(0.235, 2.9, 0), Vector3(0, 0, rad_to_deg(atan(0.22 / 4.6))), false))
		if k == 0:
			lit.name = "Light0"
	var glow := PropLook.light(DarkRelay.NEBULA, ArtDirection.CORE_ENERGY)
	var gem := PrismMesh.new()
	gem.size = Vector3(0.6, 0.6, 0.6)
	var core := PropLook.part(model, gem, glow, Vector3(0, 5.55, 0), Vector3.ZERO, false)
	core.name = "Core"
	PropLook.part(core, gem, glow, Vector3(0, -0.6, 0), Vector3(0, 0, 180), false)
	for i in 2:
		var halo := _pivot(model, "Halo%d" % i, Vector3(0, 2.6 + i * 1.3, 0))
		halo.rotation.x = 0.35 if i == 0 else -0.35
		var ring := TorusMesh.new()
		ring.inner_radius = 0.76 + i * 0.3
		ring.outer_radius = 0.86 + i * 0.3
		ring.rings = 48
		ring.ring_segments = 10
		PropLook.part(halo, ring, paint)
		var pip := PropLook.light(DarkRelay.NEBULA)
		for k in 3:
			var a := TAU * k / 3.0
			var bulb := PropLook.part(halo, PropLook.ball(0.09, 12), pip, Vector3(cos(a), 0, sin(a)) * (0.81 + i * 0.3), Vector3.ZERO, false)
			if k == 0:
				bulb.name = "Light%d" % (i + 1)
	for k in 4:
		var hold := _pivot(model, "Hold%d" % k, Vector3(0, 4.95, 0))
		hold.rotation.y = TAU * k / 4.0
		_pivot(hold, "Claw%d" % k, Vector3(0, 0, 0.24))


static func _pivot(parent: Node3D, pivot_name: String, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = pivot_name
	n.position = pos
	parent.add_child(n)
	return n


## Marks a part to keep its hard edges (PropLook.soften).
static func _sharp(mi: MeshInstance3D) -> MeshInstance3D:
	mi.set_meta("sharp", true)
	return mi
