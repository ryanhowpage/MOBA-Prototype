extends RefCounted
## What Double Trouble brings out for her recall and her death (SkinProps).
## cards: five aces, 0.35 m tall, faces to +Z, the team's light on their backs.
## All five pivots are at the same point, where a hand would hold them, and
## start as a fan: turn z to spread them, move one to deal it. hat: her hat
## lying on the last card; `card` is the pivot of that ace, in its middle.
const PARTS := {"cards": ["a", "b", "c", "d", "e"], "hat": ["card"]}
const Shapes := preload("res://visuals/fx_kits/skins/oaths_crowds.gd")
const HAND := Vector3(0, 0.95, 0.5)
const TALL := 0.35


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	var paint := ShaderMaterial.new()
	paint.shader = PropFx.SHADER
	paint.set_shader_parameter("rough", 0.5)
	match id:
		"cards":
			for i in 5:
				var at := SkinProps._pivot(r, "abcde"[i], HAND + Vector3(0, 0, 0.012 * i))
				at.rotation.z = 0.6 - 0.3 * i
				_ace(at, m, paint, [2, 1, 3, 0, 2][i], Vector3(0, 0.23, 0))
		"hat":
			var at := SkinProps._pivot(r, "card", Vector3(0.06, 0.012, 0.13))
			at.rotation = Vector3(-PI / 2.0, 0, 0.35)
			_ace(at, m, paint, 2, Vector3.ZERO)
			var lie := func(mesh: Mesh, mat: Material) -> MeshInstance3D:
				return SkinProps._part(r, mesh, mat, Vector3(-0.02, 0.03, -0.06), Vector3(7, 20, -4), Vector3.ONE * 0.45)
			lie.call(Shapes.hat_band(), m.mat_team)
			# Gray felt that shows on the deck, and white like the one she wears in form 3.
			var gray: MeshInstance3D = lie.call(Shapes.hat(), paint)
			var white: MeshInstance3D = lie.call(Shapes.hat("FBF4E2"), paint)
			white.visible = false
			r.visibility_changed.connect(func() -> void:
				white.visible = m.form == 3
				gray.visible = not white.visible)


static func _ace(at: Node3D, m: ChampionModel, paint: Material, kind: int, pos: Vector3) -> void:
	SkinProps._part(at, Shapes.card_face(kind), paint, pos, Vector3.ZERO, Vector3.ONE * TALL)
	SkinProps._part(at, ChampionModel.box(0.2, 0.31, 0.004), m.mat_team, pos + Vector3(0, 0, -0.006))
