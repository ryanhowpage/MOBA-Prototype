extends RefCounted
## Deep Field's props (SkinProps), the same for all three forms. `sky` is a
## dome of small stars over Hoo-Ahn: turn `sky/wheel` about Y and it wheels, as
## the night sky does. `sky/guide` is the one star that answers, straight above;
## lower it by position.y. `light` is its beam down to the floor: grow it with
## scale.y (from the top, 0.01 to 1) and widen it with scale.x and scale.z.

const PARTS := {"sky": ["wheel", "guide"], "light": []}
const HIGH := 3.1


static func build(id: String, r: Node3D, _m: ChampionModel) -> void:
	if id == "light":
		r.position.y = HIGH
		SkinProps._part(r, ChampionModel.cyl(0.16, 0.62, HIGH, 20), SkinProps._ghost("FFF2D0", 0.16), Vector3(0, -HIGH * 0.5, 0))
		SkinProps._part(r, ChampionModel.cyl(0.05, 0.20, HIGH, 16), SkinProps._ghost("FFFBEF", 0.34), Vector3(0, -HIGH * 0.5, 0))
		return
	var white := SkinProps._glow("FFF8EC", 2.2)
	var gold := SkinProps._glow("FFD98A", 1.8)
	var violet := SkinProps._glow("C9A6FF", 1.8)
	var line := SkinProps._ghost("FFE6B0", 0.30)
	var wheel := SkinProps._pivot(r, "wheel", Vector3(0, 0.6, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var last := Vector3.ZERO
	for i in 34:
		# Rings of latitude round the point straight overhead.
		var tilt := 0.22 + 0.17 * float(i % 6) + rng.randf_range(-0.05, 0.05)
		var way := rng.randf() * TAU
		var at := Vector3(sin(tilt) * cos(way), cos(tilt), sin(tilt) * sin(way)) * (HIGH - 0.6) * Vector3(0.62, 1.0, 0.62)
		SkinProps._part(wheel, ChampionModel.sphere(rng.randf_range(0.018, 0.042), 6), [white, white, gold, violet][i % 4], at)
		# A few of them are joined, the way charts join them.
		if i % 5 in [1, 2] and last.distance_to(at) < 1.3:
			var mid := (last + at) * 0.5
			var bar := SkinProps._part(wheel, ChampionModel.box(0.008, 0.008, last.distance_to(at)), line, mid)
			bar.basis = Basis.looking_at(at - last, Vector3.UP if absf((at - last).normalized().y) < 0.95 else Vector3.RIGHT)
		last = at
	var guide := SkinProps._pivot(r, "guide", Vector3(0, HIGH, 0))
	SkinProps._part(guide, ChampionModel.sphere(0.075, 12), white)
	for a: float in [0.0, 90.0]:
		SkinProps._part(guide, ChampionModel.box(0.62, 0.018, 0.018), white, Vector3.ZERO, Vector3(0, a, 0))
	SkinProps._part(guide, ChampionModel.box(0.018, 0.50, 0.018), white)
