class_name FieldEffect
extends Node3D
## A zone on the ground that stays for its ability's `duration` once `delay`
## has passed. Every tick it damages and slows each enemy minion and champion
## inside it; the ability's `damage` is per second. A stun applies only once
## per enemy, so a field can't stun-lock. AbilityFx draws it in its
## ability's own pattern, rimmed in the caster's team color.

const TICK := 0.5

var caster = null
var team := 0
var dps := 0.0
var ability: AbilityData = null
## Which effect recipe draws it (FxCatalog key); see Skillshot.fx_style.
var fx_style := ""
var _time := 0.0
var _next_tick := 0.0
var _stunned := {}
## Online clients draw the zone; the server deals its damage.
var visual_only := false


func setup(c, damage_per_second: float, ab: AbilityData) -> void:
	caster = c
	team = c.team
	dps = damage_per_second
	ability = ab
	_next_tick = ab.delay


func _ready() -> void:
	if fx_style == "":
		fx_style = FxCatalog.key_for(caster, ability)
	if AbilityFx.enabled():
		AbilityFx.dress_field(self)


func _process(delta: float) -> void:
	_time += delta
	if _time < ability.delay:
		return
	while _time >= _next_tick and _next_tick <= ability.delay + ability.duration + 0.001:
		_tick()
		_next_tick += TICK
	if _time >= ability.delay + ability.duration:
		queue_free()


func _tick() -> void:
	if visual_only:
		return
	var src = caster if (caster != null and is_instance_valid(caster)) else null
	for e in Game.enemies_of(team):
		if e.is_structure or e.is_ward or not e.alive:
			continue
		if Game.flat_dist(global_position, e.global_position) > ability.radius + e.radius:
			continue
		if dps > 0.0:
			if Game.synergies != null and not _stunned.has(e):
				Game.synergies.on_ability_hit(src, e)
			var dealt: float = e.take_damage(AbilityRunner.damage_against(dps * TICK, e, ability), src, AbilityRunner.damage_type_of(ability))
			AbilityRunner.apply_talent_hit(src, e, ability, dps * TICK, dealt)
			AbilityRunner.notify_hit(src, e)
			Relics.on_ability_hit(src, e, ability)
		if ability.slow_pct > 0.0:
			e.apply_slow(ability.slow_pct, maxf(ability.slow_duration, TICK + 0.1))
			if e.cc_by != src or not e.cc_was_stun:
				e.mark_cc(src, maxf(ability.slow_duration, TICK + 0.1), false)
		if ability.stun_duration > 0.0 and not _stunned.has(e):
			_stunned[e] = true
			e.apply_stun(ability.stun_duration)
			e.mark_cc(src, ability.stun_duration, true)
		if ability.silence_duration > 0.0:
			e.apply_silence(maxf(ability.silence_duration, TICK + 0.1))
		if ability.ground_duration > 0.0:
			e.apply_grounded(maxf(ability.ground_duration, TICK + 0.1))
