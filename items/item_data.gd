class_name ItemData
extends Resource
## One item. Every number lives in the .tres files under data/items/, so items
## can be rebalanced without code changes. Stat fields add to the champion's
## stats through Champion.recalculate_stats(); `effect` names a passive that
## Inventory runs, tuned by `effect_params`.
##
## Effects:
##   dense_matter: raises total NRG by ability_power_pct.
##   fusion_output: adds mana_ratio of final max mana as NRG.
##   seam_finder: bonus kinetic damage against healthier enemy Voyagers (max HP).
##   punch_through: extra pen on attack crits.
##   half_phased: extra pen after each group of `attacks` basic hits on enemy Voyagers.
##   piercing_beat: bonus energy damage against shields only.
##   split_plating: attack crits remove armor per stack for duration, up to max_stacks.
##   utility_quest: earns gold from hitting enemy champions and from enemy
##                  minions that die near you without your last hit; at
##                  `gold_to_upgrade` it pays `completion_gold` and turns into
##                  `upgrades_to` in the ward slot. While held it also pays
##                  `passive_gold` every `passive_gold_interval` seconds (on top
##                  of base passive income; not counted toward the quest).
##                  Params: gold_per_champion_hit, hit_cooldown, gold_per_minion,
##                  radius, gold_to_upgrade, passive_gold, passive_gold_interval,
##                  completion_gold.
##   wounds:        your damage to enemy champions cuts their healing.
##                  Params: heal_reduction (0-1), duration.
##   razorwire:     an enemy Voyager whose basic attack hits you takes
##                  `thorns` + `thorns_bonus_armor_ratio` x your bonus armor
##                  as kinetic damage and is wounded (heal_reduction for
##                  duration). Stunning an enemy Voyager wounds them
##                  stun_heal_reduction for stun_duration.
##   wind_back:     ultimate casts shorten new basic cooldowns for a time.
##   spare_cells:   ultimate casts restore health over time.
##   drink_deep:    drain and lifesteal heal more against low-health enemies.
##   swarm_reserve: excess lifesteal builds a capped shield.
##   backscatter:   spell drain restores mana based on actual healing.
##   overdraw:      spell drain heals more at low health.
##   cell_reserve:  low health grants a shield based on max mana.
##   last_stand:    dropping below a health share grants a shield.
##                  Params: hp_threshold (0-1), shield, shield_per_level,
##                  duration, cooldown.
##   ward:          ward-slot item that places wards (key 7). Charges refill
##                  over time. Params: charges, start_charges, recharge_time,
##                  duration, sight_radius, reveal_radius (how close an enemy
##                  must be to see it), place_range, max_active (oldest is
##                  removed past this), hits_to_kill, kill_gold. Optional:
##                  trickle_gold, trickle_radius: gold when an enemy minion
##                  dies that near you without your last hit (no quest item held).
##                  passive_gold, passive_gold_interval: income while held,
##                  like the utility quest item's (no quest item held).
##   roaming:       bonus move speed after a while without dealing or taking
##                  damage, lost as soon as you fight.
##                  Params: out_of_combat_delay, bonus_move_speed.
##   restore:       a consumable (tier "consumable"). Using it (the number
##                  key of its item slot) spends one from the stack and restores
##                  health and/or mana over time. Params: hp, mana (totals
##                  restored), duration, cooldown (seconds before another of
##                  the same item can be used).
##   energy_shred:  your energy damage to an enemy champion lowers their
##                  energy resist (does not stack; a new hit refreshes it).
##                  Params: amount, duration.
##   capacitor_tap: first Voyager hit per cast adds kinetic damage from max mana.
##   chill_vent:    ability hits slow attack speed with a cooldown per Voyager.
##   fault_line:    distinct casts in a window deal max-health energy damage.
##   ravenous:      ability hits stack temporary attack damage.
##   surge_guard:   close ability hits grant temporary damage reduction.
##   nova_burst:    spell crits splash same-type damage around a Voyager.
##   peak_output:   spell crits refund the casting ability once per cast.
##   void_hunger:   amplify ability damage and spell drain against Voyagers.
##   energy_burst:  your first energy hit on an enemy champion every
##                  `cooldown` seconds deals extra energy damage.
##                  Params: damage, ap_ratio, cooldown.
##   frost_slow:    your kinetic damage to an enemy champion slows them, at
##                  most once every `cooldown` seconds.
##                  Params: slow_pct (0-1), duration, cooldown.
##   drag_field:    your energy damage to an enemy champion slows them and
##                  speeds you up, at most once every `cooldown` seconds.
##                  Params: slow_pct (0-1), duration, move_speed (m/s),
##                  haste_duration, cooldown.
##   recharge_loop: attacks on Voyagers refund a share of Q/W/E once per cooldown.
##   hot_barrel:    every 'hits' attacks deal bonus energy damage.
##   thermal_bite:  consecutive hits burn for max_hp_pct over duration.
##   target_overlay: attack crits mark for duration, giving allies amp damage.
##   riot_control:  being attacked primes kinetic damage and a slow.
##   reverse_polarity: ability damage primes energy damage and a heal.
##   scatter_field: cut incoming ability damage and prime the next ability hit.
##   starless:      Nebula-Touched items (unique_group "starless", one per
##                  Voyager). After `shroud_time` seconds unseen by every enemy
##                  team, your next hit on an enemy Voyager while still unseen
##                  or within `window` seconds of being seen again is a
##                  Starless hit (at most once every `cooldown` seconds). It
##                  caps the target's sight at `sight_cap_radius` m for
##                  `sight_cap_duration` s, then does what `starless` names:
##                    "bonus_damage": bonus_pct of the hit again, same type.
##                    "brand": marks the target for brand_duration s; your
##                      hits on it deal brand_max_hp_ratio of its max health
##                      (at most every brand_interval s).
##                    "shred": shred_stacks armor shred stacks of
##                      shred_pct_per each (up to shred_max_stacks) for
##                      shred_duration s.
##                    "ground": grounds enemies within ground_radius m of the
##                      target for ground_duration s and shields you for
##                      shield + shield_per_level * level for shield_duration s.
##                    "isolated": bonus_pct of the hit again if the target has
##                      no allied Voyager within isolated_radius m.
##   stacking_resist: each hit you take from an enemy champion adds a stack
##                  of armor and energy resist; all stacks fall off together
##                  `duration` seconds after the last hit.
##                  Params: armor_per_stack, energy_resist_per_stack,
##                  max_stacks, duration.
##   null_ward:     a consumable (tier "consumable") that plants a Null Buoy
##                  (entities/null_buoy.gd) at the cursor when its item key is
##                  pressed: a visible counter-ward with true sight that
##                  blinds enemy wards it sees and stands until destroyed.
##                  Params: sight_radius, place_range, max_active (oldest is
##                  removed past this), hits_to_kill, kill_gold, kill_reveal.
##   sweep:         a consumable that fires a sweep at the cursor when its item
##                  key is pressed: a scan probe (entities/scan_probe.gd) that
##                  sees everything in `radius` with true sight for `duration`
##                  seconds after `arm_delay`, and blinds enemy wards it sees.
##                  Params: radius, place_range, arm_delay, duration.
##   sweeper:       a ward-slot item that sweeps instead of placing wards
##                  (key 7, same charges as "ward"). Params: charges,
##                  start_charges, recharge_time, radius, place_range,
##                  arm_delay, duration, sight_radius (the key-held preview).
##   minion_bonus:  basic attacks deal `damage` bonus kinetic damage to minions.
##   on_hit:        basic attacks deal bonus damage on hit: `damage` +
##                  `ap_ratio` x NRG + `base_ad_ratio` x base KIN +
##                  `self_max_hp_ratio` x your max health +
##                  `target_hp_ratio` x the target's current health (at least
##                  `min_damage`; at most `max_vs_units` to minions and
##                  monsters). `damage_type` "kinetic" or "energy".
##   spin_up:       each hit on an enemy Voyager adds `as_per_stack` attack
##                  speed for `duration` s, up to `max_stacks`; at max stacks
##                  attacks deal `max_damage` bonus kinetic damage on hit.
##   primer:        after you cast an ability, your next attack within
##                  `window` s deals bonus damage (`base_ad_ratio` x base KIN
##                  + `damage` + `ap_ratio` x NRG, `damage_type`), at most
##                  every `cooldown` s.
##   burn:          ability damage to an enemy Voyager burns them for
##                  `duration` s: per second `damage` + `ap_ratio` x NRG +
##                  `max_hp_ratio` x their max health (energy). A new hit
##                  refreshes it. Burning enemies take `amp_pct` more energy
##                  damage from you.
##   immolate:      in combat, enemies within `radius` m take per second
##                  `damage` + `ap_ratio` x NRG + `bonus_hp_ratio` x your bonus
##                  health (energy); minions and monsters take `unit_mult`
##                  times that. You heal `heal_share` of what Voyagers take.
##                  Your ability hits on enemy Voyagers in range deal
##                  `ability_bonus` more energy damage.
##   crit_haste:    attack crits give `move_speed` m/s for `duration` s.
##   crit_bounce:   attack crits hit the nearest other enemy within `radius`
##                  m for `share` of the hit.
##   crit_execute:  attack crits on enemy Voyagers below `hp_threshold`
##                  health deal `bonus_pct` more.
##   crit_heal:     lifesteal from attack crits heals `bonus_pct` more.
##   lifeline:      dropping below `hp_threshold` health gives `lifesteal`
##                  more lifesteal and `move_speed` m/s for `duration` s
##                  (`cooldown`).
##   aura:          allied Voyagers within `radius` m (not you) get the
##                  stats in effect_params["stats"].
##   support_haste: your heals and shields on allies give them `move_pct`
##                  move speed for `duration` s.
##   hit_haste:     damaging an enemy Voyager gives you `move_speed` m/s for
##                  `duration` s.
##   cast_haste:    ability damage to an enemy Voyager gives you `move_pct`
##                  move speed for `duration` s.
##   takedown_haste: a takedown gives `move_speed` m/s for `duration` s.
##   momentum:      moving builds up to `max_move_speed` m/s over
##                  `build_time` s; your next hit on an enemy Voyager at full
##                  momentum slows it `slow_pct` for `slow_duration` s, deals
##                  `damage` + `damage_per_level` x level kinetic damage and
##                  resets it.
##   shroud_heal:   damage from an enemy Voyager (or its pet) heals
##                  `missing_pct` of missing health over `duration` s.
##   low_hp_power:  your heals and shields on allies below `hp_threshold`
##                  health are `bonus_pct` stronger.
##   conduit:       your heals and shields on an ally give them
##                  `attack_speed_pct` attack speed and `damage` + `ap_ratio` x
##                  your NRG energy damage on hit for `duration` s.
##   overflow:      healing past an ally's max health becomes a shield of
##                  `share` of the excess (at most `cap` + `cap_ap_ratio` x
##                  NRG) for `duration` s.
##   bond:          the ally you last healed or shielded gets the stats in
##                  effect_params["stats"] while within `radius` m of you.
##   chime:         healing or shielding an ally refunds `mana_refund` of
##                  that ability's mana cost and cuts your other basic
##                  cooldowns by `cooldown_cut` s (at most every `cooldown` s).
##   censer:        your damaging abilities mark enemy Voyagers for
##                  `duration` s; an ally who hits a marked enemy heals
##                  `heal` + `heal_ap_ratio` x your NRG, once per mark.
##   recovery:      after `delay` s without taking damage, regenerate
##                  `max_hp_pct` of max health per second.
##   attacker_slow: enemy Voyagers whose basic attacks hit you lose
##                  `attack_speed_pct` attack speed for `duration` s.
##   crit_guard:    critical hits (attack and spell) deal `crit_damage_cut`
##                  less damage to you, never less than a normal hit.
##   slow_ground:   when you slow an enemy, they are also grounded for
##                  `ground_duration` s (at most every `cooldown` s each).
##   unyielding:    when stunned or rooted, gain `resist` Kinetic and Energy
##                  Resist for `duration` s.
##   reactive:      after taking `threshold` damage from enemy Voyagers within
##                  `window` s, pulse `damage` + `bonus_hp_ratio` x bonus
##                  health energy damage within `radius` m and slow
##                  `slow_pct` for `slow_duration` s (`cooldown`).
##   opener:        your first hit on an enemy Voyager you haven't damaged in
##                  `reset_time` s deals `damage` + `bonus_ad_ratio` x bonus
##                  KIN more kinetic damage.
##   takedown_refund: takedowns and assists refund `share` of your basic
##                  ability cooldowns.
##   double_tap:    hitting an enemy Voyager with two different abilities
##                  within `window` s deals `damage` + `ap_ratio` x NRG energy
##                  damage (`cooldown`).
##   bailout:       dropping below `hp_threshold` health removes slows and
##                  gives `move_pct` move speed for `duration` s (`cooldown`).
##   execute:       up to `max_bonus` more damage to enemy Voyagers by their
##                  missing health (full at `full_at` health or less).
##   forge_core:    the Forge Core (tier "consumable"): buying it with a full
##                  completed build offers two random permanent stats (see
##                  ForgeRules, data/items/forge_rules.tres).
##   grounding:     dropping below `hp_threshold` health gives a shield of
##                  `shield` + `shield_per_level` x level that absorbs only
##                  `damage_type` ("kinetic" or "energy") damage, for
##                  `duration` s, at most every `cooldown` s.
##   dash_guard:    starting a dash or blink cuts `damage_type` damage you
##                  take by `reduction` for `duration` s, at most every
##                  `cooldown` s (each item on its own cooldown).
##   enemy_aura:    enemy Voyagers within `radius` m get `stats` (e.g.
##                  {"armor": -8.0}) while in range, as timed stats under
##                  `key`. Copies of one key never stack, and a bigger
##                  effect already under that key wins until it runs out.
##   none:          no passive.
##
## Actives: pressing the slot key for an item with `active` set runs its AbilityData through
## AbilityRunner, like a champion ability, with no mana cost and a fixed
## cooldown (ability haste does not shorten it). The cooldown starts ready
## when the item is bought. ShopRules.max_active_items caps how many a
## champion can hold (6, every item slot, so in practice no cap).
##
## Consumables: tier "consumable" items take one item slot as a stack
## (Inventory.counts) of up to `max_stack`. They give no stats while held and
## are never part of item builds.

## Stat fields summed by Inventory.stat_totals(), in display order.
const STAT_FIELDS := [
	"attack_damage", "attack_speed_pct", "armor_pen", "flat_armor_pen", "lifesteal",
	"ability_power", "energy_pen", "flat_energy_pen", "ability_haste", "max_hp", "armor",
	"energy_resist", "max_mana",
	"hp_regen", "mana_regen", "move_speed", "heal_shield_power",
	"crit_chance", "crit_damage", "spell_crit_chance", "spell_crit_damage",
	"tenacity", "spell_drain", "max_hp_pct", "ability_power_pct",
]
const TIERS := ["consumable", "starter", "component", "advanced", "completed"]

@export var id := ""
@export var display_name := "Item"
@export_enum("consumable", "starter", "component", "advanced", "completed") var tier: String = "component"
## Total price. Buying with owned components charges only the difference.
@export var cost := 0
## Ids of the items this one is built from. Repeat an id to need two.
@export var recipe: Array = []
## What the item is for, in five words or fewer.
@export var identity := ""
## Square picture shown in the shop and the item bar (art/items/<id>.png).
## Without one the UI falls back to the item's name.
@export var icon: Texture2D
## Longer text for the shop panel, mainly to explain the effect.
@export_multiline var description := ""
## A champion can hold only one copy.
@export var unique := false
## A champion can hold only one item from each non-empty group (for example
## "boots"). Upgrading an item into another of the same group is allowed.
@export var unique_group := ""
## Goes in the ward slot instead of one of the six item slots.
@export var ward_slot := false
## False for items you can only get another way (quest rewards).
@export var purchasable := true
## Consumables only: how many one champion can carry.
@export var max_stack := 1
## The shop's category tab ("attack", "ability", "defense" or "utility").
## Empty: Shop.category_of works it out from the item's stats.
@export var shop_category := ""
## The class tabs across the top of the shop this item shows under (any of
## Shop.CLASSES; several is fine). Empty: only under All. Consumables show
## under every class tab whatever this says. Shop.classes_of reads it.
@export var shop_classes: PackedStringArray = PackedStringArray()

@export_group("Stats")
@export var attack_damage := 0.0
## Bonus attack speed as a share of base: 0.12 means +12%.
@export var attack_speed_pct := 0.0
## Share of the target's armor ignored: 0.3 means 30%.
@export var armor_pen := 0.0
## Points of the target's armor ignored, after armor_pen (kinetic damage).
@export var flat_armor_pen := 0.0
## Share of auto-attack damage healed: 0.05 means 5%.
@export var lifesteal := 0.0
@export var ability_power := 0.0
## Share of the target's energy resist ignored: 0.25 means 25%.
@export var energy_pen := 0.0
## Points of the target's energy resist ignored, after energy_pen.
@export var flat_energy_pen := 0.0
@export var ability_haste := 0.0
@export var max_hp := 0.0
## Reduces kinetic damage taken.
@export var armor := 0.0
## Reduces energy damage taken.
@export var energy_resist := 0.0
@export var max_mana := 0.0
## Per second.
@export var hp_regen := 0.0
## Per second.
@export var mana_regen := 0.0
## Flat, in meters per second.
@export var move_speed := 0.0
## Heals and shields you give other champions are this much stronger:
## 0.08 means 8%. Does nothing for heals and shields on yourself.
@export var heal_shield_power := 0.0
## Basic attack crit chance: 0.12 means +12% (core/crits.gd).
@export var crit_chance := 0.0
## Added to the attack crit multiplier: 0.35 turns 150% into 185%.
@export var crit_damage := 0.0
## Tenacity: shortens stuns, slows and silences on you. 0.15 means they
## last 15% less. Knockbacks and pulls are not shortened. Capped by
## Champion.MAX_TENACITY.
@export var tenacity := 0.0
## Ability crit chance: 0.1 means +10%.
@export var spell_crit_chance := 0.0
## Added to the spell crit multiplier: 0.3 turns 130% into 160%.
@export var spell_crit_damage := 0.0
## Spell drain: heals this share of ability damage dealt to enemies (0.1
## means 10%). Area and damage-over-time hits heal a third of that
## (Champion.SPELL_DRAIN_AREA_SHARE). Wounds cut it like any healing.
@export var spell_drain := 0.0
## Max health raised by this share: 0.06 means 6% more (Colossus Frame).
@export var max_hp_pct := 0.0
var ability_power_pct: float:
	get:
		return param("ability_power_pct", 0.0)

@export_group("Effect")
@export_enum("none", "utility_quest", "wounds", "last_stand", "roaming", "ward", "restore", "energy_shred", "energy_burst", "frost_slow", "stacking_resist", "null_ward", "sweep", "sweeper", "starless", "razorwire", "minion_bonus", "on_hit", "spin_up", "primer", "burn", "immolate", "crit_haste", "crit_bounce", "crit_execute", "crit_heal", "lifeline", "aura", "support_haste", "hit_haste", "cast_haste", "takedown_haste", "momentum", "low_hp_power", "conduit", "overflow", "bond", "chime", "censer", "recovery", "attacker_slow", "slow_ground", "unyielding", "reactive", "opener", "takedown_refund", "double_tap", "bailout", "execute", "forge_core", "crit_guard", "shroud_heal", "drag_field", "dense_matter", "fusion_output", "seam_finder", "punch_through", "half_phased", "piercing_beat", "split_plating", "capacitor_tap", "chill_vent", "fault_line", "ravenous", "surge_guard", "nova_burst", "peak_output", "void_hunger", "recharge_loop", "hot_barrel", "thermal_bite", "target_overlay", "riot_control", "reverse_polarity", "scatter_field", "wind_back", "spare_cells", "drink_deep", "swarm_reserve", "backscatter", "overdraw", "cell_reserve") var effect: String = "none"
@export var effect_params: Dictionary = {}
## Item id this one turns into when its quest completes.
@export var upgrades_to := ""
## The item's active, or null for a passive-only item. Its `cooldown` is
## fixed; `mana_cost` is ignored. See "Actives" above.
@export var active: AbilityData = null


func is_consumable() -> bool:
	return tier == "consumable"


## Consumables: what using one does, for example "Restores 120 health over 10 s".
func restore_text() -> String:
	if effect == "null_ward":
		return "Plants a visible Null Buoy: true sight in %s m, blinds enemy wards" % _num(param("sight_radius", 8.0))
	if effect == "sweep":
		return "Sweeps a %s m circle with true sight for %s s, blinds enemy wards" % [_num(param("radius", 7.0)), _num(param("duration", 5.0))]
	if effect != "restore":
		return ""
	var parts := PackedStringArray()
	if param("hp", 0.0) > 0.0:
		parts.append("%d health" % roundi(param("hp", 0.0)))
	if param("mana", 0.0) > 0.0:
		parts.append("%d mana" % roundi(param("mana", 0.0)))
	return "Restores %s over %s s (%s s cooldown)" % [" and ".join(parts),
			_num(param("duration", 10.0)), _num(param("cooldown", 10.0))]


static func _num(v: float) -> String:
	return str(int(v)) if is_equal_approx(v, roundf(v)) else "%.1f" % v


func stat(field: String) -> float:
	return float(get(field))


func param(key: String, fallback: float) -> float:
	return float(effect_params.get(key, fallback))


func param_str(key: String, fallback := "") -> String:
	return str(effect_params.get(key, fallback))


## Stats as short readable text, for example "+15 KIN, +50% attack speed".
func stat_text() -> String:
	var parts := PackedStringArray()
	for f in STAT_FIELDS:
		var v := stat(f)
		if v == 0.0:
			continue
		match f:
			"attack_damage": parts.append("+%d KIN" % int(v))
			"attack_speed_pct": parts.append("+%d%% attack speed" % roundi(v * 100.0))
			"armor_pen": parts.append("%d%% kinetic pen" % roundi(v * 100.0))
			"flat_armor_pen": parts.append("+%d kinetic pen" % int(v))
			"lifesteal": parts.append("+%d%% lifesteal" % roundi(v * 100.0))
			"ability_power": parts.append("+%d NRG" % int(v))
			"energy_pen": parts.append("%d%% energy pen" % roundi(v * 100.0))
			"flat_energy_pen": parts.append("+%d energy pen" % int(v))
			"ability_haste": parts.append("+%d ability haste" % int(v))
			"max_hp": parts.append("+%d health" % int(v))
			"armor": parts.append("+%d Kinetic Resist" % int(v))
			"energy_resist": parts.append("+%d Energy Resist" % int(v))
			"max_mana": parts.append("+%d mana" % int(v))
			"hp_regen": parts.append("+%.1f health/s" % v)
			"mana_regen": parts.append("+%.1f mana/s" % v)
			"move_speed": parts.append("+%.2f move speed" % v)
			"heal_shield_power": parts.append("+%d%% heal and shield power" % roundi(v * 100.0))
			"crit_chance": parts.append("+%d%% crit chance" % roundi(v * 100.0))
			"crit_damage": parts.append("+%d%% crit damage" % roundi(v * 100.0))
			"spell_crit_chance": parts.append("+%d%% spell crit chance" % roundi(v * 100.0))
			"spell_crit_damage": parts.append("+%d%% spell crit damage" % roundi(v * 100.0))
			"tenacity": parts.append("+%d%% tenacity" % roundi(v * 100.0))
			"spell_drain": parts.append("+%d%% spell drain" % roundi(v * 100.0))
			"ability_power_pct": parts.append("+%d%% NRG" % roundi(v * 100.0))
			"max_hp_pct": parts.append("+%d%% max health" % roundi(v * 100.0))
	return ", ".join(parts)
