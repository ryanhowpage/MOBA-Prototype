class_name AreaEffect
extends Node3D
## A circle on the ground that shows where it will land, then deals damage to
## every enemy minion and champion inside it after a short delay, applying
## its ability's stun or slow. AbilityFx draws it in its ability's own
## pattern; the rim stays yellow for stuns and orange otherwise, so it reads
## the same whoever cast it.

var caster = null
var team := 0
var damage := 0.0
var radius := 2.0
var delay := 0.6
var ability: AbilityData = null
## Which effect recipe draws it (FxCatalog key); see Skillshot.fx_style.
var fx_style := ""
## Only shows the flash (repulse uses it); deals no damage.
var visual_only := false
var _time := 0.0
var _fired := false


func setup(c, dmg: float, r: float, d: float, ab: AbilityData = null) -> void:
	ability = ab
	caster = c
	team = c.team
	damage = dmg
	radius = r
	delay = d


func _ready() -> void:
	if fx_style == "":
		fx_style = FxCatalog.key_for(caster, ability)
	if AbilityFx.enabled():
		AbilityFx.dress_area(self)


func _process(delta: float) -> void:
	_time += delta
	if not _fired:
		if _time >= delay:
			_fired = true
			_explode()
	elif _time >= delay + 0.25:
		queue_free()


func _explode() -> void:
	if AbilityFx.enabled():
		AbilityFx.area_land(self)
	if visual_only:
		return
	Game.emit_fx("area_land", caster, global_position, {"ability": ability})
	for e in Game.enemies_of(team):
		if e.is_structure or e.is_ward:
			continue
		if Game.flat_dist(global_position, e.global_position) <= radius + e.radius:
			AbilityRunner.hit(caster, e, damage, ability)
	if ability != null and ability.shockwave_radius > radius:
		_shockwave()


## The slowing ring past the blast (Anchor Drop): slows enemies between
## radius and shockwave_radius, and shows its own ring.
func _shockwave() -> void:
	for e in Game.enemies_of(team):
		if e.is_structure or e.is_ward or not is_instance_valid(e) or not e.alive:
			continue
		var d := Game.flat_dist(global_position, e.global_position)
		if d <= radius + e.radius or d > ability.shockwave_radius + e.radius:
			continue
		e.apply_slow(ability.shockwave_slow_pct, ability.shockwave_slow_duration)
		e.mark_cc(caster, ability.shockwave_slow_duration, false)
	var ring := AreaEffect.new()
	ring.setup(caster, 0.0, ability.shockwave_radius, 0.0, null)
	ring.fx_style = fx_style
	ring.visual_only = true
	get_parent().add_child(ring)
	ring.global_position = global_position
