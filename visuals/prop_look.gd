class_name PropLook
extends RefCounted
## The "Lit Hull" look (core/art_direction.gd) for objectives, map props and
## calldowns: the Reactor and Spire Beacon, Repair Nodes, relay cells and
## Signal beacons, Moorings and Null Buoys, field samples, scan probes,
## salvage, training dummies, the Siege Walker, Supply Pod and Recon
## Satellite, and the fallback unit body. Same rules as NpcLook: matte paint
## with surface detail and a dark ink outline, Soft rounding on box parts,
## glow kept to small lights at or under ArtDirection.GLOW_CAP, and team
## color only as light (team rings, bands, visors). Ground cues come from
## NpcCue (no bare circles). Presentation only.
##
## Accent colors that are not a team's must stay ACCENT_GAP_DEG of hue away
## from every team color (tests/prop_look_smoke.gd checks them), so an
## objective or calldown never reads as one team's.

## Objectives (Reactor, Spire Beacon, Relay arena edge): weathered ancient
## alloy, the Relay gate's look.
const OBJECTIVE := NpcLook.RELAY_GATE
## Small team gear (beacons, buoys, probes, pods, walker, dummies): the pale
## station ceramic of the structures.
const GEAR := NpcLook.STRUCTURE
## Salvage: Kestrel ochre, like the drones that drop it.
const SALVAGE := NpcLook.SALVAGE
## Minimum hue gap (degrees) between a neutral accent and a team color.
const ACCENT_GAP_DEG := 30.0
## Energy of small indicator lights (strips, pips, gems).
const LIGHT_ENERGY := 1.6
## Indicator lights while their prop is idle or spent.
const DIM_ENERGY := 0.35


## Matte painted body with surface detail and an ink outline `ink` m wide.
static func body(c: Color, ink := 0.03) -> StandardMaterial3D:
	var m := ArtDirection.paint_mat(c)
	ArtDirection.add_ink(m, ink)
	return m


## Satin metal trim with an ink outline.
static func trim(c: Color, ink := 0.03) -> StandardMaterial3D:
	var m := ArtDirection.trim_mat(c)
	ArtDirection.add_ink(m, ink)
	return m


## A small self-lit part, never brighter than ArtDirection.GLOW_CAP.
static func light(c: Color, energy := LIGHT_ENERGY) -> StandardMaterial3D:
	return DarkRelay.glow_mat(c, minf(energy, ArtDirection.GLOW_CAP))


## A team-colored light (visor, band): as bright as the Voyagers' team strip.
static func team_light(c: Color) -> StandardMaterial3D:
	return DarkRelay.glow_mat(c, ArtDirection.TEAM_ENERGY)


## Soft rounding for every box part under `root` and smoother round parts
## (hex and square cylinders keep their facets), like NpcLook.restyle.
static func soften(root: Node3D, frac: float) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		if not mi.has_meta("sharp"):
			NpcLook._soften(mi, frac)


## A mesh part under `parent`, at `pos` (rotated by `rot_deg`), not casting
## a shadow when `shadow` is false.
static func part(parent: Node3D, mesh: Mesh, mat: Material, pos := Vector3.ZERO, rot_deg := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


static func cyl(top: float, bottom: float, height: float, sides := 20) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = height
	c.radial_segments = sides
	return c


static func ball(radius: float, segments := 24) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	s.radial_segments = segments
	s.rings = maxi(8, segments / 2)
	return s


## Slow motes drifting up off a prop (idle life); `ring` [inner, outer] m
## around it, or a `sphere` radius. Returns the emitter (null where nothing
## is drawn).
static func motes(parent: Node3D, col: Color, s: Dictionary) -> CPUParticles3D:
	var spec := {"col": Color(col, 0.8), "amount": 8, "life": 1.8, "speed": 0.35, "dir": Vector3.UP,
		"spread": 12.0, "size": 0.09, "damping": 0.0}
	spec.merge(s, true)
	spec["size"] = minf(float(spec["size"]), AbilityFx.MAX_MOTE)
	var p := NpcFx._emit(parent, spec)
	p.name = String(s.get("name", "Motes"))
	return p


## Recolors an emitter made by motes() (or NpcFx._emit).
static func set_motes_color(p: CPUParticles3D, col: Color) -> void:
	if p == null or not is_instance_valid(p):
		return
	var ramp := Gradient.new()
	ramp.set_color(0, Color(col, 0.8))
	ramp.set_color(1, Color(col, 0.0))
	p.color_ramp = ramp


## Hue distance in degrees between two colors.
static func hue_gap(a: Color, b: Color) -> float:
	var d := absf(a.h - b.h) * 360.0
	return minf(d, 360.0 - d)


## True when `c` keeps ACCENT_GAP_DEG of hue from every team color (or is too
## pale to read as a hue).
static func clear_of_teams(c: Color) -> bool:
	if c.s < 0.35:
		return true
	for t in Game.TEAMS:
		if hue_gap(c, Game.team_color(t)) < ACCENT_GAP_DEG:
			return false
	return true
