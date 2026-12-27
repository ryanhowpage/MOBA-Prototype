class_name ChampionData
extends Resource
## Stats for one champion. Edit the .tres files in this folder (in the Godot
## inspector or a text editor) to rebalance without touching code.

@export var display_name := "Voyager"
@export var champion_class := "Marksman"
@export var secondary_class := ""
@export var color_tint := Color(1, 1, 1)
## The pattern drawn over color_tint on cards and swatches (VoyagerSwatch).
## Voyagers whose colors share a hue family must have different marks.
@export_enum("solid", "stripes", "chevrons", "dots", "checks", "waves", "dial_ticks", "peaks", "teeth") var color_mark: String = "solid"

@export_group("Story")
## Short descriptor shown under the name, e.g. "Courier pilot".
@export var title := ""
## Halcyon, Kestrel, Drifter (corridor freelancer) or Home (came through
## the relay from the home side: Astronaut). Story only: any
## champion can play for either team.
@export_enum("Halcyon", "Kestrel", "Drifter", "Home") var faction: String = "Drifter"
## One or two sentences of background.
@export_multiline var lore := ""
## Full backstory (a few short paragraphs, blank line between them), shown
## on the main menu's Voyagers screen. The source text lives in
## docs/lore/src/backstories_*.py; docs/lore/src/build.py --sync-data
## writes it here.
@export_multiline var backstory := ""
## The Voyager's part in the main story: "" (wider cast), "Narrator"
## (Astronaut) or "Main character". Shown on the Voyagers screen.
@export var story_role := ""
## How the champion plays, in a sentence or two, for the pick screen.
@export var free_ult_rank := false
@export_multiline var description := ""

@export_group("Health and mana")
@export var max_hp := 600.0
@export var hp_per_level := 95.0
@export var hp_regen := 1.5
@export_enum("mana", "shark_bar") var resource_kind := "mana"
@export var max_mana := 300.0
@export var mana_per_level := 20.0
@export var mana_regen := 3.0
## Mana regen gained per level after 1 (so regen keeps up with the growing pool).
@export var mana_regen_per_level := 0.0

@export_group("Attack")
@export var attack_damage := 58.0
@export var ad_per_level := 3.0
## Basic attack profile and flat speed bonus while in Condensed Form.
@export var form_attack_range := 0.0
@export var form_attack_speed_pct := 0.0
@export var form_move_speed := 0.0
@export var attack_speed := 0.68
@export var attack_range := 5.5
@export var windup_fraction := 0.18
@export var projectile_speed := 22.0

@export_group("Critical hits")
## Starting crit stats (core/crits.gd). Every champion on the current roster
## leaves these at 0: crit comes from items. Set them only for a champion
## designed to start with some. Chances are 0-1 (0.1 = 10%); crit damage
## adds to the base multiplier in data/crit_rules.tres (0.2 = +20%).
@export var crit_chance := 0.0
@export var crit_damage := 0.0
@export var spell_crit_chance := 0.0
@export var spell_crit_damage := 0.0

@export_group("Defense and movement")
## Reduces kinetic damage (auto-attacks, most Kinetic-scaling abilities).
@export var armor := 25.0
@export var armor_per_level := 4.0
## Reduces energy damage (Energy-scaling abilities, towers, caster minions).
## Class defaults: Tank 32 +2.0, Engage 32 +1.75, Fighter 32 +1.5, Warden 30
## +1.75, Assassin 30 +1.25, Mage and Enchanter 30 +1.0, Marksman 28 +1.0.
@export var energy_resist := 30.0
@export var energy_resist_per_level := 1.25
@export var move_speed := 3.4
## Move speed gained per level after the first (Meridian). 0 for most Voyagers.
@export var move_speed_per_level := 0.0
## How far this champion reveals enemies through the fog of war.
@export var sight_radius := 10.0

@export_group("Abilities")
## AbilityData resources, in Q, W, E, R order. R is the ultimate.
@export var abilities: Array = []
## Hornet and Carapace Q/W/E, in brood order.
@export var brood_variants: Array[AbilityData] = []
## Always-on effect (PassiveData). Optional.
@export var passive: PassiveData = null
## A pet that fights beside this champion (Goobler's the Pickler). Optional; see
## data/pet_data.gd and entities/pet.gd.
@export var pet: PetData = null
## Bots put skill points into abilities in this order once they have one
## rank in each basic ability (R always comes first when it can be ranked).
## Empty = Q, W, E order.
@export var skill_priority: PackedStringArray = PackedStringArray()
## TalentTier resources. Empty = the default talents in data/leveling.tres.
@export var talents: Array = []


## Share of this champion's damage sources that are energy, from 0 to 1:
## each damaging ability counts once, and auto-attacks count once as kinetic.
## Bots use it to pick armor or energy resist (Shop.recommended_build).
func energy_damage_share() -> float:
	if _energy_share < 0.0:
		_energy_share = _work_out_energy_share()
	return _energy_share


var _energy_share := -1.0 # Kept after the first ask: the kit never changes.


func _work_out_energy_share() -> float:
	var energy := 0.0
	var total := 1.0
	for a in abilities:
		if not (a is AbilityData) or not a.deals_damage():
			continue
		total += 1.0
		if a.damage_type_id() == Unit.DMG_ENERGY:
			energy += 1.0
	return energy / total


func attack_style() -> String:
	return "Melee" if attack_range < 3.0 or (passive != null and passive.effect == "tip_weight") else "Ranged"


func class_and_style() -> String:
	return "%s · %s" % [champion_class, attack_style()]


## The rank `a` has before any skill point is spent: 1 for an ability that needs
## none ("innate" in its kit_flags) and for an ultimate with free_ult_rank.
func starting_rank(a: AbilityData) -> int:
	return 1 if "innate" in a.kit_flags or (a.key == "R" and free_ult_rank) else 0


## Abilities in the order shown by the browser and draft hover card.
func inspection_entries() -> Array:
	var entries := []
	if passive != null:
		entries.append(passive)
	for ability in abilities:
		if ability != null:
			entries.append(ability)
	for ability in abilities:
		if ability != null and ability.form_variant != null:
			entries.append(ability.form_variant)
	for ability in brood_variants:
		if ability != null:
			entries.append(ability)
	return entries


## "glass" for data/glass.tres: the id files, icons and effects are named by.
func id() -> String:
	return resource_path.get_file().get_basename()
