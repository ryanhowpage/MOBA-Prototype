class_name OortKit
extends VoyagerKit
## Oort: Fling Shard throws one of the shards that orbit her, so the ice that
## attacks no longer protects. With none at hand it is loose ice, which hits for
## less. Everything else she has runs by its own kind; the shards themselves are
## in abilities/orbit_belt.gd.

var _loose := false


## A whole shard circles her: not broken, and not lent to an ally.
func at_hand() -> bool:
	return is_instance_valid(c.belt) and c.belt.alive_count() > 0 and c.belt.current_host() == c


func pay(a: AbilityData) -> void:
	if a.key != "Q":
		return
	if at_hand():
		c.belt.break_one()
	else:
		moment("loose", "Q", c)


func tune(a: AbilityData) -> void:
	if a.key == "Q" and _loose:
		var share := a.num("loose_share")
		a.damage *= share
		a.ap_ratio *= share


func tick(_delta: float) -> void:
	_look()


func present(_delta: float) -> void:
	_look()


func _look() -> void:
	if at_hand() == _loose:
		_loose = not _loose
		c._refresh_ability("Q")


## Keeps the last shard while an enemy who throws skillshots stands near, unless
## it would finish somebody.
func bot_keeps(ai, key: String) -> bool:
	if key != "Q" or not at_hand() or c.belt.alive_count() > 1:
		return false
	var a: AbilityData = c.abilities["Q"]
	if ai._enemy_valid() and ai.enemy.counts_as_voyager() \
			and c.damage_after_resist(AbilityRunner.scaled_damage(c, a), ai.enemy, a.damage_type_id()) >= ai.enemy.hp + ai.enemy.shield:
		return false
	for e in ai._visible_enemies():
		if e is Champion and Game.flat_dist(e.global_position, c.global_position) <= 10.0 \
				and e.abilities.values().any(func(b): return b.kind in ["skillshot", "hook"]):
			return true
	return false
