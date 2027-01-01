class_name PassiveData
extends Resource
## A champion's passive: something that happens on its own when `trigger`
## fires. Edit it inside the champion's .tres file. Champion runs it (see
## Champion._fire_passive) so the numbers stay in data.
##
## Triggers:
## always:        permanent; use with effect "stats".
## attack_count:  every `count`-th auto-attack that lands.
## ability_hit:   one of your abilities damages an enemy champion.
## ability_cast:  you cast any ability.
## low_health:    your health drops below `threshold` (share of max).
## takedown:      you kill an enemy champion (and, with include_assists,
##                when you get an assist on one).
## charged_attack: your next auto-attack once the internal `cooldown` is over
##                (Charged Glove: every 8 s).
## support_or_damage: you heal or shield an ally (yourself included) or
##                damage an enemy unit; the target is that unit. Heals from
##                the passive itself never fire it again (Bloom's Pollinate).
## enemy_dash:    an enemy champion within `radius` of you starts a dash or blink.
## flock_mark:   attacks and ability hits leave a drone on the enemy hit (up to
##                `count`, lasting `duration` s). A hit on an enemy that already
##                has `count` drones consumes them: `amount` (+ per level) +
##                missing_hp_share of its missing health bonus damage, and
##                reveal_duration seconds of reveal.
## pack_hunt:    the champion and its pet (ChampionData.pet) both hit the same
##                enemy within hunt_window seconds: it is Hunted for
##                mark_duration seconds, and the champion's next attack on it
##                deals `amount` (+ amount_per_level) bonus damage and ends the
##                mark. `cooldown` is per target.
## attack_stacks: every auto-attack on a unit (not a structure) adds a stack,
##                up to `count`. Stacks last `stack_duration` seconds, and
##                each attack refreshes them. Once you are at `count` stacks,
##                every further attack fires the effect (Coil's Polarity).
## energy_taken:  you take energy damage from an enemy unit (not a structure).
##                Use with effect "reflect_damage".
## ally_lethal:   an allied Voyager you shielded within the last
##                shield_window seconds would take lethal damage. Use with
##                effect "lethal_decoy".
##
## Effects:
## kit:            the Voyager's kit file decides (VoyagerKit.passive_fired).
## stats:          adds `stats` (+ `stats_per_level` per level above 1) to your
##                 stats, using item stat names (attack_damage, armor, ...).
## bonus_damage:   `amount` extra damage to the target (attack or ability hit).
##                 On charged_attack it also slows by `slow_pct` for `duration`.
## slow_target / stun_target: slows or stuns that target for `duration`.
## shield_self:    shields you for `duration`.
## shield_allies / heal_allies: every allied champion within `radius`, you included.
## haste_self:     `move_speed_pct` / `attack_speed_pct` for `duration`.
## cooldown_refund: takes `amount` seconds off your Q, W and E cooldowns.
## heal_near_target: heals every allied champion within `radius` of the
##                 target (the target too if it is an ally, and you if in
##                 range) for `amount`, raised by heal and shield power. Each
##                 ally is healed at most once every `per_ally_cooldown` s.
## mark_target:    marks the target for `duration`; your auto-attacks on it deal
##                 target_max_hp_ratio of its max health more and heal you for
##                 heal_share of that.
## double_shot:    an ability cast arms a delayed second attack for `duration`.
## spellblade:     (trigger ability_cast) your next attack within `duration`
##                 deals target_max_hp_ratio of the target's max health
##                 (structure_hp_ratio against towers and other structures)
##                 as bonus damage and heals you for heal_share of it.
##                 `cooldown` is the gap before another cast can charge it.
## shred_target:   one stack of armor shred (shred_pct each, up to
##                 shred_max_stacks) on the target for `duration`.
## cleave_heal:    the attack also hits every other enemy within `radius` of
##                 the target for your attack damage, and you heal `amount`
##                 for each enemy the attack hit, the target included (Ballast).
## chain_shock:    `amount` damage to the attack's target and every other
##                 enemy unit within `radius` of it (Coil's Polarity).
## reflect_damage: (trigger energy_taken) deals reflect_share of the energy
##                 damage you took back to its source as energy damage (Albedo).
## lethal_decoy:   (trigger ally_lethal) the ally stays at 1 health, is hidden
##                 and can't be targeted for `duration` seconds, and a decoy
##                 of them appears where they stood that enemies attacking
##                 them switch to. Each ally can be saved once every
##                 per_ally_cooldown seconds (Mirage's Shimmer).
##
## prefire:        (trigger attack_count) every `count`-th attack lands at
##                 once, with no projectile to dodge or block (Tachyon).
## feed_core:      (trigger ability_hit) each enemy Voyager your abilities hit
##                 adds a charge (at most one every `cooldown` s), up to
##                 `count`; they last stack_duration s after the last one. At
##                 full charge your next damaging ability deals `amount` more
##                 (0.3 = +30%) and uses them up (Quasar's Feed).
## season:         (trigger always) Solstice's Day and Night stances: abilities
##                 with a night_variant cast that version in Night; Twilight
##                 (swaps_stance) switches, Solstice (dual_stance) is both.
##
## `condition` (optional) must hold for the passive to fire: "isolated" (no
## allied champion of the target within condition_radius of it) or "unaware"
## (the target can't see you: you are in its team's fog, or its sight is capped). With reveal_duration, the target is
## revealed to your team that long whenever the passive fires on it.
##
## `amount` = amount + amount_per_level * (level - 1) + ad_ratio * attack
## damage + ap_ratio * Energy + max_hp_ratio * max health
## + amount_per_sample * field samples collected.
## `cooldown` is an internal cooldown between triggers (0 = none).
## bonus_damage uses `damage_type` ("auto": energy when ap_ratio is above
## ad_ratio, kinetic otherwise). On trigger attack_count the bonus rides on the
## auto-attack, so it uses the attack's type instead. On charged_attack it
## lands with the attack but keeps its own `damage_type`.
##
## Field samples (Astronaut): with sample_interval above 0, from
## `sample_start` seconds into the match a sample drifts into place every
## sample_interval seconds at a random spot within `sample_radius` meters of
## the champion, seen only by its team (at most `sample_max` at once). Only
## the champion itself collects one, by walking over it, for good
## (Champion.samples_collected), gaining `sample_xp` and a Sample Rush stack.
## `milestones` maps a sample count to talent style ability changes that switch on at that count, e.g.
## {10: {"W": {"ally_heal_share": 0.5}}, 20: {"R": {"cooldown": -20.0}}}.
## Talents change these numbers through TalentOption.passive_mods.

## toward_haste (with "always"): allied champions within `radius` who move
##                toward this champion get move_speed_pct; allies it heals,
##                shields or links get it for `duration` seconds anywhere.
## repairs (with "always"): after idle_time seconds without taking damage,
##                regenerates regen_pct of max health per second, and allies
##                within `radius` regenerate ally_regen_pct of theirs.
## momentum_frost (with "always"): moving build_time seconds in a straight
##                line builds frost; the next ability's slows are slow_pct
##                stronger (one with no slow slows by slow_pct for `duration`).
##                Comet's Coma.
## route_haste (with "always"): allied Voyagers on a line this champion drew
##                (LineHazard) get move_speed_pct. Meridian's Mapped. With
##                toll_damage, enemy Voyagers on any of its lines (and its
##                Fence) take toll_damage (+toll_per_level per level after the
##                first, + toll_pace_ratio x Pace) energy damage every
##                toll_interval s, once per interval however many lines
##                overlap (abilities/route_toll.gd).
## flux_pull (with trigger "flux"): the first enemy Voyager each of your casts
##                hits adds a stack, up to `count` (they last stack_duration
##                s). At full stacks your next ability hit on an enemy Voyager
##                pulls it pull_distance m toward you and deals `amount` bonus
##                damage, spending them. Magnetar's Flux.
## supply_cycle (with "always"): Capcom's Manifest. Drop Crate's crates cycle
##                heal, shield, speed; the HUD shows which comes next
##                (Champion.supply_next). Each spell also drops one cycling Q crate
##                on the closest ally within bonus_crate_radius or on the caster.
## accrete (with "always"): Accretor's Accrete. An enemy ability hit on an
##                allied unit within `radius` of you drops a piece of debris
##                near you (one every `cooldown` s, at most `count` on the
##                ground, each lasting stack_duration s). Walking over one
##                shields you for `amount` (+ max_hp_ratio of max health) for
##                `duration` s, stacking up to `count` pieces.
## treads (with "always"): Q.U.I.N.N.'s Treads. Moving builds up to `amount`
##                Kinetic Resist and Energy Resist over stack_duration s; it
##                fades over `duration` s after you stop.
## stack_marks (effect mark_detonate): your ability hits leave a mark on the
##                enemy hit (abilities/stack_marks.gd), up to `count`, lasting
##                `duration` s. Your next hit (attack or ability) on an enemy
##                with `count` marks detonates them for `amount` (+ per level
##                + ratios) bonus damage (Sable's Mark).
## magnetize (effect ferrous_skin): your ability hits magnetize enemies for
##                `duration` s (abilities/magnetize.gd), and you get
##                resist_per_enemy Kinetic Resist and Energy Resist for each
##                enemy Voyager within `radius`, up to resist_cap (Ferrite).
## afterimage (effect afterimage): every dash, blink or swap leaves an
##                afterimage (entities/afterimage.gd) where it started, for
##                `duration` s: a decoy that wastes the first enemy attack,
##                shot or ability that lands on it (Redshift's Lag).
## escort_aura (with "always"): each allied Voyager who comes within `radius`
##                gets move_speed_pct and attack_speed_pct for `duration`
##                seconds and a shield of `amount` for as long, then can't get
##                it again for ally_cooldown seconds. You get the speed too
##                whenever it fires (Keel's Full Escort).
## orbit_belt (with "always"): `count` shards orbit belt_radius meters out
##                (abilities/orbit_belt.gd). Each enemy skillshot or homing
##                ability shot that would cross into the ring breaks one shard
##                and stops, and so does an enemy Voyager's basic attack every
##                belt_attack_gap seconds; a broken shard regrows after
##                regrow_time seconds (Oort's Belt).
## afterburn (with "always"): every dash leaves a burning trail along its
##                path for `duration` seconds (abilities/trail_zone.gd).
##                Enemies on it take `amount` (+ per level, + ratios) damage a
##                second. Standing in your own trail recharges the
##                recharge_key ability recharge_bonus faster (Cinder's
##                Afterburn).
## from_buffed_allies (with "enemy_dash"): measures `radius` from every ally
##                this champion's buffs are on right now (storms, shields,
##                a lent belt) instead of from itself (Gyre's Pressure Front).
## proximity_damage (with "always"): up to `amount` more damage the closer
##                the target: all of it in melee, none past `radius` meters
##                (Perihelion). See abilities/duel_kits.gd.
## focal_length (with "always"): attacks deal up to `amount` more damage the
##                farther the target: none within focal_near meters, all of it
##                from focal_far on, both measured edge to edge like attack
##                range (Photon). See abilities/duel_kits.gd.
## scrap_plating (with "always"): each stun, root or slow you or an allied
##                Voyager lands on an enemy Voyager within `radius` of you adds
##                a stack, up to `count`, for stack_duration s. Each gives
##                `amount` Kinetic Resist and Energy Resist (Salvor;
##                abilities/scrap_plating.gd).
## right_of_way (with "always"): you walk through minions, and after
##                ram_ready_time s of moving your next attack deals `amount`
##                bonus damage and knocks its target ram_distance m back
##                (Coupler; abilities/right_of_way.gd).
## equal_measure (with "always"): while your health share is below the
##                target's, `amount` x the gap more damage (Equinox).
## station_keeping (with "always", Lagrange): takes `amount` less damage for each
## enemy Voyager within `radius`, up to `cap` (Held Fast; abilities/orbit_kit.gd).
## dash_guard (with "always"): after a dash or jump, take up to `amount` less
##                damage for `duration` s: all of it after a dash of `radius`
##                meters or more, a share for shorter ones (Parsec).
## paired (with "always"): the last ally your abilities buffed is Linked to you
##                (abilities/crew_passives.gd). You both see 2 m farther, and
##                link_share of every heal and shield you get goes to them too.
## planet_model (with "always"): every ally your abilities buff (you included)
##                gets one of your planets for `duration` seconds, up to
##                abilities/planet_orbiter.gd's MAX_PER_HOST each (Orrery).
## harmony (with "always"): an allied Voyager touched by two different of
##                your abilities within combo_window seconds gets
##                attack_speed_pct and move_speed_pct for `duration` (Cadence;
##                abilities/combo_tracker.gd).
## dug_in (with "always"): bonus max health and NRG per own construct nearby
##                (Truss; abilities/truss_kit.gd, stack_nrg fields below).
## Numbers for a kit in abilities/kits/: name -> a value, or [value, per level
## after 1]. Talents raise them by name (passive_mods). See VoyagerKit.pnum.
@export var kit_nums: Dictionary = {}
@export var display_name := "Passive"
@export_multiline var description := ""
@export_enum("always", "attack_count", "ability_hit", "ability_cast", "low_health", "takedown", "charged_attack", "enemy_dash", "pack_hunt", "flock_mark", "support_or_damage", "attack_stacks", "flux", "energy_taken", "ally_lethal", "stack_marks", "magnetize", "afterimage") var trigger: String = "always"
## Manifest drops one extra cycling crate near the caster after each spell.
@export var bonus_crate_radius := 0.0

@export_enum("stats", "bonus_damage", "slow_target", "stun_target", "shield_self", "shield_allies", "heal_allies", "haste_self", "cooldown_refund", "mark_target", "shred_target", "damage_enemies", "toward_haste", "repairs", "cleave_heal", "escort_aura", "double_shot", "spellblade", "heal_near_target", "chain_shock", "momentum_frost", "route_haste", "flux_pull", "supply_cycle", "accrete", "treads", "orbit_belt", "afterburn", "proximity_damage", "equal_measure", "dash_guard", "paired", "planet_model", "harmony", "prefire", "feed_core", "season", "reflect_damage", "lethal_decoy", "mark_detonate", "ferrous_skin", "afterimage", "station_keeping", "pressurized", "clock", "twin_rhythm", "second_wind", "penumbra", "cascade", "tidal_tithe", "trade_wind", "dug_in", "designator", "high_orbit", "hive_tending", "feeding_time", "free_ride", "clear_the_pad", "cut_off", "copilot", "focal_length", "scrap_plating", "right_of_way", "kit") var effect: String = "stats"
## When set, every other time the passive fires it does this effect instead of
## `effect` (Chorus: Resonance shields allies, then Dissonance damages enemies).
## Shares amount and duration with `effect`.
@export_enum("none", "shield_allies", "heal_allies", "damage_enemies", "slow_target", "haste_self") var alternate_effect: String = "none"
## heal_allies / shield_allies: Voyagers below low_health_below of their max
## health get this much more (1.5 = +150%; Lumen's Triage Protocol).
@export var low_health_bonus := 0.0
@export var low_health_below := 0.25
## Radius for the alternate effect (0 = use `radius`).
@export var alternate_radius := 0.0
## Names shown on the HUD for which of the two comes next (Chorus's chords).
@export var effect_label := ""
@export var alternate_label := ""

@export_group("Trigger")
## attack_count: fires on every Nth landed auto-attack.
@export var gemini_bonus_kin := 0.0
@export var gemini_near_resists := 0.0
@export var gemini_far_range_bonus := 0.0
@export var gemini_near_heal := 0.0
@export var count := 3
## low_health: fires when health falls below this share of max health.
@export var threshold := 0.3
## Seconds before it can fire again.
@export var cooldown := 0.0
## attack_stacks: seconds the stacks last after your last attack.
@export var shark_gain_mult := 1.0
@export var shark_spent := 12.0
@export var shark_refill := 0.0
@export var shark_rules: Dictionary = {}
@export var stack_duration := 4.0
## takedown: also fires when you get an assist on an enemy champion, not just
## the kill.
@export var include_assists := false
## Must also hold to fire: "none", "isolated" or "unaware" (see the doc above).
@export_enum("none", "isolated", "unaware") var condition: String = "none"
## condition "isolated": how close an ally of the target may stand.
@export var condition_radius := 5.0

@export_group("Effect")
@export var amount := 0.0
@export var amount_per_level := 0.0
## hive_tending: gold you get each time an allied minion within `radius` of
## you lands a kill (enemy minion, monster or Voyager). 0 = none.
@export var minion_kill_gold := 0.0
## Added to `amount` for each field sample collected.
@export var amount_per_sample := 0.0
@export var ad_ratio := 0.0
@export var ap_ratio := 0.0
@export var haste_seconds := 0.0
@export var regen_seconds := 0.0
@export var regen_bonus := 0.0
@export var max_hp_ratio := 0.0
## bonus_damage: how enemies resist it (see the doc above).
@export_enum("auto", "kinetic", "energy", "true") var damage_type: String = "auto"
@export var duration := 0.0
## shield_allies / heal_allies: reach around you.
@export var radius := 6.0
## station_keeping: the most damage cut Held Fast gives (0 = no cap).
@export var cap := 0.0
@export var launch_slow_duration := 0.0
@export var tip_width := 0.0
@export var tip_heal_ratio := 0.0
@export var slow_pct := 0.0
@export var move_speed_pct := 0.0
## route_haste Toll: energy damage per tick to enemy Voyagers on the lines.
@export var toll_damage := 0.0
@export var toll_per_level := 0.0
## Share of the owner's Pace (bonus move speed x 100) added to each tick.
@export var toll_pace_ratio := 0.0
@export var toll_interval := 1.0
@export var attack_speed_pct := 0.0
## mark_target: share of the marked target's max health each attack adds.
@export var target_max_hp_ratio := 0.0
## Double Shot's share of attack damage and delay after the original attack.
## designator (Payload, trigger attack_count): the painted target takes
## `amount` (+ ratios) as ability damage strike_delay s later, wherever it is.
@export var strike_delay := 1.0
## high_orbit (Drogue, trigger always): after out_of_combat s without dealing
## or taking damage from enemy Voyagers or towers, the next Q or E has
## range_mult times its range (R is never boosted).
@export var out_of_combat := 6.0
@export var range_mult := 2.0
## free_ride (Stowaway, trigger always): heals ride_regen_pct of max health
## per second while inside a minion; her first attack or Gut Hook within
## exit_crit_window s of leaving one crits for exit_crit_mult.
@export var ride_regen_pct := 0.02
@export var exit_crit_window := 3.0
@export var exit_crit_mult := 1.6
@export var second_shot_share := 0.5
@export var second_shot_delay := 0.15
## mark_target / spellblade: share of that bonus damage healed back.
@export var flyby_kin_ratio := 0.0
@export var sapper_kin_ratio := 0.0
@export var flyby_attack_window := 0.0
@export var sapper_structure_mult := 1.0
@export var heal_share := 0.0
## Multiplier for bonus-damage healing from lane minions.
@export var minion_heal_mult := 1.0
## Also trigger ability_hit against lane minions and jungle monsters.
@export var hit_lane_and_jungle := false
## spellblade: share of a structure's max health the charged attack adds
## (target_max_hp_ratio applies to everything else).
@export var structure_hp_ratio := 0.0
## shred_target: armor cut per stack, and the most stacks.
## Twin Rhythm: damage, permanent Tally rewards and independent proc windows.
@export var right_kin := 0.0
@export var tally_cap := 0
@export var tally_kin := 0.0
@export var tally_as := 0.0
@export var tally_unlock := 0
@export var tally_true := 0.0
@export var tally_window := 0.0
@export var slide_tally_cd := 0.0
@export var pin_tally_cd := 0.0
@export var takedown_tally := 0
@export var shred_pct := 0.0
@export var shred_max_stacks := 4
## Reveals the target to your team for this long when it fires (0 = off).
@export var reveal_duration := 0.0
## effect "stats": item stat name -> bonus.
@export var stats: Dictionary = {}
## effect "stats": item stat name -> bonus per champion level above 1.
@export var stats_per_level: Dictionary = {}
## Any effect: stats the passive always gives on top of what it does, as
## item stat name -> bonus, plus bonus_stats_per_level per level above 1.
@export var bonus_stats: Dictionary = {}
@export var bonus_stats_per_level: Dictionary = {}
## heal_near_target: seconds before the same ally can be healed again.
@export var per_ally_cooldown := 0.0

@export_group("New Voyagers (BETA)")
## dug_in (Truss): per own construct within `radius`, +amount (+amount_per_level
## per level) max health and +stack_nrg (+stack_nrg_per_level) NRG, up to
## `cap` stacks; a lost stack lingers stack_duration seconds.
@export var stack_nrg := 0.0
@export var stack_nrg_per_level := 0.0
## Dug In modifiers for paid tower ruin recaptures, independent of stacks.
@export var ruin_cost_mult := 1.0
@export var ruin_channel_mult := 1.0
## flock_mark: share of the target's missing health added to the pop.
@export var missing_hp_share := 0.0
## escort_aura: seconds before the same ally can be escorted again.
@export var ally_cooldown := 12.0
## flock_mark: popping the drones also shields you for this share of the
## pop's damage, for pop_shield_duration seconds.
@export var pop_shield_share := 0.0
@export var pop_shield_duration := 2.0
## repairs: seconds without damage before it starts, and the regen shares.
@export var idle_time := 4.0
@export var regen_pct := 0.0
@export var ally_regen_pct := 0.0
## Any passive: enemies within this many meters of you are slowed by
## `slow_pct` while they stay there (Monolith's Event Horizon). 0 = none.
@export var slow_aura_radius := 0.0
@export var slow_aura_step := 0.0
@export var slow_aura_steps := 0
## momentum_frost: seconds of moving in a straight line that build frost.
@export var build_time := 3.0
## flux_pull: how far the full-stack hit pulls the target toward you.
@export var pull_distance := 1.5

@export_group("Icebelt, storms and trails (BETA)")
## orbit_belt: ring radius and seconds for a broken shard to regrow.
@export var belt_radius := 1.5
@export var regrow_time := 8.0
## orbit_belt: seconds between two enemy Voyager basic attacks the belt stops
## (0 = it stops none).
@export var belt_attack_gap := 0.0
## afterburn: trail width, and how much faster recharge_key recharges while
## you stand in your own trail (0.5 = 50%).
@export var trail_width := 1.6
@export var recharge_key := "E"
@export var recharge_bonus := 0.0
## enemy_dash: measure from allies this champion buffed instead (see above).
@export var from_buffed_allies := false
@export_group("Light and mirrors (BETA)")
## focal_length: the distances where the bonus starts and where it is full.
@export var focal_near := 2.0
@export var focal_far := 6.0
## reflect_damage: share of the energy damage taken that goes back.
@export var reflect_share := 0.0
## ally_lethal: how recent your shield on the ally must be.
@export var shield_window := 3.0
## ferrous_skin: Kinetic Resist and Energy Resist per enemy Voyager within
## `radius`, and the most it can give.
@export var resist_per_enemy := 0.0
@export var resist_cap := 0.0

@export_group("Signal and orbit Voyagers (BETA)")
## paired: share of the heals and shields you get that your Linked ally gets too.
@export var link_share := 0.25
## harmony: seconds between the two different abilities.
@export var combo_window := 4.0

@export_group("Plates and rams (DEV)")
## scrap_plating: seconds before the same enemy can give another plate.
@export var plate_gap := 1.0
## right_of_way: seconds of moving that ready the ram, how far it knocks the
## target back, and how fast (m/s).
@export var ram_ready_time := 3.0
@export var ram_distance := 1.5
@export var ram_speed := 12.0

@export_group("Pack hunt")
## pack_hunt: how close together the two hits must land, and how long the
## Hunted mark lasts.
@export var hunt_window := 2.0
@export var mark_duration := 4.0

@export_group("Field samples")
## Seconds between samples (0 = this passive spawns none).
@export var sample_interval := 0.0
## Match time of the first sample, in seconds.
@export var sample_start := 90.0
## Samples land at a random spot within this many meters of the champion.
@export var sample_radius := 25.0
## Most samples on the ground at once; no new one drifts in past this.
@export var sample_max := 3
## How close the owner has to walk to collect one.
@export var sample_pickup_radius := 1.2
## XP the owner gains for each sample collected.
@export var sample_xp := 0.0
## Sample Rush: move speed bonus per stack (0.05 = +5%), 0 = none. Each
## sample adds a stack (up to sample_rush_max_stacks). The first stack lasts
## sample_rush_duration seconds; a sample picked up before it wears off adds
## a stack and sample_rush_extend seconds (up to sample_rush_time_cap).
@export var sample_rush_move_pct := 0.0
@export var sample_rush_max_stacks := 3
@export var sample_rush_duration := 4.0
@export var sample_rush_extend := 3.0
@export var sample_rush_time_cap := 10.0
## Sample count -> {ability key -> {AbilityData field -> change}}.
@export var milestones: Dictionary = {}

@export_group("Roche (DEV)")
## tidal_tithe: the theft aura's reach and cut, and the Tidal Mass bank's cap,
## drain per second and the seconds out of combat before it drains.
@export var tithe_radius := 0.0
@export var tithe_pct := 0.0
@export var bank_cap := 0.0
@export var bank_drain := 0.0
@export var bank_idle := 4.0

@export_group("Vela (DEV)")
## trade_wind: move speed per point of bonus attack speed (0.1 = +1% per +10%),
## capped at tw_cap.
@export var tw_ms_per_as := 0.0
@export var tw_cap := 0.0
## Full Sail: seconds of moving after an attack before the next one is
## empowered, its extra reach, and its bonus damage (+ share of KIN).
@export var sail_ready_time := 3.0
@export var sail_range := 0.0
@export var sail_damage := 0.0
@export var sail_ad_ratio := 0.0
@export_group("Umbra and Kessler")
## penumbra: the healing and shield cut on enemy Voyagers within `radius`,
## the Eclipse shield per enemy per second (amount + bonus_hp_ratio x bonus
## health), its cap (cap + cap_hp_ratio x bonus health), seconds out of
## combat before it fades, and the damage cut on allies within ally_radius
## while it holds.
@export var cut_pct := 0.0
@export var bonus_hp_ratio := 0.0
@export var cap_hp_ratio := 0.0
@export var fade_after := 4.0
@export var ally_radius := 4.0
@export var ally_damage_cut := 0.0
## cascade: shards held at most (talents raise it) and their lifetime use
## count and stack_duration; each shard adds amount + ap_ratio x Energy.


## The effect's number for `champ` right now.
## True if this passive alternates between `effect` and `alternate_effect`.
func has_alternate() -> bool:
	return alternate_effect != "" and alternate_effect != "none"


func amount_for(champ) -> float:
	var samples = champ.get("samples_collected")
	return amount + amount_per_level * (champ.level - 1) + ad_ratio * champ.attack_damage \
		+ ap_ratio * champ.ability_power + max_hp_ratio * champ.max_hp \
		+ amount_per_sample * (float(samples) if samples != null else 0.0)


## Unit.DMG_KINETIC, DMG_ENERGY or DMG_TRUE for bonus_damage.
func damage_type_id() -> int:
	return Unit.resolve_damage_type(damage_type, ad_ratio, ap_ratio)


## Stat bonuses at `level` (effect "stats" only).
func stats_at(level: int) -> Dictionary:
	var out := {}
	for k in bonus_stats:
		out[k] = float(bonus_stats[k])
	for k in bonus_stats_per_level:
		out[k] = float(out.get(k, 0.0)) + float(bonus_stats_per_level[k]) * (level - 1)
	if effect != "stats":
		return out
	for k in stats:
		out[k] = float(out.get(k, 0.0)) + float(stats[k])
	for k in stats_per_level:
		out[k] = float(out.get(k, 0.0)) + float(stats_per_level[k]) * (level - 1)
	return out


## The ability changes from every milestone reached with `samples` samples,
## as {ability key -> {field -> change}} (numbers add, bools set).
func milestone_mods(samples: int) -> Dictionary:
	var out := {}
	for at in milestones:
		if samples < int(at):
			continue
		var per_key: Dictionary = milestones[at]
		for key in per_key:
			var into: Dictionary = out.get(String(key), {})
			var m: Dictionary = per_key[key]
			for f in m:
				if typeof(m[f]) == TYPE_BOOL:
					into[f] = m[f]
				else:
					into[f] = float(into.get(f, 0.0)) + float(m[f])
			out[String(key)] = into
	return out


## The sample counts that unlock something, lowest first.
func milestone_counts() -> Array:
	var out := []
	for at in milestones:
		out.append(int(at))
	out.sort()
	return out
