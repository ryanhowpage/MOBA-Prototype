extends RefCounted
## What Storm Caller brings out for their recall and death (SkinProps):
##   kite  a diamond kite flying 2.3 m up, its string down to where a hand can
##         hold it (the prop's own foot), and a tail. Its pivot "key" is the key
##         hung on the string; slide it along the string.
##   key   the old iron key alone, 0.2 m long, lying along X at its own middle.

const PARTS := {"kite": ["sail", "key"], "key": []}


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	match id:
		"kite":
			# The string runs from the hand's height (1.0 m) up to the kite.
			var low := Vector3(0, 1.0, 0.2)
			var high := Vector3(0.0, 2.3, -0.25)
			var way := high - low
			var line := SkinProps._part(r, ChampionModel.cyl(0.006, 0.006, way.length(), 5), SkinProps._flat("F4EFFF"), (low + high) * 0.5)
			line.rotation.x = atan2(way.z, way.y)
			var sail := SkinProps._pivot(r, "sail", high)
			sail.rotation_degrees.x = 38.0
			var paint := [SkinProps._paint("F6B93A"), SkinProps._paint("5E63C8")]
			for i in 4:
				var x: float = [1.0, -1.0, -1.0, 1.0][i]
				var y: float = [1.0, 1.0, -1.0, -1.0][i]
				var tall := 0.24 if y > 0.0 else 0.42
				var pts := [[0.0, 0.0], [0.27 * x, 0.0], [0.0, tall * y]]
				if x * y < 0.0:
					pts.reverse()
				SkinProps._part(sail, SkinProps._slab(pts, 1.0, 0.012), paint[i % 2])
			SkinProps._part(sail, ChampionModel.box(0.56, 0.022, 0.026), m.mat_team)
			SkinProps._part(sail, ChampionModel.box(0.022, 0.68, 0.026), m.mat_team, Vector3(0, -0.09, 0))
			for i in 4:
				var y := -0.50 - 0.11 * i
				SkinProps._part(sail, ChampionModel.box(0.008, 0.11, 0.008), SkinProps._flat("F4EFFF"), Vector3(0.02 * sin(i * 1.7), y, 0), Vector3(0, 0, 14 * cos(i * 1.7)))
				for s in [-1.0, 1.0]:
					SkinProps._part(sail, ChampionModel.prism(0.07, 0.06, 0.012), paint[i % 2], Vector3(0.03 * s + 0.02 * sin(i * 1.7), y - 0.05, 0), Vector3(0, 0, -90 * s))
			var key := SkinProps._pivot(r, "key", low + way * 0.42)
			_key(key, Vector3(90, 0, 90), Vector3(0, -0.10, 0))
		"key":
			_key(r, Vector3(90, 0, 0), Vector3(0, 0.02, 0))


## An iron key: bow, shank and two teeth.
static func _key(at: Node3D, turn: Vector3, pos: Vector3) -> void:
	var iron := SkinProps._paint("7A7488", true)
	var k := SkinProps._pivot(at, "iron", pos)
	k.rotation_degrees = turn - Vector3(90, 0, 0)
	SkinProps._part(k, ChampionModel.torus(0.026, 0.042, 14), iron, Vector3(-0.07, 0, 0), Vector3(90, 0, 0))
	SkinProps._part(k, ChampionModel.cyl(0.010, 0.010, 0.13, 8), iron, Vector3(0.03, 0, 0), Vector3(0, 0, 90))
	SkinProps._part(k, ChampionModel.cyl(0.016, 0.016, 0.02, 8), iron, Vector3(-0.02, 0, 0), Vector3(0, 0, 90))
	SkinProps._part(k, ChampionModel.box(0.016, 0.045, 0.012), iron, Vector3(0.085, -0.028, 0))
	SkinProps._part(k, ChampionModel.box(0.016, 0.034, 0.012), iron, Vector3(0.055, -0.022, 0))
