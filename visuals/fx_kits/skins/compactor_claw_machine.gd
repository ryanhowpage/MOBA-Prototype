extends "res://visuals/fx_kits/compactor.gd"
## Claw Machine: prize balls, strings of tickets and round bulbs. Full Load is
## a claw of light that comes down over whoever it is after.

const Presses := preload("res://visuals/fx_kits/skins/presses.gd")
const Works := preload("res://visuals/fx_kits/skins/clockwork.gd")
const PINK := ["B03A7A", "F584BC", "FFF2F9"]
const BULB := ["C98A1C", "FFD65A", "FFFBE0"]


func model(thing: String, team_col: Color, rec: Dictionary) -> Node3D:
	return Presses.solid(Presses.ball(0), Presses.SHINE, 0.66) if thing == "cube" else super(thing, team_col, rec)


func _bit(i: int, _rec: Dictionary) -> Node3D:
	return Presses.solid(Presses.ball(i), Presses.SHINE, 0.7)


## Prizes and tickets fly, not nuts and splinters.
func _scrap(root: Node3D, at: Vector3, n: int, out := 3.0, up := 3.2, aim := Vector3.ZERO) -> void:
	for k in 3:
		Presses.toss(root, Presses.ball(k + (1 if n > 8 else 0)), ceili(n / 5.0), at, out * 0.7, up + 0.8, 0.26, 0.85, 0.0, Presses.SHINE, aim * out * 0.8)
	for k in 2:
		Presses.toss(root, Presses.ticket(k), ceili(n * 0.35), at, out * 0.6, up + 1.4, 0.34, 0.95, 0.0, Presses.PLAIN, aim * out * 0.5)


## Round bulbs in a ring `r` wide that run round like a sign's.
static func _bulbs(root: Node3D, count: int, r: float, y: float, life: float, size := 0.13) -> void:
	for part in 2:
		var spots := []
		for i in count:
			if i % 2 == part:
				var a := TAU * i / count
				spots.append([Vector3(sin(a) * r, y, cos(a) * r), size, 0.03 * i])
		OrbFx.hang(root, OrbFx.SUN, BULB if part == 0 else PINK, spots, life - 0.03 * count, {"reach": 1.7, "power": 0.8, "boil": 0.0})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	super(root, rec, sc)
	match rec.ground:
		"open_hatch":
			_bulbs(root, 10, 1.35 * sc, 0.25, 0.9)
		"press_zone":
			_bulbs(root, 12, 1.5 * sc, 0.25, 1.0, 0.15)
			_scrap(root, Vector3(0, 1.6 * sc, 0), 6, 2.4, 3.0)


func cone(at_cone, root: Node3D, _rec: Dictionary) -> bool:
	Presses.snap(root, at_cone, Presses.jaw("claw", "D9488F", "FFF4DE", "FFD23F", 0.15))
	var far: float = at_cone.length
	StrandFx.up(root, StrandFx.line(), BULB, [[Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(1, far * 0.95, 1)), Vector3(0, 0.65, 0.2)), 0.13, 0.34]], 0.3, {"beads": 6.0})
	for i in 3:
		Presses.toss(root, Presses.ball(i), 2, Vector3(0, 0.6, far * (0.35 + 0.22 * i)), 1.6, 3.6, 0.24, 0.7, 0.13, Presses.SHINE)
		Presses.toss(root, Presses.ticket(i), 3, Vector3(0, 0.6, far * (0.3 + 0.25 * i)), 1.8, 4.0, 0.32, 0.8, 0.13)
	_steam(root, [[Vector3(0, 0.3, far * 0.7), Vector3(0, 0.3, -2.0), 0.9, 0.05], [Vector3(0.4, 0.3, far * 0.45), Vector3(0, 0.3, -1.6), 0.8, 0.07]], 0.5, 0.3)
	return true


## A win: bulbs light up round whoever it shields.
func help(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> bool:
	if rec.get("cue", "") != "shielded":
		return false
	_bulbs(root, 10, 0.95 * sc, 0.9 * sc, 0.75)
	Presses.toss(root, Presses.ticket(0), 5, Vector3(0, 1.2 * sc, 0), 1.2, 3.0, 0.32, 0.8)
	return true


func aura(root: Node3D, _rec: Dictionary, life: float, sc: float) -> void:
	for k in 2:
		Works.orbit(root, Presses.ball(k * 2), 3, 1.0 * sc, 0.75 * sc, 0.26 * sc, 0.35, life, 0.0, 0.08 * k)


## The bill for being caught: a claw over their head.
func _closing(t, life: float) -> void:
	var on := AbilityFx.attach_root(t, life + 0.25)
	if on == null:
		return
	GearFx.tie(on)
	Presses.grab(on, life, clampf(AbilityFx._scale(t), 0.8, 1.3), PINK)
	StrandFx.up(on, StrandFx.hoop(), PINK, [[Transform3D(Basis.from_scale(Vector3(1.7, 1, 1.7)), Vector3(0, 0.1, 0)), 0.0, 0.24]], life, {"swell": Vector2(1.1, 0.4), "taper": 0.0, "beads": 10.0})


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	super(what, ev, u, target, root, rec)
	var sc: float = AbilityFx._scale(u) if AbilityFx._ok(u) else 1.0
	match what:
		"w_out":
			_bulbs(root, 8, 1.0 * sc, 0.3, 0.7)
		"r_press", "r_rescue":
			_bulbs(root, 12, 1.5 * sc, 0.6, 0.9, 0.15)
