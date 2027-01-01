extends "res://visuals/fx_kits/wiretap.gd"
## Ghost In The Wires (Wiretap): the dead line talks. Dots and dashes along
## single wires in its first form, plugs and cords that connect whatever it
## touches in the second, whole webs of lit lines in the third. Presentation
## only.

const Radio := preload("res://visuals/fx_kits/skins/radio.gd")
const Sig := preload("res://visuals/fx_kits/skins/signals.gd")
const AFTER := 1.55
## Where the phone of its recall stands (HOOK in its model).
const PHONE := Vector3(-0.38, 0.9, 0.46)
const AMBER := ["8A5A14", "FFD27A", "FFF8E4"]
const DIM := ["5A3C1C", "D8A868", "FFF0D4"]
const PLUM := ["5A2A8A", "C89AF0", "FFF4FF"]
const CLOTH := ["7A4A1C", "E8A858", "FFF0D0"]
## Its noise, by form: paper, brass, violet light.
const NOISE_INK := [["5A3E1C", "F0C070", "FFF6E0"], ["6A3E18", "FFC05A", "FFF6E0"], ["44246A", "C08CF0", "FFF0C8"]]


## Whose hand line `i` is in: the living line, or in the last form the old one.
static func _line(i: int, f: int) -> Array:
	return PLUM if f == 2 and i % 2 == 1 else AMBER


func _begin(rec: Dictionary) -> int:
	SkinKit.painting = null
	var f := Sig.form(rec)
	ink = NOISE_INK[f]
	return f


## Back to the skin's tones, for what the base kit draws.
static func _own(rec: Dictionary) -> void:
	SkinKit.painting = SkinKit.of(rec.get("skin", ""))


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := _begin(rec)
	match rec.ground:
		"call_back":
			Radio.marks(root, AMBER, Radio.code_ring(0.95 * sc, 1.15 * sc, 0.11 * sc, 0.0, 0.16), 0.42, {"swell": Vector2(0.4, 1.0)})
			if f > 0:
				Radio.marks(root, _line(1, f), Radio.code_ring(1.25 * sc, 0.75 * sc, 0.10 * sc, 0.05, 0.16, 0.18, 3), 0.42, {"swell": Vector2(0.4, 1.0)})
		"busy_cells":
			for i in 1 + f:
				Radio.marks(root, _line(i, f), Radio.code_ring((0.95 + 0.35 * i) * sc, 0.1, 0.12 * sc, 0.05 * i, 0.2, 0.2, i * 2), 0.55)
			_own(rec)
			super(root, rec, sc)
			SkinKit.painting = null
		"fast_forward":
			for i in 1 + f:
				StrandFx.up(root, StrandFx.helix(1.5, 0.75), _line(i, f), [[Transform3D(Basis(Vector3.UP, TAU * i / (1 + f)) * Basis.from_scale(Vector3(0.8, 1.8, 0.8) * sc), Vector3(0, 0.15, 0)), 0.03 * i, 0.15]], 0.5, {"spin": 9.0, "taper": 0.4, "beads": 7.0, "bead_speed": 3.0, "bead_power": 1.2})
		"reel_plan":
			_dial_up(root, Vector3(0, 1.45, 0) * sc, (0.85 + 0.12 * f) * sc, f, 0.75)


## An old dial, facing the camera: a ring with ten lights that runs back.
func _dial_up(root: Node3D, at: Vector3, r: float, f: int, life: float) -> void:
	var spin := AbilityFx.Spin.new()
	spin.axis = Vector3.BACK
	spin.rate = -5.0
	var face := Node3D.new()
	face.transform = Transform3D(StrandFx.facing(Vector3.ZERO, 1.0).basis, at)
	root.add_child(face)
	face.add_child(spin)
	var across := Basis(Vector3.RIGHT, PI / 2.0)
	Sig.hoops(face, AMBER, [[Transform3D(across * Basis.from_scale(Vector3.ONE * r), Vector3.ZERO), 0.0, 0.13], [Transform3D(across * Basis.from_scale(Vector3.ONE * r * 0.36), Vector3.ZERO), 0.05, 0.10]], life, {"swell": Vector2(0.4, 1.0)})
	var dots := []
	for i in 10:
		var a := TAU * i / 12.0
		dots.append([Transform3D(across * Basis.from_scale(Vector3.ONE * r * 0.11), Vector3(sin(a), cos(a), 0) * r * 0.70), 0.02 * i, 0.07])
	Sig.hoops(spin, _line(1, f), dots, life - 0.1)
	if f == 2:
		var upright := Transform3D(across, Vector3(0, 0, -0.1))
		var rows := Radio.web(r * 1.75, 10, [0.72, 1.0], 0.0, 0.09, 0.05, 0.2)
		for row: Array in rows:
			row[0] = upright * row[0]
		Radio.marks(face, PLUM, rows, life - 0.05)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	var f := _begin(rec)
	match rec.ground:
		"call_back":
			_send(root, AbilityFx.aim_dir(ev, u), f, 1.0)
		"fast_forward":
			_own(rec)
			super(ev, u, root, rec)


## The line it is about to send down, laid along `aim`.
func _send(root: Node3D, aim: Vector3, f: int, power: float) -> void:
	if aim.length() < 0.05:
		return
	var side := aim.cross(Vector3.UP)
	for i in 1 + f:
		var off := side * (0.0 if f == 0 else (i - f * 0.5) * 0.34) + Vector3(0, 1.1 + (0.18 if i == 1 else 0.0), 0)
		Radio.marks(root, _line(i, f), Radio.code(off + aim * 0.5, off + aim * 2.7, 0.12 * power, 0.02 * i, 0.12, 0.16, i * 3), 0.34)


## Lines lie down over the whole patch, then the three tones run along them.
func land(area, root: Node3D, rec: Dictionary, mat: ShaderMaterial) -> void:
	var f := _begin(rec)
	_own(rec)
	super(area, root, rec, mat)
	SkinKit.painting = null
	var r: float = area.radius * 0.96
	var spokes := 6 + 2 * f
	for tone in int(TONES):
		var rows := []
		for i in spokes:
			var a := TAU * (i + 0.5 * (tone % 2)) / spokes
			var way := Vector3(sin(a), 0, cos(a))
			rows.append_array(Radio.code(way * 0.35 + Vector3(0, 0.16, 0), way * r + Vector3(0, 0.16, 0), 0.12, 0.26 * tone, 0.12, 0.2, i + tone))
		Radio.marks(root, _line(tone, f), rows, 0.26)
	if f == 1:
		# Cords from the rim to the board in the middle, a plug on each.
		var cords := []
		var tips := []
		for i in 6:
			var a := TAU * i / 6.0 + 0.3
			var rim := Vector3(sin(a), 0, cos(a)) * r * 0.86 + Vector3(0, 0.12, 0)
			var to := Vector3(sin(a), 0, cos(a)) * r * 0.30 + Vector3(0, 0.30, 0)
			cords.append([Sig.span(rim, to), 0.03 * i, 0.12])
			tips.append(Transform3D(Basis.looking_at((rim - to).normalized() + Vector3(0, 0.55, 0), Vector3.UP) * Basis.from_scale(Vector3.ONE * 0.62), to + (rim - to).normalized() * 0.1))
		StrandFx.up(root, StrandFx.line(), CLOTH, cords, 0.9, {"braid": 16.0, "taper": 0.0, "sag": -0.55, "draw_time": 0.12})
		_plugs(root, tips, 0.95, 0.1)
	elif f == 2:
		Radio.marks(root, PLUM, Radio.web(r, 12, [0.36, 0.68, 1.0], 0.12, 0.10, 0.0, 0.22), 0.95)
		var ends := []
		for i in 12:
			ends.append(Vector3(sin(TAU * i / 12.0), 0, cos(TAU * i / 12.0)) * r + Vector3(0, 0.2, 0))
		Radio.knobs(root, ends, 0.42, Color("FFD27A"), 0.95)


## Plugs pushed home at `places`, one after the other.
static func _plugs(root: Node3D, places: Array, life: float, delay := 0.0) -> void:
	var reach := 1.0
	for p: Transform3D in places:
		reach = maxf(reach, p.origin.length() + 1.0)
	PropFx.play(root, Radio.plug(), places.size(), life + delay, reach, func(i: int, t: float) -> Transform3D:
		var go := t - delay - 0.03 * i
		var s := PropFx.pop(go, life - 0.03 * i, 0.08, 0.15)
		if s <= 0.0:
			return PropFx.GONE
		var p: Transform3D = places[i]
		var back := -p.basis.z * 0.9 * exp(-14.0 * go)
		return Transform3D(p.basis * Basis.from_scale(Vector3.ONE * s), p.origin + back), {"metal": 0.4, "rough": 0.35})


func head(node: Node3D, rec: Dictionary, w: float) -> void:
	var f := _begin(rec)
	if rec.shape == "noise_wall":
		_own(rec)
		super(node, rec, w)
		SkinKit.painting = null
		for i in 1 + f:
			Radio.marks(node, _line(i, f), Radio.code(Vector3(-w * 0.5, 0.35 + 0.3 * i, 0.3), Vector3(w * 0.5, 0.35 + 0.3 * i, 0.3), 0.13, 0.0, 0.1, 0.18, i * 2), 60.0)
		return
	# What was said last is still on the wire behind it.
	var rows := []
	var count := [2, 2, 3][f] as int
	for i in count:
		var a := TAU * i / count + (0.0 if f < 2 else 0.5)
		var off: Vector3 = Vector3(cos(a), sin(a), 0) * w * [0.0, 0.38, 0.46][f]
		if f == 0:
			off = Vector3(0, 0.12 * (1 - 2 * i), 0)
		rows.append(Radio.code(off + Vector3(0, 0, w * 0.6), off + Vector3(0, 0, -1.7), w * 0.24, 0.0, 0.0, 0.17, i * 4))
	var spin := HandShots.spinner(node, 3.5 if f > 0 else 0.0)
	for i in rows.size():
		Radio.marks(spin, _line(i, f), rows[i], 60.0, {"strength": 1.25})
	var across := Basis(Vector3.RIGHT, PI / 2.0)
	Sig.hoops(node, AMBER, [[Transform3D(across * Basis.from_scale(Vector3.ONE * w * 0.62), Vector3(0, 0, w * 0.55)), 0.0, w * 0.22]], 60.0, {"strength": 1.2})
	if f == 1:
		_plugs(node, [Transform3D(Basis.from_scale(Vector3.ONE * w * 1.7), Vector3(0, 0, w * 0.5))], 60.0)
	else:
		node.add_child(AbilityFx.sprite(Color(1.5, 1.25, 0.85), w * 0.9, "dot", Vector3(0, 0, w * 0.55)))
	if f == 2:
		var net := Radio.web(w * 1.05, 8, [0.62, 1.0], 0.0, 0.08, 0.0, 0.0)
		for row: Array in net:
			row[0] = Transform3D(across, Vector3(0, 0, w * 0.35)) * row[0]
		Radio.marks(spin, PLUM, net, 60.0)
	TrackFx.shot(node, 1.15, func(root: Node3D, way: Vector3, n: int) -> void:
		SkinKit.painting = null
		Radio.marks(root, _line(n, f), Radio.code(Vector3(0, 1.0, 0) - way * 0.5, Vector3(0, 1.0, 0) + way * 0.45, 0.10, 0.0, 0.0, 0.14, n * 2), 0.5), 0.6)


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	var f := _begin(rec)
	_own(rec)
	super(root, rec, sc, u, src)
	SkinKit.painting = null
	var rows := []
	for i in 3 + f:
		var a := PI * i / (3 + f) + 0.25
		var way := StrandFx.facing(Vector3.ZERO, 1.0).basis * Vector3(cos(a), sin(a), 0) * 1.15 * sc
		rows.append_array(Radio.code(-way, way, 0.13 * sc, 0.0, 0.10, 0.17 * sc, i * 2))
	Radio.marks(root, AMBER, rows, 0.38)
	if f == 2:
		Radio.marks(root, PLUM, Radio.web(1.3 * sc, 9, [0.55, 1.0], -0.85, 0.09 * sc, 0.0, 0.12), 0.6)
	if f > 0 and AbilityFx._ok(src) and src != u and AbilityFx.viewer_sees(src):
		_connect(src, u, f, 0.7)


## A line from one unit to another: a cloth cord, or in the last form light.
static func _connect(from, to, f: int, life: float) -> void:
	var c := StrandFx.cord(from, to, life, [] if f == 1 else PLUM, CLOTH if f == 1 else [], 0.2 if f == 1 else 0.26)
	if c == null:
		return
	c.pay_out = 0.10
	c.from_up = 1.1
	c.to_up = 1.1
	c.sag = 0.25 if f == 1 else 0.0


# ---------------------------------------------------------------- basic attack

## A dot and a dash.
func bolt(node: Node3D, rec: Dictionary, _u) -> void:
	var f := _begin(rec)
	Radio.marks(node, AMBER, [[Sig.span(Vector3(0, 0, 0.30), Vector3(0, 0, 0.16)), 0.0, 0.20], [Sig.span(Vector3(0, 0, 0.02), Vector3(0, 0, -0.46)), 0.0, 0.16]], HandShots.FLIGHT, {"strength": 1.3})
	if f > 0:
		var spin := HandShots.spinner(node, 6.0)
		var rows := []
		for i in 1 + f:
			var off := Vector3(cos(TAU * i / (1 + f)), sin(TAU * i / (1 + f)), 0) * 0.17
			rows.append([Sig.span(off + Vector3(0, 0, 0.1), off + Vector3(0, 0, -0.34)), 0.0, 0.09])
		Radio.marks(spin, CLOTH if f == 1 else PLUM, rows, HandShots.FLIGHT)
	HandShots.streak(node, AMBER, 0.75, 0.11, Vector3(0, 0, -0.2), 9.0)


func loose(at: Node3D, rec: Dictionary, _u) -> void:
	var f := _begin(rec)
	HandShots.hoop(at, AMBER, 0.28, 0.22)
	if f == 2:
		HandShots.hoop(at, PLUM, 0.40, 0.26, 0.2, 0.09, 0.04)


func landed(root: Node3D, rec: Dictionary, _u) -> void:
	var f := _begin(rec)
	var rows := []
	for i in 2 + f:
		var a := PI * i / (2 + f) + 0.6
		var way := StrandFx.facing(Vector3.ZERO, 1.0).basis * Vector3(cos(a), sin(a), 0) * 0.55
		rows.append_array(Radio.code(-way, way, 0.10, 0.0, 0.05, 0.12, i))
	Radio.marks(root, _line(f / 2, f), rows, 0.28)


# ------------------------------------------------------------------- the tapes

func _dye(t: Tape) -> void:
	# Paper tape, then cloth cord, then two streams of light.
	var f := SkinKit.form_shown("wiretap", t.who)
	t.edge = Color("C89AF0") if f == 3 else Color("FFD27A")
	t.dark = Color(["B89468", "8A5428", "8A5AC0"][f - 1])
	t.light = Color(["F4E6C8", "D89A58", "FFD27A"][f - 1])


func noise(zone: KitZone) -> Node3D:
	_begin(FxCatalog.recipe("wiretap:W", "", zone))
	return super(zone)


## A pole stands where the pulse left. Its lamp hops until it is sent again.
func echo_mark(zone: KitZone) -> Node3D:
	SkinKit.painting = null
	var f := SkinKit.form_shown("wiretap", zone.caster) - 1
	var root := Node3D.new()
	zone.add_child(root)
	var way: Vector3 = zone.dir if zone.dir.length() > 0.1 else Vector3.BACK
	var side := way.cross(Vector3.UP)
	PropFx.play(root, Radio.pole(), 1, zone.left, 2.0, func(_i: int, t: float) -> Transform3D:
		var s := PropFx.pop(t, zone.left if is_instance_valid(zone) else 0.0, 0.16, 0.0)
		return Transform3D(Basis.looking_at(way, Vector3.UP) * Basis.from_scale(Vector3(1.5, 1.5 * maxf(s, 0.01), 1.5)), Vector3.ZERO))
	# The wire it will go down, slack, with the message already on it.
	for i in 1 + mini(f, 1):
		var off := side * 0.36 * (1 - 2 * i) + Vector3(0, 1.45, 0)
		StrandFx.up(root, StrandFx.line(), _line(i, f), [[Sig.span(off, off + way * 1.9 - Vector3(0, 0.55, 0)), 0.0, 0.09]], zone.left, {"beads": 4.0, "bead_speed": 2.4, "bead_power": 1.3, "taper": 0.4, "sag": 0.18})
	Radio.marks(root, DIM, Radio.code(Vector3(0, 0.06, 0) + way * 0.3, Vector3(0, 0.06, 0) + way * 2.7, 0.11, 0.0, 0.3, 0.17), zone.left)
	Sig.hoops(root, DIM, [[Sig.flat(0.6, 0.05), 0.0, 0.09]], zone.left)
	if f == 2:
		Radio.marks(root, PLUM, Radio.web(0.95, 8, [0.62, 1.0], 0.05, 0.07), zone.left)
	return root


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	var f := _begin(rec)
	if what == "q_repeat":
		_send(root, Vector3(float(ev.get("px", 0.0)), 0, float(ev.get("pz", 1.0))).normalized(), f, 0.9)
		return
	_own(rec)
	super(what, ev, u, target, root, rec)
	SkinKit.painting = null
	match what:
		"passive", "bite":
			# It listens in: a line opens to whoever is talking.
			if target != null and u != null and is_instance_valid(u) and AbilityFx.viewer_sees(u):
				if f == 0:
					var c := StrandFx.cord(target, u, 0.55, AMBER, [], 0.16)
					if c != null:
						c.from_up = 1.2
						c.to_up = 1.4
						c.pay_out = 0.12
				else:
					_connect(target, u, f, 0.75)
		"bite_hit":
			Radio.marks(root, AMBER, Radio.code_ring(0.9, 1.0, 0.11, 0.0, 0.12), 0.4, {"swell": Vector2(0.4, 1.2)})
		"played":
			# The lines run over whatever it plays back.
			for i in 2 + f:
				Radio.marks(root, _line(i, f), Radio.code_ring(1.15 + 0.12 * (i % 2), 0.25 + 0.55 * i, 0.12, 0.06 * i, 0.22, 0.18, i * 3), 0.85, {"spin": 1.6 * (1 - 2 * (i % 2)), "climb": 0.25})
			if f == 1:
				var tips := []
				for i in 5:
					var a := TAU * i / 5.0
					var way := Vector3(sin(a), 0, cos(a))
					tips.append(Transform3D(Basis.looking_at(way + Vector3(0, 0.3, 0), Vector3.UP) * Basis.from_scale(Vector3.ONE * 0.6), way * 1.15 + Vector3(0, 1.0, 0)))
				_plugs(root, tips, 0.8, 0.05)
			elif f == 2:
				Radio.marks(root, PLUM, Radio.web(2.1, 12, [0.4, 0.7, 1.0], 0.1, 0.10, 0.0, 0.25), 1.0)


# --------------------------------------------------------- recall and death

## It has already gone into the handset (the model's _recall_pose), which has
## just dropped back on its hook: one last ring from the phone, and nothing else.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := _begin(rec)
	var phone := Node3D.new()
	phone.position = PHONE * sc
	root.add_child(phone)
	for i in 1 + f:
		Radio.marks(phone, _line(i, f), Radio.code_ring((0.45 + 0.28 * i) * sc, 0.0, 0.09 * sc, 0.06 * i, 0.05, 0.14, i * 2), 0.4, {"swell": Vector2(0.5, 1.35)})
	return true


## A ring of code for each of its lights, going out from the top with them (0.10,
## 0.26 and 0.43 s). The last cord comes out at 0.59 s, and the empty coat lies
## flat at 1.42 s.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := _begin(rec)
	var count := 3 + f
	for i in count:
		var share := float(i) / (count - 1)
		var y := lerpf(1.9, 0.2, share) * sc
		Radio.marks(root, _line(i, f), Radio.code_ring((0.8 + 0.06 * (i % 2)) * sc, y, 0.10 * sc, 0.0, 0.05, 0.16, i * 3), lerpf(0.18, 0.51, share), {"strength": 0.9})
	MomentKit.later(root, 0.59, func() -> void:
		Radio.marks(root, AMBER, Radio.code_ring(0.3 * sc, 0.95 * sc, 0.09 * sc, 0.0, 0.04, 0.12), 0.3, {"swell": Vector2(0.4, 1.5)}))
	Sig.hoops(root, AMBER, [[Sig.flat(0.9 * sc, 0.06), 1.4, 0.12]], 0.4, {"swell": Vector2(0.2, 1.1)})
	MomentKit.later(root, AFTER, func() -> void:
		# What is left of the message, once more, very faint.
		var side := Vector3(1, 0, 0) * 0.8 * sc
		Radio.marks(root, DIM, Radio.code(Vector3(0, 0.08, 0) - side, Vector3(0, 0.08, 0) + side, 0.09, 0.0, 0.4, 0.13), 0.6))
	return true
