extends RefCounted
## What the Chimney Ghost brings out for her recall and her death (SkinProps).
## chimney: a crooked brick chimney, 0.8 m wide and 1.3 m high, open on top,
## standing at her place. soot: a heap to fall into. Grow both by scale.
const PARTS := {"chimney": [], "soot": []}

const BRICKS := ["8A5A44", "744638", "9C6A50", "5E3C36"]


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	match id:
		"chimney":
			_chimney(r, m)
		"soot":
			SkinProps._heap(r, SkinProps._paint("26222C"), 0.52, 0.2)
			SkinProps._heap(r, SkinProps._paint("3A3542"), 0.32, 0.3)
			for i in 9:
				var a := i * 2.4
				var far := 0.2 + 0.28 * SkinProps._dice(i)
				SkinProps._part(r, ChampionModel.sphere(0.016, 6), SkinProps._glow("FF8A2A", 1.6), Vector3(sin(a) * far, 0.27 - far * 0.42, cos(a) * far * 0.86))


static func _chimney(r: Node3D, m: ChampionModel) -> void:
	var rows := 9
	for j in rows:
		var y := 0.065 + j * 0.13
		var lean := _lean(y)
		for side in 4:
			# Two bricks to a side, shifted by half a brick every other course.
			for i in 2:
				var b := SkinProps._part(r, ChampionModel.box(0.36, 0.115, 0.11), SkinProps._paint(BRICKS[int(SkinProps._dice(j * 8 + side * 2 + i) * 3.99)]))
				var turn := Basis(Vector3.UP, side * PI / 2.0 + 0.03 * sin(j * 2.0))
				b.basis = turn
				b.position = lean + turn * Vector3(-0.225 + 0.375 * i + (0.075 if j % 2 == 0 else 0.0), 0, 0.34)
	# The dark inside, the crown, and her team's light round the rim.
	var tube := ChampionModel.cyl(0.3, 0.3, 1.2, 16)
	tube.cap_top = false
	tube.cap_bottom = false
	var dark := SkinProps._flat("0E0A0C")
	dark.cull_mode = BaseMaterial3D.CULL_DISABLED
	var inside := SkinProps._part(r, tube, dark, Vector3(0.02, 0.6, 0))
	inside.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var top := _lean(1.24)
	for side in 4:
		var turn := Basis(Vector3.UP, side * PI / 2.0)
		var cap := SkinProps._part(r, ChampionModel.box(0.86, 0.1, 0.16), SkinProps._paint("8E8790"))
		cap.basis = turn
		cap.position = top + turn * Vector3(0, 0, 0.35)
		var light := SkinProps._part(r, ChampionModel.box(0.8, 0.03, 0.02), m.mat_team)
		light.basis = turn
		light.position = top + turn * Vector3(0, 0, 0.436)


## How far the crooked stack has moved over at height `y`.
static func _lean(y: float) -> Vector3:
	return Vector3(0.05 * sin(y * 2.6), y, -0.03 * sin(y * 3.4))
