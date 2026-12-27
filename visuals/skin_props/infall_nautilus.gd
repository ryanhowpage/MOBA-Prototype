extends RefCounted
## What Nautilus brings out (SkinProps): the mouth of a giant shell she winds
## into backward, with a round hatch and a lamp far inside.

const Wild := preload("res://visuals/wild_shapes.gd")
## shell: stands on the floor, its mouth to +Z, 1.6 m high, the coil behind and
## above it. shell/hatch: closed at rest, hinged on the mouth's left side (+X);
## turn y toward +2.0 to swing it open to the front.
const PARTS := {"shell": ["hatch"]}
const MID := Vector3(0, 1.58, -NECK)
const MOUTH := Vector3(0, 0.82, 0)
const R := 0.76
## How far the mouth reaches out in front of the coil.
const NECK := 0.36


## The middle of the tube `t` radians in from the mouth, and its half width.
static func _way(t: float) -> Array:
	if t < 0.0:
		return [MID + Vector3(0, -0.76, -t * 0.76), R]
	var k := exp(-0.30 * t)
	return [MID + Vector3(0, -cos(t), -sin(t)) * 0.76 * k, R * k]


static func _tube(u: float, v: float, inset := 0.0) -> Vector3:
	var t := u * 7.6 - NECK / 0.76
	var w: Array = _way(t)
	var a := v * TAU
	var out := Vector3(0, -cos(maxf(t, 0.0)), -sin(maxf(t, 0.0)))
	var r: float = w[1] - inset
	var flare := 0.05 * exp(-(t + NECK / 0.76) * 9.0)
	# A soft fold at every growth line.
	r *= 1.0 + 0.018 * sin(t * 26.0) + flare
	return w[0] + (Vector3.RIGHT * cos(a) * 0.94 + out * sin(a)) * r


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	SkinProps._part(r, PropFx.made("nautilus_house", _house), Wild.paint(0.42))
	SkinProps._part(r, ChampionModel.torus(R - 0.045, R + 0.055, 44), SkinProps._paint("C08A3C", true), MOUTH, Vector3(90, 0, 0), Vector3(0.94, 0.75, 1))
	# The team's light runs round the lip.
	SkinProps._part(r, ChampionModel.torus(R + 0.02, R + 0.075, 44), m.mat_team, MOUTH + Vector3(0, 0, 0.05), Vector3(90, 0, 0), Vector3(0.94, 0.55, 1))
	# The lamp, a little way in.
	var lamp: Array = _way(0.3)
	SkinProps._part(r, ChampionModel.cyl(0.05, 0.075, 0.07, 14), SkinProps._paint("C08A3C", true), lamp[0] + Vector3(0, 0.40, 0))
	SkinProps._part(r, ChampionModel.sphere(0.085, 14), SkinProps._glow("FFE2A6", 2.2), lamp[0] + Vector3(0, 0.31, 0))
	var hatch := SkinProps._pivot(r, "hatch", MOUTH + Vector3(R * 0.90, 0, 0.03))
	var at := Vector3(-R * 0.90, 0, 0)
	SkinProps._part(hatch, ChampionModel.cyl(R - 0.06, R - 0.06, 0.05, 40), SkinProps._paint("8E3E22"), at, Vector3(90, 0, 0), Vector3(0.94, 1, 1))
	for ring: Array in [[0.60, "E9D9BC"], [0.38, "C9683A"]]:
		SkinProps._part(hatch, ChampionModel.torus(ring[0] - 0.035, ring[0] + 0.035, 36), SkinProps._paint(ring[1]), at + Vector3(0, 0, 0.03), Vector3(90, 0, 0), Vector3(0.94, 0.5, 1))
	SkinProps._part(hatch, ChampionModel.torus(0.13, 0.19, 24), SkinProps._paint("C08A3C", true), at + Vector3(0, 0, 0.05), Vector3(90, 0, 0))
	SkinProps._part(hatch, ChampionModel.sphere(0.13, 16), SkinProps._glow("FFE2A6", 1.3), at + Vector3(0, 0, 0.03), Vector3.ZERO, Vector3(1, 1, 0.35))
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		SkinProps._part(hatch, ChampionModel.sphere(0.03, 8), SkinProps._paint("C08A3C", true), at + Vector3(cos(a) * 0.49 * 0.94, sin(a) * 0.49, 0.035))


static func _house(st: SurfaceTool) -> void:
	var cream := Color("F4E6CC")
	var rust := Color("B2431F")
	var paint := func(u: float, v: float) -> Color:
		var t := u * 7.6
		var a := v * TAU
		# Flames of rust that run down from the back of each turn.
		var down := 0.5 - 0.5 * sin(a)
		var wave := sin(t * 6.2 + sin(a * 3.0 + t) * 0.7)
		var on := smoothstep(0.10, 0.34, wave - (down - 0.55) * 1.5) * smoothstep(0.10, 0.45, t + 0.3)
		var c := cream.lerp(rust, on).darkened(0.10 * maxf(0.0, -sin(t * 26.0)))
		return Color(c, 0.0)
	Wild.grid(st, func(u: float, v: float) -> Vector3: return _tube(u, v), 96, 28, paint)
	# Inside: pearl at the lip, deep and warm further in.
	var pearl := func(u: float, _v: float) -> Color:
		var c := Color("FFE9D2").lerp(Color("7A3B2A"), smoothstep(0.0, 0.12, u)).lerp(Color("1E1014"), smoothstep(0.12, 0.30, u))
		return Color(c, 0.35 * (1.0 - smoothstep(0.02, 0.24, u)))
	Wild.grid(st, func(u: float, v: float) -> Vector3: return _tube(u * 0.32, 1.0 - v, 0.05), 24, 28, pearl)
