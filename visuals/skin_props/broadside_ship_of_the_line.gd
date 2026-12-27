extends RefCounted
## What Ship Of The Line brings out (SkinProps). wake: a low ring of water with
## foam round her feet, 1.8 m wide, with a small bow wave in front. spyglass:
## the brass glass she looks home through. hat: the hat that floats on after
## she has gone under; it looks like the one of the form she wears.

## bow is the wave in front, its pivot on the floor 0.72 m ahead: scale.y 0.3
## is still water, 1 full sail. tube is the spyglass's front half, its pivot
## where it leaves the back half: z -0.13 is shut, 0 drawn out (how it starts).
## The whole "spyglass" prop has its eyepiece at its own origin and looks along
## +Z: put it at the visor. "hat" stands on the floor at the model's feet, 0.03 m
## under water: move it as a whole to bob and turn.
const PARTS := {"wake": ["bow"], "spyglass": ["tube"], "hat": []}
const REACH := 0.9
const FOAM := "EFFBF4"
const WATER := "4FA79C"


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	match id:
		"wake":
			_wake(r)
		"spyglass":
			_spyglass(r, m)
		"hat":
			_paper(_holder(r, m, 1), m)
			_bicorne(_holder(r, m, 2), m, "3A2A24", false)
			_bicorne(_holder(r, m, 3), m, "7A2F2A", true)


static func _wake(r: Node3D) -> void:
	# Two swells, one inside the other, in three arcs each, foam on the crests.
	for i in 2:
		var out := REACH * (1.0 - 0.36 * i)
		var tall := 0.09 - 0.03 * i
		for arc in 3:
			var swell := func(u: float, v: float) -> Vector3:
				var a := (u + 2.0 * arc) * PI / 3.0
				var reach := out - 0.20 * (1.0 - v) + 0.014 * sin(a * 9.0 + i)
				return Vector3(sin(a) * reach, 0.012 + tall * sin(v * PI) * (0.75 + 0.25 * sin(a * 5.0 + 2.0 * i)), cos(a) * reach)
			_wet(SkinProps._part(r, SkinProps._sheet(swell, 0.0, 1.0), SkinProps._ghost(WATER, 0.34)))
			var foam := func(u: float, v: float) -> Vector3:
				var a := (u + 2.0 * arc) * PI / 3.0
				return swell.call(u, 0.46 + (0.06 + 0.07 * absf(sin(a * 6.0 + 2.0 * i))) * v) + Vector3(0, 0.008, 0)
			_wet(SkinProps._part(r, SkinProps._sheet(foam, 0.0, 1.0), SkinProps._ghost(FOAM, 0.6)))
	for i in 18:
		var a := TAU * i / 18.0 + 0.4 * SkinProps._dice(i)
		var out := REACH * (0.90 + 0.10 * SkinProps._dice(i + 5))
		_wet(SkinProps._part(r, ChampionModel.sphere(0.022 + 0.02 * SkinProps._dice(i + 9), 8), SkinProps._ghost(FOAM, 0.8), Vector3(sin(a) * out, 0.05, cos(a) * out), Vector3.ZERO, Vector3(1.4, 0.6, 1.4)))
	var bow := SkinProps._pivot(r, "bow", Vector3(0, 0, 0.72))
	for s: float in [-1.0, 1.0]:
		var curl := func(u: float, v: float) -> Vector3:
			var t := (u + 1.0) * 0.5
			var high := 0.20 * (1.0 - t) * (0.35 + 0.65 * smoothstep(0.0, 0.18, t)) + 0.04
			return Vector3(s * (0.02 + 0.52 * t + 0.10 * sin(v * 2.4)), high * sin(v * 2.0), 0.14 - 0.55 * t * t + 0.05 * v)
		_wet(SkinProps._part(bow, SkinProps._sheet(curl, 0.0, 1.0), SkinProps._ghost(WATER, 0.5)))
		var lip := func(u: float, v: float) -> Vector3:
			return curl.call(u, 0.82 + 0.18 * v) + Vector3(0, 0.006, 0.006)
		_wet(SkinProps._part(bow, SkinProps._sheet(lip, 0.0, 1.0), SkinProps._ghost(FOAM, 0.85)))


static func _wet(mi: MeshInstance3D) -> void:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _spyglass(r: Node3D, m: ChampionModel) -> void:
	var brass := SkinProps._paint("EDB74A", true)
	var wood := SkinProps._paint("6E4527")
	var on := Vector3(90, 0, 0)
	SkinProps._part(r, ChampionModel.cyl(0.026, 0.020, 0.03, 12), brass, Vector3(0, 0, 0.015), on)
	SkinProps._part(r, ChampionModel.cyl(0.026, 0.026, 0.17, 12), brass, Vector3(0, 0, 0.11), on)
	var tube := SkinProps._pivot(r, "tube", Vector3(0, 0, 0.18))
	SkinProps._part(tube, ChampionModel.cyl(0.036, 0.034, 0.17, 12), wood, Vector3(0, 0, 0.085), on)
	SkinProps._part(tube, ChampionModel.cyl(0.041, 0.041, 0.02, 12), brass, Vector3(0, 0, 0.005), on)
	SkinProps._part(tube, ChampionModel.cyl(0.044, 0.041, 0.03, 12), brass, Vector3(0, 0, 0.18), on)
	SkinProps._part(tube, ChampionModel.cyl(0.034, 0.034, 0.006, 12), m.mat_team, Vector3(0, 0, 0.196), on)


## One form's hat, shown only while she wears that form (props are built once,
## before the form changes).
static func _holder(r: Node3D, m: ChampionModel, form: int) -> Node3D:
	var at := SkinProps._pivot(r, "form_%d" % form, Vector3(0, -0.03, 0.05))
	at.visible = form == 1
	r.visibility_changed.connect(func() -> void: at.visible = m.form == form)
	return at


static func _cloth(hex: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.roughness = 0.8
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func _paper(r: Node3D, m: ChampionModel) -> void:
	for s: float in [-1.0, 1.0]:
		var side := func(u: float, v: float) -> Vector3:
			var peak := lerpf(0.33, 0.05, pow(absf(u), 1.15))
			var out := 0.176 * (1.0 - pow(absf(u) * 0.97, 2.4)) + 0.004
			return Vector3(u * 0.30, lerpf(0.0, peak, v), s * lerpf(out, 0.004, pow(v, 1.15)))
		SkinProps._part(r, SkinProps._sheet(side, 0.0, 1.0), _cloth("F7F1E1"))
		var brim := func(u: float, v: float) -> Vector3:
			return side.call(u, 0.0) * Vector3(1.03, 1, 1.05) + Vector3(0, 0.08 * v, s * 0.010)
		SkinProps._part(r, SkinProps._sheet(brim, 0.0, 1.0), _cloth("E0D6BC"))
	SkinProps._part(r, ChampionModel.cyl(0.034, 0.034, 0.016, 12), m.mat_team, Vector3(0.09, 0.10, 0.155), Vector3(66, 8, 0))


static func _bicorne(r: Node3D, m: ChampionModel, felt: String, gilded: bool) -> void:
	var gold := SkinProps._paint("EDB74A", true)
	for s: float in [-1.0, 1.0]:
		var flap := func(u: float, v: float) -> Vector3:
			var a := absf(u)
			var high := lerpf(0.30, 0.02, smoothstep(0.0, 0.85, a)) + 0.03 * a * a
			return Vector3(u * 0.345, -0.01 + high * v, s * (0.148 * (1.0 - pow(a * 0.96, 2.1)) + 0.016 * v * v))
		SkinProps._part(r, SkinProps._sheet(flap, 0.0, 1.0), _cloth(felt))
		var braid := func(u: float, v: float) -> Vector3:
			return flap.call(u, 1.0) + Vector3(0, 0.022 * (v - 0.4), s * 0.006)
		SkinProps._part(r, SkinProps._sheet(braid, 0.0, 1.0), _cloth("EDB74A"))
		SkinProps._part(r, ChampionModel.sphere(0.018, 8), gold, Vector3(0.34 * s, 0.03, 0.0))
		if gilded:
			SkinProps._part(r, ChampionModel.cyl(0.018, 0.024, 0.05, 6), SkinProps._glow("FFD98A", 1.6), Vector3(0.345 * s, -0.01, 0.0))
	SkinProps._part(r, ChampionModel.sphere(0.12, 14), _cloth(felt), Vector3(0, 0.04, 0), Vector3.ZERO, Vector3(1, 1.1, 1))
	SkinProps._part(r, ChampionModel.cyl(0.045, 0.045, 0.02, 14), gold, Vector3(0.09, 0.16, 0.158), Vector3(90, 0, 0))
	SkinProps._part(r, ChampionModel.cyl(0.026, 0.026, 0.03, 12), m.mat_team, Vector3(0.09, 0.16, 0.162), Vector3(90, 0, 0))
