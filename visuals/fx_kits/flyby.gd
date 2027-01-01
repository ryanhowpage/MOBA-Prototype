extends FxKit
## Flyby's effects: speed taken out of other people's gravity. Violet plasma
## off her thrusters, light that bends round whoever she passes, and orbits
## that hold for a turn and then let go. Her casts and her kit's own events
## (the assist, the loop, the kick) are in visuals/flyby_fx.gd; these are what
## she wears in a dash, what her hits do and her shield.


func _init() -> void:
	motes = false
	plain = false
	shader = preload("res://visuals/fx_kits/flyby.gdshader")
	grounds = ["bent_light", "burn_stages", "retro_fan", "escape_orbit"]


## Gravity Assist seen on its own: one turn of light round her.
func cast(root: Node3D, _rec: Dictionary, sc: float) -> void:
	StrandFx.up(root, StrandFx.arc(4.6), FlybyFx.PLASMA, [[Transform3D(Basis(Vector3.RIGHT, 0.35) * Basis.from_scale(Vector3.ONE * 0.95 * sc), Vector3(0, 0.95 * sc, 0)), 0.0, 0.32]],
			0.5, {"spin": 9.0, "draw_time": 0.14})


func dash(u, rec: Dictionary) -> bool:
	var f := PilotFx.dash(u, 1.0, 0.7)
	if f == null:
		return true
	match rec.key:
		"flyby:E":
			_retro(f)
		_:
			_slip(f, rec.key == "flyby:R")
	return true


## Delta-V, from her kit: the swing round `target`, and the flight out of it.
func moment(what: String, ev: Dictionary, u, target, _root: Node3D, _rec: Dictionary) -> void:
	match what:
		"swing":
			FlybyFx.swing(u, target, float(ev.get("dur", 0.6)))
		"fling":
			FlybyFx.fling(u, Vector3(float(ev.get("px", 0.0)), 0.0, float(ev.get("pz", 1.0))), float(ev.get("dur", 3.0)))


## Close Pass and the way in of Escape Velocity: plasma streams off her, and
## her wing tips and boots draw lines that hang in the air behind her.
func _slip(f: AbilityFx.Follow, heavy: bool) -> void:
	var wide := 1.0 if heavy else 0.8
	RayFx.light(f, FlybyFx.PLASMA, [[Vector3(0, 0, 0.35), Vector3(0, 0, -2.6), wide * 1.7, 0.0], [Vector3(0, -0.45, 0.1), Vector3(0, 0.1, -1.9), wide, 0.02]],
			0.9, {"flow": 14.0, "foot": 0.08, "tip": 0.75, "taper": 0.7})
	# The bow wave she pushes along.
	StrandFx.up(f, StrandFx.arc(2.2), FlybyFx.PALE, [
		[Transform3D(Basis.from_scale(Vector3(0.75, 1, 1.0)), Vector3(0, 0.1, -0.25)), 0.0, 0.3],
		[Transform3D(Basis(Vector3.BACK, PI / 2.0) * Basis.from_scale(Vector3(0.85, 1, 0.95)), Vector3(0, 0, -0.3)), 0.0, 0.22],
	], 0.9)
	PathFx.dash(f.target, 0.55, func(root: Node3D, way: Vector3, n: int) -> void:
		var line := PilotFx.aimed(root, way)
		var far := way.length() * 0.62
		var spans := []
		for s in [-1.0, 1.0]:
			spans.append(PilotFx.span(Vector3(0.5 * s, 1.3, -far), Vector3(0.5 * s, 1.3, far), 0.0, 0.17))
			spans.append(PilotFx.span(Vector3(0.18 * s, 0.4, -far), Vector3(0.18 * s, 0.4, far), 0.03, 0.12))
		StrandFx.up(line, StrandFx.line(), FlybyFx.PLASMA, spans, 0.6, {"taper": 0.0})
		if heavy and n % 2 == 1:
			StrandFx.up(line, StrandFx.hoop(), FlybyFx.PALE, [[Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * 0.85), Vector3(0, 0.95, 0)), 0.0, 0.18]],
					0.45, {"swell": Vector2(0.5, 1.15), "taper": 0.0})
		PuffFx.burst(line, FlybyFx.DUST[0], FlybyFx.DUST[1], [[Vector3(0, 0.12, 0), Vector3(0.7 if n % 2 == 0 else -0.7, 0.4, -1.0), 0.6, 0.0]], 0.5, 0.4), 0.7)


## Retroburn: the burn stays lit the whole way back, blowing the way she came
## from, and scorches the deck in front of her.
func _retro(f: AbilityFx.Follow) -> void:
	RayFx.light(f, FlybyFx.PLASMA, [[Vector3(0.16, 0, -0.1), Vector3(0.1, -0.35, -2.3), 1.1, 0.0], [Vector3(-0.16, 0, -0.1), Vector3(-0.1, -0.35, -2.3), 1.1, 0.0]],
			0.8, {"flow": 18.0, "foot": 0.05, "tip": 0.6, "throat": 0.4})
	PathFx.dash(f.target, 0.7, func(root: Node3D, way: Vector3, _n: int) -> void:
		var back := -way.normalized()
		PuffFx.burst(root, FlybyFx.DUST[0], FlybyFx.DUST[1], [[Vector3(0.15, 0.2, 0), back * 2.0 + Vector3(0.5, 0.5, 0), 0.7, 0.0], [Vector3(-0.15, 0.2, 0), back * 1.6 + Vector3(-0.5, 0.3, 0), 0.6, 0.04]], 0.55, 0.45), 0.7)


## Retroburn's shield: three orbits close round her and hold.
func help(root: Node3D, rec: Dictionary, sc: float, u, _src) -> bool:
	if rec.key != "flyby:E":
		return false
	var secs := maxf(float(rec.get("dur", 2.0)), 0.6)
	var on := OrbitFx.wear(u, "flyby_shield", secs, true)
	if on == null:
		return true
	for i in 3:
		var turn := AbilityFx.Spin.new()
		turn.rate = [2.6, -3.1, 3.7][i]
		turn.position = Vector3(0, 0.98 * sc, 0)
		on.add_child(turn)
		var tip := Basis(Vector3.UP, TAU * i / 3.0) * Basis(Vector3.RIGHT, 0.95)
		StrandFx.up(turn, StrandFx.hoop(), FlybyFx.PLASMA, [[Transform3D(tip * Basis.from_scale(Vector3.ONE * 1.02 * sc), Vector3.ZERO), 0.05 * i, 0.2]],
				secs, {"beads": 2.0, "bead_speed": 1.3, "bead_power": 1.2, "taper": 0.0, "swell": Vector2(1.5, 1.0)})
	on.on_break = func(at: Node3D) -> void:
		var pieces := []
		for i in 3:
			pieces.append([Transform3D(Basis(Vector3.UP, 2.1 * i) * Basis(Vector3.RIGHT, 0.9) * Basis.from_scale(Vector3.ONE * 1.1 * sc), Vector3(0, 1.0 * sc, 0)), 0.02 * i, 0.2])
		StrandFx.up(at, StrandFx.arc(1.3), FlybyFx.PLASMA, pieces, 0.35, {"swell": Vector2(1.0, 1.7)})
	StrandFx.up(root, StrandFx.hoop(), FlybyFx.PALE, [[Transform3D(Basis.from_scale(Vector3.ONE * 1.1 * sc), Vector3(0, 0.3, 0)), 0.0, 0.2]], 0.4, {"climb": 3.0, "taper": 0.0})
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	var way := Vector3(0, 0, 1)
	if AbilityFx._ok(src) and AbilityFx._ok(u) and AbilityFx.viewer_sees(src):
		# She may already be past them: go by the way she faces.
		way = src.global_basis.z
		way.y = 0.0
	var f := PilotFx.aimed(root, way)
	match rec.key:
		"flyby:Q":
			_lens(f, sc)
		"flyby:R":
			AbilityFx.flash(root, Vector3.ZERO, FlybyFx.WHITE, 1.4 * sc, 0.2)
			PilotFx.sparks(root, FlybyFx.VIOLET, Vector3.ZERO, way, 14, 7.0, 0.17)


## The light behind them bends: straight lines bow out round the body, cross
## behind it, and a bright ring stands where they are bent the most.
func _lens(f: Node3D, sc: float) -> void:
	StrandFx.up(f, FlybyFx.bent_light(), FlybyFx.PLASMA, [[Transform3D(Basis.from_scale(Vector3.ONE * sc), Vector3.ZERO), 0.0, 0.15]], 0.6, {"draw_time": 0.16, "taper": 1.0})
	var face := Node3D.new()
	f.add_child(face)
	face.global_basis = Basis(Vector3.RIGHT, PI / 2.0 - 0.75)
	StrandFx.up(face, StrandFx.hoop(), FlybyFx.PALE, [[Transform3D(Basis.from_scale(Vector3.ONE * 1.12 * sc), Vector3.ZERO), 0.02, 0.2]], 0.5, {"swell": Vector2(0.55, 1.1), "taper": 0.0})
	StrandFx.up(face, StrandFx.arc(1.5), FlybyFx.PLASMA, [
		[Transform3D(Basis(Vector3.UP, 0.6) * Basis.from_scale(Vector3.ONE * 1.12 * sc), Vector3.ZERO), 0.02, 0.55],
		[Transform3D(Basis(Vector3.UP, 0.6 + PI) * Basis.from_scale(Vector3.ONE * 1.12 * sc), Vector3.ZERO), 0.04, 0.55],
	], 0.5, {"swell": Vector2(0.55, 1.1), "spin": 2.4})
	PilotFx.sparks(f, FlybyFx.VIOLET, Vector3.ZERO, f.global_basis.z, 12, 6.0, 0.15)
