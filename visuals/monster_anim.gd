class_name MonsterAnim
extends Node
## Poses a jungle monster's model (NpcModels.jungle) from what its Monster is
## doing: a walk cycle while it moves, a wind-up while its attack winds up, a
## strike when the attack lands, and a collapse when it dies. Presentation
## only: it reads the unit, never changes it.
##
## Lives as a child of the model's Rig, named "MonsterAnim". The base class
## gives every monster a generic pose (it rears back on the wind-up, lunges on
## the strike and slumps over on death) using the "Body" pivot. A monster with
## its own moves subclasses it in its own file (visuals/raider_anim.gd) and
## overrides `_pose`, `_on_strike` and `_death_pose`; its model builder adds
## the subclass itself, and NpcModels.jungle adds the base one to any model
## that has none.
##
## Offline the wind-up comes from the unit and the strike from
## Monster._release_attack; online the wind-up comes from the snapshot's
## wind-up flag, the strike from the server's "attack" event and the death
## from its "monster_died" event (FxDirector.play), so both look the same.

## Seconds a strike takes to play out (lunge and recover).
const STRIKE_TIME := 0.32
## Seconds the death collapse takes before the wreck shrinks away.
const DEATH_TIME := 0.6
## Seconds the wreck takes to shrink away after the collapse.
const VANISH_TIME := 0.18

## The model id it was built for (CampData.model_id).
var model_id := ""

var _rig = null
var _parts := {}
var _walk := 0.0
var _wind := 0.0
var _strike := 0.0          ## 1 when a strike starts, down to 0.
var _dying := -1.0          ## Seconds into the death collapse, or -1.
var _t := randf() * 10.0
var _last_pos = null        ## Vector3 of the unit last frame, or null.
var _base_scale := Vector3.ONE


func _init() -> void:
	name = "MonsterAnim"


func _ready() -> void:
	_rig = get_parent()
	_parts = _rig.parts if _rig != null and "parts" in _rig else {}
	if _rig != null and not _parts.has("body"):
		var b = _rig.get_node_or_null("Body")
		if b != null:
			_parts["body"] = b
	set_process(Game.presentation)


## The MonsterAnim on monster `u`'s model, or null (no model on a headless server).
static func of(u) -> MonsterAnim:
	if u == null or not is_instance_valid(u):
		return null
	for ch in u.get_children():
		var a = ch.get_node_or_null("MonsterAnim")
		if a is MonsterAnim:
			return a
	return null


## The attack lands now: play the strike.
func strike() -> void:
	if _dying >= 0.0 or _rig == null:
		return
	_strike = 1.0
	_wind = 0.0
	_on_strike()


## Detaches the model from its dying unit into `world` and plays the
## collapse there, then frees it. The unit can be freed at once.
func die_in(world: Node) -> void:
	if _dying >= 0.0 or _rig == null or world == null:
		return
	var xf: Transform3D = _rig.global_transform
	if _rig.get_parent() != null:
		_rig.get_parent().remove_child(_rig)
	world.add_child(_rig)
	_rig.global_transform = xf
	_base_scale = _rig.scale
	_dying = 0.0
	_strike = 0.0
	_wind = 0.0
	for p in _rig.find_children("*", "CPUParticles3D", true, false):
		p.emitting = false
	set_process(true)


func _process(delta: float) -> void:
	if _rig == null:
		return
	_t += delta
	if _dying >= 0.0:
		_dying += delta
		var p := clampf(_dying / DEATH_TIME, 0.0, 1.0)
		_death_pose(1.0 - pow(1.0 - p, 3.0), p)
		if _dying >= DEATH_TIME:
			var q := clampf((_dying - DEATH_TIME) / VANISH_TIME, 0.0, 1.0)
			_rig.scale = _base_scale * maxf(0.01, 1.0 - q)
			if q >= 1.0:
				_rig.queue_free()
				set_process(false)
		return
	var u = _rig.get_parent()
	if not (u is Unit):
		return
	var pos: Vector3 = u.global_position
	var speed := 0.0
	if _last_pos != null and delta > 0.0:
		speed = Game.flat_dist(pos, _last_pos) / delta
	_last_pos = pos
	_walk = move_toward(_walk, clampf(speed / 2.5, 0.0, 1.0), delta * 5.0)
	if u.is_winding_up() and u.alive:
		_wind = move_toward(_wind, 1.0, delta / 0.2)
	else:
		_wind = move_toward(_wind, 0.0, delta / 0.12)
	_strike = maxf(0.0, _strike - delta / STRIKE_TIME)
	_pose(_strike_curve(), _wind, _walk)


## 0 to 1 and back over a strike: a fast hit (first 30%), a slower recovery.
func _strike_curve() -> float:
	if _strike <= 0.0:
		return 0.0
	var p := 1.0 - _strike
	if p < 0.3:
		return smoothstep(0.0, 1.0, p / 0.3)
	return smoothstep(0.0, 1.0, 1.0 - (p - 0.3) / 0.7)


## Override: pose the model. `c` the strike (0..1..0), `k` the wind-up (0..1),
## `w` the walk (0..1). The base rears back, then lunges forward.
func _pose(c: float, k: float, w: float) -> void:
	_rig.bob_offset = Vector3(0, 0.06 * k + abs(sin(_t * 8.0)) * 0.03 * w, -0.2 * k + 0.45 * c)
	var body = _parts.get("body")
	if body != null:
		body.rotation = Vector3(-0.25 * k + 0.35 * c, 0.0, sin(_t * 8.0) * 0.05 * w)


## Override: a flash or pose kick when the strike starts.
func _on_strike() -> void:
	pass


## Override: pose the collapse. `e` eased progress, `p` linear (both 0..1).
## The base slumps onto its side.
func _death_pose(e: float, _p: float) -> void:
	_rig.bob_offset = Vector3(0, -0.5 * e, 0)
	var body = _parts.get("body")
	if body != null:
		body.rotation = Vector3(0.3 * e, 0.0, 1.1 * e)


## Where effects should go (the match world, not the unit, so they stay put).
func _world() -> Node:
	var world = _rig.get_parent() if _rig != null else null
	if world is Unit:
		world = world.get_parent()
	return world
