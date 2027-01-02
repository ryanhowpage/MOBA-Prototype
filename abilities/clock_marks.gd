class_name ClockMarks
extends RefCounted
## Authoritative clocks for one Epoch. Each target has its own expiry and chimes.

var active := {}
var death_damage := -1.0
var time := 0.0
var midnights: Array[Dictionary] = []
var strike_hit := AbilityData.new()


func _init() -> void:
	strike_hit.key = "passive"
	strike_hit.display_name = "Strike the Hour"
	strike_hit.damage_type = "energy"


func mark(source, target, ability: AbilityData) -> void:
	var passive: PassiveData = source.data.passive
	var clock: Dictionary = active.get(target, {})
	if clock.is_empty():
		clock = {"end": time + passive.duration, "chimes": 1}
		if not source.alive and death_damage >= 0.0:
			clock["frozen_damage"] = death_damage
		active[target] = clock
	else:
		clock.end = minf(time + passive.stack_duration, clock.end + ability.clock_extend)
		clock.chimes = mini(passive.count, clock.chimes + ability.clock_chimes)
	Game.emit_fx("passive", source, target.global_position, {"effect": "clock", "target": target, "n": clock.chimes, "dur": clock.end - time})


func freeze_damage(source) -> void:
	death_damage = source.data.passive.amount_for(source)
	for clock in active.values():
		if not clock.has("frozen_damage"):
			clock["frozen_damage"] = death_damage


func start_midnight(ability: AbilityData) -> void:
	midnights.append({"end": time + ability.delay, "ability": ability})


## Drops any Midnight still winding up (Epoch died or entered stasis). Clocks
## already placed keep running.
func cancel_midnights() -> void:
	midnights.clear()


func tick(source, delta: float) -> void:
	var until := time + delta
	while not midnights.is_empty() and midnights[0].end <= until:
		var cast: Dictionary = midnights.pop_front()
		time = cast.end
		_expire(source)
		var ability: AbilityData = cast.ability
		for target in active.keys():
			if _can_strike(target) and Game.flat_dist(source.global_position, target.global_position) <= ability.radius:
				_strike(source, target, ability.strike_mult)
	time = until
	_expire(source)


func _expire(source) -> void:
	for target in active.keys():
		if not is_instance_valid(target) or not target.alive:
			active.erase(target)
		elif active.has(target) and active[target].end <= time:
			_strike(source, target, 1.0)


func _can_strike(target) -> bool:
	return is_instance_valid(target) and target.alive and active.has(target)


func _strike(source, target, mult: float) -> void:
	if not _can_strike(target):
		return
	var clock: Dictionary = active[target]
	active.erase(target)
	var damage: float = clock.get("frozen_damage", source.data.passive.amount_for(source))
	Game.emit_fx("passive", source, target.global_position, {"effect": "strike", "target": target, "n": clock.chimes, "mult": mult})
	AbilityRunner.hit(source, target, damage * clock.chimes * mult, strike_hit)


func wants_midnight(source, ability: AbilityData) -> bool:
	var count := 0
	for enemy in Game.visible_enemies_of(source.team):
		if not enemy.counts_as_voyager() or not active.has(enemy) or Game.flat_dist(source.global_position, enemy.global_position) > ability.radius:
			continue
		var raw: float = source.data.passive.amount_for(source) * active[enemy].chimes * ability.strike_mult
		count += 1
		if count >= 2 or source.damage_after_resist(raw, enemy, Unit.DMG_ENERGY) >= enemy.hp + enemy.shield:
			return true
	return false
