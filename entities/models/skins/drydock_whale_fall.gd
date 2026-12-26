extends "res://entities/models/drydock.gd"
## Whale Fall, a skin for Drydock: a whale's skull is the cockpit roof, its ribs
## are the gantry, coral grew where the spools were, and a few glowing fish
## still live there.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

const FISH := 4

var _skull: Node3D  ## The skull, at the back of its neck. rotation.x nods it (negative looks up).
var _jaw: Node3D  ## The two long jawbones, at their hinge. rotation.x opens the mouth (positive).
## The rib cages, hinged along the spine. rotation.y opens one (left: negative,
## right: positive).
var _ribs_l: Node3D
var _ribs_r: Node3D
## Glowing fish, in the model's own space, each facing +Z. fish_place() is
## where one swims on its lap round him.
var _fish: Array[Node3D] = []


func _build() -> void:
	super()
	_skull = pivot(Vector3(0, 0.98, -0.30), torso)
	_jaw = pivot(Vector3(0, 0.92, -0.12), torso)
	_ribs_l = pivot(Vector3(0.10, 0.40, -0.40), torso)
	_ribs_r = pivot(Vector3(-0.10, 0.40, -0.40), torso)
	for i in FISH:
		var f := pivot(Vector3.ZERO)
		f.transform = fish_place(i, 0.0)
		_fish.append(f)


## Fish `i` at `clock` seconds: a slow lap at its own height.
static func fish_place(i: int, clock: float) -> Transform3D:
	var a := TAU * i / FISH + clock * (0.42 + 0.05 * i)
	var far := 0.84 + 0.06 * sin(clock * 0.7 + i * 2.0)
	var at := Vector3(sin(a) * far, [1.95, 1.15, 2.2, 0.85][i] + 0.07 * sin(clock * 1.3 + i), cos(a) * far)
	return Transform3D(Basis(Vector3.UP, a + PI * 0.5), at)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var live := 1.0 - smoothstep(0.0, 0.5, death_t) if dying else 1.0
	for i in FISH:
		_fish[i].transform = fish_place(i, time)
		_fish[i].rotation.y += 0.22 * sin(time * 7.0 + i * 1.7)
		_fish[i].scale = Vector3.ONE * maxf(live, 0.001)
	_skull.rotation = Vector3(0.6 * head.rotation.x + 0.02 * sin(time * 1.0), 0.7 * head.rotation.y, 0.5 * head.rotation.z)
	_jaw.rotation.x = (0.04 + 0.03 * sin(time * 1.0) + 0.22 * cast_pulse + 0.10 * attack_kick) * live
	var breath := 0.03 * sin(time * 1.0) + 0.12 * cast_pulse
	_ribs_l.rotation.y = -breath * live
	_ribs_r.rotation.y = breath * live
