extends RefCounted
## Bone Shark's way out (SkinProps): a crack in the floor it dives through.

const PARTS := {"rift": []}
## Half the crack's outline, from one end to the other: [along, wide].
const EDGE := [[-0.45, 0.0], [-0.34, 0.07], [-0.25, 0.05], [-0.12, 0.17], [0.0, 0.13], [0.1, 0.21], [0.22, 0.11], [0.31, 0.12], [0.45, 0.0]]


static func build(_id: String, r: Node3D, _m: ChampionModel) -> void:
	for layer: Array in [[1.0, 0.006, SkinProps._glow("FFA030", 2.0)], [0.86, 0.009, SkinProps._flat("0A0706")]]:
		# One strip each side of the middle: the outline is not a convex one.
		for i in EDGE.size() - 1:
			var a: Array = EDGE[i]
			var b: Array = EDGE[i + 1]
			var back := 0.8
			SkinProps._part(r, SkinProps._slab([[a[1] * -back, a[0]], [a[1], a[0]], [b[1], b[0] + 0.004], [b[1] * -back, b[0] + 0.004]], layer[0], 0.006), layer[2], Vector3(0, layer[1], 0), Vector3(-90, 0, 0))
	# Broken floor stood up along the edges.
	var stone := SkinProps._paint("5A4A40")
	for i in 7:
		var e: Array = EDGE[1 + i]
		var s := 1.0 if i % 2 else -1.0
		SkinProps._part(r, SkinProps._gem(0.05 + 0.035 * SkinProps._dice(i), 5), stone, Vector3((e[1] + 0.05) * s, 0.02, -e[0]), Vector3(40 * SkinProps._dice(i + 3), 90 * SkinProps._dice(i), 25 * s), Vector3(1, 0.7, 1.3))
