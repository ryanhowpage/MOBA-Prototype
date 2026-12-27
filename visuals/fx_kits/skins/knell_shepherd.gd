extends "res://visuals/fx_kits/knell.gd"
## Shepherd: small sheep of light hop out with every Toll, wool and field
## flowers fly, and a fallen ally's light is a sleeping lamb. The light is
## Knell's own in the skin's two colors.

const Bells := preload("res://visuals/fx_kits/skins/bells.gd")


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	super(root, rec, sc)
	match rec.ground:
		"toll_ring", "called_back":
			Bells.throw(root, Bells.tuft(), 7, Vector3(0, 1.2, 0) * sc, 1.8, 2.2, 0.36, 0.9)
		"candle_glow":
			Bells.field(root, 6, 0.6 * sc, 0.45, 0.8)


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	var whole := super(root, rec, sc, u, src)
	Bells.field(root, 9 if rec.ground == "called_back" else 7, 0.8 * sc, 0.5 * sc, 0.8)
	return whole


## Carry Them holds: two sheep trot round them.
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	super(root, rec, life, sc)
	if rec.ground != "carried":
		return
	PropFx.play(root, Bells.sheep(), 2, life, 3.0, func(i: int, t: float) -> Transform3D:
		var k := PropFx.pop(t, life, 0.2, 0.25)
		if k <= 0.0:
			return PropFx.GONE
		var a := PI * i + 2.6 * t
		return Transform3D(Basis(Vector3.UP, a + PI * 0.5) * Basis.from_scale(Vector3.ONE * 0.5 * sc * k), Vector3(sin(a) * 0.95, 0.24 * absf(sin(t * 9.0 + i)), cos(a) * 0.95) * sc))


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	super(root, rec, sc, u, src)
	Bells.throw(root, Bells.tuft(), 4, Vector3.ZERO, 1.4, 1.8, 0.3, 0.7)


func bolt(node: Node3D, rec: Dictionary, u) -> void:
	super(node, rec, u)
	PropFx.play(node, Bells.tuft(), 1, HandShots.FLIGHT, 1.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3(0.4, 1, 0.2).normalized(), t * 11.0) * Basis.from_scale(Vector3.ONE * 0.42), Vector3.ZERO))


func landed(root: Node3D, rec: Dictionary, u) -> void:
	super(root, rec, u)
	Bells.throw(root, Bells.tuft(), 3, Vector3.ZERO, 1.2, 1.4, 0.24, 0.55)


func toll_look(z: KnellKit.Ring, rec: Dictionary) -> void:
	var first := not z.has_meta("look")
	super(z, rec)
	if first:
		var strong: bool = z.info.get("share", 1.0) >= 1.0
		Bells.flock(z, 8 if strong else 5, 0.7, z.radius - 0.3, 0.72 if strong else 0.55, z.total, 4.0)


## A lamb asleep in the light. It breathes.
func _left_on(z: KnellKit.Light, _rec: Dictionary) -> Node3D:
	return Bells.keep(z, Bells.lamb(), 1, 1.5, func(_i: int, t: float, power: float) -> Transform3D:
		var in_ := clampf(t / 0.3, 0.01, 1.0) * lerpf(0.6, 1.0, clampf(power, 0.0, 1.0)) * 0.95
		return Transform3D(Basis(Vector3.UP, 0.5) * Basis.from_scale(Vector3(1.0, 1.0 + 0.05 * sin(t * 2.0), 1.0) * in_), Vector3(0, 0.02, 0)))


func candle_look(z: KnellKit.Candle, rec: Dictionary) -> void:
	if not z.has_meta("look"):
		Bells.field(z, 9, 0.62, 0.42, maxf(z.life - 0.4, 0.5))
	super(z, rec)


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	super(what, ev, u, target, root, rec)
	if what.begins_with("stroke"):
		var n := int(ev.get("n", 1))
		Bells.flock(root, 2 + n, 0.5, 1.4 + 0.3 * n, 0.5, 0.7, 2.0)
		if n == 5:
			Bells.field(root, 14, 1.2, 0.6, 1.1)
	elif what == "touch":
		Bells.throw(root, Bells.tuft(), 4, Vector3(0, 0.3, 0), 1.0, 1.8, 0.26, 0.8)
