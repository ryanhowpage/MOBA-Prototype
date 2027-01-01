extends "res://visuals/fx_kits/ballast.gd"
## Elephant Caravan: everything he carries is trade. Footsteps raise red carpet
## dust, bells and lanterns stand where the iron weights did, and what he throws
## bursts into jars, coins and rolled carpets.

const Desert := preload("res://visuals/fx_kits/skins/desert.gd")
const CARPET := [Color("94506A"), Color("EDBCCB")]
const STONE := Color("B58A58")
const TRIM := Color("FFD27A")
const CLOTH := Color("B4467E")
const SHINE := {"glow": 1.4, "metal": 0.25}


func _dust(root: Node3D, count: int, r: float, size: float, out: float, up: float, life := 0.8, thick := 0.5) -> void:
	# Rose, not the gold his other tone would make of it.
	var skin := SkinKit.painting
	SkinKit.painting = null
	PuffFx.burst(root, CARPET[0], CARPET[1], PuffFx.ring(count, r, size, out, up), life, thick, {"dense": 0.15})
	SkinKit.painting = skin


func _buckle(root: Node3D, count: int, r: float, size: Vector3, lean: float, life: float, delay := 0.0) -> void:
	RiseFx.up(root, RiseFx.slab(), STONE, TRIM, RiseFx.ring(count, r, size, lean, delay), life, 0.25, 0.86)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"heave", "jettison":
			_buckle(root, 7, 0.75 * sc, Vector3(0.5, 0.5, 0.6) * sc, 0.6, 0.5)
			_dust(root, 9, 0.5 * sc, 0.8 * sc, 2.4, 0.7, 0.7)
			Desert.toss(root, Desert.bell(), 4, Vector3(0, 1.2, 0) * sc, 1.8, 2.8, 0.30 * sc, 0.75, 0.0, SHINE)
		"hull_plates":
			_howdah(root, 1.2 * sc, 1.25 * sc, 0.75)
			_dust(root, 9, 1.1 * sc, 0.8 * sc, 1.5, 0.4, 0.7)
		"dead_weight":
			_dust(root, 8, 0.7 * sc, 0.7 * sc, 1.6, 0.3, 0.6)
			Desert.show(root, Desert.bell(), Vector3(0, 2.7, -0.5) * sc, 0.7 * sc, 0.55, 0.0, SHINE)
		_:
			# Second Haul heals him: lantern light winds up the howdah.
			StrandFx.up(root, StrandFx.helix(1.6, 0.75), Desert.SUN,
				[[Transform3D(Basis.from_scale(Vector3(1.05, 1.9, 1.05) * sc)), 0.0, 0.32],
				[Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(1.05, 1.9, 1.05) * sc)), 0.05, 0.2]], 0.75, {"spin": 4.0, "climb": 0.7, "draw_time": 0.3})
			Desert.wheel(root, Desert.lantern(), 4, 0.95 * sc, 0.12, 0.42 * sc, 0.8, 3.0, SHINE)


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	match rec.ground:
		"hull_plates":
			_howdah(root, r * 0.84, 1.0, 0.85)
			Desert.stand(root, Desert.lantern(), 6, r * 0.66, Vector3.ONE * 0.62, 0.85, 0.0, 0.0, 0.04, SHINE)
			_dust(root, 13, r * 0.75, 0.9, 0.9, 0.3, 0.8, 0.45)
		"jettison":
			# The load comes down and bursts: a whole market over the torn floor.
			_buckle(root, 7, r * 0.45, Vector3(1.1, 1.1, 1.1), 0.5, 0.95)
			_buckle(root, 11, r * 0.80, Vector3(1.15, 0.75, 1.1), 0.7, 0.85, 0.06)
			var from := Vector3(0, 0.7, -0.4)
			Desert.toss(root, Desert.roll(), 6, from, 3.6, 6.4, 1.05, 1.25, 0.0, SHINE)
			Desert.toss(root, Desert.jar(), 6, from, 4.4, 5.6, 0.62, 1.2, 0.02, SHINE)
			Desert.toss(root, Desert.lantern(), 5, from, 2.8, 7.0, 0.62, 1.25, 0.0, SHINE)
			Desert.toss(root, Desert.coin(), 22, from, 4.8, 6.6, 0.55, 1.2, 0.03, SHINE)
			Desert.fan(root, Vector3(0, 0.9, 0), r * 0.8, 10, 0.4)
			_dust(root, 20, r * 0.5, 1.8, 4.4, 1.3, 1.05, 0.45)
		_:
			_buckle(root, 5, r * 0.40, Vector3(1.0, 0.9, 1.0), 0.5, 0.7)
			_buckle(root, 9, r * 0.78, Vector3(1.0, 0.6, 0.95), 0.7, 0.65, 0.05)
			Desert.toss(root, Desert.bell(), 6, Vector3(0, 0.5, 0), 2.8, 4.4, 0.34, 0.9, 0.0, SHINE)
			Desert.toss(root, Desert.coin(), 9, Vector3(0, 0.4, 0), 3.4, 4.2, 0.42, 0.85, 0.0, SHINE)
			_dust(root, 16, r * 0.55, 1.45, 3.2, 0.8, 0.85, 0.45)


## Big brass bells and lanterns take turns along the rim, and carpets of light
## press everyone down.
func fill(field, zone: Node3D, _rec: Dictionary) -> void:
	var r: float = field.ability.radius
	var from: float = field.ability.delay
	var last := maxf(field.ability.duration, 0.3)
	PropFx.play(zone, Desert.bell(), 6, last + from, r + 3.0, func(i: int, t: float) -> Transform3D:
		var a := TAU * (i + 0.5) / 6.0
		var age := t - from
		if age <= 0.0:
			return PropFx.GONE
		# They drop in from above and rock where they stand.
		var fall := 1.0 - clampf(age / 0.16, 0.0, 1.0)
		var size := 0.88 * clampf((last - age) / 0.2, 0.001, 1.0)
		return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.BACK, 0.22 * sin(age * 7.0 + i) * exp(-age * 1.2)) * Basis.from_scale(Vector3.ONE * size), Vector3(sin(a) * r * 0.84, 0.80 * size + 2.4 * fall * fall, cos(a) * r * 0.84)), SHINE)
	Desert.stand(zone, Desert.lantern(), 6, r * 0.84, Vector3.ONE * 0.66, last, 0.0, 0.0, from + 0.08, SHINE)
	PuffFx.burst(zone, CARPET[0], CARPET[1], PuffFx.ring(12, r * 0.72, 1.0, -0.8, 0.0, from), 1.0, 0.5, {"rise": 0.0})
	var hoops := []
	for i in clampi(int((last - 0.2) / 0.42), 1, 12):
		hoops.append([Transform3D(Basis.from_scale(Vector3(r * 0.62, 1, r * 0.62)), Vector3(0, 2.1, 0)), from + 0.42 * i, 0.34])
	StrandFx.up(zone, StrandFx.hoop(), Desert.SUN, hoops, 0.6, {"climb": -3.3, "strength": 0.8})
	AbilityFx.particles(zone, {"tex": "spark", "col": Color(1.6, 1.1, 0.5, 0.9), "size": 0.16, "amount": 30, "life": 0.5, "box": Vector3(r * 0.62, 0.2, r * 0.62),
		"pos": Vector3(0, 2.3, 0), "dir": Vector3.DOWN, "spread": 0.0, "speed": 3.2, "gravity": Vector3(0, -7, 0)})


## Tasseled cloths and small lanterns ride round his feet while the shield holds.
func acted(ev: Dictionary, u, _root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "hull_plates":
		return
	var life := float(ev.get("dur", 3.0))
	var sc := AbilityFx._scale(u)
	var root := OrbitFx.wear(u, "BallastPlating", life, true)
	RiseFx.up(root, RiseFx.plate(), CLOTH, TRIM, RiseFx.ring(7, 0.95 * sc, Vector3(0.7, 0.62, 0.7) * sc, 0.06, 0.6, 0.0), life - 0.4, 0.45, 0.80)
	Desert.wheel(root, Desert.lantern(), 5, 1.12 * sc, 0.10, 0.36 * sc, life, 0.8, SHINE)


## Big round footprints, one side and then the other, under a trail of dust.
func dash(u, rec: Dictionary) -> bool:
	var big: float = 1.25 if rec.ground == "jettison" else 1.0
	GearFx.wake(u, 0.75, func(root: Node3D, way: Vector3, n: int) -> void:
		SkinKit.painting = null  # The wake uses this skin's own colors.
		var side := way.cross(Vector3.UP) * (0.34 if n % 2 == 0 else -0.34)
		RiseFx.up(root, RiseFx.slab(), STONE, TRIM, [[Transform3D(Basis(Vector3.UP, atan2(way.x, way.z) + PI + side.x) * Basis(Vector3.RIGHT, 0.5)
			* Basis.from_scale(Vector3(0.6, 0.38, 0.6) * big), side), 0.0]], 0.45, 0.5, 0.88)
		StrandFx.up(root, StrandFx.hoop(), Desert.SUN, [[Transform3D(Basis.from_scale(Vector3.ONE * 0.36 * big), side + Vector3(0, 0.08, 0)), 0.0, 0.14]], 0.5, {"swell": Vector2(0.5, 1.0), "taper": 0.0})
		PuffFx.burst(root, CARPET[0], CARPET[1], PuffFx.ring(4, 0.3, 0.85 * big, 0.9, 0.5), 0.75, 0.55))
	return true


## The trunk swings through everyone around the target.
func struck(_ev: Dictionary, u, _target, root: Node3D, rec: Dictionary) -> bool:
	var r: float = u.data.passive.radius if u.get("data") != null and u.data.passive != null else 1.5
	AbilityFx.ground_flash(root, rec, r + 0.3, AbilityFx.DAMAGE_EDGE)
	StrokeFx.sweep(root, Desert.SUN, 4.6, 0.5, [[StrokeFx.at(Vector3(0, 0.8, 0), r), 0.0], [StrokeFx.at(Vector3(0, 1.0, 0), r * 0.8, 0.3), 0.04]], 0.4, {"cover": 0.7})
	_buckle(root, 7, r * 0.82, Vector3(0.8, 0.5, 0.75), 0.65, 0.55)
	Desert.toss(root, Desert.bell(), 4, Vector3(0, 0.9, 0), 2.6, 3.2, 0.28, 0.7, 0.0, SHINE)
	_dust(root, 12, r * 0.5, 1.1, 2.6, 0.5, 0.6, 0.45)
	return true


## The caravan has moved on: light where it stood, dust behind it, and one bell
## still swinging.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	RayFx.light(root, Desert.SUN, [RayFx.column(Vector3.ZERO, 2.1 * sc, 12.0)], 0.7, {"flow": -8.0, "floor": 1.6 * sc})
	_dust(root, 16, 0.9 * sc, 1.2 * sc, 2.6, 0.6, 1.0, 0.5)
	Desert.stand(root, Desert.lantern(), 6, 1.15 * sc, Vector3.ONE * 0.55 * sc, 1.0, 0.0, 0.0, 0.0, SHINE)
	Desert.toss(root, Desert.bell(), 5, Vector3(0, 2.0, 0) * sc, 1.4, 1.0, 0.34 * sc, 1.1, 0.0, SHINE)
	return true


## Every lantern is out: a breath of carpet dust, and the last spark goes up.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	var who := Desert.fallen(root)
	MomentKit.later(root, 0.42, func() -> void: _dust(root, 9, 0.9 * sc, 1.0 * sc, 1.6, 0.3, 0.9, 0.45))  # His knees.
	MomentKit.later(root, 1.04, func() -> void:
		# The howdah hits the ground beside him.
		_dust(root, 10, 1.1 * sc, 0.9 * sc, 2.0, 0.4, 0.8, 0.45)
		Desert.toss(root, Desert.coin(), 9, Desert.lies(root, who, Vector3(0.93, 0, 0.23)) + Vector3(0, 0.6, 0) * sc, 1.8, 2.4, 0.42 * sc, 0.9, 0.0, SHINE))
	MomentKit.later(root, Desert.HIDES, func() -> void:
		_dust(root, 14, 0.9 * sc, 1.3 * sc, 1.8, 0.6, 1.1, 0.5)
		Desert.toss(root, Desert.bell(), 5, Vector3(0, 0.6, 0) * sc, 1.6, 2.6, 0.32 * sc, 1.1, 0.0, SHINE)
		AbilityFx.particles(root, {"tex": "spark", "col": Color(1.7, 1.1, 0.45, 1.0), "sphere": 0.7 * sc, "pos": Vector3(0, 0.6, 0) * sc, "amount": 22, "life": 1.2,
			"speed": 1.2, "dir": Vector3.UP, "spread": 25.0, "size": 0.12, "once": true}))
	return true


## Rose cloths with gold hems standing in a ring, like the sides of a howdah.
func _howdah(root: Node3D, r: float, tall: float, life: float) -> void:
	var sides := 7 if r < 2.0 else 12
	RiseFx.up(root, RiseFx.plate(), CLOTH, TRIM, RiseFx.ring(sides, r, Vector3(0.95, tall, 0.95), -0.2, 0.0, 0.05), life, 0.45, 0.80)


## A camel load instead of a crate: a square of carpets with jars roped on top.
func crate_model() -> Node3D:
	var out := Node3D.new()
	for i in 4:
		var turn := Basis(Vector3.UP, PI * 0.5 * (i / 2)) * Basis.from_scale(Vector3(0.92, 0.92, 0.92))
		_piece(out, Desert.roll(), Transform3D(turn, turn * Vector3(0, 0, 0.24 if i % 2 == 0 else -0.24) + Vector3(0, 0.2 + 0.32 * (i / 2), 0)))
	for i in 3:
		var a := TAU * i / 3.0
		_piece(out, Desert.jar(), Transform3D(Basis.from_scale(Vector3.ONE * 0.42), Vector3(sin(a) * 0.24, 0.78, cos(a) * 0.24)))
	return out


func _piece(on: Node3D, mesh: Mesh, at: Transform3D) -> void:
	AbilityFx._mesh(on, mesh, PropFx._mat(SHINE), Vector3.ZERO, Vector3.ZERO).transform = at
