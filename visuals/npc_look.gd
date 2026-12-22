class_name NpcLook
extends RefCounted
## The "Lit Hull" look (core/art_direction.gd) for everything that is not a
## Voyager: lane minions, jungle monsters, the Leviathan, Salvage Hauler and
## drones, towers, gates, cores, fountain turrets, Jammers and the Relay gate.
## Bodies get matte paint with surface detail and a dark ink outline instead
## of the old near-black hull with a glowing team edge; box parts get Soft
## rounding. Team color stays only as light: the lit ground ring under a
## minion, team strips, eyes, cores and orbs. Presentation only: collision,
## radii and every gameplay node stay as they were.
##
## Usage: build the model as before, then call restyle(model, LOOK) once.
## It is safe to call twice (after the first pass no body has a glowing edge
## left, so the second finds nothing to repaint).

## A look: [paint (lightest body), trim (darkest body), roundness, ink width
## in model units]. Models are built at radius 1 and scaled down in game, so
## small units get a wider ink line to keep about the Voyagers' width on
## screen.
## Lane minions: a cool fleet steel, a step darker than Voyagers so the
## Voyagers still read first in a wave.
const MINION := [Color("98A1B3"), Color("373E4D"), 0.45, 0.05]
## Team structures (towers, gates, cores, fountain turrets, Jammers, rebuilt
## tower pads): pale station ceramic over gunmetal.
const STRUCTURE := [Color("AEB4BF"), Color("3A404C"), 0.3, 0.035]
## A destroyed tower's stump: the station ceramic, scorched.
const RUIN := [Color("5E5A58"), Color("242226"), 0.2, 0.035]
## The Relay gate: weathered ancient alloy.
const RELAY_GATE := [Color("7E8696"), Color("2A2F3A"), 0.3, 0.035]
## Salvage drones and the Hauler: Kestrel-style industrial ochre, scuffed.
const SALVAGE := [Color("A88A55"), Color("3B3632"), 0.2, 0.035]
## Neutral jungle creatures, by CampData.model_id. Natural, slightly muted
## hues that stay clear of the team blue, red and green.
const WILD := {
	"minor_a": [Color("9C7458"), Color("3A2C28"), 0.45, 0.034],     # Shardback: rust shell
	"minor_b": [Color("8A7AAE"), Color("3A3150"), 0.9, 0.05],       # Drift jelly: lilac bell
	"minor_c": [Color("8C8576"), Color("37332E"), 0.3, 0.05],       # Scrap hound: weathered scrap
	"major": [Color("6E6488"), Color("2A2436"), 0.45, 0.035],       # Hollow warden: dusk violet
	"prism_koi": [Color("D7D3E0"), Color("4A4560"), 0.9, 0.026],
	"scrap_scout": [Color("8C8576"), Color("37332E"), 0.3, 0.034],
	"raider": [Color("7A6A5C"), Color("2E2824"), 0.3, 0.032],
	"sentinel": [Color("8A8F9C"), Color("2F333D"), 0.3, 0.035],
	"salvage_hauler": SALVAGE,
	"relay_beast": [Color("5E5A7E"), Color("23202F"), 0.9, 0.025],  # Leviathan: deep slate violet
}
## Fallback for a creature with no look of its own.
const WILD_DEFAULT := [Color("857C8E"), Color("312C38"), 0.45, 0.045]

## Size (m) of the lit ring under a minion of radius 1 (scaled with it).
const MINION_RING := 0.95


## The look for a jungle model id.
static func wild(model_id: String) -> Array:
	return WILD.get(model_id, WILD_DEFAULT)


## Repaints `model` in `look` (see MINION, STRUCTURE, WILD). Bodies are the
## materials the old style gave a glowing team edge (DarkRelay.add_rim); the
## one covering the most surface becomes the paint, the small parts the trim. `team` is the team color whose
## glow keeps its full strength; other glow is capped to ArtDirection.GLOW_CAP.
static func restyle(model: Node3D, look: Array, team := Color(0, 0, 0, 0)) -> void:
	var paint: Color = look[0]
	var trim: Color = look[1]
	var frac: float = look[2]
	var ink_width: float = look[3]
	var bodies := {}  # body material -> its total surface area
	var glows := {}
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var mat = mi.material_override
		if not (mat is StandardMaterial3D):
			continue
		var sm: StandardMaterial3D = mat
		if _is_body(sm):
			bodies[sm] = bodies.get(sm, 0.0) + _area(mi, model)
			if frac > 0.0 and not mi.has_meta("sharp"):
				_soften(mi, frac)
		elif sm.emission_enabled:
			glows[sm] = true
	if bodies.is_empty():
		# Already restyled (or nothing to paint): leave its glow alone, so a
		# second call can't cap a team or loot accent the first one kept.
		return
	var most := 0.0
	for sm in bodies:
		most = maxf(most, bodies[sm])
	for sm in bodies:
		# The body that covers the most gets the paint, others nearly as big
		# a slightly darker paint, and small parts (blades, legs, frames) the
		# trim, so every model is mostly paint with trim accents.
		var share: float = bodies[sm] / maxf(most, 0.0001)
		var c := paint
		if share < 0.999:
			c = paint.lerp(trim, 0.3) if share >= 0.5 else trim
		var nxt: StandardMaterial3D = sm.next_pass
		ArtDirection.ink_rim(nxt)
		nxt.grow_amount = ink_width
		sm.roughness = 0.55
		sm.metallic = 0.15
		if sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			# See-through shells (the drift jelly's bell) keep their alpha
			# and get no surface detail.
			sm.albedo_color = Color(c, sm.albedo_color.a)
			continue
		sm.albedo_color = c
		if sm.albedo_texture == null:
			ArtDirection.add_detail(sm)
	for sm in glows:
		if sm.emission_energy_multiplier > ArtDirection.GLOW_CAP and not (team.a > 0.0 and _near(sm.emission, team)):
			sm.emission_energy_multiplier = ArtDirection.GLOW_CAP


## A lit team ring for a minion, sized for its model at radius 1 (the model
## is scaled by the minion's radius, and the ring with it).
static func minion_ring(team: int, team_color: Color) -> MeshInstance3D:
	var ring := ArtDirection.team_ring(team, team_color, MINION_RING)
	ring.position.y = 0.06
	return ring


## A lit team band for a structure: a thin glowing collar of `radius` m at
## height `y`, so the team reads from light once the edges are ink.
static func team_band(team_color: Color, radius: float, y: float, sides := 32) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "TeamBand"
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = 0.16
	c.radial_segments = sides
	c.rings = 1
	mi.mesh = c
	mi.position.y = y
	mi.material_override = DarkRelay.glow_mat(team_color, ArtDirection.TEAM_ENERGY)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Rough surface area of `mi` in `model`'s space (its box's faces, scaled by
## every node between them), to tell main bodies from small parts. Works
## before the model is in the scene tree.
static func _area(mi: MeshInstance3D, model: Node3D) -> float:
	var b := Basis()
	var n: Node = mi
	while n != null and n != model:
		if n is Node3D:
			b = (n as Node3D).transform.basis * b
		n = n.get_parent()
	var e := mi.get_aabb().size
	var sx := b.x.length() * e.x
	var sy := b.y.length() * e.y
	var sz := b.z.length() * e.z
	return 2.0 * (sx * sy + sy * sz + sx * sz)


## A body of the old style: unlit, with a glowing inverted-hull edge.
static func _is_body(sm: StandardMaterial3D) -> bool:
	if sm.emission_enabled:
		return false
	var nxt = sm.next_pass
	return nxt is StandardMaterial3D and nxt.grow and nxt.emission_enabled


static func _near(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) < 0.25


## Soft rounding for box parts and smoother round parts, like the Voyagers'
## (ArtDirection.rounded_box). Only the drawn mesh changes.
static func _soften(mi: MeshInstance3D, frac: float) -> void:
	var mesh = mi.mesh
	if mesh is PrimitiveMesh and mesh.material != null and mi.material_override == null:
		# The shared rounded/LOD copies carry no material.
		mi.material_override = mesh.material
	if mesh is BoxMesh:
		mi.mesh = ArtDirection.rounded_box(mesh.size, frac)
	elif mesh is CylinderMesh and mesh.radial_segments < 16 and mesh.radial_segments > 6:
		# Low-poly round parts look faceted under matte paint; hex and
		# square cylinders (pads, prisms, crystals) keep their facets.
		var c: CylinderMesh = mesh.duplicate()
		c.radial_segments = 20
		mi.mesh = ArtDirection.lod_primitive(c)
	elif mesh is SphereMesh and mesh.radial_segments < 24:
		var s: SphereMesh = mesh.duplicate()
		s.radial_segments = 24
		s.rings = maxi(s.rings, 12)
		mi.mesh = ArtDirection.lod_primitive(s)
