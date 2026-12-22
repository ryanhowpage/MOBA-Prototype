class_name GunShots
extends RefCounted
## Which Voyager guns show their shot traveling inside them, and when. Ryan,
## December 21: every gun with vents, rails, coils or other open sections shows
## the light run through them, back to muzzle, on basic attacks and on the
## damaging abilities fired from that gun. GunCharge draws it; this table says
## where. ChampionModel calls the static functions, so a model script needs no
## code of its own. Presentation only: nothing here touches damage or timing.
##
## A row is {"guns": [gun, ...], "casts": {key: [power, lead]}}. A gun holds
## GunCharge's options plus "node", the name of the model script's variable for
## the gun ("_gun"), so the light follows every pose. "exit" is how long the
## shot itself takes from the Voyager's middle to the muzzle. In "casts",
## `power` is 1 for a basic attack and more for a bigger shot, and `lead` is
## the seconds from the cast to the moment the pose kicks. Keys that fire
## nothing from the gun (Vesper's mine) are left out on purpose. "dim" lowers
## the steady glow of the gun's own lit parts, {material variable: share kept},
## so the light that travels stands out from them.
## "attack" is how many of the guns one basic attack lights (1 when left out;
## 0 for a weapon that only an ability fires). "at" picks one gun when the
## model script keeps them in an array.
## Beepis's own script drives its laser (entities/models/beepis.gd), because
## Charged Slug and Courier's Rhythm change it.
const ROWS := {
	# Six coils between two rails: each coil flares as the round passes it.
	"vesper": {
		"guns": [{"node": "_gun", "path": [Vector3(0, 0, 0.84), Vector3(0, 0, 1.94)],
			"openings": [Vector3(0, 0, 0.956), Vector3(0, 0, 1.098), Vector3(0, 0, 1.24), Vector3(0, 0, 1.382),
				Vector3(0, 0, 1.524), Vector3(0, 0, 1.666), Vector3(0, 0, 1.845)],
			"color": Color("FF4FB0"), "shot": "slug", "radius": 0.05, "exit": 0.07}],
		"dim": {"_charge_mat": 0.22},
		"casts": {"Q": [1.7, 0.05], "R": [2.3, 0.11]},
	},
	# A beaded glass barrel in a brass cage: the light fills the glass.
	"photon": {
		"guns": [{"node": "_rifle", "path": [Vector3(0, 0.02, 0.3), Vector3(0, 0.02, 0.93)],
			"openings": [Vector3(0, 0.02, 0.388), Vector3(0, 0.02, 0.557), Vector3(0, 0.02, 0.721)],
			"color": Color("FFE66B"), "shot": "beam", "radius": 0.055, "exit": 0.05}],
		"dim": {"_barrel_mat": 0.35},
		"casts": {"R": [2.4, 0.8]},
	},
	# Two machine pistols, the hot barrel open between the shroud's rings:
	# the Right gun, then the Left.
	"strafe": {
		"guns": [
			{"node": "_gun_r", "path": [Vector3(0, -0.27, 0.062), Vector3(0, -0.425, 0.062)],
				"openings": [Vector3(0, -0.321, 0.062), Vector3(0, -0.352, 0.062)],
				"color": Color(1.0, 0.5, 0.18), "shot": "slug", "radius": 0.032, "exit": 0.03},
			{"node": "_gun_l", "path": [Vector3(0, -0.27, 0.062), Vector3(0, -0.425, 0.062)],
				"openings": [Vector3(0, -0.321, 0.062), Vector3(0, -0.352, 0.062)],
				"color": Color(0.6, 0.92, 1.0), "shot": "slug", "radius": 0.032, "exit": 0.03},
		],
		"casts": {"E": [1.6, 0.06]},
	},
	# Twin pistols, the accelerator tube open between three hoops. The right
	# one fires; both do for Lead Shot and while Causality Loop replays.
	"tachyon": {
		"guns": [
			{"node": "_guns", "at": 0, "path": [Vector3(0, -0.006, 0.235), Vector3(0, -0.006, 0.575), Vector3(0, 0.046, 0.6), Vector3(0, 0.046, 0.65)],
				"openings": [Vector3(0, -0.006, 0.29), Vector3(0, -0.006, 0.41), Vector3(0, -0.006, 0.53)],
				"color": Color("FFD540"), "shot": "plasma", "radius": 0.022, "exit": 0.04},
			{"node": "_guns", "at": 1, "path": [Vector3(0, -0.006, 0.235), Vector3(0, -0.006, 0.575), Vector3(0, 0.046, 0.6), Vector3(0, 0.046, 0.65)],
				"openings": [Vector3(0, -0.006, 0.29), Vector3(0, -0.006, 0.41), Vector3(0, -0.006, 0.53)],
				"color": Color("FFD540"), "shot": "plasma", "radius": 0.022, "exit": 0.04},
		],
		"attack": 1,
		"casts": {"W": [1.8, 0.05]},
	},
	# A ribbed fore-end: the light shows between the ribs.
	"vela": {
		"guns": [{"node": "_rifle", "path": [Vector3(0, 0.018, 0.3), Vector3(0, 0.018, 0.93)],
			"openings": [Vector3(0, 0.018, 0.371), Vector3(0, 0.018, 0.423), Vector3(0, 0.018, 0.475), Vector3(0, 0.018, 0.527),
				Vector3(0, 0.018, 0.579)],
			"color": Color("A6E4FF"), "shot": "beam", "radius": 0.034, "exit": 0.05}],
		"casts": {"Q": [1.8, 0.05]},
	},
	# A laser designator: coolant windows down the side, into the lens drum.
	"payload": {
		"guns": [{"node": "_rifle", "path": [Vector3(0, -0.15, 0.082), Vector3(0, -0.46, 0.062)],
			"openings": [Vector3(0, -0.19, 0.08), Vector3(0, -0.24, 0.077), Vector3(0, -0.29, 0.073), Vector3(0, -0.36, 0.068)],
			"color": Color("FF3B30"), "shot": "beam", "radius": 0.05, "exit": 0.04}],
		"casts": {"Q": [1.5, 0.4], "R": [2.2, 0.5]},
	},
	# A hook launcher: three charge coils between its rails.
	"goobler": {
		"guns": [{"node": "_launcher", "path": [Vector3(0, 0.05, 0.1), Vector3(0, -0.25, 0.1)],
			"openings": [Vector3(0, 0.02, 0.1), Vector3(0, -0.05, 0.1), Vector3(0, -0.12, 0.1)],
			"color": Color("FFD34D"), "shot": "slug", "radius": 0.055, "exit": 0.04}],
		"dim": {"_coil_mat": 0.3},
		"casts": {"Q": [1.6, 0.07]},
	},
	# A rivet driver: the arc runs up the grooves between the barrel's fins.
	"truss": {
		"guns": [{"node": "_driver", "path": [Vector3(0.062, -0.18, 0.33), Vector3(0.062, -0.18, 0.52)],
			"openings": [Vector3(0.062, -0.18, 0.37), Vector3(0.062, -0.18, 0.399), Vector3(0.062, -0.18, 0.427), Vector3(0.062, -0.18, 0.455)],
			"color": Color("60E8BE"), "shot": "plasma", "radius": 0.058, "exit": 0.05}],
		"casts": {},
	},
	# A bolt gun: past the six rivets of its drum and out of the spark guard.
	# The basic attack is a weld by hand, so only the bolt lights it.
	"drydock": {
		"guns": [{"node": "hand_r", "path": [Vector3(0, -0.12, 0), Vector3(0, -0.3, 0)],
			"openings": [Vector3(0, -0.178, 0), Vector3(0, -0.225, 0), Vector3(0, -0.265, 0)],
			"color": Color("FFE93A"), "shot": "slug", "radius": 0.045, "exit": 0.04}],
		"attack": 0,
		"casts": {"Q": [1.6, 0.05]},
	},
}


var _model: ChampionModel
var _guns: Array[GunCharge] = []
## What each GunCharge hangs from: a node on the model kept exactly where the
## gun is drawn. The sculpted mesh bends the elbows, so a gun in a hand is not
## quite where its own node says.
var _mounts: Array[Node3D] = []
var _nodes: Array[Node3D] = []
## The sculpted bone that draws each gun, or -1.
var _bones: PackedInt32Array = []
var _casts := {}
var _attacks := true
## [material, share kept, its own energy, the energy set here] per dimmed part.
var _dims: Array = []
## Set by attacked(), spent in the next update(): by then the model script
## knows which of its guns fired.
var _fire := false


## The gun light for model `m`, or null: no row, or a run without a display.
static func attach(m: ChampionModel, id: String) -> GunShots:
	if not ROWS.has(id) or not (GunCharge.force or DisplayServer.get_name() != "headless"):
		return null
	var row: Dictionary = ROWS[id]
	var out := GunShots.new()
	out._model = m
	out._casts = row.casts
	out._attacks = row.get("attack", 1) > 0
	for gun in row.guns:
		var held: Variant = m.get(gun.node)
		var node := (held[gun.at] if held is Array else held) as Node3D
		if node == null:
			push_warning("GunShots: %s has no gun node %s" % [id, gun.node])
			return null
		out._nodes.append(node)
		out._bones.append(_bone_of(m, node))
	for name in row.get("dim", {}):
		var mat := m.get(name) as StandardMaterial3D
		if mat != null:
			out._dims.append([mat, row.dim[name], mat.emission_energy_multiplier, -1.0])
	return out


## Makes the mounts and lights, on the first shot: never while the model is
## built, so a sculpted mesh's fingerprint doesn't see them.
func _make() -> void:
	if not _guns.is_empty():
		return
	for gun in ROWS[_model.voyager_id].guns:
		var mount := Node3D.new()
		mount.name = "GunMount%d" % _mounts.size()
		_model.add_child(mount)
		_mounts.append(mount)
		_guns.append(GunCharge.new(_model, mount, gun))
	_follow()


static func _bone_of(m: ChampionModel, node: Node3D) -> int:
	if m.sculpted != null:
		for i in m.sculpted.drivers.size():
			if m.sculpted.drivers[i] == node:
				return i
	return -1


## Where the muzzle of model `m`'s gun is now (world space), or null when it
## has no lit gun. With two guns, the first one that is lit.
static func muzzle(m: ChampionModel) -> Variant:
	var guns: Array = []
	if m.gun_shots != null:
		guns = m.gun_shots._guns
	elif m.get("_laser") is GunCharge:
		guns = [m.get("_laser")]
	for g: GunCharge in guns:
		if g.phase != GunCharge.IDLE and is_instance_valid(g.gun) and g.gun.is_inside_tree():
			return g.gun.global_transform * g.path[-1]
	return null


## Keeps the drawn shot `look` (a child of `shot`) hidden until it has passed
## the muzzle of the gun that fired it, so it comes out of the gun instead of
## through it. Only the drawing: the shot itself flies and lands as always.
static func hold(shot: Node3D, look: Node3D, shooter: Variant) -> void:
	if look == null or shooter == null or not is_instance_valid(shooter):
		return
	var m := shooter.get("model") as ChampionModel
	if m == null or (m.gun_shots == null and not m.get("_laser") is GunCharge):
		return
	var h := Hold.new()
	h.look = look
	h.model = m
	h.shooter = shooter
	look.visible = false
	shot.add_child(h)


class Hold extends Node:
	## Longest a shot stays hidden, whatever the pose does (seconds).
	const MOST := 0.12
	## How far past the muzzle its middle is when it shows (meters), so its
	## tail isn't drawn inside the gun.
	const CLEAR := 0.25
	## It shows at the muzzle's height and sinks (or rises) to its own flight
	## line in this time. Height only: the line it hits along never looks moved.
	const SETTLE := 0.1
	const MOST_LIFT := 0.6
	var look: Node3D
	var model: ChampionModel
	var shooter: Node3D
	var _age := 0.0
	var _muzzle: Variant = null
	var _rest := Vector3.ZERO
	var _lift := 0.0
	## Seconds since the shot showed; below 0 while it is hidden.
	var _shown := -1.0

	func _process(delta: float) -> void:
		if not is_instance_valid(look):
			queue_free()
			return
		_age += delta
		if _shown < 0.0:
			if _inside(delta):
				return
			look.visible = true
			_shown = 0.0
			_rest = look.position
			if _muzzle != null:
				_lift = clampf(_muzzle.y - look.global_position.y, -MOST_LIFT, MOST_LIFT)
		else:
			_shown += delta
		var left := maxf(1.0 - _shown / SETTLE, 0.0)
		look.position = _rest
		if left > 0.0:
			look.global_position.y += _lift * left
		else:
			queue_free()

	## True while the shot is still in the gun.
	func _inside(delta: float) -> bool:
		if _age >= MOST or not is_instance_valid(model) or not is_instance_valid(shooter):
			return false
		var at: Variant = GunShots.muzzle(model)
		if at == null:
			return _age <= delta  # the gun may light up later in this frame
		_muzzle = at
		var from := shooter.global_position
		var shot := get_parent() as Node3D
		return Game.flat_dist(from, shot.global_position) < Game.flat_dist(from, at) + CLEAR


## Drops the light at once (death).
func stop() -> void:
	_fire = false
	for g in _guns:
		g.stop()


func attacked() -> void:
	if not _attacks:
		return
	_make()
	_fire = true


func cast(key: String) -> void:
	if not _casts.has(key):
		return
	_make()
	var c: Array = _casts[key]
	for g in _guns:
		g.cast(c[0], c[1])


## Every frame, after the model is posed. `winding` is an attack winding up.
func update(delta: float, winding: bool) -> void:
	winding = winding and _attacks
	if winding:
		_make()
	_follow()
	if _fire:
		_fire = false
		for i in _firing(false):
			_guns[i].fire(1.0)
	var loading := _firing(true) if winding else []
	for i in _guns.size():
		_guns[i].update(delta, i in loading)
	if _model.dying:
		return
	for d in _dims:
		var mat: StandardMaterial3D = d[0]
		if mat.emission_energy_multiplier != d[3]:
			d[2] = mat.emission_energy_multiplier  # the model script set it anew
		mat.emission_energy_multiplier = d[2] * d[1]
		d[3] = mat.emission_energy_multiplier


func _follow() -> void:
	for i in _mounts.size():
		if _bones[i] >= 0:
			_mounts[i].transform = _model.sculpted.skeleton.get_bone_pose(_bones[i])
		else:
			_mounts[i].transform = BlendedBody.model_xform(_model, _nodes[i])


## Which guns the attack uses: the one winding up (`next`) or the one that just
## fired. Everyone with one gun uses it; twin guns ask the model script.
func _firing(next: bool) -> Array:
	if _guns.size() == 1:
		return [0]
	if _model.voyager_id == "strafe":
		if not next and _model.get("_last_both"):
			return [0, 1]
		return [0] if _model.get("_next_right" if next else "_last_right") else [1]
	if _model.voyager_id == "tachyon":
		var c := _model.get_parent()
		var loop: Variant = c.get("loop_time") if c != null else null
		return [0, 1] if loop != null and float(loop) > 0.0 else [1]
	return range(_guns.size())
