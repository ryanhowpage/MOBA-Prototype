class_name Skillshot
extends Node3D
## A straight projectile that hits the first enemy minion or champion in its
## path, applying its ability's stun or slow. Structures are ignored. A hook
## also pulls the enemy it hits toward the caster. A grapple flies past
## minions; the first enemy champion it hits pulls the caster to it, and a
## miss refunds half its item cooldown. With `pierce` it keeps going and hits
## every enemy in its path once.

## Shot colour per team (blue, red, green): paler than the team colour.
const SHOT_COLORS := [Color(0.6, 0.85, 1.0), Color(1.0, 0.6, 0.35), Color(0.6, 1.0, 0.65)]

var caster = null
var team := 0
var dir := Vector3.FORWARD
var damage := 0.0
var speed := 20.0
var max_range := 8.0
var width := 0.6
var ability: AbilityData = null
## Which effect recipe draws it (FxCatalog key). Worked out from the caster
## and ability when left empty; online clients get it from the server.
var fx_style := ""
var _traveled := 0.0
## Online clients draw the shot flying its full range; the server decides hits.
var visual_only := false
## Enemies already hit (pierce only).
var _hit := {}


func setup(c, d: Vector3, dmg: float, spd: float, rng: float, w: float, ab: AbilityData = null) -> void:
	ability = ab
	caster = c
	team = c.team
	dir = d
	damage = dmg
	speed = spd
	max_range = rng
	width = w


func _ready() -> void:
	rotation.y = atan2(dir.x, dir.z)
	if fx_style == "":
		fx_style = FxCatalog.key_for(caster, ability)
	if AbilityFx.enabled():
		# Once the caster has placed it (right after add_child).
		_dress.call_deferred()


func _dress() -> void:
	if is_inside_tree() and not is_queued_for_deletion():
		AbilityFx.dress_shot(self)


func _process(delta: float) -> void:
	var step := speed * delta
	global_position += dir * step
	_traveled += step
	for e in ([] if visual_only else Game.enemies_of(team)):
		if e.is_structure or e.is_ward:
			continue
		if ability != null and ability.kind == "grapple" and not e.is_champion:
			continue
		if _hit.has(e):
			continue
		if Game.flat_dist(global_position, e.global_position) <= width * 0.5 + e.radius:
			AbilityRunner.hit(caster, e, damage, ability)
			if ability != null and ability.kind == "hook" and e.alive:
				AbilityRunner.pull(caster, e, ability)
			if ability != null and ability.kind == "grapple" and e.alive:
				AbilityRunner.grapple_to(caster, e, ability)
			if ability == null or not ability.pierce:
				queue_free()
				return
			_hit[e] = true
	if _traveled >= max_range:
		if not visual_only and ability != null and ability.kind == "grapple" and _hit.is_empty() \
				and caster != null and is_instance_valid(caster) and caster.has_method("refund_active_cooldown"):
			caster.refund_active_cooldown(ability, 0.5)
		queue_free()
