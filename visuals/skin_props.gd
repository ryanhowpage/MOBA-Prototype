class_name SkinProps
extends RefCounted
## What a higher tier skin brings out for its own recall or death and puts away
## again: The Count's coffin, Wood-Fired's oven, the Moon Hunter's stag. Its
## model script asks for them once it is set up,
##
##   func setup(champion_tint: Color, team_col: Color) -> void:
##       super(champion_tint, team_col)
##       props = SkinProps.add(self)
##
## and from then on props["coffin"] is a Node3D that _recall_pose() and
## _death_extra() show and move, with the pivots listed in PARTS under
## props["coffin/lid"]. Added after setup, so the skin's mesh does not count
## them as part of the body. Everything starts hidden, standing on the floor at
## the model's feet and facing +Z. Presentation only: nothing here blocks,
## hides or marks anything in the match.

## Skin id -> {prop: its own pivots}.
const PARTS := {
	"corona_sun_king": {"marble": []},
	"flashpoint_wood_fired": {"oven": ["door"]},
	"umbra_the_count": {"coffin": ["lid"], "dust": []},
	"regolith_dragonworks": {"ore": []},
	"vesper_moon_hunter": {"stag": ["neck", "leg_fl", "leg_fr", "leg_bl", "leg_br"]},
	"sable_jackal_of_the_dead": {"doorway": ["leaf_l", "leaf_r"], "sand": []},
	"strafe_quick_draw": {"sunset": []},
	"zerus_plague_doctor": {"watch": ["cover"], "bag": ["flap_l", "flap_r"]},
	"orrery_music_box": {"box": ["lid", "crank"]},
	"truss_toy_blocks": {"bricks": []},
	"chorus_main_stage": {"spotlight": []},
	"cadence_siren_song": {"wave": ["curl"]},
	"lumen_lucky_goldfish": {"scoop": []},
	"keel_drowned_admiral": {"water": [], "crab": ["claw_l", "claw_r"]},
}
const BRICKS := 40
const BRICK_COLORS := ["FFD23A", "35A852", "2E6FD8", "E23B33"]


## Builds `m`'s props under it, hidden: {name: node, "name/pivot": node}.
static func add(m: ChampionModel) -> Dictionary:
	var out := {}
	for id: String in PARTS.get(m.skin_id, {}):
		var root := Node3D.new()
		root.name = "Prop_" + id
		out[id] = root
		_build(id, root, m)
		for p: String in PARTS[m.skin_id][id]:
			out[id + "/" + p] = root.find_child(p, true, false)
		root.visible = false
		m.add_child(root)
	return out


static func _build(id: String, r: Node3D, m: ChampionModel) -> void:
	match id:
		"marble":
			_part(r, ChampionModel.sphere(0.06, 14), _glow("FFF6DC", 4.0), Vector3(0, 0.06, 0))
			_part(r, ChampionModel.sphere(0.085, 14), _ghost("FFC24A", 0.3), Vector3(0, 0.06, 0))
		"oven":
			_oven(r)
		"coffin":
			_coffin(r, m)
		"dust":
			_heap(r, _paint("6B5A64"), 0.46, 0.17)
			_heap(r, _paint("8A7680"), 0.26, 0.24)
		"sand":
			_heap(r, _paint("D9B36A"), 0.5, 0.2)
			_heap(r, _paint("EBCB87"), 0.3, 0.28)
		"ore":
			# A ring he can curl up in: low in the middle, higher at the rim.
			for i in 22:
				var a := i * 2.4
				var far := 0.25 + 0.62 * sqrt((i + 0.5) / 22.0)
				var size := 0.17 + 0.1 * _dice(i)
				var rock := _part(r, _gem(size, 6), _paint(["5B6470", "6E5A48", "7A8794"][i % 3]), Vector3(cos(a) * far, size * 0.55 + 0.1 * far, sin(a) * far))
				rock.rotation = Vector3(_dice(i + 40) * 3.0, _dice(i + 80) * 6.0, 0)
				if i % 4 == 1:
					_part(r, _gem(0.1, 5), _glow("FFC24A", 2.0), Vector3(cos(a) * far, size + 0.12, sin(a) * far), Vector3(20, i * 50, 15))
		"stag":
			_stag(r)
		"doorway":
			_doorway(r)
		"sunset":
			var sun := _part(r, ChampionModel.cyl(1.35, 1.35, 0.03, 40), _glow("FF9A3A", 1.6), Vector3(0, 0.75, -1.1), Vector3(90, 0, 0))
			sun.name = "sun"
			_part(r, ChampionModel.cyl(1.1, 1.1, 0.03, 40), _glow("FFD27A", 2.0), Vector3(0, 0.75, -1.07), Vector3(90, 0, 0))
		"watch":
			_part(r, ChampionModel.cyl(0.085, 0.085, 0.03, 20), _paint("C9B98A", true), Vector3.ZERO, Vector3(90, 0, 0))
			_part(r, ChampionModel.cyl(0.07, 0.07, 0.01, 20), _glow("B8FF7A", 1.2), Vector3(0, 0, 0.017), Vector3(90, 0, 0))
			_part(r, ChampionModel.box(0.008, 0.05, 0.006), _paint("1A1A20"), Vector3(0, 0.022, 0.025))
			_part(r, ChampionModel.box(0.036, 0.008, 0.006), _paint("1A1A20"), Vector3(0.016, 0, 0.025))
			_part(r, ChampionModel.torus(0.018, 0.028, 12), _paint("C9B98A", true), Vector3(0, 0.105, 0), Vector3(90, 0, 0))
			var cover := _pivot(r, "cover", Vector3(-0.085, 0, 0.02))
			_part(cover, ChampionModel.cyl(0.085, 0.085, 0.012, 20), _paint("C9B98A", true), Vector3(0.085, 0, 0.012), Vector3(90, 0, 0))
		"bag":
			_part(r, ChampionModel.box(0.56, 0.3, 0.26), _paint("3A261A"), Vector3(0, 0.15, 0))
			_part(r, ChampionModel.box(0.58, 0.04, 0.28), _paint("C9B98A", true), Vector3(0, 0.1, 0))
			for s in [-1.0, 1.0]:
				var flap := _pivot(r, "flap_l" if s > 0.0 else "flap_r", Vector3(0, 0.3, 0.13 * s))
				_part(flap, ChampionModel.box(0.54, 0.16, 0.03), _paint("4A3020"), Vector3(0, 0.07, -0.05 * s), Vector3(-38 * s, 0, 0))
			for i in 3:
				_part(r, ChampionModel.cyl(0.025, 0.045, 0.14, 8), _glow(["8CFF5A", "E3C04A", "8CFF5A"][i], 1.4), Vector3(-0.15 + 0.15 * i, 0.33, 0))
		"box":
			_music_box(r)
		"bricks":
			# Brick i is get_child(i), lying at its own spot of a neat pile.
			for i in BRICKS:
				var b := _pivot(r, "brick%d" % i, brick_place(i))
				var wide := 0.2 if i % 3 != 2 else 0.1
				var paint := _paint(BRICK_COLORS[i * 7 % 4])
				_part(b, ChampionModel.box(wide, 0.09, 0.1), paint, Vector3(0, 0.045, 0))
				for x in ([-0.05, 0.05] if wide > 0.15 else [0.0]):
					_part(b, ChampionModel.cyl(0.028, 0.028, 0.025, 8), paint, Vector3(x, 0.1, 0))
		"spotlight":
			_part(r, ChampionModel.cyl(0.12, 0.95, 4.2, 28), _ghost("FFF2D0", 0.16), Vector3(0, 2.1, 0))
			_part(r, ChampionModel.cyl(0.95, 0.95, 0.012, 32), _ghost("FFF2D0", 0.4), Vector3(0, 0.02, 0))
		"wave":
			_wave(r)
		"scoop":
			_part(r, ChampionModel.torus(0.5, 0.57, 28), _paint("E23B5A"), Vector3.ZERO)
			_part(r, ChampionModel.cyl(0.035, 0.05, 1.1, 10), _paint("E23B5A"), Vector3(0, 0.1, -1.08), Vector3(80, 0, 0))
			_part(r, ChampionModel.sphere(0.5, 18), _ghost("FFFFFF", 0.22), Vector3(0, -0.02, 0), Vector3.ZERO, Vector3(1, 0.35, 1))
		"water":
			_part(r, ChampionModel.cyl(0.95, 1.05, 0.05, 32), _ghost("2FA79A", 0.5), Vector3(0, 0.03, 0))
			_part(r, ChampionModel.torus(0.92, 1.0, 32), _glow("BFFFF0", 1.2), Vector3(0, 0.055, 0), Vector3.ZERO, Vector3(1, 0.35, 1))
			_part(r, ChampionModel.torus(0.5, 0.53, 28), _glow("8CFFD8", 0.8), Vector3(0, 0.055, 0), Vector3.ZERO, Vector3(1, 0.35, 1))
		"crab":
			var shell := _paint("E0705A")
			_part(r, ChampionModel.sphere(0.085, 12), shell, Vector3(0, 0.075, 0), Vector3.ZERO, Vector3(1.25, 0.65, 0.9))
			for s in [-1.0, 1.0]:
				_part(r, ChampionModel.cyl(0.008, 0.008, 0.05, 6), shell, Vector3(0.03 * s, 0.14, 0.05))
				_part(r, ChampionModel.sphere(0.016, 8), _paint("14303A"), Vector3(0.03 * s, 0.17, 0.05))
				for i in 3:
					_part(r, ChampionModel.box(0.09, 0.015, 0.018), shell, Vector3(0.13 * s, 0.045, -0.05 + 0.045 * i), Vector3(0, 0, -35 * s))
				var claw := _pivot(r, "claw_l" if s > 0.0 else "claw_r", Vector3(0.09 * s, 0.08, 0.06))
				_part(claw, ChampionModel.sphere(0.04, 10), shell, Vector3(0.035 * s, 0.02, 0.05), Vector3.ZERO, Vector3(0.8, 0.7, 1.3))


## Where brick `i` rests in the pile: three rings, five on top.
static func brick_place(i: int) -> Vector3:
	var ring := 0 if i < 17 else (1 if i < 30 else (2 if i < 37 else 3))
	var n: int = [17, 13, 7, 3][ring]
	var a: float = TAU * float(i - [0, 17, 30, 37][ring]) / n
	var far: float = [0.52, 0.38, 0.22, 0.09][ring]
	return Vector3(cos(a) * far, 0.1 * ring, sin(a) * far)


## A brick oven with a round mouth, 1.7 m wide, its back behind the player.
static func _oven(r: Node3D) -> void:
	var brick := _paint("B5503A")
	var mortar := _paint("6A3324")
	_part(r, ChampionModel.cyl(0.86, 0.92, 0.34, 20), mortar, Vector3(0, 0.17, -0.95))
	_part(r, ChampionModel.sphere(0.84, 22), brick, Vector3(0, 0.34, -0.95), Vector3.ZERO, Vector3(1, 1.12, 1))
	# The mouth: glowing coals behind an arch of bricks.
	_part(r, ChampionModel.cyl(0.44, 0.44, 0.34, 20), brick, Vector3(0, 0.66, -0.16), Vector3(90, 0, 0))
	_part(r, ChampionModel.cyl(0.36, 0.36, 0.02, 20), _glow("FF7A1E", 2.2), Vector3(0, 0.66, 0.012), Vector3(90, 0, 0))
	_part(r, ChampionModel.cyl(0.25, 0.25, 0.02, 20), _glow("FFD27A", 2.6), Vector3(0, 0.6, 0.02), Vector3(90, 0, 0))
	for i in 11:
		var a := PI * i / 10.0
		_part(r, ChampionModel.box(0.15, 0.13, 0.16), mortar if i % 2 else brick, Vector3(cos(a) * 0.45, 0.66 + sin(a) * 0.45, 0.02), Vector3(0, 0, rad_to_deg(a) + 90))
	_part(r, ChampionModel.box(1.1, 0.1, 0.34), _paint("8A867C"), Vector3(0, 0.24, 0.08))
	_part(r, ChampionModel.cyl(0.15, 0.18, 0.6, 10), brick, Vector3(0, 1.42, -1.15))
	_part(r, ChampionModel.cyl(0.21, 0.21, 0.09, 10), mortar, Vector3(0, 1.72, -1.15))
	var door := _pivot(r, "door", Vector3(-0.4, 0.66, 0.1))
	_part(door, ChampionModel.cyl(0.4, 0.4, 0.05, 20), _paint("2A2A30", true), Vector3(0.4, 0, 0), Vector3(90, 0, 0))
	_part(door, ChampionModel.box(0.06, 0.24, 0.06), _paint("D9AE74"), Vector3(0.66, 0, 0.06))
	_part(door, ChampionModel.box(0.5, 0.05, 0.03), _paint("4A4A52", true), Vector3(0.3, 0.14, 0.03))
	_part(door, ChampionModel.box(0.5, 0.05, 0.03), _paint("4A4A52", true), Vector3(0.3, -0.14, 0.03))


## A coffin standing on its foot, open to the front. The lid is hinged on its
## left side and closed at rotation 0.
static func _coffin(r: Node3D, m: ChampionModel) -> void:
	var outline := [[-0.3, 0.0], [0.3, 0.0], [0.56, 1.55], [0.32, 2.25], [-0.32, 2.25], [-0.56, 1.55]]
	var wood := _paint("2A1420")
	_part(r, _slab(outline, 1.0, 0.08), wood, Vector3(0, 0, -0.62))
	_part(r, _slab(outline, 0.9, 0.03), _paint("B01028"), Vector3(0, 0.1, -0.56))
	for i in outline.size():
		var a := Vector2(outline[i][0], outline[i][1])
		var b := Vector2(outline[(i + 1) % outline.size()][0], outline[(i + 1) % outline.size()][1])
		var mid := (a + b) * 0.5
		_part(r, ChampionModel.box(a.distance_to(b) + 0.04, 0.05, 0.66), wood, Vector3(mid.x, mid.y, -0.3), Vector3(0, 0, rad_to_deg((b - a).angle())))
	var lid := _pivot(r, "lid", Vector3(0.56, 0, 0.05))
	_part(lid, _slab(outline, 1.04, 0.07), wood, Vector3(-0.56, -0.02, 0))
	_part(lid, _slab(outline, 0.8, 0.03), _paint("4A1626"), Vector3(-0.56, 0.24, 0.045))
	_part(lid, ChampionModel.box(0.09, 0.95, 0.04), _paint("D3D8E4", true), Vector3(-0.56, 1.35, 0.07))
	_part(lid, ChampionModel.box(0.42, 0.09, 0.04), _paint("D3D8E4", true), Vector3(-0.56, 1.52, 0.07))
	_part(lid, _gem(0.09, 6), _glow("FF3048", 2.0), Vector3(-0.56, 1.52, 0.1))
	# The team light stays in sight when it has closed over him.
	_part(lid, ChampionModel.box(0.62, 0.035, 0.03), m.mat_team, Vector3(-0.56, 0.72, 0.07))


## A stag made of light, 1.3 m at the shoulder, big enough to ride.
static func _stag(r: Node3D) -> void:
	var light := _glow("DCE8FF", 1.1)
	var edge := _glow("9FC6FF", 1.8)
	_part(r, ChampionModel.sphere(0.27, 16), light, Vector3(0, 1.02, 0.28), Vector3.ZERO, Vector3(0.85, 1.05, 1.1))
	_part(r, ChampionModel.sphere(0.25, 16), light, Vector3(0, 1.02, -0.36), Vector3.ZERO, Vector3(0.88, 1.0, 1.1))
	_part(r, ChampionModel.cyl(0.21, 0.23, 0.7, 14), light, Vector3(0, 1.03, -0.04), Vector3(90, 0, 0))
	_part(r, _gem(0.09, 5), edge, Vector3(0, 1.17, -0.68), Vector3(-40, 0, 0))
	for s in [-1.0, 1.0]:
		for z in [0.34, -0.42]:
			var leg := _pivot(r, "leg_%s%s" % ["f" if z > 0.0 else "b", "l" if s > 0.0 else "r"], Vector3(0.13 * s, 0.94, z))
			_part(leg, ChampionModel.cyl(0.085, 0.045, 0.5, 8), light, Vector3(0, -0.24, 0))
			_part(leg, ChampionModel.cyl(0.042, 0.03, 0.44, 8), light, Vector3(0, -0.68, 0))
			_part(leg, ChampionModel.cyl(0.04, 0.055, 0.08, 8), edge, Vector3(0, -0.9, 0))
	var neck := _pivot(r, "neck", Vector3(0, 1.14, 0.42))
	_part(neck, ChampionModel.cyl(0.1, 0.17, 0.58, 10), light, Vector3(0, 0.24, 0.12), Vector3(28, 0, 0))
	_part(neck, ChampionModel.sphere(0.12, 12), light, Vector3(0, 0.54, 0.3), Vector3.ZERO, Vector3(0.85, 0.9, 1.15))
	_part(neck, ChampionModel.cyl(0.045, 0.085, 0.24, 10), light, Vector3(0, 0.5, 0.46), Vector3(100, 0, 0))
	for s in [-1.0, 1.0]:
		_part(neck, _gem(0.05, 5), light, Vector3(0.12 * s, 0.6, 0.22), Vector3(0, 0, -70 * s))
		_part(neck, ChampionModel.cyl(0.018, 0.03, 0.44, 7), edge, Vector3(0.14 * s, 0.82, 0.2), Vector3(-10, 0, -32 * s))
		_part(neck, ChampionModel.cyl(0.01, 0.02, 0.36, 7), edge, Vector3(0.27 * s, 1.14, 0.17), Vector3(0, 0, 8 * s))
		_part(neck, ChampionModel.cyl(0.008, 0.016, 0.26, 7), edge, Vector3(0.2 * s, 0.97, 0.32), Vector3(50, 0, -15 * s))
		_part(neck, ChampionModel.cyl(0.008, 0.016, 0.26, 7), edge, Vector3(0.35 * s, 1.02, 0.18), Vector3(0, 0, -60 * s))


## A stone doorway lying in the floor. Its leaves close it at rotation 0.
static func _doorway(r: Node3D) -> void:
	var stone := _paint("C9A66A")
	_part(r, ChampionModel.box(1.16, 0.012, 1.5), _paint("08080C"), Vector3(0, 0.008, 0))
	_part(r, ChampionModel.box(0.86, 0.01, 1.2), _glow("6FFFF0", 0.35), Vector3(0, 0.012, 0))
	for i in 4:  # the steps going down, seen from above
		_part(r, ChampionModel.box(1.04 - i * 0.05, 0.012, 0.2), _paint(["B8955C", "94764A", "6B5538", "443726"][i]), Vector3(0, 0.022 - i * 0.002, 0.58 - i * 0.24))
	for s in [-1.0, 1.0]:
		_part(r, ChampionModel.box(0.17, 0.12, 1.76), stone, Vector3(0.66 * s, 0.06, 0))
		_part(r, ChampionModel.box(1.5, 0.14, 0.18), stone, Vector3(0, 0.07, 0.82 * s))
		var leaf := _pivot(r, "leaf_l" if s > 0.0 else "leaf_r", Vector3(0.58 * s, 0.07, 0))
		_part(leaf, ChampionModel.box(0.57, 0.06, 1.46), _paint("A98A55"), Vector3(-0.29 * s, 0.03, 0))
		_part(leaf, ChampionModel.box(0.07, 0.03, 1.2), _paint("D8A63A", true), Vector3(-0.5 * s, 0.07, 0))
		_part(leaf, ChampionModel.box(0.3, 0.03, 0.07), _paint("1F9C98"), Vector3(-0.27 * s, 0.07, 0.35))
	_part(r, _gem(0.12, 6), _glow("6FFFF0", 1.6), Vector3(0, 0.2, 0.84))


## The ballerina's music box, open, with its lid up behind her (closed at
## rotation.x = PI / 2) and a crank on its side.
static func _music_box(r: Node3D) -> void:
	var wood := _paint("8A4A5E")
	var gold := _paint("E3B04B", true)
	_part(r, ChampionModel.cyl(0.82, 0.86, 0.14, 8), wood, Vector3(0, 0.07, 0))
	_part(r, ChampionModel.torus(0.74, 0.82, 32), gold, Vector3(0, 0.15, 0), Vector3.ZERO, Vector3(1, 0.5, 1))
	_part(r, ChampionModel.cyl(0.5, 0.5, 0.03, 28), _paint("FFE8EE"), Vector3(0, 0.15, 0))
	var lid := _pivot(r, "lid", Vector3(0, 0.16, -0.78))
	_part(lid, ChampionModel.cyl(0.8, 0.8, 0.08, 8), wood, Vector3(0, 0.8, 0), Vector3(90, 0, 0))
	_part(lid, ChampionModel.cyl(0.66, 0.66, 0.02, 28), _paint("F7C6D4"), Vector3(0, 0.8, 0.05), Vector3(90, 0, 0))
	_part(lid, ChampionModel.torus(0.44, 0.5, 28), gold, Vector3(0, 0.8, 0.06), Vector3(90, 0, 0), Vector3(1, 0.5, 1))
	var crank := _pivot(r, "crank", Vector3(0.84, 0.09, 0))
	_part(crank, ChampionModel.cyl(0.025, 0.025, 0.16, 8), gold, Vector3(0.08, 0, 0), Vector3(0, 0, 90))
	_part(crank, ChampionModel.box(0.03, 0.24, 0.04), gold, Vector3(0.15, 0.1, 0))
	_part(crank, ChampionModel.sphere(0.05, 10), _paint("FFF4F7"), Vector3(0.2, 0.21, 0))


## A wave standing behind her, its crest curling forward from "curl".
static func _wave(r: Node3D) -> void:
	var sea := _ghost("2FA7A0", 0.62)
	var foam := _paint("EFFFFB")
	for i in 7:
		var x := (i - 3) * 0.3
		var tall := 1.7 - absf(i - 3) * 0.24
		_part(r, ChampionModel.sphere(0.24, 12), sea, Vector3(x, tall * 0.5, -0.75 + absf(i - 3) * 0.07), Vector3(-10, 0, 0), Vector3(1.0, tall * 2.1, 0.95))
	var curl := _pivot(r, "curl", Vector3(0, 1.6, -0.7))
	for i in 7:
		var x := (i - 3) * 0.3
		var drop := absf(i - 3) * 0.22
		_part(curl, ChampionModel.sphere(0.24, 12), sea, Vector3(x, 0.05 - drop, 0.2), Vector3(70, 0, 0), Vector3(1.0, 1.5, 0.75))
		_part(curl, ChampionModel.sphere(0.1 + 0.03 * (i % 2), 9), foam, Vector3(x, -0.02 - drop, 0.52 + 0.04 * (i % 3)))


static func _heap(r: Node3D, mat: Material, wide: float, tall: float) -> void:
	_part(r, ChampionModel.sphere(1.0, 18), mat, Vector3(0, -tall * 0.1, 0), Vector3.ZERO, Vector3(wide, tall, wide * 0.86))


static func _part(at: Node3D, mesh: Mesh, mat: Material, pos := Vector3.ZERO, deg := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = deg
	mi.scale = scl
	at.add_child(mi)
	return mi


static func _pivot(at: Node3D, name: String, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = name
	n.position = pos
	at.add_child(n)
	return n


static func _paint(hex: String, metal := false) -> StandardMaterial3D:
	var m := ArtDirection.trim_mat(Color(hex))
	m.metallic = 0.6 if metal else 0.05
	m.roughness = 0.35 if metal else 0.6
	ArtDirection.add_ink(m, 0.012)
	return m


static func _glow(hex: String, energy: float) -> StandardMaterial3D:
	return DarkRelay.glow_mat(Color(hex), energy)


static func _ghost(hex: String, alpha: float) -> StandardMaterial3D:
	var m := DarkRelay.glow_mat(Color(Color(hex), alpha), 0.5)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## A cut stone: two cones base to base.
static func _gem(size: float, sides: int) -> Mesh:
	var s := SphereMesh.new()
	s.radius = size
	s.height = size * 2.0
	s.radial_segments = sides
	s.rings = 1
	return s


## An outline of [x, y] points (counterclockwise), grown by `k`, `deep` thick.
static func _slab(points: Array, k: float, deep: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := points.size()
	var ring := func(z: float) -> Array:
		return points.map(func(p: Array) -> Vector3: return Vector3(p[0] * k, p[1] * k, z))
	var f: Array = ring.call(deep * 0.5)
	var b: Array = ring.call(-deep * 0.5)
	for i in range(1, n - 1):
		for v in [f[0], f[i + 1], f[i], b[0], b[i], b[i + 1]]:
			st.add_vertex(v)
	for i in n:
		var j := (i + 1) % n
		for v in [f[i], f[j], b[i], f[j], b[j], b[i]]:
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()


## The same "random" 0 to 1 for the same `i`, so every player sees one pile.
static func _dice(i: int) -> float:
	return fposmod(sin(i * 12.9898) * 43758.5453, 1.0)
