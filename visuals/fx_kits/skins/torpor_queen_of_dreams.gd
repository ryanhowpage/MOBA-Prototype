extends "res://visuals/fx_kits/torpor.gd"
## Queen Of Dreams: what falls out of a night's sleep. Feathers and pillow down
## at first, then paper moons and stars on strings, then small round dreams that
## float up and burst. Every width, range and time is Torpor's own.

const Midnight := preload("res://visuals/fx_kits/skins/midnight.gd")
const Night := preload("res://visuals/fx_kits/skins/night.gd")
## Glow, body and heart of a thread of dream light.
const DREAM := ["7E58C4", "DAC6FF", "FFF8EC"]
const SILVERY := ["8C86A8", "E8E6F4", "FFFFFF"]
const FINE := "FFE9B8"
const LILAC := "D9C4FF"
const TUFT := [Color("C4AEE0"), Color("FFF6EA")]
const QUILT := Color("6E4CB0")
const QUILT_TIP := Color("E6D8FA")
const HEART := Color("FFE6B0")


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/torpor_queen_of_dreams.gdshader")


static func _form(rec: Dictionary) -> int:
	return rec.get("skin_form", 1)


# ------------------------------------------------------------ paper pieces

static func _plume() -> ArrayMesh:
	return Night.feather("D8C6F0", "FFF9F0", "", 0.8)


static func _star_line(r: float, at := Vector2.ZERO, turn := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 10:
		out.append(at + Vector2.from_angle(PI * 0.5 + turn + TAU * i / 10.0) * r * (1.0 if i % 2 == 0 else 0.46))
	return out


static func _crescent_line(r: float, at := Vector2.ZERO) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 15:
		out.append(at + Vector2.from_angle(lerpf(0.9, TAU - 0.9, i / 14.0)) * r)
	for i in range(1, 12):
		var a := lerpf(TAU - 1.38, 1.38, i / 12.0)
		out.append(at + Vector2(0.415, 0) * r + Vector2.from_angle(a) * r * 0.80)
	return out


## A star or a crescent cut out of paper, 1 m across. On a string when `strung`.
static func paper(moon: bool, strung := false) -> ArrayMesh:
	return PropFx.made("queen_paper_%s_%s" % [moon, strung], func(st: SurfaceTool) -> void:
		var col := PropFx.paint("FFE3A4" if moon else "FBF4FF", 0.62)
		var rim := PropFx.paint("D9A95C" if moon else "A98BD8", 0.4)
		PropFx.sheet(st, _crescent_line(0.5) if moon else _star_line(0.52), 0.07, col, Vector3.ZERO, rim)
		if strung:
			PropFx.box(st, Vector3(0.0, 2.05, 0.0), Vector3(0.05, 3.2, 0.05), PropFx.paint("E9DEFF", 1.0), 0.2))


## A dream, 1 m across: a round picture of the night with something in it.
## 0 stairs up to the moon, 1 a whale among stars, 2 a night train, 3 a lit door.
static func picture(kind: int) -> ArrayMesh:
	return PropFx.made("queen_dream_%d" % kind, func(st: SurfaceTool) -> void:
		PropFx.sheet(st, PropFx.round_(0.5, 26), 0.03, PropFx.paint("F6EAFF", 0.9), Vector3(0, 0, -0.03))
		PropFx.sheet(st, PropFx.round_(0.455, 26), 0.03, PropFx.paint(["4E3590", "57409C", "5A3A8C", "47307E"][kind], 0.35))
		var cream := PropFx.paint("FFF4DC", 0.9)
		var gold := PropFx.paint("FFD98C", 0.95)
		var lilac := PropFx.paint("B99BEA", 0.55)
		var on := Vector3(0, 0, 0.03)
		var put := func(line: PackedVector2Array, c: Color, z := 0.0) -> void: PropFx.sheet(st, line, 0.03, c, on + Vector3(0, 0, z))
		var bar := func(x: float, y: float, w: float, h: float, c: Color, z := 0.0) -> void:
			put.call(PackedVector2Array([Vector2(x - w, y - h) , Vector2(x + w, y - h), Vector2(x + w, y + h), Vector2(x - w, y + h)]), c, z)
		match kind:
			0:
				for i in 5:
					bar.call(-0.27 + 0.105 * i, -0.24 + 0.095 * i, 0.055, 0.05, cream if i % 2 == 0 else lilac)
				put.call(_crescent_line(0.15, Vector2(0.20, 0.26)), gold)
			1:
				var body := PackedVector2Array()
				for i in 14:
					var a := PI * i / 13.0
					body.append(Vector2(0.02 + 0.27 * cos(a), -0.05 + 0.19 * sin(a)))
				body.append(Vector2(-0.16, -0.12))
				body.append(Vector2(0.10, -0.15))
				put.call(body, cream)
				put.call(PackedVector2Array([Vector2(-0.22, -0.03), Vector2(-0.36, 0.15), Vector2(-0.26, 0.10), Vector2(-0.20, 0.19), Vector2(-0.18, 0.02)]), cream)
				put.call(PropFx.round_(0.025, 8, Vector2(0.17, -0.02)), PropFx.paint("3A2468", 0.0), 0.02)
				put.call(_star_line(0.07, Vector2(0.12, 0.29)), gold)
				put.call(_star_line(0.05, Vector2(-0.08, 0.27), 0.4), gold)
			2:
				for i in 3:
					bar.call(-0.24 + 0.22 * i, -0.08, 0.095, 0.075, cream if i < 2 else lilac)
					bar.call(-0.24 + 0.22 * i, -0.06, 0.05, 0.03, gold, 0.02)
				bar.call(0.27, 0.02, 0.03, 0.06, lilac)
				bar.call(0.0, -0.20, 0.40, 0.016, cream)
				put.call(_crescent_line(0.11, Vector2(-0.14, 0.22)), gold)
			3:
				bar.call(0.0, -0.05, 0.17, 0.26, lilac)
				bar.call(0.0, -0.06, 0.125, 0.225, gold, 0.02)
				bar.call(0.0, -0.33, 0.22, 0.02, cream, 0.02)
				put.call(_star_line(0.055, Vector2(-0.28, 0.18)), cream)
				put.call(_star_line(0.045, Vector2(0.29, 0.10), 0.3), cream)
		# One small star in every dream.
		put.call(_star_line(0.035, Vector2(0.33, -0.17), 0.5), lilac))


# ---------------------------------------------------------------- throws

## Pillow down: soft tufts, no haze.
func _tufts(root: Node3D, puffs: Array, life: float, thick := 0.42, look := {}) -> void:
	PuffFx.burst(root, TUFT[0], TUFT[1], puffs, life, thick, {"glow": 0.42}.merged(look, true))


func _plumes(root: Node3D, count: int, at: Vector3, out: float, up: float, size: float, life: float, delay := 0.0) -> void:
	Night.drift(root, _plume(), count, at, out, up, size, life, delay)


func _specks(root: Node3D, count: int, at: Vector3, r: float, up: float, life := 1.2, delay := 0.0) -> void:
	Night.motes(root, FINE, count, at, r, up, 0.10, life, delay)


## Turns a flat piece under `root` to the player, whichever way `root` faces.
static func _front(root: Node3D) -> Basis:
	return root.global_basis.orthonormalized().inverse() if root.is_inside_tree() else Basis()


## Paper moons and stars let down on strings: `spots` are where each one hangs.
## They bob on their way in and are drawn up again at the end.
func _strung(root: Node3D, spots: Array, size: float, life: float, delay := 0.0) -> void:
	var front := _front(root)
	for moon in 2:
		var own := []
		for i in spots.size():
			if (i % 3 == 0) == (moon == 0):
				own.append([spots[i], i])
		if own.is_empty():
			continue
		PropFx.play(root, paper(moon == 0, true), own.size(), life + delay, 9.0, func(k: int, t: float) -> Transform3D:
			t -= delay + 0.045 * own[k][1]
			if t <= 0.0:
				return PropFx.GONE
			var n: int = own[k][1]
			var last := life - 0.045 * n
			var drop := 3.2 * exp(-7.0 * t) * cos(7.0 * t) + 4.0 * pow(clampf((t - last + 0.3) / 0.3, 0.0, 1.0), 2.0) if t > last - 0.3 else 3.2 * exp(-7.0 * t) * cos(7.0 * t)
			var turn := Basis(Vector3.BACK, 0.10 * sin(t * 2.1 + n * 1.7)) * Basis(Vector3.UP, 0.4 * sin(t * 1.3 + n * 2.3))
			var big: float = size * (0.8 + 0.45 * RiseFx.odd(n * 5)) * clampf((last - t) / 0.12, 0.001, 1.0)
			return Transform3D(front * turn * Basis.from_scale(Vector3.ONE * big), own[k][0] + Vector3(0, maxf(drop, -0.4), 0)), {"glow": 1.3}).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Dreams that swell out of nothing, float up `rise` meters and burst softly.
## `spots` of [where, how wide, delay, which picture].
func _dreams(root: Node3D, spots: Array, rise: float, life: float) -> void:
	var front := _front(root) * Midnight.UP
	for s: Array in spots:
		var at: Vector3 = s[0]
		var wait: float = s[2]
		PropFx.play(root, picture(int(s[3]) % 4), 1, life + wait, at.length() + rise + float(s[1]), func(_i: int, t: float) -> Transform3D:
			t -= wait
			if t <= 0.0:
				return PropFx.GONE
			var k := t / life
			var big: float = float(s[1]) * PropFx.pop(t, life + 1.0, 0.28, 0.1) * (1.0 + 0.25 * smoothstep(0.86, 1.0, k))
			var p := at + Vector3(0.12 * sin(t * 2.4 + float(s[3])), rise * (k * (2.0 - k)), 0)
			return Transform3D(front * Basis(Vector3.BACK, 0.10 * sin(t * 2.0 + float(s[3]) * 2.0)) * Basis.from_scale(Vector3.ONE * maxf(big, 0.001)), p), {"glow": 1.0}).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var top := at + Vector3(0, rise, 0)
		Night.motes(root, FINE, 7, top, float(s[1]) * 1.0, 0.2, 0.09, 0.6, wait + life - 0.04)
		Night.motes(root, LILAC, 7, top, float(s[1]) * 1.2, 0.1, 0.09, 0.6, wait + life - 0.04)
		StrandFx.up(root, StrandFx.hoop(), DREAM, [[Transform3D(front * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3.ONE * float(s[1]) * 0.75), top), wait + life - 0.05, 0.08]], wait + life + 0.3, {"taper": 0.0, "swell": Vector2(0.6, 1.0), "draw_time": 0.05, "strength": 0.7})


# ------------------------------------------------------------------ casts

func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := _form(rec)
	match rec.ground:
		"wingbeat":
			_tufts(root, PuffFx.ring(7, 0.5 * sc, 0.4 * sc, 1.6, 0.8), 0.55)
			_plumes(root, 4 + f, Vector3(0, 1.2, 0) * sc, 1.2, 0.5, 0.42 * sc, 0.9)
		"cocoon":
			_tufts(root, PuffFx.ring(7, 0.6 * sc, 0.45 * sc, 1.0, 0.5), 0.6)
			_plumes(root, 5, Vector3(0, 1.4, 0) * sc, 0.9, 0.5, 0.4 * sc, 1.0)
		"drift":
			# The pillow bursts under her as she leaves the ground.
			_tufts(root, PuffFx.ring(9, 0.4 * sc, 0.5 * sc, 1.7, 0.9), 0.7)
			_plumes(root, 8 + 2 * f, Vector3(0, 0.6, 0) * sc, 1.5, 1.0, 0.46 * sc, 1.15)
		"long_winter":
			_tufts(root, PuffFx.ring(10, 0.5 * sc, 0.55 * sc, 1.7, 0.7), 0.8)
			_plumes(root, 12, Vector3(0, 1.6, 0) * sc, 1.7, 1.4, 0.5 * sc, 1.4)
			_specks(root, 20, Vector3(0, 1.4, 0) * sc, 1.2 * sc, 1.2, 1.4)
			StrandFx.up(root, StrandFx.helix(1.5, 0.5), DREAM, [[Transform3D(Basis.from_scale(Vector3(0.95, 2.9, 0.95) * sc), Vector3.ZERO), 0.0, 0.13], [Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(0.95, 2.9, 0.95) * sc), Vector3.ZERO), 0.05, 0.10]], 1.0, {"spin": 2.0, "draw_time": 0.4, "wisp": 0.4})
		_:
			_tufts(root, PuffFx.ring(5, 0.4 * sc, 0.32 * sc, 1.0, 0.8), 0.5)
			_plumes(root, 3, Vector3(0, 1.2, 0) * sc, 0.7, 0.3, 0.34 * sc, 0.8)
	if f >= 2:
		var big: bool = rec.ground == "long_winter"
		var spots := []
		for i in (6 if big else 3):
			var a := TAU * i / (6.0 if big else 3.0) + 0.5
			spots.append(Vector3(sin(a) * (1.3 if big else 1.0), 2.1 + 0.5 * RiseFx.odd(i * 3), cos(a) * (1.1 if big else 0.8)) * sc)
		_strung(root, spots, 0.34 * sc, 1.2 if big else 0.8)
	if f >= 3 and rec.ground != "wingbeat":
		_dreams(root, [[Vector3(0, 2.6, -0.4) * sc, (1.25 if rec.ground == "long_winter" else 0.75) * sc, 0.05, {"cocoon": 3, "drift": 2, "long_winter": 0}.get(rec.ground, 1)]], 0.6, 0.85)


## Wingbeat: her wings clap and the whole pillow goes down the cone, with paper
## stars tumbling in it later on, and small dreams riding on top at the last.
func cone(cone_, root: Node3D, rec: Dictionary) -> bool:
	var f := _form(rec)
	var far: float = cone_.length
	var half := deg_to_rad(float(cone_.angle) * 0.5)
	var pieces := []
	for s in [-1.0, 1.0]:
		for i in 2:
			var lean := Basis(Vector3.BACK, -s * (0.62 + 0.72 * i))
			pieces.append([Transform3D(lean * Basis.from_scale(Vector3(1.15, 1.0 - 0.24 * i, 1.0) * 1.85), Vector3(s * 0.12, 0.75, -0.1)), 0.02 * i, 1.05])
	GrowFx.up(root, GrowFx.petal(), QUILT, QUILT_TIP, pieces, 0.55, {"soft": true, "glow": 0.5, "veins": 0.9, "shut": -0.95, "open_at": 0.02, "open_time": 0.16, "sprout": 0.08, "heart": Color(HEART, 0.8), "sway": 0.0, "solid": 0.7})
	var puffs := []
	for i in 24:
		var odd := RiseFx.odd(i * 3 + 1)
		var a := half * 0.86 * (2.0 * RiseFx.odd(i * 7 + 2) - 1.0)
		var way := Vector3(sin(a), 0, cos(a))
		puffs.append([way * (0.6 + far * 0.62 * odd) + Vector3(0, 0.35 + 0.5 * RiseFx.odd(i * 5), 0), way * far * (1.55 - 0.9 * odd) + Vector3(0, 0.6, 0), 0.45 + 0.45 * odd, 0.05 + 0.10 * odd])
	_tufts(root, puffs, 0.75, 0.45, {"drag": 3.2})
	var blow := func(mesh: Mesh, n: int, seed_: int, size: float, up: float, look: Dictionary) -> void:
		PropFx.play(root, mesh, n, 1.1, far + 1.5, func(i: int, t: float) -> Transform3D: return _blown(i + seed_, t - 0.03, far, half, size, up, 1.1), look)
	blow.call(_plume(), 15 + 3 * f, 0, 0.55, 0.0, {"glow": 1.0})
	if f >= 2:
		blow.call(paper(false), 6, 40, 0.36, 0.3, {"glow": 1.3})
		blow.call(paper(true), 3, 60, 0.42, 0.4, {"glow": 1.3})
	if f >= 3:
		var ride := []
		for i in 3:
			var a := half * 0.6 * (i - 1)
			ride.append([Vector3(sin(a), 0, cos(a)) * far * (0.52 + 0.14 * (i % 2)) + Vector3(0, 1.1, 0), 0.72, 0.12 + 0.07 * i, i])
		_dreams(root, ride, 0.8, 0.7)
	var arcs := []
	for i in 2 + int(f >= 2):
		arcs.append([Transform3D(Basis.from_scale(Vector3(far, 1, far) * (0.95 - 0.17 * i)), Vector3(0, 0.4 + 0.2 * i, 0)), 0.03 + 0.05 * i, 0.26 - 0.05 * i])
	StrandFx.up(root, StrandFx.arc(half * 1.9), DREAM, arcs, 0.5, {"swell": Vector2(0.18, 1.0), "wisp": 0.55, "strength": 0.7})
	return true


## Something light `t` seconds into a gust `far` long. It never leaves the cone.
static func _blown(i: int, t: float, far: float, half: float, size: float, up: float, life: float) -> Transform3D:
	if t <= 0.0:
		return PropFx.GONE
	var a := half * 0.88 * (2.0 * RiseFx.odd(i * 7 + 3) - 1.0)
	var p := Vector3(sin(a), 0, cos(a)) * (0.5 + far * 0.93 * (0.35 + 0.6 * RiseFx.odd(i * 3 + 5)) * (1.0 - exp(-4.2 * t)))
	p.y = maxf(0.9 + up + 0.6 * RiseFx.odd(i * 11) + 0.25 * sin(t * 6.0 + i) - 1.3 * maxf(t - 0.25, 0.0) * (0.6 + 0.6 * RiseFx.odd(i)), 0.06)
	var turn := Basis(Vector3.UP, a + 1.4 * sin(t * 4.0 + i)) * Basis(Vector3.RIGHT, 0.9 * sin(t * 5.0 + i * 1.7)) * Basis(Vector3.BACK, t * 3.0 * (1.0 if i % 2 == 0 else -1.0))
	return Transform3D(turn * Basis.from_scale(Vector3.ONE * size * (0.75 + 0.5 * RiseFx.odd(i * 5)) * clampf((life - t) / 0.25, 0.001, 1.0) * smoothstep(0.0, 0.08, t)), p)


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	var f := _form(rec)
	if rec.ground == "drift":
		_plumes(root, 6, Vector3(0, 0.6, 0) * sc, 1.0, 0.7, 0.4 * sc, 1.0)
		_specks(root, 10, Vector3(0, 0.8, 0) * sc, 0.8 * sc, 0.7)
		return true
	if rec.get("cue", "") == "healed":
		_wakes(root, sc, f)
		return true
	if AbilityFx._ok(src) and src != u:
		var line := StrandFx.cord(src, u, 0.65, DREAM, [], 0.15)
		if line != null:
			line.sag = 0.35
	_tufts(root, PuffFx.ring(7, 0.7 * sc, 0.35 * sc, -0.6, 0.6), 0.7)
	_plumes(root, 6, Vector3(0, 1.0, 0) * sc, 0.8, 0.4, 0.4 * sc, 1.0)
	AbilityFx.aura(u, rec, float(rec.get("dur", 3.0)))
	return true


## Cocoon: tucked up in a silk quilt that folds over from both sides, with down
## drifting round it, then a nursery mobile turning over it, then their dream.
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	if rec.ground != "cocoon":
		return
	var f := _form(rec)
	root.set_meta("cocoon", true)
	GrowFx.up(root, GrowFx.petal(), QUILT, QUILT_TIP, GrowFx.ring(6, 0.74 * sc, Vector3(1.25, 1.75, 1.0) * sc, -0.12, 0.0, 0.03), life, {"soft": true, "glow": 0.3, "veins": 1.5, "shut": 0.95, "open_time": 0.35, "sway": 0.0, "solid": 0.38, "heart": Color(HEART, 0.6)})
	StrandFx.up(root, StrandFx.helix(1.25, 0.6), SILVERY, [[Transform3D(Basis.from_scale(Vector3(0.88, 1.6, 0.88) * sc), Vector3(0, 0.1, 0)), 0.05, 0.09 * sc]], life, {"spin": 0.4, "draw_time": 0.5, "taper": 0.4, "strength": 0.7})
	PropFx.play(root, _plume(), 7, life, 3.0 * sc, func(i: int, t: float) -> Transform3D:
		var a := TAU * i / 7.0 + t * 0.8
		var k := smoothstep(0.0, 0.3, t) * clampf((life - t) / 0.3, 0.0, 1.0)
		return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.BACK, 0.5 * sin(t * 2.0 + i)) * Basis.from_scale(Vector3.ONE * 0.36 * sc * maxf(k, 0.001)), Vector3(sin(a) * 1.0, 0.7 + 0.9 * RiseFx.odd(i * 3) + 0.12 * sin(t * 2.2 + i * 2.0), cos(a) * 1.0) * sc), {"glow": 1.0})
	if f >= 2:
		for moon in 2:
			PropFx.play(root, paper(moon == 0), 1 if moon == 0 else 3, life, 4.0 * sc, func(i: int, t: float) -> Transform3D:
				var a := TAU * (0.0 if moon == 0 else (i + 1) / 4.0) + t * 0.9
				var k := PropFx.pop(t - 0.1 - 0.05 * i, life - 0.15, 0.25, 0.2)
				return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.BACK, 0.12 * sin(t * 2.0 + i)) * Basis.from_scale(Vector3.ONE * 0.34 * sc * maxf(k, 0.001)), Vector3(sin(a) * 0.85, 2.15 + 0.06 * sin(t * 1.7 + i * 2.0), cos(a) * 0.85) * sc), {"glow": 1.3}).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if f >= 3:
		_dreams(root, [[Vector3(0, 2.35, 0) * sc, 0.7 * sc, 0.25, 0]], 0.7, maxf(life - 0.35, 0.5))


## Waking well: the quilt is thrown back in a cloud of feathers.
func _wakes(root: Node3D, sc: float, f: int) -> void:
	_tufts(root, PuffFx.ring(9, 0.5 * sc, 0.5 * sc, 2.0, 1.0), 0.65)
	_plumes(root, 9 + f, Vector3(0, 1.0, 0) * sc, 1.5, 1.2, 0.44 * sc, 1.2)
	GrowFx.shine(root, HEART, 1.2 * sc, 0.7, 0.4)
	_specks(root, 18, Vector3(0, 0.6, 0) * sc, 0.8 * sc, 1.6, 1.1)
	if f >= 3:
		_dreams(root, [[Vector3(-0.5, 1.6, 0) * sc, 0.5 * sc, 0.0, 1], [Vector3(0.5, 1.9, 0) * sc, 0.6 * sc, 0.08, 3]], 0.8, 0.6)


## Woken with a start: feathers everywhere, and nothing gold in it.
func _start(root: Node3D, sc: float, f: int, u = null) -> void:
	if u != null:
		for n in u.get_children():
			if n.has_meta("cocoon"):
				n.queue_free()
	_tufts(root, PuffFx.ring(9, 0.4 * sc, 0.45 * sc, 2.8, 1.0), 0.55)
	_plumes(root, 9 + 2 * f, Vector3(0, 1.3, 0) * sc, 2.0, 0.9, 0.44 * sc, 0.9)
	if f >= 2:
		Night.drift(root, paper(false), 4, Vector3(0, 1.6, 0) * sc, 1.6, 0.8, 0.3 * sc, 0.8)


func dash(u, rec: Dictionary) -> bool:
	var f := _form(rec)
	return WakeFx.behind(u, 0.7, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP)
		var veil := []
		for i in 4:
			var across := (RiseFx.odd(n * 5 + i * 11) - 0.5) * 2.2
			veil.append([side * across + Vector3(0, 0.4 + 0.9 * RiseFx.odd(n + i * 5), 0), side * across * 0.4 + Vector3(0, -0.6, 0) + way, 0.32 + 0.4 * RiseFx.odd(n * 7 + i * 3), 0.08 * RiseFx.odd(i + n * 3)])
		_tufts(root, veil, 0.85, 0.4, {"rise": -0.4})
		_plumes(root, 4, Vector3(0, 1.3, 0), 1.0, 0.1, 0.42, 1.15)
		_specks(root, 5, Vector3(0, 1.2, 0), 0.9, -0.8)
		if f >= 2 and n % 2 == 0:
			_strung(root, [side * (0.8 if n % 4 == 0 else -0.8) + Vector3(0, 1.7, 0)], 0.36, 0.95)
		if f >= 3 and n % 3 == 1:
			_dreams(root, [[side * (0.5 if n % 2 == 0 else -0.5) + Vector3(0, 0.9, 0), 0.66, 0.05, n]], 1.0, 0.8), 1.45) != null


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground == "long_winter":
		return
	_tufts(root, PuffFx.ring(5, 0.25 * sc, 0.32 * sc, 0.8, 0.5), 0.5)
	_plumes(root, 4, Vector3(0, 0.4, 0), 0.9, 0.5, 0.34 * sc, 0.8)


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	if target != null and what in ["wake", "w_mend", "w_break"]:
		var sc := AbilityFx._scale(target)
		match what:
			"wake":
				_start(root, sc, _form(rec))
			"w_mend":
				_wakes(root, sc, _form(rec))
			"w_break":
				_start(root, sc, _form(rec), target)
		return
	super(what, ev, u, target, root, rec)


# ------------------------------------------------------------ Long Winter

var _snow_form := 1


## The snow is asked for without its recipe, so its form is read here first.
func warn(area, tel: Node3D, rec: Dictionary) -> void:
	_snow_form = _form(rec)
	super(area, tel, rec)


func gather(at: Node3D, r: float, secs: float) -> void:
	_snow_form = SkinKit.form_shown("torpor", at)
	if secs <= 0.0:
		return
	_specks(at, 26, Vector3(0, 2.8, 0), r * 0.9, -1.6, secs + 0.4)
	_plumes(at, 12, Vector3(0, 3.0, 0), r * 0.8, 0.1, 0.5, secs + 0.6)
	StrandFx.up(at, StrandFx.hoop(), DREAM, [[Transform3D(Basis.from_scale(Vector3(r * 0.95, 1, r * 0.95)), Vector3(0, 0.2, 0)), 0.0, 0.2]], secs + 0.25, {"taper": 0.0, "wisp": 0.6, "strength": 0.7, "draw_time": secs})


## A bedroom sky: feathers snow down on it, then moons and stars hang over it on
## their strings, and dreams come up off whoever is falling asleep below.
func fall(root: Node3D, r: float, life: float) -> void:
	var f := _snow_form
	VeilFx.raise(root, ["6E4CB0", "E4D6FF", "FFFFFF"], r * 0.97, 2.1, life + 0.3, {"spin": 0.3, "climb": -0.4, "cover": 0.30, "thick": 0.45, "flare": -0.05, "glow": 0.12, "grain": Vector2(2.0, 1.2)})
	# A ring of pillows of down along the inside of the edge.
	_tufts(root, PuffFx.ring(16, r * 0.8, 0.75, 0.25, 0.1), life, 0.5, {"rise": 0.05, "drag": 1.0})
	var bed := []
	var many := int(life * 9.0)
	for i in many:
		var a := i * 2.39996
		bed.append([Vector3(sin(a), 0, cos(a)) * r * 0.8 * sqrt(RiseFx.odd(i * 3 + 2)) + Vector3(0, 0.15, 0), Vector3(cos(a), 0, -sin(a)) * 0.3, 0.45 + 0.5 * RiseFx.odd(i * 5 + 1), maxf(life - 1.4, 0.1) * i / many])
	_tufts(root, bed, 1.5, 0.36, {"rise": 0.05, "drag": 0.8})
	var at := 0.0
	while at < life - 0.6:
		_plumes(root, 13, Vector3(0, 3.2, 0), r * 0.85, 0.1, 0.52, 2.6, at)
		_specks(root, 14, Vector3(0, 3.0, 0), r * 0.9, -2.6, 2.0, at)
		at += 0.8
	if f >= 2:
		var spots := []
		for i in 11:
			var a := i * 2.39996 + 0.4
			spots.append(Vector3(sin(a), 0, cos(a)) * r * 0.86 * sqrt((i + 0.7) / 11.0) + Vector3(0, 2.0 + 0.9 * RiseFx.odd(i * 7), 0))
		_strung(root, spots, 0.62, life)
	if f >= 3:
		var spots := []
		var n := maxi(int(life / 0.6), 3)
		for i in n:
			var a := i * 2.39996 + 1.3
			spots.append([Vector3(sin(a), 0, cos(a)) * r * (0.35 + 0.4 * RiseFx.odd(i * 5 + 2)) + Vector3(0, 0.7, 0), 0.78 + 0.26 * RiseFx.odd(i * 3), (life - 1.3) * i / n, i])
		_dreams(root, spots, 1.7, 1.25)


func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	_tufts(root, PuffFx.disc(14, area.radius * 0.8, 1.0, 1.0), 1.0, 0.45)
	_plumes(root, 14, Vector3(0, 2.0, 0), area.radius * 0.8, 0.2, 0.5, 1.6)


# -------------------------------------------------------------- Wing Dust

func struck(_ev: Dictionary, _u, target, root: Node3D, rec: Dictionary) -> bool:
	var f := _form(rec)
	var sc := AbilityFx._scale(target)
	_tufts(root, PuffFx.ring(7, 0.9 * sc, 0.4 * sc, -0.5, 0.3), 0.7)
	_plumes(root, 7, Vector3(0, 1.9, 0) * sc, 0.9, 0.3, 0.42 * sc, 1.3)
	var over := Node3D.new()
	over.position.y = 3.5 * sc
	root.add_child(over)
	StrandFx.up(over, StrandFx.sign_of("shut_eye", LID, false), DREAM, [[StrandFx.facing(Vector3.ZERO, 1.1 * sc), 0.05, 0.13 * sc]], 1.25, {"taper": 0.0, "draw_time": 0.25})
	if f >= 2:
		_strung(root, [Vector3(-0.95, 3.2, 0) * sc, Vector3(0.95, 3.3, 0) * sc], 0.34 * sc, 1.2, 0.1)
	if f >= 3:
		_dreams(root, [[Vector3(0, 3.7, -0.1) * sc, 0.7 * sc, 0.2, 1]], 0.6, 0.95)
	return true


## Each dust on an enemy: a feather, later a paper star, later a small dream.
func settled(rec: Dictionary) -> Node3D:
	var f := _form(rec)
	var out := Node3D.new()
	var m := MeshInstance3D.new()
	m.mesh = [_plume(), paper(false), picture(3)][f - 1]
	m.basis = (Basis(Vector3.BACK, 0.5) if f == 1 else Basis(Vector3.UP, -PI * 0.5) * Basis(Vector3.RIGHT, -0.5)) * Basis.from_scale(Vector3.ONE * [0.55, 0.40, 0.44][f - 1])
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = PropFx.SHADER
	m.material_override = mat
	out.add_child(m)
	return out


# ----------------------------------------------------------- basic attack

func bolt(node: Node3D, rec: Dictionary, _u) -> void:
	var f := _form(rec)
	match f:
		1:
			PropFx.play(node, _plume(), 1, HandShots.FLIGHT, 1.0, func(_i: int, t: float) -> Transform3D:
				return Transform3D(Basis(Vector3.BACK, t * 7.0) * Basis.from_scale(Vector3.ONE * 0.75), Vector3.ZERO), {"glow": 1.2})
		2:
			PropFx.play(node, paper(false), 1, HandShots.FLIGHT, 1.0, func(_i: int, t: float) -> Transform3D:
				return Transform3D(Basis(Vector3.RIGHT, -0.6) * Basis(Vector3.BACK, t * 9.0) * Basis.from_scale(Vector3.ONE * 0.50), Vector3.ZERO), {"glow": 1.5})
		_:
			OrbFx.hang(node, OrbFx.SUN, DREAM, [[Vector3.ZERO, 0.20, 0.0, 0.0]], HandShots.FLIGHT, {"dawn": 0.02, "reach": 2.0, "boil": 0.0, "power": 0.55})
			PropFx.play(node, paper(true), 1, HandShots.FLIGHT, 1.0, func(_i: int, t: float) -> Transform3D:
				return Transform3D(Basis(Vector3.UP, t * 6.0) * Basis.from_scale(Vector3.ONE * 0.46), Vector3.ZERO), {"glow": 1.6})
			PropFx.play(node, paper(false), 3, HandShots.FLIGHT, 1.0, func(i: int, t: float) -> Transform3D:
				var a := t * 11.0 + TAU * i / 3.0
				return Transform3D(Basis(Vector3.BACK, a) * Basis.from_scale(Vector3.ONE * 0.17), Vector3(cos(a) * 0.34, sin(a) * 0.34, -0.1)), {"glow": 1.6})
	HandShots.threads(node, DREAM, 2 + f, 0.09, 1.0, 0.10 + 0.01 * f, {"wisp": 0.45})
	AbilityFx.particles(node, {"tex": "dot", "col": Color(1.5, 1.35, 1.0), "sphere": 0.12, "amount": 6 + 3 * f, "life": 0.5, "speed": 0.25, "spread": 180.0, "size": 0.07, "world": true})


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	_tufts(f, HandShots.puffs(5, 0.22, 0.8, 1.2), 0.38, 0.45)


func landed(root: Node3D, rec: Dictionary, _u) -> void:
	var f := _form(rec)
	_tufts(root, HandShots.puffs(6, 0.26, 1.3, 0.6), 0.45, 0.45)
	PropFx.play(root, _plume(), 4, 0.7, 2.0, func(i: int, t: float) -> Transform3D:
		return PropFx.thrown(i, 4, t, Vector3.ZERO, 1.6, 1.6, 0.34, 0.7))
	if f >= 2:
		PropFx.play(root, paper(false), 3, 0.6, 2.0, func(i: int, t: float) -> Transform3D:
			return PropFx.thrown(i, 3, t, Vector3.ZERO, 1.9, 2.0, 0.20, 0.6), {"glow": 1.4})
	if f >= 3:
		_dreams(root, [[Vector3(0, 0.1, 0.1), 0.42, 0.0, 1]], 0.5, 0.4)


# ------------------------------------------------------- recall and death

## Her bed has gone up through the dark with her in it: a last few feathers come
## down out of the air where it was.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := _form(rec)
	_plumes(root, 9, Vector3(0, 2.9, 0) * sc, 1.0, 0.1, 0.44 * sc, 2.6)
	_specks(root, 22, Vector3(0, 1.8, 0) * sc, 0.9 * sc, 1.6, 1.8)
	StrandFx.up(root, StrandFx.hoop(), DREAM, [[Transform3D(Basis.from_scale(Vector3(1.0, 1, 1.0) * sc), Vector3(0, 0.12, 0)), 0.0, 0.12]], 0.7, {"swell": Vector2(1.0, 0.2), "taper": 0.0, "wisp": 0.5})
	if f >= 2:
		_strung(root, [Vector3(-0.8, 2.4, 0) * sc, Vector3(0.1, 2.8, -0.4) * sc, Vector3(0.9, 2.3, 0.2) * sc], 0.36 * sc, 1.3)
	return true


## She has gone down into her own wings as into a pillow. Down settles round
## her, and where her one small dream burst its light sifts away.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	MomentKit.later(root, 0.95, func() -> void:
		_tufts(root, PuffFx.ring(9, 0.5 * sc, 0.4 * sc, 1.1, 0.2), 0.8)
		_plumes(root, 7, Vector3(0, 0.6, 0) * sc, 1.1, 0.5, 0.4 * sc, 1.5))
	MomentKit.later(root, Night.REST, func() -> void:
		_tufts(root, PuffFx.ring(7, 0.45 * sc, 0.45 * sc, 0.7, 0.2), 0.9, 0.36)
		_specks(root, 26, Vector3(0, 0.3, 0) * sc, 0.8 * sc, 1.8, 1.4)
		_plumes(root, 3 + _form(rec), Vector3(0, 0.5, 0) * sc, 0.8, 0.6, 0.38 * sc, 1.3))
	return true
