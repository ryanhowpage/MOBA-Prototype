extends "res://entities/models/retrograde.gd"
## Rewound (Flagship), a skin for Retrograde: pivots of its own, the same in
## every form. The mesh hangs on them
## (tools/voyager_meshes/skins/retrograde_rewound.py). Both rings are the
## default's: `_halo` behind his back, `_band` round the planet.

## Where each loose piece of armor drifts to from its home, and how it turns
## there: left shoulder, right shoulder, left breastplate, right breastplate,
## left thigh, right thigh.
const DRIFT := [
	[Vector3(0.09, 0.07, 0.01), Vector3(0.1, 0.2, -0.35)],
	[Vector3(-0.09, 0.06, 0.02), Vector3(0.2, -0.2, 0.3)],
	[Vector3(0.08, 0.02, 0.07), Vector3(-0.12, 0.3, -0.1)],
	[Vector3(-0.08, 0.01, 0.08), Vector3(0.1, -0.3, 0.12)],
	[Vector3(0.09, -0.01, 0.03), Vector3(0.0, 0.2, 0.18)],
	[Vector3(-0.09, 0.0, 0.03), Vector3(0.1, -0.2, -0.18)],
]
## How far out they hang in each form (0 home, 1 drifted). In form 1 those
## that are left hang loose; the others are gone.
const LOOSE := [0.0, 0.16, 0.85, 0.0]

## The six pieces, in DRIFT's order. `_bit_home` is where each belongs.
var _bits: Array[Node3D] = []
var _bit_home: Array[Vector3] = []
## The lower half of each coat tail. rotation.x swings it back (positive).
var _tail_l2: Node3D
var _tail_r2: Node3D


func _build() -> void:
	super()
	for at: Array in [[arm_l, Vector3(0.05, 0.02, 0)], [arm_r, Vector3(-0.05, 0.02, 0)],
			[torso, Vector3(0.10, 0.43, 0.11)], [torso, Vector3(-0.10, 0.43, 0.11)],
			[leg_l, Vector3(0.05, -0.19, 0.03)], [leg_r, Vector3(-0.05, -0.19, 0.03)]]:
		_bits.append(pivot(at[1], at[0]))
		_bit_home.append(at[1])
	_tail_l2 = pivot(Vector3(0.03, -0.30, -0.10), _tail_l)
	_tail_r2 = pivot(Vector3(-0.03, -0.30, -0.10), _tail_r)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	hang_loose(LOOSE[clampi(form, 1, 3)])


## Puts every piece `out` of the way from home (0) to its drifted place (1).
func hang_loose(out: float) -> void:
	for i in 6:
		var bob := 0.012 * sin(time * 1.1 + i * 1.7) * out
		_bits[i].position = _bit_home[i] + DRIFT[i][0] * out + Vector3(0, bob, 0)
		_bits[i].rotation = DRIFT[i][1] * out
