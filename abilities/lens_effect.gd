class_name LensEffect
extends Node3D
## A gravitational lens hanging over a spot (Quasar's Lensing): the caster's
## next beam runs to it and bends 90 degrees there (BeamEffect.lensed_path).
## It lasts `duration` seconds or until a beam uses it (consume()). Reusable
## for any Voyager whose shots should bend or redirect at a placed point.
## Online clients get a visual_only copy (DedicatedServer._collect_effects
## describes it as "lens"). A beam message that bent at a lens carries the
## lens's spot, and the client's copy near it is used up too
## (LensEffect.consume_near).

var caster = null
var team := 0
var duration := 5.0
var ability: AbilityData = null
## Which effect recipe draws it (FxCatalog key); see Skillshot.fx_style.
var fx_style := ""
var visual_only := false
var used := false
var _time := 0.0


func setup(c, a: AbilityData) -> void:
	caster = c
	team = c.team
	ability = a
	duration = a.duration


func _ready() -> void:
	add_to_group("lens_effects")
	if fx_style == "" and caster != null and ability != null:
		fx_style = FxCatalog.key_for(caster, ability)
	if AbilityFx.enabled():
		BeamFx.dress_lens.call_deferred(self)


## Seconds before it fades (0 once used or gone).
func time_left() -> float:
	return 0.0 if used else maxf(0.0, duration - _time)


## True while a beam can still bend at it.
func is_ready() -> bool:
	return not used and _time < duration and is_inside_tree()


## A beam bent here: it flares and goes.
func consume() -> void:
	if used:
		return
	used = true
	_time = maxf(_time, duration - 0.3)


func _process(delta: float) -> void:
	_time += delta
	if _time >= duration:
		queue_free()


## Client side: uses up the visual_only lens of `team` nearest `p` (within
## 1 m), once a beam that bent there arrives.
static func consume_near(tree: SceneTree, team_id: int, p: Vector3) -> void:
	for n in tree.get_nodes_in_group("lens_effects"):
		if n is LensEffect and n.team == team_id and not n.used and Game.flat_dist(n.global_position, p) <= 1.0:
			n.consume()
			return
