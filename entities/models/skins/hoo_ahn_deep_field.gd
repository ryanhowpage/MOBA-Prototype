extends "res://entities/models/hoo_ahn.gd"
## Deep Field, a Flagship skin for Hoo-Ahn: a backyard tent with a cardboard
## telescope, an observatory, and a mirror that sees the first star. All three
## forms share these pivots; what hangs on them changes, and so does how the
## body opens (_fold):
##   form 1  the tent's front flaps swing out like doors and its two sides
##           fall away from the ridge
##   form 2  the copper dome splits down the middle and slides apart
##   form 3  six petals of gold mirrors open into a flower behind the barrel
## _front_l/_front_r, _side_l/_side_r and _rear_l/_rear_r carry those parts.

## Form 2's big and small gear on the left flank, and the same on the right.
## They turn about X and mesh (_gears[1] turns 1.6 times as fast, the other way).
var _gears: Array[Node3D] = []
## Form 3's little white star at the back of the barrel. Scale 0.05 is out.
var _star: Node3D

const DOME := Vector3(0, 0.285, 0)
const GEARS := [Vector3(0.52, 0.06, -0.20), Vector3(0.52, 0.155, 0.045)]
## Where the flower stands, and each petal in it: which way it points (radians
## from straight up) and how far forward it sits.
const FLOWER := Vector3(0, 0.70, -0.04)
const PETALS := {"front": [2.06, 0.05], "side": [1.26, -0.03], "rear": [0.44, 0.02]}
## The middle of each closed petal, left side, and which way it faces.
const BUD := {"front": [Vector3(0.33, 0.66, 0.48), Vector3(0.52, 0.42, 0.74)],
	"side": [Vector3(0.52, 0.62, 0.0), Vector3(0.90, 0.42, 0.0)],
	"rear": [Vector3(0.33, 0.66, -0.48), Vector3(0.52, 0.42, -0.74)]}
## The lamp hangs closer in: none of these fronts reach as far as the prow.
const LAMP_IN := [Vector3(0.27, 0.24, 0.50), Vector3(0.31, 0.26, 0.44), Vector3(0.27, 0.32, 0.53)]


func _build() -> void:
	super()
	for s: float in [1.0, -1.0]:
		for at: Vector3 in GEARS:
			_gears.append(pivot(at * Vector3(s, 1, 1), _hull))
	_star = pivot(Vector3(0, 0, 0.42), _cradle)
	acts_recall = true


func _fold(k: float) -> void:
	super(k)
	var wide := _stage(k, 0.03, 0.58)
	_lamp.position = (LAMP_IN[form - 1] as Vector3).lerp(LAMP_OUT, _stage(k, 0.0, 0.45))
	for s: float in [1.0, -1.0]:
		var side := Vector3(s, 1, 1)
		var parts := {"front": [_front_l if s > 0.0 else _front_r, PLATE_AT * side, _mount.position],
			"side": [_side_l if s > 0.0 else _side_r, SIDE_AT * side, Vector3.ZERO],
			"rear": [_rear_l if s > 0.0 else _rear_r, REAR_AT * side, Vector3.ZERO]}
		for id: String in parts:
			var rest: Vector3 = parts[id][1]
			var to: Transform3D
			match form:
				1:
					match id:
						"front":
							to = _swung(rest, Vector3(0.56 * s, 0.33, 0.60), Basis(Vector3.UP, 2.0 * s * wide))
						"side":
							to = _swung(rest, rest, Basis(Vector3.BACK, -1.05 * s * _stage(k, 0.10, 0.6)))
						"rear":
							to = _swung(rest, Vector3(0.56 * s, 0.33, -0.56), Basis(Vector3.UP, -2.1 * s * wide))
				2:
					# The front and rear shutters slide in behind the big halves.
					to = _swung(rest, DOME, Basis(Vector3.BACK, -s * wide * (0.78 if id == "side" else 0.90)))
				_:
					to = _petal(id, s, rest, _stage(k, 0.0, 0.7))
			to.origin -= parts[id][2]
			(parts[id][0] as Node3D).transform = to
	for i in _gears.size():
		_gears[i].rotation.x = (1.0 if i % 2 == 0 else -1.6) * 2.4 * ease01(k) + (0.0 if i % 2 == 0 else 0.2)
	_star.scale = Vector3.ONE * lerpf(0.05, 1.0, _stage(k, 0.45, 0.85))


## A part at `rest` after a turn round `hinge`.
static func _swung(rest: Vector3, hinge: Vector3, turn: Basis) -> Transform3D:
	return Transform3D(turn, hinge + turn * (rest - hinge))


## Form 3: petal `id` between the closed bud (0) and the open flower (1).
static func _petal(id: String, s: float, rest: Vector3, k: float) -> Transform3D:
	var side := Vector3(s, 1, 1)
	var from := _frame((BUD[id][0] as Vector3) * side, (BUD[id][1] as Vector3).normalized() * side, Vector3.UP)
	var way: float = PETALS[id][0]
	var out := Vector3(sin(way) * s, cos(way), 0)
	var to := _frame(FLOWER + out * 0.47 + Vector3(0, 0, PETALS[id][1]), (Vector3.BACK - out * 0.42).normalized(), out)
	var turn := Basis(Quaternion(from.basis).slerp(Quaternion(to.basis), k))
	# Out first, then round, so no petal passes through another.
	var mid := from.origin.lerp(to.origin, k) + Vector3(0.22 * s, 0.12, 0) * sin(PI * k)
	return Transform3D(turn, mid) * from.affine_inverse() * Transform3D(Basis.IDENTITY, rest)


static func _frame(at: Vector3, face: Vector3, up: Vector3) -> Transform3D:
	var right := up.cross(face).normalized()
	return Transform3D(Basis(right, face.cross(right), face), at)
