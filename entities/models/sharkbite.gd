extends ChampionModel
## Sharkbite, Fighter / Assassin (Corsa): a lean chrome-teal repo robot with a
## visor shaped like a row of serrated shark teeth, three red tally notches on
## the left forearm and the Javelin of Jarvis (a 2 m harpoon whose head is the
## broken tip of Jarvis's dorsal fin). One rig with two shapes, swapped on the
## champion's `shark_form` ("sharkbite" or "jarvis"):
##
## On foot (Sharkbite): Idle: the javelin held upright, a slow twirl now and
## then. Walk: a quick, light run with the javelin trailing. Attack: a fast
## one-handed javelin jab. Q Javelin of Jarvis is an overhand throw (the
## javelin leaves his hand and comes back); W Circling drops into a low crouch;
## E Fin Hop is a tucked forward flip; R Blood Trail is a long wind-up and a
## full-body throw. Death: he falls to one knee and the visor teeth go dark.
##
## Riding (Jarvis): a 3.5 m dark gunmetal war-machine shark (faceted armor
## segments, steel collars, bolted spine plates, thruster pods, hydraulic jaw)
## skimming half a meter off the ground on a blue gravity wake, a phase-drill nose cone, red plasma teeth, a
## red sensor bar for eyes and a dorsal fin with its tip snapped off. Sharkbite
## rides standing, surfer-style, one hand on the fin grip, the javelin slung on
## his back. Idle: a slow bob, the tail swaying. Move: a swimming glide, the
## tail sweeping wider. Attack: a short lunge and jaw snap. CQ Chomp lunges and
## bites; CW Thrash spins a full turn; CE Deep Dive noses into the ground and
## bursts back up; CR Last Bite opens the jaws wide, clamps, shakes and
## crunches. Death: Jarvis sinks into the ground and Sharkbite falls off.
##
## Transform: Jarvis breaches up out of the ground under him (surface), or
## noses down and sinks while he hops off (dive). Before the swap, at 70+
## Shark Bar (read from the unit's `mana` when its `resource_kind` is
## "shark_bar"), a red dorsal fin circles his feet for everyone to see.
## Cast keys: Q/W/E/R on foot, CQ/CW/CE/CR riding (a plain key cast while
## riding plays the riding move too).

const CHROME := Color(0.52, 0.6, 0.64)
const GUNMETAL := Color(0.2, 0.22, 0.25)  ## Jarvis armor.
const STEEL := Color(0.5, 0.54, 0.58)  ## Jarvis collars, pistons, bolts.
const BLOOD := Color(1.0, 0.21, 0.29)
const WAKE := Color(0.35, 0.7, 1.0)
## Seconds Jarvis takes to breach up or sink away.
const SWAP_TIME := 0.45
## Height of Jarvis's back where Sharkbite stands (hips go this much higher).
const RIDE_LIFT := 0.92
## Jarvis's hover height over the floor.
const HOVER := 0.5
## The sculpted sets (NpcSculpt) for Jarvis, the javelin and the warning fin:
## models of their own beside Sharkbite's body, drawn only while they show.
const PROP_LOOK := [Color("4A525B"), Color("24282C"), 0.3, ArtDirection.INK_WIDTH]

## 0 on foot, 1 riding; eases toward _target over SWAP_TIME.
var _form := 0.0
var _target := 0.0
var _cast_riding := false
var _death_riding := false
## Seconds since the last swap (ground splash ring), and which way it went.
var _swap_t := 9.0
var _swap_up := true
## Fin warning strength (0..1), eased from the Shark Bar.
var _fin_w := 0.0

var _shark: Node3D        ## Whole of Jarvis (moves up and down for breach/dive).
var _body: Node3D         ## Hull, pitches and rolls.
var _jaw: Node3D          ## Lower jaw, opens on X.
var _tail: Node3D         ## Tail, sways on Y.
var _tail_fin: Node3D
var _wake: MeshInstance3D
var _splash: Node3D
var _splash_mesh: MeshInstance3D
var _fin_ring: Node3D     ## The circling warning fin.
var _javelin: Node3D      ## In the right hand on foot.
var _sling: Node3D        ## The javelin slung on his back while riding.
var _teeth: Array[MeshInstance3D] = []
## Free to swing (nothing moves them yet): Sharkbite's repo chain with its
## hook and his debt tags; Jarvis's nose drill (spins on Z), pectoral fins
## (flap on Z), the harpoon's torn line off his fin and his "on loan" tag.
var _chain: Node3D
var _tags: Node3D
var _drill: Node3D
var _pec_l: Node3D
var _pec_r: Node3D
var _line: Node3D
var _loan_tag: Node3D

var _visor_mat: StandardMaterial3D
var _tooth_mat: StandardMaterial3D
var _blood_mat: StandardMaterial3D
var _eye_mat: StandardMaterial3D
var _wake_mat: StandardMaterial3D
var _splash_mat: StandardMaterial3D
var _fin_mat: StandardMaterial3D
var _chrome: StandardMaterial3D


func _build() -> void:
	# A long, low prowling stride (the base gait plants the feet for it).
	stride = 0.7
	custom_casts = ["Q", "W", "E", "R", "CQ", "CW", "CE", "CR"]
	death_style = "kneel"
	var plate := mat_hull
	_chrome = DarkRelay.hull_mat(CHROME)
	DarkRelay.add_rim(_chrome, team_color, 0.03, 1.6)
	_visor_mat = DarkRelay.glow_mat(Color(0.55, 0.95, 1.0), 2.6)
	_tooth_mat = DarkRelay.glow_mat(Color(0.92, 0.97, 1.0), 1.6)
	_blood_mat = DarkRelay.glow_mat(BLOOD, 2.6)
	_eye_mat = DarkRelay.glow_mat(BLOOD, 3.4)
	_wake_mat = glass_mat(WAKE, 0.45, 2.2)
	_splash_mat = glass_mat(WAKE.lightened(0.3), 0.6, 2.6)
	_fin_mat = DarkRelay.glow_mat(BLOOD, 2.2)
	humanoid({"hip": 0.92, "hip_w": 0.1, "leg_w": 0.11, "torso_w": 0.36, "torso_h": 0.5, "torso_d": 0.22, "head_r": 0.0, "arm_w": 0.09, "arm_len": 0.6})
	# Two-tone livery in the own palette's second paint (ArtDirection.OWN).
	livery(["shoulders", "thighs"])
	stride = 0.62
	arm_swing = 0.3
	lean = 0.22
	# A predator robot: shallow mechanical breaths, jittery head twitches like a
	# shark tasting the water, a low prowling swagger, and casts that coil and unwind.
	motion_style({
		"breath_rate": 2.4, "breath": 0.5, "sway_rate": 0.8, "sway": 0.5,
		"fidget": "twitch", "fidget_every": 5.0, "fidget_len": 1.2,
		"bounce": 0.35, "hip_roll": 0.09, "swagger": 1.8, "nod": -0.5, "crouch": 0.3, "tilt": 0.2,
		"atk_lean": 0.22, "atk_twist": 0.06, "atk_follow": 5.5,
		"cast_snap": 3.2, "cast_accent": "twist", "cast_amp": 0.08,
	})
	_build_robot()
	_build_jarvis()
	# Ground splash for breach and dive.
	_splash = pivot(Vector3(0, 0.04, 0))
	_splash_mesh = part(torus(0.9, 1.05, 28), _splash_mat, Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.3, 1), _splash)
	_splash_mesh.visible = false
	# The warning fin that circles his feet at 70+ Shark Bar.
	_fin_ring = pivot(Vector3.ZERO)
	var fin := part(prism(0.04, 0.42, 0.34), _fin_mat, Vector3(0.95, 0.2, 0), Vector3(0, 0, 0), Vector3.ONE, _fin_ring)
	fin.rotation_degrees = Vector3(0, 0, 0)
	part(torus(0.92, 0.98, 32), glass_mat(BLOOD, 0.25, 1.2), Vector3(0, 0.02, 0), Vector3.ZERO, Vector3(1, 0.2, 1), _fin_ring)
	_fin_ring.visible = false
	var u = get_parent()
	_target = _form_of(u)
	_form = _target
	_apply_form(0.0)
	_chain = pivot(Vector3(0.196, 0.0, 0.03), hips)
	_tags = pivot(Vector3(-0.196, 0.0, 0.0), hips)
	_drill = pivot(Vector3(0, 0.02, 1.9), _body)
	_pec_l = pivot(Vector3(0.44, -0.2, 0.62), _body)
	_pec_r = pivot(Vector3(-0.44, -0.2, 0.62), _body)
	_line = pivot(Vector3(0, 0.93, -0.12), _body)
	_loan_tag = pivot(Vector3(0.36, 0.2, -0.98), _body)


## Once the sculpted body has taken over the parts, Jarvis, the javelins and
## the warning fin swap theirs for their own sculpted sets.
func setup(champion_tint: Color, team_col: Color) -> void:
	super.setup(champion_tint, team_col)
	if sculpted == null:
		return
	for prop in [[_shark, "shark_jarvis"], [_javelin, "shark_javelin"], [_sling, "shark_javelin"], [_fin_ring, "shark_fin"]]:
		NpcSculpt.apply(prop[0], prop[1], PROP_LOOK)
	# Seen up close and one at a time, so no early drop to lighter LODs.
	for mi in find_children("*", "MeshInstance3D", true, false):
		mi.lod_bias = 1.0


static var _javelin_shot: PackedScene


## The Javelin of Jarvis on its own for a thrown shot: tip toward +Z,
## centered on its length (2.4 m), in its own paint and glow.
static func javelin_prop() -> Node3D:
	if _javelin_shot == null:
		var m := ChampionModel.create(load("res://data/sharkbite.tres"), Color.WHITE)
		var jav: Node3D = m.get("_javelin")
		jav.get_parent().remove_child(jav)
		jav.visible = true
		jav.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, -0.55))
		var shot := Node3D.new()
		shot.add_child(jav)
		for n in shot.find_children("*", "", true, false):
			n.owner = shot
		_javelin_shot = PackedScene.new()
		_javelin_shot.pack(shot)
		shot.queue_free()
		m.queue_free()
	return _javelin_shot.instantiate()


func _build_robot() -> void:
	# Chrome chest plate over the teal frame, a team band at the waist.
	part(box(0.32, 0.22, 0.03), _chrome, Vector3(0, 0.52, 0.115), Vector3(-6, 0, 0), Vector3.ONE, torso)
	part(box(0.37, 0.05, 0.23), mat_team, Vector3(0, 0.2, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Gill slits on the chest, like a shark's.
	for i in 3:
		part(box(0.012, 0.1, 0.02), _visor_mat, Vector3(-0.1 + 0.03 * i, 0.4, 0.118), Vector3(0, 0, -12), Vector3.ONE, torso)
	# A small dorsal ridge down his back.
	part(prism(0.03, 0.16, 0.2), _chrome, Vector3(0, 0.62, -0.13), Vector3(-90, 0, 0), Vector3.ONE, torso)
	# Head: a narrow wedge with the shark-tooth visor.
	part(box(0.2, 0.17, 0.22), mat_hull, Vector3(0, 0.02, 0), Vector3.ZERO, Vector3.ONE, head)
	part(prism(0.2, 0.08, 0.2), _chrome, Vector3(0, 0.14, -0.01), Vector3.ZERO, Vector3.ONE, head)
	# A small swept-back fin crest on top of the head, red-tipped.
	var crest := prism(0.22, 0.17, 0.03)
	crest.left_to_right = 0.9
	part(crest, _chrome, Vector3(0, 0.26, -0.04), Vector3(0, 90, 0), Vector3.ONE, head)
	part(box(0.035, 0.03, 0.05), _blood_mat, Vector3(0, 0.33, -0.13), Vector3(-30, 0, 0), Vector3.ONE, head)
	# Gill slits on the cheeks.
	for side in [-1.0, 1.0]:
		for i in 2:
			part(box(0.012, 0.07, 0.03), _visor_mat, Vector3(0.102 * side, 0.0, -0.02 - 0.04 * i), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.19, 0.06, 0.02), mat_trim, Vector3(0, 0.02, 0.112), Vector3.ZERO, Vector3.ONE, head)
	for i in 6:
		var x := -0.075 + 0.03 * i
		_teeth.append(part(prism(0.024, 0.04, 0.012), _tooth_mat, Vector3(x, 0.034, 0.123), Vector3(0, 0, 180), Vector3.ONE, head))
		_teeth.append(part(prism(0.024, 0.04, 0.012), _tooth_mat, Vector3(x + 0.015, 0.006, 0.123), Vector3.ZERO, Vector3.ONE, head))
	part(box(0.17, 0.014, 0.012), _visor_mat, Vector3(0, 0.02, 0.124), Vector3.ZERO, Vector3.ONE, head)
	# Three red tally notches on the left forearm.
	for i in 3:
		part(box(0.1, 0.014, 0.02), _blood_mat, Vector3(0, -0.36 - 0.045 * i, 0.048), Vector3(0, 0, 18), Vector3.ONE, arm_l)
	# Chrome gauntlets.
	for a in [arm_l, arm_r]:
		part(box(0.11, 0.18, 0.11), _chrome, Vector3(0, -0.48, 0), Vector3.ZERO, Vector3.ONE, a)
	# The Javelin of Jarvis in the right hand: shaft along local +Y of the
	# hand pivot (pointing up when the arm hangs), fin-tip head at the top.
	_javelin = pivot(Vector3(0, -0.02, 0.03), hand_r)
	_make_javelin(_javelin)
	# A second copy slung across his back, shown while riding.
	_sling = pivot(Vector3(0, 0.42, -0.15), torso)
	_sling.rotation_degrees = Vector3(0, 0, 38)
	_make_javelin(_sling)
	_sling.visible = false


func _make_javelin(root: Node3D) -> void:
	part(cyl(0.018, 0.022, 1.9, 8), mat_trim, Vector3(0, 0.35, 0), Vector3.ZERO, Vector3.ONE, root)
	part(cyl(0.028, 0.028, 0.12, 8), _blood_mat, Vector3(0, -0.2, 0), Vector3.ZERO, Vector3.ONE, root)
	part(cyl(0.03, 0.03, 0.05, 8), _visor_mat, Vector3(0, 1.22, 0), Vector3.ZERO, Vector3.ONE, root)
	# The broken fin tip: a flat, swept chrome blade.
	part(prism(0.16, 0.36, 0.025), _chrome, Vector3(0.02, 1.43, 0), Vector3(0, 90, -8), Vector3.ONE, root)
	part(prism(0.07, 0.16, 0.03), _tooth_mat, Vector3(0.0, 1.56, 0), Vector3(0, 90, 0), Vector3.ONE, root)


func _build_jarvis() -> void:
	_shark = pivot(Vector3(0, HOVER, 0))
	_body = pivot(Vector3(0, 0.45, 0), _shark)
	# Jarvis is a war machine, not a fish: dark gunmetal armor in faceted
	# segments, steel collars between them, bolted spine plates, vents,
	# thruster pods and a hydraulic jaw.
	var hull := DarkRelay.hull_mat(GUNMETAL)
	hull.metallic = 0.5
	hull.roughness = 0.5
	DarkRelay.add_rim(hull, team_color, 0.03, 1.4)
	var steel := DarkRelay.hull_mat(STEEL)
	steel.metallic = 0.55
	steel.roughness = 0.35
	var seam := DarkRelay.hull_mat(Color(0.03, 0.035, 0.04))
	var belly := DarkRelay.hull_mat(GUNMETAL.lightened(0.12))
	var dark := DarkRelay.hull_mat(GUNMETAL.darkened(0.35))
	var vent := DarkRelay.glow_mat(Color(0.3, 0.85, 1.0), 1.8)
	# Faceted 8-sided hull segments from the tail root to the snout base,
	# slightly flattened, with a steel collar at every joint.
	var prof := [[-1.35, 0.3], [-0.85, 0.41], [-0.25, 0.5], [0.45, 0.52], [1.0, 0.47], [1.45, 0.38]]
	for i in prof.size() - 1:
		var z0: float = prof[i][0]
		var r0: float = prof[i][1]
		var z1: float = prof[i + 1][0]
		var r1: float = prof[i + 1][1]
		part(cyl(r1, r0, z1 - z0, 8), hull, Vector3(0, 0, (z0 + z1) * 0.5), Vector3(90, 0, 22.5), Vector3(1, 1, 0.9), _body)
	for i in range(1, prof.size()):
		var zc: float = prof[i][0]
		var rc: float = prof[i][1]
		part(cyl(rc + 0.025, rc + 0.025, 0.06, 8), steel, Vector3(0, 0, zc), Vector3(90, 0, 22.5), Vector3(1, 1, 0.9), _body)
		part(cyl(rc + 0.03, rc + 0.03, 0.012, 8), seam, Vector3(0, 0, zc + 0.035), Vector3(90, 0, 22.5), Vector3(1, 1, 0.9), _body)
	# Flat armored keel plate under the belly.
	part(box(0.5, 0.06, 2.3), belly, Vector3(0, -0.43, 0.1), Vector3.ZERO, Vector3.ONE, _body)
	for i in 6:
		part(box(0.52, 0.065, 0.02), seam, Vector3(0, -0.43, -0.9 + 0.4 * i), Vector3.ZERO, Vector3.ONE, _body)
	# Overlapping spine plates down the back, each with two bolt heads.
	for i in 7:
		var z := -0.95 + 0.3 * i
		var pl := part(box(0.26, 0.05, 0.28), dark, Vector3(0, 0.47 - absf(z - 0.2) * 0.04, z), Vector3(-6, 0, 0), Vector3.ONE, _body)
		for side in [-1.0, 1.0]:
			part(sphere(0.018, 6), steel, Vector3(0.09 * side, 0.03, 0.08), Vector3.ZERO, Vector3.ONE, pl)
	for side in [-1.0, 1.0]:
		part(box(0.02, 0.07, 1.6), mat_team, Vector3(0.49 * side, 0.08, 0.0), Vector3(0, -3.0 * side, 0), Vector3.ONE, _body)
		# Intake louvers where gills would be.
		for i in 4:
			part(box(0.03, 0.18, 0.035), seam, Vector3(0.47 * side, -0.08, 0.72 - 0.09 * i), Vector3(0, 0, 8 * side), Vector3.ONE, _body)
			part(box(0.02, 0.14, 0.015), vent, Vector3(0.485 * side, -0.08, 0.72 - 0.09 * i), Vector3(0, 0, 8 * side), Vector3.ONE, _body)
		# Vertical panel seams on the flank.
		for z in [-0.6, 0.1, 0.95]:
			part(box(0.01, 0.42, 0.012), seam, Vector3(0.5 * side, -0.02, z), Vector3(0, 0, 4 * side), Vector3.ONE, _body)
		# Thruster pods low on the rear flank, glowing nozzles aft.
		var pod := pivot(Vector3(0.42 * side, -0.22, -0.65), _body)
		part(cyl(0.09, 0.11, 0.45, 8), steel, Vector3.ZERO, Vector3(90, 0, 22.5), Vector3.ONE, pod)
		part(cyl(0.12, 0.08, 0.1, 8), dark, Vector3(0, 0, -0.26), Vector3(90, 0, 22.5), Vector3.ONE, pod)
		part(cyl(0.07, 0.07, 0.02, 10), vent, Vector3(0, 0, -0.315), Vector3(90, 0, 0), Vector3.ONE, pod)
		# Pectoral fins: armored blades on a steel actuator hub.
		var pec := pivot(Vector3(0.44 * side, -0.24, 0.55), _body)
		pec.rotation_degrees = Vector3(0, 0, -28 * side)
		part(cyl(0.07, 0.07, 0.1, 8), steel, Vector3.ZERO, Vector3(0, 0, 90), Vector3.ONE, pec)
		var pm := prism(0.5, 0.6, 0.05)
		pm.left_to_right = 0.0 if side > 0.0 else 1.0
		part(pm, dark, Vector3(0.22 * side, 0, -0.15), Vector3(-90, 0, 0), Vector3.ONE, pec)
		part(box(0.42, 0.02, 0.03), vent, Vector3(0.24 * side, 0.03, 0.12), Vector3(0, 0, 0), Vector3.ONE, pec)
		# Hull number plate (J-4) as a dark stencil block.
		part(box(0.02, 0.12, 0.24), seam, Vector3(0.52 * side, 0.15, -0.3), Vector3.ZERO, Vector3.ONE, _body)
	# Faceted snout cone ending in the phase-drill tip, with two thin glowing
	# drill rings set into it.
	part(cyl(0.03, 0.38, 0.75, 8), hull, Vector3(0, 0.02, 1.8), Vector3(90, 0, 22.5), Vector3(1.0, 1.0, 0.75), _body)
	part(cyl(0.0, 0.07, 0.2, 8), steel, Vector3(0, 0.02, 2.24), Vector3(90, 0, 0), Vector3.ONE, _body)
	for i in 2:
		part(torus(0.15 + 0.09 * i, 0.175 + 0.09 * i, 8), _visor_mat, Vector3(0, 0.02, 2.0 - 0.17 * i), Vector3(90, 22.5, 0), Vector3(1.0, 1.0, 0.75), _body)
	# Red sensor bar for eyes in a dark visor slot, with a steel brow.
	part(box(0.78, 0.09, 0.1), seam, Vector3(0, 0.17, 1.31), Vector3(-12, 0, 0), Vector3.ONE, _body)
	part(box(0.72, 0.05, 0.08), _eye_mat, Vector3(0, 0.17, 1.335), Vector3(-12, 0, 0), Vector3.ONE, _body)
	part(box(0.82, 0.04, 0.2), steel, Vector3(0, 0.24, 1.26), Vector3(-14, 0, 0), Vector3.ONE, _body)
	# Upper teeth (fixed) and the lower jaw (opens on X).
	for i in 7:
		var x := -0.24 + 0.08 * i
		part(prism(0.05, 0.1, 0.03), _blood_mat, Vector3(x, -0.12, 1.42 - absf(x) * 0.5), Vector3(0, 0, 180), Vector3.ONE, _body)
	_jaw = pivot(Vector3(0, -0.2, 1.0), _body)
	part(box(0.6, 0.08, 0.6), dark, Vector3(0, -0.02, 0.32), Vector3.ZERO, Vector3.ONE, _jaw)
	part(box(0.62, 0.02, 0.04), steel, Vector3(0, -0.06, 0.6), Vector3.ZERO, Vector3.ONE, _jaw)
	for i in 6:
		var x := -0.2 + 0.08 * i
		part(prism(0.05, 0.1, 0.03), _blood_mat, Vector3(x, 0.06, 0.5 - absf(x) * 0.5), Vector3.ZERO, Vector3.ONE, _jaw)
	# Hydraulic jaw hinge: steel hub and a piston on each side.
	for side in [-1.0, 1.0]:
		part(cyl(0.07, 0.07, 0.06, 10), steel, Vector3(0.32 * side, 0.02, 0.0), Vector3(0, 0, 90), Vector3.ONE, _jaw)
		part(cyl(0.025, 0.025, 0.3, 6), steel, Vector3(0.33 * side, 0.12, -0.1), Vector3(-35, 0, 0), Vector3.ONE, _jaw)
	# Dorsal fin: an armored blade with a steel leading edge and its tip
	# snapped off, a red-lit jagged break along the top. The grip ring sits
	# at its front edge.
	var dm := prism(0.8, 0.62, 0.07)
	dm.left_to_right = 0.85
	part(dm, hull, Vector3(0, 0.68, 0.05), Vector3(0, 90, 0), Vector3.ONE, _body)
	part(box(0.04, 0.5, 0.06), steel, Vector3(0, 0.7, 0.38), Vector3(-33, 0, 0), Vector3.ONE, _body)
	part(box(0.09, 0.05, 0.16), _blood_mat, Vector3(0, 0.98, -0.12), Vector3(-20, 0, 0), Vector3.ONE, _body)
	part(prism(0.05, 0.07, 0.09), _blood_mat, Vector3(0, 1.01, -0.03), Vector3(0, 90, 0), Vector3.ONE, _body)
	part(torus(0.05, 0.075, 8), steel, Vector3(0, 0.57, 0.42), Vector3(0, 90, 0), Vector3.ONE, _body)
	# Tail: two faceted stalk segments on a steel joint, and a tall crescent
	# fin of armor plates with a glowing trailing seam.
	_tail = pivot(Vector3(0, 0.02, -1.35), _body)
	part(cyl(0.29, 0.2, 0.45, 8), hull, Vector3(0, 0, -0.22), Vector3(90, 0, 22.5), Vector3(1, 1, 0.9), _tail)
	part(cyl(0.22, 0.22, 0.06, 8), steel, Vector3(0, 0, -0.46), Vector3(90, 0, 22.5), Vector3(1, 1, 0.9), _tail)
	part(cyl(0.19, 0.11, 0.4, 8), hull, Vector3(0, 0, -0.68), Vector3(90, 0, 22.5), Vector3(1, 1, 0.9), _tail)
	_tail_fin = pivot(Vector3(0, 0, -0.85), _tail)
	part(cyl(0.12, 0.12, 0.12, 8), steel, Vector3.ZERO, Vector3(90, 0, 22.5), Vector3.ONE, _tail_fin)
	var up := prism(0.5, 0.85, 0.07)
	up.left_to_right = 0.9
	part(up, dark, Vector3(0, 0.38, -0.1), Vector3(0, 90, 0), Vector3.ONE, _tail_fin)
	var lo := prism(0.4, 0.55, 0.07)
	lo.left_to_right = 0.9
	part(lo, dark, Vector3(0, -0.26, -0.06), Vector3(180, 90, 0), Vector3.ONE, _tail_fin)
	part(box(0.03, 0.6, 0.02), vent, Vector3(0, 0.3, -0.3), Vector3(-30, 0, 0), Vector3.ONE, _tail_fin)
	# Blue gravity wake on the floor under him.
	_wake = part(torus(0.55, 0.75, 28), _wake_mat, Vector3(0, -HOVER + 0.03, 0.1), Vector3.ZERO, Vector3(1.0, 0.15, 2.3), _shark)


## 1.0 when the unit rides Jarvis, 0.0 on foot (or no unit).
static func _form_of(u) -> float:
	if u == null:
		return 0.0
	var f = u.get("shark_form")
	return 1.0 if f != null and str(f) == "jarvis" else 0.0


## Shark Bar 0..1 from the unit, or 0 when it has no bar.
static func _bar_of(u) -> float:
	if u == null:
		return 0.0
	var rk = u.get("resource_kind")
	if rk == null:
		var d = u.get("data")
		rk = d.get("resource_kind") if d != null else null
	if rk == null or str(rk) != "shark_bar":
		return 0.0
	var m = u.get("mana")
	var mx = u.get("max_mana")
	if m == null:
		return 0.0
	return clampf(float(m) / maxf(float(mx) if mx != null else 100.0, 1.0), 0.0, 1.0)


func _set_target(want: float) -> void:
	if want == _target:
		return
	_target = want
	_swap_t = 0.0
	_swap_up = want > 0.5


func _update_form(delta: float) -> void:
	var u = get_parent()
	if u != null and u.get("shark_form") != null:
		_set_target(_form_of(u))
	_form = move_toward(_form, _target, delta / SWAP_TIME)
	_swap_t += delta
	var bar := _bar_of(u)
	var want_fin := 1.0 if bar >= 0.7 and _target < 0.5 and not dying else 0.0
	_fin_w = move_toward(_fin_w, want_fin, delta * 3.0)
	_apply_form(delta)


## Shows the shark and lifts the rider by the eased form value.
func _apply_form(_delta: float) -> void:
	var f := ease01(_form)
	# Breach: Jarvis rises from below the floor with a small overshoot;
	# dive: he noses down and sinks.
	var rise := f + 0.12 * sin(PI * f)
	_shark.visible = f > 0.02
	_shark.position.y = lerpf(-1.6, HOVER, rise)
	_shark.rotation.x = (1.0 - f) * (0.5 if _swap_up else -0.6)
	_javelin.visible = f < 0.5
	_sling.visible = f >= 0.5
	# Splash ring for 0.6 s after a swap.
	var s := _swap_t / 0.6
	_splash_mesh.visible = s < 1.0
	if s < 1.0:
		_splash.scale = Vector3.ONE * (0.6 + 1.4 * s)
		_splash_mat.albedo_color.a = 0.6 * (1.0 - s)
	_fin_ring.visible = _fin_w > 0.01
	if _fin_ring.visible:
		_fin_ring.rotation.y = time * 2.6
		_fin_ring.scale = Vector3(1, _fin_w, 1)


func on_attack() -> void:
	super.on_attack()


func on_cast(kind: String) -> void:
	super.on_cast(kind)
	if dying:
		return
	_cast_riding = _target > 0.5 or cast_key.begins_with("C")
	# Riding moves that need longer than a plain cast: the dive and the ult.
	var mk := _move_key()
	if mk == "CR":
		cast_len = ULT_CAST_LEN
	elif mk == "CE":
		cast_len = 0.85
	elif mk == "CW":
		cast_len = 0.6
	elif mk == "E":
		cast_len = 0.6


func on_death() -> void:
	if dying:
		return
	_death_riding = _form > 0.5
	death_style = "crumple" if _death_riding else "short_out"
	super.on_death()


## Whether he dies (or died) in the saddle, which picks his fall and its sound.
func rides_jarvis() -> bool:
	return _death_riding if dying else _form > 0.5


func on_revive() -> void:
	super.on_revive()
	_target = 0.0
	_form = 0.0
	_apply_form(0.0)


## The move for the current cast: Q/W/E/R on foot, CQ/CW/CE/CR riding.
func _move_key() -> String:
	if cast_key in ["CQ", "CW", "CE", "CR"]:
		return cast_key
	if cast_key in ["Q", "W", "E", "R"] and _cast_riding:
		return "C" + cast_key
	return cast_key


func _pose(delta: float) -> void:
	if not (dying and _death_riding):
		_update_form(delta)
	pose_humanoid()
	var f := ease01(_form)
	var run := minf(stride_scale, 1.0)
	var still := idle_weight()
	var key := _move_key() if cast_pulse > 0.0 else ""
	var t := cast_t()
	var env := cast_env()
	_javelin.position = Vector3(0, -0.02, 0.03)
	if time > 0.0 and not dying:
		var lag := run * sin(gait_phase - 0.65) + 0.2 * still * sin(time * 2.4)
		var swing := sin(PI * attack_kick) + sin(TAU * t) * env
		_chain.rotation = Vector3(0.48 * lag + 0.39 * swing, 0, 0.12 * lag)
		_tags.rotation = Vector3(-0.37 * lag + 0.31 * swing, 0, -0.22 * lag)
	_pose_prowl(still, run, 1.0 - f)
	_pose_robot_foot(key, t, env, still, 1.0 - f)
	if not dying:
		_pose_jarvis(key, t, env, run, still, f)
		_pose_rider(f, run, still)
	elif not _death_riding:
		death_style = "kneel"
	# Visor teeth dim on death.
	if dying:
		_tooth_mat.emission_energy_multiplier = lerpf(1.6, 0.05, ease01(death_t / 0.8))
		_visor_mat.emission_energy_multiplier = lerpf(2.6, 0.05, ease01(death_t / 0.8))


## Sharkbite's own body motion on foot, over the shared humanoid base.
## Idle: a low hunter's crouch, the torso and head sweeping side to side
## like a shark scanning the water, the free hand open and ready.
## Walk: a long, hunched prowl with a swimming S-curve: the torso swings
## and rolls with each step while the head stays fixed on the target; the
## free hand reaches ahead and the javelin trails behind (no arm swing).
func _pose_prowl(still: float, run: float, w: float) -> void:
	if w <= 0.0:
		return
	var scan := sin(time * 0.8)
	# Idle scan.
	hips.position.x += 0.05 * scan * still * w
	torso.rotation.x += 0.28 * still * w
	torso.rotation.y += 0.45 * scan * still * w
	torso.rotation.z += 0.08 * scan * still * w
	head.rotation.y += 0.5 * sin(time * 0.8 - 0.7) * still * w
	head.rotation.x += -0.2 * still * w
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.55 + 0.12 * sin(time * 1.6), 0.0, 0.45), still * w)
	# Walk prowl.
	var ph := gait_phase
	var m := run * (1.0 - still) * w
	torso.rotation.x += 0.34 * m
	torso.rotation.z += -0.22 * sin(ph) * m
	torso.rotation.y += 0.4 * cos(ph) * m
	head.rotation.y += -0.4 * cos(ph) * m
	head.rotation.x += -0.25 * m
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.95 + 0.15 * sin(ph), 0.0, 0.35), m)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(0.45, 0.0, -0.3), m)


## On-foot moves (blended out as he mounts).
func _pose_robot_foot(key: String, t: float, env: float, still: float, w: float) -> void:
	if w <= 0.0:
		return
	# Javelin held upright at his side; a lazy twirl every few seconds.
	var twirl := still * maxf(0.0, sin(time * 0.9)) ** 8
	_javelin.rotation = Vector3(0.15, twirl * TAU, 0.32)
	arm_r.rotation.x += -0.35 * w
	arm_r.rotation.z += -0.32 * w
	if time > 0.0:
		var enter := ease01(time / 0.24)
		var trail := (1.0 - still) * w
		var twirl_w := 0.0 if dying else flourish() * w
		arm_r.rotation.z -= 0.23 * enter * w + 0.47 * twirl_w
		arm_r.rotation.x += 0.43 * trail - 0.62 * twirl_w
		_javelin.rotation = Vector3(0.15, 0, 0.32 - 0.24 * trail)
		_javelin.rotation.x += 1.22 * sin(TAU * flourish_t()) * twirl_w
		if trail > 0.0:
			_point_spear(Vector3(-0.23, 0.35 + 0.11 * gait_wave(0.4), -1.0), trail)
	if key == "":
		var draw := ease01(windup_blend) * (1.0 - ease01(attack_kick / 0.27)) * w
		var hit := ease01(attack_kick / 0.86) * w
		_arm(arm_r, Vector3(-0.3, -0.12, -0.94), draw)
		_arm(arm_l, Vector3(-1.37, 0.0, 0.46), draw)
		hips.rotation.y += -0.26 * draw + 0.22 * hit
		torso.rotation.y += -0.32 * draw + 0.27 * hit
		torso.rotation.x = lerpf(torso.rotation.x, 0.61, hit)
		torso.rotation.y = lerpf(torso.rotation.y, 0.28, hit)
		head.rotation.y += 0.32 * draw - 0.27 * hit
		hips.position.z += 0.4 * hit - 0.06 * draw
		hips.position.y -= 0.064 * hit
		leg_l.rotation.x -= 0.54 * hit
		leg_r.rotation.x += 0.43 * hit
		_arm(arm_r, Vector3(-2.03, -0.38, 0.0), hit)
		_arm(arm_l, Vector3(0.82, 0.0, 0.77), hit)
		_point_spear(Vector3(-0.18, 0.27, 1.0), draw)
		_point_spear(Vector3(-0.04, -0.06, 1.0), hit)
		# Slide the shaft through the palm, retaining the last section of grip.
		_javelin.position += _javelin.basis.y * (0.32 * hit)
		return
	var act := ease01(t / 0.1) * env * w
	match key:
		"Q", "R":
			# Lead with the shoulder. Blood Trail brings the whole stance through.
			var heavy := key == "R"
			var go := ease01((t - 0.085) / 0.115)
			var lunge := go * act
			var twist := (1.0 if heavy else 0.61) * act
			torso.rotation.y += lerpf(-0.88, 0.68, go) * twist
			torso.rotation.x += lerpf(-0.29, 0.32, go) * twist
			hips.rotation.y += lerpf(-0.34, 0.31, go) * twist
			hips.position.z += (0.31 if heavy else 0.14) * lunge
			hips.position.y -= 0.068 * lunge
			leg_l.rotation.x -= (0.62 if heavy else 0.38) * lunge
			leg_r.rotation.x += 0.46 * lunge
			head.rotation.y -= 0.58 * torso.rotation.y * act
			_arm(arm_r, Vector3(lerpf(-2.94, -1.88, go), -0.48, -0.28), act)
			_arm(arm_l, Vector3(lerpf(-1.12, 0.94, go), 0, 0.91 if heavy else 0.55), act)
			_point_spear(Vector3(0, 0.27 * (1.0 - go), 1.0), act)
			_javelin.visible = w > 0.5 and not (t > 0.2 and t < (0.86 if heavy else 0.75))
		"W":
			var duck := ease01(t / 0.18) * env * w
			hips.position.y -= 0.077 * duck
			leg_l.rotation.x -= 0.5 * duck
			leg_r.rotation.x += 0.47 * duck
			torso.rotation.x += 0.42 * duck
			torso.rotation.y += 0.48 * sin(TAU * t) * duck
			_arm(arm_l, Vector3(0.75, 0, 0.7), duck)
			_arm(arm_r, Vector3(0.3, 0, -0.78), duck)
			_point_spear(Vector3(-0.22, 0.1, -1.0), duck)
		"E":
			var flip := ease01(t / 0.86)
			var tuck := sin(PI * flip)
			hips.position.y += 0.95 * tuck
			hips.rotation.x = TAU * flip
			leg_l.rotation.x -= 1.24 * tuck
			leg_r.rotation.x -= 1.03 * tuck
			_arm(arm_r, Vector3(-0.78, 0, -0.91), tuck)
			_arm(arm_l, Vector3(-1.41, 0, 0.34), tuck)
			_javelin.rotation.x -= 1.1 * tuck


func _point_spear(direction: Vector3, weight: float) -> void:
	var grip := hips.basis * torso.basis * arm_r.basis * hand_r.basis
	var axis := (grip.inverse() * direction).normalized()
	_javelin.quaternion = _javelin.quaternion.slerp(Quaternion(Vector3.UP, axis), weight)


## Surfer stance on Jarvis's back, blended in by the form value.
func _pose_rider(f: float, run: float, still: float) -> void:
	if f <= 0.0:
		return
	# Work in the hull's frame so a dive, lunge or roll carries both boots.
	# The +X boot stands forward, the -X boot aft.
	var hull := _shark.transform * _body.transform
	var stance := Basis(Vector3.UP, -0.43)
	var center := Vector3(0.0, 1.255, -0.15)
	var seat := hull * center
	seat.y += 0.48 * sin(PI * f)
	hips.position = hips.position.lerp(seat, f)
	hips.quaternion = hips.quaternion.slerp((hull.basis * stance).get_rotation_quaternion(), f)
	_plate(leg_l, stance.inverse() * (Vector3(0.44, 0.43, 0.05) - center), f)
	_plate(leg_r, stance.inverse() * (Vector3(-0.44, 0.42, -0.35) - center), f)
	var bank := _body.rotation.z
	var drive := _body.position.z
	torso.rotation = torso.rotation.lerp(Vector3(0.21 + 0.15 * run - 0.13 * drive, 0.43, -bank * 0.8), f)
	head.rotation = head.rotation.lerp(Vector3(-0.16, -0.14 * bank, -0.4 * bank), f)
	_arm(arm_l, Vector3(-0.38, -0.5, -0.35), f)
	_arm(arm_r, Vector3(-0.38 - 0.25 * drive, 0, -1.0 - 0.16 * sin(time * 2.0) - bank), f)


func _plate(leg: Node3D, boot: Vector3, f: float) -> void:
	leg.position.y = lerpf(leg.position.y, 0.0, f)
	var axis := (boot - Vector3(leg.position.x, 0, 0)).normalized()
	leg.quaternion = leg.quaternion.slerp(Quaternion(Vector3.DOWN, axis), f)


func _pose_jarvis(key: String, t: float, env: float, run: float, still: float, f: float) -> void:
	_shark.rotation.y = 0.0
	if not _shark.visible:
		return
	# Cross-fade two constant clocks rather than retiming the whole swim.
	var sway := lerpf(0.18 * sin(time * 2.0), 0.46 * sin(time * 7.0), run)
	var lag := lerpf(0.14 * sin(time * 2.0 - 0.48), 0.35 * sin(time * 7.0 - 0.62), run)
	_tail.rotation.y = sway
	_tail_fin.rotation.y = lag
	_body.rotation = Vector3(0.04 * sin(time * 1.6) * still, -sway * 0.15, -sway * 0.21)
	_body.position = Vector3(0, 0.45 + 0.064 * sin(time * 1.6) * still, 0)
	_jaw.rotation.x = 0.0
	_wake.scale = Vector3(1.0 + 0.06 * sin(time * 3.0), 0.15, 2.3 + 0.5 * run)
	_wake_mat.albedo_color.a = 0.45 * f
	if time > 0.0:
		_drill.rotation.z = time * 6.7 + 0.35 * sin(time * 3.0)
		_pec_l.rotation.z = 0.56 * lag + 0.12 * sin(time * 2.3)
		_pec_r.rotation.z = 0.56 * lag - 0.12 * sin(time * 2.3)
		_line.rotation = Vector3(0.2 * run, 0, -0.75 * lag)
		_loan_tag.rotation = Vector3(0.42 * run + 0.23 * lag, 0, 0.38 * sway)
	if key == "":
		var hit := ease01(attack_kick / 0.88)
		var load := windup_blend * (1.0 - ease01(attack_kick / 0.24))
		_jaw.rotation.x = 0.7 * load + 0.075 * hit
		_body.position.z = 0.87 * hit - 0.21 * load
		_body.rotation.x -= 0.18 * load
		_body.rotation.y *= 1.0 - hit
		_pec_l.rotation.z += 0.37 * hit
		_pec_r.rotation.z -= 0.37 * hit
		return
	if f < 0.5:
		return
	match key:
		"CQ":
			var open := ease01(t / 0.09)
			var bite := ease01((t - 0.09) / 0.11)
			var drive := bite * (1.0 - ease01((t - 0.24) / 0.59))
			_body.position.z = 1.17 * drive - 0.12 * open * (1.0 - bite)
			_body.position.y += 0.18 * open * (1.0 - bite) - 0.08 * drive
			_jaw.rotation.x = 0.85 * open * (1.0 - bite)
			_body.rotation.x += -0.22 * open * (1.0 - bite) + 0.11 * drive
		"CW":
			var spin := ease01(t / 0.81)
			var whip := sin(PI * spin)
			_shark.rotation.y = TAU * spin
			_tail.rotation.y += 0.83 * whip
			_tail_fin.rotation.y += 0.54 * sin(TAU * spin)
			_body.rotation.z -= 0.31 * whip
			_jaw.rotation.x = 0.38 * whip
		"CE":
			var down := ease01(t / 0.2)
			var up := ease01((t - 0.34) / 0.55)
			var depth := down * (1.0 - up)
			_shark.position.y = HOVER - 1.97 * depth + 0.47 * sin(PI * up) * up
			_shark.rotation.x = 0.63 * depth - 0.56 * sin(PI * up)
		"CR":
			var open := ease01(t / 0.12)
			var bite := ease01((t - 0.12) / 0.08)
			var shake := sin(t * 32.0) * bite * (1.0 - ease01((t - 0.62) / 0.26))
			var crunch := sin(PI * ease01((t - 0.56) / 0.21))
			_jaw.rotation.x = 0.97 * open * (1.0 - bite) + 0.31 * crunch
			_body.rotation.y += 0.23 * shake
			_body.rotation.z += 0.13 * shake
			_body.position.z = (0.92 * bite + 0.22 * crunch) * env
			_body.rotation.x += -0.19 * open * (1.0 - bite) + 0.11 * crunch


## On foot he shorts out: a hard spasm with arms locked out and the head
## snapped back, a lurch as the legs give, then he pitches forward with a
## half turn and sinks into the floor like a shark going under.
func _death_pose(d: float) -> void:
	if death_style != "short_out" or hips == null:
		super._death_pose(d)
		return
	var jolt := ease01(d / 0.12) * (1.0 - ease01((d - 0.3) / 0.15))
	var buzz := sin(d * 90.0) * jolt
	var give := ease01((d - 0.25) / 0.25)
	var dive := ease01((d - 0.45) / 0.4)
	var sink := ease01((d - 0.7) / 0.3)
	torso.rotation = Vector3(-0.35 * jolt + 0.7 * give, 0.12 * buzz, 0.2 * buzz)
	head.rotation = Vector3(-0.7 * jolt + 0.6 * dive, 0.0, 0.25 * buzz)
	_arm(arm_l, Vector3(-0.3, 0, 1.5), jolt)
	_arm(arm_r, Vector3(-0.3, 0, -1.5), jolt)
	_arm(arm_l, Vector3(-2.4, 0, 0.2), dive)
	_arm(arm_r, Vector3(-2.4, 0, -0.2), dive)
	hips.position.y -= hip_height * 0.3 * give
	leg_l.rotation = Vector3(-0.9 * give, 0, 0.25 * give)
	leg_r.rotation = Vector3(0.35 * give, 0, -0.1 * give)
	rotation.y = 0.9 * dive * death_side
	rotation.x = 1.35 * dive
	position.y = -0.55 * sink


func _death_extra(d: float) -> void:
	# Let the shared kneel fold the legs. Bring the shaft down beside the
	# fallen hand instead of carrying it under the map with a diving root.
	var settle := ease01(d / 0.62)
	_chain.rotation = Vector3(0.52 * settle, 0.0, 0.14 * sin(16.0 * d) * (1.0 - settle))
	_tags.rotation = Vector3(-0.36 * settle, 0.0, 0.28 * settle)
	if not _death_riding:
		hips.position.x *= 1.0 - settle
		hips.position.y = lerpf(hips.position.y, hip_height * 0.55, settle)
		torso.rotation.y *= 1.0 - settle
		head.rotation.y *= 1.0 - settle
		var flop := ease01((d - 0.18) / 0.53)
		var grip := basis * hips.basis * torso.basis * arm_r.basis * hand_r.basis
		var axis := grip.inverse() * Vector3(-0.74, 0.0, 0.67).normalized()
		_javelin.quaternion = _javelin.quaternion.slerp(Quaternion(Vector3.UP, axis.normalized()), flop)
		return
	# The rider peels off sideways as the hull goes down.
	var sink := ease01(d / 0.83)
	var spill := ease01(d / 0.67)
	_shark.position.y = lerpf(HOVER, -3.0, sink)
	_shark.rotation.x = 0.46 * sink
	_shark.visible = sink < 1.0
	_wake_mat.albedo_color.a = 0.45 * (1.0 - sink)
	_splash_mesh.visible = false
	_fin_ring.visible = false
	hips.position = Vector3(1.02 * spill, lerpf(2.18, hip_height * 0.3, spill), -0.15)
	hips.rotation = Vector3(0, 0.5 + 0.82 * spill, -0.52 * spill)
	torso.rotation.y = -0.45 * (1.0 - spill)
	arm_l.rotation = Vector3(-1.0 + 1.2 * spill, 0, 0.25 + 0.5 * spill)
	arm_r.rotation = Vector3(-0.3 + 0.5 * spill, 0, -0.9 + 0.45 * spill)
