extends FxKit
## Zerus's effects: violet dust that rolls and gathers, and the black glass it
## sets into. visuals/zerus_fx.gd times what follows a unit or a field.

## Halo, body and heart of the light in his dust.
const VIOLET := ["3A1270", "9A4DF0", "EEE0FF"]
const DUST := [Color("3A2058"), Color("B592E6")]
const GLASS := Color("140B20")
const EDGE := Color("A562FF")
## What the glass turns to at its tips and along its edges.
const SHEEN := Color("6231A8")


func _init() -> void:
	shader = preload("res://visuals/fx_kits/zerus.gdshader")
	grounds = ["shroud_mote", "dust_bank", "veil_ring", "inversion", "wick", "seep", "black_glass", "phase"]


## Black glass with violet light along its edges.
func glass(root: Node3D, pieces: Array, life: float) -> RiseFx.Pieces:
	return RiseFx.up(root, RiseFx.crystal(), GLASS, SHEEN, pieces, life, 1.3)


func splinters(root: Node3D, count: int, at: Vector3, size: float, out: float, up: float, opts := {}) -> void:
	var o := {"size": size, "out": out, "up": up, "life": 0.9, "heat": 0.45, "rough": 0.12, "metal": 0.4}
	o.merge(opts, true)
	TossFx.fling(root, TossFx.shard(), Color("241634"), EDGE, count, at, o)


## Rolling dust: `puffs` from PuffFx.ring() or PuffFx.disc().
func dust(root: Node3D, puffs: Array, life: float, thick := 0.5, look := {}) -> void:
	PuffFx.burst(root, DUST[0], DUST[1], puffs, life, thick, look)


## Rings of wind with dust in them, `r` wide at each height in `at`.
func wind(root: Node3D, r: float, at: Array, life: float, look := {}, width := 0.3, wait := 0.0) -> void:
	var rings := []
	for i in at.size():
		rings.append([Transform3D(Basis(Vector3.UP, 2.1 * i) * Basis.from_scale(Vector3(r, 1, r)), Vector3(0, at[i], 0)), wait * i, width])
	var o := {"spin": 2.5, "wisp": 1.0, "taper": 0.0}
	o.merge(look, true)
	StrandFx.up(root, StrandFx.hoop(), VIOLET, rings, life, o)


## Adds to Inversion collapsing a field `r` wide, and to his change of form
## (`into` is "condensed" or "shroud"; `root` stays where it happened).
func drained(_root: Node3D, _r: float) -> void:
	pass


func changed(_u, _root: Node3D, _sc: float, _into: String) -> void:
	pass


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"dust_bank":
			dust(root, PuffFx.ring(8, 0.4 * sc, 0.9 * sc, 2.2, 0.8), 0.8)
			glass(root, RiseFx.ring(4, 0.6 * sc, Vector3(0.24, 0.6, 0.24) * sc, 0.5), 0.5)
		"veil_ring":
			wind(root, 0.95 * sc, [0.3, 0.8, 1.3], 0.6, {"swell": Vector2(0.3, 1.3)}, 0.34 * sc, 0.05)
			glass(root, RiseFx.ring(6, 0.8 * sc, Vector3(0.22, 0.75, 0.22) * sc, 0.25), 0.55)
		"inversion":
			wind(root, 1.4 * sc, [0.3, 0.8, 1.3], 0.5, {"swell": Vector2(1.1, 0.15), "spin": -7.0}, 0.34 * sc, 0.05)
			glass(root, RiseFx.ring(7, 0.95 * sc, Vector3(0.28, 1.1, 0.28) * sc, -0.5), 0.6)
		"wick":
			FlameFx.light(root, VIOLET, FlameFx.ring(4, 0.45 * sc, 0.55, 1.2 * sc), 0.5)
		"seep":
			dust(root, PuffFx.ring(9, 0.3 * sc, 0.95 * sc, 1.6, 1.0), 0.8, 0.6)
			glass(root, RiseFx.ring(5, 0.55 * sc, Vector3(0.2, 0.5, 0.2) * sc, 0.6), 0.4)
		"black_glass":
			glass(root, RiseFx.ring(8, 0.85 * sc, Vector3(0.32, 1.0, 0.32) * sc, 0.45), 0.65)
			splinters(root, 6, Vector3(0, 0.8, -0.3) * sc, 0.26, 2.4, 3.4)
		"phase":
			glass(root, RiseFx.ring(9, 1.1 * sc, Vector3(0.36, 1.4, 0.36) * sc, -0.2), 0.7)
			dust(root, PuffFx.ring(9, 0.9 * sc, 1.0 * sc, -1.6, 0.8), 0.8)
		_:
			glass(root, RiseFx.ring(4, 0.6 * sc, Vector3(0.2, 0.55, 0.2) * sc, 0.4), 0.5)
			dust(root, PuffFx.ring(5, 0.4 * sc, 0.7 * sc, 1.2, 0.5), 0.7)


## Dust Bank gathers over its spot through the wind-up.
func acted(ev: Dictionary, u, _root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "dust_bank":
		return
	var from := Vector3(u.global_position.x, 0, u.global_position.z)
	var to := Vector3(ev.get("px", from.x), 0, ev.get("pz", from.z)) - from
	var spot := from + to.limit_length(float(ev.get("rng", 8.0)))
	if not Game.viewer_sees_landing(u.team, spot):
		return
	var root := AbilityFx.spawn_root(spot, 1.2)
	if root != null:
		dust(root, PuffFx.ring(9, 1.9, 0.9, -3.4, 0.3), 0.55, 0.45)
		wind(root, 1.9, [0.2, 0.6], 0.5, {"swell": Vector2(1.0, 0.25), "spin": -5.0}, 0.3, 0.08)


## What a field stands up over its floor for `life` seconds: Dust Bank's low
## cloud, or Veil Ring's curtain on the band that hits. `fresh` throws the
## first dust out from the middle.
func field(root: Node3D, a: AbilityData, life: float, fresh: bool) -> void:
	var r: float = a.radius
	if a.kind == "veil_ring":
		var curtain := []
		for i in 40:
			var ang := i * 2.39996
			var way := Vector3(cos(ang), 0, sin(ang))
			var near := maxf(way.z, 0.0)
			curtain.append([way * r + Vector3(0, 0.25 + 0.55 * RiseFx.odd(i) * (1.0 - near), 0), way.cross(Vector3.UP) * 0.7 + Vector3(0, 0.25, 0),
				1.15 - 0.45 * near, maxf(life - 1.3, 0.0) * maxf(i - 20, 0.0) / 20.0])
		dust(root, curtain, 1.5, 0.7, {"drag": 0.8, "grow": 1.3, "glow": 0.25})
		wind(root, r, [0.12, 0.5, 0.9, 1.25], life, {"spin": 1.5, "swell": Vector2(0.9 if fresh else 1.0, 1.0)}, 0.4)
		glass(root, RiseFx.ring(16, r, Vector3(0.26, 0.85, 0.26), 0.0, 0.0, 0.5), life)
		return
	var puffs := PuffFx.ring(9, r * 0.2, r * 0.5, 1.5, 0.2) if fresh else []
	for i in 34:
		var ang := i * 2.39996
		var way := Vector3(cos(ang), 0, sin(ang))
		puffs.append([way * r * 0.72 * sqrt((i % 15 + 0.5) / 15.0) + Vector3(0, 0.3, 0), way.cross(Vector3.UP) * 0.45 + Vector3(0, 0.08, 0),
			r * (0.5 - 0.14 * maxf(way.z, 0.0)), maxf(life - 1.7, 0.0) * maxf(i - 14, 0.0) / 20.0])
	dust(root, puffs, 1.9, 0.8, {"drag": 1.1, "grow": 1.4, "rise": 0.05, "glow": 0.2})
	wind(root, r * 0.7, [0.1, 0.35], life, {"spin": 1.3}, 0.32)
	wind(root, r * 0.42, [0.2, 0.55], life, {"spin": 2.2}, 0.26)
	glass(root, RiseFx.ring(9, r * 0.8, Vector3(0.2, 0.42, 0.2), 0.4, 0.0, 0.9), life)


## Basic attack in Shroud Form: a rag of violet dust with glass in it.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.flame(node, VIOLET, [[Vector3(0, 0, 0.14), 0.62, 1.25, Vector3.FORWARD], [Vector3(0.09, 0.02, 0.05), 0.4, 0.95, Vector3(0.16, 0.06, -1)], [Vector3(-0.09, 0.02, 0.05), 0.4, 1.05, Vector3(-0.16, 0.02, -1)]], HandShots.FLIGHT)
	HandShots.streak(node, VIOLET, 1.0, 0.42, Vector3(0, 0, 0.1))
	AbilityFx.particles(node, {"tex": "smoke", "col": Color(DUST[0], 0.75), "sphere": 0.12, "amount": 16, "life": 0.5, "speed": 0.4, "spread": 180.0, "size": 0.3, "grow": 1.7, "add": false, "world": true})
	RiseFx.up(HandShots.spinner(node, 11.0), RiseFx.crystal(), GLASS, EDGE, [[Transform3D(HandShots.FORE * Basis.from_scale(Vector3(0.13, 0.4, 0.13)), Vector3(0, 0, 0.0)), 0.0],
		[Transform3D(HandShots.BACK * Basis.from_scale(Vector3(0.12, 0.22, 0.12)), Vector3(0, 0, 0.03)), 0.0]], HandShots.FLIGHT, 0.7)


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	PuffFx.burst(f, DUST[0], DUST[1], HandShots.puffs(7, 0.3, 1.0, 1.7), 0.4, 0.6)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	PuffFx.burst(root, DUST[0], DUST[1], HandShots.puffs(8, 0.4, 1.7, 0.7), 0.5, 0.65)
	TossFx.fling(root, TossFx.shard(), GLASS, EDGE, 6, Vector3.ZERO, {"size": 0.17, "out": 2.4, "up": 2.4, "life": 0.5, "heat": 0.8})
	HandShots.burst(root, VIOLET, 5, 0.45, 0.13, 0.26, -0.6)
