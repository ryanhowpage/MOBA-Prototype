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
## the seconds from the cast to the moment the pose kicks. "radius" is half the
## width of the gap the light runs in, and "bore" half the muzzle's when that
## is narrower: the flying shot is as thick (tests/gun_aim_probe.gd checks
## where the barrels point). Keys that fire
## nothing from the gun (Vesper's mine) are left out on purpose. "dim" lowers
## the steady glow of the gun's own lit parts, {material variable: share kept},
## so the light that travels stands out from them.
## "turns" names the model script's two variables with the number of the gun
## that fires next and of the one that fired last, for guns that take turns.
## "flash" names the model script's own muzzle flashes: they shrink to the
## barrel's width.
## "attack" is how many of the guns one basic attack lights (1 when left out;
## 0 for a weapon that only an ability fires). "when" names the model script's
## variable that says the gun is in use, for a Voyager who also fights without it. "at" picks one gun when the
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
		"casts": {"Q": [1.7, 0.05], "R": [2.3, 0.05]},
	},
	# A coil cage behind a fat barrel. Only the Far half shoots.
	"gemini": {
		"guns": [{"node": "_launcher", "path": [Vector3(0, 0.172, 0.18), Vector3(0, 0.172, 0.412)],
			"openings": [Vector3(0, 0.172, 0.217), Vector3(0, 0.172, 0.251)],
			"color": Color("6FA8FF"), "shot": "plasma", "radius": 0.05, "bore": 0.046, "exit": 0.05}],
		"when": "_far",
		"casts": {"Q": [1.8, 0.05]},
	},
	# A beaded glass barrel in a brass cage: the light fills the glass.
	"photon": {
		"guns": [{"node": "_rifle", "path": [Vector3(0, 0.02, 0.3), Vector3(0, 0.02, 0.93)],
			"openings": [Vector3(0, 0.02, 0.388), Vector3(0, 0.02, 0.557), Vector3(0, 0.02, 0.721)],
			"color": Color("FFE66B"), "shot": "beam", "radius": 0.055, "exit": 0.05}],
		"dim": {"_barrel_mat": 0.35},
		"casts": {"R": [2.4, 0.8]},
	},
	# A light gun under each wing, open between the rings of its cooling
	# jacket. They take turns; both hammer for Marker Burst.
	"wingman": {
		"guns": [
			{"node": "_gun_r", "path": [Vector3(0, 0, 0.19), Vector3(0, 0, 0.62)],
				"openings": [Vector3(0, 0, 0.259), Vector3(0, 0, 0.331), Vector3(0, 0, 0.403), Vector3(0, 0, 0.478)],
				"color": Color("FFB24A"), "shot": "slug", "radius": 0.034, "bore": 0.025, "exit": 0.05},
			{"node": "_gun_l", "path": [Vector3(0, 0, 0.19), Vector3(0, 0, 0.62)],
				"openings": [Vector3(0, 0, 0.259), Vector3(0, 0, 0.331), Vector3(0, 0, 0.403), Vector3(0, 0, 0.478)],
				"color": Color("FFB24A"), "shot": "slug", "radius": 0.034, "bore": 0.025, "exit": 0.05},
		],
		"turns": ["_next_gun", "_fired"],
		"casts": {"Q": [1.5, 0.05]},
	},
	# The tuning fork: the light runs up the open gap between its prongs.
	"maser": {
		"guns": [{"node": "_fork", "path": [Vector3(0, 0, 0.36), Vector3(0, 0, 1.12)],
			"openings": [Vector3(0, 0, 0.5), Vector3(0, 0, 0.72), Vector3(0, 0, 0.96)],
			"color": Color("2CF0A2"), "shot": "beam", "radius": 0.06, "exit": 0.05}],
		"dim": {"_rod_mat": 0.6},
		"casts": {"Q": [2.4, 0.03], "E": [1.8, 0.05], "R": [2.0, 0.12]},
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
				"color": Color(0.6, 0.92, 1.0), "shot": "plasma", "radius": 0.032, "exit": 0.03},
		],
		"flash": ["_flash_r", "_flash_l"],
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
		"flash": ["_flashes"],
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
		"casts": {"Q": [1.5, 0.3], "R": [2.2, 0.5]},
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
			"color": Color("60E8BE"), "shot": "plasma", "radius": 0.058, "bore": 0.024, "exit": 0.05}],
		"casts": {},
	},
	# A mining rifle: the light runs round the dark core between the shroud's
	# five pale clamps, is hidden in the steel barrel, and shows again where
	# the jaws hold the crystal. Mother Lode is lobbed with the muzzle up.
	"spall": {
		"guns": [{"node": "_gun", "path": [Vector3(0, 0, 0.42), Vector3(0, 0, 0.96), Vector3(0, 0, 1.0), Vector3(0, 0, 1.5), Vector3(0, 0, 1.6)],
			"openings": [Vector3(0, 0, 0.527), Vector3(0, 0, 0.619), Vector3(0, 0, 0.711), Vector3(0, 0, 0.803), Vector3(0, 0, 0.91),
				Vector3(0, 0, 1.56)],
			"color": Color("CA9CFF"), "shot": "slug", "radius": [0.045, 0.045, 0.02, 0.02, 0.045], "exit": 0.07}],
		"casts": {"Q": [1.7, 0.05], "R": [2.2, 0.09]},
	},
	# A bolt gun: past the six rivets of its drum and out of the spark guard.
	# The basic attack is a weld by hand, so only the bolt lights it.
	"drydock": {
		"guns": [{"node": "hand_r", "path": [Vector3(0, -0.12, 0), Vector3(0, -0.3, 0)],
			"openings": [Vector3(0, -0.178, 0), Vector3(0, -0.225, 0), Vector3(0, -0.265, 0)],
			"color": Color("FFE93A"), "shot": "slug", "radius": 0.045, "bore": 0.028, "exit": 0.04}],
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
	var skin := SkinKit.of(_model.skin_id)
	for gun: Dictionary in ROWS[_model.voyager_id].guns:
		if skin != null:
			# A skin with effect colors of its own shoots in them too.
			gun = gun.duplicate()
			gun.color = skin.tone(gun.color)
		var mount := Node3D.new()
		mount.name = "GunMount%d" % _mounts.size()
		_model.add_child(mount)
		_mounts.append(mount)
		_guns.append(GunCharge.new(_model, mount, gun))
	for name in ROWS[_model.voyager_id].get("flash", []):
		var held: Variant = _model.get(name)
		for f: MeshInstance3D in (held if held is Array else [held]):
			if _model.voyager_id == "strafe":
				f.mesh = StrafeGuns.flash_mesh(name == "_flash_r", _guns[0].radius_at(1.0) / f.scale.x, _model.skin_id)
				f.material_override = StrafeGuns.flash_mat()
				continue
			# The mesh, not the node: SculptedBody places the node itself.
			var ball := f.mesh.duplicate() as SphereMesh
			var k := minf(_guns[0].radius_at(1.0) * 1.5 / (ball.radius * f.scale.x), 1.0)
			ball.radius *= k
			ball.height *= k
			f.mesh = ball
	_follow()


## Takes the light out of the guns for good: the model gets a new body, with its
## own GunShots.
func leave() -> void:
	for g in _guns:
		g.stop()
	for mount in _mounts:
		mount.free()
	_guns.clear()
	_mounts.clear()
	for d in _dims:
		if d[3] >= 0.0 and d[0].emission_energy_multiplier == d[3]:
			d[0].emission_energy_multiplier = d[2]
	_dims.clear()


static func _bone_of(m: ChampionModel, node: Node3D) -> int:
	if m.sculpted != null:
		for i in m.sculpted.drivers.size():
			if m.sculpted.drivers[i] == node:
				return i
	return -1


## The lit guns of the Voyager `u`: its GunShots' or Beepis's own laser.
static func _guns_of(u: Variant) -> Array:
	if u == null or not is_instance_valid(u) or not "model" in u:
		return []
	var m := u.model as ChampionModel
	if m == null:
		return []
	if m.gun_shots != null:
		if not m.gun_shots._in_use():
			return []
		m.gun_shots._make()
		return m.gun_shots._guns
	return [m.get("_laser")] if m.get("_laser") is GunCharge else []


## Whether `u`'s shots come out of an open gun.
static func has_gun(u: Variant) -> bool:
	return not _guns_of(u).is_empty()


## Where the muzzle of `u`'s gun is now (world space), read from the gun as it
## is drawn, or null without one that the viewer can see. `which` picks one of
## a pair; -1 is the one that is firing.
static func muzzle(u: Variant, which := -1) -> Variant:
	var guns := _guns_of(u)
	if guns.is_empty() or not _in_sight(u):
		return null
	var at := which
	if which < 0:
		at = guns.size() - 1
		for i in guns.size():
			if guns[i].phase != GunCharge.IDLE:
				at = i
				break
	var g: GunCharge = guns[at]
	if not is_instance_valid(g.gun) or not g.gun.is_inside_tree():
		return null
	return g.gun.global_transform * g.path[-1]


## Whether `u` is up and in the viewer's sight. Online, an enemy who left it
## stays in the match unseen, where it was last seen: a shot must not come out
## of that, nor out of the gun of someone who has fallen.
static func _in_sight(u: Variant) -> bool:
	var m: Variant = u.get("model")
	return u.get("alive") != false and m != null and not m.dying and AbilityFx.viewer_sees(u)


## Draws the part of a cast's own effects (FxKit.acted) that belongs at the gun:
## `wait` seconds after the cast, when the pose has the barrel up, `draw` gets a
## node under `root` at the muzzle of `u`'s gun, its +Z along `way`. Without a
## gun that the viewer can see, or once `u` has left `root`, the node is at
## `spot` in that frame instead.
static func at_muzzle(u: Variant, root: Node3D, way: Vector3, spot: Vector3, wait: float, draw: Callable) -> void:
	var f := PilotFx.aimed(root, way)
	f.position = f.basis * spot
	var shooter: WeakRef = weakref(u) if is_instance_valid(u) else WeakRef.new()
	var skin := SkinKit.painting
	var place := func() -> void:
		var unit = shooter.get_ref()
		var at: Variant = muzzle(unit) if is_instance_valid(unit) and Game.flat_dist(root.global_position, unit.global_position) < 1.0 else null
		if at != null:
			f.global_position = at
		SkinKit.draw_with(skin, draw, [f])
	if wait <= 0.0:
		place.call()
		return
	var tw := f.create_tween()
	tw.tween_interval(wait)
	tw.tween_callback(place)


## Half the width of what `u`'s gun fires (meters): its barrel's.
static func bore(u: Variant) -> float:
	var guns := _guns_of(u)
	if guns.is_empty():
		return 0.0
	var out: float = guns[0].radius_at(1.0)
	return ROWS[u.model.voyager_id].guns[0].get("bore", out) if u.model.gun_shots != null else out


## The Voyager of `style` ("photon:R") on `team` standing within `near` of
## `at`: an online client isn't told who fired some shots.
static func shooter_at(style: String, team: int, at: Vector3, near := 1.5) -> Variant:
	var id := style.get_slice(":", 0)
	for u in Game.units:
		if is_instance_valid(u) and u.get("is_champion") == true and u.team == team \
				and FxCatalog.champion_id(u) == id and Game.flat_dist(u.global_position, at) < near and _in_sight(u):
			return u
	return null


## Where a shot from a muzzle at `from` is drawn hitting `t`: level with the
## barrel, so the light flies the way the gun points, and lower only for a
## target too short for that.
static func landing(from: Vector3, t: Node3D) -> Vector3:
	var at := t.global_position
	return Vector3(at.x, at.y + minf(from.y - at.y, maxf(float(t.get("bar_height_offset")) * 0.6, 1.0)), at.z)


## Makes the drawn shot `look` as thick as the barrel it leaves. It keeps more
## of its length, so a thin round reads as a tracer, and of its team halo, so
## everyone still sees whose it is. The streak on the ground keeps the width
## that hits.
static func fit(look: Node3D, shooter: Variant) -> void:
	var r := bore(shooter)
	var now := _thickness(look, Transform3D.IDENTITY)
	if r <= 0.0 or now <= r:
		return
	var k := r / now
	var halo := sqrt(k) * 0.6
	for n in look.get_children():
		if n is CPUParticles3D:
			n.scale_amount_min *= halo
			n.scale_amount_max *= halo
			n.emission_sphere_radius *= halo
		elif n is MeshInstance3D and n.mesh is QuadMesh:
			# The wake sits round the nose, wherever that is now.
			n.scale *= maxf(halo, 0.5)
			n.position *= sqrt(k)
		elif n is Node3D:
			n.transform = Transform3D(Basis.from_scale(Vector3(k, k, sqrt(k))), Vector3.ZERO) * n.transform


## Half the width across the flight line (+Z) of the solid parts under `n`.
static func _thickness(n: Node, xf: Transform3D) -> float:
	var out := 0.0
	for c in n.get_children():
		if not c is Node3D or c is CPUParticles3D:
			continue
		var x: Transform3D = xf * c.transform
		if c is MeshInstance3D and c.mesh != null and not c.mesh is QuadMesh:
			var box: AABB = x * c.mesh.get_aabb()
			out = maxf(out, maxf(box.size.x, box.size.y) * 0.5)
		out = maxf(out, _thickness(c, x))
	return out


## The box of the big solid shot a Voyager's own effects (FxKit) built under
## `look`; empty for the plain shapes, which fit() handles.
static func _solid(look: Node3D) -> AABB:
	var out := AABB()
	for n in look.get_children():
		if n is RiseFx.Pieces:
			var box: AABB = n.transform * n.custom_aabb.grow(-0.3)  # RiseFx.up's own margin
			out = out.merge(box) if out.has_volume() else box
	return out


## Fits the drawn shot `look` (a child of `shot`) to its barrel and has it
## come out of the muzzle: hidden while it is still in the gun, then in a
## straight line from the muzzle, level with the barrel. A big shot out of a
## Voyager's own effects leaves as thin as the barrel and grows to its size
## once there is room behind it, and so does one thrown from a hand
## (HandShots). Only the drawing:
## the shot itself flies and lands as always.
static func from_muzzle(shot: Node3D, look: Node3D, shooter: Variant) -> void:
	var hand := HandShots.room(shooter)
	if look == null or not (has_gun(shooter) or hand > 0.0):
		return
	var h := FromMuzzle.new()
	var solid := _solid(look)
	if hand > 0.0:
		h.tail = hand
		h.slim = 0.35
	elif solid.size.z > 0.0:
		h.tail = maxf(-solid.position.z, 0.01)
		for n in look.get_children():
			if n is MeshInstance3D and n.mesh is QuadMesh and n.material_override is StandardMaterial3D:
				n.material_override.billboard_keep_scale = true  # its halo grows with it
		h.slim = minf(bore(shooter) / maxf(maxf(solid.size.x, solid.size.y) * 0.5, 0.01), 1.0)
	else:
		fit(look, shooter)
	h.look = look
	h.shooter = shooter
	look.visible = false
	h.hush(true)
	shot.add_child(h)
	shot.move_child(h, 0)  # it places the look before the look's own parts move


class FromMuzzle extends Node:
	## Longest a shot stays hidden, whatever the pose does (seconds).
	const MOST := 0.12
	## How far past the muzzle its middle is when it shows (meters).
	const CLEAR := 0.15
	## A shot at no one in particular is above its own ground streak after
	## this many meters.
	const SETTLE := 6.0
	const MOST_OFF := 0.9
	## For a shot that grows: how far it reaches back at full size (meters; 0
	## for one that keeps its size) and its scale as it leaves the barrel.
	var tail := 0.0
	var slim := 1.0
	var look: Node3D
	var shooter: Variant
	var _age := 0.0
	var _muzzle: Variant = null
	var _rest := Vector3.ZERO
	var _off := Vector3.ZERO
	var _from := Vector3.ZERO
	var _shown := false

	func _process(delta: float) -> void:
		var shot := get_parent() as Node3D
		if not is_instance_valid(look):
			queue_free()
			return
		_age += delta
		if not _shown:
			if _inside(shot):
				return
			_shown = true
			look.visible = true
			hush(false)
			_rest = look.position
			_from = shot.global_position
			if _muzzle != null:
				# Across the way it flies only, never ahead or behind.
				var way: Vector3 = (_from - shooter.global_position) * Vector3(1, 0, 1) if is_instance_valid(shooter) else Vector3.ZERO
				_off = _muzzle - (shot.global_transform * _rest)
				if way.length() > 0.01:
					_off -= way.normalized() * _off.dot(way.normalized())
				_off = _off.limit_length(MOST_OFF)
		var gone := Game.flat_dist(_from, shot.global_position)
		if tail > 0.0:
			look.scale = Vector3.ONE * clampf((gone + CLEAR) / tail, slim, 1.0)
		var target: Variant = shot.get("target")
		var whole := SETTLE
		var at_someone := is_instance_valid(target) and target is Node3D
		if at_someone:
			whole = gone + Game.flat_dist(shot.global_position, target.global_position)
		var left := maxf(1.0 - gone / maxf(whole, 0.01), 0.0)
		look.position = _rest
		var up := _off.y
		if _muzzle != null and at_someone:
			up = lerpf(GunShots.landing(_muzzle, target).y - look.global_position.y, up, left)
		look.global_position += Vector3(_off.x * left, up, _off.z * left)

	## Holds its particles until it shows: it is not where it starts yet, and
	## they would stay behind there.
	func hush(on: bool) -> void:
		for p: CPUParticles3D in look.find_children("*", "CPUParticles3D", true, false):
			p.emitting = not on

	## True while the shot is still in the gun.
	func _inside(shot: Node3D) -> bool:
		if _age >= MOST or not is_instance_valid(shooter):
			return false
		_muzzle = GunShots.muzzle(shooter)
		if _muzzle == null:
			_muzzle = HandShots.tip(shooter)
		if _muzzle == null:
			return false
		var from: Vector3 = shooter.global_position
		return Game.flat_dist(from, shot.global_position) < Game.flat_dist(from, _muzzle) + CLEAR


## Drops the light at once (death).
func stop() -> void:
	_fire = false
	for g in _guns:
		g.stop()


## False while the Voyager fights without the gun ("when").
func _in_use() -> bool:
	var when: String = ROWS[_model.voyager_id].get("when", "")
	return when == "" or bool(_model.get(when))


func attacked() -> void:
	if not (_attacks and _in_use()):
		return
	_make()
	_fire = true


func cast(key: String) -> void:
	if not (_casts.has(key) and _in_use()):
		return
	_make()
	var c: Array = _casts[key]
	for g in _guns:
		g.cast(c[0], c[1])


## Every frame, after the model is posed. `winding` is an attack winding up.
func update(delta: float, winding: bool) -> void:
	winding = winding and _attacks and _in_use()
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
	var turns: Array = ROWS[_model.voyager_id].get("turns", [])
	if not turns.is_empty():
		return [int(_model.get(turns[0 if next else 1]))]
	return range(_guns.size())
