extends RefCounted
## What the Wild Hunt brings out for his recall and his death (SkinProps).
## horn: his hunting horn, 0.4 m, round its middle: the mouthpiece points to
## +X, the bell up and to -X. wolves: two pale wolves, 0.5 m high, 0.8 m from
## the middle. Each is on a pivot in the middle of the ring: turn y to run it
## round. Its legs keep time with the turn and stand when it stops.
const PARTS := {"horn": [], "wolves": ["a", "b"]}
const Shapes := preload("res://visuals/fx_kits/skins/oaths_crowds.gd")


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	match id:
		"horn":
			_horn(r, m)
		"wolves":
			for i in 2:
				var at := SkinProps._pivot(r, "ab"[i], Vector3.ZERO)
				at.rotation.y = PI * i
				var w := Shapes.Lap.new()
				w.mesh = Shapes.wolf()
				w.material_override = Shapes.wolf_mat()
				w.material_override.set_shader_parameter("gait", 0.0)
				w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				w.custom_aabb = AABB(Vector3(-0.5, -0.3, -1.4), Vector3(1.0, 1.9, 2.6))
				w.position = Vector3(w.r, 0, 0)
				w.basis = Basis(Vector3.UP, PI).scaled(Vector3.ONE * w.size)
				at.add_child(w)


static func _horn(r: Node3D, m: ChampionModel) -> void:
	var pts := []
	var fat := []
	for i in 9:
		var u := i / 8.0
		pts.append(_along(u))
		var w := 0.011 + 0.045 * u * u
		fat.append(Vector2(w, w))
	SkinProps._part(r, PropFx.made("oc_horn", func(st: SurfaceTool) -> void: LightBeasts._tube(st, pts, fat, Color.WHITE, 10)), SkinProps._paint("E3D3AE"))
	for u: float in [0.28, 0.62, 0.97]:
		var way := (_along(u + 0.03) - _along(u - 0.03)).normalized()
		var w := 0.011 + 0.045 * u * u
		var ring := SkinProps._part(r, ChampionModel.torus(w * 0.95, w + 0.011, 16), m.mat_team, _along(u))
		ring.basis = Basis(Quaternion(Vector3.UP, way))
	var tip := SkinProps._part(r, ChampionModel.cyl(0.019, 0.011, 0.035, 10), SkinProps._paint("C79A48", true), _along(0.0))
	tip.basis = Basis(Quaternion(Vector3.UP, (_along(0.0) - _along(0.06)).normalized()))


static func _along(u: float) -> Vector3:
	return Vector3(0.18, 0.05, 0).bezier_interpolate(Vector3(0.08, -0.10, 0), Vector3(-0.12, -0.10, 0), Vector3(-0.17, 0.12, 0), u)
