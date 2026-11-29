class_name AbilityData
extends Resource
## One ability. `kind` picks the behavior; the other fields tune it.
## skillshot: a straight projectile that hits the first enemy unit it touches.
## dash:      moves the caster toward the cursor, up to cast_range.
## area:      a circle at the cursor that deals damage after `delay` seconds.
## empower:   the next auto-attack within `duration` seconds deals bonus damage.
## shield:    absorbs damage for `duration` seconds (caster only).
## ally_shield: shields the allied champion nearest the cursor within
##             cast_range (or the caster if none), for `duration` seconds.
## ally_heal:  heals the allied champion nearest the cursor within cast_range
##             (or the caster). Wounds reduce it.
## engage_dash: dashes toward the cursor, up to cast_range, then hits every
##             enemy within `radius` of where it lands.
## hook:      a skillshot that pulls the first enemy it hits `pull_distance`
##             toward the caster (never closer than melee range).
## field:     a zone at the cursor that lasts `duration` seconds once `delay`
##             has passed. `damage` is per second, dealt in ticks; enemies
##             inside are slowed each tick. A stun applies once per enemy.
## haste:     `move_speed_pct` and `attack_speed_pct` for `duration` seconds,
##             on the allied champion nearest the cursor within cast_range
##             (cast_range 0: the caster only). `also_caster` works as for shields.
## repulse:   hits every enemy within `radius` of the caster and knocks them
##             `knockback` meters straight away from it. A negative knockback
##             pulls them in toward the caster instead (stopping at melee range).
## blink:     teleports the caster toward the cursor, up to cast_range, at once.
## ally_amplify: the allied champion nearest the cursor within cast_range (the
##             caster if none, or if cast_range is 0) gets `attack_speed_pct`
##             and `move_speed_pct` for `duration` seconds, and each of its
##             attacks and ability hits deals bonus damage (damage + the
##             caster's ratios, worked out when cast). Used by item actives.
## stasis:    the caster goes into stasis for `duration` seconds (untargetable,
##             immune, can't act).
## ally_stasis: the allied champion nearest the cursor within cast_range (never
##             the caster) goes into stasis for `duration` seconds.
## ally_dash: dashes to the allied champion nearest the cursor within
##             cast_range (never the caster) at `speed`; on arrival, for
##             `duration` seconds, `guard_share` of the damage that ally takes
##             goes to the caster instead.
## guard_allies: every other allied champion within `ally_radius` of the caster
##             sends `guard_share` of the damage it takes to the caster for
##             `duration` seconds; the caster gets `resist_buff` Kinetic Resist
##             and Energy Resist for as long (Keel's Last Line).
## grapple:   a skillshot that passes through minions; the first enemy champion
##             it hits is slowed and the caster dashes to it at `speed`. An item
##             active that misses gets half its cooldown back.
## reveal:    a scan probe flies to the cursor (up to cast_range) and, after
##             `delay`, reveals a `radius` circle for `duration` seconds, enemy
##             wards included; those wards are blinded (reveal nothing) as long.
## ally_pull: reels the allied champion nearest the cursor within cast_range
##             (never the caster) `pull_share` of the way to the caster over
##             `delay` seconds (it works on stunned allies), then shields it for
##             `duration` seconds; with `ally_heal_share` it is also healed.
## pin_shot:  a skillshot that stuns the first enemy it hits for stun_duration,
##             then flies on `pin_distance` meters: if it reaches a second enemy
##             or a wall, rock or the map's edge (a tower too with
##             `pin_on_towers`), both are stunned for `pin_stun` instead.
## corridor:  opens a one-way corridor from the caster toward the cursor,
##             cast_range long and `width` wide, for `duration` seconds. Any
##             champion who steps into its mouth, ally or enemy (allies only
##             with `allies_only`), rides it to the far end at
##             `ride_speed_mult` times its move speed and can't act until it
##             gets there. See abilities/corridor_effect.gd.
## cone:       instantly hits every enemy within `cast_range` meters in front
##             of the caster, inside a `cone_angle`-degree wedge toward the
##             cursor (Ion's Static Fan). See abilities/cone_effect.gd.
## wave:       a wide front `width` meters across that travels `cast_range`
##             meters at `speed`, hitting every enemy it passes once (Ion's
##             Ion Storm). A Skillshot with a flat front; see skillshot.gd.
## medkit, team_shield, burn, jammer, cleanse, salvage_claw, transit, revive:
##             utility spells only (data/spell_data.gd, abilities/spell_runner.gd).
##
## Any ability that hits enemies (skillshot, area, engage_dash, hook, field,
## repulse, pin_shot, cone, wave) also applies `stun_duration` and `slow_pct` / `slow_duration` to
## each enemy it hits, plus `missing_hp_ratio` bonus damage (empower too).
## With cast_range 0, an area lands on the caster itself.
##
## Damage type: `damage_type` says how enemies resist the damage. Kinetic is
## reduced by armor, energy by energy resist, true by neither. "auto" picks
## energy when ap_ratio is above ad_ratio, kinetic otherwise; champion and item
## abilities that deal damage name their type. Empower bonus damage rides on
## the auto-attack, so it uses the attack's type (kinetic for champions).
##
## Ranks: champions put skill points into abilities (see data/leveling.tres).
## Rank 1 uses the numbers below; each rank above 1 adds the *_per_rank
## fields. Key "R" is the ultimate. Champion keeps a ranked copy made by
## at_rank(), so the rest of the code just reads damage, cooldown and so on.

@export var key := "Q"
@export var display_name := "Ability"
@export_enum("skillshot", "dash", "area", "empower", "shield", "ally_shield", "ally_heal", "engage_dash", "hook", "field", "haste", "repulse", "blink", "ally_amplify", "stasis", "ally_stasis", "ally_dash", "grapple", "reveal", "medkit", "team_shield", "burn", "jammer", "cleanse", "salvage_claw", "transit", "revive", "ally_pull", "pin_shot", "corridor", "guard_allies", "cone", "wave") var kind: String = "skillshot"
@export var cooldown := 6.0
@export var mana_cost := 40.0
## Base damage (or shield or heal amount) at rank 1. Grows with damage_per_rank.
@export var damage := 50.0
## Extra damage as a share of the caster's Kinetic.
@export var ad_ratio := 0.0
## Extra damage (or shield) as a share of the caster's Energy (from items).
@export var ap_ratio := 0.0
## How enemies resist this ability's damage (see "Damage type" above).
@export_enum("auto", "kinetic", "energy", "true") var damage_type: String = "auto"
@export var cast_range := 8.0
@export var speed := 20.0
@export var width := 0.6
@export var radius := 2.0
@export var delay := 0.0
@export var duration := 0.0

@export_group("Crowd control and allies")
## Seconds each enemy hit can't move, attack or cast.
@export var stun_duration := 0.0
## Movement slow on each enemy hit, as a share: 0.3 means 30% slower.
@export var slow_pct := 0.0
@export var slow_duration := 0.0
## The slow starts once the stun ends: it lasts stun_duration + slow_duration
## from the hit (Ion's Arc Pulse).
@export var slow_after_stun := false
## ally_shield / ally_heal: the caster also gets it when it targets someone else.
@export var also_caster := false
## ally_shield / ally_heal / haste: also every other allied champion within
## this many meters of the chosen target (0 = only the target, 99 = whole team).
@export var ally_radius := 0.0
## Seconds each enemy hit can't cast abilities (it can still move and attack).
@export var silence_duration := 0.0
## skillshot / hook: keeps flying through enemies, hitting each one once.
@export var pierce := false
## cone: the wedge's full width in degrees (60 = 30 to each side).
@export var cone_angle := 60.0
## cone: shields the caster for this share of its max health for each enemy
## Voyager the cone hits, for 2.5 s (Ion's Static Shield talent).
@export var shield_hp_per_champion_hit := 0.0

@export_group("Movement and buffs")
## hook: how far the enemy hit is pulled toward the caster, in meters.
@export var pull_distance := 0.0
## hook: if the hook reaches a wall, rock or the map edge before any enemy,
## the caster is pulled to that spot instead, stopping just short of it.
@export var hook_terrain := false
## repulse: how far each enemy hit is knocked away, in meters.
@export var knockback := 0.0
## haste: bonus movement speed as a share (0.3 = 30% faster).
@export var move_speed_pct := 0.0
## haste: bonus attack speed as a share (0.4 = 40% more attacks per second).
@export var attack_speed_pct := 0.0
## ally_dash: share of the ally's incoming damage taken by the caster (0.3 = 30%).
@export var guard_share := 0.0
## ally_pull: share of the distance to the caster the ally is reeled in
## (0.7 = 70%).
@export var pull_share := 0.0
## ally_pull: also heals the ally for this share of the shield amount.
@export var ally_heal_share := 0.0
## Bonus damage on each hit as a share of the target's missing health
## (0.1 = 10% of missing health). Works on empower and on every ability that
## hits enemies.
@export var missing_hp_ratio := 0.0
## Damage also scales with the caster's heal and shield power, on top of its
## KIN and NRG ratios: damage is multiplied by 1 + this x heal_shield_power
## (2.0 with +16% heal and shield power = +32% damage).
@export var heal_shield_power_ratio := 0.0
## ally_heal: heals this share more for each allied Voyager who is dead
## (Chorus's Broadcast).
@export var heal_per_dead_ally := 0.0
## ally_shield: shielded Voyagers also get this much Kinetic Resist and Energy
## Resist while the shield lasts (Lumen's Halo Field). guard_allies: the
## caster gets it for the duration (Keel's Last Line).
@export var resist_buff := 0.0
@export var resist_buff_per_rank := 0.0
## Extra damage (or shield) as a share of the caster's bonus Kinetic Resist
## plus bonus Energy Resist (Ballast).
@export var resist_ratio := 0.0
## engage_dash: also shields the caster for this much (plus bonus_hp_ratio of
## its bonus health) for `duration` seconds, plus self_shield_per_target for
## each enemy Voyager within `radius` of where it lands (Regolith's Ram Boost).
## Any other kind shields the caster for self_shield (plus bonus_hp_ratio of
## its bonus health) for `duration` seconds when cast (Coil's Polar Slam).
@export var self_shield := 0.0
@export var self_shield_per_rank := 0.0
@export var self_shield_per_target := 0.0
@export var self_shield_per_target_per_rank := 0.0
@export var bonus_hp_ratio := 0.0
## area (cast_range 0, landing on the caster): first pulls every enemy within
## this many meters in to melee range of the caster, so the area's delayed
## hit catches them (Coil's Attract talent). 0 = no pull.
@export var pull_in_radius := 0.0
## shield: also roots every enemy within `radius` of the caster for this many
## seconds, and the caster gains perm_hp_per_champion max health for the rest
## of the match for each enemy Voyager caught (Ballast Plating).
@export var root_duration := 0.0
## shield: also resets your attack timer, and your next auto-attack within
## this many seconds carries next_attack_root (Salvor's Hull Patch).
@export var next_attack_window := 0.0
## The auto-attack readied by next_attack_window roots its target for this
## many seconds.
@export var next_attack_root := 0.0
@export var perm_hp_per_champion := 0.0
## The stun is a knock-up: hit enemies are thrown into the air for
## stun_duration (Keel's Anchor Drop).
@export var knockup := false
## ally_shield: the caster also dashes to the chosen target at `speed`, and the
## target can be an allied minion as well as a Voyager (Keel's Brace).
@export var dash_to_ally := false
## area: a shockwave past `radius` out to this many meters slows the enemies
## it reaches (no damage).
@export var shockwave_radius := 0.0
@export var shockwave_slow_pct := 0.0
@export var shockwave_slow_duration := 0.0
## ally_pull: the reeled ally takes this share less damage for `duration`
## seconds (Keel's Tow Cable).
@export var damage_cut_pct := 0.0
@export var damage_cut_pct_per_rank := 0.0

@export_group("Tethers, pins and corridors")
## hook: the enemy hit is leashed to the caster for this many seconds. If it
## gets more than `leash_range` meters away while leashed, the line snaps and
## it is stunned for `leash_stun` seconds.
@export var leash_duration := 0.0
@export var leash_range := 6.0
@export var leash_stun := 0.0
## pin_shot: how far the shot flies on after the first hit, and the stun when
## it pins the target into a second enemy or a wall.
@export var pin_distance := 0.0
@export var pin_stun := 0.0
## pin_shot: towers count as a wall to pin against.
@export var pin_on_towers := false
## corridor: riders move at this many times their move speed.
@export var ride_speed_mult := 3.0
## corridor: only allied champions can enter.
@export var allies_only := false
## corridor: allies who reach the far end get this much move speed for
## exit_buff_duration seconds.
@export var exit_move_speed_pct := 0.0
@export var exit_buff_duration := 0.0
## corridor: an ally reaching the far end sends out a pulse this wide that
## freezes (stuns) each enemy inside for exit_pulse_stun seconds, once per
## enemy per corridor. 0 = no pulse.
@export var exit_pulse_radius := 0.0
@export var exit_pulse_stun := 0.0
## Each field sample the caster has collected (see PassiveData "Field
## samples") adds this much to cast_range, up to sample_range_cap meters.
@export var cast_range_per_sample := 0.0
@export var sample_range_cap := 0.0

@export_group("Talent effects")
## These are usually 0 in a champion's data and switched on by talents
## (TalentOption.ability_mods), but any ability can use them.
## How many casts it holds. Above 1, each charge comes back on its own
## cooldown, one at a time.
@export var charges := 1
## Heals the caster for this share of the damage its hits deal to enemy
## champions (0.3 = 30%). Wounds reduce it.
@export var drain_pct := 0.0
## Each enemy hit also burns for this share of the hit's damage, dealt over
## burn_duration seconds (same damage type as the ability).
@export var burn_share := 0.0
@export var burn_duration := 3.0
## Each enemy champion hit has its healing cut by heal_cut_pct (0.4 = 40%) for
## heal_cut_duration seconds.
@export var heal_cut_pct := 0.0
@export var heal_cut_duration := 3.0
## Hitting an enemy champion gives back this share of the ability's cooldown,
## once per cast (0.5 = half).
@export var refund_on_hit := 0.0
## A takedown on an enemy champion gives back this share of the ability's
## cooldown (1.0 = a full reset).
@export var takedown_refund := 0.0
## For kinds other than haste and ally_amplify: casting also gives
## `move_speed_pct` and `attack_speed_pct` for this many seconds, to the caster
## (or, for ally_shield and ally_heal, to everyone it lands on).
@export var buff_duration := 0.0
## Casting also shields the caster for this share of its max health, for
## 2.5 s (added to any shield the ability gives).
@export var self_shield_hp_ratio := 0.0
## ally_shield / ally_heal / haste: also removes stuns, slows and silences
## from everyone it lands on.
@export var cleanses := false

@export_group("Hold to charge")
## Above 0, the ability charges while its key is held: pressing starts the
## charge, letting go fires it, and it fires on its own after this many
## seconds (Salvor's Reel In). Mana and the cooldown are spent when it fires;
## a stun, silence, knock-up, stasis or death while charging cancels it for
## free. How long it charged sets the damage and the stun (see charged()).
@export var charge_time := 0.0
## Share of the full damage (and ratios) a tap deals; a full charge deals all
## of it (0.5 = a tap deals half).
@export var charge_min_share := 1.0
## Stun seconds a tap gives; a full charge gives stun_duration (with ranks).
@export var charge_min_stun := 0.0

@export_group("Ranks")
## Added per rank above 1. Leave at 0 for values that don't change.
@export var damage_per_rank := 0.0
## Negative shortens the cooldown at higher ranks.
@export var cooldown_per_rank := 0.0
@export var mana_cost_per_rank := 0.0
@export var duration_per_rank := 0.0
@export var stun_per_rank := 0.0
@export var slow_pct_per_rank := 0.0
@export var radius_per_rank := 0.0
@export var cast_range_per_rank := 0.0
@export var leash_stun_per_rank := 0.0
@export var pin_stun_per_rank := 0.0
## Champion levels at which each rank can be learned. Empty = the defaults
## in data/leveling.tres (basic abilities 1/3/5/7, ultimate 6/12/18).
@export var rank_levels: PackedInt32Array = PackedInt32Array()


## True for an ability that charges while its key is held (charge_time > 0).
func is_charged() -> bool:
	return charge_time > 0.0


## 0 to 1: how full a charge held for `held` seconds is.
func charge_fraction(held: float) -> float:
	if charge_time <= 0.0:
		return 1.0
	return clampf(held / charge_time, 0.0, 1.0)


## A copy of this (ranked) ability as it fires after charging for `held`
## seconds: damage and its ratios go from charge_min_share at a tap to all of
## them at full charge, and the stun from charge_min_stun to stun_duration.
func charged(held: float) -> AbilityData:
	var c: AbilityData = duplicate()
	var f := charge_fraction(held)
	var share := lerpf(clampf(charge_min_share, 0.0, 1.0), 1.0, f)
	c.damage = damage * share
	c.ad_ratio = ad_ratio * share
	c.ap_ratio = ap_ratio * share
	if stun_duration > 0.0:
		c.stun_duration = lerpf(minf(charge_min_stun, stun_duration), stun_duration, f)
	c.charge_time = 0.0
	return c


## Kinds that move the caster on their own: a rooted caster can't use them.
func is_mobility() -> bool:
	return kind in ["dash", "blink", "engage_dash", "ally_dash", "grapple"] \
		or (kind == "ally_shield" and dash_to_ally)


func is_ultimate() -> bool:
	return key == "R"


## Unit.DMG_KINETIC, DMG_ENERGY or DMG_TRUE for this ability's damage.
func damage_type_id() -> int:
	if damage_type == "auto":
		return Unit.DMG_ENERGY if ap_ratio > ad_ratio else Unit.DMG_KINETIC
	return Unit.damage_type_from(damage_type)


## True for kinds that damage enemies (when damage or a ratio is above 0).
func deals_damage() -> bool:
	return kind in ["skillshot", "hook", "area", "field", "engage_dash", "empower", "repulse", "pin_shot", "cone", "wave"] \
		and (damage > 0.0 or ad_ratio > 0.0 or ap_ratio > 0.0)


## "kinetic", "energy" or "true" ("auto" resolved), for tooltips.
func damage_type_name() -> String:
	return Unit.DAMAGE_TYPE_NAMES[damage_type_id()]


## A copy of this ability with rank `r` applied (rank 0 is shown as rank 1).
## Talent modifiers (field -> amount) are added on top: numbers add (an int
## field stays an int), and a bool amount sets the field (pierce = true).
func at_rank(r: int, mods: Dictionary = {}) -> AbilityData:
	var c: AbilityData = duplicate()
	var n := float(maxi(r, 1) - 1)
	c.damage = damage + damage_per_rank * n
	c.cooldown = maxf(0.0, cooldown + cooldown_per_rank * n)
	c.mana_cost = maxf(0.0, mana_cost + mana_cost_per_rank * n)
	c.duration = maxf(0.0, duration + duration_per_rank * n)
	c.stun_duration = maxf(0.0, stun_duration + stun_per_rank * n)
	c.slow_pct = clampf(slow_pct + slow_pct_per_rank * n, 0.0, 0.99)
	c.radius = maxf(0.1, radius + radius_per_rank * n)
	c.cast_range = maxf(0.0, cast_range + cast_range_per_rank * n)
	c.leash_stun = maxf(0.0, leash_stun + leash_stun_per_rank * n)
	c.pin_stun = maxf(0.0, pin_stun + pin_stun_per_rank * n)
	c.resist_buff = resist_buff + resist_buff_per_rank * n
	c.self_shield = self_shield + self_shield_per_rank * n
	c.self_shield_per_target = self_shield_per_target + self_shield_per_target_per_rank * n
	c.damage_cut_pct = clampf(damage_cut_pct + damage_cut_pct_per_rank * n, 0.0, 0.9)
	for f in mods:
		if not (f in c):
			continue
		var cur = c.get(f)
		match typeof(cur):
			TYPE_FLOAT:
				c.set(f, cur + float(mods[f]))
			TYPE_INT:
				c.set(f, cur + int(mods[f]))
			TYPE_BOOL:
				c.set(f, bool(mods[f]))
	c.charges = maxi(c.charges, 1)
	c.slow_pct = clampf(c.slow_pct, 0.0, 0.99)
	c.delay = maxf(c.delay, 0.0)
	c.cooldown = maxf(c.cooldown, 0.0)
	return c
