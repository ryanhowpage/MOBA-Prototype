extends "res://visuals/fx_kits/cinder.gd"
## Lava Panther: Cinder's abilities as a cat's. Four claws where she had a blade,
## black glass that breaks up out of the deck, and thin cracks with lava in them
## where she has walked.

const LAVA := FireRock.LAVA


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/cinder_lava_panther.gdshader")


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"slash":
			FireRock.crack(root, FireRock.star(4, 0.2 * sc, 0.8 * sc), 0.5, 0.12)
			FireRock.embers(root, 10, 0.5 * sc)
		"flashover":
			# The glass she stands on goes all at once: spikes out, light up.
			FireRock.glass(root, RiseFx.ring(9, 0.85 * sc, Vector3(0.34, 1.0, 0.34) * sc, 0.55), 0.75)
			FireRock.crack(root, FireRock.star(9, 0.3 * sc, 1.9 * sc), 0.8, 0.2)
			FlameFx.light(root, LAVA, FlameFx.ring(9, 0.6 * sc, 0.7, 1.5 * sc), 0.5)
			FireRock.glass_bits(root, 12, Vector3(0, 0.6, 0))
			AbilityFx.flash(root, Vector3(0, 1.0 * sc, 0), Color(LAVA[1]), 1.5 * sc, 0.2)
		"reentry_bow":
			# She kicks off, and the deck cracks under both hind feet.
			for s: float in [-0.25, 0.25]:
				FireRock.crack(root, FireRock.star(4, 0.05, 0.7 * sc, 0.0, s * 3.0).map(func(l: Array) -> Array: return [l[0] + Vector3(s, 0, 0), l[1] + Vector3(s, 0, 0), l[2]]), 0.6, 0.12)
			FireRock.glass_bits(root, 6, Vector3(0, 0.2, 0), {"size": 0.13})
		"burnout":
			FireRock.glass(root, RiseFx.ring(11, 1.0 * sc, Vector3(0.4, 1.35, 0.4) * sc, 0.7), 0.9)
			FireRock.crack(root, FireRock.star(12, 0.3 * sc, 2.6 * sc), 1.0, 0.24)
			FlameFx.light(root, LAVA, FlameFx.ring(12, 0.95 * sc, 0.85, 1.6 * sc, 0.03), 0.65)
			FireRock.soot(root, PuffFx.ring(10, 0.7 * sc, 0.8, 3.2, 0.5), 0.8, 0.5)
			FireRock.glass_bits(root, 16, Vector3(0, 0.4, 0), {"up": 5.0})
		_:
			FireRock.crack(root, FireRock.star(6, 0.2 * sc, 1.0 * sc), 0.7, 0.14)
			FireRock.glass(root, RiseFx.ring(5, 0.7 * sc, Vector3(0.2, 0.42, 0.2) * sc, 0.4), 0.6)


func cone(strike, root: Node3D, _rec: Dictionary) -> bool:
	var reach: float = strike.length
	var wide := deg_to_rad(float(strike.angle))
	FireRock.rake(root, reach * 0.97, wide, 4, 0.36, 1.0)
	# Four furrows in the deck under them.
	var lines := []
	for i in 7:
		var a := lerpf(-0.45, 0.45, i / 6.0) * wide
		var way := Vector3(sin(a), 0, cos(a))
		lines.append([way * reach * 0.45, way * reach * (0.95 if i % 2 == 0 else 0.8), 0.02 * i])
	FireRock.crack(root, lines, 0.6, 0.15)
	var splinters := []
	for i in 7:
		var a := lerpf(-0.44, 0.44, (i + 0.5) / 7.0) * wide
		var way := Vector3(sin(a), 0, cos(a))
		var tall := 0.55 + 0.4 * RiseFx.odd(i * 3)
		splinters.append([Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.5) * Basis.from_scale(Vector3(0.24, tall, 0.24)), way * reach * 0.88), 0.03 + 0.02 * i])
	FireRock.glass(root, splinters, 0.6)
	FireRock.embers(root, 14, reach * 0.4, Vector3(0, 0.6, reach * 0.5), {"speed": 4.0})
	return true


## Two eyes and two paws: all anyone sees of her coming.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	var lines := []
	for s: float in [-1.0, 1.0]:
		for i in 3:
			var x := s * (0.34 + 0.15 * i) * w
			lines.append([Vector3(x, -0.35 + 0.06 * i, 0.95 - 0.12 * i), Vector3(x * 1.15, -0.2, 0.2), Vector3(x * 0.95, 0.05, -1.5 + 0.2 * i)])
	RibbonFx.strands(node, LAVA, lines, 0.2 * w, 0.03, 9.0, 0.1)
	var eyes := []
	for s: float in [-1.0, 1.0]:
		eyes.append([Vector3(s * 0.15, 0.62, 0.72), Vector3(s * 0.22, 0.66, 0.1), Vector3(s * 0.24, 0.6, -0.9)])
		node.add_child(AbilityFx.sprite(Color("FFD890"), 0.34 * w, "dot", Vector3(s * 0.15, 0.62, 0.75)))
	RibbonFx.strands(node, ["FFA436", "FFD890", "FFFFFF"], eyes, 0.12 * w, 0.03, 9.0, 0.1)


func dash(u, rec: Dictionary) -> bool:
	var big: bool = rec.ground == "burnout"
	var c := BlazeFx.comet(u, LAVA, 3.0 if big else 1.8, 0.8 if big else 0.55)
	if c == null:
		return true
	c.step = 0.0
	head(c, rec, 1.25 if big else 0.9)
	WakeFx.behind(u, 0.9, func(root: Node3D, way: Vector3, n: int) -> void:
		# A paw comes down on one side, then the other.
		var side := way.cross(Vector3.UP) * (0.3 if n % 2 == 0 else -0.3)
		var lines := []
		for i in 3:
			var off := way.cross(Vector3.UP) * 0.13 * (i - 1)
			lines.append([side + off - way * 0.25, side + off * 1.5 + way * 0.35, 0.0])
		FireRock.crack(root, lines, 0.7, 0.13)
		var turn := atan2(side.x, side.z)
		var tall := (0.85 if big else 0.5) * (0.8 + 0.4 * RiseFx.odd(n))
		FireRock.glass(root, [[Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, 0.5) * Basis.from_scale(Vector3(0.24, tall, 0.24)), side * 1.7), 0.0]], 0.6)
		if big:
			FlameFx.light(root, LAVA, [[side, 0.6, 1.1, 0.0], [-side, 0.45, 0.8, 0.05]], 0.55)
		FireRock.glass_bits(root, 3, Vector3(0, 0.2, 0), {"size": 0.12, "out": 2.0}))
	return true


func hit(root: Node3D, _rec: Dictionary, sc: float, _u, _src) -> void:
	var cuts := []
	for i in 4:
		var way := Basis(Vector3.RIGHT, 1.05) * Basis(Vector3.BACK, 0.75)
		cuts.append([Transform3D(way.scaled(Vector3.ONE * 0.85 * sc), Vector3(0.2 * (i - 1.5), 0.05 + 0.13 * (1.5 - i), 0.3) * sc), 0.02 * i, 1.0])
	SlashFx.cut(root, LAVA, 1.5, cuts, 0.32, {"body": 0.13})
	FireRock.glass_bits(root, 5, Vector3.ZERO, {"size": 0.12, "out": 2.4, "up": 2.6})


## Afterburn: the deck cools to black glass as she passes, split down the middle
## by a crack that keeps burning as long as the trail does.
func trail(zone, root: Node3D, _rec: Dictionary) -> bool:
	var length: float = zone.a.distance_to(zone.b) + 0.4
	var half: float = zone.width * 0.5
	var life := maxf(float(zone.time_left()), 0.3)
	var high := 0.75 if zone.duration > 5.0 else 0.5
	var bed := Vector2(half * 0.95, length * 0.5)
	var char_ := AbilityFx.sprite(Color.BLACK, 1.0, "smoke", Vector3(0, 0.025, 0))
	(char_.mesh as QuadMesh).size = bed * 2.3
	char_.rotation.x = -PI / 2.0
	var burnt: StandardMaterial3D = char_.material_override
	burnt.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	burnt.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	burnt.albedo_color = Color(0.04, 0.03, 0.05, 0.85)
	root.add_child(char_)
	# One long crack, and short ones off it to the edges.
	var n := maxi(roundi(length / 1.6), 1)
	var lines := []
	var splinters := []
	var tongues := []
	for i in n:
		var z0 := (float(i) / n - 0.5) * length
		var z1 := (float(i + 1) / n - 0.5) * length
		lines.append([Vector3(0, 0, z0), Vector3(0, 0, z1), 0.0])
		for s: float in [-1.0, 1.0]:
			var z := lerpf(z0, z1, 0.25 + 0.5 * RiseFx.odd(i * 5 + int(s)))
			lines.append([Vector3(0, 0, z), Vector3(s * half * 0.85, 0, z + 0.4 * (RiseFx.odd(i * 9 + int(s)) - 0.2)), 0.05])
			var tall := high * (0.7 + 0.6 * RiseFx.odd(i * 11 + int(s)))
			splinters.append([Transform3D(Basis(Vector3.UP, PI / 2.0 * s) * Basis(Vector3.RIGHT, 0.45) * Basis.from_scale(Vector3(0.22, tall, 0.22)), Vector3(s * half * 0.8, 0, z + 0.3)), 0.04])
			tongues.append([Vector3(s * half * 0.3, 0, z), 0.45, high * (1.0 + 0.6 * RiseFx.odd(i * 3 + int(s))), 0.05])
	FireRock.crack(root, lines, life, 0.2)
	FireRock.glass(root, splinters, life)
	var watch := Bed.new()
	watch.zone = zone
	watch.fire = FlameFx.light(root, LAVA, tongues, 60.0, bed)
	watch.fire.power = 0.02
	watch.tongues = tongues
	watch.bed = bed
	watch.burnt = burnt
	root.add_child(watch)
	return true


## She has poured into the crack (the model's own recall): it seals, and one
## last line of light rises off it.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	# Her crack is shut and its last glowing line hangs at her waist: it climbs on and goes out.
	StrandFx.up(root, StrandFx.strip([Vector3(-0.5, 0, 0), Vector3(-0.2, 0, 0.04), Vector3(0.1, 0, -0.04), Vector3(0.5, 0, 0)]), LAVA, [[Transform3D(Basis.from_scale(Vector3(1.1, 1, 1) * sc), Vector3(0, 0.92 * sc, 0)), 0.0, 0.12]], 0.7, {"climb": 1.6 * sc, "draw_time": 0.02, "swell": Vector2(1.0, 0.1)})
	RayFx.light(root, LAVA, [RayFx.column(Vector3.ZERO, 0.14 * sc, 5.0, 0.12)], 0.55, {"floor": 0.5 * sc})
	FireRock.embers(root, 16, 0.4 * sc, Vector3(0, 0.1, 0), {"gravity": Vector3(0, 0.6, 0), "life": 1.3, "speed": 1.6})
	FireRock.soot(root, PuffFx.ring(6, 0.35 * sc, 0.45 * sc, 0.8, 0.5), 0.8, 0.35)
	return true


## She has cooled where she stopped. The last cracks go dark, and she is glass.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	FireRock.crack(root, FireRock.star(7, 0.2 * sc, 1.2 * sc), FireRock.SETTLED, 0.14)
	MomentKit.later(root, FireRock.SETTLED, func() -> void:
		FireRock.glass(root, RiseFx.ring(8, 0.4 * sc, Vector3(0.3, 0.62, 0.3) * sc, 0.45), 1.0)
		FireRock.glass_bits(root, 18, Vector3(0, 0.45, 0) * sc, {"size": 0.22, "out": 2.4, "up": 3.0, "life": 1.1})
		FireRock.soot(root, PuffFx.ring(8, 0.5 * sc, 0.6 * sc, 1.0, 0.6), 0.9, 0.45)
		FireRock.embers(root, 8, 0.4 * sc))
	return true
