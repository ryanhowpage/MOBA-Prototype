class_name MinionDeath
extends RefCounted
## Lane minions die the way they were hit: a heavy ability throws them, fire
## burns them to ash and ice shatters them. A burning minion can be thrown too.
## Everything else (basic attacks, towers, other minions, light abilities)
## keeps the plain collapse of CreepAnim.
##
## Two halves. `read` runs where the minion dies, which online is the server:
## it says which way the hit was, in two or three numbers that travel with the
## "creep_died" event. The rest is what a player sees: `begin` takes over the
## wreck from CreepAnim and plays it, offline, online and in replays alike.
## Looks only: gold, experience and the moment of death never depend on it.
##
## Settings > Video > Visual Effects > Minion Deaths off gives everyone the
## plain collapse.

enum { PLAIN, BURNED, SHATTERED }

const WRECK := preload("res://visuals/shaders/fx_wreck.gdshader")
## Effect motifs (FxCatalog) that are fire, and that are ice.
const FIRE := ["embers", "molten", "cinders", "slag", "reentry", "solar"]
const ICE := ["frost", "icebelt", "comet", "vent"]
## Voyagers whose motif says something else than what they do to a body.
const OWN := {"corona": BURNED}
## Share of the minion's maximum health a hit must take, past any shield, to
## throw it: for an ultimate, and for any other ability. One that knocks its
## target back or up always does.
const HEAVY_ULT := 0.15
const HEAVY := 0.5
## Wrecks that play one of these at once. Past this many the rest collapse plainly.
const MOST := 14

const FLAME := ["C2410A", "FF9A2E", "FFF0B0"]
const ICE_LOW := Color("2F86C4")
const ICE_HIGH := Color("B9F1FF")
const TONGUES := 3
## Seconds: a burning wreck stands, then crumbles; a frozen one holds, then breaks.
const BURN := 0.75
const CRUMBLE := 0.6
const FREEZE := 0.09
const HOLD := 0.2

static var _playing := 0

var way := PLAIN
## How it is thrown, or null.
var fling: MinionDeathPose = null

var _rig: Node3D
var _anim: CreepAnim
var _world: Node3D
var _mat: ShaderMaterial
var _flames: MultiMeshInstance3D
var _size := 1.0
var _push := Vector2.ZERO
var _t := 0.0
var _landed := false
var _ashes := false


# ------------------------------------------------------- what the hit was

## How minion `m` was killed, for the "creep_died" event: {"way": BURNED or
## SHATTERED, "push": Vector2}, with only what applies. `amount` is the health
## the last hit took. Draws no random numbers (bots and waves share them).
static func read(m, killer, amount: float) -> Dictionary:
	var out := {}
	var src = killer if killer != null and is_instance_valid(killer) else null
	if src != null and src.get("is_pet") == true:
		src = src.owner_champ
	if src == null or not is_instance_valid(src) or src.get("is_champion") != true:
		return out
	var from = Unit.pending_source
	var element := PLAIN
	if from is AbilityData:
		element = _element(src, from)
	elif from is String and from == "dot" and m.burn_dps > 0.0:
		element = BURNED
	if element == PLAIN and StatusBody.cold_of_living(m) != StatusBody.Cold.NONE:
		element = SHATTERED
	if element == PLAIN and m.burn_time > 0.0:
		element = BURNED
	if element != PLAIN:
		out["way"] = element
	if from is AbilityData and element != SHATTERED and _heavy(from, amount / maxf(m.max_hp, 1.0)):
		out["push"] = _away(m, src)
	return out


static func _element(src, a: AbilityData) -> int:
	var key := FxCatalog.key_for(src, a)
	var id := key.get_slice(":", 0)
	if OWN.has(id):
		return OWN[id]
	if key.ends_with("/night"):
		return PLAIN  # Solstice after dark is no fire.
	var motif := str(FxCatalog.RECIPES[key][2]) if FxCatalog.RECIPES.has(key) else ""
	return BURNED if motif in FIRE else SHATTERED if motif in ICE else PLAIN


static func _heavy(a: AbilityData, share: float) -> bool:
	if a.knockback > 0.0 or a.knockup or a.geyser_knockup > 0.0:
		return true
	return share >= (HEAVY_ULT if a.key == "R" else HEAVY)


## Straight away from the attacker; backward if the minion's team, or a third
## team that watches it fall, can't see where the hit came from, so a wreck
## never points at someone hidden.
static func _away(m, src) -> Vector2:
	var d := Vector2(m.global_position.x - src.global_position.x, m.global_position.z - src.global_position.z)
	if d.length() < 0.05 or _hidden_from_some(m, src):
		var back: Vector3 = -m.global_transform.basis.z
		d = Vector2(back.x, back.z)
	return d.normalized()


static func _hidden_from_some(m, src) -> bool:
	for t in Game.teams():
		if Game.can_see(t, m) and not Game.can_see(t, src):
			return true
	return not Game.can_see(m.team, src)


# ------------------------------------------------------------- the wreck

## Takes over `anim`'s wreck, already standing in `world`, to play `how` (see
## read). Null if it is to collapse plainly.
static func begin(anim: CreepAnim, rig: Node3D, world: Node, how: Dictionary) -> MinionDeath:
	if not wanted(how) or not world is Node3D:
		return null
	var d := MinionDeath.new()
	d.way = int(how.get("way", PLAIN))
	d._push = how.get("push", Vector2.ZERO)
	d._rig = rig
	d._anim = anim
	d._world = world
	d._size = rig.scale.x
	if d._push != Vector2.ZERO:
		d.fling = MinionDeathPose.new(anim, rig, d._push)
	if d.way != PLAIN:
		d._wear()
	if d.way == BURNED:
		d._light()
	return d


## Whether `how` plays as more than the plain collapse now.
static func wanted(how: Dictionary) -> bool:
	return not how.is_empty() and Display.effect("minion_deaths") and _playing < MOST


func _init() -> void:
	_playing += 1


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_playing -= 1


## The wreck's own material on every part, in place of its paint and lights.
func _wear() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = WRECK
	_mat.set_shader_parameter("paint", NpcLook.MINION[0])
	_mat.set_shader_parameter("foot", _rig.global_position.y)
	_mat.set_shader_parameter("tall", 2.0 * _size)
	for mi: MeshInstance3D in _rig.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh != null:
			mi.material_override = _mat


## Real flames standing off the body. They live in the world, so they keep
## rising straight up while the wreck tumbles.
func _light() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true
	mm.mesh = ModelFx._pieces(TONGUES)
	mm.instance_count = 4
	_flames = MultiMeshInstance3D.new()
	_flames.name = "WreckFlames"
	_flames.multimesh = mm
	_flames.material_override = ModelFx._material({"kind": "flame", "col": FLAME})
	_flames.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flames.custom_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 5, 4))
	_world.add_child(_flames)
	_burn(0.0)


## One frame. Returns false once the wreck is over and can be freed.
func tick(delta: float) -> bool:
	_t += delta
	if way == SHATTERED:
		return _freeze()
	var lying := _t
	if fling != null:
		fling.tick(delta)
		lying = _t - MinionDeathPose.AIR
		if lying >= 0.0 and not _landed:
			_landed = true
			_land()
	else:
		_anim.collapse(clampf(_t / BURN, 0.0, 1.0))
	if way == BURNED:
		return _char(maxf(lying, 0.0))
	return lying < MinionDeathPose.LIE


func _char(lying: float) -> bool:
	# It catches at once, also in the air; it crumbles where it lies.
	var start := BURN if fling == null else 0.5
	var gone := clampf((lying - start) / CRUMBLE, 0.0, 1.0)
	_mat.set_shader_parameter("soot", clampf(_t / 0.3, 0.0, 1.0))
	_mat.set_shader_parameter("ember", clampf(_t / 0.15, 0.0, 1.0) * (1.0 - gone))
	_mat.set_shader_parameter("gone", gone)
	if gone > 0.0 and not _ashes:
		_ashes = true
		_ash()
	_burn(clampf(_t / 0.12, 0.0, 1.0) * (1.0 - smoothstep(0.0, 0.8, gone)))
	return gone < 1.0


func _burn(power: float) -> void:
	var mm := _flames.multimesh
	var middle := _rig.global_transform * Vector3(0, 0.9, 0)
	_flames.global_position = middle
	for i in mm.instance_count:
		var a := TAU * i / mm.instance_count + 0.6
		var odd := RiseFx.odd(i * 5 + 1)
		var at := Vector3(sin(a) * 0.45, -0.45 + 0.3 * odd, cos(a) * 0.45) * _size
		var tongue := Vector3(0.75, 1.7 + 0.7 * odd, 0.75) * _size * maxf(power, 0.001)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(tongue), at))
		mm.set_instance_custom_data(i, Color(odd * 7.3, power, 1.0, 0.25 * _size))
		mm.set_instance_color(i, Color(0, 0, 0, 1))


## What is left of it goes up as embers and smoke.
func _ash() -> void:
	var root := _spot(_rig.global_position)
	var wide := Vector3(0.5, 0.25, 0.5) * _size
	AbilityFx.particles(root, {"tex": "dot", "col": Color("FF8A2E"), "box": wide, "pos": Vector3(0, 0.6 * _size, 0), "amount": 10,
		"life": 0.9, "speed": 1.2, "gravity": Vector3(0, 0.9, 0), "size": 0.07, "once": true})
	AbilityFx.particles(root, {"tex": "smoke", "col": Color(0.10, 0.08, 0.08, 0.5), "add": false, "box": wide, "pos": Vector3(0, 0.5 * _size, 0),
		"amount": 5, "life": 1.1, "speed": 0.8, "size": 0.7 * _size, "grow": 2.0, "once": true})


func _freeze() -> bool:
	_mat.set_shader_parameter("ice", clampf(_t / FREEZE, 0.0, 1.0))
	if _t < FREEZE + HOLD:
		return true
	_shatter()
	return false


func _shatter() -> void:
	var at := Vector3(0, 0.9 * _size, 0)
	var root := _spot(_rig.global_position)
	TossFx.fling(root, TossFx.shard(), ICE_LOW.lerp(ICE_HIGH, 0.45), ICE_HIGH, 15, at,
		{"out": 3.2, "up": 3.6, "ring": 0.3 * _size, "size": 1.15 * _size, "life": 0.85, "heat": 0.22, "metal": 0.0, "rough": 0.2})
	TossFx.fling(root, TossFx.shard(), NpcLook.MINION[0], ICE_HIGH, 7, at,
		{"out": 2.4, "up": 3.0, "ring": 0.25 * _size, "size": 0.75 * _size, "life": 0.95, "heat": 0.0})
	AbilityFx.particles(root, {"tex": "smoke", "col": Color(0.75, 0.92, 1.0, 0.45), "add": false, "sphere": 0.3, "pos": at,
		"amount": 6, "life": 0.6, "speed": 1.4, "spread": 180.0, "size": 0.7 * _size, "grow": 1.8, "once": true})


## It hits the deck: dust, and a few plates knocked loose.
func _land() -> void:
	var root := _spot(_rig.global_position)
	AbilityFx.particles(root, {"tex": "smoke", "col": Color(DarkRelay.HULL_EDGE, 0.55), "add": false, "ring": [0.2, 0.5 * _size],
		"pos": Vector3(0, 0.12, 0), "radial": 3.0, "amount": 8, "life": 0.7, "speed": 0.5, "size": 0.6 * _size, "grow": 2.0, "once": true})
	TossFx.fling(root, TossFx.shard(), NpcLook.MINION[0], _anim.team_color, 6, Vector3(0, 0.3 * _size, 0),
		{"out": 2.6, "up": 2.6, "size": 0.42 * _size, "life": 0.7, "heat": 0.3, "aim": Vector3(_push.x, 0, _push.y)})


## A node at `pos` for a burst, gone a moment later.
func _spot(pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = "WreckBurst"
	_world.add_child(n)
	n.global_position = pos
	n.get_tree().create_timer(1.4, false).timeout.connect(n.queue_free)
	return n


## The wreck is over: what it left in the world goes too.
func finish() -> void:
	if is_instance_valid(_flames):
		_flames.queue_free()
	_flames = null
