class_name Champion
extends Unit
## A player- or bot-controlled champion: levels, gold, mana, abilities,
## recall, death and respawn. Stats come from a ChampionData resource.
## Leveling works like this (numbers in data/leveling.tres): each level gives
## one skill point, spent through order_level_ability (an ability rank) or
## order_pick_talent, or once neither is possible order_stat_point (a small
## stat boost from data/stat_points.tres). Abilities start unlearned; R unlocks at level 6. The
## passive (ChampionData.passive) fires from the hooks in this file.
## Current stats are always rebuilt by recalculate_stats() from base data,
## level growth and items, so levels and items never overwrite each other.

## Emitted by Inventory (items/inventory.gd) on buy, sell, undo and quest changes.
@warning_ignore("unused_signal")
signal inventory_changed(champ)
## Accepted orders, observed by the optional server/sim decision recorder.
signal decision_order(kind: StringName, value: Variant)

const FOUNTAIN_RADIUS := 6.0
const MAX_ATTACK_SPEED := 2.5
const MAX_ARMOR_PEN := 0.9
const MAX_ENERGY_PEN := 0.9
## Most tenacity a champion can have, however many sources stack.
const MAX_TENACITY := 0.4

var data: ChampionData
var is_player := false
var level := 1
var xp := 0.0
var gold := 0
## Fraction of a gold piece earned but not yet paid out (see Game.award_gold).
var gold_carry := 0.0
var _passive_gold_carry := 0.0
## The part of the passive income not yet recorded that items paid.
var _item_income := 0.0
var cs := 0
## Physical finisher before environmental kill credit is resolved.
var death_finisher: Unit
var last_kill_credited := false
## Hits taken in the current fight, and the summary of the last death
## (core/death_recap.gd). Online the server sends the summary to its owner.
var recap := DeathRecap.new()
var last_recap := {}
var kills := 0
var deaths := 0
## Ansible's Paired: the ally her abilities buffed last (CrewPassives).
var link_partner = null
## Enemy champion kills this champion helped with (see Game._assisters).
var assists := 0
## Gold on this champion's head for its current kill streak (BountyRules),
## paid to whoever ends it. Set by Game._on_unit_died; online, puppets get it
## from the server's roster.
var bounty := 0
## Bounty collected on this champion's last death (0 if none), for the kill
## feed. Online, the server sends it with the death.
var last_shutdown := 0

var mana := 0.0:
	get:
		return shark.bar if shark != null and not puppet else mana
var max_mana := 0.0
var mana_regen := 0.0
var second_wind_active := false
var second_wind_left := 0.0
var net_passive_active := false
var passive_active: bool:
	get:
		if puppet:
			return alive and net_passive_active
		return alive and data != null and data.passive != null and data.passive.effect == "pressurized" and hp > max_hp * data.passive.threshold
var hp_regen := 0.0
## Added to ability damage and shields through AbilityData.ap_ratio.
var ability_power := 0.0
## Cooldowns are divided by (1 + ability_haste / 100).
var ability_haste := 0.0
## Share of auto-attack damage dealt that heals this champion.
var lifesteal := 0.0
## Heals and shields this champion gives other champions are this much
## stronger (0.08 = 8%). From items.
var heal_shield_power := 0.0
## Spell drain: heals this share of ability damage dealt (area and
## damage-over-time hits heal SPELL_DRAIN_AREA_SHARE of it). From items.
var spell_drain := 0.0
const SPELL_DRAIN_AREA_SHARE := 1.0 / 3.0
## Harmonic Conduit (an ally's item): until this match time, your basic
## attacks deal conduit_damage bonus energy damage on hit.
var conduit_until := 0.0
var conduit_damage := 0.0
## Starlight Censer (an enemy's item): who marked this champion, until when,
## and which of their allies already healed off this mark.
var censer_by = null
var censer_until := 0.0
var censer_healed: Array = []
## Item burns (Igniter Cell, Thermite Codex, Pyre Matrix): their own slot,
## separate from Thermite Tag's burn. Energy damage in half-second ticks.
var item_burn_dps := 0.0
var item_burn_time := 0.0
var item_burn_source = null
var _item_burn_tick := 0.0
## Whether the hit this champion just landed was an attack crit (read by
## _on_attack_landed, after the crit flag is cleared).
var _last_hit_crit := false
## heal_near_target passive: when each ally (instance id) can next be healed
## by it, in match time, and whether the passive's own heal is running.
var _passive_heal_ready := {}
var _in_passive_heal := false

## Wounds cut healing (regen and lifesteal) by wound_strength while they last.
var wounded_time := 0.0
var wound_strength := 0.0
var _wound_times := {} # Remaining duration by strength.
## Healing and shield cuts from Voyager kits (Umbra's Penumbra and Full
## Eclipse, Kessler's Debris Field and Kessler Syndrome), keyed by source:
## key -> {"pct", "until" (Game.match_time), "heals", "shields", "owner"}.
## Cuts never stack (Ryan, 2026-12-05): with wounds in the same pool, only
## the strongest one on a Voyager applies. See add_heal_cut.
var heal_cuts := {}
## Seconds left on a full healing block (Full Eclipse) and a full shield
## block (Kessler Syndrome); they drive the status looks and snapshot bits.
var heal_block_time := 0.0
var shield_lock_time := 0.0
## Umbra (EclipseKits): next Penumbra pulse, and Full Eclipse's dome end and
## raised Eclipse shield cap. Kessler: when her Cascade shards
## (passive_stacks) run out.
var eclipse_pulse_at := 0.0
var eclipse_dome_until := 0.0
var eclipse_dome_cap := 0.0
var eclipse_dome_cap_ratio := 0.0
var shards_until := 0.0
## True for Voyagers whose passive EclipseKits runs (Umbra, Kessler).
var eclipse_kit := false

## Six item slots and a ward slot. Buy and sell through order_buy / order_sell.
var inventory: Inventory = null
## Item ids a bot shops along, in buy order: one of its Voyager's recommended
## paths (data/items/champion_builds.tres). Empty means its class build.
var build_path: Array = []

var abilities := {}       ## key -> AbilityData at its current rank (what casts use)
var druid_brood := 0
var druid_q_cooldowns := [0.0, 0.0, 0.0]
var druid_aura_elapsed := 0.0
var druid_mana_ready := 0.0

var base_abilities := {}  ## key -> AbilityData from the champion's data (rank 1)
var ability_order := []   ## keys in Q, W, E, R order
var ranks := {}           ## key -> rank learned (0 = not learned yet)
## Unspent skill points. One per level.
var skill_points := 1
## Talent tier level -> index of the option taken.
var talent_picks := {}
## StatPointOption id -> points spent on it (leftover skill points, see
## data/stat_points.tres).
var stat_point_picks := {}
## Forge Cores (ForgeRules, data/forge_rules.tres): option id -> normal picks,
## option id -> Overcharged picks, Cores bought, and the two stats on offer
## from the last Core ([{"id", "over"}], empty once picked).
var forge_picks := {}
var forge_over := {}
var forge_bought := 0
var forge_offer: Array = []
var cooldowns := {}       ## key -> seconds left (with charges: until the next charge)
## key -> charges ready, for abilities that hold more than one (AbilityData.charges).
var charges := {}
## key -> true while this cast can still get its refund_on_hit back.
var _refund_open := {}
## Hold-to-charge abilities (AbilityData.charge_time, Salvor's Reel In): the
## key charging now ("" for none), how long it has charged, where it aims,
## and how long to hold before it fires on its own (bots tap or hold).
var charging_key := ""
var charge_held := 0.0
var charge_point := Vector3.ZERO
var charge_hold_for := 0.0
var seen_abilities := {}  ## key -> true once the other team has seen it used

## Utility spells (data/spells/): two SpellData, on D (0) and F (1). Set
## through set_spells. Cooldowns are seconds left, per slot, and tick while
## dead too. seen_spells[slot] is true once the spell has been used where
## anyone could see (enemies then see its cooldown, as with abilities).
var spells: Array = []
var spell_cooldowns: Array = [0.0, 0.0]
var seen_spells := {}
## Why the last use_spell call did nothing ("" if it worked), for the HUD.
var last_spell_error := ""
## Burn state (burn_dps, burn_time, burn_source...) lives on Unit so minions
## and jungle monsters burn too; a champion ticks it in its own _simulate.

## Wards this champion has placed that are still standing, oldest first.
var placed_wards: Array = []
## Null Buoys this champion has standing (oldest first).
var placed_null_buoys: Array = []

var spawn_point := Vector3.ZERO
var respawn_left := 0.0
var recall_left := -1.0
## A general channel (recapturing a ruin, picking up a drone drop, base
## teleport): stand still for `channel_time`, then `_channel_done` runs.
## Anything that cancels recall cancels it too.
var channel_left := -1.0
## Pair synergy stat bonuses currently on (bond name -> stats), see core/synergies.gd.
var synergy_stats := {}
## Short stat bonuses by name -> {"stats": {}, "until": match time} (relics).
var timed_stats := {}

## Relay gate relics (5v5, core/relics.gd). The 3 RelicData chosen before the
## match, the one held (null until a win) and its tier (1-3).
var relic_loadout: Array = []
var relic = null
var relic_tier := 0
## Match time an active relic is ready again.
var relic_ready_at := 0.0
## True after a first win until the player picks from their loadout.
var relic_choice_pending := false
var relic_choice_until := 0.0
## Reactor page in use (core/reactor_page.gd): {"nodes", "module", "strain"}.
## Empty = no page (old tests, tutorial). Set it with ReactorPage.assign.
var reactor_page := {}
## Relic bookkeeping: Railcharge's attack count, Momentum Core's stack.
var relic_counter := 0
var relic_stack := 0.0
## Phase Drive: hidden until this match time (0 when not hidden).
var phase_until := 0.0
## Light and mirrors (Photon, Albedo, Mirage; BETA). Seconds left on each:
## Mirror Plate's reflect (the next enemy skillshot turns around), Fade's
## ghosting (skillshots pass through), Shimmer's veil (hidden, untargetable)
## and Focus (attacks bounce off mirrors mirror_focus_bounces more times).
var reflect_time := 0.0
var reflect_ability: AbilityData = null
var ghost_time := 0.0
var veil_time := 0.0
var mirror_focus_time := 0.0
var mirror_focus_bounces := 0
## Shimmer (passive "ally_lethal"): ally -> match time this champion last
## shielded it, and ally -> match time it can be saved again.
var _shimmer_shielded := {}
var _shimmer_ready := {}
var channel_time := 0.0
var channel_label := ""
## "base" (base teleport) or "transit" (Relay Transit) while the channel is a
## teleport, else "". Effects and the online client use it (visuals/recall_fx.gd).
var channel_teleport := ""
var _channel_done := Callable()
var base_teleport_anchor: WeakRef
var empower_time := 0.0
## Spellblade passive: seconds left on the charged next attack (0 when none).
var spellblade_time := 0.0
## Beepis's Courier's Rhythm (passive effect double_shot): seconds left
## on the charge a cast gives; the next attack fires twice and spends it.
## StatusFx draws it as "rhythm".
var double_shot_time := 0.0
## The empower ability waiting on the next attack, so its talent effects
## (stun, slow, drain...) land with it; then queued until that attack lands.
var empower_ability: AbilityData = null
var _empower_landing: Array = []
var _instant_parried := false
## True between queueing an empowered attack and its shot being made, so a
## ranged shot takes its empower with it (see _setup_projectile).
var _empower_shot_pending := false
## Amplifier Array and similar: bonus damage on each attack and ability hit
## while amplify_time lasts (see AbilityRunner "ally_amplify").
var amplify_damage := 0.0
var amplify_time := 0.0

## Passive state: internal cooldown left and auto-attacks counted.
var passive_cooldown_left := 0.0
## Passives with an alternate_effect: true when the next firing uses it.
var passive_alternate := false
var attack_counter := 0
## Max health earned for the rest of the match (Ballast Plating roots on
## enemy Voyagers). Never resets on death; a new match makes a new champion.
var permanent_max_hp := 0.0
## attack_stacks passives (Coil's Polarity): stacks built by auto-attacks and
## seconds until they fall off, and (puppets) the match time Coil's charged
## look lasts until, from its shock effect events.
var passive_stacks := 0
var passive_stack_left := 0.0
## Truss's Dug In (TrussKit.tick_dug_in): next check, when a lost stack may
## drop, and the level its bonus was built for.
var dug_in_check := 0.0
var dug_in_hold_until := 0.0
var dug_in_level := 0
var charged_until := 0.0
## Tachyon: the next auto-attack is a Pre-fire (Step Back), and Causality
## Loop's replays (AbilityData kind "replay") run for loop_time seconds.
var prefire_ready := false
var loop_time := 0.0
var replay_ability: AbilityData = null
## Quasar: the lens her next beam bends at (LensEffect, Lensing), the beam she
## is channeling (BeamEffect, kind "channel_beam") with where she is aiming it
## and the seconds left on it, and when Feed can next add a charge.
var lens_node = null
var beam_node = null
var beam_aim := Vector3.ZERO
var beam_channel_left := 0.0
var red_light_time := 0.0
var red_light_absorbed := 0.0
var alert_time := 0.0
var klaxon_charge: AbilityData
## Klaxon: Red Alert's warning ring, freed if the windup is cancelled.
var alert_ring: Node3D
## Lagrange's Transfer Orbit wind-up (OrbitKit): seconds left (rooted, no
## attacks or casts), what it lands beside, the ability and its landing ring.
var orbit_windup := 0.0
var orbit_target = null
var orbit_ability: AbilityData = null
var orbit_zone = null
var _feed_ready_at := 0.0
## 1 while Quasar's core is fully fed (Feed at full charge), else 0.
var fed_full := 0.0
## Solstice: 1 in Night stance (0 is Day), and the seconds left on her dual
## stance (Solstice, kind "dual_stance"). Statuses loop_time, fed_full,
## night_stance and dual_time ride in snapshot flags2 (StatusFx.FLAGS2), so
## puppets online show them too.
var night_stance := 0.0
var shark: SharkbiteKit
var shark_form := "sharkbite"
var zerus_form := "shroud"
## This Voyager's own rules (abilities/kits/<id>_kit.gd), or null.
var kit: VoyagerKit
## Set while something else moves this Voyager: swallowed, riding, clinging or
## walked along a path (abilities/kits/carry.gd).
var carry: Carry
## More damage dealt for a while (apply_damage_boost).
var damage_boost := 0.0
var damage_boost_until := 0.0
## A death before worth_until pays only this share of kill gold and XP.
var worth_share := 1.0
var worth_until := 0.0
## The model is hidden because someone swallowed this Voyager.
var _model_held := false
## Just called back to life: untargetable until this match time (revive_at).
var safe_until := 0.0
var sapper: SapperKit
var gemini: GeminiKit
var gemini_attack: Dictionary = {}
var launchpad: LaunchpadKit
var pad_flight: Dictionary = {}
var pad_countdown_remote := false
var pad_model_lift := 0.0
var pad_passive: PassiveData
var pad_attack_until := 0.0
var pad_released: PassiveData
var flyby: FlybyKit
var coupler: CouplerKit
var geyser: GeyserKit
var hawser: HawserKit
var zerus: ZerusKit
var inactive_cooldowns := {}
var inactive_abilities := {}
var dual_time := 0.0
## Mass Shell (AbilityData.shield_burst_share): the shield ability whose
## leftover bursts when the shield runs out, and the match time it must run
## out by (a longer shield from someone else doesn't count).
var shell_burst: AbilityData = null
var shell_burst_until := 0.0
## Event Horizon exposure in seconds, tracked separately for each enemy.
var _aura_exposure := {}
## Field samples (PassiveData "Field samples"): how many this champion's
## team has collected for it, and the match time the next one drifts in.
var samples_collected := 0
var _sample_next := -1.0
## Sample Rush (PassiveData.sample_rush_move_pct): stacks of bonus move
## speed from samples, and seconds left before they all wear off.
var sample_rush_stacks := 0
var sample_rush_left := 0.0
## Charged Glove payload for an instant hit or the shot being created.
var _charged_bonus := 0.0
## Lifesteal surge (AbilityData.lifesteal_buff_pct): extra lifesteal until
## surge_time runs out, then surge_hp_cost of current health is lost.
var surge_lifesteal := 0.0
var surge_time := 0.0
## Absolute match times, oldest cast first. Sent to clients for the HUD and aura.
var breach_surge_ends := PackedFloat64Array()
var surge_hp_cost := 0.0
## Heal over time from abilities (ally_heal with a duration).
var hot_rate := 0.0
var hot_time := 0.0
## Champion credited with the heal over time's healing (post-game stats).
var hot_source = null

var dashing := false
var _dash_target := Vector3.ZERO
var _dash_speed := 0.0
var _leap_left := 0.0
## Called once when the current dash reaches its destination (engage dashes).
var _dash_arrive := Callable()
## Runs every step of the current dash (Long Burn looks for a Voyager to hit).
var dash_step := Callable()
var _dash_heal: AbilityData
var _dash_healed_units := {}
## The ability whose dash hits the enemies it passes through (Glass's Slipstream).
var _dash_hit: AbilityData
var _dash_hit_units := {}
## Frost Shell (expire_slow_pct): the shield ability and when its chill pulses.
var frost_shell: AbilityData = null
var frost_shell_at := 0.0
## Waypoint: the marker this champion can blink to (a Construct), or null.
var _waypoint = null
## Coma (passive effect "momentum_frost"): frost is built, and the next
## ability slows more. _coma_time is how long it has moved straight so far.
## 1 while frost is built, 0 otherwise (a number so the snapshot's FLAGS2
## carries it: StatusFx "frosted").
var coma_frost := 0.0
var _coma_time := 0.0
var _coma_gap := 0.0
var _coma_dir := Vector3.ZERO
## Flux (passive trigger "flux"): which cast already added its stack.
var _cast_serial := 0
var _flux_counted := -1

## Approximate movement per second, used by the bot to lead its skillshots.
var velocity := Vector3.ZERO
var _last_pos := Vector3.ZERO

## The player's in-game name (PlayerProfile), shown over the champion in
## place of the champion's name. Empty for bots.
var player_name := ""
## Online, other champions' mana arrives as a share of their maximum (0..1);
## -1 means use mana / max_mana (offline, and our own champion online).
var net_mana_ratio := -1.0
const BOND_ICONS := preload("res://ui/bond_icons.gd")
const RIVAL_BADGE := BOND_ICONS.RIVAL
const SQUAD_BADGE := BOND_ICONS.SQUAD
var _bond_plate_nodes := {}
var bond_badges := 0:
	set(value):
		if value != bond_badges:
			bond_badges = value
			_sync_bond_plates()
var _name_label: Label3D
var _plate_player := ""
var _plate_unit := ""
var _plate_level := -1
var _plate_status := ""
## Mana bar under the health bar (hidden for champions without mana).
var _mana_root: Node3D
var _mana_fill: MeshInstance3D
## The share of the mana bar `_mana_fill` last drew.
var _mana_shown := -1.0
var _cd_label: Label3D
var _cd_names := PackedStringArray()
var _cd_seconds := PackedFloat64Array()
var _cd_parts := PackedStringArray()
var _cd_text := ""
var _range_ring: MeshInstance3D
## The lit team ring on the ground (ArtDirection.team_ring); follows the
## model's visibility (hidden inside a Stow, while dead).
var _team_ring: MeshInstance3D
## Only on your own screen, only on your own Voyager: a white ring inside the
## team ring and a white frame round a larger health bar (_mark_own).
var _own_ring: MeshInstance3D
var _own_frame: MeshInstance3D
const OWN_BAR_SCALE := 1.12
## How far the mana bar and the cooldown line hang under the health bar.
const MANA_DROP := -0.2
const CD_DROP := 0.42
## How far the name stands over the middle of the health bar.
const NAME_RISE := 0.44
## Where Voyagers' plates and bodies are on screen this frame, so minion health
## bars can step back behind them (Minion._behind_voyager).
static var screen_rects: Array[Rect2] = []
## Gold shell shown while in stasis.
var _stasis_shell: MeshInstance3D
var _body_mat: StandardMaterial3D
var _nose_mat: StandardMaterial3D
## The champion's own model (entities/models/<name>.gd), or null when it has
## none yet and uses the plain capsule.
var model: ChampionModel = null
var _model_last_pos := Vector3.ZERO
## Remote interpolation can use a different clock from the local simulation.
var model_interpolation_delta := 0.0
## This champion's pet (entities/pet.gd), if its data has one.
var pet = null
## The model reads strafe_gun for this attack; strafe_next_gun tracks alternation.
var strafe_gun := ""
var strafe_next_gun := "R"
var strafe_tally := 0
var strafe_reload_until := 0.0
var strafe_slide_end := -INF
var strafe_slide_ready := 0.0
var strafe_pin_ready := 0.0
var strafe_voyager_hit := -INF
var strafe_camouflaged := false
## Roche (RocheKit): Tidal Mass bank, stolen amounts waiting to pay out,
## timers, last combat time and the Tidebind tether.
var roche_bank := 0.0
var roche_pool_heal := 0.0
var roche_pool_shield := 0.0
var roche_tick_left := 0.0
var roche_payout_left := 0.0
var roche_combat_at := -INF
var roche_tether = null
var roche_tether_left := 0.0
var roche_tether_tick := 0.0
## Vela (VelaKit): Full Sail charge time, ready flag, Solar Sail stacks.
var vela_move_time := 0.0
var vela_sail_ready := false
var vela_remote_solar := false # Public Solar Sail appearance on remote puppets.
var vela_solar_stacks := 0
var vela_last_pos := Vector3.ZERO
## Coupler's Right Of Way: seconds of moving toward the ram, where he was last
## frame, and whether the attack landing right now carries it.
var way_time := 0.0
var way_last_pos := Vector3.ZERO
var way_ramming := false
## Salvor's Scrap Plating: enemy instance id -> match time it can give a plate again.
var plate_ready_at := {}
## Payload (PayloadKit): Paint spots left in this cast, the cast's serial,
## which units a Paint cast already struck, and the Laser Designator hit.
var payload_paint_left := 0
var payload_paint_cast := 0
var payload_paint_hits := {}
var payload_strike_hit: AbilityData = null
var spin := 0.0
## Spectator puppets do not receive private talent picks.
var spectator_spin_cap := 0.0
var spin_combat_at := -100.0
var torque_stunned_until := -100.0
var clutch_time := 0.0
## Drogue (DrogueKit): last combat with an enemy Voyager or tower (High
## Orbit), Radar Blackout's empowered attack, and Drop's target.
var drogue_combat_at := -100.0
var drogue_orbit_shown := false
var drogue_blackout := false
var drogue_blackout_until := 0.0
var drogue_drop_target = null
var drogue_drop_last := Vector3.ZERO
var drogue_drop_ability: AbilityData = null
## Stowaway (StowawayKit): the minion she rides (null when out), when the ride
## ends, seconds left (synced as the "stowed" flag), hops left, the Stow
## ability, when the Free Ride crit runs out, and Breakout's marked target,
## mark end, bursts left and ability.
var stow_carrier = null
var stow_until := 0.0
var stow_left := 0.0
var stow_hops_left := 0
var stow_ability: AbilityData = null
var stow_crit_until := 0.0
var stow_mark_target = null
var stow_mark_until := 0.0
var stow_bursts_left := 0
var stow_mark_ability: AbilityData = null
## The last thing this champion's attack was released at, and when (a pet
## joins in).
var last_attack_target = null
var last_attack_at := -100.0
## The last enemy champion that damaged this champion, and when (a pet
## guards against it).
var last_hit_by = null
var last_hit_at := -100.0
## Binary Lock (passive "pack_hunt"): target -> {"self": time, "pet": time}
## of the last hits, and target -> match time it can be Hunted again.
var _hunt_hits := {}
var _hunt_ready := {}
## New BETA Voyagers: Scaffold Wall goes up this much faster after a Bolt Gun
## hit; Reform's kill refund watch; Flock Strike's takedown resets; Scatter's
## hide-after; Tow Back's start point; Running Repairs' last hit time.
var wall_speedup := 0.0
var _refund_watch := {}
var _reset_keys := PackedStringArray()
var _takedown_reset_until := {}
var _reset_until := 0.0
var _phase_at := -1.0
var _phase_secs := 0.0
var _dash_origin = null
var _recast_point = null
var _recast_exclude = null
var _last_damaged_at := -100.0
signal health_damage_taken(amount: float, source: Unit)
var last_hit_taken_at := -100.0  ## Includes hits absorbed by shields.
var _aura_left := 0.0
## escort_aura: match time each ally (by instance id) can be escorted again.
var _escort_ready := {}
## Ability key -> match time until which casting it again recasts it
## (AbilityData.recast_window: Orbital Swap).
var _recast_until := {}
# Separate from dash-back recasts. These deadlines keep running through death.
var _burst_until := {}
var _burst_gap_until := {}
var _model_was_dashing := false
## Capcom's Manifest: which crate type Drop Crate calls next (0 heal, 1
## shield, 2 speed; index into Pickup.KINDS).
var supply_next := 0
var supply_beacon: Construct
## Accretor's Accrete: seconds until the next piece of debris can drop.
var _debris_ready_at := 0.0
## Q.U.I.N.N.'s Treads: 0..1, how much of the moving armor is up right now.
var treads := 0.0
var _treads_still := 0.0
var _model_primed := false
## Seconds of death animation left (ChampionModel.DEATH_TIME): the body stays
## drawn while it falls, its bars and labels hidden, then hides.
var _death_anim_left := 0.0
## Overlays (bars, labels, status looks) hidden while the death plays.
var _death_hidden: Array = []
## Oort's Belt (passive effect "orbit_belt"): the shards circling this
## champion or an ally it lent them to. Null for everyone else.
var belt: OrbitBelt = null
## Cinder's Burnout: the next dash's afterburn trail lasts this long instead
## of the passive's duration (0 = the passive's).
var trail_override := 0.0
## Allies this champion's buffs are on, unit -> match time they end (Gyre's
## Pressure Front measures from them).
var _buffed := {}
## Duelists (abilities/duel_kits.gd). Orbit Lock: the enemy this champion is
## tethered to, seconds left and the extra damage it deals to it.
var lock_target = null
var lock_time := 0.0
var lock_amp := 0.0
## Heat Flare: seconds left of the burn around this champion.
var flare_time := 0.0
var flare_ability: AbilityData = null
var flare_damage := 0.0
var flare_tick := 0.0
## Parsec Jump: seconds left in the air, and where it lands.
var jump_time := 0.0
# Zero preserves the old Summit pose for recordings without an origin.
enum JumpOrigin { LEGACY, PEAK_DROP, CARRIED }
var jump_origin := JumpOrigin.LEGACY
var _jump_ability: AbilityData
var jump_dest := Vector3.ZERO
var _dash_from := Vector3.ZERO
## Meters the dash covered before bend_dash turned it.
var _dash_run := 0.0
## Roadmap Voyagers (BETA): Sable's marks can be paused while Dead of Night
## spends them; Ferrite's Ferrous Skin resists and Polarity Shield window.
var marks_paused := false
var ferrous_resist := 0.0
var _ferrous_left := 0.0
var magnet_shield: AbilityData = null
var magnet_shield_until := 0.0


func apply_data(d: ChampionData, t: int) -> void:
	data = d
	shark = SharkbiteKit.new() if d.resource_kind == "shark_bar" else null
	if d.passive != null and d.passive.effect == "cut_off":
		add_to_group("airlock_voyagers")
	elif is_in_group("airlock_voyagers"):
		remove_from_group("airlock_voyagers")
	if not d.brood_variants.is_empty():
		attack_damage_type = DMG_ENERGY
	team = t
	is_champion = true
	stats = MatchStats.new()
	unit_name = d.display_name
	inventory = Inventory.new(self)
	# Plus the mode's bonus (ModeRules.starting_gold_bonus; The Spire adds some).
	gold = Shop.starting_gold() + Game.mode_rules().starting_gold_bonus
	attack_range = d.attack_range
	sight_radius = d.sight_radius
	windup_fraction = d.windup_fraction
	projectile_speed = d.projectile_speed
	kit = VoyagerKit.make(self)
	gemini = GeminiKit.new() if d.passive != null and d.passive.effect == "copilot" else null
	recalculate_stats()
	hp = max_hp
	mana = max_mana
	radius = 0.6
	projectile_origin_height = 1.3
	bar_width = VOYAGER_BAR_WIDTH
	voyager_bar = true
	bar_height_offset = 2.7
	sapper = SapperKit.new() if d.passive != null and d.passive.effect == "breaching_hammer" else null
	launchpad = LaunchpadKit.new() if d.passive != null and d.passive.effect == "clear_the_pad" else null
	flyby = FlybyKit.new() if d.passive != null and d.passive.effect == "gravity_assist" else null
	coupler = CouplerKit.new() if d.abilities.any(func(a: AbilityData) -> bool: return a.kind == "hitch_chain") else null
	geyser = GeyserKit.new() if d.passive != null and d.passive.effect == "thin_crust" else null
	hawser = HawserKit.new() if d.passive != null and d.passive.effect == "tip_weight" else null
	if d.passive != null and d.passive.effect == "residue":
		zerus = ZerusKit.new()
	eclipse_kit = d.passive != null and d.passive.effect in ["penumbra", "cascade"]
	for a in d.abilities:
		if a.form_variant != null and (shark == null or a.key == "R") and gemini == null and (kit == null or kit.splits_cooldown(a.key)):
			inactive_cooldowns[a.key] = 0.0
		base_abilities[a.key] = a
		ranks[a.key] = d.starting_rank(a)
		ability_order.append(a.key)
		cooldowns[a.key] = 0.0
		_refresh_ability(a.key)


func _ready() -> void:
	bar_priority = 10
	super._ready()
	Game.unit_died.connect(_on_any_unit_died)
	if data != null and data.passive != null and data.passive.effect == "orbit_belt" and belt == null:
		belt = OrbitBelt.attach(self, data.passive)
	if data != null and data.pet != null and not puppet:
		_spawn_pet.call_deferred()


## Creates this champion's pet beside it (servers and offline play; online
## clients get the pet as a puppet from the server).
func _spawn_pet() -> void:
	if pet != null or get_parent() == null:
		return
	var p := Pet.new()
	p.setup(self, data.pet)
	get_parent().add_child(p)
	p.global_position = Game.push_out_of_rocks(p._heel_spot(), p.radius)
	pet = p


## True while this champion's pet is up and fighting.
func pet_up() -> bool:
	return pet != null and is_instance_valid(pet) and pet.is_up()


## The pet's display name ("The Pickler"), or "Pet".
func pet_name() -> String:
	return data.pet.display_name if data != null and data.pet != null else "Pet"


## Kinetic above this champion's base for its level (items and the like).
func bonus_attack_damage() -> float:
	if data == null:
		return 0.0
	return maxf(0.0, attack_damage - (data.attack_damage + data.ad_per_level * float(level - 1)))


## Adds `amount` max health (and as much current health) for the rest of the match.
func add_permanent_health(amount: float) -> void:
	if amount <= 0.0 or data == null:
		return
	permanent_max_hp += amount
	recalculate_stats()


## True when this Voyager's kit scales with Pace (the stats panel shows it).
func uses_pace() -> bool:
	if data == null:
		return false
	if data.passive != null and data.passive.toll_pace_ratio > 0.0:
		return true
	for a in data.abilities:
		if a != null and (a.pace_ratio > 0.0 or a.line_burst_pace_ratio > 0.0):
			return true
	return false


## Pace (Meridian's scaling stat): move speed right now above the level-1
## base, x 100. Boots (+0.7 m/s) are 70 Pace; level growth, items and haste
## all count, and a slow can take it down to 0, never below.
func pace() -> float:
	if data == null:
		return 0.0
	return maxf(0.0, current_move_speed() - data.move_speed) * 100.0


## Kinetic Resist plus Energy Resist above this champion's base for its
## level (items, talents, Halo Field and the like).
func bonus_resists() -> float:
	if data == null:
		return 0.0
	var lv := float(level - 1)
	var ka := maxf(0.0, armor - (data.armor + data.armor_per_level * lv))
	var ea := maxf(0.0, energy_resist - (data.energy_resist + data.energy_resist_per_level * lv))
	return ka + ea + 2.0 * bonus_resist()


## Bonus Kinetic Resist and Energy Resist right now: timed bonuses (Halo
## Field, Dense) plus Q.U.I.N.N.'s Treads while moving, Ferrite's Ferrous Skin and
## Salvor's Scrap Plating.
func bonus_resist() -> float:
	var b := super.bonus_resist() + ferrous_resist
	if treads > 0.0 and data != null and data.passive != null and data.passive.effect == "treads":
		b += treads * data.passive.amount_for(self)
	return b + ScrapPlating.resist(self)


## Q.U.I.N.N.'s Treads: the moving armor builds up over `stack_duration` seconds
## of moving and fades over `duration` seconds once stopped. A dash or a
## charge counts as moving; being rooted or stunned does not.
func _tick_treads(delta: float) -> void:
	var p: PassiveData = data.passive
	var moving: bool = (Vector3(velocity.x, 0.0, velocity.z).length() > 0.6 or dashing) and not is_rooted() and not is_stunned()
	if moving:
		_treads_still = 0.0
		treads = minf(1.0, treads + delta / maxf(p.stack_duration, 0.05))
	else:
		_treads_still += delta
		treads = maxf(0.0, treads - delta / maxf(p.duration, 0.05))


## Accretor's Accrete: an enemy ability landed near `near_pos`; drop a piece
## of debris between it and this champion (one per passive cooldown, at most
## `count` lying around).
func drop_debris(near_pos: Vector3) -> void:
	var p: PassiveData = data.passive if data != null else null
	if p == null or not alive or Game.world == null or Game.match_time < _debris_ready_at:
		return
	if Pickup.owned_by(self, ["debris"]).size() >= maxi(p.count, 1):
		return
	_debris_ready_at = Game.match_time + maxf(p.cooldown, 0.1)
	var from := Vector3(near_pos.x, 0.0, near_pos.z)
	var me := Vector3(global_position.x, 0.0, global_position.z)
	var side := randf_range(-1.0, 1.0)
	var away := (from - me)
	if away.length() < 0.3:
		away = Vector3(sin(rotation.y), 0.0, cos(rotation.y))
	away = away.normalized()
	var spot := me + away.rotated(Vector3.UP, side * 1.2) * randf_range(1.6, 3.0)
	var k := Pickup.new()
	k.kind = "debris"
	k.team = team
	k.dropper = self
	k.only_owner = true
	k.duration = p.stack_duration
	k.pickup_radius = 0.8
	k.fx_style = "passive:" + FxCatalog.champion_id(self)
	k.apply = func(u, _k: Pickup): u.collect_debris()
	Game.world.add_child(k)
	k.global_position = Game.push_out_of_rocks(Game.clamp_to_map(spot), 0.4) as Vector3
	Game.emit_fx("passive", self, null, {"effect": "accrete_drop"})


## Accretor walks over (or Gathers) a piece of debris: a shield of
## max_hp_ratio of max health per piece, stacking up to `count` pieces, for
## `duration` seconds.
func collect_debris() -> void:
	var p: PassiveData = data.passive if data != null else null
	if p == null or not alive:
		return
	var per := p.amount_for(self)
	if passive_stacks >= maxi(p.count, 1):
		# Full: the shield just lasts longer (not while shield-locked).
		if shield_gain_mult() > 0.0:
			shield_time = maxf(shield_time, p.duration)
	else:
		passive_stacks += 1
		add_shield(per, p.duration, self)
	passive_stack_left = p.duration
	Game.emit_fx("passive", self, null, {"effect": "accrete"})


## Health above this champion's base for its level.
func bonus_health() -> float:
	if data == null:
		return 0.0
	return maxf(0.0, max_hp - (data.max_hp + data.hp_per_level * float(level - 1)))


func _build_visual() -> void:
	model = ChampionModel.create(data, team_color, VoyagerSkins.worn(self))
	SkinKit.joined(self)
	if model != null:
		add_child(model)
		# Lit Hull: the team reads from a lit ring on the ground (solid blue,
		# notched red, dashed green), not from the body's paint.
		_team_ring = ArtDirection.team_ring(team, team_color, radius + 0.12)
		add_child(_team_ring)
	else:
		_build_capsule()
	_build_overlays()


## Fallback body for champions without a model: a capsule with a team band
## and a nose that shows which way it faces.
func _build_capsule() -> void:
	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = radius
	cap.height = 2.0
	body.mesh = cap
	body.position.y = 1.0
	# The champion's own tint, darkened, with a glowing team edge
	# and a team-lit band so both sides read apart at a glance.
	_body_mat = DarkRelay.hull_mat(data.color_tint.darkened(0.55))
	DarkRelay.add_rim(_body_mat, team_color, 0.06, 2.4)
	body.material_override = _body_mat
	add_child(body)

	var band := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = radius * 0.98
	torus.outer_radius = radius * 1.1
	band.mesh = torus
	band.position.y = 1.15
	band.scale.y = 0.6
	band.material_override = DarkRelay.glow_mat(team_color, 2.6)
	add_child(band)

	# A nose so you can see which way the champion faces.
	var nose := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.22
	cone.height = 0.5
	nose.mesh = cone
	nose.rotation_degrees.x = 90.0
	nose.position = Vector3(0, 1.3, radius + 0.15)
	_nose_mat = make_mat(Color(0.95, 0.95, 0.9))
	_nose_mat.emission = Color(1.0, 0.9, 0.4)
	_nose_mat.emission_energy_multiplier = 3.0
	nose.material_override = _nose_mat
	add_child(nose)


func _build_overlays() -> void:
	_name_label = _make_label(Vector3(0, bar_height_offset + NAME_RISE, 0), 40)
	_cd_label = _make_label(Vector3(0, bar_height_offset - CD_DROP, 0), 34)
	_cd_label.modulate = Color(1, 0.85, 0.5)

	# Attack range (hold the range key): the Lit Hull marker style, a dashed
	# edge with inward ticks like tower reach, not a plain circle.
	_range_ring = NpcCue.marker(self, attack_range + radius, Color(DarkRelay.SIGNAL, 0.55), 0, 0.04, 0.04)
	_range_ring.name = "RangeRing"
	_range_ring.visible = false

	_stasis_shell = MeshInstance3D.new()
	var shell := SphereMesh.new()
	shell.radius = radius + 0.45
	shell.height = (radius + 0.45) * 2.0
	_stasis_shell.mesh = shell
	_stasis_shell.position.y = 1.0
	var shell_mat := DarkRelay.glow_mat(Color(1.0, 0.86, 0.45), 1.6)
	shell_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shell_mat.albedo_color.a = 0.35
	_stasis_shell.material_override = shell_mat
	_stasis_shell.visible = false
	add_child(_stasis_shell)


## The name over the champion's head: the player's name, or for a bot the
## champion's name marked as a bot.
func overhead_name() -> String:
	return player_name if player_name != "" else "%s (Bot)" % unit_name


func _sync_bond_plates() -> void:
	BOND_ICONS.sync_plates(self, _bond_plate_nodes, bond_badges)


## Share of mana left, 0..1 (0 for champions without mana).
func mana_ratio() -> float:
	if net_mana_ratio >= 0.0:
		return clampf(net_mana_ratio, 0.0, 1.0)
	if max_mana <= 0.0:
		return 0.0
	return clampf(mana / max_mana, 0.0, 1.0)


## Whether this champion uses mana at all (champions that don't get no bar).
func uses_mana() -> bool:
	return max_mana > 0.0


func _build_bar() -> void:
	super._build_bar()
	_sync_bond_plates()
	# A thinner mana bar just under the health bar, in the same billboard.
	_mana_root = Node3D.new()
	_mana_root.position = Vector3(0, MANA_DROP, 0)
	_bar_root.add_child(_mana_root)
	_mana_fill = build_mana_fill(_mana_root, bar_width, bar_priority, SharkbiteKit.BAR_COLOR if shark != null else DarkRelay.MANA)
	_mana_root.visible = alive and uses_mana() and not hidden_in_peak_drop()


static func build_mana_fill(root: Node3D, width: float, priority: int, color: Color) -> MeshInstance3D:
	var bg := MeshInstance3D.new()
	bg.mesh = bar_quad(Vector2(width + 0.08, 0.11))
	bg.material_override = bar_mat(Color(0, 0, 0, 0.75), priority)
	root.add_child(bg)
	var fill := MeshInstance3D.new()
	fill.mesh = bar_quad(Vector2(width, 0.06))
	fill.material_override = bar_mat(color, priority + 1)
	root.add_child(fill)
	return fill


func _update_bar() -> void:
	super._update_bar()
	if _bar_root != null:
		_bar_root.visible = alive and not hidden_in_peak_drop()
	_mark_own(self == Game.player and not Game.spectating)
	if _mana_root == null:
		return
	_mana_root.visible = alive and uses_mana() and not hidden_in_peak_drop()
	if not _mana_root.visible:
		return
	var r := mana_ratio()
	if r != _mana_shown:
		_mana_shown = r
		set_mana_fill(_mana_fill, bar_width, r)


## Shows or hides what marks your own Voyager.
func _mark_own(own: bool) -> void:
	if _bar_root == null or (_own_ring == null and not own):
		return
	if _own_ring == null:
		_own_ring = ArtDirection.team_ring(Game.TEAM_BLUE, Color.WHITE, radius - 0.02)
		_own_ring.name = "OwnRing"
		add_child(_own_ring)
		_own_frame = MeshInstance3D.new()
		_own_frame.name = "OwnFrame"
		_own_frame.mesh = bar_quad(Vector2(bar_width + 0.16, VOYAGER_BAR_HEIGHT + 0.15))
		_own_frame.material_override = bar_mat(Color.WHITE, bar_priority - 1)
		_bar_root.add_child(_own_frame)
	_own_frame.visible = own
	_own_ring.visible = own and alive and _team_ring != null and _team_ring.visible
	bar_grow = OWN_BAR_SCALE if own else 1.0


static func set_mana_fill(fill: MeshInstance3D, width: float, r: float) -> void:
	fill.visible = r > 0.0
	fill.scale.x = maxf(r, 0.001)
	fill.position.x = -(1.0 - r) * width * 0.5


func _make_label(pos: Vector3, size: int) -> Label3D:
	return make_plate_label(self, pos, size)


static func make_plate_label(unit: Unit, pos: Vector3, size: int) -> Label3D:
	var l := Label3D.new()
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.font_size = size
	l.outline_size = 8
	l.pixel_size = 0.006
	l.position = pos
	# Above every health bar (Voyager bars use bar_priority 10-12).
	l.outline_render_priority = 13
	l.render_priority = 14
	unit.add_child(l)
	return l


## The camera distance at which name plates are drawn at their normal size.
const PLATE_REF_DIST := 20.0
## How far plates grow when the camera is far away.
const PLATE_MAX_SCALE := 2.6
var _xray_checked := false
var _xray_dropped := false
static var _xray_mats := {}
## World units the overhead stack is raised to clear another Voyager's plate.
var plate_lift := 0.0
var plate_lift_target := 0.0
static var _stack_frame := -1


## Grows the name plate, cooldown line and bars with the camera's distance
## (never below normal size), so names stay readable zoomed out.
func _update_plate_scale() -> void:
	var cam: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null or _name_label == null:
		return
	var d: float = cam.global_position.distance_to(global_position)
	var k := clampf(d / PLATE_REF_DIST, 1.0, PLATE_MAX_SCALE)
	if is_equal_approx(k, plate_scale):
		return
	plate_scale = k
	_name_label.scale = Vector3.ONE * k
	if _cd_label != null:
		_cd_label.scale = Vector3.ONE * k
	_place_plate()


## Puts the name plate, health bar and cooldown line at their height, plus
## plate_lift (raised by _stack_plates when another Voyager's plate is in the way).
func _place_plate() -> void:
	var k := plate_scale
	if _name_label != null:
		_name_label.position.y = bar_height_offset + NAME_RISE * k + plate_lift
	if _cd_label != null:
		_cd_label.position.y = bar_height_offset - CD_DROP * k + plate_lift
	if _bar_root != null:
		_bar_root.position.y = bar_height_offset + plate_lift


## The overhead stack's rectangle on screen (name plate down to the cooldown
## line) before any lift, and pixels per world unit there. Null if off camera.
func plate_screen_rect(cam: Camera3D):
	if _name_label == null or not is_inside_tree() or not visible or not alive:
		return null
	var c := global_position + Vector3(0, bar_height_offset, 0)
	if cam.is_position_behind(c):
		return null
	var s0 := cam.unproject_position(c)
	var ppw := s0.distance_to(cam.unproject_position(c + cam.global_basis.y))
	if ppw <= 0.001:
		return null
	var k := plate_scale
	var name_size: Vector3 = _name_label.get_aabb().size * k
	var w := maxf(name_size.x, bar_width * k)
	var top := NAME_RISE * k + name_size.y * 0.5
	var bottom := 0.28 * k
	if _cd_label != null and _cd_label.text != "":
		bottom = CD_DROP * k + _cd_label.get_aabb().size.y * k * 0.5
	return [Rect2(s0.x - w * ppw * 0.5, s0.y - top * ppw, w * ppw, (top + bottom) * ppw), ppw]


## Decoys and afterimages with a plate (Decoy.build_copy_plate). What this
## screen does for a Voyager's plate it does for theirs, or an enemy could tell
## the copy by it.
const COPIES := &"voyager_copies"


## Grows a copy's plate with the camera's distance as _update_plate_scale does,
## and lets minion bars step back behind it like behind a Voyager.
static func _fit_copy_plate(u, cam: Camera3D) -> void:
	var plate: Label3D = u.get_meta("plate")
	var k := clampf(cam.global_position.distance_to(u.global_position) / PLATE_REF_DIST, 1.0, PLATE_MAX_SCALE)
	if not is_equal_approx(k, u.plate_scale):
		u.plate_scale = k
		plate.scale = Vector3.ONE * k
		plate.position.y = u.bar_height_offset + NAME_RISE * k
	var c: Vector3 = u.global_position + Vector3(0, u.bar_height_offset, 0)
	if not u.visible or not u.alive or cam.is_position_behind(c):
		return
	var s0 := cam.unproject_position(c)
	var ppw := s0.distance_to(cam.unproject_position(c + cam.global_basis.y))
	var name_size: Vector3 = plate.get_aabb().size * k
	var w: float = maxf(name_size.x, u.bar_width * k) * ppw
	var top := s0.y - (NAME_RISE * k + name_size.y * 0.5) * ppw
	var feet := maxf(cam.unproject_position(u.global_position).y, s0.y + 0.28 * k * ppw)
	screen_rects.append(Rect2(s0.x - w * 0.5, top, w, feet - top))


## Once a frame: lifts Voyager plates that would overlap on screen so every
## name stays readable (visuals/plate_stack.gd). Plates glide to their new
## height instead of jumping.
static func _stack_plates(vp: Viewport, delta: float) -> void:
	var cam: Camera3D = vp.get_camera_3d() if vp != null else null
	var champs := []
	var rects := []
	var scales := []
	for u in Game.voyagers:
		if not is_instance_valid(u):
			continue
		var info = u.plate_screen_rect(cam) if cam != null else null
		if info == null:
			u.plate_lift_target = 0.0
		else:
			champs.append(u)
			rects.append(info[0])
			scales.append(info[1])
	var lifts := PlateStack.lifts(rects)
	screen_rects.clear()
	for i in champs.size():
		# The lifted plate, down to the feet.
		var r: Rect2 = rects[i]
		var top: float = r.position.y - lifts[i]
		var feet: float = maxf(cam.unproject_position(champs[i].global_position).y, r.end.y)
		screen_rects.append(Rect2(r.position.x, top, r.size.x, feet - top))
		champs[i].plate_lift_target = lifts[i] / scales[i]
	if cam != null:
		for u in cam.get_tree().get_nodes_in_group(COPIES):
			_fit_copy_plate(u, cam)
	for u in Game.voyagers:
		if is_instance_valid(u):
			var t: float = u.plate_lift_target
			if not is_equal_approx(u.plate_lift, t):
				u.plate_lift = t if absf(u.plate_lift - t) < 0.01 else lerpf(u.plate_lift, t, clampf(delta * 14.0, 0.0, 1.0))
				u._place_plate()


## Lets the local player see their own and allied Voyagers through towers
## and walls: a team-colored silhouette drawn only where a structure or
## terrain is in front of them (never a Voyager's own body or another unit).
## Enemies never get one (it would show them through fog).
func _apply_xray() -> void:
	var p = Game.player
	if p == null or not is_instance_valid(p) or not is_inside_tree():
		return
	_xray_checked = true
	if DisplayServer.get_name() == "headless":
		return
	var root: Node = model if model != null else self
	# Every Voyager's body (allies and enemies) blocks the silhouette, so its
	# own robe or torso never paints its legs and arms see-through.
	mark_xray_blocker(root)
	if p.team != team:
		return
	var col := Game.team_color(team).lightened(0.2)
	if not _xray_mats.has(col):
		var m := ShaderMaterial.new()
		m.shader = preload("res://visuals/shaders/xray_silhouette.gdshader")
		m.set_shader_parameter("color", col)
		_xray_mats[col] = m
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		if mi.get_parent() == _bar_root or mi.get_parent() == _mana_root or mi == _range_ring or mi == _stasis_shell or mi.layers == 0:
			continue
		if HoverOutline.body_material(mi) is ShaderMaterial:
			continue
		mi.material_overlay = _xray_mats[col]


## A fallen Voyager shows no silhouette, or its body would shine through the
## deck it sinks into and through its own wreckage. It goes back on at respawn.
func _drop_xray() -> void:
	var root: Node = model if model != null else self
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var over: Material = mi.material_overlay
		# An outlined Voyager's silhouette hangs under the outline (HoverOutline).
		if over != null and (_xray_mats.values().has(over) or _xray_mats.values().has(over.next_pass)):
			mi.material_overlay = null
	_xray_dropped = true


func set_range_ring_visible(v: bool) -> void:
	if _range_ring != null:
		_range_ring.visible = v


## Strike the Hour keeps one independent set of clocks per caster.
var clocks: ClockMarks

## While Wiretap plays an ultimate whose rules are written for its owner
## (WiretapLoan): the owner's id, its passive's numbers and, for Sharkbite, his
## kit. The other kits (sapper, flyby, ...) go in their own fields, and whatever
## belongs to the owner's passive and other abilities asks is_borrower() first.
var borrowing := ""
var borrowed_passive: PassiveData
var borrowed_shark: SharkbiteKit


func is_borrower() -> bool:
	return borrowing != ""


## The passive an ultimate's rules read: the owner's while one is borrowed.
func rules() -> PassiveData:
	return borrowed_passive if is_borrower() else data.passive


## rules()'s value of `field`. Talents count for this Voyager's own passive only.
func rule(field: String) -> float:
	return float(borrowed_passive.get(field)) if is_borrower() else passive_value(field)


func shark_kit() -> SharkbiteKit:
	return borrowed_shark if borrowed_shark != null else shark


var _airlock_view_left := 0.0

func _tick_status(delta: float) -> bool:
	var can_act := super._tick_status(delta)
	# Resolve Deep Dive after stasis releases targetability, including on its final frame.
	if shark != null and shark.dive_a != null and alive and not in_stasis():
		shark.land_dive(self)
	return can_act


func _process(delta: float) -> void:
	if Game.presentation and not puppet:
		_airlock_view_left -= delta
		if _airlock_view_left <= 0.0:
			_airlock_view_left = 0.2
			AirlockKit.show_mark(self, AirlockKit.marked_for(Game.viewer_team(), self))
	if clocks != null and not puppet and not Game.game_over:
		clocks.tick(self, delta)
	if not Game.presentation:
		# Dedicated server: only the simulation (no plates, labels or model).
		super._process(delta)
		return
	if zerus != null:
		zerus.present(self)
	_update_plate_scale()
	if _stack_frame != Engine.get_process_frames():
		_stack_frame = Engine.get_process_frames()
		_stack_plates(get_viewport(), delta)
	if _xray_dropped and alive:
		_xray_dropped = false
		_xray_checked = false
	if not _xray_checked:
		_apply_xray()
	super._process(delta)
	if _name_label != null:
		_name_label.visible = alive and not hidden_in_peak_drop()
		# Stacking reads label bounds even before the next visibility update.
		var status := _status_text()
		if kit != null and alive:
			var extra := kit.plate_text()
			if extra != "":
				status = "  %s%s" % [extra, status]
		if _plate_level != level or _plate_status != status or _plate_player != player_name or _plate_unit != unit_name or _name_label.text.is_empty():
			_plate_player = player_name
			_plate_unit = unit_name
			_plate_level = level
			_plate_status = status
			_name_label.text = "%s  Lv %d%s" % [overhead_name(), level, status]
	if _cd_label != null:
		_cd_label.visible = alive and not hidden_in_peak_drop()
		var line := _seen_cooldown_text()
		if _cd_label.text != line:
			_cd_label.text = line
	if model != null and alive and StowawayKit.owns(self) and (stow_left > 0.0) == model.visible:
		# Inside a minion (Stow): the carrier's shimmer shows instead.
		model.visible = stow_left <= 0.0
	if kit != null:
		kit.present(delta)
	if model != null and alive and _swallowed() != _model_held:
		_model_held = not _model_held
		model.visible = not _model_held
	if _stasis_shell != null:
		_stasis_shell.visible = alive and in_stasis() and jump_time <= 0.0 and not has_meta(StatusFx.OWN_SHELL) \
				and (flyby == null or flyby.loop_left <= 0.0)  # she is out in her orbit
	if _team_ring != null and alive:
		# Airborne (long jumps, Drop, carried passengers): the ring would sit
		# on the ground where the Voyager left, so it hides until landing.
		_team_ring.visible = model.visible and not hidden_in_peak_drop() and jump_time <= 0.0
	# The nose lights up while an auto-attack winds up, so you can see it coming.
	if _nose_mat != null:
		_nose_mat.emission_enabled = is_winding_up()
	if model != null:
		model.position.y -= pad_model_lift
		_update_model(delta)
		pad_model_lift = 1.8 * sin(PI * clampf(1.0 - pad_flight.left / pad_flight.total, 0.0, 1.0)) if not pad_flight.is_empty() else 0.0
		model.position.y += pad_model_lift
	if _death_anim_left > 0.0:
		_death_anim_left -= delta
		if _death_anim_left <= 0.0 or alive:
			_end_death_anim()


## Starts the model's death animation (presentation only; offline from
## _on_death, online from the server's death message). Without a model or
## a display the body just hides, as before.
func _start_death_anim() -> void:
	if model == null or not Game.presentation:
		visible = false
		return
	if _death_anim_left > 0.0:
		return
	_death_anim_left = ChampionModel.DEATH_TIME + 0.15
	_drop_xray()
	if StowawayKit.owns(self):
		model.visible = true
	model.on_death()
	for c in get_children():
		if c != model and c is Node3D and c.visible:
			c.visible = false
			_death_hidden.append(c)
	visible = true


func _end_death_anim() -> void:
	_death_anim_left = 0.0
	for c in _death_hidden:
		if is_instance_valid(c):
			c.visible = true
	_death_hidden.clear()
	if model != null:
		model.on_revive()
	if not alive:
		visible = false


## True while the death animation plays (the body is still drawn).
func is_dying() -> bool:
	return _death_anim_left > 0.0 and not alive


func teleport_to(at: Vector3) -> void:
	# Blinks (short hops) stop at Truss's Blast Wall; recalls and long
	# teleports are not blinks.
	if not puppet and not Construct.barriers.is_empty() and alive and Game.flat_dist(global_position, at) <= 12.0:
		at = Construct.clip_blink(global_position, at)
	# A blink takes a rider off; nobody is pulled back into the seat.
	if carry != null and not puppet and not carry.locks():
		carry.finish("leave")
	super.teleport_to(at)
	reset_model_motion()


func reset_model_motion() -> void:
	_model_last_pos = global_position
	if model != null:
		model.reset_gait()


## Ignore a correction while retaining any actual walking in the same frame.
func exclude_model_displacement(offset: Vector3) -> void:
	_model_last_pos += offset


## Feeds the model what it needs to animate. Speed comes from how far the
## champion moved on screen, so it also works for online puppets that never
## run the simulation; for those, the end of a wind-up stands in for the
## attack release and the start of a dash for a cast.
func _swallowed() -> bool:
	return carry != null and carry.hides()


func _update_model(delta: float) -> void:
	# Measure speed and advance the pose over the same interval as the move.
	if model_interpolation_delta > 0.0:
		delta = model_interpolation_delta
		model_interpolation_delta = 0.0
	if data.passive != null and data.passive.effect == "clock":
		var soonest := INF
		for clock in EpochClock.all_of(self):
			soonest = minf(soonest, clock.left)
			if clock.left > 0.0 and (self == Game.player or clock.get_parent() == Game.player):
				var sec := ceili(clock.left)
				if sec < int(clock.get_meta("tick_second", sec)):
					Audio.play_clock_tick(self, sec == 1, clock.global_position)
				clock.set_meta("tick_second", sec)
		model.halo_point = -1.0 if is_inf(soonest) else clampf(soonest / data.passive.stack_duration, 0, 1)
	var pos := global_position
	var moving := Vector2(pos.x - _model_last_pos.x, pos.z - _model_last_pos.z).length() / maxf(delta, 0.0001)
	_model_last_pos = pos
	# Ignore the first frame and teleports (spawn, respawn, recall).
	if not _model_primed or moving > 30.0:
		moving = 0.0
	_model_primed = true
	if dashing or knocked or is_stunned() or in_stasis() or is_recalling() or jump_time > 0.0 or not alive:
		moving = 0.0
	var pose := VoyagerKit.pose_for(self)
	model.kit = kit
	model.set_hold(pose)
	if alive and in_stasis() and jump_time <= 0.0 and pose == "":
		return
	var winding := is_winding_up()
	if puppet:
		# Only the attack event confirms a release. Moving or a stun can also end wind-up.
		# A snapshot has no ability key. Only supply a fallback when idle,
		# so it cannot restart a real cast that arrived before the dash.
		if dashing and not _model_was_dashing and model.cast_pulse <= 0.0:
			model.cast_key = ""
			model.on_cast("dash")
	_model_was_dashing = dashing
	if SkinKit.grow(self):
		_xray_checked = false
	if model.acts_recall:
		model.set_recall(is_recalling(), recall_left, recall_duration())
	model.update_state(delta, moving, 0.0, winding, is_stunned())


## Crowd control shown next to the name, so you can read why someone stopped.
func _status_text() -> String:
	if not alive:
		return ""
	if in_stasis():
		return "  STASIS"
	if is_stunned():
		return "  ASLEEP" if sleep_time > 0.0 else "  STUNNED"
	if is_frightened():
		return "  FRIGHTENED"
	if is_silenced():
		return "  SILENCED"
	if super.is_rooted():
		return "  ROOTED"
	if is_guarded():
		return "  guarded"
	if is_jammed():
		return "  jammed"
	if burn_time > 0.0 or item_burn_time > 0.0:
		return "  burning"
	return ""


## Enemy cooldowns over their heads: hidden unless the 1v1 single player
## practice option is on (Game.show_enemy_cooldowns). Then an ability or spell
## shows once you have seen it used, so cooldown trading can be practiced.
func _seen_cooldown_text() -> String:
	if not Game.show_enemy_cooldowns:
		return ""
	var p = Game.player
	if p == null or not is_instance_valid(p) or p.team == team:
		return ""
	var count := 0
	var changed := false
	for k in ability_order:
		if not seen_abilities.has(k) or ranks.get(k, 0) <= 0:
			continue
		if _update_cd_part(count, k, cooldowns[k]):
			changed = true
		count += 1
	for i in spells.size():
		if not seen_spells.has(i) or spells[i] == null:
			continue
		if _update_cd_part(count, spells[i].short_name, spell_cooldown(i)):
			changed = true
		count += 1
	if count != _cd_parts.size():
		_cd_names.resize(count)
		_cd_seconds.resize(count)
		_cd_parts.resize(count)
		changed = true
	if changed:
		_cd_text = "   ".join(_cd_parts)
	return _cd_text


## The displayed order can change as spells are revealed or replaced.
func _update_cd_part(index: int, key: String, left: float) -> bool:
	var seconds := 0.0 if left <= 0.0 else ceilf(left)
	if index == _cd_parts.size():
		_cd_names.append(key)
		_cd_seconds.append(seconds)
		_cd_parts.append("")
	elif _cd_names[index] == key and _cd_seconds[index] == seconds:
		return false
	else:
		_cd_names[index] = key
		_cd_seconds[index] = seconds
	_cd_parts[index] = "%s %s" % [key, ("ready" if seconds == 0.0 else "%.0f" % seconds)]
	return true


## Base and item income share a remainder. Only whole gold enters the wallet and stats.
func accrue_passive_gold(amount: float, from_item := false) -> void:
	if from_item:
		_item_income += amount
	_passive_gold_carry += amount
	var whole := floori(_passive_gold_carry + 1e-9)
	if whole > 0:
		_passive_gold_carry -= whole
		Game.award_gold(self, whole, false, "passive")
		if _item_income > 0.0 and stats != null:
			var from_items := minf(whole, _item_income)
			_item_income -= from_items
			stats.move_gold("passive", "item", from_items)


var _reactor_elapsed := 0.0

func _simulate(delta: float) -> void:
	if Game.game_over:
		return
	if kit != null and not puppet:
		kit.tick(delta)
	if safe_until > 0.0 and Game.match_time >= safe_until and not puppet:
		safe_until = 0.0
		if alive and not in_stasis() and scatter_time <= 0.0 and veil_time <= 0.0 and not _swallowed():
			targetable = true
	if sapper != null and not puppet:
		sapper.tick(self, delta)
	if flyby != null and not puppet:
		flyby.tick(self, delta)
	if alive and not puppet and not reactor_page.is_empty():
		_reactor_elapsed += delta
		while _reactor_elapsed >= 0.25:
			_reactor_elapsed -= 0.25
			ReactorPage.tick(self, 0.25)
	if coupler != null:
		coupler.tick(self, delta)
	if geyser != null and not puppet:
		geyser.tick(self, delta)
	if inventory != null:
		inventory.tick(delta)
	for i in spell_cooldowns.size():
		spell_cooldowns[i] = maxf(0.0, spell_cooldowns[i] - delta)
	# Ability cooldowns and charges keep running while dead, like spells and items.
	for k in cooldowns:
		cooldowns[k] = maxf(0.0, cooldowns[k] - delta)
	for k in inactive_cooldowns:
		inactive_cooldowns[k] = maxf(0.0, inactive_cooldowns[k] - delta)
	if shark != null and not puppet and alive:
		shark.tick(self, delta)
	if zerus != null:
		zerus.tick(self, delta)
	if data != null and not data.brood_variants.is_empty():
		DroneDruidKit.tick(self, delta)
	if RocheKit.owns(self):
		RocheKit.tick(self, delta)
	if VelaKit.owns(self):
		VelaKit.tick(self, delta)
	if RightOfWay.owns(self):
		RightOfWay.tick(self, delta)
	_tick_charges()
	_tick_breach_surge()
	if not alive:
		# Last team standing: a knocked-out team never comes back.
		if Game.is_eliminated(team):
			return
		respawn_left -= delta
		stats.time_dead += delta
		if respawn_left <= 0.0:
			_respawn()
		return

	velocity = (global_position - _last_pos) / maxf(delta, 0.0001)
	_last_pos = global_position
	_tick_relic_state()

	if data != null and data.passive != null and data.passive.recharge_bonus > 0.0 \
			and cooldowns.has(data.passive.recharge_key) and TrailZone.on_own_trail(self):
		# Afterburn: standing in your own trail recharges Re-entry faster.
		var rk: String = data.passive.recharge_key
		cooldowns[rk] = maxf(0.0, cooldowns[rk] - delta * passive_value("recharge_bonus"))
	_tick_charge(delta)
	mana = minf(max_mana, mana + mana_regen * delta)
	var regen := hp_regen * delta
	if second_wind_left > 0.0:
		regen += hp_regen * data.passive.regen_bonus * minf(delta, second_wind_left)
		second_wind_left = maxf(0.0, second_wind_left - delta)
		second_wind_active = second_wind_left > 0.0
	heal(regen)
	_tick_jungle_regen(delta)
	passive_cooldown_left = maxf(0.0, passive_cooldown_left - delta)
	_tick_light(delta)
	if data != null and data.passive != null and data.passive.sample_interval > 0.0:
		_tick_samples()
	if sample_rush_left > 0.0:
		sample_rush_left -= delta
		if sample_rush_left <= 0.0:
			sample_rush_left = 0.0
			sample_rush_stacks = 0
	if data != null and data.passive != null and data.passive.effect in ["toward_haste", "repairs", "escort_aura"]:
		_tick_aura(delta)
	if data != null and data.passive != null and data.passive.slow_aura_radius > 0.0:
		_tick_slow_aura(delta)
	if data != null and data.passive != null and data.passive.effect == "momentum_frost":
		_tick_coma(delta)
	if frost_shell != null and Game.match_time >= frost_shell_at:
		var fs := frost_shell
		frost_shell = null
		AbilityRunner.frost_pulse(self, fs)
	if data != null and data.passive != null and data.passive.effect == "treads":
		_tick_treads(delta)
	if data != null and data.passive != null and data.passive.effect == "dug_in" and not puppet:
		TrussKit.tick_dug_in(self, delta)
	if passive_stacks > 0 and shield <= 0.0 and data != null and data.passive != null and data.passive.effect == "accrete":
		# The debris shield broke or ran out: the pieces fall away.
		passive_stacks = 0
	if data != null and data.passive != null and data.passive.effect == "paired":
		CrewPassives.tick_paired(self)
	if data != null and data.passive != null and data.passive.effect == "ferrous_skin":
		_tick_ferrous(delta)
	if _phase_at >= 0.0 and Game.match_time >= _phase_at:
		_phase_at = -1.0
		if not _enemy_within(2.5):
			start_phase(_phase_secs)
	if hot_time > 0.0:
		var old_origin = AirlockKit.effect_origin
		AirlockKit.effect_origin = global_position
		heal(hot_rate * minf(delta, hot_time), hot_source)
		AirlockKit.effect_origin = old_origin
		hot_time = maxf(0.0, hot_time - delta)
	if wounded_time > 0.0:
		wounded_time = maxf(0.0, wounded_time - delta)
		for strength in _wound_times.keys():
			_wound_times[strength] -= delta
			if _wound_times[strength] <= 0.0:
				_wound_times.erase(strength)
		if wounded_time <= 0.0 and not _wound_times.is_empty():
			wound_strength = _wound_times.keys().max()
			wounded_time = _wound_times[wound_strength]
	if not heal_cuts.is_empty() or heal_block_time > 0.0 or shield_lock_time > 0.0:
		_tick_heal_cuts()
	if burn_time > 0.0:
		_tick_burn(delta)
		if not alive:
			return
	if item_burn_time > 0.0:
		_tick_item_burn(delta)
		if not alive:
			return

	if amplify_time > 0.0:
		amplify_time = maxf(0.0, amplify_time - delta)
	if surge_time > 0.0:
		surge_time = maxf(0.0, surge_time - delta)
		if surge_time <= 0.0:
			_end_surge()

	if spellblade_time > 0.0:
		spellblade_time = maxf(0.0, spellblade_time - delta)
	if double_shot_time > 0.0:
		double_shot_time = maxf(0.0, double_shot_time - delta)
	if empower_time > 0.0:
		empower_time -= delta
		if empower_time <= 0.0:
			bonus_next_attack = 0.0
			bonus_missing_hp_ratio = 0.0
			empower_ability = null

	if passive_stacks > 0:
		passive_stack_left -= delta
		if passive_stack_left <= 0.0:
			var was_full: bool = passive_stacks >= maxi(data.passive.count, 1) if data != null and data.passive != null else false
			passive_stacks = 0
			passive_stack_left = 0.0
			fed_full = 0.0
			if was_full:
				# Online, other players' puppets drop the charged look on this.
				Game.emit_fx("passive", self, null, {"effect": "charged_off"})

	if at_fountain():
		hp = minf(max_hp, hp + max_hp * 0.12 * delta)
		mana = minf(max_mana, mana + max_mana * 0.12 * delta)

	if carry != null and not puppet:
		if knocked and carry.locks():
			knocked = false
		carry.tick(delta)
		if carry != null and carry.locks():
			_tick_status(delta)
			return
	if kit != null and not puppet and kit.move_locked():
		_tick_status(delta)
		return
	if pad_locked() and not puppet:
		if launchpad != null and is_instance_valid(launchpad.countdown) and (AbilityRunner.windup_broken(self) or is_rooted() or is_grounded() or is_taunted()):
			launchpad.cancel_countdown()
		_tick_status(delta)
		if alive and not pad_flight.is_empty():
			LaunchpadKit.tick_flight(self, delta)
		return
	if hawser != null and not puppet:
		var winding := hard_over_winding()
		hawser.tick(self, delta)
		if winding:
			_tick_status(delta)
			return
	if red_light_time > 0.0:
		KlaxonKit.tick_brace(self, delta)
	if alert_time > 0.0 and (in_stasis() or is_stunned() or knocked):
		KlaxonKit.cancel_alert(self)
	if alert_time > 0.0:
		_tick_status(delta)
		KlaxonKit.tick_alert(self, delta)
		return
	if lock_time > 0.0 or flare_time > 0.0:
		DuelKits.tick(self, delta)
	if TorqueKit.owns(self) and not puppet:
		TorqueKit.tick(self, delta)
	if eclipse_kit:
		EclipseKits.tick(self, delta)
	if drogue_drop_target != null:
		DrogueKit.track_drop(self)
	if stow_until > 0.0 or stow_mark_target != null:
		StowawayKit.tick(self, delta)
	if jump_time > 0.0:
		# Stasis returns false even on its final tick. Landing has its own clock.
		if stasis_time > 0.0 and haste_time > 0.0:
			_tick_hastes(delta)
		_tick_status(delta)
		if alive:
			_tick_long_jump(delta)
		return
	if data != null and data.passive != null and data.passive.effect == "high_orbit":
		DrogueKit.tick(self)

	if dashing:
		if _tick_status(delta) and dashing:
			_tick_dash(delta)
		return

	if loop_time > 0.0:
		loop_time = maxf(0.0, loop_time - delta)
	if dual_time > 0.0:
		dual_time = maxf(0.0, dual_time - delta)
		if dual_time <= 0.0:
			# Back to one stance: a flash in its colors.
			Game.emit_fx("passive", self, null, {"effect": stance_name()})

	if recall_left >= 0.0:
		_tick_status(delta)
		if not is_recalling():
			return
		recall_left -= delta
		if recall_left <= 0.0:
			recall_left = -1.0
			Game.emit_fx("recall_depart", self)
			teleport_to(spawn_point)
			_last_pos = spawn_point
			Game.emit_fx("recall_done", self)
			ReactorPage.on_recall_done(self)
		return

	if channel_left >= 0.0:
		_tick_status(delta)
		if not is_channeling():
			return
		if base_teleport_anchor != null:
			var anchor = base_teleport_anchor.get_ref()
			if not is_instance_valid(anchor) or anchor.is_queued_for_deletion() or not anchor.alive or anchor.team != team:
				cancel_recall()
				return
		channel_left -= delta
		if channel_left <= 0.0:
			channel_left = -1.0
			base_teleport_anchor = null
			channel_teleport = ""
			var done := _channel_done
			_channel_done = Callable()
			if done.is_valid():
				done.call()
		return

	# Held Fast (Lagrange): less damage taken per enemy Voyager nearby.
	passive_damage_cut = OrbitKit.held_fast(self) if data != null and data.passive != null \
		and data.passive.effect == "station_keeping" else 0.0
	if orbit_windup > 0.0 and OrbitKit.tick_windup(self, delta):
		# Winding up Transfer Orbit: rooted, no attacks (timers still tick).
		move_target = null
		attack_target = null

	if beam_channel_left > 0.0:
		# Channeling a beam (Quasar): rooted, no attacks; a stun, silence,
		# knock-up or stasis ends it.
		beam_channel_left -= delta
		if is_stunned() or is_silenced() or knocked or in_stasis() or beam_node == null or not is_instance_valid(beam_node):
			end_beam_channel()
		elif beam_channel_left > 0.0:
			_tick_status(delta)
			return
		else:
			beam_channel_left = 0.0

	super._simulate(delta)
	if carry != null and not puppet:
		# On someone's back or wing: attacks and casts, but no walking.
		move_target = null
		attack_move_dest = null
		carry.follow()
	if stow_until > 0.0:
		# Riding a minion: no walking or attacking until she leaves it.
		attack_target = null
		move_target = null
		cancel_attack()


func can_bump_enemy_wave(enemy_team: int) -> bool:
	return Game.can_see(enemy_team, self)


## Unit collision with minions: steps out of minions it overlaps, taking
## Minion.VOYAGER_SHARE of the overlap (the minions yield the rest), so it
## can push through a wave, slowed, but never stands inside one. While held
## in place (Minion.voyager_anchored) the minions step around it instead.
func _collide_with_units(delta: float) -> void:
	if pad_locked():
		return
	if Minion.collides_with_minions(self) and not Minion.voyager_anchored(self):
		Minion.apply_crowd_push(self, Minion.crowd_push(self), delta)


func current_move_speed() -> float:
	var s := super.current_move_speed()
	if kit != null:
		s *= kit.move_mult()
	if shark_kit() != null:
		s *= shark_kit().move_mult(self)
	if timed_stats.has("twin_overclock"):
		s *= 1.0 + abilities.R.move_speed_pct
	s *= 1.0 + VelaKit.move_bonus(self)
	if zerus != null:
		s *= zerus.move_mult(self)
	if s > 0.0 and sample_rush_left > 0.0 and sample_rush_stacks > 0:
		s *= 1.0 + sample_rush_move_pct()
	return s


## On the fountain pad: it heals here and the shop is open. Measured from the
## pad's center, since Voyagers spawn a little to one side of it.
func at_fountain() -> bool:
	return _on_own_pad()


## True when `p` is on the fountain pad of any team but `side`.
static func on_enemy_pad(side: int, p: Vector3) -> bool:
	for t in Game.teams():
		if t != side and Game.map_info.get(t, {}).has("fountain") and Game.flat_dist(p, Game.map_info[t].fountain) <= FOUNTAIN_RADIUS + 1.0:
			return true
	return false


func _on_own_pad() -> bool:
	var center: Vector3 = Game.map_info.get(team, {}).get("fountain", spawn_point)
	if Game.flat_dist(center, spawn_point) > FOUNTAIN_RADIUS:
		center = spawn_point  # a practice dummy, or any unit with its own home
	return Game.flat_dist(global_position, center) <= FOUNTAIN_RADIUS


## How far around each base center counts as base (not jungle) on maps
## without a base wall.
const JUNGLE_BASE_RADIUS := 16.0

## True when this champion stands in the jungle: off every lane (more than
## half the lane's width plus 1 m from its center line, the same test the
## jungle bot smoke uses), outside every team's base and the Relay gate
## arena. Always false on a map without lanes.
func in_jungle() -> bool:
	if Game.lanes.is_empty():
		return false
	var p := global_position
	if Game.arena_rect.has_area() and Game.arena_rect.has_point(Vector2(p.x, p.z)):
		return false
	var l = Game.nearest_lane(p)
	if l == null or l.distance_to(p) <= l.width * 0.5 + 1.0:
		return false
	var layout = Game.map_info.get("layout")
	if layout != null:
		var r: float = layout.base_wall_radius if layout.base_wall_radius > 0.0 else JUNGLE_BASE_RADIUS
		for t in Game.teams():
			if Game.flat_dist(p, layout.world(layout.base_center(), t)) <= r:
				return false
	return true


## Extra regen per second from equipped spells while in the jungle, as
## Vector2(health, mana). Zero when not in the jungle (Salvage Claw's passive).
func jungle_regen() -> Vector2:
	var out := Vector2.ZERO
	for s in spells:
		if s != null and (s.jungle_hp_regen > 0.0 or s.jungle_mana_regen > 0.0):
			out += Vector2(s.jungle_hp_regen, s.jungle_mana_regen)
	if out == Vector2.ZERO or not in_jungle():
		return Vector2.ZERO
	return out


func _tick_jungle_regen(delta: float) -> void:
	var r := jungle_regen()
	if r == Vector2.ZERO:
		return
	if r.y > 0.0 and max_mana > 0.0:
		mana = minf(max_mana, mana + r.y * delta)
	if r.x > 0.0:
		heal(r.x * delta)


## True when the shop lets this champion buy, sell and undo: inside their own
## fountain, or anywhere while dead and waiting to respawn (and anywhere in
## the Practice Range with Free items on).
func can_shop() -> bool:
	return not alive or at_fountain() or (is_player and Game.practice != null and Game.practice.shop_anywhere())


# ---------------------------------------------------------------- orders

## Attack-move: the ground point (Vector3) this champion is walking to while
## attacking the nearest enemy that comes into attack range on the way, or
## null. Set by order_attack_move; any other order clears it.
var attack_move_dest = null
## The enemy attack-move picked for us (not one the player clicked): it is
## dropped once it leaves attack range, so the walk carries on.
var _attack_move_pick = null
## An attack or attack-move given mid-dash: {"kind": "attack"/"attack_move",
## "value": target or point}, carried out once the dash ends. Null if none.
var _order_after_dash = null


func order_move(p: Vector3) -> void:
	if carry != null and not carry.locks() and carry.leave_after >= 0.0:
		if not carry.press():
			return
	if pad_locked():
		return
	if jump_time > 0.0 and DrogueKit.owns(self):
		return
	if dashing:
		_order_after_dash = {"kind": "move", "value": p}
	else:
		_order_after_dash = null
	attack_move_dest = null
	_attack_move_pick = null
	if not alive or dashing or orbit_windup > 0.0 or alert_time > 0.0 or hard_over_winding():
		return
	if is_beam_channeling():
		# Channeling a beam roots you: a move order steers the beam instead.
		beam_aim = p
		return
	cancel_recall()
	cancel_attack()
	attack_target = null
	move_target = walk_destination(p)
	if kit != null and not puppet:
		kit.move_ordered(move_target)
	decision_order.emit(&"move", move_target)


func order_attack(t) -> void:
	if pad_locked():
		return
	if alive and dashing and t != null:
		_order_after_dash = {"kind": "attack", "value": t}
		return
	if not alive or dashing or t == null or orbit_windup > 0.0 or alert_time > 0.0 or hard_over_winding():
		return
	_order_after_dash = null
	attack_move_dest = null
	_attack_move_pick = null
	if is_beam_channeling():
		beam_aim = t.global_position
		return
	cancel_recall()
	decision_order.emit(&"attack", t)
	if attack_target == t:
		return
	cancel_attack()
	attack_target = t
	move_target = null


func stop() -> void:
	if pad_locked():
		return
	decision_order.emit(&"hold", null)
	stop_motion()


## Abilities can root the caster without issuing a new player or bot order.
func stop_motion() -> void:
	cancel_attack()
	attack_target = null
	move_target = null
	attack_move_dest = null
	_attack_move_pick = null
	_order_after_dash = null


## Attack-move to ground point `p`: walk there, attacking the nearest enemy
## that comes into attack range on the way (see _tick_attack_move), then
## walk on once it dies or leaves range. Given mid-dash, it starts when the
## dash ends.
func order_attack_move(p: Vector3) -> void:
	if carry != null and not carry.locks() and carry.leave_after >= 0.0:
		if not carry.press():
			return
	if pad_locked():
		return
	if jump_time > 0.0 and DrogueKit.owns(self):
		return
	if alive and dashing:
		_order_after_dash = {"kind": "attack_move", "value": p}
		return
	order_move(p)
	if move_target != null and not is_beam_channeling():
		attack_move_dest = move_target


## The enemy an attack-move picks up right now: the nearest one in attack
## range that we can see and attack. Wards and Shelter Domes are left alone
## (they are only attacked when clicked on directly), or null if none.
func attack_move_candidate():
	var best = null
	var best_d := INF
	for e in Game.visible_enemies_near(team, global_position, attack_range + attack_reach_bonus() + radius):
		if e.is_ward or e is ShelterDome or not in_attack_range(e):
			continue
		var d: float = Game.flat_dist(global_position, e.global_position)
		if d < best_d:
			best_d = d
			best = e
	return best


## Runs before each combat tick: carries out an order given mid-dash, and
## keeps an attack-move picking targets until it arrives.
func _tick_attack_move() -> void:
	if not alive:
		attack_move_dest = null
		_attack_move_pick = null
		_order_after_dash = null
		return
	if dashing:
		return
	if _order_after_dash != null:
		var o: Dictionary = _order_after_dash
		_order_after_dash = null
		if o.kind == "attack":
			if is_instance_valid(o.value) and o.value.alive:
				order_attack(o.value)
		elif o.kind == "move":
			order_move(o.value)
		else:
			order_attack_move(o.value)
	if attack_move_dest == null:
		return
	if StrafeKit.shoots_walking(self) and move_target != null and not is_winding_up() \
			and (attack_target == null or attack_target == _attack_move_pick):
		# Hot Mags: walk on and shoot on the way (_tick_combat). At the end of
		# the walk she stands and attacks as usual.
		attack_target = null
		return
	if attack_target != null and attack_target == _attack_move_pick:
		if is_instance_valid(attack_target) and attack_target.alive and attack_target.targetable \
				and in_attack_range(attack_target):
			return
		if not is_winding_up():
			attack_target = null
	if attack_target != null:
		return
	if scatter_time > 0.0 or orbit_windup > 0.0 or alert_time > 0.0 or hard_over_winding():
		return
	var t = attack_move_candidate()
	if t != null:
		attack_target = t
		_attack_move_pick = t
		decision_order.emit(&"attack", t)
		return
	_attack_move_pick = null
	if move_target == null:
		attack_move_dest = null  # arrived (or the walk was cut short)


## Shop orders. Shop enforces the rules (own fountain or dead, gold, free slots),
## so the UI and the bot both go through here.
func order_buy(item_id: String) -> bool:
	var item := Shop.get_item(item_id)
	var ok := item != null and Shop.buy(self, item)
	Game.emit_fx("item_buy" if ok else "order_failed", self)
	return ok


func order_sell(slot: int) -> bool:
	var ok := Shop.sell(self, slot)
	Game.emit_fx("item_sell" if ok else "order_failed", self)
	return ok


func order_undo() -> bool:
	return Shop.undo(self)


## Swaps item slots `a` and `b` (0-5): dragging an item on the item bar.
## Works anywhere, any time; the number keys follow the item.
func order_swap_slots(a: int, b: int) -> bool:
	return inventory != null and inventory.swap_slots(a, b)


## Uses one of consumable `item_id` from its item slot. It doesn't interrupt
## attacks, recall or channels.
func order_use_consumable(item_id: String) -> bool:
	if pad_locked() or alert_time > 0.0 or hard_over_winding():
		return false
	var it := Shop.get_item(item_id)
	var ok := inventory != null and it != null and inventory.use_consumable(it)
	Game.emit_fx("consumable_use" if ok else "order_failed", self, null, {"item": it})
	return ok


## Wards stand this far clear of walls and rocks.
const WARD_RADIUS := 0.3
## How far past a ward's place_range it may carry to clear a wall it was
## aimed over (League-style wards over walls).
const WARD_WALL_REACH := 2.0


func ward_landing(p: Vector3, it: ItemData) -> Vector3:
	var aim: Vector3 = Game.clamp_near(global_position, Vector3(p.x, 0.0, p.z))
	var reach: float = it.param("place_range", 6.0)
	var here := Vector3(global_position.x, 0.0, global_position.z)
	var dest := aim
	if Game.flat_dist(here, dest) > reach:
		dest = here + (dest - here).normalized() * reach
	if Game.spot_clear(dest, WARD_RADIUS):
		return dest
	# Never inside a solid block, wall or rock, where it would see nothing.
	# Like League, a ward aimed into or over a wall may land on either side:
	# the nearest open edge, or the far side along the aim line (up to
	# WARD_WALL_REACH past place_range), whichever is closer to the click.
	# Candidates, all within place_range + WARD_WALL_REACH: the caster's
	# side, the nearest open edge (if not too far: deep in a wide block it
	# can be the far edge, well out of range), and the far side.
	var best := Game.push_out_of_rocks(dest, WARD_RADIUS, here)
	var cap := reach + WARD_WALL_REACH
	for c in [Game.push_out_of_rocks(dest, WARD_RADIUS), _ward_far_side(here, dest, cap)]:
		if c is Vector3 and Game.flat_dist(here, c) <= cap + 0.01 and Game.flat_dist(c, aim) < Game.flat_dist(best, aim):
			best = c
	return best


## The first open spot past whatever wall or rock holds `dest`, walking on
## along the line from `here`, no farther than `max_reach` from `here`; null
## if there is none.
func _ward_far_side(here: Vector3, dest: Vector3, max_reach: float):
	var dir := dest - here
	if dir.length() < 0.001:
		return null
	dir = dir.normalized()
	var step := 0.1
	var q := dest
	while Game.flat_dist(here, q + dir * step) <= max_reach:
		q += dir * step
		if Game.spot_clear(q, WARD_RADIUS):
			return q
	return null


## Places a ward at `p` (pulled in to the item's place_range) using one charge
## of the ward-slot item. Placing more than its max_active removes the oldest.
func order_place_ward(p: Vector3) -> bool:
	if pad_locked() or alert_time > 0.0 or hard_over_winding():
		return false
	if not alive or dashing or is_stunned() or in_stasis() or knocked or inventory == null or Game.world == null:
		return false
	var it: ItemData = inventory.ward_item()
	if it == null or inventory.ward_charges <= 0:
		return false
	var dest := ward_landing(p, it)
	inventory.ward_charges -= 1
	# A spent charge makes the ward item's purchase final: undoing it (then
	# buying it again) handed back fresh charges for free.
	inventory._undo.clear()
	if it.effect == "sweeper":
		_launch_sweep(dest, it)
		inventory_changed.emit(self)
		return true
	stats.wards_placed += 1
	var w := Ward.new()
	w.configure(team, self, it)
	Game.world.add_child(w)
	w.global_position = dest
	Game.emit_fx("ward_place", w)
	placed_wards = placed_wards.filter(func(x): return is_instance_valid(x) and x.alive)
	placed_wards.append(w)
	while placed_wards.size() > int(it.param("max_active", 2.0)):
		var oldest = placed_wards.pop_front()
		oldest.die(null)
	inventory_changed.emit(self)
	return true


## Plants a Null Buoy from consumable `item_id` at `p` (pulled in to the
## item's place_range). Placing more than its max_active removes the oldest.
func order_place_null_buoy(p: Vector3, item_id: String) -> bool:
	if pad_locked() or alert_time > 0.0 or hard_over_winding():
		return false
	var it := Shop.get_item(item_id)
	if in_stasis() or knocked or Game.world == null or inventory == null or it == null or not it.effect in ["null_ward", "sweep"] \
			or inventory.why_cannot_use(it) != "":
		Game.emit_fx("order_failed", self)
		return false
	var dest := ward_landing(p, it)
	inventory.take_one(inventory.find_slot_with(it.id, []))
	inventory._undo.clear()
	if it.effect == "sweep":
		_launch_sweep(dest, it)
		inventory.notify_changed()
		return true
	stats.wards_placed += 1
	var b := NullBuoy.new()
	b.configure(team, self, it)
	Game.world.add_child(b)
	b.global_position = dest
	Game.emit_fx("ward_place", b)
	placed_null_buoys = placed_null_buoys.filter(func(x): return is_instance_valid(x) and x.alive)
	placed_null_buoys.append(b)
	while placed_null_buoys.size() > int(it.param("max_active", 1.0)):
		placed_null_buoys.pop_front().die(null)
	inventory.notify_changed()
	return true


## Seconds a recall takes in this match: ModeRules.recall_time (8 s, The
## Spire 6 s).
static func recall_time() -> float:
	return Game.mode_rules().recall_time


## A sweep (Sweep Flare, Sweeper Lens) at `dest`: a scan probe that, after
## arm_delay, sees every enemy unit and ward in `radius` with true sight for
## `duration` seconds and jams the wards it sees.
func _launch_sweep(dest: Vector3, it: ItemData) -> void:
	var probe := ScanProbe.new()
	probe.configure(team, it.param("radius", 6.0), it.param("arm_delay", 0.25), it.param("duration", 4.0))
	Game.world.add_child(probe)
	probe.global_position = dest


## Puppets display the public page without dispatching simulation hooks.
func recall_duration() -> float:
	var adjustment := ReactorPageNodes.recall_time_delta(self) if puppet else ReactorPage.recall_time_delta(self)
	return maxf(0.0, recall_time() + adjustment)


func start_recall() -> void:
	if pad_locked() or alert_time > 0.0 or hard_over_winding():
		return
	if not alive or dashing or recall_left >= 0.0 or stow_left > 0.0:
		return
	if in_stasis() or is_stunned() or knocked or is_taunted() or is_frightened() or carry != null or is_silenced():
		return
	if is_charging() or scatter_time > 0.0 or beam_channel_left > 0.0 or orbit_windup > 0.0 or jump_time > 0.0 \
			or (zerus != null and zerus.winding_up()):
		return
	if is_channeling():
		cancel_recall()
	stop_motion()
	recall_left = recall_duration()
	decision_order.emit(&"recall", null)
	Game.emit_fx("recall_start", self)


func cancel_recall() -> void:
	if recall_left >= 0.0 or channel_left >= 0.0:
		Game.emit_fx("channel_cancel", self)
	if channel_left >= 0.0 and channel_teleport != "":
		Game.emit_fx("teleport_cancel", self, null, {"kind": channel_teleport})
	recall_left = -1.0
	channel_left = -1.0
	channel_teleport = ""
	base_teleport_anchor = null
	_channel_done = Callable()


func can_start_interaction() -> bool:
	return alive and not dashing and not knocked and not is_recalling() and not is_channeling() \
		and not is_stunned() and not in_stasis() and not is_taunted() and not is_frightened() and carry == null and not is_silenced() \
		and not is_charging() and scatter_time <= 0.0 and beam_channel_left <= 0.0 and orbit_windup <= 0.0 \
		and jump_time <= 0.0 and stow_left <= 0.0 and not pad_locked() and not hard_over_winding() and (zerus == null or not zerus.winding_up())


## Starts a channel of `seconds`; `on_done` runs if nothing interrupts it
## (moving, attacking, casting, taking damage, stuns, knockbacks, death).
## A teleport passes `teleport` ("base" or "transit") and where it lands
## (`dest`), so its animation can play there too.
func start_channel(seconds: float, label: String, on_done: Callable, teleport := "", dest = null) -> bool:
	if pad_locked() or alert_time > 0.0 or hard_over_winding():
		return false
	if not can_start_interaction():
		return false
	stop_motion()
	channel_left = seconds
	channel_time = seconds
	channel_label = label
	channel_teleport = teleport
	Game.emit_fx("channel_start", self, null, {"label": label, "dur": seconds})
	if teleport != "":
		Game.emit_fx("teleport_start", self, null, {"kind": teleport, "dur": seconds,
			"point": dest if dest is Vector3 else global_position})
	_channel_done = on_done
	return true


func is_channeling() -> bool:
	return channel_left >= 0.0


func is_recalling() -> bool:
	return recall_left >= 0.0


# ------------------------------------------------------------- abilities

func pad_locked() -> bool:
	return moved_by_others() or (kit != null and kit.move_locked())


## True while a launch or a carry holds this Voyager. Its own kit's lock (a
## channel, a roll) doesn't count: crowd control reaches it and may end it.
func moved_by_others() -> bool:
	return (carry != null and carry.locks()) or not pad_flight.is_empty() or pad_countdown_remote or (launchpad != null and is_instance_valid(launchpad.countdown))


func hard_over_winding() -> bool:
	return hawser != null and hawser.windup > 0.0


## True while a kit's second press is open and nothing stops it. Checked before
## the locks a kit puts on itself, so a roll or a hold can be let go early.
func _kit_recast_open(key: String) -> bool:
	return kit != null and _recast_until.get(key, 0.0) > Game.match_time and abilities.has(key) and VoyagerKit.recasts(self, abilities[key]) \
		and alive and (not in_stasis() or kit.recast_in_stasis(key)) and not knocked and not is_stunned() and not is_silenced() and not is_taunted() and not is_frightened() \
		and not (carry != null and carry.locks()) and not (is_grounded() and abilities[key].recast_moves_caster()) \
		and kit.can_use(key, abilities[key])


## Pressing any ability lets a carried Voyager out once that is allowed.
func can_leave_carry() -> bool:
	return alive and carry != null and carry.locks() and carry.can_leave()


func can_cast(key: String) -> bool:
	if can_leave_carry():
		return abilities.has(key)
	if _kit_recast_open(key):
		return true
	if kit != null and abilities.has(key) and not (kit.can_use(key, abilities[key]) and kit.can_pay(abilities[key])):
		return false
	if key == "W" and hawser != null and hawser.snag_in_flight:
		return false
	if zerus != null and zerus.winding_up():
		return false
	if not alive or in_stasis() or knocked or is_stunned() or is_silenced() or not abilities.has(key):
		return false
	if dashing and not (kit != null and kit.casts_in_dash(key)):
		return false
	if is_taunted() or is_frightened():
		return false
	if stow_left > 0.0 and key == "Q":
		return false
	if (ranks.get(key, 0) <= 0 and abilities[key].kind != "brood_shift") or is_charging():
		return false
	var a: AbilityData = abilities[key]
	if pad_locked() or scatter_time > 0.0 or beam_channel_left > 0.0 or orbit_windup > 0.0 or alert_time > 0.0 or hard_over_winding():
		return false
	if shark != null and shark.ready_to_surface(self):
		var other: AbilityData = inactive_abilities[key]
		var cd: float = inactive_cooldowns.R if key == "R" else cooldowns[key]
		return cd <= 0.0 and not (is_grounded() and other.is_mobility())
	if _recast_until.get(key, 0.0) > Game.match_time:
		# Grounded blocks a moving recast but keeps its window open.
		return not (is_grounded() and (a.recast_moves_caster() or a.kind == "undock"))
	if gemini != null and not is_borrower():
		if key == "E" and is_instance_valid(gemini.half):
			return false
		if is_grounded() and ((key == "Q" and not gemini.far) or (key == "W" and gemini.far)):
			return false
	if is_grounded() and a.is_mobility():
		return false
	if a.kind in ["pet_leap", "pet_grow"] and not pet_up() and not a.has_meta(&"tape"):
		return false
	return can_spend(key) or can_hold(key)


## Its cooldown is ready and there is mana for it.
func can_spend(key: String) -> bool:
	var a: AbilityData = abilities[key]
	if a.is_burst():
		if _burst_until.has(key) and not is_burst_recast(key):
			return false
		return charges_ready(key) > 0 and burst_gap_left(key) <= 0.0 and mana >= burst_mana_cost(key, a)
	if a.charges > 1:
		return charges.get(key, 0) > 0 and mana >= a.mana_cost
	return cooldowns[key] <= 0.0 and mana >= a.mana_cost


## Holding the key to a full charge would do something for free right now, on
## cooldown or not (kit_flags "hold_free").
func can_hold(key: String) -> bool:
	return kit != null and abilities.has(key) and abilities[key].hold_is_free() and kit.hold_ready(key)


## Pressing the key starts a charge. One that is only held for its free half
## goes off at once while there is nothing to hold it for.
func _starts_charge(key: String) -> bool:
	return abilities[key].is_charged() and (not abilities[key].hold_is_free() or can_hold(key))


func burst_window_left(key: String) -> float:
	return maxf(0.0, float(_burst_until.get(key, 0.0)) - Game.match_time)


func burst_gap_left(key: String) -> float:
	return maxf(0.0, float(_burst_gap_until.get(key, 0.0)) - Game.match_time)


func is_burst_recast(key: String) -> bool:
	return _burst_until.has(key) and burst_window_left(key) > 0.0


func burst_mana_cost(key: String, a: AbilityData) -> float:
	return 0.0 if a.burst_free_recasts and is_burst_recast(key) else a.mana_cost


func _end_burst(key: String, a: AbilityData) -> void:
	_burst_until.erase(key)
	_burst_gap_until.erase(key)
	charges[key] = 0
	cooldowns[key] = cooldown_after_haste(a) * ItemPassivesD.start_mult(self, a)


func _spend_burst(key: String, a: AbilityData) -> void:
	charges[key] -= 1
	if charges[key] == 0:
		_end_burst(key, a)
	else:
		_burst_until[key] = Game.match_time + a.burst_window
		_burst_gap_until[key] = Game.match_time + a.burst_gap
		cooldowns[key] = 0.0


## The cooldown `a` starts now, after ability haste.
func cooldown_after_haste(a: AbilityData) -> float:
	var cd := a.cooldown * 100.0 / (100.0 + ability_haste)
	if a.kind == "slide_step" and timed_stats.has("twin_overclock"):
		cd *= abilities.R.slide_cd_mult
	return cd


## Spend one independently recharging charge, keeping any recharge already in progress.
func _spend_charge(key: String, a: AbilityData) -> void:
	charges[key] = charges.get(key, 1) - 1
	if cooldowns[key] <= 0.0:
		cooldowns[key] = cooldown_after_haste(a) * ItemPassivesD.start_mult(self, a)


## Charges ready for `key` (abilities with one charge: 1 when off cooldown).
func charges_ready(key: String) -> int:
	if not abilities.has(key):
		return 0
	if abilities[key].charges > 1:
		return charges.get(key, 0)
	return 1 if cooldowns.get(key, 0.0) <= 0.0 else 0


## Abilities with several charges: a finished cooldown adds a charge, and
## the next one starts while any are missing.
func _tick_charges() -> void:
	for k in charges:
		var a: AbilityData = abilities.get(k)
		if a == null or a.charges <= 1:
			continue
		if a.is_burst():
			if _burst_until.has(k) and not is_burst_recast(k):
				_end_burst(k, a)
			elif charges[k] == 0 and cooldowns[k] <= 0.0:
				charges[k] = a.charges
			continue
		if charges[k] >= a.charges:
			charges[k] = a.charges
			cooldowns[k] = 0.0
		elif cooldowns[k] <= 0.0:
			charges[k] += 1
			if charges[k] < a.charges:
				cooldowns[k] = cooldown_after_haste(a) * ItemPassivesD.start_mult(self, a)


## refund_on_hit: the first champion hit of a cast gives back that share
## of the ability's cooldown (or of the charge being restored).
func refund_cooldown_on_hit(a: AbilityData) -> void:
	if a == null or not _refund_open.get(a.key, false) or not cooldowns.has(a.key):
		return
	_refund_open[a.key] = false
	refund_cooldown_share(a, a.refund_on_hit)


func refund_cooldown_share(a: AbilityData, share: float) -> void:
	if cooldowns.has(a.key):
		cooldowns[a.key] = maxf(0.0, cooldowns[a.key] - cooldown_after_haste(a) * share)


## Casts this match by key ("Q".."R"; a recast adds "<key>+"). Bot sims
## report it per Voyager to spot spells bots never or rarely use.
var cast_counts := {}


func cast(key: String, target_point: Vector3) -> bool:
	if not can_cast(key):
		return false
	if can_leave_carry():
		return carry.press()
	var surfacing := shark != null and shark.ready_to_surface(self)
	if surfacing:
		if AbilityRunner.why_no_target(self, inactive_abilities[key], target_point) != "":
			return false
		shark.surface(self)
		# Surfacing can trigger a parry or lethal retaliation.
		if not can_cast(key):
			return true
	var a: AbilityData = abilities[key]
	# The surface burst killed the only target: Jarvis is out, Last Bite stays ready.
	if surfacing and a.kind == "last_bite" and SharkbiteKit.bite_target(self, target_point, a.cast_range) == null:
		return true
	if key == "W" and hawser != null and hawser.snag_left > 0.0:
		if not hawser.snag_recast(self):
			return false
		cancel_recall()
		return true
	# A recast within the window (Orbital Swap) is free.
	if _recast_until.get(key, 0.0) > Game.match_time:
		if not AbilityRunner.recast(self, a, target_point):
			return false
		if is_instance_valid(Game.synergies):
			Game.synergies.on_ability_cast(self, a)
		cancel_recall()
		if a.kind in ["shaped_charge", "blast_mat"]:
			cancel_attack()
			expose_from_cloud()
			if model != null:
				model.cast_key = key
				model.on_cast(a.kind)
		if a.kind == "paint":
			cancel_attack()
			_notify_cast(key, a, target_point)
		_record_cast_order(target_point, a)
		cast_counts[key + "+"] = int(cast_counts.get(key + "+", 0)) + 1
		if VoyagerKit.recasts(self, a):
			if not kit.keeps_recast(a):
				_recast_until.erase(key)
		elif not PayloadKit.keeps_recast(self, a) and not StowawayKit.keeps_recast(self, a):
			_recast_until.erase(key)
		return true
	# Surface damage can kill a target that was valid when the cast began.
	if not surfacing and AbilityRunner.why_no_target(self, a, target_point) != "":
		return false
	if _starts_charge(key):
		return begin_charge(key, target_point)
	return _fire(key, a, target_point)


# ------------------------------------------------- hold-to-charge abilities

## Starts charging hold-to-charge ability `key` (cast() does this for them).
## It fires on release_charge(), or by itself after `hold` seconds (the
## ability's full charge_time when `hold` is negative or longer). Nothing is
## spent until it fires.
func begin_charge(key: String, target_point: Vector3, hold := -1.0) -> bool:
	if charging_key != "" or not abilities.has(key) or not can_cast(key):
		return false
	var a: AbilityData = abilities[key]
	cancel_recall()
	cancel_attack()
	charging_key = key
	charge_held = 0.0
	charge_point = target_point
	charge_hold_for = a.charge_time if hold < 0.0 else minf(hold, a.charge_time)
	seen_abilities[key] = true
	expose_from_cloud()
	Game.emit_fx("charge_start", self, null, {"ability": a, "key": key, "dur": a.charge_time})
	return true


func update_charge_aim(point: Vector3) -> void:
	charge_point = point


func is_charging() -> bool:
	return charging_key != ""


## 0 to 1: how full the charge is now (0 when not charging).
func charge_fraction() -> float:
	if charging_key == "" or not abilities.has(charging_key):
		return 0.0
	return abilities[charging_key].charge_fraction(charge_held)


## Lets go of the charging key: the ability fires with the damage and stun
## its charge earned. `target_point`, if given, re-aims it. False if nothing
## was charging or it can't fire now (the charge is dropped either way).
func release_charge(target_point = null) -> bool:
	if charging_key == "":
		return false
	var key := charging_key
	var held := charge_held
	if target_point is Vector3:
		charge_point = target_point
	_clear_charge()
	if not can_cast(key):
		Game.emit_fx("charge_end", self, null, {"ability": abilities.get(key), "key": key, "fired": false})
		return false
	var a: AbilityData = abilities[key]
	if a.hold_is_free():
		var full := held >= a.charge_time and can_hold(key)
		var fires := full or can_spend(key)
		Game.emit_fx("charge_end", self, null, {"ability": a, "key": key, "fired": fires})
		if full:
			cast_counts[key + "+"] = int(cast_counts.get(key + "+", 0)) + 1
			expose_from_cloud()
			kit.hold_done(a, charge_point)
			return true
		return fires and _fire(key, a, charge_point)
	Game.emit_fx("charge_end", self, null, {"ability": a, "key": key, "fired": true})
	return _fire(key, a.charged(held), charge_point)


## Drops the charge without firing it (nothing was spent).
func cancel_charge() -> void:
	if charging_key == "":
		return
	var key := charging_key
	_clear_charge()
	Game.emit_fx("charge_end", self, null, {"ability": abilities.get(key), "key": key, "fired": false})


func _clear_charge() -> void:
	charging_key = ""
	charge_held = 0.0
	charge_hold_for = 0.0


## Each frame while charging: a stun, silence, knock-up, stasis or a dash
## drops it; a full charge (or a bot's planned hold) fires it.
func _tick_charge(delta: float) -> void:
	if charging_key == "":
		return
	if not alive or in_stasis() or knocked or is_stunned() or is_silenced() or dashing or is_taunted() or is_frightened() \
			or (is_grounded() and abilities[charging_key].is_mobility()):
		cancel_charge()
		return
	charge_held += delta
	if charge_held >= charge_hold_for:
		release_charge()


## Spends the mana and cooldown for `a` (the ability in slot `key`, or a
## charged copy of it) and makes it happen at `target_point`.
func _fire(key: String, a: AbilityData, target_point: Vector3) -> bool:
	_record_cast_order(target_point, a)
	var pet_was_up := pet_up()
	if drogue_blackout:
		DrogueKit.break_stealth(self)
	if data != null and data.passive != null and data.passive.effect == "high_orbit":
		a = DrogueKit.boosted(self, key, a)
	_cast_serial += 1
	if coma_frost > 0.0:
		a = _coma_boost(a)
	cancel_recall()
	cancel_attack()
	var paid := burst_mana_cost(key, a)
	mana -= paid
	if kit != null:
		kit.pay(a)
	if paid > 0.0 and data.resource_kind in ["", "mana"]:
		ReactorPage.on_mana_spent(self, paid)
	if a.is_burst():
		if is_burst_recast(key) and a.burst_recast_damage_mult > 0.0:
			a = a.duplicate()
			var mult := 1.0 + a.burst_recast_damage_mult
			a.damage *= mult
			a.ad_ratio *= mult
			a.ap_ratio *= mult
			a.missing_hp_ratio *= mult
		_spend_burst(key, a)
	elif a.charges > 1:
		_spend_charge(key, a)
	else:
		cooldowns[key] = cooldown_after_haste(a) * ItemPassivesD.start_mult(self, a)
	if a.takedown_reset_window > 0.0:
		_takedown_reset_until[key] = Game.match_time + a.takedown_reset_window
	_refund_open[key] = a.refund_on_hit > 0.0
	if is_instance_valid(Game.synergies):
		Game.synergies.on_ability_cast(self, a)
	ReactorPage.on_ability_cast(self, a)
	_notify_cast(key, a, target_point)
	VoyagerKit.note_cast(self, a, target_point)
	if a.kind == "engage_dash" and a.recast_window > 0.0:
		_dash_origin = global_position
	_recast_point = target_point
	var fed := _spend_feed(a)
	var was_source = Unit.pending_source
	Unit.pending_source = a
	for c in ItemPassivesB.track_cast(inventory, stance_casts(fed), key):
		AbilityRunner.execute(self, c, target_point)
	if data != null and data.passive != null and data.passive.effect == "supply_cycle":
		AbilityRunner.manifest_drop(self, data.passive.bonus_crate_radius)
	Unit.pending_source = was_source
	if kit != null:
		kit.cast_done(a, target_point)
	if a.swaps_stance:
		swap_stance()
	if a.kind == "pet_heel":
		if not pet_was_up:
			# Rebuilt the pet early: a longer cooldown.
			cooldowns[key] *= a.rebuild_cooldown_mult
		elif a.recast_window > 0.0:
			_recast_until[key] = Game.match_time + a.recast_window
	elif a.kind == "ally_link":
		# Recast while linked to reel the ally in.
		_recast_until[key] = Game.match_time + a.duration
	elif a.recast_window > 0.0:
		_recast_until[key] = Game.match_time + a.recast_window
	elif a.replant_window > 0.0:
		_recast_until[key] = Game.match_time + a.replant_window
	_passive_event("ability_cast", null)
	return true


func _notify_cast(key: String, a: AbilityData, target_point: Vector3) -> void:
	seen_abilities[key] = true
	cast_counts[key] = int(cast_counts.get(key, 0)) + 1
	if a.kind != "phase_change":
		var cast_key := "C" + key if zerus_form == "condensed" or shark_form == "jarvis" or (kit != null and kit.second_form() and a.key in ["Q", "E", "R"]) else key
		if a.brood_slot > 0:
			cast_key += str(a.brood_slot)
		var cast_info := {"ability": a, "key": cast_key, "point": target_point}
		if a.kind == "crossover":
			cast_info["n"] = int(not gemini.far)
		Game.emit_fx("cast", self, null, cast_info)
	if inventory != null:
		inventory.on_cast(a)
	expose_from_cloud()
	if model != null:
		model.cast_key = key
		model.on_cast(a.look_kind())


func _record_cast_order(point: Vector3, ability: AbilityData) -> void:
	if decision_order.has_connections():
		decision_order.emit(&"cast", {"point": point, "ability": ability})


# ------------------------------------------------------------ item actives

## The active item at `index` in the list of held actives, or null.
func active_item(index: int) -> ItemData:
	return inventory.active_item(index) if inventory != null else null


## Item actives work while silenced (they are not abilities), but not while
## dead, stunned, knocked or dashing.
func can_use_active(index: int) -> bool:
	if pad_locked() or alert_time > 0.0 or hard_over_winding():
		return false
	var it := active_item(index)
	if it == null or not alive or in_stasis() or dashing or knocked or is_stunned() or is_frightened() or stow_left > 0.0:
		return false
	return inventory.active_cooldown(it) <= 0.0


## Why the active on button `index` would do nothing aimed at `target_point`
## (for example an ally-only active with no ally in range), or "" if it can
## go. Checked before the cooldown is spent.
func why_active_fails(index: int, target_point: Vector3) -> String:
	var it := active_item(index)
	if it == null:
		return "No item active"
	return AbilityRunner.why_no_target(self, it.active, target_point)


## Fires the active of the item on button `index` at `target_point`. It does
## not interrupt an auto-attack, but it does cancel recall and channels.
func use_active(index: int, target_point: Vector3) -> bool:
	if not can_use_active(index) or why_active_fails(index, target_point) != "":
		return false
	var it := active_item(index)
	var a: AbilityData = it.active
	cancel_recall()
	inventory.start_active_cooldown(it)
	cast_counts[a.key] = int(cast_counts.get(a.key, 0)) + 1
	ReactorPage.on_ability_cast(self, a)
	# Once its active has fired, the item's purchase is final: undo used to
	# refund it in full after the effect had already happened.
	inventory._undo.clear()
	Game.emit_fx("cast", self, null, {"ability": a, "key": "item", "item": it, "point": target_point})
	expose_from_cloud()
	if model != null:
		model.cast_key = ""
		model.on_cast(a.kind)
	var was_source = Unit.pending_source
	Unit.pending_source = a
	AbilityRunner.execute(self, a, target_point)
	Unit.pending_source = was_source
	inventory_changed.emit(self)
	return true


## Gives back `share` of the cooldown of the held item whose active is `a`
## (Grapnel Launcher refunds half when it misses).
func refund_active_cooldown(a: AbilityData, share: float) -> void:
	if inventory == null:
		return
	for it in inventory.active_items():
		if it.active == a:
			inventory.active_cooldowns[it.id] = inventory.active_cooldown(it) * (1.0 - share)
			inventory_changed.emit(self)
			return


## Gives this champion `amount` bonus damage on each attack and ability hit
## for `duration` seconds. The stronger bonus wins while both last.
func apply_amplify(amount: float, duration: float) -> void:
	if AirlockKit.blocked(null, self):
		return
	if not alive or duration <= 0.0:
		return
	amplify_damage = maxf(amount, amplify_damage if amplify_time > 0.0 else 0.0)
	amplify_time = maxf(amplify_time, duration)


## The bonus added to each hit right now (0 when not amplified).
func amplify_bonus() -> float:
	return amplify_damage if amplify_time > 0.0 else 0.0


func _attack_damage_against(t) -> float:
	return (super._attack_damage_against(t) + amplify_bonus()) * DuelKits.attack_mult(self, t)


# ---------------------------------------------------------- utility spells

## Gives this champion its two utility spells (SpellData, D then F). Fresh
## cooldowns: spells start ready (Relay Transit waits for its usable_from).
func set_spells(list: Array) -> void:
	spells = list.duplicate()
	spell_cooldowns = []
	spell_cooldowns.resize(spells.size())
	spell_cooldowns.fill(0.0)
	seen_spells.clear()


## The spell on slot `index` (0 = D, 1 = F), or null.
func spell(index: int) -> SpellData:
	return spells[index] if index >= 0 and index < spells.size() else null


func spell_cooldown(index: int) -> float:
	return spell_cooldowns[index] if index >= 0 and index < spell_cooldowns.size() else 0.0


## Why spell `index` can't be used now, or "" if it can. Spells are not
## abilities: silence doesn't stop them, and System Purge works while
## stunned. Revive works only while dead; every other spell only while alive.
func why_cannot_spell(index: int) -> String:
	var s := spell(index)
	# A cleanse ends a forced walk (Carry.PATH), so it works during one.
	var walked := carry != null and carry.mode == Carry.PATH
	if pad_locked() and not (walked and s != null and s.kind == "cleanse"):
		return "Not while held" if carry != null else "Launching"
	if hard_over_winding():
		return "Winding up Hard Over"
	if alert_time > 0.0:
		return "Winding up Red Alert"
	if s == null:
		return "No spell on that key"
	if spell_cooldown(index) > 0.0:
		return "%s is cooling down (%d s)" % [s.display_name, ceili(spell_cooldown(index))]
	if Game.match_time < s.usable_from:
		return "%s unlocks at %d:%02d" % [s.display_name, int(s.usable_from) / 60, int(s.usable_from) % 60]
	if s.kind == "revive":
		if Game.is_eliminated(team):
			return "Your team has been eliminated"
		return "" if not alive else "Revive works only while you're dead"
	if not alive:
		return "You're dead"
	if stow_left > 0.0:
		return "Leave the minion first"
	if dashing or (knocked and s.kind != "cleanse"):
		return "Busy"
	if in_stasis():
		return "In stasis"
	if is_stunned() and s.kind != "cleanse":
		return "Stunned"
	if is_frightened() and s.kind != "cleanse":
		return "Frightened"
	if s.kind == "blink" and is_grounded():
		return "Grounded"
	if is_channeling() and s.kind == "transit":
		return "Already channeling"
	return ""


func can_use_spell(index: int) -> bool:
	return why_cannot_spell(index) == ""


## Uses spell `index` aimed at `target_point`. Returns true if it went off
## (Relay Transit: if its channel started; the cooldown starts when it lands).
## A spell that finds no target costs nothing; last_spell_error says why.
func use_spell(index: int, target_point: Vector3) -> bool:
	last_spell_error = why_cannot_spell(index)
	if last_spell_error != "":
		return false
	var s := spell(index)
	# Only successful spells finish. Transit manages its own channel.
	var done := func() -> void:
		if s.kind != "revive" and s.kind != "transit":
			cancel_recall()
		start_spell_cooldown(index)
	var was_source = Unit.pending_source
	Unit.pending_source = s
	# Jump Drive announces after moving. Record actual sight before it leaves.
	var left := global_position
	var witnesses := 0
	if s.id == "jump_drive":
		for side in Game.team_count:
			if Game.can_see(side, self):
				witnesses |= 1 << side
	last_spell_error = SpellRunner.run(self, s, target_point, done)
	Unit.pending_source = was_source
	if last_spell_error != "":
		return false
	seen_spells[index] = true
	ReactorPage.on_spell_cast(self, s)
	var info := {"ability": s, "key": "spell", "spell": s, "slot": index, "point": target_point}
	if s.id == "jump_drive":
		info["left"] = left
		info["witnesses"] = witnesses
	Game.emit_fx("cast", self, null, info)
	expose_from_cloud()
	if model != null and alive:
		model.cast_key = ""
		model.on_cast(s.kind)
	return true


## Starts slot `index`'s fixed cooldown (ability haste doesn't shorten it).
func start_spell_cooldown(index: int) -> void:
	var s := spell(index)
	if s != null:
		spell_cooldowns[index] = s.cooldown * ReactorPage.spell_cooldown_mult(self)


## Revive: back to life in the fountain at once.
func revive_now() -> void:
	if alive or Game.is_eliminated(team):
		return
	respawn_left = 0.0
	_respawn()


# ---------------------------------------------------- skill points, talents

func ability_rank(key: String) -> int:
	return ranks.get(key, 0)


func max_rank(key: String) -> int:
	if not base_abilities.has(key):
		return 0
	return LevelingRules.get_rules().rank_levels_for(base_abilities[key]).size()


## Champion level needed for the next rank of `key` (-1 at max rank).
func next_rank_level(key: String) -> int:
	if not base_abilities.has(key):
		return -1
	var lv := LevelingRules.get_rules().rank_levels_for(base_abilities[key])
	var r: int = ranks.get(key, 0)
	return lv[r] if r < lv.size() else -1


## True if a skill point can go into `key` right now.
func can_level_ability(key: String) -> bool:
	if skill_points <= 0 or not base_abilities.has(key):
		return false
	var need := next_rank_level(key)
	return need >= 0 and level >= need


## Spends a skill point on the next rank of `key`. The new rank applies at
## once, even to a cooldown already running.
func order_level_ability(key: String) -> bool:
	if not can_level_ability(key):
		return false
	skill_points -= 1
	ranks[key] += 1
	_refresh_ability(key)
	Game.emit_fx("skill_learn", self, null, {"key": key})
	return true


func _has_rank_or_talent() -> bool:
	for k in ability_order:
		if can_level_ability(k):
			return true
	return pending_talent_tier() != null


## True if a skill point has nothing else to go into (no rank can be learned
## and no talent is open) and data/stat_points.tres offers a stat for it.
func has_leftover_point() -> bool:
	return skill_points > 0 and not _has_rank_or_talent() and not StatPointRules.get_rules().options.is_empty()


## True if a leftover point can buy option `index` right now.
func can_buy_stat_point(index: int) -> bool:
	return has_leftover_point() and _stat_option_open(StatPointRules.get_rules(), index)


func _stat_option_open(rules: StatPointRules, index: int) -> bool:
	if index < 0 or index >= rules.options.size():
		return false
	return rules.max_per_option <= 0 or int(stat_point_picks.get(rules.options[index].id, 0)) < rules.max_per_option


## Spends a leftover skill point on option `index` of data/stat_points.tres.
func order_stat_point(index: int) -> bool:
	if not can_buy_stat_point(index):
		return false
	var opt: StatPointOption = StatPointRules.get_rules().options[index]
	skill_points -= 1
	stat_point_picks[opt.id] = int(stat_point_picks.get(opt.id, 0)) + 1
	Game.emit_fx("skill_learn", self, null, {"stat": opt.id})
	recalculate_stats()
	return true


## Takes offer `index` (0 or 1) from the last Forge Core: the stat is ours
## for the rest of the match.
func order_forge_pick(index: int) -> bool:
	if index < 0 or index >= forge_offer.size():
		return false
	var o: Dictionary = forge_offer[index]
	var id: String = o.get("id", "")
	if ForgeRules.get_rules().find(id) == null:
		return false
	var into := forge_over if o.get("over", false) else forge_picks
	into[id] = int(into.get(id, 0)) + 1
	forge_offer = []
	Game.emit_fx("skill_learn", self, null, {"stat": id})
	recalculate_stats()
	if inventory != null:
		inventory.notify_changed()
	return true


func talent_tiers() -> Array:
	if data != null and not data.talents.is_empty():
		return data.talents
	return LevelingRules.get_rules().default_talents


## The lowest talent tier that is open (level reached) and not chosen yet.
func open_talent_tier() -> TalentTier:
	for t in talent_tiers():
		if t.level <= level and not talent_picks.has(t.level):
			return t
	return null


## The open talent tier, if a skill point is available to take it.
func pending_talent_tier() -> TalentTier:
	return open_talent_tier() if skill_points > 0 else null


## Spends a skill point on option `index` of the open talent tier.
func order_pick_talent(index: int) -> bool:
	var t := pending_talent_tier()
	if t == null or index < 0 or index >= t.options.size():
		return false
	skill_points -= 1
	talent_picks[t.level] = index
	Game.emit_fx("skill_learn", self, null, {"talent": t.level})
	var opt: TalentOption = t.options[index]
	for k in opt.ability_keys():
		_refresh_ability(k)
	recalculate_stats()
	return true


## The TalentOption taken at each tier, lowest tier first.
func picked_talents() -> Array:
	var out := []
	for t in talent_tiers():
		if talent_picks.has(t.level):
			out.append(t.options[talent_picks[t.level]])
	return out


## True while a Voyager with two forms is in the second one: abilities with a
## form_variant use that variant.
func in_second_form() -> bool:
	return zerus_form == "condensed" or shark_form == "jarvis" or (gemini != null and gemini.far) or (kit != null and kit.second_form())


func _refresh_ability(key: String) -> void:
	if key in ["CQ", "CW", "CE", "CR"]:
		key = key.substr(1)
	if not base_abilities.has(key):
		return
	var base: AbilityData = base_abilities[key]
	var mod_key := key
	if base.form_variant != null:
		var other: AbilityData = base.form_variant
		var other_key := "C" + key
		if in_second_form():
			other = base
			other_key = key
			base = base.alternate_form()
			mod_key = "C" + key
		var other_mods := {}
		for opt in picked_talents():
			opt.add_mods_for(other_key, other_mods)
		inactive_abilities[key] = other.at_rank(ranks.get(key, 0), other_mods)
	var mods := {}
	for opt in picked_talents():
		opt.add_mods_for(mod_key, mods)
	if data != null and data.passive != null and not data.passive.milestones.is_empty():
		var m: Dictionary = data.passive.milestone_mods(samples_collected).get(key, {})
		for f in m:
			mods[f] = m[f] if typeof(m[f]) == TYPE_BOOL else float(mods.get(f, 0.0)) + float(m[f])
	if base.cast_range_per_sample > 0.0 and samples_collected > 0:
		var bonus := base.cast_range_per_sample * samples_collected
		if base.sample_range_cap > 0.0:
			bonus = minf(bonus, base.sample_range_cap)
		mods["cast_range"] = float(mods.get("cast_range", 0.0)) + bonus
	var a: AbilityData = base.at_rank(ranks.get(key, 0), mods)
	if a.brood_cooldown_cut > 0.0:
		a.cooldown *= 1.0 - a.brood_cooldown_cut
	if kit != null:
		kit.tune(a)
	var old: AbilityData = abilities.get(key)
	abilities[key] = a
	if a.is_burst():
		var old_max := old.charges if old != null else 1
		var ready := int(charges.get(key, old_max if cooldowns.get(key, 0.0) <= 0.0 else 0))
		charges[key] = clampi(ready + a.charges - old_max, 0, a.charges) if ready > 0 else 0
	elif a.charges > 1:
		if charges.has(key):
			charges[key] = mini(charges[key], a.charges)
		else:
			# Gaining charges: the extra ones are ready at once.
			charges[key] = (1 if cooldowns.get(key, 0.0) <= 0.0 else 0) + a.charges - 1
	else:
		charges.erase(key)


## Talents picked so far that change ability `key`, lowest tier first.
func talents_for(key: String) -> Array:
	var base: AbilityData = base_abilities.get(key)
	if in_second_form() and base != null and base.form_variant != null:
		key = "C" + key
	var out := []
	for opt in picked_talents():
		if key in opt.ability_keys():
			out.append(opt)
	return out


# ---------------------------------------------------------------- passive

## Called by AbilityRunner when one of this champion's abilities damages `target`.
func on_ability_hit(target) -> void:
	if kit != null and is_instance_valid(target):
		kit.ability_hit(target)
	note_flock_hit(target)
	_flux_hit(target)
	_roadmap_hit(target, true)
	if is_instance_valid(target) and data != null and data.passive != null:
		if not target.is_champion and not (data.passive.hit_lane_and_jungle and (target is Minion or target.is_monster)):
			return
		# Feed adds at most one charge every `cooldown` seconds (a channel
		# beam's ticks don't fill the core at once).
		if data != null and data.passive != null and data.passive.effect == "feed_core" and Game.match_time < _feed_ready_at:
			return
		if data == null or data.passive == null or data.passive.effect != "clock":
			_passive_event("ability_hit", target)


## Called when this champion heals or shields an ally or damages an enemy:
## fires a support_or_damage passive (Bloom's Pollinate), but never from the
## passive's own heals.
func on_support_or_damage(target) -> void:
	if _in_passive_heal or puppet or target == null or not is_instance_valid(target) or target.is_ward:
		return
	if inventory != null and target != self and target.team == team and target.is_champion:
		inventory.on_support(target)
	_passive_event("support_or_damage", target)


## heal_near_target: heals each allied champion within the passive's radius
## of `target`, each at most once every per_ally_cooldown seconds.
func _heal_near_target(p: PassiveData, target) -> void:
	if target == null or not is_instance_valid(target):
		return
	var center: Vector3 = target.global_position
	var amt := p.amount_for(self)
	var now: float = Game.match_time
	var any := false
	_in_passive_heal = true
	for u in Game.voyagers:
		if not (is_instance_valid(u) and u.alive and u.team == team):
			continue
		if Game.flat_dist(u.global_position, center) > p.radius:
			continue
		var id: int = u.get_instance_id()
		if float(_passive_heal_ready.get(id, -1.0)) > now:
			continue
		_passive_heal_ready[id] = now + p.per_ally_cooldown
		u.heal(AbilityRunner.ally_amount(self, u, amt), self)
		Game.emit_fx("healed", u, null, {"source": self, "fx_key": "passive:" + FxCatalog.champion_id(self)})
		any = true
	_in_passive_heal = false
	if any:
		Game.emit_fx("passive", self, null, {"target": target, "effect": p.effect})


## Called by Game when this champion kills an enemy champion.
func on_takedown(victim) -> void:
	if kit != null:
		kit.takedown(victim)
	if StrafeKit.owns(self):
		StrafeKit.takedown(self)
	if stow_mark_target != null:
		StowawayKit.on_takedown(self, victim)
	_passive_event("takedown", victim)
	if Game.match_time <= _reset_until:
		for k in _reset_keys:
			if cooldowns.has(k):
				cooldowns[k] = 0.0
	for k in abilities:
		if abilities[k].reset_on_takedown and cooldowns.has(k):
			# Shown (and heard) only when there was a cooldown to wipe.
			if cooldowns[k] > 0.0:
				Game.emit_fx("cooldown_reset", self, null, {"ability": abilities[k], "source": self, "key": k})
			cooldowns[k] = 0.0
	if pet_up():
		pet.on_owner_takedown()
	Relics.on_takedown_or_assist(self)
	ReactorPage.on_takedown(self, victim, false)
	for ally in Game.voyagers:
		if ally != self and ally.team == team and ally.alive:
			ReactorPage.on_ally_takedown(ally, self, victim)
	refund_takedown_cooldowns()
	if inventory != null:
		inventory.on_takedown()


## Called by Game when this champion assists on an enemy champion's death.
## Passives on the takedown trigger fire too when they set include_assists.
func on_assist(victim) -> void:
	if kit != null:
		kit.takedown(victim)
	if StrafeKit.owns(self):
		StrafeKit.takedown(self)
	if stow_mark_target != null:
		StowawayKit.on_takedown(self, victim)
	var p: PassiveData = data.passive if data != null else null
	if p != null and p.include_assists:
		_passive_event("takedown", victim)
	Relics.on_takedown_or_assist(self)
	ReactorPage.on_takedown(self, victim, true)
	refund_takedown_cooldowns()
	if inventory != null:
		inventory.on_takedown()


## takedown_refund talents (kills and assists on enemy champions): each
## ability gives back that share of its cooldown.
func refund_takedown_cooldowns() -> void:
	for k in abilities:
		var a: AbilityData = abilities[k]
		if _takedown_reset_until.has(k):
			var in_window: bool = Game.match_time <= _takedown_reset_until[k]
			_takedown_reset_until.erase(k)
			if in_window:
				if a.is_burst():
					_burst_until.erase(k)
					_burst_gap_until.erase(k)
					charges[k] = a.charges
				elif a.charges > 1:
					charges[k] = mini(charges_ready(k) + 1, a.charges)
				if a.charges == 1 or charges[k] == a.charges:
					cooldowns[k] = 0.0
				Game.emit_fx("cooldown_reset", self, null, {"ability": a, "source": self, "key": k})
		if a.takedown_refund > 0.0 and cooldowns.get(k, 0.0) > 0.0:
			cooldowns[k] = maxf(0.0, cooldowns[k] - cooldown_after_haste(a) * a.takedown_refund)


func _passive_event(trigger: String, target) -> void:
	var p: PassiveData = data.passive if data != null else null
	if p == null or p.trigger != trigger or not alive or passive_cooldown_left > 0.0:
		return
	if not passive_condition_met(p, target):
		return
	_fire_passive(p, target)


## PassiveData.condition: "isolated" needs no allied champion of the target
## within condition_radius of it; "unaware" needs the target unable to see
## this champion (in its team's fog) or sight capped when the hit lands.
func passive_condition_met(p: PassiveData, target) -> bool:
	if p.condition == "" or p.condition == "none":
		return true
	if target == null or not is_instance_valid(target):
		return false
	match p.condition:
		"isolated":
			if target.signal_marked_by(self):
				return true
			for u in Game.voyagers:
				if u == target or not (is_instance_valid(u) and u.alive and u.team == target.team):
					continue
				if Game.flat_dist(u.global_position, target.global_position) <= p.condition_radius:
					return false
			return true
		"unaware":
			return target.sight_cap_time > 0.0 or not Game.can_see(target.team, self)
	return true


func _fire_passive(p: PassiveData, target) -> void:
	if p.effect == "heal_near_target":
		_heal_near_target(p, target)
		return
	if p.effect == "feed_core":
		_feed(p)
		return
	passive_cooldown_left = p.cooldown
	var eff: String = p.effect
	if p.has_alternate():
		if passive_alternate:
			eff = p.alternate_effect
		passive_alternate = not passive_alternate
	Game.emit_fx("passive", self, null, {"target": target, "effect": eff})
	var amt := p.amount_for(self)
	var t_ok: bool = target != null and is_instance_valid(target) and target.alive and target.team != team
	match eff:
		"kit":
			if t_ok and kit != null:
				kit.passive_fired(target)
		"designator":
			if t_ok:
				PayloadKit.paint_target(self, target)
		"bonus_damage":
			if t_ok:
				var before: float = target.hp
				var dealt: float = target.take_damage_as(p, amt, self, p.damage_type_id())
				if p.heal_share > 0.0:
					var lost := clampf(before - target.hp, 0.0, dealt)
					var healed_from := hp
					heal(lost * p.heal_share * (p.minion_heal_mult if target is Minion else 1.0), self)
					if hp > healed_from:
						Game.emit_fx("passive", self, null, {"effect": "molten_heal", "target": target})
		"slow_target":
			if t_ok:
				target.apply_slow(p.slow_pct, p.duration)
				target.mark_cc(self, p.duration, false)
		"stun_target":
			if t_ok:
				target.apply_stun(p.duration)
				target.mark_cc(self, p.duration, true)
		"second_wind":
			passive_cooldown_left = passive_value("cooldown")
			grant_shield(amt, p.duration, self)
			apply_haste(p.move_speed_pct, 0.0, p.haste_seconds)
			second_wind_left = p.regen_seconds
			second_wind_active = true
			LoreBondsA.second_wind(self)
		"shield_self":
			grant_shield(amt, p.duration, self)
			Relics.on_support(self, self, "shield")
		"cleave_heal":
			# The attack already hit the target (it may have died to it).
			var hits := 0
			var center := global_position
			if target != null and is_instance_valid(target) and target.team != team:
				# A Shelter Dome only takes damage: it never counts toward the heal.
				hits = 1 if target.is_proc_target() else 0
				center = target.global_position
			for e in Game.enemies_of(team):
				if e == target or not is_instance_valid(e) or not e.alive or e.is_structure or e.is_ward or not e.targetable:
					continue
				if Game.flat_dist(center, e.global_position) > p.radius + e.radius:
					continue
				e.take_damage_as(p, attack_damage, self, attack_damage_type)
				if e.is_proc_target():
					hits += 1
			if hits > 0:
				heal(amt * hits, self)
		"chain_shock":
			# Polarity: the target (if the attack didn't kill it) and every
			# other enemy unit within radius of it. Ranged attacks fire this
			# on release, so the shock centers on the target's spot then.
			if target == null or not is_instance_valid(target) or target.team == team:
				return
			var center: Vector3 = target.global_position
			for e in Game.enemies_of(team):
				if not is_instance_valid(e) or not e.alive or e.is_structure or e.is_ward or not e.targetable:
					continue
				if Game.flat_dist(center, e.global_position) > p.radius + e.radius:
					continue
				e.take_damage_as(p, amt, self, p.damage_type_id())
				if kit != null and is_instance_valid(e) and e.alive:
					kit.passive_hit(e)
		"shield_allies", "heal_allies":
			for u in Game.voyagers:
				if not (is_instance_valid(u) and u.alive and u.team == team):
					continue
				if Game.flat_dist(u.global_position, global_position) > p.radius:
					continue
				# Per-mode boost for what you give allies (ModeRules), not yourself.
				var given: float = amt if u == self else amt * Game.mode_rules().ally_heal_shield_mult
				if p.low_health_bonus > 0.0 and u.hp < u.max_hp * p.low_health_below:
					given *= 1.0 + p.low_health_bonus
				if eff == "heal_allies":
					u.heal(given, self)
				else:
					u.grant_shield(given, p.duration, self)
				Relics.on_support(self, u, "heal" if eff == "heal_allies" else "shield")
		"haste_self":
			apply_haste(p.move_speed_pct, p.attack_speed_pct, p.duration)
		"cooldown_refund":
			for k in cooldowns:
				if not base_abilities.has(k) or not base_abilities[k].is_ultimate():
					cooldowns[k] = maxf(0.0, cooldowns[k] - amt)
		"mark_target":
			if t_ok:
				target.apply_mark(self, p.duration)
		"double_shot":
			double_shot_time = p.duration
		"spellblade":
			spellblade_time = p.duration
		"shred_target":
			if t_ok:
				target.apply_shred(p.shred_pct, 1, p.shred_max_stacks, p.duration)
		"damage_enemies":
			# Enemy champions around this one (alternate_radius when it's the alternate).
			var r: float = p.alternate_radius if eff == p.alternate_effect and p.alternate_radius > 0.0 else p.radius
			for e in Game.enemies_of(team):
				if is_instance_valid(e) and e.alive and e.is_champion \
						and Game.flat_dist(e.global_position, global_position) <= r + e.radius:
					e.take_damage_as(p, amt, self, p.damage_type_id())
	if p.reveal_duration > 0.0 and t_ok:
		target.reveal_to(team, p.reveal_duration)


## Binary Lock (passive "pack_hunt"): a hit on `target` by this champion
## (by_pet false) or its pet (true). Both within hunt_window marks it Hunted.
func note_hunt_hit(target, by_pet: bool) -> void:
	var p: PassiveData = data.passive if data != null else null
	if p == null or p.trigger != "pack_hunt" or target == null or not is_instance_valid(target):
		return
	if not target.alive or target.team == team or target.is_structure or target.is_ward:
		return
	var now := Game.match_time
	var rec: Dictionary = _hunt_hits.get(target, {})
	rec["pet" if by_pet else "self"] = now
	_hunt_hits[target] = rec
	if _hunt_hits.size() > 24:
		for k in _hunt_hits.keys():
			if not is_instance_valid(k):
				_hunt_hits.erase(k)
	if target.hunted_by == self and target.hunted_time > 0.0:
		return
	if now < float(_hunt_ready.get(target, 0.0)):
		return
	var window := passive_value("hunt_window")
	if rec.has("self") and rec.has("pet") and now - float(rec["self"]) <= window and now - float(rec["pet"]) <= window:
		target.hunted_by = self
		target.hunted_time = passive_value("mark_duration")
		Game.emit_fx("passive", self, null, {"target": target, "hunted": true})


## The passive's value of `field` with talents' passive_mods added.
func passive_value(field: String) -> float:
	var p: PassiveData = data.passive if data != null else null
	if p == null or not (field in p):
		return 0.0
	var v := float(p.get(field))
	for opt in picked_talents():
		v += float(opt.passive_mods.get(field, 0.0))
	return v


## Field samples: drops the next one when it is due and there is room.
func _tick_samples() -> void:
	var p: PassiveData = data.passive
	if _sample_next < 0.0:
		_sample_next = p.sample_start
	if Game.match_time < _sample_next or Game.world == null:
		return
	_sample_next = Game.match_time + maxf(passive_value("sample_interval"), 1.0)
	if FieldSample.count_for(self) >= p.sample_max:
		return
	FieldSample.drop(self, p.sample_radius)


## The move speed bonus Sample Rush gives right now (0.1 = +10%).
func sample_rush_move_pct() -> float:
	if sample_rush_left <= 0.0 or data == null or data.passive == null:
		return 0.0
	return passive_value("sample_rush_move_pct") * sample_rush_stacks


## Called when this champion walks over one of its samples. Abilities are
## rebuilt, since samples lengthen ranges and unlock milestones. It also
## gains the sample's XP and a Sample Rush stack: the first one starts the
## timer, one picked up before it runs out adds a stack and more time.
func add_sample() -> void:
	samples_collected += 1
	var p: PassiveData = data.passive if data != null else null
	if p != null:
		if p.sample_xp > 0.0:
			gain_xp(passive_value("sample_xp"))
		if p.sample_rush_move_pct > 0.0:
			if sample_rush_left > 0.0 and sample_rush_stacks > 0:
				sample_rush_stacks = mini(sample_rush_stacks + 1, maxi(p.sample_rush_max_stacks, 1))
				sample_rush_left = minf(sample_rush_left + p.sample_rush_extend, maxf(p.sample_rush_time_cap, p.sample_rush_duration))
			else:
				sample_rush_stacks = 1
				sample_rush_left = p.sample_rush_duration
	for k in ability_order:
		_refresh_ability(k)
	Game.emit_fx("passive", self, null, {"target": null})


## Heals `total` health spread over `duration` seconds. A stronger heal over
## time replaces a weaker one.
func apply_heal_over_time(total: float, duration: float, source = null) -> void:
	if AirlockKit.blocked(source, self):
		return
	if not alive or duration <= 0.0:
		return
	var rate := total / duration
	if hot_time <= 0.0 or rate >= hot_rate:
		hot_rate = rate
		hot_source = source
	hot_time = maxf(hot_time, duration)


## Dashes to `dest`. `on_arrive` (optional) runs once on arrival.
func start_dash(dest: Vector3, spd: float, on_arrive := Callable(), heal_ability: AbilityData = null, hit_ability: AbilityData = null) -> void:
	klaxon_charge = null
	_leap_left = 0.0
	_dash_heal = heal_ability
	_dash_healed_units.clear()
	_dash_hit = hit_ability
	_dash_hit_units.clear()
	if not puppet and data != null and data.passive != null and data.passive.effect == "afterburn":
		on_arrive = _afterburn_arrival(on_arrive)
	note_dash()
	_dash_from = global_position
	_dash_run = 0.0
	dashing = true
	_dash_target = AbilityRunner.dash_landing(self, dest)
	_dash_speed = spd
	_dash_arrive = on_arrive
	attack_target = null
	move_target = null


## Turns the dash under way toward `point`. It keeps its speed, what it does on
## arrival and the meters it still had to go, and counts as one dash.
func bend_dash(point: Vector3) -> void:
	if not dashing:
		return
	var rest := Game.flat_dist(global_position, _dash_target)
	_dash_run += Game.flat_dist(_dash_from, global_position)
	_dash_from = global_position
	_dash_target = AbilityRunner.dash_landing(self, global_position + AbilityRunner.cast_direction(self, point) * rest)


## Parsec Jump: leave the ground for `seconds` (in stasis, so untargetable
## and unable to act; the model flies up instead of showing the stasis
## shell), then land at `dest`.
func start_long_jump(dest: Vector3, seconds: float, ability: AbilityData = null) -> void:
	_jump_ability = ability
	jump_origin = JumpOrigin.LEGACY
	if abilities.get("R") != null and abilities.R.warning_lead > 0.0:
		jump_origin = JumpOrigin.PEAK_DROP if ability != null and ability.warning_lead > 0.0 else JumpOrigin.CARRIED
	note_dash()
	jump_dest = Game.push_out_of_rocks(Game.clamp_near(global_position, dest), radius, global_position)
	jump_time = maxf(seconds, 0.05)
	enter_stasis(jump_time)
	attack_target = null
	move_target = null


## Also true while Stowaway rides inside a minion (stow_left, a puppet's
## "stowed" flag) or is held inside another Voyager: no bars or name.
func hidden_in_peak_drop() -> bool:
	if stow_left > 0.0 or _swallowed():
		return true
	return jump_time > 0.0 and jump_origin != JumpOrigin.CARRIED and abilities.get("R") != null and abilities.R.warning_lead > 0.0


func _tick_long_jump(delta: float) -> void:
	if LoreBondsC.riding(self):
		return
	jump_time = maxf(0.0, jump_time - delta)
	if jump_time > 0.0:
		return
	var from := global_position
	# A long jump comes down from the air: it lands past a Blast Wall at any
	# range (only short blinks stop at one).
	land_long_jump_at(jump_dest)
	stasis_time = 0.0
	targetable = true
	LoreBondsC.land_ride(self)
	# Geyser's Blowhole lands with its own "land" effect (GeyserKit.landed).
	if geyser == null and jump_origin != JumpOrigin.PEAK_DROP:
		Game.emit_fx("landed", self, global_position, {"source": self, "ability": abilities.get("R")})
	DuelKits.on_dash_end(self, Game.flat_dist(from, global_position))
	ReactorPage.on_self_moved(self, Game.flat_dist(from, global_position))
	var r: AbilityData = abilities.get("R")
	LoreBondsA.landed(self, _jump_ability)
	_jump_ability = null
	if r != null and r.kind == "transfer_orbit":
		OrbitKit.on_landed(self, r)
	if drogue_drop_ability != null:
		DrogueKit.drop_landed(self)
	if geyser != null:
		geyser.landed(self)


func land_long_jump_at(dest: Vector3) -> void:
	super.teleport_to(Vector3(dest.x, global_position.y, dest.z))
	reset_model_motion()
	_last_pos = global_position


## Remembers that this champion just dashed or blinked, and tells enemy
## champions near it (passive trigger "enemy_dash").
func note_dash() -> void:
	last_dash_at = Game.match_time
	if puppet:
		return
	LoreBondsC.note_dash(self)
	_roadmap_dash()
	for u in Game.enemies_of(team):
		if not (is_instance_valid(u) and u.alive and u.is_champion) or not u.has_method("on_enemy_dash"):
			continue
		u.on_enemy_dash(self)


## An enemy champion started a dash or blink somewhere; fires an "enemy_dash"
## passive when it is within the passive's radius (of an ally this champion
## has buffed, with from_buffed_allies: Gyre's Pressure Front).
func on_enemy_dash(enemy) -> void:
	var p: PassiveData = data.passive if data != null else null
	if p == null or p.trigger != "enemy_dash" or not Game.can_see(team, enemy):
		return
	if p.from_buffed_allies:
		var near := false
		for u in buffed_allies():
			if Game.flat_dist(u.global_position, enemy.global_position) <= p.radius + enemy.radius:
				near = true
				break
		if not near:
			return
	elif Game.flat_dist(global_position, enemy.global_position) > p.radius + enemy.radius:
		return
	_passive_event("enemy_dash", enemy)


## Remembers that this champion's buff is on ally `u` for `secs` seconds.
func note_buffed(u, secs: float) -> void:
	if u == null or not is_instance_valid(u):
		return
	_buffed[u] = maxf(float(_buffed.get(u, 0.0)), Game.match_time + secs)


## Living allies this champion's buffs are on right now (a lent belt counts).
func buffed_allies() -> Array:
	var out := []
	for u in _buffed.keys():
		if not is_instance_valid(u):
			_buffed.erase(u)
			continue
		if float(_buffed[u]) > Game.match_time and u.alive and u.team == team:
			out.append(u)
	if belt != null and belt.current_host() != self:
		var h = belt.current_host()
		if h != null and is_instance_valid(h) and not out.has(h):
			out.append(h)
	return out


## Afterburn: wraps a dash's arrival so it also lays a burning trail from
## where the dash started (Burnout's trail_override lasts longer).
func _afterburn_arrival(inner: Callable) -> Callable:
	var from := global_position
	var secs := trail_override if trail_override > 0.0 else passive_value("duration")
	trail_override = 0.0
	return func():
		if alive:
			var p: PassiveData = data.passive
			TrailZone.lay(self, from, global_position, secs, p.trail_width, 0.0, p.amount_for(self),
				"burn", "passive:" + FxCatalog.champion_id(self), p.damage_type_id())
		if inner.is_valid():
			inner.call()


func add_breach_surge(a: AbilityData) -> void:
	breach_surge_ends.append(Game.match_time + a.cast_buff_duration)
	recalculate_stats()
	Game.emit_fx("buffed", self, null, {"ability": a, "source": self, "effect": "breach_surge", "stacks": breach_surge_ends.size()})


func _tick_breach_surge() -> void:
	if breach_surge_ends.is_empty() or breach_surge_ends[0] > Game.match_time:
		return
	while not breach_surge_ends.is_empty() and breach_surge_ends[0] <= Game.match_time:
		breach_surge_ends.remove_at(0)
	recalculate_stats()
	sync_breach_surge_look()


func sync_breach_surge_look() -> void:
	var count := breach_surge_ends.size()
	var left := maxf(0.0, breach_surge_ends[count - 1] - Game.match_time) if count > 0 else 0.0
	AbilityFx.set_surge_aura(self, FxCatalog.recipe("shear:R/breach_surge"), count, left)


## Starts a lifesteal surge: `pct` more lifesteal for `duration` seconds, then
## `hp_cost` of current health is lost when it ends.
func apply_lifesteal_buff(pct: float, duration: float, hp_cost: float) -> void:
	if AirlockKit.blocked(null, self):
		return
	if not alive or duration <= 0.0:
		return
	var active := surge_time > 0.0
	surge_lifesteal = maxf(pct, surge_lifesteal if active else 0.0)
	surge_hp_cost = maxf(hp_cost, surge_hp_cost if active else 0.0)
	surge_time = maxf(surge_time, duration)


func _end_surge() -> void:
	surge_lifesteal = 0.0
	if alive and surge_hp_cost > 0.0:
		hp = maxf(1.0, hp - hp * surge_hp_cost)
	surge_hp_cost = 0.0


## Ends the current dash where the champion stands now (its on-arrive still runs).
func stop_dash() -> void:
	if dashing:
		_dash_target = global_position


func start_leap(dest: Vector3, seconds: float, on_arrive: Callable) -> void:
	start_dash(dest, 0.0, on_arrive)
	_leap_left = seconds
	_dash_speed = Game.flat_dist(_dash_from, _dash_target) / seconds


func _tick_dash(delta: float) -> void:
	_dash_target = AirlockKit.clip(global_position, _dash_target)
	_leap_left = maxf(0.0, _leap_left - delta)
	var before := global_position
	var to := Vector3(_dash_target.x - global_position.x, 0.0, _dash_target.z - global_position.z)
	var d := to.length()
	var step := _dash_speed * delta
	if not KitZone.active.is_empty() and KitZone.dash_stopped(self, before, before.move_toward(_dash_target, step)):
		cancel_dash()
		global_position = Game.push_out_of_rocks(before, radius, _dash_from)
		return
	if klaxon_charge != null:
		var finish := global_position.move_toward(_dash_target, step)
		if KlaxonKit.charge_step(self, finish):
			return
		if d <= step:
			var charge := klaxon_charge
			klaxon_charge = null
			global_position = _dash_target
			KlaxonKit.pile_on(self, charge)
	if d <= step:
		global_position = _dash_target
		if _leap_left > 0.00001:
			return
		# Contact or a moving target can replace the clear endpoint mid-dash.
		global_position = Game.push_out_of_rocks(_dash_target, radius, _dash_from)
		if _dash_heal != null:
			_heal_on_dash_path(before)
			_dash_heal = null
			_dash_healed_units.clear()
		if _dash_hit != null:
			_hit_on_dash_path(before)
			if not dashing:
				return
			_dash_hit = null
			_dash_hit_units.clear()
		dashing = false
		var covered := _dash_run + Game.flat_dist(_dash_from, global_position)
		DuelKits.on_dash_end(self, covered)
		ReactorPage.on_self_moved(self, covered)
		if _dash_arrive.is_valid():
			var cb := _dash_arrive
			_dash_arrive = Callable()
			cb.call()
	else:
		global_position += to / d * step
		if _dash_heal != null:
			_heal_on_dash_path(before)
		if _dash_hit != null:
			_hit_on_dash_path(before)
			if not dashing:
				return
		face_point(_dash_target)
		if dash_step.is_valid():
			dash_step.call()


## Hits each enemy the dash passed since `before`, once per dash. A hit can end
## the dash (reflected damage kills), so callers check `dashing` afterwards.
func _hit_on_dash_path(before: Vector3) -> void:
	var a := _dash_hit
	var base := AbilityRunner.scaled_damage(self, a)
	for u in Game.enemies_of(team).duplicate():
		if not (is_instance_valid(u) and u.alive and u.targetable) or u.is_structure or u.is_ward or _dash_hit_units.has(u):
			continue
		if AbilityRunner._seg_dist(before, global_position, u.global_position) > a.width * 0.5 + u.radius:
			continue
		_dash_hit_units[u] = true
		AbilityRunner.hit(self, u, base, a)
		if not dashing:
			return


func _heal_on_dash_path(before: Vector3) -> void:
	var a := _dash_heal
	for u in Game.enemies_of(team):
		if _dash_healed_units.size() >= a.pass_heal_max:
			return
		if not (u.is_champion or u.is_monster or u is Minion) or _dash_healed_units.has(u):
			continue
		if AbilityRunner._seg_dist(before, global_position, u.global_position) > a.pass_heal_radius + u.radius:
			continue
		_dash_healed_units[u] = true
		var amount := a.pass_heal + max_hp * a.pass_heal_hp_ratio
		var previous_hp := hp
		heal(amount * (a.pass_heal_minion_mult if u is Minion else 1.0), self)
		if hp > previous_hp:
			Game.emit_fx("healed", self, null, {"ability": a, "source": self})


func _setup_projectile(shot) -> void:
	shot.gemini_attack = gemini_attack
	shot.pad_slow = pad_released
	shot.charged_bonus = _charged_bonus
	_charged_bonus = 0.0
	if _empower_shot_pending and not _empower_landing.is_empty():
		_empower_shot_pending = false
		shot.empower_ability = _empower_landing.pop_back()
	if strafe_gun != "":
		shot.strafe_gun = strafe_gun
		shot.strafe_true_shot = strafe_gun != "L" and strafe_tally >= data.passive.tally_unlock


func _tick_combat(delta: float) -> void:
	_tick_attack_move()
	if StrafeKit.shoots_walking(self) and (not strafe_camouflaged or attack_move_dest != null) and move_target != null and attack_target == null and _attack_cooldown <= 0.0 and scatter_time <= 0.0:
		var t = StrafeKit.moving_target(self)
		if t != null:
			_attack_cooldown = 1.0 / current_attack_speed()
			var shot_dir: Vector3 = t.global_position - global_position
			_release_attack(t)
			if model != null and model.gun_aim != null:
				model.gun_aim.moving_shot(shot_dir)
	super._tick_combat(delta)


## Free Ride: the first attack after leaving a minion crits.
func _forced_crit_mult(t) -> float:
	if stow_crit_until <= 0.0 or t == null or not is_instance_valid(t) or not t.is_proc_target(true):
		return 0.0
	return StowawayKit.spend_crit(self)


func _count_passive_attack(p: PassiveData) -> bool:
	attack_counter += 1
	if attack_counter < maxi(p.count, 1) or passive_cooldown_left > 0.0:
		return false
	attack_counter = 0
	return true


func _release_attack(t) -> void:
	if not is_instance_valid(t):
		return
	if t.team != team:
		last_attack_target = t
		last_attack_at = Game.match_time
	if drogue_blackout:
		DrogueKit.break_stealth(self)
	if not t.is_proc_target(true):
		strafe_gun = ""
		_deliver_attack(t, attack_damage, false, [], false, false)
		if model != null:
			model.on_attack()
		return
	if StrafeKit.owns(self):
		StrafeKit.prepare_attack(self)
	elif VelaKit.owns(self):
		VelaKit.prepare_attack(self)
	elif RightOfWay.owns(self):
		RightOfWay.prepare_attack(self, t)
	elif data != null and data.passive != null and data.passive.effect == "focal_length":
		DuelKits.note_focal(self, t)
	var p: PassiveData = data.passive if data != null else null
	var fire := false
	if p != null and p.trigger == "attack_count" and p.effect != "designator" and t != null and not t.is_structure:
		if _count_passive_attack(p):
			fire = true
			if p.effect == "bonus_damage":
				# Rides on this attack instead of landing separately.
				bonus_next_attack += p.amount_for(self)
				passive_cooldown_left = p.cooldown
				Game.emit_fx("passive", self, null, {"target": t})
	# Polarity: at full stacks this attack shocks around its target (after it
	# lands, below); then it adds its own stack and refreshes them all.
	var shock := false
	if p != null and p.trigger == "attack_stacks" and t != null and not t.is_structure and not t.is_ward:
		var full := maxi(p.count, 1)
		shock = passive_stacks >= full and passive_cooldown_left <= 0.0
		var was := passive_stacks
		passive_stacks = mini(passive_stacks + 1, full)
		passive_stack_left = p.stack_duration
		if was < full and passive_stacks >= full:
			# Fully charged: a flash on Coil, and online other players'
			# puppets pick up the charged look from this event (BETA has no
			# status flag bit left for it).
			Game.emit_fx("passive", self, null, {"effect": "charged_on"})
	var charged := 0.0
	if p != null and p.trigger == "charged_attack" and t != null and not t.is_structure and not t.is_ward and passive_cooldown_left <= 0.0:
		charged = p.amount_for(self)
		passive_cooldown_left = p.cooldown
		Game.emit_fx("passive", self, null, {"target": t})
	_charged_bonus = charged
	if t != null and is_instance_valid(t) and t.team != team:
		# Binary Lock: the attack on a Hunted target carries the bonus.
		if p != null and p.trigger == "pack_hunt" and t.hunted_by == self and t.hunted_time > 0.0:
			bonus_next_attack += p.amount_for(self)
			t.hunted_time = 0.0
			t.hunted_by = null
			_hunt_ready[t] = Game.match_time + p.cooldown
			_hunt_hits.erase(t)
			Game.emit_fx("passive", self, null, {"target": t})
	# Tachyon's Pre-fire: every count-th attack (or the one after Step Back)
	# lands at once, with no projectile to dodge or block.
	if t != null and is_instance_valid(t) and t.team != team and ((fire and p.effect == "prefire") or prefire_ready):
		instant_attack = true
		prefire_ready = false
		Game.emit_fx("passive", self, null, {"target": t, "effect": "prefire"})
		if fire and p.effect == "prefire":
			fire = false
	# Echo Round and Causality Loop: the attack hits again a beat later.
	var echoes := []
	# A ward takes one hit per attack. Echo Round is still spent below.
	if not t.is_ward:
		if empower_ability != null and empower_ability.echo_share > 0.0:
			echoes.append([empower_ability.echo_share, empower_ability.echo_delay, empower_ability])
		if replay_ability != null and loop_time > 0.0 and replay_ability.replay_share > 0.0:
			echoes.append([replay_ability.replay_share, replay_ability.echo_delay, replay_ability])
	attack_echoes = echoes
	if empower_ability != null:
		# Melee attacks land inside super._release_attack; shots land later.
		_empower_landing.append(empower_ability)
		_empower_shot_pending = true
		empower_ability = null
	var double_shot: bool = not puppet and p != null and p.effect == "double_shot" and double_shot_time > 0.0 \
			and is_instance_valid(t) and t.team != team and not t.is_ward
	if double_shot:
		double_shot_time = 0.0
		Game.emit_fx("passive", self, null, {"effect": "double_shot_spent"})
	var instant_gun := strafe_gun if projectile_speed <= 0.0 or instant_attack else ""
	var true_round := instant_gun != "" and instant_gun != "L" and strafe_tally >= p.tally_unlock
	_instant_parried = false
	super._release_attack(t)
	_empower_shot_pending = false
	if instant_gun != "" and not _instant_parried:
		StrafeKit.landed(self, t, instant_gun, true_round)
	if double_shot:
		Game.match_timer(p.second_shot_delay).timeout.connect(_fire_second_shot.bind(weakref(t), p))
	Relics.on_attack(self, t)
	empower_time = 0.0
	# A parried swing never lands, so its passive doesn't either.
	if not _instant_parried:
		if fire and p.effect != "bonus_damage":
			_fire_passive(p, t)
		if shock:
			_fire_passive(p, t)
	if model != null:
		model.on_attack()


func _fire_second_shot(target_ref: WeakRef, p: PassiveData) -> void:
	var t = target_ref.get_ref()
	if not alive or in_stasis() or not is_inside_tree() or not is_instance_valid(Game.world) or Game.game_over \
			or not is_instance_valid(t) or not t.alive or not t.targetable or t.team == team:
		return
	var shot := Projectile.new()
	shot.crit = Crits.roll_attack(self, t)
	var damage := _attack_damage_against(t) * p.second_shot_share
	if shot.crit:
		damage *= Crits.attack_mult_on(self, t)
	shot.setup(self, t, damage, projectile_speed, data.color_tint.lightened(0.3))
	shot.damage_type = attack_damage_type
	shot.follow_up = true
	Game.world.add_child(shot)
	shot.global_position = global_position + Vector3.UP * projectile_origin_height
	Game.emit_fx("passive", self, null, {"target": t, "effect": "double_shot_fire", "dur": double_shot_time})


# --------------------------------------------------------- level and death

static func max_level() -> int:
	return LevelingRules.get_rules().max_level


func xp_to_next() -> float:
	return LevelingRules.get_rules().xp_for_level(level)


func gain_xp(amount: float) -> void:
	if level >= max_level():
		return
	xp += amount
	while level < max_level() and xp >= xp_to_next():
		xp -= xp_to_next()
		_level_up()
	if level >= max_level():
		xp = 0.0


func _level_up() -> void:
	level += 1
	skill_points += 1
	recalculate_stats()
	Game.emit_fx("level_up", self)


# ----------------------------------------------------------------- relics

## Adds a short stat bonus under `key` (a newer one with the same key
## replaces it) for `seconds` of match time.
func add_timed_stats(key: String, stats: Dictionary, seconds: float) -> void:
	timed_stats[key] = {"stats": stats, "until": Game.match_time + seconds}
	recalculate_stats()


## Key of the jungle camp buff in timed_stats (one camp buff at a time).
const CAMP_BUFF_KEY := "camp_overclock"


## A jungle camp's buff (CampData.buff_id) for killing its monster: the
## Overclock Sentinel's gives bonus attack speed and ability haste for
## buff_duration seconds. Killing it again refreshes the timer. Ends on death.
func grant_camp_buff(d: CampData) -> void:
	if d == null or d.buff_id == "" or not alive:
		return
	var stats := {}
	if d.buff_attack_speed_pct != 0.0:
		stats["attack_speed_pct"] = d.buff_attack_speed_pct
	if d.buff_ability_haste != 0.0:
		stats["ability_haste"] = d.buff_ability_haste
	add_timed_stats(CAMP_BUFF_KEY, stats, d.buff_duration)
	if d.buff_id == "overclock":
		overclock_time = d.buff_duration
		Game.emit_fx("overclock_granted", self, global_position, {"duration": d.buff_duration})


## Phase Drive: hidden from enemies (except up close) for `seconds`.
func start_phase(seconds: float) -> void:
	phase_until = Game.match_time + seconds
	stealthed = true
	reveal_radius = 2.5


## Takes relic `index` (0-2) from the loadout after a first Relay gate win.
func order_pick_relic(index: int) -> bool:
	if relic != null or relic_loadout.is_empty():
		return false
	relic = relic_loadout[clampi(index, 0, relic_loadout.size() - 1)]
	relic_tier = 1
	relic_choice_pending = false
	recalculate_stats()
	Game.emit_fx("relic", self, null, {"relic": relic, "cue": "won"})
	return true


func _tick_relic_state() -> void:
	if not timed_stats.is_empty():
		var expired := false
		for k in timed_stats.keys():
			if Game.match_time >= timed_stats[k]["until"]:
				timed_stats.erase(k)
				expired = true
				if k == "momentum_core":
					relic_stack = 0.0
		if expired:
			recalculate_stats()
	if phase_until > 0.0 and Game.match_time >= phase_until:
		strafe_camouflaged = false
		phase_until = 0.0
		stealthed = false
		reveal_radius = 0.0
	if relic_choice_pending and Game.match_time >= relic_choice_until:
		order_pick_relic(0)


# ------------------------------------------------------------------ stats

## The one place current stats are set: base data + level growth + item
## bonuses. Call it after anything that changes level or items. When max
## health or mana goes up, current health or mana goes up by the same amount
## (buying a health item heals you for its health); when it goes down, the
## current value is only clamped to the new maximum.
func recalculate_stats() -> void:
	var lv := float(level - 1)
	var b := _build_bonuses()
	# The relic's adaptive stat follows the lasting build (items, talents,
	# bonds, forge, stat points), not timed buffs, so a fight buff such as
	# Momentum Core's KIN can't flip it mid-fight.
	var rs := _relic_bonuses(_lasting_bonuses(b)) if relic != null and relic_tier > 0 else {}
	# Reactor page stats (plain nodes, Strain, Module stacks); adaptive
	# points follow the lasting build like relics.
	var reactor_stats := ReactorPage.stat_bonuses(self, _lasting_bonuses(b)) if not reactor_page.is_empty() else {}
	for k in timed_stats:
		_add_bonuses(b, timed_stats[k]["stats"])
	_add_bonuses(b, rs)
	_add_bonuses(b, reactor_stats)
	ForgeRules.get_rules().add_bonuses(self, b)
	var pct := {}
	var sp_rules := StatPointRules.get_rules()
	for id in stat_point_picks:
		var opt := sp_rules.find(id)
		if opt == null:
			continue
		var n := float(stat_point_picks[id])
		for k in opt.stats:
			b[k] = float(b.get(k, 0.0)) + float(opt.stats[k]) * n
		for k in opt.stats_pct:
			pct[k] = float(pct.get(k, 0.0)) + float(opt.stats_pct[k]) * n
	if kit != null:
		kit.add_stats(b)
	var old_max_hp := max_hp
	var old_max_mana := max_mana
	max_hp = data.max_hp + data.hp_per_level * lv + float(b.get("max_hp", 0.0)) + permanent_max_hp
	max_mana = data.max_mana + data.mana_per_level * lv + float(b.get("max_mana", 0.0))
	attack_damage = data.attack_damage + data.ad_per_level * lv + float(b.get("attack_damage", 0.0))
	armor = data.armor + data.armor_per_level * lv + float(b.get("armor", 0.0))
	energy_resist = data.energy_resist + data.energy_resist_per_level * lv + float(b.get("energy_resist", 0.0))
	attack_speed = minf(MAX_ATTACK_SPEED, data.attack_speed * (1.0 + float(b.get("attack_speed_pct", 0.0))))
	move_speed = data.move_speed + data.move_speed_per_level * lv + float(b.get("move_speed", 0.0))
	if shark_form == "jarvis":
		var rules := data.passive.shark_rules
		max_hp += rules.form_hp + lv * rules.form_hp_per_level
		armor += rules.form_resist
		energy_resist += rules.form_resist
	if zerus_form == "condensed" or shark_form == "jarvis":
		attack_speed = minf(MAX_ATTACK_SPEED, attack_speed * (1.0 + data.form_attack_speed_pct))
		move_speed += data.form_move_speed
		attack_range = data.form_attack_range
		projectile_speed = 0.0
	elif zerus != null or shark != null:
		attack_range = data.attack_range
		projectile_speed = data.projectile_speed
	if gemini != null and not is_borrower():
		attack_range = data.form_attack_range + passive_value("gemini_far_range_bonus") if gemini.far else data.attack_range
		projectile_speed = data.projectile_speed if gemini.far else 0.0
		if not gemini.far:
			armor += passive_value("gemini_near_resists")
			energy_resist += passive_value("gemini_near_resists")
	hp_regen = data.hp_regen + float(b.get("hp_regen", 0.0))
	mana_regen = data.mana_regen + data.mana_regen_per_level * lv + float(b.get("mana_regen", 0.0))
	ability_power = float(b.get("ability_power", 0.0))
	ability_haste = float(b.get("ability_haste", 0.0))
	lifesteal = float(b.get("lifesteal", 0.0))
	heal_shield_power = float(b.get("heal_shield_power", 0.0))
	spell_drain = maxf(0.0, float(b.get("spell_drain", 0.0)))
	armor_pen = clampf(float(b.get("armor_pen", 0.0)), 0.0, MAX_ARMOR_PEN)
	energy_pen = clampf(float(b.get("energy_pen", 0.0)), 0.0, MAX_ENERGY_PEN)
	flat_armor_pen = maxf(0.0, float(b.get("flat_armor_pen", 0.0)))
	flat_energy_pen = maxf(0.0, float(b.get("flat_energy_pen", 0.0)))
	# Crit: the champion's own (0 on the current roster) plus items. Chances
	# are capped where they are rolled (Crits.attack_chance / spell_chance).
	crit_chance = maxf(0.0, data.crit_chance + float(b.get("crit_chance", 0.0)))
	crit_damage = maxf(0.0, data.crit_damage + float(b.get("crit_damage", 0.0)))
	spell_crit_chance = maxf(0.0, data.spell_crit_chance + float(b.get("spell_crit_chance", 0.0)))
	spell_crit_damage = maxf(0.0, data.spell_crit_damage + float(b.get("spell_crit_damage", 0.0)))
	tenacity = clampf(float(b.get("tenacity", 0.0)), 0.0, MAX_TENACITY)
	# Stat points' percent bonuses scale the totals above.
	max_hp *= 1.0 + float(pct.get("max_hp", 0.0)) + float(b.get("max_hp_pct", 0.0))
	max_mana *= 1.0 + float(pct.get("max_mana", 0.0))
	if shark != null:
		max_mana = 100.0
		mana_regen = 0.0
	if not reactor_page.is_empty():
		mana_regen *= ReactorPageNodes.mana_regen_mult(self)
	attack_damage *= 1.0 + float(pct.get("attack_damage", 0.0))
	ability_power = ItemPassivesA.power(self, ability_power, b, pct)
	armor *= 1.0 + float(pct.get("armor", 0.0))
	energy_resist *= 1.0 + float(pct.get("energy_resist", 0.0))
	move_speed *= 1.0 + float(pct.get("move_speed", 0.0)) + float(b.get("move_speed_pct", 0.0))
	if not breach_surge_ends.is_empty():
		var r: AbilityData = abilities["R"]
		var stacks := breach_surge_ends.size()
		attack_damage *= 1.0 + stacks * r.cast_buff_ad_pct
		move_speed *= 1.0 + stacks * r.cast_buff_move_pct
		lifesteal += stacks * r.cast_buff_lifesteal
	if kit != null:
		kit.final_stats(b)
	if alive:
		hp = clampf(hp + maxf(0.0, max_hp - old_max_hp), 0.0, max_hp)
		mana = clampf(mana + maxf(0.0, max_mana - old_max_mana), 0.0, max_mana)


func _build_bonuses() -> Dictionary:
	var b := _item_bonuses()
	if strafe_tally > 0 and StrafeKit.owns(self):
		_add_bonuses(b, {"attack_damage": strafe_tally * data.passive.tally_kin, "attack_speed_pct": strafe_tally * data.passive.tally_as})
	_add_bonuses(b, data.passive.stats_at(level) if data.passive != null else {})
	for opt in picked_talents():
		_add_bonuses(b, opt.stats)
	for k in synergy_stats:
		_add_bonuses(b, synergy_stats[k])
	return b


func _relic_bonuses(lasting: Dictionary) -> Dictionary:
	var rs: Dictionary = relic.stats_at(relic_tier)
	if rs.has(RelicData.ADAPTIVE):
		var amt: float = rs[RelicData.ADAPTIVE]
		rs.erase(RelicData.ADAPTIVE)
		if adaptive_is_energy(lasting):
			rs["ability_power"] = float(rs.get("ability_power", 0.0)) + amt
		else:
			rs["attack_damage"] = float(rs.get("attack_damage", 0.0)) + roundf(amt * RelicData.ADAPTIVE_KIN)
	return rs


## Relics and Reactor pages both choose their adaptive stat from the same
## lasting build. Neither source should influence the other's choice.
func add_relic_preview_change(change: Dictionary) -> void:
	if not change.has("attack_damage") and not change.has("ability_power"):
		return
	var adaptive_relic: bool = relic != null and relic_tier > 0 and relic.stats.has(RelicData.ADAPTIVE)
	if not adaptive_relic and reactor_page.is_empty():
		return
	var lasting := _lasting_bonuses(_build_bonuses())
	var before := ReactorPage.stat_bonuses(self, lasting)
	if adaptive_relic:
		_add_bonuses(before, _relic_bonuses(lasting))
	_add_bonuses(lasting, change)
	var after := ReactorPage.stat_bonuses(self, lasting)
	if adaptive_relic:
		_add_bonuses(after, _relic_bonuses(lasting))
	for field in ["attack_damage", "ability_power"]:
		var delta := float(after.get(field, 0.0)) - float(before.get(field, 0.0))
		if delta != 0.0:
			change[field] = float(change.get(field, 0.0)) + delta


## `b` (bonuses before timed buffs) plus forge and stat-point picks: the
## lasting build that decides a relic's adaptive stat.
func _lasting_bonuses(b: Dictionary) -> Dictionary:
	var out := b.duplicate()
	ForgeRules.get_rules().add_bonuses(self, out)
	var sp_rules := StatPointRules.get_rules()
	for id in stat_point_picks:
		var opt := sp_rules.find(id)
		if opt == null:
			continue
		for k in opt.stats:
			out[k] = float(out.get(k, 0.0)) + float(opt.stats[k]) * float(stat_point_picks[id])
	return out

## Whether an adaptive relic stat gives NRG (true) or KIN: the bonus stat
## `b` (items, buffs) has more of, compared by gold value (1 KIN ~ 1.6 NRG);
## with neither, the Voyager's kit decides (its abilities' NRG ratios
## against their KIN ratios).
func adaptive_is_energy(b: Dictionary) -> bool:
	var nrg := float(b.get("ability_power", 0.0)) * RelicData.ADAPTIVE_KIN
	var kin := float(b.get("attack_damage", 0.0))
	if not is_equal_approx(nrg, kin):
		return nrg > kin
	return kit_is_energy(abilities, data != null and data.champion_class in ["Mage", "Enchanter"])


## A hybrid hit still uses its declared resistance. For automatic and true
## damage, compare the scaling contributions without assigning a resist.
static func kit_is_energy(kit: Dictionary, energy_on_tie := false) -> bool:
	var kin := 0.0
	var nrg := 0.0
	for key in kit:
		var a: AbilityData = kit[key]
		var attack := a.ad_ratio + a.bonus_ad_ratio
		if a.damage_type == "kinetic":
			kin += attack + a.ap_ratio
		elif a.damage_type == "energy":
			nrg += attack + a.ap_ratio
		else:
			kin += attack
			nrg += a.ap_ratio
	return energy_on_tie if is_equal_approx(kin, nrg) else nrg > kin


func _add_bonuses(into: Dictionary, extra: Dictionary) -> void:
	for k in extra:
		into[k] = float(into.get(k, 0.0)) + float(extra[k])


## Summed stat bonuses from items, keyed by ItemData stat field names.
func _item_bonuses() -> Dictionary:
	return inventory.stat_totals() if inventory != null else {}


## Restores health, reduced while wounded. Fountain healing bypasses this.
## `source`, a champion, gets credit in its post-game healing for what the
## health actually went up by (leave it null for regeneration).
func heal(amount: float, source = null, from_lifesteal := false) -> void:
	if not alive or amount <= 0.0 or AirlockKit.blocked(source, self):
		return
	# Regeneration at full health (every frame) changes nothing.
	if source == null and hp == max_hp and not from_lifesteal:
		return
	amount = LoreBondsA.crew_support(source, self, amount) * ReactorPage.heal_received_mult(self, source)
	var cut := heal_cut_pct()
	if cut > 0.0:
		var cut_amount := amount * (1.0 - minf(cut, 1.0))
		# Only healing that would have landed counts as stopped (regen on
		# full health stops nothing).
		var missing := maxf(0.0, max_hp - hp)
		_note_cut(minf(amount, missing) - minf(cut_amount, missing), false)
		amount = cut_amount
		if amount <= 0.0:
			return
	var before := hp
	var excess := hp + amount - max_hp
	hp = minf(max_hp, hp + amount)
	MatchStats.record_heal(source, self, hp - before)
	if from_lifesteal and excess > 0.0: ItemPassivesD.on_excess(self, excess)
	if excess > 0.0 and source != null and is_instance_valid(source) and source != self \
			and source.team == team and source.get("inventory") != null:
		source.inventory.on_overheal(self, excess)
	if linked_time > 0.0 and source != null and hp - before > 0.0:
		# Paired: Ansible's Linked ally gets a share of her heals.
		CrewPassives.echo(self, hp - before, "heal")
	# Combat text (visuals/combat_text.gd); regen has no source and is skipped there.
	if source != null and hp - before > 0.0:
		Game.emit_fx("heal_gain", self, null, {"source": source, "amount": hp - before})
	if source != null and is_instance_valid(source) and source.team == team and source.has_method("on_support_or_damage"):
		source.on_support_or_damage(self)


## Charged Slug and similar: while an empower with empower_range_pct is
## ready, the empowered attack reaches that share farther.
func attack_reach_bonus() -> float:
	if shark != null and shark.lunge_left > 0.0:
		return maxf(0.0, abilities.W.cast_range - attack_range)
	if hawser != null and not is_borrower():
		return HawserKit.reach(self, "E" if belay_time > 0.0 else "attack") - data.attack_range
	var r := VelaKit.reach_bonus(self)
	if kit != null:
		r += kit.reach_bonus()
	if empower_time > 0.0 and empower_ability != null and empower_ability.empower_range_pct > 0.0:
		return r + attack_range * empower_ability.empower_range_pct
	return r


## Cuts this champion's healing by `strength` (0-1) for `duration` seconds.
func apply_wounds(strength: float, duration: float) -> void:
	if AirlockKit.blocked(null, self):
		return
	if duration <= 0.0:
		return
	if wounded_time <= 0.0:
		_wound_times.clear()
	_wound_times[strength] = maxf(_wound_times.get(strength, 0.0), duration)
	wound_strength = _wound_times.keys().max()
	wounded_time = _wound_times[wound_strength]


## Adds (or refreshes) a healing and/or shield cut of `pct` (0-1; 1 blocks
## it all) from source `key` for `duration` seconds. Cuts never stack with
## each other or with wounds: heals and shields are cut by the strongest
## one alone. When the strongest cut belongs to a kit, its `owner` hears
## about what it prevented (EclipseKits.on_cut: Penumbra turns blocked
## healing into Eclipse shield, Debris Field splashes it onto allies).
func add_heal_cut(key: String, pct: float, duration: float, owner = null, heals := true, shields := true) -> void:
	if not alive or pct <= 0.0 or duration <= 0.0 or puppet:
		return
	var until := Game.match_time + duration
	var old: Dictionary = heal_cuts.get(key, {})
	if not old.is_empty() and float(old.until) > Game.match_time and float(old.pct) > pct:
		until = maxf(until, float(old.until))
		pct = float(old.pct)
	heal_cuts[key] = {"key": key, "pct": pct, "until": until, "heals": heals, "shields": shields, "owner": owner}
	_tick_heal_cuts()


## The healing cut that applies now: the strongest of wounds and kit cuts.
func heal_cut_pct() -> float:
	var best := wound_strength if wounded_time > 0.0 else 0.0
	var e := _strongest_cut(false)
	return maxf(best, float(e.get("pct", 0.0)))


## The shield cut that applies now (wounds never cut shields).
func shield_cut_pct() -> float:
	return float(_strongest_cut(true).get("pct", 0.0))


func _strongest_cut(for_shields: bool) -> Dictionary:
	var best := {}
	for k in heal_cuts:
		var e: Dictionary = heal_cuts[k]
		if float(e.until) <= Game.match_time or not bool(e.shields if for_shields else e.heals):
			continue
		if best.is_empty() or float(e.pct) > float(best.pct) \
				or (is_equal_approx(float(e.pct), float(best.pct)) and _cut_owner_dist(e) < _cut_owner_dist(best)):
			best = e
	return best


## How far the owner of cut `e` stands (equal cuts go to the nearest owner).
func _cut_owner_dist(e: Dictionary) -> float:
	var o = e.get("owner")
	if o == null or not is_instance_valid(o) or not (o is Node3D):
		return INF
	return Game.flat_dist(global_position, o.global_position)


## Tells the owner of the cut that stopped `prevented` healing (or shield)
## about it, when that cut is a kit's and beats any wound.
func _note_cut(prevented: float, shield_gain: bool) -> void:
	if prevented <= 0.0:
		return
	var e := _strongest_cut(shield_gain)
	if e.is_empty() or (not shield_gain and wounded_time > 0.0 and wound_strength > float(e.pct)):
		return
	var o = e.get("owner")
	if o != null and is_instance_valid(o):
		# Per-caster keys read "kind@id"; the kits match on the kind.
		EclipseKits.on_cut(o, self, prevented, shield_gain, String(e.get("key", "")).get_slice("@", 0))


func _tick_heal_cuts() -> void:
	var block := 0.0
	var lock := 0.0
	for k in heal_cuts.keys():
		var e: Dictionary = heal_cuts[k]
		var left := float(e.until) - Game.match_time
		if left <= 0.0:
			heal_cuts.erase(k)
			continue
		if float(e.pct) >= 0.999:
			if e.heals:
				block = maxf(block, left)
			elif e.shields:
				lock = maxf(lock, left)
	if not puppet:
		heal_block_time = block
		shield_lock_time = lock


func effective_sight() -> float:
	var s := super()
	return s + kit.sight_bonus() if kit != null and sight_cap_time <= 0.0 else s


## Shield gains are cut by the strongest shield cut (Unit.grant_shield).
func shield_gain_mult() -> float:
	var cut := shield_cut_pct()
	return 1.0 - minf(cut, 1.0)


func _deliver_attack(t, dmg: float, instant: bool, echoes: Array, empowered: bool, crit: bool) -> void:
	pad_released = null
	if pad_passive != null and t.is_proc_target() and Game.match_time < pad_attack_until:
		pad_released = pad_passive
		pad_passive = null
	if hawser != null and not is_borrower():
		dmg = hawser.attack(self, t, dmg)
	if kit != null:
		dmg = kit.attack_damage(t, dmg)
		kit.attack_released(t)
	if gemini != null and not is_borrower() and t.is_proc_target(true) and not t.is_ward:
		# Towers and cores take Co-Pilot and Handoff; a ward loses 1 health per hit, so a second hit would double up.
		gemini_attack = gemini.prepare(self, dmg)
		dmg = gemini_attack.damage
	# A melee or instant hit lands inside this call: _on_attack_landed applies
	# the Clear the Pad slow when it dealt damage. Projectiles carry pad_slow.
	super._deliver_attack(t, dmg, instant, echoes, empowered, crit)
	if not gemini_attack.is_empty():
		if projectile_speed <= 0.0 or instant:
			GeminiKit.landed(self, t, gemini_attack)
		gemini_attack = {}
	pad_released = null


func _attack_info(t, info: Dictionary) -> void:
	super._attack_info(t, info)
	if zerus != null:
		info["form"] = zerus_form
	elif shark != null:
		info["form"] = shark_form
	if strafe_gun != "":
		info["gun"] = strafe_gun
	if _empower_shot_pending and not _empower_landing.is_empty():
		# The ability that charged this blow. A passive's bonus damage has none.
		var key = abilities.find_key(_empower_landing.back())
		if key != null and abilities[key].kind == "empower":
			info["charged"] = str(key)


## A kit that plants itself (VoyagerKit.planted) stands as still as a root.
func is_rooted() -> bool:
	return root_held() or (kit != null and alive and kit.planted())


func current_attack_speed() -> float:
	var s := super.current_attack_speed()
	return s if kit == null else kit.attack_rate(s)


func attack_ready(t) -> bool:
	return kit == null or kit.can_attack(t)


## This attack was thrown off (KitZone.throws_off), so nothing that rides on it
## lands either. `now`: it would have landed at once, with no shot to follow.
func discard_lost_attack(now: bool) -> void:
	if now:
		_discard_parried_attack()
	else:
		_instant_parried = true


func _discard_parried_attack() -> void:
	_instant_parried = true
	_charged_bonus = 0.0
	if _empower_shot_pending and not _empower_landing.is_empty():
		_empower_landing.pop_back()


func _on_attack_landed(target, amount: float) -> void:
	var bonus := _charged_bonus
	_charged_bonus = 0.0
	Relics.on_attack_landed(self, target, amount)
	if pad_released != null and amount > 0.0 and is_instance_valid(target):
		LaunchpadKit.passive_slow(self, target, pad_released)
		pad_released = null
	ReactorPage.on_attack_landed(self, target, amount)
	# Read the crit before any attack proc below deals damage of its own:
	# their hits pass through _on_damage_dealt and would overwrite it.
	var crit := _last_hit_crit
	# Sapper has his own target rules because hammer blows also apply to Truss builds.
	if sapper != null and amount > 0:
		sapper.attack(self, target)
	if kit != null and is_instance_valid(target):
		kit.attack_landed(target, amount)
	if is_instance_valid(target) and target.team != team:
		VoyagerKit.note_ally_attack(self, target, amount)
	_last_hit_crit = false
	if target != null and is_instance_valid(target) and not target.is_proc_target(true):
		return
	# A parried swing (amount 0) feeds no Shark Bar, lunge or Bite Marks.
	if amount > 0.0 and shark != null and is_instance_valid(target) and target.team != team:
		shark.attack_landed(self, target)
	if flyby != null and amount > 0:
		flyby.attack(self, target)
	if zerus != null:
		zerus.attack_landed(self, target)
	var p: PassiveData = data.passive if data != null else null
	if amount > 0.0 and p != null and p.effect == "designator" and is_instance_valid(target) and not target.is_structure and not target.is_ward:
		if _count_passive_attack(p):
			_fire_passive(p, target)
	if amount > 0.0:
		VelaKit.attack_landed(self, target)
	if amount > 0.0 and way_ramming:
		RightOfWay.attack_landed(self, target)
	if redline_time > 0.0:
		TorqueKit.attack_landed(self, target)
	if drogue_blackout:
		DrogueKit.attack_landed(self, target)
	# Razorwire Plating on the target wounds us before our lifesteal heals.
	if target != null and is_instance_valid(target) and target.is_champion and target.team != team \
			and target.get("inventory") != null:
		target.inventory.on_attacked_by(self)
	_mirror_bounce(target, amount)
	note_hunt_hit(target, false)
	note_flock_hit(target)
	_roadmap_hit(target, false)
	_last_hit_crit = false
	var steal := lifesteal + (surge_lifesteal if surge_time > 0.0 else 0.0)
	if steal > 0.0:
		if crit and inventory != null:
			steal *= inventory.crit_lifesteal_mult()
		heal(amount * steal * ItemPassivesD.drink_mult(self, target), self, true)
	if inventory != null:
		inventory.on_attack_landed(target, amount, crit)
	if bonus > 0.0:
		if target != null and is_instance_valid(target) and target.alive and target.team != team:
			target.take_damage_as(p, bonus, self, p.damage_type_id())
			if p.slow_pct > 0.0 and p.duration > 0.0 and is_instance_valid(target) and target.alive:
				target.apply_slow(p.slow_pct, p.duration)
				target.mark_cc(self, p.duration, false)
	_mark_bonus(target)
	_spellblade_hit(target)
	if not _empower_landing.is_empty():
		var a: AbilityData = _empower_landing.pop_front()
		if target != null and is_instance_valid(target) and target.team != team and not target.is_structure:
			AbilityRunner.apply_on_hit(target, a)
			AbilityRunner.apply_talent_hit(self, target, a, amount, amount)
			if a.next_attack_root > 0.0 and target.alive and target.has_method("apply_root") and target.apply_root(a.next_attack_root):
				target.mark_cc(self, a.next_attack_root, false)
				Game.emit_fx("rooted", target, null, {"ability": a, "source": self})
			if a.stun_duration > 0.0:
				target.mark_cc(self, a.stun_duration, true)
			elif a.slow_pct > 0.0 and a.slow_duration > 0.0:
				target.mark_cc(self, a.slow_duration, false)
			AbilityRunner.notify_hit(self, target)


## Fixation (passive effect mark_target): an attack on the unit this
## champion marked deals a share of its max health and heals for part of it.
func _mark_bonus(target) -> void:
	var p: PassiveData = data.passive if data != null else null
	if p == null or p.effect != "mark_target" or target == null or not is_instance_valid(target):
		return
	if not target.alive or target.is_ward or target.marked_by != self or target.mark_time <= 0.0:
		return
	var dealt: float = target.take_damage_as(p, target.max_hp * p.target_max_hp_ratio, self, p.damage_type_id())
	if dealt > 0.0 and p.heal_share > 0.0:
		heal(dealt * p.heal_share, self)
	# "spellblade_hit" tells effects and sound the charge was spent.
	Game.emit_fx("passive", self, null, {"target": target, "effect": "spellblade_hit"})


## Spellblade (passive effect spellblade): the first attack after a cast
## deals a share of the target's max health (less against structures) and
## heals for part of what it dealt.
func _spellblade_hit(target) -> void:
	if spellblade_time <= 0.0 or target == null or not is_instance_valid(target):
		return
	if not target.alive or target.team == team or target.is_ward:
		return
	var p: PassiveData = data.passive if data != null else null
	if p == null or p.effect != "spellblade":
		return
	spellblade_time = 0.0
	var ratio: float = p.structure_hp_ratio if target.is_structure else p.target_max_hp_ratio
	var dealt: float = target.take_damage_as(p, target.max_hp * ratio, self, p.damage_type_id())
	if dealt > 0.0 and p.heal_share > 0.0:
		heal(dealt * p.heal_share, self)
	# "spellblade_hit" tells effects and sound the charge was spent.
	Game.emit_fx("passive", self, null, {"target": target, "effect": "spellblade_hit"})


func _on_damage_dealt(target, amount: float, kind: int = DMG_KINETIC) -> void:
	if shark != null and amount > 0.0:
		shark.combat(self, target)
		shark.hit_landed(self, target)
	if amount > 0.0 and TorqueKit.owns(self):
		spin_combat_at = Game.match_time
	if amount > 0.0 and data.passive != null and data.passive.effect == "high_orbit":
		DrogueKit.note_combat(self, target)
	if not is_instance_valid(target) or not target.is_proc_target(true):
		return
	if Unit.pending_source is String and Unit.pending_source == "double_shot":
		return
	if Unit.pending_source is String and Unit.pending_source == "attack":
		_last_hit_crit = Unit.pending_crit == Crits.ATTACK
	if amount > 0.0 and target != null and is_instance_valid(target) and target.team != team:
		on_support_or_damage(target)
		# Tidal Mass (Roche): dealing damage keeps the bank from draining.
		if RocheKit.owns(self):
			roche_combat_at = Game.match_time
		_spell_drain(target, amount)
		if inventory != null and inventory.passives_b.splashing: return
		_censer_heal(target)
	if inventory != null:
		inventory.on_damage_dealt(target, amount, kind)


## Spell drain: heals a share of ability damage (a third for area and
## damage-over-time hits).
func _spell_drain(target, amount: float) -> void:
	if spell_drain <= 0.0 or puppet or target.is_structure or target.is_ward:
		return
	var src = Unit.pending_source
	var share := 0.0
	if src is AbilityData:
		share = SPELL_DRAIN_AREA_SHARE if AbilityRunner.is_area_hit(src) else 1.0
	elif src is String and src == "dot":
		share = SPELL_DRAIN_AREA_SHARE
	if share > 0.0:
		ItemPassivesD.drain(self, target, amount * spell_drain * share * ItemPassivesB.drain_mult(inventory, target))


## Starlight Censer: hitting an enemy an ally of ours marked heals us once.
func _censer_heal(target) -> void:
	if not target.is_champion or target.get("censer_until") == null or target.censer_until <= Game.match_time:
		return
	var by = target.censer_by
	if by == null or not is_instance_valid(by) or by == self or by.team != team or censer_healed_has(target):
		return
	target.censer_healed.append(self)
	var it: ItemData = by.inventory.find_effect("censer") if by.get("inventory") != null else null
	if it == null:
		return
	heal(it.param("heal", 10.0) + it.param("heal_ap_ratio", 0.05) * by.ability_power, by)
	Game.emit_fx("healed", self, null, {"source": by, "fx_key": "item:censer_heal"})


func censer_healed_has(target) -> bool:
	return target.censer_healed.has(self)


## Item burns: `dps` energy damage per second for `duration` seconds from
## `src`, refreshed by each new hit.
func apply_item_burn(dps: float, duration: float, src) -> void:
	if AirlockKit.blocked(src, self):
		return
	if not alive or duration <= 0.0:
		return
	if item_burn_time <= 0.0:
		_item_burn_tick = 0.0
	item_burn_dps = dps
	item_burn_time = duration
	item_burn_source = src


func _tick_item_burn(delta: float) -> void:
	var step := minf(delta, item_burn_time)
	item_burn_time = maxf(0.0, item_burn_time - delta)
	_item_burn_tick += step
	if _item_burn_tick >= 0.5 or item_burn_time <= 0.0:
		var src = item_burn_source if (item_burn_source != null and is_instance_valid(item_burn_source)) else null
		var amount := item_burn_dps * _item_burn_tick
		_item_burn_tick = 0.0
		var was_source = Unit.pending_source
		Unit.pending_source = "dot"
		var old_origin = AirlockKit.effect_origin
		AirlockKit.effect_origin = global_position
		take_damage_as(src.inventory.find_effect("burn") if src != null and src.get("inventory") != null else null, amount, src, DMG_ENERGY)
		AirlockKit.effect_origin = old_origin
		Unit.pending_source = was_source


func _on_any_unit_died(u, killer) -> void:
	if not puppet and alive and data != null and not data.brood_variants.is_empty() and u is Minion and not (u is AlliedHauler) and u.team == team and Game.match_time >= druid_mana_ready and Game.flat_dist(global_position, u.global_position) <= DroneDruidKit.radius(self):
		mana = minf(max_mana, mana + max_mana * data.passive.amount)
		druid_mana_ready = Game.match_time + 1.0
	# Hive Tending: an allied minion near the Drone Druid killing an enemy minion,
	# monster or Voyager pays him (decoys, constructs and beacons don't).
	if not puppet and alive and data != null and data.passive != null and data.passive.minion_kill_gold > 0.0 and killer != null and is_instance_valid(killer) and killer is Minion and not (killer is AlliedHauler) and killer.team == team and u != null and u.team != team and (u is Minion or u.is_monster or u.is_champion) and Game.flat_dist(global_position, killer.global_position) <= DroneDruidKit.radius(self):
		Game.award_last_hit(self, u, data.passive.minion_kill_gold, "ability")
	if clocks != null:
		clocks.active.erase(u)
	if zerus != null:
		zerus.unit_died(self, u, killer)
	if puppet:
		# Online: the server's death message plays our puppet's fall.
		if u == self and get_meta("net_died_seen", true):
			_start_death_anim()
		return
	if kit != null and u != self:
		kit.unit_died(u, killer, killer == self)
	_kill_reset_check(u, killer)
	if _refund_watch.has(u):
		var w: Array = _refund_watch[u]
		_refund_watch.erase(u)
		var a: AbilityData = w[0]
		if Game.match_time <= float(w[1]) and cooldowns.has(a.key) and (a.kind != "reform" or killer == self):
			var before: float = cooldowns[a.key]
			cooldowns[a.key] = maxf(0.0, before - cooldown_after_haste(a) * a.refund_on_kill)
			if before > 0.0 and cooldowns[a.key] == 0.0:
				Game.emit_fx("cooldown_reset", self, null, {"ability": a, "source": self, "key": a.key})
	if inventory != null and u != self:
		inventory.on_unit_died(u, killer)


func _on_stunned() -> void:
	_kit_controlled("sleep" if sleep_time > 0.0 else "stun")
	if launchpad != null:
		launchpad.cancel_countdown()
	# A stun (or knock-up) cancels Red Alert's windup: it never goes off.
	KlaxonKit.cancel_alert(self)
	if TorqueKit.owns(self):
		torque_stunned_until = Game.match_time + stun_time
	if coupler != null and coupler.train != null:
		coupler.finish_train(self)
	if hawser != null:
		hawser.cancel_windup()
	cancel_recall()
	if inventory != null and not puppet:
		inventory.on_hard_cc()


## Tells this Voyager's kit, and anyone it holds or rides, that it lost control.
func _kit_controlled(what: String) -> void:
	if kit != null and not puppet:
		kit.controlled(what)


func _on_fright() -> void:
	_kit_controlled("fright")
	if launchpad != null:
		launchpad.cancel_countdown()
	KlaxonKit.cancel_alert(self)
	if hawser != null:
		hawser.cancel_windup()
	cancel_recall()
	cancel_charge()
	end_beam_channel()
	if inventory != null and not puppet:
		inventory.on_hard_cc()


func _on_rooted() -> void:
	_kit_controlled("root")
	if launchpad != null:
		launchpad.cancel_countdown()
	if inventory != null and not puppet:
		inventory.on_hard_cc()


func _on_stasis() -> void:
	_kit_controlled("stasis")
	KlaxonKit.cancel_alert(self)
	klaxon_charge = null
	if hawser != null:
		hawser.cancel_windup()
	if clocks != null:
		clocks.cancel_midnights()
	_clear_slow_aura()
	cancel_recall()
	dashing = false
	_dash_heal = null
	_dash_healed_units.clear()
	_dash_hit = null
	_dash_hit_units.clear()
	_dash_arrive = Callable()
	dash_step = Callable()


## Event Horizon tracks consecutive time inside the aura independently for each enemy.
func _tick_slow_aura(delta: float) -> void:
	if not alive or in_stasis():
		return
	var p: PassiveData = data.passive
	for e in _aura_exposure.keys():
		if not is_instance_valid(e) or not e.alive or not e.targetable or AirlockKit.separated(global_position, e.global_position) or Game.flat_dist(global_position, e.global_position) > p.slow_aura_radius:
			if is_instance_valid(e):
				e.proximity_slows.erase(self)
			_aura_exposure.erase(e)
	for e in Game.units:
		if not is_instance_valid(e) or e.team == team or not e.alive or e.is_structure or e.is_ward or not e.targetable:
			continue
		if AirlockKit.separated(global_position, e.global_position) or Game.flat_dist(global_position, e.global_position) > p.slow_aura_radius:
			continue
		var elapsed := float(_aura_exposure.get(e, -1.0))
		var now := elapsed + delta if elapsed >= 0.0 else 0.0
		var tier := mini(floori(now + 0.00001), p.slow_aura_steps)
		if e.is_champion and (elapsed < 0.0 or tier > floori(elapsed + 0.00001)) and Game.can_see(team, e):
			Game.emit_fx("passive", self, null, {"effect": "horizon_tick_%d" % (tier + 1), "target": e})
		_aura_exposure[e] = now
		e.proximity_slows[self] = p.slow_pct + tier * p.slow_aura_step


func _clear_slow_aura() -> void:
	for e in _aura_exposure.keys():
		if is_instance_valid(e):
			e.proximity_slows.erase(self)
	_aura_exposure.clear()


func _exit_tree() -> void:
	if zerus != null:
		zerus.clear_labels()
	_clear_slow_aura()
	super._exit_tree()


func _on_shield_expired(left: float) -> void:
	var a := shell_burst
	shell_burst = null
	if a != null and Game.match_time <= shell_burst_until:
		AbilityRunner.shell_burst(self, a, left)


func _on_knocked() -> void:
	_kit_controlled("knock")
	KlaxonKit.cancel_alert(self)
	if launchpad != null:
		launchpad.cancel_countdown()
	if hawser != null:
		hawser.cancel_windup()
	cancel_recall()
	cancel_dash()
	move_target = null


## Interrupt movement without firing the arrival callback at the new position.
func cancel_dash() -> void:
	dashing = false
	klaxon_charge = null
	_leap_left = 0.0
	_dash_heal = null
	_dash_healed_units.clear()
	_dash_hit = null
	_dash_hit_units.clear()
	_dash_arrive = Callable()
	dash_step = Callable()


## An item shield that blocks one damage type (Inventory.absorb_typed).
func _absorb_kind_shield(dmg: float, kind: int) -> float:
	return inventory.absorb_typed(dmg, kind) if inventory != null else dmg


## How much of a hit of type `kind` an item shield for that type would absorb.
func _kind_shield(kind: int) -> float:
	return inventory.typed_shield(kind) if inventory != null else 0.0


## Item cuts to one damage type (Inventory.incoming_mult).
func _incoming_kind_mult(kind: int) -> float:
	return inventory.incoming_mult(kind) if inventory != null else 1.0


## Deals `pct` more damage for `seconds` (the stronger boost and the longer
## time win).
func apply_damage_boost(pct: float, seconds: float) -> void:
	if not alive or pct <= 0.0 or seconds <= 0.0:
		return
	damage_boost = maxf(pct, damage_boost if Game.match_time < damage_boost_until else 0.0)
	damage_boost_until = maxf(damage_boost_until, Game.match_time + seconds)


func owed_health() -> float:
	return kit.owed_health() if kit != null else 0.0


## The share of the usual kill gold and XP this Voyager's death pays now.
func worth_mult() -> float:
	return worth_share if Game.match_time < worth_until else 1.0


## Perihelion's and Equinox's passives and Orbit Lock (DuelKits).
func outgoing_damage_mult(target) -> float:
	if data == null:
		return 1.0
	var mult: float = DuelKits.outgoing_mult(self, target)
	if kit != null:
		mult *= kit.outgoing_mult(target)
	if Game.match_time < damage_boost_until:
		mult *= 1.0 + damage_boost
	if shark != null:
		mult *= shark.outgoing_mult(self, target)
	if inventory != null:
		mult *= inventory.outgoing_mult(target)
	return mult


## A Voyager finished off by a minion, tower, monster or anything else that
## isn't a Voyager (or a Voyager's pet) is credited to the last enemy Voyager
## who damaged them within ShopRules.kill_credit_window seconds, so the kill
## feed, kill gold, streaks and assists all treat it as their kill.
func die(killer) -> void:
	if gemini != null:
		gemini.reset(self)
	if launchpad != null:
		launchpad.cancel_countdown()
	pad_flight = {}
	pad_passive = null
	if inventory != null: inventory.passives_c.reset_on_death(self)
	if geyser != null:
		geyser.landing = null
		geyser.mantle_left = 0.0
	second_wind_left = 0.0
	second_wind_active = false
	if alive and clocks == null and data != null and data.passive != null and data.passive.effect == "clock":
		clocks = ClockMarks.new()
	if alive and clocks != null:
		clocks.freeze_damage(self)
		clocks.cancel_midnights()
	if orbit_windup > 0.0:
		OrbitKit.cancel_windup(self, false)
	if alive and timed_stats.erase("dug_in"):
		passive_stacks = 0
		passive_stack_left = 0.0
		dug_in_check = 0.0
		recalculate_stats()
	if alive and (timed_stats.has(CAMP_BUFF_KEY) or not breach_surge_ends.is_empty()):
		if not breach_surge_ends.is_empty():
			breach_surge_ends.clear()
			sync_breach_surge_look()
		timed_stats.erase(CAMP_BUFF_KEY)
		recalculate_stats()
	if not alive:
		return
	death_finisher = killer if is_instance_valid(killer) else null
	var credited = kill_credit_for(death_finisher)
	var decoy_kill: bool = death_finisher is Decoy and is_instance_valid(death_finisher.maker)
	var pet_kill: bool = death_finisher is Pet and is_instance_valid(death_finisher.owner_champ)
	last_kill_credited = credited != death_finisher and not (decoy_kill or pet_kill)
	last_recap = recap.build(credited)
	recap.clear()
	super.die(credited)


## Who gets the kill if this Voyager dies to `killer` now.
func kill_credit_for(killer):
	var k = killer if (killer != null and is_instance_valid(killer)) else null
	if k is Decoy and k.maker != null and is_instance_valid(k.maker):
		return k.maker
	if k is Pet and is_instance_valid(k.owner_champ):
		return k.owner_champ
	if k != null and (k.is_champion or k.is_pet):
		return killer
	var window: float = Shop.rules().kill_credit_window
	if not Shop.rules().credit_last_enemy_hitter or window <= 0.0 or last_hit_by == null or not is_instance_valid(last_hit_by):
		return killer
	if last_hit_by.team == team or Game.match_time - last_hit_at > window:
		return killer
	return last_hit_by


## Damage preview with Pressurized's cut, matching take_damage below.
func preview_damage(amount: float, src: Unit, kind: int) -> float:
	if sapper != null:
		amount = sapper.incoming(self, src, amount)
	return super.preview_damage(amount * (1.0 - data.passive.amount) if passive_active else amount, src, kind)


func take_damage(amount: float, source, kind: int = DMG_KINETIC) -> float:
	if carry != null and not carry.lets_in(source):
		return 0.0
	if kit != null and alive:
		amount = kit.incoming(source, amount, kind)
	if sapper != null:
		amount = sapper.incoming(self, source, amount)
	var active := passive_active
	var dealt := super.take_damage(amount * (1.0 - data.passive.amount) if active else amount, source, kind)
	if dealt > 0.0:
		last_hit_taken_at = Game.match_time
	if active and not passive_active:
		Game.emit_fx("passive", self, null, {"effect": "off"})
	return dealt


func _on_damaged(_amount: float, _source) -> void:
	if shark != null and _amount > 0.0:
		shark.combat(self, _source)
	cancel_recall()
	if TorqueKit.owns(self):
		TorqueKit.damaged(self, _amount, _source)
	if _amount > 0.0 and data.passive != null and data.passive.effect == "high_orbit":
		DrogueKit.note_combat(self, _source)
	if _amount > 0.0:
		_last_damaged_at = Game.match_time
	var hitter = _source if (_source != null and is_instance_valid(_source)) else null
	if hitter != null and hitter.is_pet and hitter.get("owner_champ") != null:
		hitter = hitter.owner_champ
	if hitter is Decoy and hitter.maker != null and is_instance_valid(hitter.maker):
		hitter = hitter.maker
	if hitter != null and is_instance_valid(hitter) and hitter.is_champion and hitter.team != team:
		last_hit_by = hitter
		last_hit_at = Game.match_time
		if hitter is Champion:
			VoyagerKit.note_ally_hit(self, hitter, _amount)
	if kit != null:
		kit.damaged(_amount, hitter)
	if _amount > 0.0 and health_damage_taken.has_connections():
		health_damage_taken.emit(_amount, hitter)
	Relics.on_damaged(self, _amount, hitter)
	ReactorPage.on_damaged(self, _amount, hitter)
	_polarity_repel(hitter)
	if alive and hp > 0.0 and data.passive != null and data.passive.trigger == "low_health" and hp < max_hp * data.passive.threshold:
		if data.passive.effect != "second_wind" or hp + _amount >= max_hp * data.passive.threshold:
			_passive_event("low_health", _source)
	if inventory != null:
		inventory.on_damaged(hitter if _source is Decoy else _source, _amount)


func _on_death(killer) -> void:
	if carry != null:
		carry.finish("rider")
	for rider in Carry.riders_of(self):
		rider.carry.finish("host")
	if kit != null:
		kit.died(killer)
	sample_rush_left = 0.0
	sample_rush_stacks = 0
	if shark != null:
		shark.reset(self)
	if hawser != null:
		hawser.cancel_windup()
		if hawser.snag_in_flight or hawser.snag_left > 0.0:
			hawser.end_snag(self)
		belay_time = 0.0
	_order_after_dash = null
	attack_move_dest = null
	_attack_move_pick = null
	if StrafeKit.owns(self):
		strafe_camouflaged = false
		strafe_reload_until = 0.0
		strafe_slide_end = -INF
		timed_stats.erase("hot_mags")
		timed_stats.erase("twin_overclock")
		recalculate_stats()
	if RocheKit.owns(self):
		RocheKit.reset(self)
	if VelaKit.owns(self):
		VelaKit.reset(self)
		recalculate_stats()
	RightOfWay.reset(self)
	plate_ready_at.clear()
	if PayloadKit.owns(self):
		PayloadKit.on_death(self)
	spin = 0.0
	clutch_time = 0.0
	redline_time = 0.0
	klaxon_charge = null
	KlaxonKit.cancel_alert(self)
	red_light_time = 0.0
	red_light_absorbed = 0.0
	drawn_fire_time = 0.0
	drawn_fire_source = null
	if DrogueKit.owns(self):
		DrogueKit.on_death(self)
	if StowawayKit.owns(self) or stow_carrier != null:
		StowawayKit.on_death(self)
	_clear_slow_aura()
	cancel_charge()
	lock_time = 0.0
	lock_target = null
	flare_time = 0.0
	jump_time = 0.0
	_jump_ability = null
	if has_meta("ride_pilot"):
		remove_meta("ride_pilot")
	if has_meta("ride_passenger"):
		remove_meta("ride_passenger")
	fright_time = 0.0
	sleep_time = 0.0
	sleep_immune_until = 0.0
	_sleep_wake = Callable()
	taunt_time = 0.0
	parry_time = 0.0
	StackMarks.clear(self)
	Magnetize.clear(self)
	ferrous_resist = 0.0
	magnet_shield = null
	last_hit_by = null
	last_hit_at = -100.0
	end_beam_channel()
	prefire_ready = false
	loop_time = 0.0
	replay_ability = null
	dual_time = 0.0
	if timed_stats.erase("solstice_corona"):
		recalculate_stats()
	if lens_node != null and is_instance_valid(lens_node):
		lens_node.consume()
	lens_node = null
	deaths += 1
	if killer != null and is_instance_valid(killer) and killer.is_pet:
		killer = killer.owner_champ
	if killer != null and is_instance_valid(killer) and killer.is_champion:
		killer.kills += 1
	if pet != null and is_instance_valid(pet) and not puppet:
		pet.power_down()
	_recast_until.clear()
	_hunt_hits.clear()
	shell_burst = null
	frost_shell = null
	coma_frost = 0.0
	_coma_time = 0.0
	dashing = false
	_dash_heal = null
	_dash_healed_units.clear()
	_dash_hit = null
	_dash_hit_units.clear()
	_dash_arrive = Callable()
	dash_step = Callable()
	phase_until = 0.0
	stealthed = false
	reflect_time = 0.0
	ghost_time = 0.0
	if veil_time > 0.0:
		targetable = true
	veil_time = 0.0
	if scatter_time > 0.0:
		scatter_time = 0.0
		targetable = true
	# A Shadow Flock phase queued by Scatter would stealth us in the fountain.
	_phase_at = -1.0
	_phase_secs = 0.0
	mirror_focus_time = 0.0
	# Timed debuffs and DoTs stop at death: the simulation doesn't tick them
	# while dead, so they would otherwise resume in the fountain on respawn.
	sight_cap_time = 0.0
	blind_time = 0.0
	shred_time = 0.0
	energy_cut_time = 0.0
	energy_cut_share = 0.0
	damage_boost_until = 0.0
	shred_stacks = 0
	shred_pct_per = 0.0
	grounded_time = 0.0
	mark_time = 0.0
	marked_by = null
	brand_time = 0.0
	hunted_time = 0.0
	hunted_by = null
	flock_time = 0.0
	flock_stacks = 0
	flock_by = null
	damage_cut_time = 0.0
	damage_cut = 0.0
	item_burn_time = 0.0
	item_burn_source = null
	surge_time = 0.0
	surge_lifesteal = 0.0
	surge_hp_cost = 0.0
	stun_time = 0.0
	slow_time = 0.0
	root_until = 0.0
	airborne_until = 0.0
	cancel_recall()
	shield = 0.0
	if inventory != null:
		inventory.on_death()
	bonus_next_attack = 0.0
	bonus_missing_hp_ratio = 0.0
	empower_time = 0.0
	empower_ability = null
	_empower_landing.clear()
	_empower_shot_pending = false
	spellblade_time = 0.0
	double_shot_time = 0.0
	_charged_bonus = 0.0
	if data != null and data.passive != null and data.passive.trigger == "attack_stacks" and passive_stacks >= maxi(data.passive.count, 1):
		Game.emit_fx("passive", self, null, {"effect": "charged_off"})
	passive_stacks = 0
	passive_stack_left = 0.0
	knocked = false
	haste_time = 0.0
	amplify_time = 0.0
	wounded_time = 0.0
	_wound_times.clear()
	heal_cuts.clear()
	heal_block_time = 0.0
	shield_lock_time = 0.0
	silence_time = 0.0
	hot_time = 0.0
	burn_time = 0.0
	burn_source = null
	jam_time = 0.0
	cc_immune_time = 0.0
	revealed_until = 0.0
	haste_fade_total = 0.0
	var mr := Game.mode_rules()
	respawn_left = (mr.respawn_base + mr.respawn_per_level * level) * ReactorPage.respawn_mult(self)
	_start_death_anim()


func _shown_when_seen() -> bool:
	return alive or is_dying()


## Brings this dead Voyager back at `at` instead of at the fountain, with a
## share of its health and mana. It can't be targeted for `safe` seconds.
func revive_at(at: Vector3, hp_share: float, mana_share: float, safe := 0.0) -> void:
	if alive or puppet:
		return
	var home := spawn_point
	spawn_point = at
	_respawn()
	spawn_point = home
	respawn_left = 0.0
	hp = maxf(1.0, max_hp * hp_share)
	mana = max_mana * mana_share
	if safe > 0.0:
		safe_until = Game.match_time + safe
		targetable = false


func _respawn() -> void:
	signal_marks.clear()
	if clocks != null:
		clocks.death_damage = -1.0
	teleport_to(spawn_point)
	alive = true
	hp = max_hp
	mana = max_mana
	_last_pos = spawn_point
	visible = true
	# Whatever hid them (inside someone, just called back) ended with the death.
	if carry != null:
		carry.finish("rider")
	safe_until = 0.0
	targetable = true
	Game.emit_fx("respawn", self)
	ReactorPage.on_respawn(self)
	if kit != null:
		kit.respawned()
	if pet != null and is_instance_valid(pet) and not puppet:
		pet.rebuild(1.0)


# ------------------------------------------------------------ new BETA Voyagers

## Flock Mark (passive trigger "flock_mark"): each hit leaves a drone on the
## enemy, up to `count`; a hit on one that already has them all pops them.
func note_flock_hit(target) -> void:
	var p: PassiveData = data.passive if data != null else null
	if p == null or p.trigger != "flock_mark" or target == null or not is_instance_valid(target):
		return
	if not target.alive or target.team == team or target.is_structure or target.is_ward:
		return
	if target.flock_by != self:
		target.flock_by = self
		target.flock_stacks = 0
	if target.flock_stacks >= p.count:
		target.flock_stacks = 0
		target.flock_time = 0.0
		target.flock_by = null
		var bonus := p.amount_for(self) + p.missing_hp_share * maxf(0.0, target.max_hp - target.hp)
		Game.emit_fx("passive", self, null, {"target": target, "flock_pop": true})
		target.take_damage_as(p, bonus, self, p.damage_type_id())
		if p.pop_shield_share > 0.0:
			grant_shield(bonus * p.pop_shield_share, p.pop_shield_duration, self)
		if p.reveal_duration > 0.0 and is_instance_valid(target):
			target.reveal_to(team, p.reveal_duration)
		return
	target.flock_stacks += 1
	target.flock_time = p.duration


## True North and Running Repairs, a few times a second.
func _tick_aura(delta: float) -> void:
	_aura_left -= delta
	if _aura_left > 0.0:
		return
	_aura_left = 0.25
	var p: PassiveData = data.passive
	if p.effect == "toward_haste":
		for u in Game.voyagers:
			if u == self or not (is_instance_valid(u) and u.alive and u.team == team):
				continue
			if Game.flat_dist(u.global_position, global_position) <= p.radius and Construct.moving_toward(u, global_position):
				u.apply_haste(p.move_speed_pct, 0.0, 0.4)
	elif p.effect == "escort_aura":
		for u in Game.voyagers:
			if u == self or not (is_instance_valid(u) and u.alive and u.team == team):
				continue
			if Game.flat_dist(u.global_position, global_position) > p.radius + u.radius:
				continue
			var id: int = u.get_instance_id()
			if Game.match_time < float(_escort_ready.get(id, -1.0)):
				continue
			_escort_ready[id] = Game.match_time + p.ally_cooldown
			u.apply_haste(p.move_speed_pct, p.attack_speed_pct, p.duration)
			var amt: float = p.amount_for(self) * Game.mode_rules().ally_heal_shield_mult
			if amt > 0.0:
				u.grant_shield(amt, p.duration, self)
				Relics.on_support(self, u, "shield")
			apply_haste(p.move_speed_pct, 0.0, p.duration)
			Game.emit_fx("passive", self, null, {"target": u, "effect": p.effect})
	elif p.effect == "repairs":
		if Game.match_time - _last_damaged_at < p.idle_time:
			return
		heal(max_hp * p.regen_pct * 0.25, self)
		for u in Game.voyagers:
			if u == self or not (is_instance_valid(u) and u.alive and u.team == team):
				continue
			if Game.flat_dist(u.global_position, global_position) <= p.radius:
				u.heal(u.max_hp * p.ally_regen_pct * 0.25, self)


## An ally this champion just healed, shielded or linked (True North gives
## them its speed for the passive's duration).
func on_support(u) -> void:
	var p: PassiveData = data.passive if data != null else null
	if p == null or p.effect != "toward_haste" or u == self or u == null or not is_instance_valid(u):
		return
	u.apply_haste(p.move_speed_pct, 0.0, p.duration)


## Scatter (with phase_after): hidden `secs` seconds once it has reformed,
## `after` seconds from now, unless an enemy is close.
func queue_phase(after: float, secs: float) -> void:
	_phase_at = Game.match_time + after
	_phase_secs = secs


func _enemy_within(r: float) -> bool:
	for e in Game.enemies_of(team):
		if (e.is_champion or e is Minion) and Game.flat_dist(e.global_position, global_position) <= r + e.radius:
			return true
	return false


## kill_reset (Molten Breach): an enemy Voyager killed by one of our
## abilities that has it refreshes that ability's cooldown. The killing blow's
## source is still in Unit.pending_source while the death is announced.
func _kill_reset_check(u, killer) -> void:
	if killer != self or u == self or not u.is_champion or u.team == team:
		return
	var src = Unit.pending_source
	if not (src is AbilityData and src.kill_reset) and Unit.pending_hit_ability is AbilityData:
		src = Unit.pending_hit_ability
	if not (src is AbilityData) or not src.kill_reset or not cooldowns.has(src.key):
		return
	if cooldowns[src.key] > 0.0:
		cooldowns[src.key] = 0.0
		Game.emit_fx("cooldown_reset", self, null, {"ability": src, "source": self, "key": src.key})


## Reform: if `t` dies within `secs`, refund the ability's refund_on_kill.
func watch_refund(t, a: AbilityData, secs: float) -> void:
	if is_instance_valid(t) and t.alive:
		_refund_watch[t] = [a, Game.match_time + secs]


## Flock Strike (takedown_resets): a takedown within `secs` resets `keys`.
func open_takedown_resets(keys: PackedStringArray, secs: float) -> void:
	_reset_keys = keys
	_reset_until = Game.match_time + secs


# ------------------------------------------------- Comet, Magnetar, Meridian

## Coma: moving in a straight line for the passive's build_time seconds builds
## frost. Short stops (under a quarter second) and gentle curves don't break it.
func _tick_coma(delta: float) -> void:
	if coma_frost > 0.0 or not alive or puppet:
		return
	var p: PassiveData = data.passive
	var v := Vector3(velocity.x, 0.0, velocity.z)
	if v.length() < 1.0 or knocked:
		_coma_gap += delta
		if _coma_gap > 0.25:
			_coma_time = 0.0
			_coma_dir = Vector3.ZERO
		return
	_coma_gap = 0.0
	var vn := v.normalized()
	if _coma_dir != Vector3.ZERO and vn.dot(_coma_dir) < 0.9:
		# Turned: start over in the new direction.
		_coma_time = 0.0
		_coma_dir = vn
		return
	_coma_dir = vn if _coma_dir == Vector3.ZERO else _coma_dir.lerp(vn, 0.08).normalized()
	_coma_time += delta
	if _coma_time >= p.build_time:
		coma_frost = 1.0
		Game.emit_fx("passive", self, null, {"effect": "coma_ready"})


## Coma spent: a copy of `a` whose slows are the passive's slow_pct stronger
## (an ability with no slow gets one for the passive's duration).
func _coma_boost(a: AbilityData) -> AbilityData:
	var p: PassiveData = data.passive if data != null else null
	coma_frost = 0.0
	_coma_time = 0.0
	if p == null or p.effect != "momentum_frost":
		return a
	var b: AbilityData = a.duplicate()
	b.slow_pct = minf(b.slow_pct + p.slow_pct, 0.9)
	if b.slow_duration <= 0.0:
		b.slow_duration = p.duration
	if b.trail_slow_pct > 0.0:
		b.trail_slow_pct = minf(b.trail_slow_pct + p.slow_pct, 0.9)
	if b.expire_slow_pct > 0.0:
		b.expire_slow_pct = minf(b.expire_slow_pct + p.slow_pct, 0.9)
	Game.emit_fx("passive", self, null, {"effect": "coma_spent"})
	return b


## Flux: the first enemy Voyager each cast hits adds a stack (up to the
## passive's count, lasting stack_duration s). At full stacks the next ability
## hit on an enemy Voyager pulls it pull_distance m toward this champion and
## deals the passive's amount as bonus damage, spending the stacks.
func _flux_hit(target) -> void:
	var p: PassiveData = data.passive if data != null else null
	if p == null or p.trigger != "flux" or puppet or not alive:
		return
	if target == null or not is_instance_valid(target) or not target.alive or not target.is_champion or target.team == team:
		return
	var full := maxi(p.count, 1)
	if passive_stacks >= full and _flux_counted != _cast_serial:
		passive_stacks = 0
		passive_stack_left = 0.0
		_flux_counted = _cast_serial
		Game.emit_fx("passive", self, null, {"target": target, "effect": "flux_pop"})
		Game.emit_fx("passive", self, null, {"effect": "charged_off"})
		var to := Vector3(global_position.x - target.global_position.x, 0.0, global_position.z - target.global_position.z)
		var dist: float = minf(p.pull_distance, to.length() - (radius + target.radius + 0.3))
		target.take_damage_as(p, p.amount_for(self), self, p.damage_type_id())
		if target.alive and dist > 0.05:
			target.knock_to(target.global_position + to.normalized() * dist, 12.0)
			target.mark_cc(self, 0.2, false)
		return
	if _flux_counted == _cast_serial:
		return
	_flux_counted = _cast_serial
	passive_stacks = mini(passive_stacks + 1, full)
	passive_stack_left = p.stack_duration
	if passive_stacks >= full:
		Game.emit_fx("passive", self, null, {"effect": "charged_on"})


# ------------------------------------------------------------ light and mirrors

func _tick_light(delta: float) -> void:
	if reflect_time > 0.0:
		reflect_time = maxf(0.0, reflect_time - delta)
	if ghost_time > 0.0:
		ghost_time = maxf(0.0, ghost_time - delta)
	if mirror_focus_time > 0.0:
		mirror_focus_time = maxf(0.0, mirror_focus_time - delta)
	if veil_time > 0.0:
		veil_time = maxf(0.0, veil_time - delta)
		if veil_time <= 0.0:
			targetable = scatter_time <= 0.0 and stasis_time <= 0.0
			if phase_until <= 0.0:
				stealthed = false
				reveal_radius = 0.0


## Place Mirror (Photon): an attack that passed one of this champion's mirrors on its way to `target` bounces
## from the mirror to the nearest other enemy (Voyagers first), and with
## Focus on again from there, each bounce for mirror_share of `amount`.
func _mirror_bounce(target, amount: float) -> void:
	var q: AbilityData = abilities.get("Q")
	if q == null or q.kind != "mirror" or puppet:
		return
	if target == null or not is_instance_valid(target) or target.team == team or target.is_ward or amount <= 0.0:
		return
	var m = Mirror.passed(self, global_position, target.global_position, maxf(0.0, q.mirror_reach - 1.5))
	if m == null:
		LoreBondsA.plate_bounce(self, target, amount, q.mirror_reach, q.mirror_share, q.mirror_bounce_range)
		return
	var bounces := 1 + (mirror_focus_bounces if mirror_focus_time > 0.0 else 0)
	var from: Vector3 = m.ground()
	var done := [target]
	var style := "passive:" + FxCatalog.champion_id(self)
	LightBeam.flash_between(self, global_position, from, style)
	Game.emit_fx("passive", self, null, {"target": target, "effect": "mirror_bounce"})
	for i in bounces:
		var next = _bounce_target(from, q.mirror_bounce_range, done)
		if next == null:
			break
		LightBeam.flash_between(self, from, next.global_position, style)
		next.take_damage_as(q, amount * q.mirror_share, self, attack_damage_type)
		done.append(next)
		from = next.global_position


## The enemy nearest `from` within `r` (Voyagers first) not in `skip`, or null.
func _bounce_target(from: Vector3, r: float, skip: Array):
	var best = null
	var best_score := INF
	for e in Game.visible_enemies_of(team):
		if skip.has(e) or not e.alive or not e.targetable or not e.is_proc_target():
			continue
		var d := Game.flat_dist(from, e.global_position)
		if d > r + e.radius:
			continue
		var score := d - (100.0 if e.is_champion else 0.0)
		if score < best_score:
			best_score = score
			best = e
	return best


## Albedo (passive "energy_taken" / "reflect_damage"): sends a share of the
## energy damage just taken back at `src` as energy damage.
func _after_hit(dealt: float, src, kind: int) -> void:
	var p: PassiveData = data.passive if data != null else null
	if p == null or p.trigger != "energy_taken" or p.effect != "reflect_damage" or puppet:
		return
	if kind != DMG_ENERGY or dealt <= 0.0 or src == null or not is_instance_valid(src) or src == self:
		return
	if src.team == team or src.is_structure or not src.alive or Champion._reflecting:
		return
	var back := dealt * passive_value("reflect_share")
	if back < 0.5:
		return
	Champion._reflecting = true
	var was_source = Unit.pending_source
	var was_crit := Unit.pending_crit
	Unit.pending_source = "reflect"
	Unit.pending_crit = Crits.NONE
	src.take_damage_as(data.passive, back, self, DMG_ENERGY)
	Unit.pending_source = was_source
	Unit.pending_crit = was_crit
	Champion._reflecting = false
	if passive_cooldown_left <= 0.0:
		# A flash at most twice a second, so a burn doesn't strobe.
		passive_cooldown_left = 0.5
		Game.emit_fx("passive", self, null, {"target": src, "effect": "reflect_damage"})


## True while a reflected hit is landing, so two Albedos can't bounce damage
## back and forth forever.
static var _reflecting := false


## Shimmer bookkeeping: this champion just shielded ally `u`.
func note_ally_shield(u) -> void:
	var p: PassiveData = data.passive if data != null else null
	if p == null or p.trigger != "ally_lethal" or u == null or not is_instance_valid(u) or not u.is_champion:
		return
	_shimmer_shielded[u] = Game.match_time


## Mirage's Shimmer: called on an allied Voyager about to die. True if this
## champion saves it (1 health, veiled, a decoy where it stood).
func try_shimmer_save(u, killer) -> bool:
	var p: PassiveData = data.passive if data != null else null
	if p == null or p.trigger != "ally_lethal" or p.effect != "lethal_decoy" or not alive or puppet:
		return false
	if u == null or not is_instance_valid(u) or u.team != team or not u.is_champion:
		return false
	if Game.match_time - float(_shimmer_shielded.get(u, -100.0)) > p.shield_window:
		return false
	if Game.match_time < float(_shimmer_ready.get(u, 0.0)):
		return false
	_shimmer_ready[u] = Game.match_time + p.per_ally_cooldown
	_shimmer_shielded.erase(u)
	u.hp = 1.0
	u.veil(p.duration)
	var d := Decoy.spawn(u, u.team, p.duration, Vector3.ZERO, false)
	if d != null:
		d.arm(self, _ranked_decoy_ability())
		Decoy.draw_attacks(u, d)
	Game.emit_fx("passive", self, null, {"target": u, "effect": "lethal_decoy"})
	return true


## Mirage's learned decoy ability (Double) at its current rank, so
## Shimmer's decoy taunts, attacks and deals Feedback like a cast one.
## Null before it is learned: the decoy is then a plain distraction.
func _ranked_decoy_ability() -> AbilityData:
	for key in abilities:
		var a: AbilityData = abilities[key]
		if a != null and a.kind == "decoy" and int(ranks.get(key, 0)) > 0:
			return a
	return null


## Shimmer's veil: hidden from enemies (except right next to them) and can't
## be targeted for `seconds`; whatever was attacking it lets go.
func veil(seconds: float) -> void:
	veil_time = maxf(veil_time, seconds)
	targetable = false
	stealthed = true
	reveal_radius = 1.0
	for e in Game.units:
		if is_instance_valid(e) and e.team != team and e.attack_target == self:
			e.attack_target = null
			if e.has_method("cancel_attack"):
				e.cancel_attack()


## Lethal damage on this champion: an allied Mirage's Shimmer may save it.
func _on_lethal(killer) -> bool:
	if kit != null and kit.survive(killer):
		return true
	if KitZone.saved(self, killer):
		return true
	for u in Game.voyagers:
		if is_instance_valid(u) and u.team == team and u.has_method("try_shimmer_save") \
				and u.try_shimmer_save(self, killer):
			return true
	return false


# ------------------------------------- Tachyon, Quasar and Solstice (BETA)

## Causality Loop: every attack for the ability's duration is replayed.
func start_replay(a: AbilityData) -> void:
	loop_time = a.duration
	replay_ability = a


## Lensing: `l` is the lens the next beam bends at (an older one fades).
func set_lens(l) -> void:
	if lens_node != null and is_instance_valid(lens_node) and lens_node != l:
		lens_node.consume()
	lens_node = l


## Pulse: the lens's spot if one is ready (it is used up), else null.
func take_lens():
	if lens_node == null or not is_instance_valid(lens_node) or not lens_node.is_ready():
		lens_node = null
		return null
	var at: Vector3 = lens_node.global_position
	lens_node.consume()
	lens_node = null
	return at


## True while a channel beam roots this champion.
func is_beam_channeling() -> bool:
	return beam_channel_left > 0.0


## Quasar (kind "channel_beam"): roots her for the beam's wind-up and duration.
func start_beam_channel(beam, point: Vector3, a: AbilityData) -> void:
	cancel_recall()
	stop_motion()
	beam_node = beam
	beam_aim = point
	beam_channel_left = a.delay + a.duration + 0.05


## Ends the channel beam early (a stun, death) or once it is over.
func end_beam_channel() -> void:
	var b = beam_node
	beam_node = null
	beam_channel_left = 0.0
	if b != null and is_instance_valid(b) and b.has_method("interrupt"):
		b.interrupt()


## BeamEffect tells its caster it ended (time ran out or it was interrupted).
func on_beam_channel_ended(beam) -> void:
	if beam_node == beam:
		beam_node = null
		beam_channel_left = 0.0


## Feed (passive effect "feed_core"): a charge for hitting an enemy Voyager
## with an ability, at most one every `cooldown` seconds, up to `count`.
func _feed(p: PassiveData) -> void:
	var full := maxi(p.count, 1)
	passive_stack_left = p.stack_duration
	_feed_ready_at = Game.match_time + p.cooldown
	if passive_stacks >= full:
		# Already full: the hit keeps the core topped up (and it flares).
		Game.emit_fx("passive", self, null, {"effect": "core_full"})
		return
	passive_stacks += 1
	if passive_stacks >= full:
		fed_full = 1.0
		Game.emit_fx("passive", self, null, {"effect": "core_full"})
	else:
		Game.emit_fx("passive", self, null, {"effect": "feed_core"})


## Feed at full charge: a damaging ability cast now deals `amount` more (0.3 =
## +30%) and uses the charges up. Returns the ability to cast.
func _spend_feed(a: AbilityData) -> AbilityData:
	var p: PassiveData = data.passive if data != null else null
	if p == null or p.effect != "feed_core" or passive_stacks < maxi(p.count, 1) or not a.deals_damage():
		return a
	var c: AbilityData = a.duplicate()
	var mult := 1.0 + p.amount
	c.damage = a.damage * mult
	c.ad_ratio = a.ad_ratio * mult
	c.ap_ratio = a.ap_ratio * mult
	passive_stacks = 0
	passive_stack_left = 0.0
	fed_full = 0.0
	c.fx_variant = "fed"
	Game.emit_fx("passive", self, null, {"effect": "core_spent"})
	return c


## "day", "night" or "dual": Solstice's stance right now.
func stance_name() -> String:
	if dual_time > 0.0:
		return "dual"
	return "night" if night_stance > 0.0 else "day"


## Twilight: switches between Day and Night.
func swap_stance() -> void:
	night_stance = 0.0 if night_stance > 0.0 else 1.0
	Game.emit_fx("passive", self, null, {"effect": stance_name()})


## Solstice (kind "dual_stance"): both stances for the ability's duration.
func start_dual_stance(a: AbilityData) -> void:
	dual_time = a.duration
	# Corona: a cast shield, plus NRG and cooldown reduction for the stance.
	if a.self_shield > 0.0:
		var amt := a.self_shield + a.self_shield_ap_ratio * ability_power
		grant_shield(amt, a.self_shield_duration if a.self_shield_duration > 0.0 else a.duration, self)
		Game.emit_fx("shielded", self, null, {"ability": a, "source": self})
	var stats := {}
	if a.stance_ability_power != 0.0:
		stats["ability_power"] = a.stance_ability_power
	if a.stance_cdr_pct > 0.0 and a.stance_cdr_pct < 1.0:
		# Cooldowns divide by (1 + haste/100): this haste cuts them by stance_cdr_pct.
		stats["ability_haste"] = 100.0 * a.stance_cdr_pct / (1.0 - a.stance_cdr_pct)
	if not stats.is_empty():
		add_timed_stats("solstice_corona", stats, a.duration)
	Game.emit_fx("passive", self, null, {"effect": "dual"})


## The abilities one cast of `a` makes, for Solstice's stances: `a` itself
## without a night_variant or in Day, the night variant in Night, and in dual
## stance Day's version with Night's control added (same kind) or both
## versions (different kinds).
func stance_casts(a: AbilityData) -> Array:
	var night: AbilityData = a.alternate_form() if a.night_variant != null else null
	if night == null:
		return [a]
	if dual_time > 0.0:
		if night.kind != a.kind:
			return [a, night]
		var both: AbilityData = a.duplicate()
		both.slow_pct = maxf(a.slow_pct, night.slow_pct)
		both.slow_duration = maxf(a.slow_duration, night.slow_duration)
		both.stun_duration = maxf(a.stun_duration, night.stun_duration)
		both.root_duration = maxf(a.root_duration, night.root_duration)
		both.fx_variant = "dual"
		return [both]
	return [night] if night_stance > 0.0 else [a]
# ------------------------------------------------- roadmap Voyagers (BETA)

## Sable's Mark (passive trigger "stack_marks") and Ferrite's magnetize
## (trigger "magnetize") on a hit: `from_ability` for ability hits, false
## for auto-attacks.
func _roadmap_hit(target, from_ability: bool) -> void:
	var p: PassiveData = data.passive if data != null else null
	if p == null or puppet or target == null or not is_instance_valid(target):
		return
	if not target.alive or target.team == team or target.is_structure or target.is_ward:
		return
	match p.trigger:
		"stack_marks":
			if marks_paused:
				return
			if StackMarks.count(self, target) >= p.count:
				# A full set: this hit detonates it.
				StackMarks.consume(self, target)
				Game.emit_fx("passive", self, null, {"target": target, "effect": "detonate"})
				target.take_damage_as(p, p.amount_for(self), self, p.damage_type_id())
			elif from_ability:
				StackMarks.add(self, target, 1, p.count, p.duration)
		"magnetize":
			if from_ability:
				Magnetize.apply(self, target, p.duration)


## Adds `n` of this Voyager's marks to `target` (Sable's Step).
func add_marks(target, n: int) -> void:
	var p: PassiveData = data.passive if data != null else null
	if p == null or p.trigger != "stack_marks":
		return
	StackMarks.add(self, target, n, p.count, p.duration)


## Redshift's Lag (passive trigger "afterimage"): a dash, blink or teleport
## leaves an afterimage where it started.
func _roadmap_dash() -> void:
	var p: PassiveData = data.passive if data != null else null
	if p != null and p.trigger == "afterimage" and alive:
		Afterimage.spawn(self, p.duration if p.duration > 0.0 else 1.5)


## Ferrous Skin: resists for each enemy Voyager close by, a few times a second.
func _tick_ferrous(delta: float) -> void:
	_ferrous_left -= delta
	if _ferrous_left > 0.0:
		return
	_ferrous_left = 0.25
	var p: PassiveData = data.passive
	var n := 0
	for e in Game.voyagers:
		if is_instance_valid(e) and e.alive and e.targetable and e.team != team and Game.flat_dist(e.global_position, global_position) <= p.radius + e.radius:
			n += 1
	ferrous_resist = minf(p.resist_cap, p.resist_per_enemy * n)


## Polarity Shield: while it lasts, a magnetized enemy who hits this
## Voyager is slowed.
func _polarity_repel(hitter) -> void:
	if magnet_shield == null or Game.match_time > magnet_shield_until or hitter == null or not is_instance_valid(hitter):
		return
	if not hitter.alive or hitter.team == team or not Magnetize.is_on(hitter, self):
		return
	hitter.apply_slow(magnet_shield.magnet_slow_pct, magnet_shield.magnet_slow_duration)
	hitter.mark_cc(self, magnet_shield.magnet_slow_duration, false)
	Game.emit_fx("passive", self, null, {"target": hitter, "effect": "repel"})
