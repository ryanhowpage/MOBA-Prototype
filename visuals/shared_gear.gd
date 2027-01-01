class_name SharedGear
extends RefCounted
## The gear every team shares, as models of its own: the vision ward and the
## Null Buoy, the scan probe, the Signal Beacon, the Supply Pod, the two relay
## cells, the Repair Node, the salvage crate and the Recon Satellite. Each is
## sculpted (tools/npc_meshes/npcs/<id>.py, drawn through NpcSculpt); the
## plain parts below are the rig the sculpt hangs on and what draws if its
## mesh is missing. Every piece has its own colors and outline, because
## several can lie side by side and players tell them apart from high above.
##
## Presentation only: the entity that shows a piece owns its size, timing and
## rules, and moves or lights the named nodes. Build one with the function
## named after it; mat() gives the material of a named part (lamps, lenses).

## id -> [paint, trim, roundness, ink width (m)], as in NpcLook.
const LOOKS := {
	"vision_ward": [Color("E8EAEE"), Color("3A404C"), 0.45, 0.013],
	"null_buoy": [Color("3B3848"), Color("23222B"), 0.45, 0.015],
	"scan_probe": [Color("E8EAEE"), Color("3A404C"), 0.45, 0.015],
	"signal_beacon": [Color("E9E3D2"), Color("37414A"), 0.3, 0.022],
	"supply_pod": [Color("E8EAEE"), Color("39403C"), 0.3, 0.018],
	"power_cell": [Color("E9A83A"), Color("2E2C2B"), 0.45, 0.018],
	"signal_cell": [Color("DDE6E6"), Color("2C4248"), 0.45, 0.018],
	"repair_node": [Color("C9D8D4"), Color("37424A"), 0.3, 0.026],
	"salvage_crate": [Color("B98F4A"), Color("3B3632"), 0.2, 0.022],
	"recon_satellite": [Color("C99B45"), Color("343A46"), 0.3, 0.028],
}
## The pieces GearAnim moves; the rest are moved by their own scripts.
const MOVING := ["scan_probe", "signal_beacon", "supply_pod", "repair_node", "salvage_crate", "recon_satellite"]
## The skins that bring their own ward, sculpted as "ward_<skin id>". Same size,
## moving parts and team light as the plain one.
const WARD_SKINS := [
	"corona_sun_king", "null_broken_idol", "regolith_dragonworks", "vesper_moon_hunter",
	"accretor_world_builder", "albedo_mirror_queen", "ansible_first_contact", "astronaut_moon_landing", "ballast_sleeping_giant",
	"beepis_night_express_mail", "bivouac_last_campfire", "bloom_four_seasons", "breach_titan_unchained", "bulkhead_dragon_gate", "cadence_last_aria",
	"capcom_mission_zero", "chorus_cathedral", "cinder_torchbearer", "coil_heavyweight", "comet_wish", "cordon_unbroken_line", "corvid_murder_of_crows",
	"coupler_transcontinental", "crucible_forge_god", "drogue_falling_star", "drone_druid_wild_hunt", "drydock_leviathan_works", "epoch_end_of_days",
	"equinox_twin_blades", "ferrite_iron_tide", "flashpoint_core_breach", "geyser_old_faithful", "glass_thousand_cuts", "goobler_pickle_king",
	"gyre_eye_of_the_storm", "hawser_world_anchor", "hush_silent_film", "ion_storm_caller", "keel_ghost_fleet", "kessler_chain_reaction",
	"kite_sky_whale", "klaxon_last_trumpet", "lagrange_still_point", "lodestar_north_star", "lumen_guardian_angel", "magnetar_black_heart",
	"meridian_edge_of_the_map", "mirage_oasis", "monolith_city_that_walks", "oort_long_winter", "orrery_grand_design", "parsec_one_giant_leap",
	"payload_orbital_strike", "perihelion_icarus", "photon_last_light", "quasar_galaxy_eater", "redshift_faster_than_light", "rime_last_winter",
	"rivet_hammer_of_stars", "roche_tides_of_time", "rover_best_friend", "sable_nightmare", "salvor_davys_locker", "sharkbite_deep_king",
	"shear_severed_thread", "solstice_longest_day", "spall_mother_lode", "stowaway_thing_in_the_walls", "strafe_double_trouble",
	"summit_top_of_the_world", "tachyon_before_the_bell", "torque_center_of_the_world", "truss_master_builder", "umbra_total_eclipse",
	"vela_solar_clipper", "vigil_oathkeeper", "wane_thirteenth_moon", "zerus_smoke_and_mirrors",
	"airlock_every_door", "broadside_ship_of_the_line", "compactor_star_press", "flyby_ugly_duckling",
	"gemini_binary_star", "hoo_ahn_deep_field", "infall_event_horizon", "knell_thousand_lanterns", "launchpad_olympus",
	"maser_music_of_the_spheres", "matriarch_never_forgets", "retrograde_rewound", "sapper_issue_number_one",
	"stoker_walking_volcano", "tardigrade_kaiju", "torpor_queen_of_dreams", "wingman_pegasus",
	"wiretap_ghost_in_the_wires",
]
## How far a ward's legs splay (degrees) once it stands.
const LEG_SPLAY := 28.0
## The pickup radius (m) the Repair Node's pad is modeled for.
const NODE_REACH := 1.2


## Any of the above by id, in a team's color (tools, tests and warm-up).
static func build(id: String, team_color: Color) -> Node3D:
	match id:
		"vision_ward":
			return vision_ward(team_color)
		"null_buoy":
			return null_buoy(team_color)
		"scan_probe":
			return scan_probe(team_color)
		"signal_beacon":
			return signal_beacon(team_color)
		"supply_pod":
			return supply_pod(team_color)
		"power_cell":
			return relay_cell("power", TeamCells.COL_POWER)
		"signal_cell":
			return relay_cell("signal", TeamCells.COL_SIGNAL)
		"repair_node":
			return repair_node(RepairNode.PAD_COL)
		"salvage_crate":
			return salvage_crate(SalvageDrop.GOLD)
		_:
			return recon_satellite(CalldownFx.RECON)


## The material of the part named `part` (its node stays once sculpted).
static func mat(model: Node3D, part: String) -> StandardMaterial3D:
	var n := model.find_child(part, true, false) as MeshInstance3D
	return n.material_override as StandardMaterial3D if n != null else null


## Draws the gear once behind the loading screen, so the first ward or drop
## neither loads a mesh nor compiles a material in the middle of a fight.
static func warm(root: Node3D) -> void:
	for id: String in LOOKS:
		root.add_child(build(id, Color.WHITE))
	# The skins' wards share one set of materials, so drawing one is enough.
	root.add_child(vision_ward(Color.WHITE, WARD_SKINS[0]))


# ------------------------------------------------------------ the models

## The vision ward (Ward): a white sentry eye between two sensor plates on a
## folding tripod. "Head" sweeps, "Lens" flashes on each sensor ping, "Tip" is
## the antenna's light and "Leg0" to "Leg2" fold (rotation.x). `look` is the
## ward look its owner wears (Cosmetics): new colors, or for one that comes with
## a skin a sculpt of its own on the same nodes (WARD_SKINS).
static func vision_ward(team_color: Color, look := "") -> Node3D:
	var root := _root("vision_ward")
	if look in WARD_SKINS:
		root.set_meta("sculpt", "ward_" + look)
	var colors := Cosmetics.ward_colors(look)
	if not colors.is_empty():
		root.set_meta("look", colors + LOOKS["vision_ward"].slice(2))
	_sentry(root, team_color)
	var head := root.get_node("Head") as Node3D
	_part(head, "Pod", PropLook.box(Vector3(0.3, 0.2, 0.26)), _look_paint(root))
	return _finish(root)


## The Null Buoy (NullBuoy): a heavy black jammer with a violet bar across its
## shut eye, standing in an upright ring of emitters ("NullHalo") that turns
## round it. Same moving nodes as the ward.
static func null_buoy(team_color: Color) -> Node3D:
	var root := _root("null_buoy")
	_sentry(root, team_color)
	var head := root.get_node("Head") as Node3D
	_part(head, "Pod", PropLook.ball(0.19), _paint("null_buoy"))
	var halo := _node(root, "NullHalo", Vector3(0, 0.95, 0))
	_part(halo, "Hoop", _torus(0.56, 0.64, 48, 8), _paint("null_buoy"), Vector3.ZERO, Vector3(90, 0, 0))
	var pip := PropLook.light(team_color, ArtDirection.TEAM_ENERGY)
	for k in 4:
		var a := TAU * k / 4.0
		_part(halo, "Pip" if k == 0 else "Pip%d" % (k + 1), PropLook.ball(0.06, 12), pip, Vector3(cos(a) * 0.6, sin(a) * 0.6, 0))
	return _finish(root)


## What the ward and the buoy share: legs, mast, a head with a lens and an
## antenna.
static func _sentry(root: Node3D, team_color: Color) -> void:
	var look := _look(root)
	var trim := PropLook.trim(look[1], look[3])
	_part(root, "Mast", PropLook.cyl(0.045, 0.075, 0.56, 16), _look_paint(root), Vector3(0, 0.6, 0))
	_part(root, "Collar", PropLook.cyl(0.1, 0.12, 0.08, 16), trim, Vector3(0, 0.36, 0))
	var head := _node(root, "Head", Vector3(0, 0.95, 0))
	_part(head, "Lens", PropLook.ball(0.055), DarkRelay.glow_mat(team_color, Ward.LENS_REST), Vector3(0, 0, 0.16))
	_part(head, "Antenna", PropLook.cyl(0.012, 0.02, 0.22, 8), trim, Vector3(-0.08, 0.2, -0.05))
	_part(head, "Tip", PropLook.ball(0.025), DarkRelay.glow_mat(team_color, ArtDirection.GLOW_CAP * 0.7), Vector3(-0.08, 0.32, -0.05))
	_detail(root)
	for k in 3:
		var leg := _node(root, "Leg%d" % k, Vector3(0, 0.36, 0))
		leg.rotation = Vector3(deg_to_rad(LEG_SPLAY), k * TAU / 3.0, 0)
		_part(leg, "Strut%d" % k, PropLook.box(Vector3(0.06, 0.44, 0.06)), trim, Vector3(0, -0.2, 0))
		_part(leg, "Foot%d" % k, PropLook.box(Vector3(0.1, 0.04, 0.14)), trim, Vector3(0, -0.42, 0.02))


## Survey Drone's probe (ScanProbe): a hovering saucer held up by two ducted
## fans ("FanL", "FanR"), its scanning eye ("Lens") underneath and a ring of
## three sensors ("Gimbal") turning round it.
static func scan_probe(team_color: Color) -> Node3D:
	var root := _root("scan_probe")
	var trim := _trim("scan_probe")
	_part(root, "Body", PropLook.ball(0.2), _paint("scan_probe")).scale = Vector3(1.0, 0.8, 1.0)
	_part(root, "Team", PropLook.cyl(0.205, 0.205, 0.05), PropLook.team_light(team_color))
	_part(root, "Lens", PropLook.ball(0.07, 12), PropLook.light(DarkRelay.SIGNAL), Vector3(0, -0.15, 0))
	_detail(root)
	for s in [-1.0, 1.0]:
		var fan := _node(root, "FanL" if s > 0.0 else "FanR", Vector3(s * 0.34, 0.05, 0))
		_part(fan, "DuctL" if s > 0.0 else "DuctR", PropLook.box(Vector3(0.2, 0.04, 0.14)), trim)
		# The hub and blades alone, so they can turn (round Y) inside the duct.
		_node(fan, "BladesL" if s > 0.0 else "BladesR", Vector3.ZERO)
	var gimbal := _node(root, "Gimbal")
	_part(gimbal, "Hoop", _torus(0.31, 0.36, 40, 8), trim, Vector3(0, -0.05, 0))
	var pip := PropLook.light(DarkRelay.SIGNAL)
	for k in 3:
		var a := TAU * k / 3.0
		_part(gimbal, "Pip" if k == 0 else "Pip%d" % (k + 1), PropLook.ball(0.04, 10), pip, Vector3(cos(a) * 0.335, -0.05, sin(a) * 0.335))
	return _finish(root)


## A planted Signal Cell (SignalBeacon): a lattice radio mast in cream and
## teal bands with the lit cell caged at the top ("Lamp") under four
## reflector petals ("Petal0" to "Petal3", hinged at the foot).
static func signal_beacon(team_color: Color) -> Node3D:
	var root := _root("signal_beacon")
	var trim := _trim("signal_beacon")
	_part(root, "Foot", PropLook.cyl(0.42, 0.5, 0.22, 6), trim, Vector3(0, 0.11, 0)).set_meta("sharp", true)
	_part(root, "Mast", PropLook.cyl(0.08, 0.26, 2.2), _paint("signal_beacon"), Vector3(0, 1.3, 0))
	_part(root, "Team", PropLook.cyl(0.3, 0.3, 0.16), PropLook.team_light(team_color), Vector3(0, 0.5, 0))
	_part(root, "Lamp", PropLook.ball(0.2), PropLook.light(TeamCells.COL_SIGNAL, ArtDirection.CORE_ENERGY), Vector3(0, 2.52, 0))
	_part(root, "Cap", PropLook.cyl(0.26, 0.18, 0.1), trim, Vector3(0, 2.86, 0))
	_detail(root)
	for k in 4:
		_node(root, "Petal%d" % k, Vector3(0, 2.3, 0)).rotation.y = TAU * (k + 0.5) / 4.0
	return _finish(root)


## The Supply Pod on the ground (CalldownFx.pod_model draws it 1.4 times this
## size): a white eight-sided capsule with lime seams on four landing legs
## ("Leg0" to "Leg3"), a lit cross on its sides and a bigger one across its
## roof. "Beacon" is the team's pulsing light, left as a plain ball.
static func supply_pod(team_color: Color) -> Node3D:
	var root := _root("supply_pod")
	var trim := _trim("supply_pod")
	_part(root, "Body", PropLook.cyl(0.55, 0.75, 1.3, 8), _paint("supply_pod"), Vector3(0, 0.65, 0)).set_meta("sharp", true)
	var seam := PropLook.light(CalldownFx.POD)
	seam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_part(root, "Seam", PropLook.cyl(0.7, 0.7, 0.04, 8), seam, Vector3(0, 0.75, 0)).set_meta("sharp", true)
	_part(root, "Roof", PropLook.cyl(0.2, 0.55, 0.3, 8), trim, Vector3(0, 1.45, 0)).set_meta("sharp", true)
	_part(root, "Beacon", PropLook.ball(0.5), PropLook.team_light(team_color), Vector3(0, 1.7, 0)).scale = Vector3.ONE * 0.22
	_detail(root)
	for k in 4:
		var a := TAU * (k + 0.5) / 4.0
		var leg := _node(root, "Leg%d" % k, Vector3(sin(a) * 0.6, 0.42, cos(a) * 0.6))
		leg.rotation.y = a
		_part(leg, "Strut%d" % k, PropLook.box(Vector3(0.12, 0.5, 0.12)), trim, Vector3(0, -0.2, 0.1), Vector3(-20, 0, 0))
	return _finish(root)


## A relay cell (RelayCell), centered on its middle, its core ("Core") lit in
## `col`. The Power Cell is a six-sided yellow battery with a lit bolt on its
## lid, the Signal Cell a round pale canister with antenna horns.
static func relay_cell(kind: String, col: Color) -> Node3D:
	var id := "%s_cell" % kind
	var root := _root(id)
	var trim := _trim(id)
	for y in [-0.42, 0.42]:
		_part(root, "Lid" if y > 0.0 else "Base", PropLook.cyl(0.3, 0.3, 0.1, 6), _paint(id), Vector3(0, y, 0)).set_meta("sharp", true)
	for k in 3:
		var a := TAU * k / 3.0 + PI / 6.0
		_part(root, "Rib%d" % k, PropLook.box(Vector3(0.06, 0.78, 0.06)), trim, Vector3(cos(a) * 0.27, 0, sin(a) * 0.27))
	var gem := PropLook.ball(0.2)
	gem.height = 0.66
	_part(root, "Core", gem, PropLook.light(col, ArtDirection.CORE_ENERGY))
	_detail(root)
	return _finish(root)


## A Repair Node (RepairNode): a six-sided service pad with three repair arms
## ("Arm0" to "Arm2", each with an elbow "Fore0" to "Fore2") holding a
## lit cross ("Core", hidden while the node is spent). "Lamp" lights the arms.
static func repair_node(col: Color) -> Node3D:
	var root := _root("repair_node")
	var trim := _trim("repair_node")
	_part(root, "Pad", PropLook.cyl(1.45, 1.55, 0.1, 6), trim, Vector3(0, 0.05, 0)).set_meta("sharp", true)
	_part(root, "Deck", PropLook.cyl(1.1, 1.2, 0.06, 6), _paint("repair_node"), Vector3(0, 0.12, 0)).set_meta("sharp", true)
	_part(root, "Pedestal", PropLook.cyl(0.32, 0.42, 0.3), trim, Vector3(0, 0.3, 0))
	_part(root, "Lamp", PropLook.cyl(0.36, 0.36, 0.04), PropLook.light(col), Vector3(0, 0.4, 0))
	_detail(root)
	for k in 3:
		var arm := _node(root, "Arm%d" % k, Vector3(0, 0.16, 0))
		arm.rotation.y = TAU * k / 3.0
		_part(arm, "Boom%d" % k, PropLook.box(Vector3(0.14, 0.75, 0.14)), _paint("repair_node"), Vector3(0, 0.46, 0.36), Vector3(18, 0, 0))
		_node(arm, "Fore%d" % k, Vector3(0, 0.62, 0.78))
	_part(root, "Core", PropLook.ball(0.32), PropLook.light(col, ArtDirection.CORE_ENERGY), Vector3(0, 1.0, 0))
	return _finish(root)


## The salvage the last drone drops (SalvageDrop): a battered ochre crate,
## strapped shut over a load of scrap, with gold light in its slots. Centered
## on its middle; "Lid" is the loose top.
static func salvage_crate(gold: Color) -> Node3D:
	var root := _root("salvage_crate")
	_part(root, "Box", PropLook.box(Vector3(0.9, 0.9, 0.9)), _paint("salvage_crate"))
	var lamp := PropLook.light(gold)
	for x in [-1.0, 1.0]:
		_part(root, "Lamp" if x > 0.0 else "Lamp2", PropLook.box(Vector3(0.04, 0.4, 0.5)), lamp, Vector3(x * 0.465, 0, 0))
	_part(root, "Band", PropLook.box(Vector3(0.96, 0.12, 0.96)), _trim("salvage_crate"), Vector3(0, -0.36, 0))
	_detail(root)
	_part(_node(root, "Lid", Vector3(0, 0.36, 0)), "Rim", PropLook.box(Vector3(0.96, 0.12, 0.96)), _trim("salvage_crate"))
	return _finish(root)


## The Recon Satellite (CalldownFx.recon_sweep): a gold-foil body with two
## solar wings ("WingL", "WingR") and its scanning "Dish" underneath. "Lamp"
## is the blinking light on top, left as a plain ball.
static func recon_satellite(col: Color) -> Node3D:
	var root := _root("recon_satellite")
	var trim := _trim("recon_satellite")
	_part(root, "Body", PropLook.box(Vector3(1.2, 1.2, 1.6)), _paint("recon_satellite"))
	# Solar cells: dark panels with a faint teal sheen.
	var cells := ArtDirection.trim_mat(Color("1E3A44"))
	cells.emission_enabled = true
	cells.emission = col.darkened(0.5)
	cells.emission_energy_multiplier = 0.4
	for s in [-1.0, 1.0]:
		var side := "L" if s > 0.0 else "R"
		var wing := _node(root, "Wing" + side, Vector3(s * 0.62, 0, 0))
		_part(wing, "Cells" if s > 0.0 else "Cells2", PropLook.box(Vector3(3.2, 0.06, 1.2)), cells, Vector3(s * 1.78, 0, 0))
		_part(wing, "Spar" + side, PropLook.cyl(0.06, 0.06, 0.8), trim, Vector3(s * 0.2, 0, 0), Vector3(0, 0, 90))
	var dish := _node(root, "Dish", Vector3(0, -0.7, 0))
	_part(dish, "Bowl", PropLook.cyl(0.7, 0.1, 0.3), _trim("recon_satellite"), Vector3(0, -0.15, 0))
	_part(dish, "Eye", PropLook.ball(0.1), PropLook.light(col), Vector3(0, -0.4, 0))
	_detail(root)
	_part(root, "Lamp", PropLook.ball(0.5), PropLook.light(col, ArtDirection.CORE_ENERGY), Vector3(0, 0.75, 0)).scale = Vector3.ONE * 0.18
	return _finish(root)


# ------------------------------------------------------------ helpers

static func _root(id: String) -> Node3D:
	var n := Node3D.new()
	n.name = id.to_pascal_case()
	n.set_meta("gear", id)
	return n


static func _node(parent: Node3D, called: String, at := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.name = called
	n.position = at
	parent.add_child(n)
	return n


static func _part(parent: Node3D, called: String, mesh: Mesh, m: Material, at := Vector3.ZERO, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var mi := PropLook.part(parent, mesh, m, at, rot_deg)
	mi.name = called
	return mi


## The colors of this one piece: its row in LOOKS unless it wears another look.
static func _look(root: Node3D) -> Array:
	return root.get_meta("look", LOOKS[root.get_meta("gear")])


## The sculpt paints its body per vertex under a white material, so another
## look tints that material: light plates take the paint, and the dark legs
## and mast, `TRIM_LIFT` times brighter, the trim.
const TRIM_LIFT := 3.2


static func _tint(root: Node3D) -> void:
	var look := _look(root)
	var paint: Color = look[0]
	var trim: Color = look[1]
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi.material_override as StandardMaterial3D
		if mi.mesh == null or m == null or m.emission_enabled or not m.vertex_color_use_as_albedo or not m.albedo_color.is_equal_approx(Color.WHITE):
			continue
		m = m.duplicate()
		m.albedo_color = paint if mi.get_parent().name == "Head" else Color(trim.r * TRIM_LIFT, trim.g * TRIM_LIFT, trim.b * TRIM_LIFT)
		mi.material_override = m


static func _look_paint(root: Node3D) -> StandardMaterial3D:
	return PropLook.body(_look(root)[0], _look(root)[3])


static func _paint(id: String) -> StandardMaterial3D:
	return PropLook.body(LOOKS[id][0], LOOKS[id][3])


static func _trim(id: String) -> StandardMaterial3D:
	return PropLook.trim(LOOKS[id][1], LOOKS[id][3])


## The material of a sculpt's small marks (bolts, stripes, stencils), which
## bring their own color and would drown in an ink outline.
static func _detail(root: Node3D) -> void:
	var m := ArtDirection.trim_mat(Color.WHITE)
	m.resource_name = "Detail"
	m.metallic = 0.1
	m.roughness = 0.55
	_part(root, "Detail", PropLook.box(Vector3.ONE * 0.02), m, Vector3(0, 0.3, 0))


static func _torus(inner: float, outer: float, rings: int, sides: int) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	t.rings = rings
	t.ring_segments = sides
	return t


## Soft-rounds the plain parts, then swaps them for the sculpt; lights throw
## no shadow.
static func _finish(root: Node3D) -> Node3D:
	var id: String = root.get_meta("gear")
	PropLook.soften(root, _look(root)[2])
	NpcSculpt.apply(root, root.get_meta("sculpt", id), _look(root))
	if root.has_meta("look"):
		_tint(root)
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi.material_override as StandardMaterial3D
		if m != null and m.emission_enabled:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if id in MOVING:
		GearAnim.attach(root, id)
	return root
