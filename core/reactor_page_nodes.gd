class_name ReactorPageNodes
extends RefCounted
## Reactor page effects: Tree nodes with effects (not plain stats) and Strains. Lane: tree effects.
## ReactorPage calls every hook below for each Voyager with a page; check
## ReactorPage.has(champ, id) first and do nothing otherwise. Numbers come
## from data/reactor_page.tres through ReactorPage.value(champ, id, key);
## keep per-Voyager state in ReactorPage.state(champ). Server-side
## simulation only: visuals go through Game.fx (kind "reactor").

## Your ability hit `target` for `dealt` (after resists).
static func on_ability_hit(caster, target, a: AbilityData, dealt: float) -> void:
	pass


## An attack of yours landed on `target` for `dealt`.
static func on_attack_landed(champ, target, dealt: float) -> void:
	pass


## You took `amount` damage (after resists) from `source`.
static func on_damaged(champ, amount: float, source) -> void:
	pass


## You killed (assist false) or helped kill (assist true) enemy Voyager `victim`.
static func on_takedown(champ, victim, assist: bool) -> void:
	pass


## Allied Voyager `ally` killed enemy Voyager `victim` (called for every other living ally of the killer).
static func on_ally_takedown(champ, ally, victim) -> void:
	pass


## Your team killed an epic monster and you took part (relic-gate rules for credit).
static func on_epic_kill(champ, monster) -> void:
	pass


## One of your own abilities or spells moved you `distance` meters (dash, blink, jump; called once when the move ends).
static func on_self_moved(champ, distance: float) -> void:
	pass


## You cast ability `a`.
static func on_ability_cast(champ, a: AbilityData) -> void:
	pass


## You used utility spell `spell` (SpellData).
static func on_spell_cast(champ, spell) -> void:
	pass


## You spent `amount` mana.
static func on_mana_spent(champ, amount: float) -> void:
	pass


## Your recall finished.
static func on_recall_done(champ) -> void:
	pass


## You took the last hit on a jungle camp or Salvage drone.
static func on_camp_cleared(champ, camp) -> void:
	pass


## You respawned.
static func on_respawn(champ) -> void:
	pass


## Server sim, every 0.25 s for each living Voyager with a page.
static func tick(champ, delta: float) -> void:
	pass


## Multiplier on damage `src` deals to `target` (before resists).
static func damage_dealt_mult(src, target, amount: float, kind: int, from_ability: bool) -> float:
	return 1.0


## Multiplier on damage `champ` takes from `source` (before resists).
static func damage_taken_mult(champ, source, amount: float, kind: int) -> float:
	return 1.0


## Multiplier on heals and shields `champ` receives.
static func heal_received_mult(champ, source) -> float:
	return 1.0


## Multiplier on gold from `source_kind` ("camp", "drone", "minion", "champion", ...).
static func gold_mult(champ, source_kind: String) -> float:
	return 1.0


## Flat gold added to a reward (e.g. "assist").
static func bonus_gold(champ, source_kind: String, victim) -> float:
	return 0.0


## Multiplier on utility spell cooldowns.
static func spell_cooldown_mult(champ) -> float:
	return 1.0


## Seconds added to the recall channel (negative = faster).
static func recall_time_delta(champ) -> float:
	return 0.0


## Multiplier on the respawn timer.
static func respawn_mult(champ) -> float:
	return 1.0


## Seconds added to wards this Voyager places.
static func ward_life_bonus(champ) -> float:
	return 0.0


## Multiplier on knock-up and knockback distance on this Voyager.
static func displacement_mult(champ) -> float:
	return 1.0


## Flat move speed added right now (conditional speed: off-lane, chasing, fading boosts).
static func move_speed_bonus(champ) -> float:
	return 0.0
