class_name SpellData
extends AbilityData
## A utility spell (data/spells/). Every player takes two at champion select,
## on D and F, from a pool open to every champion (abilities/spells.gd loads
## them). A spell is an AbilityData, so blink and haste spells reuse those
## kinds through AbilityRunner; the spell-only kinds run in
## abilities/spell_runner.gd:
## medkit:       heals the caster and the most hurt allied champion within
##               `radius` (by share of health missing) for damage, and gives
##               both `move_speed_pct` for `duration` seconds.
## team_shield:  shields the caster and every allied champion within `radius`
##               for damage, for `duration` seconds.
## burn:         marks the enemy champion nearest the cursor within cast_range:
##               damage over `duration` seconds, revealed (`reveal`), healing
##               cut by `wound_pct`.
## jammer:       the enemy champion nearest the cursor within cast_range is
##               slowed (slow_pct), deals `damage_dealt_cut` less damage and
##               takes `damage_taken_pct` more, for `duration` seconds.
## cleanse:      removes stuns, slows and silences on the caster, then makes it
##               immune to new ones for `immunity` seconds. Usable while stunned.
## salvage_claw: damage to the monster, Salvage drone or enemy minion nearest
##               the cursor within cast_range (never a champion); heals the
##               caster `heal_max_hp_pct` of its max health. While equipped
##               it also gives jungle_hp_regen / jungle_mana_regen in the jungle.
## transit:      channels `delay` seconds, then moves the caster to the allied
##               tower (recaptured ruins included) or allied ward nearest the
##               cursor. Damage cancels it. Usable from `usable_from` seconds.
## revive:       usable only while dead: respawn at once in your fountain.
##
## Numbers: `damage` grows by `damage_per_level` for each champion level above
## 1. Cooldowns are fixed (ability haste doesn't touch them) and start ready,
## except that a spell with `usable_from` can't be used before that match time.
## A spell has no ranks and costs no mana.

## Stable id, used by champion select, bots and the network ("jump_drive").
@export var id := ""
## A word or two for small boxes (scoreboard, the cooldown line).
@export var short_name := ""
## What it's for, shown on the pick screen: "Escape, or close the gap".
@export_multiline var purpose := ""
@export var color := Color(0.55, 0.8, 1.0)

@export_group("Spell numbers")
## Added to damage (heal, shield) for each champion level above 1.
@export var damage_per_level := 0.0
## burn: healing cut on the target (0.4 = 40% less healing).
@export var wound_pct := 0.0
## burn: the target is visible to the caster's team while it burns.
@export var reveal := false
## jammer: the target deals this much less damage (0.2 = 20% less).
@export var damage_dealt_cut := 0.0
## jammer: the target takes this much more damage (0.12 = 12% more).
@export var damage_taken_pct := 0.0
## cleanse: seconds of immunity to new stuns, slows and silences.
@export var immunity := 0.0
## salvage_claw: heals the caster this share of its max health.
@export var heal_max_hp_pct := 0.0
## Passive while equipped: extra health and mana regen per second whenever
## the holder is in the jungle (Champion.in_jungle). Salvage Claw uses it.
@export var jungle_hp_regen := 0.0
@export var jungle_mana_regen := 0.0
## Match time (seconds) before which the spell can't be used (Relay Transit).
@export var usable_from := 0.0


## The heal, shield or damage at `champion_level`.
func amount_at(champion_level: int) -> float:
	return damage + damage_per_level * float(maxi(champion_level, 1) - 1)
