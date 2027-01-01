class_name TowerDamage
extends Node3D
## What a tower's model looks like as it is worn down. At half health its paint
## cracks (visuals/shaders/fx_tower_cracks.gdshader) and throws sparks, and the
## cracks run further with every hit. Nearly dead it burns from a hole in its
## side and leans over it. Repairs undo all of it.
##
## Presentation only: it reads the tower's health, the same offline and online,
## and changes nothing in play. TowerAnim, which already rests while the tower
## is out of view or in fog, makes one under the model the first time the tower
## needs it, so a healthy tower costs nothing. Which side is hit and the lean
## come from the tower's place on the map, so everyone sees the same.
##
## When the tower falls, StructureDebris copies the model as it stands, lean
## and cracks included (they are the last pass of its paint), and takes the
## fire along (burn_on).

## Shares of its health at which it cracks and at which it burns.
const CRACKED := 0.5
const BURNING := 0.25
## How far it leans (radians), how deep its foot sinks (m) and the seconds that
## takes.
const LEAN := 0.18
const SINK := 0.14
const LEAN_TIME := 0.9
## How far cracks run (m) when they appear and at the end, and the hole's size.
const REACH := Vector2(1.15, 2.3)
const HOLE := 0.42
## The orb floats, so it only goes this much of the way with the lean: shots
## leave from straight above the tower's foot.
const ORB_FOLLOWS := 0.6

const CRACKS := preload("res://visuals/shaders/fx_tower_cracks.gdshader")
const EMBER := Color(1.7, 0.85, 0.3)

var _model: Node3D
var _orb: Node3D
var _cracks: ShaderMaterial
## The ink passes of the model's paint; the cracks go after them.
var _paint: Array[Material] = []
## Where it was hit, in the model's space. It burns from the first.
var _hits := PackedVector3Array()
## The axis it leans round.
var _axis := Vector3.BACK
var _sparks: CPUParticles3D
var _fire: MultiMeshInstance3D
var _smoke: CPUParticles3D
var _embers: CPUParticles3D
## 0 whole, 1 cracked, 2 burning, and the worst since it was last whole (a
## repair that hovers round a threshold bursts once).
var _stage := 0
var _worst := 0
## The health share the cracks are drawn for.
var _drawn := -1.0
## 0 upright, 1 leaning and burning in full.
var _down := 0.0


## Shows tower `u`'s health on `model`. `mine` is what this returned last time,
## or null. `live`: the viewer was watching a moment ago, so a change of state
## comes with a burst instead of having happened already.
static func show_on(model: Node3D, u, mine: TowerDamage, delta: float, live: bool) -> TowerDamage:
	if not u is Tower or not u.alive or u.max_hp <= 0.0:
		return mine
	if not Display.effect("tower_damage"):
		if mine != null:
			mine._update(1.0, 0.0, false)
			mine.free()
		return null
	var share: float = u.hp / u.max_hp
	if mine == null:
		if share > CRACKED:
			return null
		mine = TowerDamage.new()
		mine.name = "Damage"
		mine._model = model
		model.add_child(mine)
		mine._place()
	mine._update(share, delta, live)
	return mine


## The damage on structure `u`'s model, or null.
static func of(u) -> TowerDamage:
	if u == null or not is_instance_valid(u):
		return null
	return u.get_node_or_null("Model/Damage") as TowerDamage


## The axis it leans round now, or a zero vector while it stands straight.
func lean_axis() -> Vector3:
	return _axis if _down > 0.0 else Vector3.ZERO


## Leaves a copy of its fire on `shell`, the falling copy of its model.
func burn_on(shell: Node3D) -> void:
	if _fire == null or not _fire.visible:
		return
	var copy := MultiMeshInstance3D.new()
	copy.name = "Fire"
	copy.multimesh = _fire.multimesh
	copy.material_override = _fire.material_override
	copy.cast_shadow = _fire.cast_shadow
	copy.custom_aabb = _fire.custom_aabb
	shell.add_child(copy)
	copy.global_transform = _fire.global_transform


## Picks where it is hit. All of it is on the side the camera looks from.
func _place() -> void:
	var at := _model.global_position
	var odd := hash(Vector2i(roundi(at.x * 10.0), roundi(at.z * 10.0)))
	var side := 1.0 if odd % 2 == 0 else -1.0
	for h in [[0.5, 1.02, 2.05], [-0.55, 1.15, 1.0], [-0.75, 0.9, 3.1]]:
		var a: float = side * (h[0] + 0.25 * (RiseFx.odd(odd % 997 + int(h[2])) - 0.5))
		_hits.append(Vector3(sin(a) * h[1], h[2], cos(a) * h[1]))
	# It gives way where it burns: over to that side, a little to the camera.
	_axis = Vector3.UP.cross(Vector3(side, 0.0, 0.25).normalized())
	_orb = _model.get_node_or_null("Orb")
	_cracks = ShaderMaterial.new()
	_cracks.shader = CRACKS
	_cracks.set_shader_parameter("hits", _hits)
	_cracks.set_shader_parameter("seed", float(odd % 89))
	for c in _model.get_children():
		if c is MeshInstance3D and c.mesh != null and c.material_override is StandardMaterial3D:
			var ink: Material = c.material_override.next_pass
			if ink != null and not _paint.has(ink):
				_paint.append(ink)


func _update(share: float, delta: float, live: bool) -> void:
	var stage := 2 if share <= BURNING else 1 if share <= CRACKED else 0
	if stage != _stage:
		_enter(stage, live)
	if absf(share - _drawn) > 0.01:
		_drawn = share
		_cracks.set_shader_parameter("reach", lerpf(REACH.y, REACH.x, clampf(share / CRACKED, 0.0, 1.0)))
	var down := 1.0 if stage == 2 else 0.0
	if _down != down:
		_down = move_toward(_down, down, delta / LEAN_TIME) if live else down
		_pose()


func _enter(stage: int, live: bool) -> void:
	if stage > 0 and _stage == 0:
		for ink in _paint:
			ink.next_pass = _cracks
		if _sparks == null:
			_sparks = NpcFx._emit(self, {"pos": _hits[2], "col": EMBER, "amount": 9, "life": 0.55, "explosive": 0.75, "tex": "spark",
				"dir": Vector3(_hits[2].x, 0.9, _hits[2].z), "spread": 50.0, "speed": 2.6, "size": 0.07, "gravity": Vector3(0, -7, 0)})
	elif stage == 0:
		for ink in _paint:
			ink.next_pass = null
	_run(_sparks, stage > 0)
	if stage == 2 and _fire == null:
		_light()
	_run(_smoke, stage == 2)
	_run(_embers, stage == 2)
	if live and stage > _worst:
		_burst(_hits[0] if stage == 2 else _hits[2], stage)
	_stage = stage
	_worst = maxi(_worst, stage) if stage > 0 else 0


static func _run(p: CPUParticles3D, on: bool) -> void:
	if p != null:
		p.emitting = on and Game.presentation


## The fire: tongues out of the hole, off the shoulder and at the foot, with
## embers, and a column of smoke behind the orb, which has to keep its color.
func _light() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true
	mm.mesh = ModelFx._pieces(5)
	mm.instance_count = 3
	_fire = MultiMeshInstance3D.new()
	_fire.name = "Fire"
	_fire.multimesh = mm
	_fire.material_override = ModelFx._material({"kind": "flame", "col": ModelFxRows.FIRE})
	_fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fire.custom_aabb = AABB(Vector3(-2.5, 0, -2.5), Vector3(5, 7, 5))
	add_child(_fire)
	_smoke = NpcFx._emit(self, {"pos": Vector3(_hits[2].x, 3.5, -0.45), "col": Color(0.16, 0.15, 0.16, 0.9), "add": false, "tex": "smoke",
		"amount": 14, "life": 2.0, "sphere": 0.3, "dir": Vector3.UP, "spread": 9.0, "speed": 1.6, "size": 1.0, "grow": 2.0})
	_embers = NpcFx._emit(self, {"pos": _hits[0] + Vector3(0, 0.4, 0), "col": EMBER, "amount": 10, "life": 1.3, "sphere": 0.35,
		"dir": Vector3.UP, "spread": 22.0, "speed": 1.7, "size": 0.07, "gravity": Vector3(0, 0.6, 0)})


func _pose() -> void:
	var k := ease(_down, -2.0)
	_model.transform = Transform3D(Basis(_axis, LEAN * k), Vector3(0, -SINK * k, 0))
	if _orb != null:
		var off := Vector3.UP.cross(_axis) * _orb.position.y * tan(LEAN * k) * (1.0 - ORB_FOLLOWS)
		_orb.position.x = off.x
		_orb.position.z = off.z
	_cracks.set_shader_parameter("hole", HOLE * k)
	if _fire == null:
		return
	_fire.visible = _down > 0.0
	# [where, width, height, how wide the ring its tongues stand on is]
	var tongues := [[_hits[0] + Vector3(0, -0.15, 0), 0.95, 1.9, 0.24], [_hits[2], 0.8, 1.6, 0.22], [_hits[1], 0.5, 0.9, 0.13]]
	for i in tongues.size():
		var t: Array = tongues[i]
		_fire.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(t[1], t[2], 1.0)), t[0]))
		_fire.multimesh.set_instance_custom_data(i, Color(0.13 + 0.37 * i, k, 1.0, t[3]))
		_fire.multimesh.set_instance_color(i, Color(0, 0, 0, 1))


## Sparks and chips of paint off the spot that gives way.
func _burst(at: Vector3, stage: int) -> void:
	if not AbilityFx.enabled():
		return
	var out := Vector3(at.x, 0.7, at.z)
	var root := Node3D.new()
	NpcFx._emit(root, {"once": true, "col": EMBER, "amount": 14 * stage, "life": 0.7, "tex": "spark", "dir": out, "spread": 60.0,
		"speed": 5.0, "size": 0.08, "gravity": Vector3(0, -8, 0)})
	NpcFx._emit(root, {"once": true, "col": Color("8E939C"), "add": false, "amount": 7 * stage, "life": 1.0, "tex": "shard", "dir": out,
		"spread": 50.0, "speed": 4.0, "size": 0.22, "gravity": Vector3(0, -11, 0)})
	NpcFx._emit(root, {"once": true, "col": Color(0.3, 0.29, 0.3, 0.55), "add": false, "amount": 5 * stage, "life": 0.9, "tex": "smoke",
		"dir": out, "spread": 70.0, "speed": 1.4, "size": 0.5, "grow": 2.0})
	NpcFx._drop(Game.world, root, _model.to_global(at), 1.0)
