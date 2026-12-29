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
var shard_targets := {}
var echo_damage := 0.0
## Spell crit, rolled once when the zone is made: it crits for its whole
## duration or not at all.
var crit := false
## Online clients draw the zone; the server deals its damage.
var visual_only := false


func setup(c, damage_per_second: float, ab: AbilityData) -> void:
	caster = c
	team = c.team
	dps = damage_per_second
	ability = ab
	_next_tick = ab.delay
	crit = damage_per_second > 0.0 and Crits.roll_spell(c)


func _ready() -> void:
	LoreBondsA.field_ready(self)
	if fx_style == "":
		fx_style = FxCatalog.key_for(caster, ability)
	if AbilityFx.enabled():
		AbilityFx.dress_field(self)


func _process(delta: float) -> void:
	if ability.follow_caster and is_instance_valid(caster):
		global_position = Vector3(caster.global_position.x, 0.0, caster.global_position.z)
	_time += delta
	if _time < ability.delay:
		return
	while _time >= _next_tick and _next_tick < ability.delay + ability.duration - 0.000001:
		var old_origin = AirlockKit.effect_origin
		AirlockKit.effect_origin = global_position
		_tick()
		AirlockKit.effect_origin = old_origin
		_next_tick += TICK
	if _time >= ability.delay + ability.duration:
		if not visual_only and ability.kit_zone == "full_eclipse" and ability.end_burst and not is_queued_for_deletion():
			EclipseKits.eclipse_echo(self)
		queue_free()


func _tick() -> void:
	if visual_only:
		return
	var src = caster if (caster != null and is_instance_valid(caster)) else null
	if ability.display_name == "Spore Cloud" and is_instance_valid(src):
		LoreBondsC.garden(self)
	if ability.ally_heal_max_hp_pct > 0.0 and _next_tick < ability.delay + ability.duration:
		# Mender Pylon: allies inside regenerate a share of max health.
		for u in Game.units:
			if is_instance_valid(u) and u.alive and u.is_champion and u.team == team \
					and Game.flat_dist(global_position, u.global_position) <= ability.radius + u.radius:
				var amount: float = u.max_hp * ability.ally_heal_max_hp_pct * TICK
				u.heal(AbilityRunner.ally_amount(src, u, amount), src)
	for e in Game.enemies_of(team):
		if e.is_structure or e.is_ward or not e.alive or AirlockKit.separated(global_position, e.global_position):
			continue
		if Game.flat_dist(global_position, e.global_position) > ability.radius + e.radius:
			continue
		var can_proc: bool = e.is_proc_target()
		var parried: bool = dps > 0.0 and e.can_parry_hit(src)
		var affects_enemy: bool = dps > 0.0 or ability.slow_pct > 0.0 or ability.stun_duration > 0.0 \
				or ability.silence_duration > 0.0 or ability.ground_duration > 0.0 \
				or (e.is_champion and (ability.heal_cut_pct > 0.0 or ability.zone_cut_pct > 0.0))
		if not parried and can_proc and affects_enemy and Game.synergies != null and not _stunned.has(e):
			Game.synergies.on_ability_hit(src, e, ability)
		if dps > 0.0:
			var amount := AbilityRunner.damage_against(dps * TICK, e, ability)
			var crit_here: bool = crit and can_proc
			if crit_here:
				amount *= Crits.spell_mult_on(src, e)
			Unit.pending_crit = Crits.SPELL if crit_here else Crits.NONE
			var was_source = Unit.pending_source
			Unit.pending_source = ability
			var dealt: float = e.take_damage(amount, src, AbilityRunner.damage_type_of(ability))
			Unit.pending_source = was_source
			Unit.pending_crit = Crits.NONE
			# take_damage resolves the counter. Only this tick is blocked.
			if parried:
				continue
			if can_proc:
				AbilityRunner.apply_talent_hit(src, e, ability, dps * TICK, dealt, self)
				AbilityRunner.notify_hit(src, e)
				Relics.on_ability_hit(src, e, ability, dealt)
				ReactorPage.on_ability_hit(src, e, ability, dealt)
		if not can_proc:
			continue
		if dps <= 0.0 and ability.heal_cut_pct > 0.0 and e.is_champion:
			# A damage-free field that only wounds (Quarantine Field).
			e.apply_wounds(ability.heal_cut_pct, maxf(ability.heal_cut_duration, TICK + 0.1))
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
	if ability.kit_zone != "":
		EclipseKits.field_tick(self, TICK)
