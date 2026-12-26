extends "res://visuals/fx_kits/cadence.gd"
## Last Aria: her signal is written down. Sheet music curls round whoever she
## sings to, and the stage lights follow it. The opening night has one ribbon
## and a spotlight, the black swan throws roses at it, and for the last aria
## the organ joins in. Presentation only.

const Loud := preload("res://visuals/fx_kits/skins/loud.gd")
## Her light, by form: [outer glow, body, heart].
const STAGE := [["B9791C", "FFD27A", "FFF8E6"], ["6B45C8", "C7B2FF", "F8F4FF"], ["C8902A", "FFE6A2", "FFFFFF"]]
## The paper, its ink and its gilded edge, by form.
const PAPER := [["FFF4DC", "3A2418", "E8B048"], ["221C30", "E8E4F6", "B49CFF"], ["FFFBEE", "B07A1E", "FFD873"]]
const NOTE := ["FFC94F", "D8CCFF", "FFF2C4"]
## Deep rose, well clear of the red team's red.
const ROSE := ["B31458", "6E0C3C"]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/cadence_last_aria.gdshader")
	motes = false


## Ribbons of music that wind up a body, one more with each form.
func _music(root: Node3D, f: int, r: float, tall: float, life: float, count: int, turns := 1.5, wait := 0.0) -> void:
	for i in count:
		var place := Transform3D(Basis(Vector3.UP, TAU * i / count) * Basis.from_scale(Vector3(r, tall, r)), Vector3(0, 0.06, 0))
		Loud.ribbon(root, Loud.coil(turns, 0.21, 0.75), Loud.MUSIC, PAPER[f], place, life, {"draw": life * 0.45, "leave": life * 0.4, "turn": 1.6, "flow": 0.5}, wait + 0.05 * i)


func _notes(root: Node3D, f: int, count: int, r: float, high: float, size: float, life: float) -> void:
	Loud.stand(root, Loud.note(NOTE[f], 0.55, f > 0), Loud.around(count, r, high * 0.35, high, size), life, {"climb": high * 0.35 / life, "sway": 0.18})


func _roses(root: Node3D, f: int, count: int, at: Vector3, out: float, up: float, size := 0.24) -> void:
	if f == 1:
		Loud.throw(root, Loud.rose(ROSE[0], ROSE[1]), count, at, out, up, size, 1.1)
	else:
		Loud.throw(root, Loud.rose("FFF0CC", "FFD27A") if f == 2 else Loud.paper("FFF1D2"), count, at, out, up, size * (1.0 if f == 2 else 0.7), 1.1)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := Loud.form(rec)
	match rec.ground:
		"carrier_wave":
			_music(root, f, 0.78 * sc, 1.7 * sc, 0.65, 1 + mini(f, 1))
			_notes(root, f, 2 + f, 0.9 * sc, 1.7 * sc, 0.34 * sc, 0.65)
		"level_bars":
			Loud.floor_at(root, Loud.STAVE, 1.25 * sc, 0.75, {"main": NOTE[f], "second": STAGE[f][1], "turn": 1.6})
			_music(root, f, 0.7 * sc, 1.9 * sc, 0.75, 1 + mini(f, 1), 1.2)
		"torn_rows":
			_strings(root, Color(STAGE[f][1]), 0.7 * sc, 1.0 * sc, 0.4)
			Loud.throw(root, Loud.paper(PAPER[f][0]), 6 + 3 * f, Vector3(0, 1.1, 0), 1.4, 2.6, 0.2 * sc, 0.7)
		"mast_arcs":
			_aria(root, f, sc)
		_:
			_notes(root, f, 2, 0.6 * sc, 1.3 * sc, 0.3 * sc, 0.55)


## Open Channel: every lamp in the house finds her.
func _aria(root: Node3D, f: int, sc: float) -> void:
	Loud.spotlight(root, STAGE[f], 1.15 * sc, 1.25, 5.0 * sc, Vector3.ZERO, 0.6 - 0.12 * f)
	Loud.floor_at(root, Loud.STAVE, 2.3 * sc, 1.2, {"main": NOTE[f], "second": STAGE[f][1], "turn": -0.9})
	_music(root, f, 1.25 * sc, 2.5 * sc, 1.2, 2, 1.2)
	_notes(root, f, 5 + f, 1.55 * sc, 2.4 * sc, 0.42 * sc, 1.1)
	if f > 0:
		_roses(root, f, 9 + 3 * f, Vector3(0, 2.2 * sc, 0), 2.6, 3.0)
	if f == 2:
		Loud.organ(root, Loud.pipe("FFE7A8", "8A6420", 0.35), 11, 1.7 * sc, 3.0 * sc, 1.2)
		StrandFx.up(root, StrandFx.hoop(), STAGE[f], [[Transform3D(Basis.from_scale(Vector3.ONE * 2.6 * sc), Vector3(0, 0.3, 0)), 0.1, 0.3], [Transform3D(Basis.from_scale(Vector3.ONE * 2.0 * sc), Vector3(0, 1.4, 0)), 0.2, 0.22]],
				0.9, {"swell": Vector2(0.2, 1.0), "taper": 0.0})


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	if not rec.ground in ["carrier_wave", "torn_rows"]:
		return
	var f := Loud.form(rec)
	var d := AbilityFx.aim_dir(ev, u)
	var out := Node3D.new()
	root.add_child(out)
	out.rotation.y = atan2(d.x, d.z)
	_waves(out, Color(STAGE[f][1]), Vector3(0, 1.0, 0.25), 1.5, 0.45, 2 + f)


## Uptempo: a stave runs round the circle and its notes jump on the beat.
func land(area, root: Node3D, rec: Dictionary, mat: ShaderMaterial) -> void:
	var f := Loud.form(rec)
	var r: float = area.radius
	mat.set_shader_parameter("edge_color", rec.accent)
	Loud.ribbon(root, Loud.hoop(0.16), Loud.MUSIC, PAPER[f], Transform3D(Basis.from_scale(Vector3(r * 0.84, 2.6, r * 0.84)), Vector3(0, 0.35, 0)), 0.95,
			{"draw": 0.3, "leave": 0.35, "turn": 0.7, "flow": 1.0, "flutter": 0.02})
	Loud.stand(root, Loud.note(NOTE[f], 0.55, f > 0), Loud.around(6 + 2 * f, r * 0.66, 0.6, 1.2, 0.46, 0.05), 0.75, {"climb": 0.7, "circle": 0.6, "sway": 0.2})
	StrandFx.up(root, StrandFx.hoop(), STAGE[f], [[Transform3D(Basis.from_scale(Vector3.ONE * r * 0.84), Vector3(0, 0.12, 0)), 0.0, 0.28]], 0.7, {"swell": Vector2(0.3, 1.0), "taper": 0.0})
	if f > 0:
		for i in 2 + f:
			var a := TAU * i / (2 + f) + 0.5
			Loud.spotlight(root, STAGE[f], 0.55, 0.8, 4.4, Vector3(cos(a), 0, sin(a)) * r * 0.55, 0.4, 0.05 * i)
	if f == 2:
		Loud.organ(root, Loud.pipe("FFE7A8", "8A6420", 0.35), 9, r * 0.8, 1.7, 0.85, 0.05, PI * 0.9)


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	var f := Loud.form(rec)
	match rec.ground:
		"carrier_wave":
			_music(root, f, 0.85 * sc, 1.6 * sc, 0.85, 1, 1.3)
			_notes(root, f, 2 + f, 0.8 * sc, 1.7 * sc, 0.32 * sc, 0.75)
		"level_bars":
			_music(root, f, 0.8 * sc, 1.5 * sc, 0.85, 1 + mini(f, 1), 1.8)
		"mast_arcs":
			Loud.spotlight(root, STAGE[f], 0.85 * sc, 1.0, 4.6 * sc, Vector3.ZERO, 0.55)
			_music(root, f, 0.85 * sc, 1.8 * sc, 0.95, 1 + mini(f, 1))
			if AbilityFx._ok(src) and src != u:
				StrandFx.cord(src, u, 0.8, STAGE[f], [], 0.3)
	return true


## Harmony: two voices on one stave, and the note they close on.
func struck(_ev: Dictionary, _u, target, root: Node3D, rec: Dictionary) -> bool:
	var f := Loud.form(rec)
	var sc := AbilityFx._scale(target)
	_music(root, f, 0.85 * sc, 1.9 * sc, 1.0, 2, 1.25)
	Loud.stand(root, Loud.note(NOTE[f], 0.7, true), [[Transform3D(Basis(Vector3.RIGHT, -0.5) * Basis.from_scale(Vector3.ONE * 0.62 * sc), Vector3(0, 2.35 * sc, 0)), 0.3]], 0.65, {"climb": 0.4})
	StrandFx.up(root, StrandFx.hoop(), STAGE[f], [[Transform3D(Basis.from_scale(Vector3.ONE * 0.8 * sc), Vector3(0, 1.95 * sc, 0)), 0.32, 0.24]], 0.55, {"swell": Vector2(0.4, 1.0), "taper": 0.0})
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	var f := Loud.form(rec)
	if rec.ground == "torn_rows":
		# The page is torn across.
		Loud.throw(root, Loud.paper(PAPER[f][0]), 10 + 4 * f, Vector3(0, 0.2, 0), 2.6, 2.6, 0.26 * sc, 0.8)
		var arcs := []
		for i in 4 + f:
			arcs.append([Transform3D(Basis(Vector3.UP, TAU * i / 3.0 + 0.5 * RiseFx.odd(i)) * Basis.from_scale(Vector3.ONE * 0.75 * sc), Vector3(0, (0.7 - 0.35 * (i / 2)) * sc, 0)), 0.05 * i, 0.2])
		StrandFx.up(root, StrandFx.arc(1.3), STAGE[f], arcs, 0.55, {"wriggle": 0.22, "wriggle_size": 6.0, "spin": 3.0})
		return
	StrandFx.up(root, StrandFx.hoop(), STAGE[f], [[Transform3D(Basis(Vector3.RIGHT, 0.9) * Basis.from_scale(Vector3.ONE * 0.9 * sc), Vector3.ZERO), 0.0, 0.22]], 0.45, {"swell": Vector2(0.3, 1.1), "taper": 0.0})
	Loud.throw(root, Loud.note(NOTE[f], 0.55, f > 0), 4 + f, Vector3.ZERO, 2.0, 2.4, 0.32 * sc, 0.65)


func head(node: Node3D, rec: Dictionary, w: float) -> void:
	var f := Loud.form(rec)
	if rec.shape == "static_wall":
		_page(node, f, w)
		return
	var turn := HandShots.spinner(node, 3.0)
	Loud.stand(turn, Loud.note(NOTE[f], 0.7, true), [[Transform3D(Basis.from_scale(Vector3.ONE * w * 1.5), Vector3.ZERO), 0.0]], Loud.HELD)
	node.add_child(AbilityFx.sprite(Color(STAGE[f][1]), w * 1.7, "dot", Vector3.ZERO))
	StrandFx.up(node, StrandFx.hoop(), STAGE[f], [[Transform3D(Basis(Vector3.RIGHT, 1.05) * Basis.from_scale(Vector3.ONE * w * 0.75), Vector3.ZERO), 0.0, 0.11]], Loud.HELD, {"taper": 0.0})
	# The stave it is written on streams out behind, one more each act.
	for i in 1 + f:
		var place := Transform3D(Basis(Vector3.BACK, TAU * i / (1 + f)) * Basis(Vector3.UP, PI) * Basis.from_scale(Vector3.ONE * 1.7), Vector3(0, 0, -0.15))
		Loud.ribbon(node, Loud.tail(0.17, 0.1), Loud.MUSIC, PAPER[f], place, Loud.HELD, {"draw": 0.3, "flow": -2.0, "flutter": 0.05})


## Static: a page of the score as wide as what it hits, bowed forward.
func _page(node: Node3D, f: int, w: float) -> void:
	for i in 2 + f:
		var k := 1.0 - 0.12 * i
		var place := Transform3D(Basis.from_scale(Vector3(w * k, [1.7, 1.3, 1.0, 0.8][i], w * 0.5)), Vector3(0, -0.85, -0.3 * i))
		Loud.ribbon(node, Loud.wall(), Loud.MUSIC, PAPER[f], place, Loud.HELD, {"draw": 0.12, "flow": 1.6, "flutter": 0.10, "long": w * 0.9, "cover": 0.94 if i == 0 else 0.7})
	var tails := []
	for i in 5 + 2 * f:
		var at := Vector3((i / (4.0 + 2 * f) - 0.5) * w * 0.9, -0.5 + 0.9 * RiseFx.odd(i * 3), 0.0)
		tails.append([Transform3D(Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3(1, 1.4 + 0.8 * RiseFx.odd(i), 1)), at), 0.0, 0.15])
	StrandFx.up(node, StrandFx.line(), STAGE[f], tails, Loud.HELD, {"wriggle": 0.14, "wriggle_size": 5.0, "wisp": 0.5})
	StrandFx.up(node, StrandFx.arc(1.4), STAGE[f], [[Transform3D(Basis.from_scale(Vector3(w * 0.78, 1, w * 0.78)), Vector3(0, -0.85, -w * 0.62)), 0.0, 0.2]], Loud.HELD, {})


## Basic attack: one note, with the ribbon it came off.
func bolt(node: Node3D, rec: Dictionary, _u) -> void:
	var f := Loud.form(rec)
	Loud.stand(node, Loud.note(NOTE[f], 0.8, f == 2), [[Transform3D(Basis(Vector3.RIGHT, -0.7) * Basis.from_scale(Vector3.ONE * 0.42), Vector3.ZERO), 0.0]], HandShots.FLIGHT)
	Loud.ribbon(node, Loud.tail(0.15, 0.1), Loud.MUSIC, PAPER[f], Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3.ONE * 1.05), Vector3(0, 0, 0.05)), HandShots.FLIGHT, {"draw": 0.15, "flow": -2.0})
	HandShots.streak(node, STAGE[f], 0.8 + 0.2 * f, 0.2, Vector3(0, 0, 0.1))


func loose(at: Node3D, rec: Dictionary, _u) -> void:
	HandShots.hoop(at, STAGE[Loud.form(rec)], 0.32, 0.26)


func landed(root: Node3D, rec: Dictionary, _u) -> void:
	var f := Loud.form(rec)
	_waves(root, Color(STAGE[f][1]), Vector3.ZERO, 0.5, 0.35, 2 + mini(f, 1), 1.6)
	Loud.throw(root, Loud.note(NOTE[f], 0.55), 2 + f, Vector3.ZERO, 1.3, 1.8, 0.24, 0.5)


## The curtain has gone up again and nobody is there: the last lamp closes on
## the empty boards, and the flowers land in it.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := Loud.form(rec)
	Loud.spotlight(root, STAGE[f], 0.95 * sc, 1.25, 4.8 * sc, Vector3.ZERO, 0.6)
	_roses(root, 1 if f == 0 else f, 9, Vector3(0, 2.6 * sc, 0), 1.0, 0.6, 0.26 * sc)
	Loud.ribbon(root, Loud.coil(1.4, 0.21, 0.5), Loud.MUSIC, PAPER[f], Transform3D(Basis.from_scale(Vector3(0.6, 1.6, 0.6) * sc), Vector3(0, 0.1, 0)), 1.1, {"draw": 0.2, "leave": 0.6, "turn": 2.0, "climb": 0.5})
	return true


## She is down. The last note stays up without her a while: one ring, held,
## and then it sinks.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := Loud.form(rec)
	var gone: float = VoyagerMoments.BODY_GONE
	StrandFx.up(root, StrandFx.hoop(), STAGE[f], [[Transform3D(Basis.from_scale(Vector3.ONE * 0.55 * sc), Vector3(0, 1.75 * sc, 0)), 0.1, 0.14]], gone + 0.8, {"taper": 0.0, "wriggle": 0.05, "wriggle_size": 4.0, "swell": Vector2(0.9, 1.0)})
	MomentKit.later(root, gone, func() -> void:
		Loud.spotlight(root, STAGE[f], 0.8 * sc, 1.0, 4.6 * sc, Vector3.ZERO, 0.5)
		_music(root, f, 0.7 * sc, 1.7 * sc, 0.95, 1 + mini(f, 1), 1.4)
		_roses(root, 1 if f == 0 else f, 8, Vector3(0, 1.9 * sc, 0), 1.2, 1.0, 0.25 * sc))
	return true
