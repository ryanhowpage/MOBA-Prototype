class_name Unit
extends Node3D
## Base for everything that has health: champions, minions, towers, cores.
## Handles health, armor and energy resist, shields, crowd control (stuns and
## slows), the auto-attack cycle (wind-up, release, cooldown), simple movement
## and the floating health bar.
##
## Damage types: kinetic damage is reduced by armor, energy damage by energy
## resist, and true damage by neither. Both resists work the same way: a unit
## with R resist takes 100 / (100 + R) of the damage, after the attacker's
## penetration for that type: percent pen first (that share of R is ignored),
## then flat pen (that many points are ignored, never going below 0).

signal died(unit, killer)

## Damage types (see the class doc). Data files name them "kinetic", "energy"
## and "true"; damage_type_from() turns a name into one of these.
const DMG_KINETIC := 0
const DMG_ENERGY := 1
const DMG_TRUE := 2
const DAMAGE_TYPE_NAMES := ["kinetic", "energy", "true"]

var team := 0
var unit_name := "Unit"

# Stats
var max_hp := 100.0
var hp := 100.0:
	set(value):
		hp = value
		if is_champion and is_instance_valid(Game.synergies):
			Game.synergies.on_health_changed(self)
var armor := 0.0
var armor_pen := 0.0             ## Share of the target's armor this unit ignores (0-1).
var energy_resist := 0.0         ## Reduces energy damage the way armor reduces kinetic.
var energy_pen := 0.0            ## Share of the target's energy resist this unit ignores (0-1).
var flat_armor_pen := 0.0        ## Points of armor ignored, after armor_pen.
var flat_energy_pen := 0.0       ## Points of energy resist ignored, after energy_pen.
## Damage type of this unit's auto-attacks (DMG_KINETIC unless set).
var attack_damage_type := DMG_KINETIC
var attack_damage := 10.0
var attack_range := 1.0          ## Edge-to-edge distance.
var attack_speed := 1.0          ## Attacks per second.
var windup_fraction := 0.25      ## Share of the attack period spent winding up.
var move_speed := 3.0
var radius := 0.5
var projectile_speed := 0.0      ## 0 = melee, damage lands at the end of the wind-up.
var projectile_origin_height := 1.0
## Critical hits (core/crits.gd). Chances are 0-1; crit damage adds to the
## base multiplier in data/crit_rules.tres. Only champions get any.
var crit_chance := 0.0
var crit_damage := 0.0
var spell_crit_chance := 0.0
var spell_crit_damage := 0.0
## Set by whoever rolled a crit (Crits.ATTACK or Crits.SPELL) around the
## take_damage call that lands it, so the hit is reported as a crit.
static var pending_crit := 0
## What the hit, heal or shield landing right now comes from, for the
## Practice Range's per-ability readout (core/practice_log.gd): the
## AbilityData while an ability or item active runs, "attack" while a basic
## attack lands (on-hit effects included), null otherwise. Set and restored
## around the call, like pending_crit.
static var pending_source = null
## What the hit landing right now came from, when pending_source doesn't say
## it (a passive, item, relic or burn). Only the Death Recap reads it
## (core/death_recap.gd); set it with take_damage_as.
static var hit_from = null
## The AbilityData whose hit is resolving its follow-ups (passive procs from
## AbilityRunner.notify_hit). A kill landed by such a proc still counts for
## that ability's kill reset. Set and restored around the call.
static var pending_hit_ability = null

# Flags
var alive := true
var targetable := true
var is_champion := false
var is_structure := false
var is_ward := false
var is_monster := false
## A champion's pet (entities/pet.gd): minions and towers treat its attacks on
## champions like a champion's, and its kills count for its owner.
var is_pet := false
## Who last stunned or slowed this unit with an ability, until when, and
## whether it was a stun (for pair synergy combos, core/synergies.gd).
var cc_by = null
var cc_until := 0.0
var cc_was_stun := false
## Champions who took part in a fight around this unit, for assist gold:
## champion -> match_time they last did. Enemies land here when they damage,
## stun or slow it; allies when they heal or shield it. See note_assist() and
## Game._assisters().
var assist_marks := {}
## Coupler (CouplerKit): the Couplers that have this unit in a chain link,
## and true while a copied effect is being applied (so it never copies again).
var airlock_marks := {}
var coupler_owners: Array = []
var coupler_copying := false
## Post-game numbers (core/match_stats.gd). Champions create one; other units
## leave it null.
var stats: MatchStats = null
## Towers, gates and monsters only: champion -> match_time its damage last
## landed here, for tower and objective takedowns (MatchStats.takedown_champions).
var stat_hitters := {}
var gold_value := 0
## Online client only: this unit mirrors one on the server (net/client_world.gd
## sets its state from snapshots), so it never runs the simulation itself.
var puppet := false

# Vision. Units with sight_radius > 0 reveal enemies around them for their
# team (see core/vision.gd). Stealthed units are only revealed within
# reveal_radius of an enemy. Structures are always visible.
var sight_radius := 0.0
var stealthed := false
## Drogue's Drop is coming down on this unit until this match time (its
## warning ring follows it; synced as a status flag).
var drop_marked_until := 0.0
## Stowaway's Stow (StowawayKit): the Voyager riding inside this minion, and
## seconds left on the ride (synced as a status flag: the carrier shimmers).
var stow_rider = null
var stow_carry_left := 0.0
var reveal_radius := 0.0
var xp_value := 0

## Structures stay untargetable until this unit (the tower in front) is dead.
## Can also be an Array of units: then all of them must be dead, or any one
## of them if `prerequisite_any` is true.
var prerequisite = null
var prerequisite_any := false

# Shields and empowered attacks
## The unspent part of a rescue shield survives the expiry of a timed shield.
var rescue_shield := 0.0
var shield := 0.0:
	set(value):
		shield = value
		rescue_shield = minf(rescue_shield, shield)
var shield_time := 0.0
var bonus_next_attack := 0.0
## Extra damage on the empowered attack, as a share of the target's missing health.
var bonus_missing_hp_ratio := 0.0

# Crowd control. A stunned unit can't move, attack or cast; a slowed unit
# moves `slow_pct` slower. Apply through apply_stun / apply_slow.
var stun_time := 0.0
var _slow_durations := {}
var slow_time := 0.0:
	set(value):
		slow_time = value
		if value <= 0.0:
			_slow_durations.clear()
var signal_marks := {}  ## Caster instance ID -> expiry in match time.
var slow_pct := 0.0
## Continuous proximity slows, keyed by caster so leaving one aura preserves other slows.
var proximity_slows := {}
## A silenced unit can move and attack but not cast. Apply through apply_silence.
var silence_time := 0.0
## Share (0-1) cut from the stuns, slows and silences this unit receives.
## Champions get it from items (Champion.recalculate_stats).
var tenacity := 0.0

# Haste: a timed move and attack speed boost. Apply through apply_haste.
var _hastes: Array[Dictionary] = []
var haste_time := 0.0:
	set(value):
		haste_time = value
		if value <= 0.0:
			_hastes.clear()
var haste_move_pct := 0.0
var haste_attack_pct := 0.0
## Seconds the current haste lasted when given, if it fades (Sprint Jets);
## 0 for a flat boost.
var haste_fade_total := 0.0

## Seconds left on the Overclock Sentinel's buff (Champion.grant_camp_buff
## holds its stats). Counted down here, cleared on death; online it rides on
## a status bit (StatusFx "overclocked").
var overclock_time := 0.0

# Jammed (Jammer spell): deals jam_dealt_cut less damage and takes
# jam_taken_pct more while jam_time lasts. Apply through apply_jam.
var jam_time := 0.0
var jam_dealt_cut := 0.0
var jam_taken_pct := 0.0
## Torque's Redline: seconds left of immunity to slows and roots.
var redline_time := 0.0
## Torque's Lug Wrench: stun to apply when this unit's drag ends, and who dragged it.
var wrench_stun := 0.0
var wrench_source: WeakRef
## Seconds of immunity to new stuns, slows and silences (System Purge).
var belay_time := 0.0
var hawser_lines := {}
var flyby_flight := {}
var hawser_landing := {}
var cc_immune_time := 0.0
## Match time until which this unit is revealed (Thermite Tag): the latest
## reveal on it from any team, for status visuals. Which teams see it is in
## reveal_team_until; set both through reveal_to.
var revealed_until := 0.0
## Per team: match time until which that team sees this unit through a reveal
## it made (in 3v3v3 the third team doesn't share it).
var reveal_team_until := [0.0, 0.0, 0.0]
## Match time until which a static cloud doesn't hide this unit: attacking or
## casting from one gives you away for CLOUD_EXPOSE seconds (core/vision.gd).
var cloud_exposed_until := 0.0
const CLOUD_EXPOSE := 1.0

## Safety Tether: while leash_time lasts, getting more than leash_range
## meters from leash_by snaps the line and stuns this unit for leash_stun.
var leash_by = null
var leash_time := 0.0
var leash_range := 6.0
var leash_stun := 0.0
var teleport_parity := false
# Knockback and pulls: the unit slides to knock_target and can't act until it
# arrives. Apply through knock_to.
var knocked := false
var hostile_knock := false
var _knock_target := Vector3.ZERO
var _knock_speed := 0.0

# Stasis (Stasis Projector, Hardlight Cocoon): the unit can't be targeted or
# damaged and can't act. Apply through enter_stasis.
var stasis_time := 0.0
## Burn (Thermite Tag, burn talents such as Shear's Spin Cut): damage per
## second, seconds left, who placed it and its damage type. Every unit can
## burn, so lane minions and jungle monsters take it too.
var burn_dps := 0.0
var burn_time := 0.0
## Match times until which a slow or stun on the unit is ice (chill), for StatusBody.
var chill_until := 0.0
var freeze_until := 0.0
var burn_source = null
## The ability or spell that placed the burn (DeathRecap).
var burn_from = null
var burn_damage_type := DMG_KINETIC
var _burn_tick := 0.0

# Guard (Interceptor Harness): while guard_time lasts, guard_share of the
# damage this unit takes goes to guard_by instead. Apply through set_guard.
var guard_by = null
var guard_share := 0.0
var guard_time := 0.0
## Bonus armor and energy resist from an ally's shield (Halo Field), while
## resist_bonus_time lasts.
var resist_bonus := 0.0
var resist_bonus_time := 0.0
## True while this unit is taking damage redirected to it, so two units
## guarding each other can't bounce it back and forth.
var _taking_redirect := false
## Split (Ansible's Quantum Pair, abilities/entangle.gd): while split_time
## lasts, split_share of the damage this unit takes goes to split_with. The
## Entangle node sets it on both ends, so the pair shares evenly.
var split_with = null
var split_share := 0.0
var split_time := 0.0
## Linked (Ansible's Paired): set on Ansible and her Linked ally while the
## link holds (refreshed a few times a second). Each sees link_sight meters farther.
var linked_time := 0.0
const LINK_SIGHT := 2.0
## Harmony (Cadence): attack and move speed from two different Cadence abilities.
var harmony_time := 0.0
## Orrery's Spin (on Orrery) and Cadence's Broadcast (on Cadence): shown online by
## status flags, so they live on the unit.
var orbit_spin_time := 0.0
var broadcast_time := 0.0

## Hunted (Binary Lock, PassiveData "pack_hunt"): `hunted_by`'s next attack on
## this unit deals bonus damage while hunted_time lasts.
var hunted_by = null
var hunted_time := 0.0
## Flock Mark (Corvid's passive): drones on this unit, whose they are, and how
## long they stay.
var flock_by = null
var flock_stacks := 0
var flock_time := 0.0
## Taunted (Parsec's Bulwark): must attack taunt_by and can't cast or move
## on its own while taunt_time lasts.
var drawn_fire_source = null
var drawn_fire_time := 0.0
var taunt_by = null
var taunt_time := 0.0
## Energy resist cut by a kit (apply_energy_cut).
var energy_cut_share := 0.0
var energy_cut_time := 0.0
## Frightened: runs from fright_from (or along fright_dir) and can't attack
## or cast while fright_time lasts.
var fright_time := 0.0
var fright_from := Vector3.ZERO
var fright_dir := Vector3.ZERO
## Share of extra damage it takes from everyone until the fright ends. Set it
## after apply_fright, which clears it.
var fright_frail := 0.0
## Asleep: stunned until sleep_time runs out or a hit wakes it. After waking it
## can't be put to sleep again until sleep_immune_until (match time).
var sleep_time := 0.0
var sleep_immune_until := 0.0
var _sleep_wake := Callable()
## Parry (Equinox): the next enemy Voyager hit while parry_time lasts is
## blocked and its source stunned for parry_stun.
var parry_time := 0.0
var parry_stun := 0.0
var parry_ability: AbilityData = null
## Guiding Link and the like: takes damage_cut less damage while it lasts.
var damage_cut := 0.0
var damage_cut_time := 0.0
## A passive's always-on damage cut, set every frame (Lagrange's Held Fast).
var passive_damage_cut := 0.0
## Scatter (Corvid): broken into a flock; untargetable, can't attack or cast.
var scatter_time := 0.0
## Seconds left on any stacking marks (abilities/stack_marks.gd, Sable) and
## on a magnetize charge (abilities/magnetize.gd, Ferrite). Shown through
## StatusFx.FLAGS2; the counts and owners live in the systems' metadata.
var marks_time := 0.0
var magnet_time := 0.0

## Sees stealthed units (wards) anywhere in its sight_radius (Survey Drone).
var true_sight := false
## A blinded unit reveals no fog until this runs out (Survey Drone on wards).
var blind_time := 0.0
## Sight capped (Nightfall, Dropout): until sight_cap_time runs out this unit
## sees at most sight_cap meters (see effective_sight). Fog shrinks around it.
var sight_cap := 0.0
var sight_cap_time := 0.0
## Rooted (Ballast Plating): can't walk, dash or blink until this match time,
## but can still attack and cast. Kept as a match time so a puppet can show
## it from one effect event without ticking it down.
var root_until := 0.0
## Airborne (knocked up, Anchor Drop): shown thrown into the air until this
## match time. The stun that comes with it does the stopping.
var airborne_until := 0.0
## Grounded (Crucible's zone): can't dash, blink or engage-dash until this
## runs out. Knockbacks and pulls still move it.
var grounded_time := 0.0
## Armor shred (Spall's Fracture): shred_stacks stacks of shred_pct_per each,
## cutting armor until shred_time runs out (stacks fall off together).
var shred_stacks := 0
var shred_max := 1               ## The full count of whoever shredded it last, for MarkFx.
var shred_pct_per := 0.0
var shred_time := 0.0
## Match time this unit last started a dash or blink (Crucible's Quench and
## Heat Sink punish it).
var last_dash_at := -100.0
## Marked (Vigil's Fixation): the champion that marked this unit, and how
## long the mark lasts.
var marked_by = null
var mark_time := 0.0
## Seconds left on a Fixation Brand (Starless item). Its own status, kept off
## marked_by so it never counts as Vigil's mark or replaces one; the item
## tracks its own target and bonus.
var brand_time := 0.0

## Seconds left during which this champion counts as having attacked an
## enemy champion. Nearby enemy minions and towers switch to it.
var call_for_help_time := 0.0

# Orders and attack state
var attack_target = null
var move_target = null           ## Vector3 or null.
var _attack_cooldown := 0.0
var _windup_left := -1.0

# Visuals
var team_color := Color.WHITE
var bar_width := 1.0
var bar_height_offset := 2.0
## Render priority the health bar starts at. Voyagers draw theirs (and their
## name plates) above every minion and monster bar, so a crowd of minions
## never cuts through a Voyager's name.
var bar_priority := 0
## Voyagers and their copies: a taller bar on a solid backing, marked off in
## steps of health (_mark_bar), so it reads at a glance in a fight.
var voyager_bar := false
## Extra size on this screen only (your own Voyager's bar).
var bar_grow := 1.0
var _bar_marks: MeshInstance3D
## The most health `_bar_marks` was drawn for.
var _marked_hp := -1.0
## Scales the overhead bar so it keeps a readable size when the camera is far.
var plate_scale := 1.0
## Voyagers and their copies: meters the bar and name are raised to clear
## another one's bar, where that is heading, and how far the name is faded in
## (PlateStack).
var plate_lift := 0.0
var plate_lift_target := 0.0
var plate_name := 1.0
var plate_name_on := true
## Copies only: 1 or -1 once PlateStack has seen it, a coin flip for whether its
## bar goes under or over the real one's when they stand together.
var plate_side := 0
var _bar_root: Node3D
var _bar_fill: MeshInstance3D
## The share of the bar `_bar_fill` last drew.
var _bar_ratio := -1.0
var _bar_fill_mat: StandardMaterial3D
## Walking round lane walls (see _route_aim).
const ROUTE_RECHECK := 0.75
## What the C++ kernel answers (WalkKernel.Result): it moved the unit, or the
## GDScript has to finish the job.
const NATIVE_DONE := 0
const NATIVE_HAND_BACK := 1
var _route_goal := Vector3.INF
var _route_point = null
var _route_age := 0.0
var _route_distance := INF
## A moving goal can cross the center line as a unit walks. Hold the
## chosen side while rounding the same connected set of footprints.
var _bypass_side := 0.0
var _bypass_from := Vector3.INF
var _bypass_version := -1
var _bypass_goal := Vector3.INF
var _bypass_radius := -1.0
var _bypass_group := PackedInt32Array()
var _blast_path := PackedVector2Array()
var _blast_index := 0
var _blast_wait := false
## Where the last step was heading, to tell a new order from a runner.
var _blast_goal := Vector3.INF
var _shield_fill: MeshInstance3D
## Voyagers and their copies: the health just lost, draining off the bar.
var _bar_drain: HealthDrain
var _drain_fill: MeshInstance3D
var _drain_mat: StandardMaterial3D
var _drain_frame := -1
var _owed_fill: MeshInstance3D
## Last spot (and radius) _push_out_of_rocks found clear of terrain.
var _rock_clear_at := Vector3.INF
var _clear_version := -1
var _rock_clear_radius := -1.0


func _ready() -> void:
	team_color = Game.team_color(team)
	Game.register(self)
	# The dedicated server never draws, so it builds no meshes or bars (code
	# that touches them checks for null, as champion models already do).
	if Game.presentation:
		_build_visual()
		_build_bar()
		# Minions and monsters standing in front of a Voyager hide it without
		# setting off the see-through-walls silhouette; only structures and
		# terrain do (see mark_xray_blocker).
		if not is_structure and not (self is Champion):
			mark_xray_blocker(self)


func _exit_tree() -> void:
	Game.unregister(self)


## The simulation runs every rendered frame (not on the fixed physics tick)
## so movement looks smooth on any monitor refresh rate.
func _process(delta: float) -> void:
	if is_structure and not puppet:
		targetable = prerequisites_cleared()
	if not Game.game_over and not puppet:
		var before := global_position
		var was_alive := alive
		_simulate(delta)
		# Landing from a dash, blink or knockback inside a rock, or past the
		# map's edge (Game.map_bounds; The Spire has no rocks): step back out.
		if alive and not is_structure and move_speed > 0.0 and not knocked and get("dashing") != true and get("carry") == null:
			_collide_with_units(delta)
			_push_out_of_rocks()
			if not Game.team_doors.is_empty():
				TeamDoors.stop(self)
		if not AirlockKit.doors.is_empty() and was_alive and alive:
			global_position = AirlockKit.clip(before, global_position)
	# Fog first: a unit the fog hides this frame skips its health bar. The
	# dedicated server draws neither. Out of view only Voyagers keep theirs current.
	if Game.presentation and _apply_fog() and (is_champion or not Offstage.away(global_position)):
		_update_bar()


func _simulate(delta: float) -> void:
	var stunned := is_stunned()
	if not _tick_status(delta):
		return
	if knocked:
		_tick_knock(delta)
		return
	if stunned or is_stunned():
		return
	if fright_time > 0.0:
		attack_target = null
		move_target = null
		if move_speed > 0.0 and not is_rooted():
			_run_frightened(delta)
		return
	if taunt_time > 0.0 and taunt_by != null:
		attack_target = taunt_by
		move_target = null
		_tick_combat(delta)
		return
	_think(delta)
	_tick_combat(delta)


func _tick_status(delta: float) -> bool:
	if not alive:
		return false
	if drawn_fire_time > 0.0:
		var grace_delta := delta
		if is_instance_valid(drawn_fire_source) and taunt_by == drawn_fire_source and taunt_by.alive:
			grace_delta = maxf(0.0, delta - taunt_time)
		drawn_fire_time = maxf(0.0, drawn_fire_time - grace_delta)
		if drawn_fire_time <= 0.0:
			drawn_fire_source = null
	if guard_time > 0.0:
		guard_time = maxf(0.0, guard_time - delta)
	if split_time > 0.0:
		split_time = maxf(0.0, split_time - delta)
	if linked_time > 0.0:
		linked_time = maxf(0.0, linked_time - delta)
	if harmony_time > 0.0:
		harmony_time = maxf(0.0, harmony_time - delta)
	if orbit_spin_time > 0.0:
		orbit_spin_time = maxf(0.0, orbit_spin_time - delta)
	if broadcast_time > 0.0:
		broadcast_time = maxf(0.0, broadcast_time - delta)
	if resist_bonus_time > 0.0:
		resist_bonus_time = maxf(0.0, resist_bonus_time - delta)
	if blind_time > 0.0:
		blind_time = maxf(0.0, blind_time - delta)
	if sight_cap_time > 0.0:
		sight_cap_time = maxf(0.0, sight_cap_time - delta)
	if shred_time > 0.0:
		shred_time = maxf(0.0, shred_time - delta)
		if shred_time <= 0.0:
			shred_stacks = 0
	if brand_time > 0.0:
		brand_time = maxf(0.0, brand_time - delta)
	if mark_time > 0.0:
		mark_time = maxf(0.0, mark_time - delta)
		if mark_time <= 0.0:
			marked_by = null
	if hunted_time > 0.0:
		hunted_time = maxf(0.0, hunted_time - delta)
		if hunted_time <= 0.0:
			hunted_by = null
	if flock_time > 0.0:
		flock_time = maxf(0.0, flock_time - delta)
		if flock_time <= 0.0:
			flock_stacks = 0
			flock_by = null
	if marks_time > 0.0:
		marks_time = maxf(0.0, marks_time - delta)
	if magnet_time > 0.0:
		magnet_time = maxf(0.0, magnet_time - delta)
	if damage_cut_time > 0.0:
		damage_cut_time = maxf(0.0, damage_cut_time - delta)
		if damage_cut_time <= 0.0:
			damage_cut = 0.0
	if parry_time > 0.0:
		parry_time = maxf(0.0, parry_time - delta)
	if taunt_time > 0.0:
		taunt_time = maxf(0.0, taunt_time - delta)
		if taunt_time <= 0.0 or taunt_by == null or not is_instance_valid(taunt_by) or not taunt_by.alive:
			taunt_time = 0.0
			taunt_by = null
	energy_cut_time = maxf(0.0, energy_cut_time - delta)
	if fright_time > 0.0:
		fright_time = maxf(0.0, fright_time - delta)
	if sleep_time > 0.0:
		sleep_time = maxf(0.0, sleep_time - delta)
		if sleep_time <= 0.0:
			_end_sleep()
	if scatter_time > 0.0:
		scatter_time = maxf(0.0, scatter_time - delta)
		if scatter_time <= 0.0:
			_end_scatter()
	# Champions tick their burn in Champion._simulate (next to their item
	# burn); every other unit ticks it here.
	if burn_time > 0.0 and not is_champion:
		_tick_burn(delta)
		if not alive:
			return false
	if stasis_time > 0.0:
		# Existing control expires, but shields stay frozen in stasis.
		if slow_time > 0.0:
			_tick_slows(delta)
		silence_time = maxf(0.0, silence_time - delta)
		jam_time = maxf(0.0, jam_time - delta)
		grounded_time = maxf(0.0, grounded_time - delta)
		stun_time = maxf(0.0, stun_time - delta)
		if leash_time > 0.0:
			leash_time = maxf(0.0, leash_time - delta)
			if leash_time <= 0.0:
				leash_by = null
		stasis_time = maxf(0.0, stasis_time - delta)
		if stasis_time <= 0.0:
			targetable = may_be_targeted()
		return false
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	call_for_help_time = maxf(0.0, call_for_help_time - delta)
	if shield_time > 0.0:
		shield_time -= delta
		if shield_time <= 0.0:
			var left := shield - rescue_shield
			shield = rescue_shield
			_on_shield_expired(left)
	if slow_time > 0.0:
		_tick_slows(delta)
	if silence_time > 0.0:
		silence_time = maxf(0.0, silence_time - delta)
	if haste_time > 0.0:
		_tick_hastes(delta)
	if overclock_time > 0.0:
		overclock_time = maxf(0.0, overclock_time - delta)
	if jam_time > 0.0:
		jam_time = maxf(0.0, jam_time - delta)
	if cc_immune_time > 0.0:
		cc_immune_time = maxf(0.0, cc_immune_time - delta)
	if leash_time > 0.0:
		_tick_leash(delta)
	if grounded_time > 0.0:
		grounded_time = maxf(0.0, grounded_time - delta)
	if stun_time > 0.0:
		stun_time = maxf(0.0, stun_time - delta)
	return true


## Instant travel has no intervening walk frames.
## Unit collision: steps out of units it overlaps. Off by default; minions
## and Voyagers use it (see Minion._collide_with_units).
func _collide_with_units(_delta: float) -> void:
	pass


func teleport_to(at: Vector3) -> void:
	var dest := Game.push_out_of_rocks(at, radius, global_position)
	global_position = AirlockKit.clip(global_position, dest) if alive else dest
	teleport_parity = not teleport_parity


## Steps out of any rock or lane wall this unit stands in. Terrain never
## changes during a match, so a spot that was already clear (same position,
## same radius) is clear again and skips the check: most units stand still
## while they fight.
func _push_out_of_rocks() -> void:
	var p := global_position
	if p == _rock_clear_at and radius == _rock_clear_radius and _clear_version == Game.walk_obstacle_version:
		return
	var walk = Game.walk_kernel()
	if walk != null and not (self is Champion):
		walk.settle(self, radius)
		return
	var out := Game.push_out_of_rocks(p, radius)
	if out == p:
		_rock_clear_at = p
		_rock_clear_radius = radius
		_clear_version = Game.walk_obstacle_version
	else:
		global_position = out
		if self is Champion:
			(self as Champion).exclude_model_displacement(out - p)


## Remembers that champion `src` just fought over this champion (damage, crowd
## control, a heal or a shield), for assist gold. Only champions keep marks.
func note_assist(src) -> void:
	if not is_champion or src == null or src == self or not is_instance_valid(src) or not src.is_champion:
		return
	assist_marks[src] = Game.match_time
	if assist_marks.size() > 12:
		var cutoff := Game.match_time - 60.0
		for k in assist_marks.keys():
			if not is_instance_valid(k) or assist_marks[k] < cutoff:
				assist_marks.erase(k)


## Records that `src` just stunned or slowed this unit for `duration`.
func mark_cc(src, duration: float, was_stun: bool) -> void:
	if StatusBody.is_cold(src):
		chill(duration, was_stun)
	if not alive or in_stasis() or cc_immune_time > 0.0 or not is_proc_target() or src == null or duration <= 0.0:
		return
	if is_instance_valid(src) and src.team != team:
		note_assist(src)
		MatchStats.record_cc(src, self, duration)
	cc_by = src
	cc_until = Game.match_time + duration + 0.25
	cc_was_stun = was_stun
	# Razorwire Plating: the stunner's item wounds a stunned Voyager.
	if was_stun and is_champion and is_instance_valid(src) and src.team != team and src.get("inventory") != null:
		src.inventory.on_stunned_enemy(self)
	# Gravlock Bulwark: the slower's item grounds a slowed enemy.
	if is_instance_valid(src) and src.team != team and src.get("inventory") != null:
		src.inventory.on_cc_applied(self)
	# Bastion Field (relic): crowd-controlling an enemy Voyager shields up nearby allies.
	if is_instance_valid(src) and src.get("is_champion") == true:
		Relics.on_cc(src, self)
		if is_champion and src.team != team:
			ScrapPlating.on_cc(src, self)


## True once the structures in front of this one are down (see `prerequisite`).
func prerequisites_cleared() -> bool:
	if prerequisite == null:
		return true
	if prerequisite is Array:
		if prerequisite.is_empty():
			return true
		var down := 0
		for u in prerequisite:
			if u == null or not is_instance_valid(u) or not u.alive:
				down += 1
		return down > 0 if prerequisite_any else down == prerequisite.size()
	return not is_instance_valid(prerequisite) or not prerequisite.alive


## Subclasses pick targets and destinations here.
func _think(_delta: float) -> void:
	pass


# ---------------------------------------------------------------- combat

func in_attack_range(t) -> bool:
	return not AirlockKit.blocked(self, t) and Game.flat_dist(global_position, t.global_position) <= attack_range + attack_reach_bonus() + radius + t.radius


## Extra attack reach right now, on top of attack_range (Champion: an
## empowered attack with empower_range_pct).
func attack_reach_bonus() -> float:
	return 0.0


## Damage `amount` of type `kind` from this unit would deal to `t` after
## `t`'s armor (kinetic) or energy resist (energy), minus this unit's
## penetration for that type. True damage is not reduced.
func damage_after_resist(amount: float, t, kind: int = DMG_KINETIC, hit_pen := 0.0) -> float:
	match kind:
		DMG_ENERGY:
			return Unit.mitigate(amount, t.energy_resist * (1.0 - t.energy_cut()) + t.bonus_resist(), energy_pen, flat_energy_pen)
		DMG_TRUE:
			return amount
	return Unit.mitigate(amount * ItemPassivesA.seam_mult(self, t), t.armor * (1.0 - t.armor_shred()) + t.bonus_resist(), minf(1.0, armor_pen + hit_pen), flat_armor_pen)


## `amount` after a resist (armor or energy resist) of `resist`: first `pen`
## (0-1) of it is ignored, then `flat` more points. The resist left never goes
## below 0, so pen can't make a target take extra damage.
static func mitigate(amount: float, resist: float, pen: float = 0.0, flat: float = 0.0) -> float:
	return amount * 100.0 / (100.0 + maxf(0.0, resist * (1.0 - pen) - flat))


static func resolve_damage_type(damage_type: String, ad_ratio: float, ap_ratio: float) -> int:
	if damage_type == "auto":
		return DMG_ENERGY if ap_ratio > ad_ratio else DMG_KINETIC
	return damage_type_from(damage_type)


## DMG_KINETIC, DMG_ENERGY or DMG_TRUE for a data name ("kinetic", "energy",
## "true"). Anything else counts as kinetic.
static func damage_type_from(type_name: String) -> int:
	var i := DAMAGE_TYPE_NAMES.find(type_name.to_lower())
	return i if i >= 0 else DMG_KINETIC


## Cancels an attack that is still winding up. The attack can restart at once.
func cancel_attack() -> void:
	if _windup_left >= 0.0:
		_windup_left = -1.0
		_attack_cooldown = 0.0


func is_winding_up() -> bool:
	return _windup_left >= 0.0


func _tick_combat(delta: float) -> void:
	if scatter_time > 0.0:
		# Scattered: no attacks, but move orders still steer the flock (the
		# move_target step below), so Scatter's haste can carry Corvid away.
		attack_target = null
		_windup_left = -1.0
	if attack_target != null and (not is_instance_valid(attack_target) or not attack_target.alive or not attack_target.targetable or not Game.can_see(team, attack_target)):
		attack_target = null
	if attack_target == null:
		cancel_attack()

	if _windup_left >= 0.0:
		_windup_left -= delta
		if _windup_left <= 0.0:
			_windup_left = -1.0
			_release_attack(attack_target)
		return

	if attack_target != null:
		if in_attack_range(attack_target):
			face_point(attack_target.global_position)
			if _attack_cooldown <= 0.0 and attack_ready(attack_target):
				var period := 1.0 / current_attack_speed()
				_windup_left = period * windup_fraction
				_attack_cooldown = period
			return
		elif move_speed > 0.0:
			_move_toward(attack_target.global_position, delta)
			return
		else:
			attack_target = null

	if move_target != null:
		if Game.flat_dist(global_position, move_target) < 0.08:
			move_target = null
		else:
			_move_toward(move_target, delta)


func _attack_damage_against(_t) -> float:
	return attack_damage


## False holds the next attack while this unit stays in range (a kit that is
## reloading).
func attack_ready(_t) -> bool:
	return true


## Adds extra keys to an attack's "attack" event (towers: their ramp stage).
func _attack_info(_t, _info: Dictionary) -> void:
	pass


## Dresses an attack's projectile before it flies (towers: ramp and splash).
func _setup_projectile(_p) -> void:
	pass


## Set just before _release_attack: this attack lands at once, with no
## projectile (Tachyon's Pre-fire); and echoes, [share, delay, AbilityData]
## each, hit the target again `delay` seconds after it lands for `share` of
## its damage (Echo Round, Causality Loop). Both clear once the attack fires.
var instant_attack := false
var attack_echoes: Array = []


## Some effects explicitly allow wards and structures. A shelter shell only takes damage.
func is_proc_target(include_wards_and_structures := false) -> bool:
	return not self is ShelterDome and (include_wards_and_structures or (not is_structure and not is_ward))


func _release_attack(t) -> void:
	var instant := instant_attack
	instant_attack = false
	var echoes := attack_echoes
	attack_echoes = []
	var dmg := _attack_damage_against(t) + bonus_next_attack
	if bonus_next_attack > 0.0 and bonus_missing_hp_ratio > 0.0:
		dmg += bonus_missing_hp_ratio * maxf(0.0, t.max_hp - t.hp)
	# The whole attack crits, empowered bonus included. Rolled now so a
	# projectile lands exactly what was rolled.
	var crit := Crits.roll_attack(self, t)
	var forced := _forced_crit_mult(t)
	if forced > 0.0:
		crit = true
		dmg *= maxf(forced, Crits.attack_mult_on(self, t))
	elif crit:
		dmg *= Crits.attack_mult_on(self, t)
	var empowered := bonus_next_attack > 0.0
	bonus_next_attack = 0.0
	bonus_missing_hp_ratio = 0.0
	_deliver_attack(t, dmg, instant, echoes, empowered, crit)


## A guaranteed crit for this attack (its multiplier, spent), or 0 for none
## (Stowaway's Free Ride).
func _forced_crit_mult(_t) -> float:
	return 0.0


func _deliver_attack(t, dmg: float, instant: bool, echoes: Array, empowered: bool, crit: bool) -> void:
	var attack_info := {"target": t, "ranged": projectile_speed > 0.0, "empowered": empowered, "crit": crit, "instant": instant}
	_attack_info(t, attack_info)
	Game.emit_fx("attack", self, null, attack_info)
	expose_from_cloud()
	var lost := KitZone.attack_lost(self, t)
	if lost and self is Champion:
		(self as Champion).discard_lost_attack(projectile_speed <= 0.0 or instant)
	if lost and (projectile_speed <= 0.0 or instant):
		return
	if projectile_speed <= 0.0 or instant:
		var was_source = Unit.pending_source
		Unit.pending_source = "attack"
		Unit.pending_crit = Crits.ATTACK if crit else Crits.NONE
		var can_parry: bool = t.can_parry_hit(self)
		var dealt: float = ItemPassivesA.attack_hit(self, t, dmg, attack_damage_type)
		Unit.pending_crit = Crits.NONE
		if can_parry and t.parry_time <= 0.0:
			Unit.pending_source = was_source
			if self is Champion:
				(self as Champion)._discard_parried_attack()
			return
		_on_attack_landed(t, dealt)
		Unit.pending_source = was_source
		spawn_echoes(t, dmg, echoes)
	else:
		var p := Projectile.new()
		p.setup(self, t, dmg, projectile_speed, team_color)
		p.damage_type = attack_damage_type
		p.crit = crit
		p.echoes = echoes
		_setup_projectile(p)
		p.lost = lost
		Game.world.add_child(p)
		p.global_position = global_position + Vector3(0, projectile_origin_height, 0)


## An attack that dealt `dmg` (before resists) to `t` just landed: each echo
## ([share, delay, AbilityData]) hits it again later (a DelayedStrike).
func spawn_echoes(t, dmg: float, echoes: Array) -> void:
	if echoes.is_empty() or t == null or not is_instance_valid(t) or not t.alive:
		return
	for e in echoes:
		var strike := DelayedStrike.new()
		strike.setup_unit(self, t, dmg * float(e[0]), attack_damage_type, float(e[1]), e[2])
		Game.world.add_child(strike)
		strike.global_position = Vector3(t.global_position.x, 0.0, t.global_position.z)


## Burn: `total` damage of type `kind` (kinetic unless given) over
## `duration` seconds from `src`, dealt in half-second ticks. A new burn
## replaces the old one. Structures don't burn.
func apply_burn(total: float, duration: float, src, kind: int = DMG_KINETIC, from = null) -> void:
	if AirlockKit.blocked(src, self):
		return
	if not alive or duration <= 0.0 or is_structure:
		return
	burn_dps = total / duration
	burn_time = duration
	burn_source = src
	burn_from = from
	burn_damage_type = kind
	_burn_tick = 0.0


func _tick_burn(delta: float) -> void:
	var step := minf(delta, burn_time)
	burn_time = maxf(0.0, burn_time - delta)
	_burn_tick += step
	if _burn_tick >= 0.5 or burn_time <= 0.0:
		var src = burn_source if (burn_source != null and is_instance_valid(burn_source)) else null
		var amount := burn_dps * _burn_tick
		_burn_tick = 0.0
		var was_source = Unit.pending_source
		Unit.pending_source = "dot"
		var old_origin = AirlockKit.effect_origin
		AirlockKit.effect_origin = global_position
		take_damage_as(burn_from, amount, src, burn_damage_type)
		AirlockKit.effect_origin = old_origin
		Unit.pending_source = was_source


func _modified_damage(amount: float, src) -> float:
	if has_meta("cracked_pct") and is_instance_valid(Game.synergies) and Game.synergies.has_mark(self, "cracked"):
		amount *= 1.0 + float(get_meta("cracked_pct")) / 100.0
	if has_meta("one_sky_pct") and is_instance_valid(Game.synergies) and Game.synergies.has_mark(self, "one_sky"):
		amount *= 1.0 + float(get_meta("one_sky_pct")) / 100.0
	if AirlockKit.belongs(src) and is_champion and src.team != team:
		amount *= AirlockKit.damage_mult(src, self)
	if belay_time > 0.0:
		amount *= 0.8
	if fright_time > 0.0:
		amount *= 1.0 + fright_frail
	if src != null and not _taking_redirect:
		amount *= src.outgoing_damage_mult(self)
	# Jammer: a jammed source deals less, a jammed target takes more.
	# (A guard's redirected share was already cut once.)
	if src != null and src.jam_time > 0.0 and not _taking_redirect:
		amount *= 1.0 - src.jam_dealt_cut
	if jam_time > 0.0:
		amount *= 1.0 + jam_taken_pct
	if not ShelterDome.active.is_empty():
		amount *= 1.0 - ShelterDome.protection(self)
	if damage_cut_time > 0.0:
		amount *= 1.0 - damage_cut
	if passive_damage_cut > 0.0:
		amount *= 1.0 - passive_damage_cut
	return amount


func can_parry_hit(src) -> bool:
	return parry_time > 0.0 and src != null and src.team != team and (src.is_champion or src.is_pet) and not _taking_redirect


func _guard_active() -> bool:
	return guard_time > 0.0 and not _taking_redirect and guard_by != null and is_instance_valid(guard_by) \
			and guard_by != self and guard_by.alive and not guard_by.in_stasis()


func _split_active() -> bool:
	return split_time > 0.0 and not _taking_redirect and split_with != null and is_instance_valid(split_with) \
			and split_with != self and split_with.alive and not split_with.in_stasis()


## Current damage to this unit before shields, without applying combat effects.
func preview_damage(amount: float, src: Unit, kind: int) -> float:
	if not alive or in_stasis() or can_parry_hit(src):
		return 0.0
	if has_meta("riveted_multiplier") and is_instance_valid(Game.synergies) and Game.synergies.has_mark(self, "riveted"):
		amount *= float(get_meta("riveted_multiplier"))
	amount = _modified_damage(amount, src) * _incoming_kind_mult(kind)
	if _guard_active():
		amount *= 1.0 - guard_share
	if _split_active():
		amount *= 1.0 - split_share
	return src.damage_after_resist(amount, self, kind)


## take_damage, naming what the hit came from for the Death Recap: an
## AbilityData, PassiveData, ItemData, RelicData or SpellData, or a String (see
## DeathRecap). It changes nothing about the damage.
func take_damage_as(from, amount: float, source, kind: int = DMG_KINETIC) -> float:
	var was = Unit.hit_from
	Unit.hit_from = from
	var dealt := take_damage(amount, source, kind)
	Unit.hit_from = was
	return dealt


## Applies damage of type `kind` (DMG_KINETIC, DMG_ENERGY or DMG_TRUE) and
## returns how much landed after armor or energy resist (shields included).
## The source's penetration counts, and the source is told about the hit.
func take_damage(amount: float, source, kind: int = DMG_KINETIC) -> float:
	if not alive or in_stasis() or AirlockKit.blocked(source, self):
		return 0.0
	var crit_kind := Unit.pending_crit
	var src = source if (source != null and is_instance_valid(source)) else null
	if not (pending_source is String and pending_source in ["dot", "item_dot", "reflect"]) and can_parry_hit(src):
		# Parried: the hit is blocked and its source stunned.
		parry_time = 0.0
		src.apply_stun(parry_stun)
		src.mark_cc(self, parry_stun, true)
		Game.emit_fx("parried", self, src.global_position, {"source": self, "ability": parry_ability})
		return 0.0
	if has_meta("riveted_multiplier") and is_instance_valid(Game.synergies) and Game.synergies.has_mark(self, "riveted"):
		amount *= float(get_meta("riveted_multiplier"))
	amount = _modified_damage(amount, src) * _incoming_kind_mult(kind)
	if not _taking_redirect:
		amount *= ReactorPage.damage_dealt_mult(src, self, amount, kind, pending_source is AbilityData,
			pending_source is String and pending_source == "attack")
	amount *= ReactorPage.damage_taken_mult(self, src, amount, kind)
	if _guard_active():
		var moved := amount * guard_share
		amount -= moved
		guard_by._taking_redirect = true
		guard_by.take_damage(moved, source, kind)
		guard_by._taking_redirect = false
	if _split_active():
		# Quantum Pair: the other end takes its share (after its own resists).
		var shared := amount * split_share
		amount -= shared
		split_with._taking_redirect = true
		split_with.take_damage(shared, source, kind)
		split_with._taking_redirect = false
	var dmg: float
	if src != null:
		dmg = src.damage_after_resist(amount, self, kind, ItemPassivesA.hit_pen(src, self, _taking_redirect))
	elif kind == DMG_TRUE:
		dmg = amount
	else:
		dmg = Unit.mitigate(amount, (energy_resist * (1.0 - energy_cut()) if kind == DMG_ENERGY else armor) + bonus_resist())
	if drawn_fire_time > 0.0 and is_instance_valid(drawn_fire_source) and src is Champion and src != drawn_fire_source and src.team == drawn_fire_source.team:
		# A Truss construct credits its maker, even when the maker is elsewhere.
		if not (pending_source is AbilityData and TrussKit.handles(pending_source.kind)):
			dmg *= 1.0 + drawn_fire_source.data.passive.amount
	if self is Champion and self.red_light_time > 0.0:
		var prevented: float = dmg * self.abilities.W.damage_cut_pct
		self.red_light_absorbed += prevented
		dmg -= prevented
	dmg = ItemPassivesC.incoming(self, src, dmg)
	if Game.practice != null and self == Game.practice.player and Game.practice.invulnerable: dmg = 0.0
	var dealt := dmg
	var typed_before := _kind_shield(kind)
	var shield_before := shield
	if (is_structure or is_monster) and dealt > 0.0:
		var hitter = TeamSystems._gate_actor(src) if self is RelayBeast or self is SalvageHauler or self is SalvageDrone else src
		if is_instance_valid(hitter) and hitter.is_champion:
			stat_hitters[hitter] = Game.match_time
	# Spend damage in shield points across all layers, then convert the remainder back for HP.
	var shield_mult := ItemPassivesA.shield_mult(src, kind) if shield > 0.0 or typed_before > 0.0 or has_meta("oort_shards") else 1.0
	dmg *= shield_mult
	var shard_loss := 0.0
	if has_meta("oort_shards"):
		var after_shards := LoreBondsB.absorb_shards(self, dmg)
		shard_loss = dmg - after_shards
		dmg = after_shards
	dmg = _absorb_kind_shield(dmg, kind)
	if shield > 0.0:
		# Fracture Line (Roche): after parries and resists, the part of the hit
		# a shield absorbs deals double to it.
		var ps = Unit.pending_source
		var mult := 2.0 if (ps is AbilityData and ps.shield_double) else 1.0
		var absorbed := minf(shield, dmg * mult)
		shield -= absorbed
		dmg -= absorbed / mult
		LoreBondsA.blocked(self, src, absorbed, absorbed / (mult * shield_mult))
		if self is Champion and self.kit != null:
			self.kit.shield_took(absorbed)
	dmg /= shield_mult
	if pending_source is AbilityData and pending_source.kind == "controlled_demolition" and (self is Tower or self is LaneGate or self is CoreStructure) and src is Champion and not SapperKit.minion_near(src, self):
		dmg = minf(dmg, maxf(0, hp - 1.0))
	# Report the shield points actually removed and the non-overkill health damage.
	var shield_loss := shard_loss + (typed_before - _kind_shield(kind)) + (shield_before - shield)
	var reported := shield_loss + minf(dmg, maxf(0.0, hp))
	MatchStats.record_damage(src, self, reported, maxf(0.0, amount - dealt), kind)
	if is_champion and self is Champion:
		self.recap.note(src, self, reported, kind, Unit.hit_from)
	if not _taking_redirect:
		# Named once: hits this one sets off (thorns, reflects) are their own.
		Unit.hit_from = null
	if reported > 0.0 and is_instance_valid(Game.synergies):
		Game.synergies.on_damage_dealt(src, self, reported)
	hp -= dmg
	Game.emit_fx("hit", self, null, {"source": src, "amount": reported, "damage_type": kind, "shield_broke": shield_before > 0.0 and shield <= 0.0, "crit": crit_kind})
	if crit_kind != Crits.NONE and not _taking_redirect:
		MatchStats.record_crit(src, crit_kind)
		Game.emit_fx("crit", self, null, {"source": src, "amount": reported, "crit": crit_kind})
	if is_champion and source != null and is_instance_valid(source) and (source.is_champion or source.is_pet) and source.team != team:
		source.call_for_help_time = 2.0
		if dealt > 0.0:
			note_assist(source.owner_champ if source.is_pet else source)
	elif is_champion and dealt > 0.0 and source is Decoy and is_instance_valid(source) and source.team != team \
			and source.maker != null and is_instance_valid(source.maker):
		# A Mirage decoy's hits earn Mirage the assist.
		note_assist(source.maker)
	_on_damaged(dmg, source)
	if src != null:
		src._on_damage_dealt(self, dealt, kind)
	_after_hit(dealt, src, kind)
	if hp <= 0.0 and alive and _on_lethal(source):
		# Saved (Mirage's Shimmer): it stays at 1 health.
		hp = maxf(hp, 1.0)
	if hp <= 0.0:
		hp = 0.0
		die(source)
		return dealt
	# Last, so a killing hit is its own kill and not the wake-up bonus's.
	if sleep_time > 0.0 and dealt > 0.0 and src != null and not (Unit.pending_source is String and Unit.pending_source in ["dot", "item_dot"]):
		_woken_by(src)
	return dealt


## Multiplier on incoming damage of type `kind` before resists (Champion:
## item cuts such as Slipguard Blade's). Overridden.
func _incoming_kind_mult(_kind: int) -> float:
	return 1.0


## What is left of `dmg` (after resists) of type `kind` once a shield that
## blocks only that type has taken its part (Champion: Dielectric Scope).
## Overridden.
func _absorb_kind_shield(dmg: float, _kind: int) -> float:
	return dmg


## Amount of a shield that blocks only `kind` damage (Champion:
## Dielectric Scope). Overridden.
func _kind_shield(_kind: int) -> float:
	return 0.0


## After every hit that landed (Albedo reflects energy damage). Overridden.
func _after_hit(_dealt: float, _src, _kind: int) -> void:
	pass


## A hit is about to kill this unit. Return true to keep it alive at 1
## health (Champion: an allied Mirage's Shimmer). Overridden.
func _on_lethal(_killer) -> bool:
	return false


## Raises this unit's shield to at least `amount` for at least `duration`
## seconds (shields don't stack; the bigger one wins). `source`, a champion,
## gets credit for the gain in its post-game shielding.
func grant_shield(amount: float, duration: float, source = null, additive := false) -> void:
	if AirlockKit.blocked(source, self):
		return
	amount = LoreBondsA.crew_support(source, self, amount) * ReactorPage.heal_received_mult(self, source)
	var mult := shield_gain_mult()
	if mult < 1.0:
		var cut_amount := amount * mult
		# Shields don't stack, so only the part that would have raised the
		# shield counts as stopped (a small shield on a big one stops nothing).
		_note_cut(maxf(0.0, amount - shield) - maxf(0.0, cut_amount - shield), true)
		amount = cut_amount
		if amount <= 0.0:
			return
	var before := shield
	LoreBondsA.granted_shield(self, source, Unit.pending_source, before, amount, duration, additive)
	shield = shield + amount if additive else maxf(shield, amount)
	shield_time = maxf(shield_time, duration)
	MatchStats.record_shield(source, self, shield - before)
	if shield - before > 0.0:
		Game.emit_fx("shield_gain", self, null, {"source": source, "amount": shield - before})
		if linked_time > 0.0:
			# Paired: Ansible's Linked ally gets a share of her shields.
			CrewPassives.echo(self, shield - before, "shield")
	if source != null and is_instance_valid(source) and source.team == team and source.has_method("on_support_or_damage"):
		source.on_support_or_damage(self)


## Adds `amount` on top of the current shield (the stacking shields: Blink's
## shell, Hull Plating, debris, Debris Field and Paired payouts), up to `cap`
## in all. Shield cuts and the shield lock apply, and the cutter hears about
## what they stopped. At the cap the shield just lasts longer; a cut that
## leaves nothing doesn't refresh it. Returns the shield actually added.
func add_shield(amount: float, duration: float, source = null, cap := INF, show := true) -> float:
	if amount <= 0.0 or not alive or AirlockKit.blocked(source, self):
		return 0.0
	amount = LoreBondsA.crew_support(source, self, amount) * ReactorPage.heal_received_mult(self, source)
	var mult := shield_gain_mult()
	var room := maxf(0.0, cap - shield)
	if room <= 0.0:
		if mult > 0.0:
			shield_time = maxf(shield_time, duration)
		return 0.0
	var raw := minf(amount, room)
	var gained := minf(amount * mult, room)
	if gained < raw:
		_note_cut(raw - gained, true)
	if gained <= 0.0:
		return 0.0
	shield += gained
	shield_time = maxf(shield_time, duration)
	MatchStats.record_shield(source, self, gained)
	if show:
		Game.emit_fx("shield_gain", self, null, {"source": source, "amount": gained})
	if linked_time > 0.0 and not _echoing:
		# Paired: Ansible's Linked ally gets a share, as with grant_shield.
		# The guard stops two paired Voyagers echoing back and forth.
		_echoing = true
		CrewPassives.echo(self, gained, "shield")
		_echoing = false
	if source != null and is_instance_valid(source) and source.team == team and source.has_method("on_support_or_damage"):
		source.on_support_or_damage(self)
	return gained


static var _echoing := false


func _on_damaged(_amount: float, _source) -> void:
	pass


## Share of a shield gain that lands (Champion: kit shield cuts). Overridden.
func shield_gain_mult() -> float:
	return 1.0


## Hears about healing or shield a cut prevented (Champion). Overridden.
func _note_cut(_prevented: float, _shield_gain: bool) -> void:
	pass


## Damage this unit deals to `target` is multiplied by this (champion
## passives such as Perihelion's and Orbit Lock; see DuelKits).
func outgoing_damage_mult(_target) -> float:
	return 1.0


## Taunts this unit for `duration` seconds: it must attack `src`.
func apply_taunt(src, duration: float) -> void:
	if AirlockKit.blocked(src, self):
		return
	if not alive or in_stasis() or is_structure or is_ward or duration <= 0.0 or cc_immune_time > 0.0 or src == null:
		return
	if self is Champion:
		(self as Champion).cancel_recall()
		if (self as Champion).is_beam_channeling():
			(self as Champion).end_beam_channel()
	taunt_by = src
	taunt_time = maxf(taunt_time, cc_duration(duration))
	if self is Champion:
		(self as Champion)._kit_controlled("taunt")
	cancel_attack()
	mark_cc(src, taunt_time, true)
	if KlaxonKit.owns(src):
		LoreBondsV.taunted(src, self)


## Frightens this unit for `duration` seconds: it runs away from `src`, or
## along `dir` when one is given, and can't attack or cast. Damage doesn't end
## it. True when it took hold.
func apply_fright(src, duration: float, dir := Vector3.ZERO) -> bool:
	if AirlockKit.blocked(src, self) or src == null:
		return false
	if not alive or in_stasis() or is_structure or is_ward or duration <= 0.0 or cc_immune_time > 0.0 or move_speed <= 0.0:
		return false
	if self is Champion and (self as Champion).moved_by_others():
		return false
	fright_from = src.global_position
	fright_dir = Vector3(dir.x, 0.0, dir.z).normalized() if not dir.is_zero_approx() else Vector3.ZERO
	fright_time = maxf(fright_time, cc_duration(duration))
	fright_frail = 0.0
	cancel_attack()
	_on_fright()
	mark_cc(src, fright_time, true)
	Game.emit_fx("frightened", self, null, {"source": src, "dur": fright_time})
	return true


func is_frightened() -> bool:
	return fright_time > 0.0


func _on_fright() -> void:
	pass


## One frame of running away. It stops at a fountain's edge and at walls.
func _run_frightened(delta: float) -> void:
	var away := fright_dir
	if away == Vector3.ZERO:
		away = global_position - fright_from
		away.y = 0.0
		away = away.normalized() if away.length() > 0.05 else Vector3(sin(rotation.y), 0.0, cos(rotation.y))
	var before := global_position
	_move_toward(Game.clamp_to_map(global_position + away * 3.0), delta)
	if self is Champion and Champion.on_enemy_pad(team, global_position):
		global_position = before


## Puts this unit to sleep for `duration` seconds. The next hit wakes it
## (damage over time doesn't) and calls `on_wake` with (unit, source), after
## that hit's own damage. True when it took hold.
func apply_sleep(src, duration: float, on_wake := Callable()) -> bool:
	if AirlockKit.blocked(src, self) or src == null:
		return false
	if not alive or in_stasis() or is_structure or is_ward or duration <= 0.0 or cc_immune_time > 0.0 or Game.match_time < sleep_immune_until:
		return false
	sleep_time = maxf(sleep_time, cc_duration(duration))
	_sleep_wake = on_wake
	cancel_attack()
	_on_stunned()
	mark_cc(src, sleep_time, true)
	Game.emit_fx("asleep", self, null, {"source": src, "dur": sleep_time})
	return true


## False while something else still hides it from being aimed at (Champion).
func may_be_targeted() -> bool:
	return true


func is_asleep() -> bool:
	return sleep_time > 0.0


## Seconds after waking in which nothing puts a unit to sleep again.
const SLEEP_REST := 4.0

func _end_sleep() -> void:
	sleep_time = 0.0
	_sleep_wake = Callable()
	sleep_immune_until = Game.match_time + SLEEP_REST


## A hit landed on a sleeping unit.
func _woken_by(src) -> void:
	var then := _sleep_wake
	_end_sleep()
	Game.emit_fx("woken", self, null, {"source": src})
	if then.is_valid():
		then.call(self, src)


func is_taunted() -> bool:
	return taunt_time > 0.0 and taunt_by != null and is_instance_valid(taunt_by)


## Damage reduction for `duration` seconds (the stronger cut wins).
func apply_damage_cut(pct: float, duration: float) -> void:
	if AirlockKit.blocked(null, self):
		return
	if not alive or duration <= 0.0:
		return
	damage_cut = maxf(pct, damage_cut if damage_cut_time > 0.0 else 0.0)
	damage_cut_time = maxf(damage_cut_time, duration)


## Scatter: breaks into a flock for `duration` seconds (untargetable, can't
## attack or cast).
func start_scatter(duration: float) -> void:
	if not alive or duration <= 0.0:
		return
	scatter_time = duration
	targetable = false
	cancel_attack()
	attack_target = null


func _end_scatter() -> void:
	if alive and stasis_time <= 0.0:
		targetable = may_be_targeted()


# --------------------------------------------------------- crowd control

func in_stasis() -> bool:
	return stasis_time > 0.0


## Freezes the unit for `duration` seconds: untargetable, immune to damage
## and crowd control, unable to move, attack or cast. Effects already on it
## keep running out.
func enter_stasis(duration: float) -> void:
	if self is Champion and (not (self as Champion).pad_flight.is_empty() or (self as Champion)._swallowed()):
		return
	if not alive or is_structure or duration <= 0.0:
		return
	stasis_time = maxf(stasis_time, duration)
	targetable = false
	cancel_attack()
	attack_target = null
	move_target = null
	knocked = false
	_on_stasis()


func _on_stasis() -> void:
	pass


## For `duration` seconds, `share` (0-1) of the damage this unit takes goes
## to `guardian` instead (after the guardian's own armor or energy resist).
func set_guard(guardian, share: float, duration: float) -> void:
	if not alive or guardian == null or guardian == self or duration <= 0.0:
		return
	guard_by = guardian
	guard_share = clampf(share, 0.0, 1.0)
	guard_time = duration


func is_guarded() -> bool:
	return guard_time > 0.0 and guard_by != null and is_instance_valid(guard_by) and guard_by.alive


## Attacking or casting: a static cloud stops hiding this unit for a moment.
func expose_from_cloud() -> void:
	cloud_exposed_until = Game.match_time + CLOUD_EXPOSE


## Shows this unit to `team` (and only it) for `seconds`.
func reveal_to(team: int, seconds: float) -> void:
	if seconds <= 0.0:
		return
	var until := Game.match_time + seconds
	revealed_until = maxf(revealed_until, until)
	if team >= 0 and team < reveal_team_until.size():
		reveal_team_until[team] = maxf(reveal_team_until[team], until)


## True while a reveal shows this unit to `team`. Clearing revealed_until
## ends every reveal at once.
func is_revealed_to(team: int) -> bool:
	return revealed_until > Game.match_time and team >= 0 and team < reveal_team_until.size() \
			and reveal_team_until[team] > Game.match_time


## True if this unit reveals the fog around it right now.
func reveals_fog() -> bool:
	return sight_radius > 0.0 and blind_time <= 0.0


## `duration` shortened by this unit's tenacity.
func cc_duration(duration: float) -> float:
	return duration * (1.0 - clampf(tenacity, 0.0, 0.9))


## How far this unit sees right now: sight_radius, or less while sight capped.
func effective_sight() -> float:
	var base := sight_radius
	if sight_cap_time > 0.0:
		return minf(base, sight_cap)
	if linked_time > 0.0 and sight_radius > 0.0:
		base += LINK_SIGHT
	return base


## Caps this unit's sight at `radius` meters for `duration` seconds. The
## tighter cap wins while both last; a longer one keeps the time.
func apply_sight_cap(radius: float, duration: float) -> void:
	if AirlockKit.blocked(null, self):
		return
	if not alive or in_stasis() or is_structure or duration <= 0.0 or cc_immune_time > 0.0:
		return
	sight_cap = minf(radius, sight_cap) if sight_cap_time > 0.0 else radius
	sight_cap_time = maxf(sight_cap_time, duration)


## Stops dashes, blinks and engage dashes for `duration` seconds.
func apply_grounded(duration: float) -> void:
	if AirlockKit.blocked(null, self):
		return
	if not alive or in_stasis() or is_structure or duration <= 0.0 or cc_immune_time > 0.0:
		return
	grounded_time = maxf(grounded_time, duration)


func is_grounded() -> bool:
	return grounded_time > 0.0 or is_rooted()


## Pins the unit in place for `duration` seconds: no walking, dashing or
## blinking, but it can still attack and cast. A longer root replaces a
## shorter one. Returns true if it took hold.
func apply_root(duration: float) -> bool:
	if AirlockKit.blocked(null, self):
		return false
	if not alive or in_stasis() or is_structure or is_ward or duration <= 0.0 or redline_time > 0.0 or cc_immune_time > 0.0:
		return false
	root_until = maxf(root_until, Game.match_time + cc_duration(duration))
	_on_rooted()
	CouplerKit.spread(self, "root", duration)
	return true


## Subclasses react to being rooted here (Champion: Unyielding Core).
func _on_rooted() -> void:
	pass


## Knocks the unit up for `duration` seconds: a stun that shows it airborne.
## Returns true if it took hold.
func apply_knockup(duration: float) -> bool:
	if AirlockKit.blocked(null, self):
		return false
	if belay_time > 0.0:
		return false
	if not alive or in_stasis() or is_structure or is_ward or duration <= 0.0 or cc_immune_time > 0.0:
		return false
	duration *= ReactorPage.displacement_mult(self)
	var was_copying := coupler_copying
	coupler_copying = true
	apply_stun(duration)
	coupler_copying = was_copying
	CouplerKit.spread(self, "knockup", duration)
	airborne_until = maxf(airborne_until, Game.match_time + cc_duration(duration))
	return true


## Can't walk: held by a root, or standing still by its own kit (Champion).
func is_rooted() -> bool:
	return root_held()


## Held by a root, the crowd control. This is what a cleanse removes.
func root_held() -> bool:
	return redline_time <= 0.0 and root_until > Game.match_time


## Adds `stacks` stacks of armor shred, each cutting `pct_per` of armor, up to
## `max_stacks`, and restarts the timer at `duration`.
func apply_shred(pct_per: float, stacks: int, max_stacks: int, duration: float) -> void:
	if AirlockKit.blocked(null, self):
		return
	if not alive or in_stasis() or is_structure or pct_per <= 0.0 or stacks <= 0 or duration <= 0.0:
		return
	shred_pct_per = maxf(pct_per, shred_pct_per if shred_time > 0.0 else 0.0)
	shred_max = maxi(max_stacks, 1)
	shred_stacks = mini(shred_stacks + stacks, shred_max)
	shred_time = maxf(shred_time, duration)


## Cuts `share` of this unit's energy resist for `seconds`, for everyone who
## hits it. The strongest cut and the longest time win.
func apply_energy_cut(share: float, seconds: float) -> void:
	if AirlockKit.blocked(null, self):
		return
	if not alive or in_stasis() or is_structure or share <= 0.0 or seconds <= 0.0:
		return
	energy_cut_share = clampf(maxf(share, energy_cut()), 0.0, 0.9)
	energy_cut_time = maxf(energy_cut_time, seconds)


## Share of energy resist cut right now (0-0.9).
func energy_cut() -> float:
	return energy_cut_share if energy_cut_time > 0.0 else 0.0


## Gives `amount` bonus armor and energy resist for `duration` seconds
## (the larger of this and any bonus already running).
func apply_resist_bonus(amount: float, duration: float) -> void:
	if AirlockKit.blocked(null, self):
		return
	if not alive or amount <= 0.0 or duration <= 0.0:
		return
	resist_bonus = maxf(amount, resist_bonus if resist_bonus_time > 0.0 else 0.0)
	resist_bonus_time = maxf(resist_bonus_time, duration)


## Bonus armor and energy resist right now (Halo Field).
func bonus_resist() -> float:
	return resist_bonus if resist_bonus_time > 0.0 else 0.0


## Share of armor cut by shred right now (0-0.9).
func armor_shred() -> float:
	if shred_time <= 0.0 or shred_stacks <= 0:
		return 0.0
	return clampf(shred_pct_per * shred_stacks, 0.0, 0.9)


## True if this unit started a dash or blink within the last `seconds`.
func dashed_within(seconds: float) -> bool:
	return Game.match_time - last_dash_at <= seconds


## Marks this unit for champion `by` for `duration` seconds (Vigil's Fixation).
func apply_mark(by, duration: float) -> void:
	if AirlockKit.blocked(by, self):
		return
	if not alive or is_structure or duration <= 0.0:
		return
	marked_by = by
	mark_time = duration


## Shows Fixation Brand's status for `duration` seconds (visual only; the
## item keeps its own target, so Vigil's mark is untouched).
func apply_brand(duration: float) -> void:
	if AirlockKit.blocked(null, self):
		return
	if not alive or is_structure or duration <= 0.0:
		return
	brand_time = maxf(brand_time, duration)


## The slow (or, with `hard`, the stun) that just landed is ice: for `duration`
## seconds the body shows it (StatusBody). Looks only; the slow or stun itself
## is what holds the unit.
func chill(duration: float, hard := false) -> void:
	# A zone renews its slow a little after the last one is due.
	var until := Game.match_time + cc_duration(duration) + 0.3
	if hard:
		freeze_until = maxf(freeze_until, until)
	else:
		chill_until = maxf(chill_until, until)


## Stops the unit from moving, attacking or casting for `duration` seconds.
## A longer stun replaces a shorter one; they don't add up.
func apply_stun(duration: float) -> bool:
	if AirlockKit.blocked(null, self):
		return false
	if not alive or in_stasis() or is_structure or duration <= 0.0 or cc_immune_time > 0.0:
		return false
	stun_time = maxf(stun_time, cc_duration(duration))
	cancel_attack()
	_on_stunned()
	CouplerKit.spread(self, "stun", duration)
	return true


## Leashes this unit to `src` for `duration` seconds: if it gets more than
## `max_dist` meters from `src` before then, it is stunned for `stun`
## seconds and the leash ends. A new leash replaces the old one.
func apply_leash(src, duration: float, max_dist: float, stun: float) -> void:
	if AirlockKit.blocked(src, self):
		return
	if belay_time > 0.0:
		return
	if not alive or in_stasis() or is_structure or is_ward or duration <= 0.0 or cc_immune_time > 0.0 or src == null:
		return
	leash_by = src
	leash_time = duration
	leash_range = max_dist
	leash_stun = stun
	mark_cc(src, duration, false)


func _tick_leash(delta: float) -> void:
	leash_time = maxf(0.0, leash_time - delta)
	if leash_by == null:
		return
	if not is_instance_valid(leash_by) or not leash_by.alive or cc_immune_time > 0.0:
		leash_time = 0.0
		leash_by = null
		return
	if Game.flat_dist(global_position, leash_by.global_position) > leash_range:
		var src = leash_by
		leash_time = 0.0
		leash_by = null
		apply_stun(leash_stun)
		mark_cc(src, leash_stun, true)
		Game.emit_fx("stunned", self, null, {"source": src, "leash": true})
	elif leash_time <= 0.0:
		leash_by = null


## Slows movement by `pct` (0-1) for `duration` seconds. The strongest slow wins.
func apply_slow(pct: float, duration: float) -> void:
	if AirlockKit.blocked(null, self):
		return
	if not alive or in_stasis() or is_structure or pct <= 0.0 or duration <= 0.0 or redline_time > 0.0 or cc_immune_time > 0.0:
		return
	var strength := clampf(pct, 0.0, 0.99)
	var seconds := cc_duration(duration)
	_slow_durations[strength] = maxf(_slow_durations.get(strength, 0.0), seconds)
	slow_pct = maxf(strength, slow_pct if slow_time > 0.0 else 0.0)
	slow_time = maxf(slow_time, seconds)
	CouplerKit.spread(self, "slow", duration, strength)


func _tick_slows(delta: float) -> void:
	if not _slow_durations.is_empty():
		slow_pct = 0.0
		for strength in _slow_durations.keys():
			var left := float(_slow_durations[strength]) - delta
			if left <= 0.0:
				_slow_durations.erase(strength)
			else:
				_slow_durations[strength] = left
				slow_pct = maxf(slow_pct, strength)
	slow_time = maxf(0.0, slow_time - delta)


## Stops the unit casting abilities for `duration` seconds. The longer silence wins.
func apply_silence(duration: float) -> void:
	if AirlockKit.blocked(null, self):
		return
	if not alive or in_stasis() or is_structure or duration <= 0.0 or cc_immune_time > 0.0:
		return
	if self is Champion and (self as Champion).is_recalling():
		(self as Champion).cancel_recall()
	silence_time = maxf(silence_time, cc_duration(duration))


func is_silenced() -> bool:
	return silence_time > 0.0


func is_stunned() -> bool:
	return stun_time > 0.0 or sleep_time > 0.0


func is_slowed() -> bool:
	return redline_time <= 0.0 and (slow_time > 0.0 or (not proximity_slows.is_empty() and cc_immune_time <= 0.0 and not in_stasis()))


## Move speed after slows and haste.
func current_move_speed() -> float:
	if is_rooted():
		return 0.0
	var slow := slow_pct if slow_time > 0.0 and redline_time <= 0.0 else 0.0
	if not proximity_slows.is_empty() and redline_time <= 0.0 and cc_immune_time <= 0.0 and not in_stasis():
		for source in proximity_slows:
			if not source is Object or (is_instance_valid(source) and not AirlockKit.separated(source.global_position, global_position)):
				slow = maxf(slow, proximity_slows[source])
	var s := (move_speed + (ReactorPage.move_speed_bonus(self) if is_champion and not puppet else 0.0)) * (1.0 - slow)
	if Game.is_team(team) and PrismKoiCamp.current_at(team, global_position):
		s *= 1.3
	if haste_time > 0.0:
		s *= 1.0 + current_haste_move_pct()
	return s


## The haste move bonus right now: a fading haste shrinks as it runs out.
func current_haste_move_pct() -> float:
	if haste_time <= 0.0:
		return 0.0
	if haste_fade_total > 0.0:
		return haste_move_pct * clampf(haste_time / haste_fade_total, 0.0, 1.0)
	return haste_move_pct


## Attacks per second after haste.
func current_attack_speed() -> float:
	return attack_speed * (1.0 + haste_attack_pct) if haste_time > 0.0 else attack_speed


## Speeds the unit up for `duration` seconds. The stronger boost of each kind
## wins. With `fades`, the move bonus shrinks to nothing over the duration
## (it replaces the current haste when it is the stronger move boost now).
func apply_haste(move_pct: float, attack_pct: float, duration: float, fades := false) -> void:
	if AirlockKit.blocked(null, self):
		return
	if not alive or is_structure or duration <= 0.0:
		return
	var fade := duration if fades else 0.0
	for buff in _hastes:
		if buff.move == move_pct and buff.attack == attack_pct and buff.fade == fade:
			buff.left = maxf(buff.left, duration)
			_refresh_haste()
			return
	_hastes.append({"move": move_pct, "attack": attack_pct, "fade": fade, "left": duration})
	_refresh_haste()


func _tick_hastes(delta: float) -> void:
	if _hastes.is_empty():
		haste_time = maxf(0.0, haste_time - delta)
		return
	for i in range(_hastes.size() - 1, -1, -1):
		_hastes[i].left -= delta
		if _hastes[i].left <= 0.0:
			_hastes.remove_at(i)
	_refresh_haste()


func _refresh_haste() -> void:
	var duration := 0.0
	haste_move_pct = 0.0
	haste_attack_pct = 0.0
	haste_fade_total = 0.0
	for buff in _hastes:
		duration = maxf(duration, buff.left)
		var strength := float(buff.move)
		if buff.fade > 0.0:
			if _hastes.size() == 1:
				haste_fade_total = buff.fade
			else:
				strength *= buff.left / buff.fade
		haste_move_pct = maxf(haste_move_pct, strength)
		haste_attack_pct = maxf(haste_attack_pct, buff.attack)
	haste_time = duration


## Jammer: deals `dealt_cut` less damage and takes `taken_pct` more for
## `duration` seconds. The stronger of each wins while both last.
func apply_jam(dealt_cut: float, taken_pct: float, duration: float) -> void:
	if AirlockKit.blocked(null, self):
		return
	if not alive or is_structure or duration <= 0.0:
		return
	var active := jam_time > 0.0
	jam_dealt_cut = clampf(maxf(dealt_cut, jam_dealt_cut if active else 0.0), 0.0, 0.9)
	jam_taken_pct = maxf(taken_pct, jam_taken_pct if active else 0.0)
	jam_time = maxf(jam_time, duration)


func is_jammed() -> bool:
	return jam_time > 0.0


## Removes stuns, slows and silences, then ignores new ones for `immunity` seconds.
func cleanse(immunity: float) -> void:
	if not alive:
		return
	if self is Champion and (self as Champion).carry != null and (self as Champion).carry.mode == Carry.PATH:
		(self as Champion).carry.finish("broken")
	if knocked and hostile_knock:
		knocked = false
	stun_time = 0.0
	fright_time = 0.0
	if sleep_time > 0.0:
		_end_sleep()
	slow_time = 0.0
	silence_time = 0.0
	leash_time = 0.0
	leash_by = null
	grounded_time = 0.0
	var cleared_root := root_held()
	root_until = 0.0
	if cleared_root:
		Game.emit_fx("root_cleansed", self)
	airborne_until = 0.0
	sight_cap_time = 0.0
	cc_immune_time = maxf(cc_immune_time, immunity)


## Slides the unit to `dest` at `spd` meters per second. It can't move, attack
## or cast until it arrives. Structures and wards don't move.
func knock_to(dest: Vector3, spd: float, minimum_speed := 1.0, hostile := true) -> void:
	if AirlockKit.blocked(null, self) or (self is Champion and (not (self as Champion).pad_flight.is_empty() or ((self as Champion).carry != null and (self as Champion).carry.locks()))):
		return
	if hostile and (cc_immune_time > 0.0 or belay_time > 0.0):
		return
	if not alive or in_stasis() or is_structure or is_ward or move_speed <= 0.0:
		return
	if hostile and not KitZone.active.is_empty() and KitZone.guarded(self, "push"):
		return
	flyby_flight.clear()
	wrench_stun = 0.0
	wrench_source = null
	hawser_landing.clear()
	if hostile:
		dest = global_position.lerp(dest, ReactorPage.displacement_mult(self))
	_knock_target = Game.push_out_of_rocks(Game.clamp_near(global_position, Vector3(dest.x, global_position.y, dest.z)), radius, global_position)
	_knock_speed = maxf(spd, minimum_speed)
	knocked = true
	hostile_knock = hostile
	cancel_attack()
	_on_knocked()


func _tick_knock(delta: float) -> void:
	var before := global_position
	_knock_target = AirlockKit.clip(global_position, _knock_target)
	var to := Vector3(_knock_target.x - global_position.x, 0.0, _knock_target.z - global_position.z)
	var d := to.length()
	var step := _knock_speed * delta
	if d <= step:
		global_position = Vector3(_knock_target.x, global_position.y, _knock_target.z)
		knocked = false
		if wrench_stun > 0.0:
			apply_stun(wrench_stun)
			if wrench_source != null and wrench_source.get_ref() != null:
				mark_cc(wrench_source.get_ref(), wrench_stun, true)
			wrench_stun = 0.0
			wrench_source = null
		if not hawser_landing.is_empty():
			HawserKit.land(self)
	else:
		global_position += to / d * step
	if not flyby_flight.is_empty():
		FlybyKit.flight_step(self, before)


## The shield ran out on its own, with `_left` of it unspent (Mass Shell bursts).
func _on_shield_expired(_left: float) -> void:
	pass


## Subclasses cancel channels, dashes and so on here.
func _on_knocked() -> void:
	pass


func _on_stunned() -> void:
	pass


## Called on the attacker whenever any of its damage lands (attacks and
## abilities). `_kind` is DMG_KINETIC, DMG_ENERGY or DMG_TRUE.
func _on_damage_dealt(_target, _amount: float, _kind: int = DMG_KINETIC) -> void:
	pass


## Called on the attacker when one of its auto-attacks lands.
func _on_attack_landed(_target, _amount: float) -> void:
	pass


func signal_marked_by(caster) -> bool:
	return is_instance_valid(caster) and signal_marks.get(caster.get_instance_id(), -INF) > Game.match_time


func die(killer) -> void:
	if has_meta("oort_shards"):
		remove_meta("oort_shards")
	if not alive:
		return
	alive = false
	flyby_flight.clear()
	hawser_landing.clear()
	signal_marks.clear()
	attack_target = null
	move_target = null
	_windup_left = -1.0
	if stasis_time > 0.0:
		targetable = true
	stasis_time = 0.0
	guard_time = 0.0
	split_time = 0.0
	linked_time = 0.0
	harmony_time = 0.0
	orbit_spin_time = 0.0
	broadcast_time = 0.0
	resist_bonus_time = 0.0
	leash_time = 0.0
	leash_by = null
	overclock_time = 0.0
	Game.unit_died.emit(self, killer)
	if is_instance_valid(Game.synergies):
		Game.synergies.clear_on_death(self)
	died.emit(self, killer)
	_on_death(killer)


func _on_death(_killer) -> void:
	queue_free()


# -------------------------------------------------------------- movement

func walk_destination(point: Vector3) -> Vector3:
	var goal: Vector3 = Game.push_out_of_rocks(Game.clamp_near(global_position, point), radius, global_position)
	return goal if Game.team_doors.is_empty() else TeamDoors.goal_outside(team, goal, radius)


## One step of walking to `target`, held at any door closed to this team.
func _move_toward(target: Vector3, delta: float) -> void:
	if Game.team_doors.is_empty():
		_walk_step(target, delta)
		return
	var from := global_position
	_walk_step(target, delta)
	TeamDoors.stop(self, from)


func _walk_step(target: Vector3, delta: float) -> void:
	# A spot inside a rock is reached at the rock's edge.
	target = Game.push_out_of_rocks(target, radius, global_position)
	if not Game.team_doors.is_empty():
		target = TeamDoors.goal_outside(team, target, radius)
	# A lane waypoint can move behind the wall during a detour. Keep
	# following the chosen side while the original order is unchanged.
	if not _blast_path.is_empty():
		if _bypass_version == Game.walk_obstacle_version and _bypass_radius == radius \
				and global_position.distance_to(_bypass_from) < 1.0 and _blast_still_useful(target):
			_follow_blast_path(delta)
			return
		_blast_path.clear()
		_bypass_version = -1
	# Behind a lane wall: head for the entryway first.
	var destination := target
	target = _route_aim(target, delta)
	var walk = Game.walk_kernel()
	# The C++ kernel knows nothing of Airlock's closed door.
	if walk != null and AirlockKit.doors.is_empty() and not (self is Champion and self.clutch_time > 0.0):
		var did: int = walk.move(self, target, radius, current_move_speed() * delta)
		if did != NATIVE_HAND_BACK:
			if did == NATIVE_DONE:
				_bypass_version = -1
			return
	var to := Vector3(target.x - global_position.x, 0.0, target.z - global_position.z)
	var d := to.length()
	if d < 0.001:
		return
	var dir := to / d
	var start := Vector2(global_position.x, global_position.z)
	var heading := Vector2(dir.x, dir.z)
	var hit := Game.structure_ahead(start, heading, d, radius)
	if hit >= 0:
		var steer := _bypass_direction(start, heading, d, target, hit)
		if not _blast_path.is_empty():
			_bypass_goal = destination
			_blast_goal = destination
			_route_goal = Vector3.INF
			_follow_blast_path(delta)
			return
		dir = Vector3(steer.x, 0.0, steer.y)
		target = global_position + dir * d
	else:
		_bypass_version = -1
	var speed := current_move_speed()
	if self is Champion and self.clutch_time > 0.0 and TorqueKit.toward_enemy(self, dir):
		speed *= 1.0 + self.abilities.W.move_speed_pct
	var step := minf(d, speed * delta)
	var next: Vector3 = Game.slide_past_rocks(global_position, global_position + dir * step, radius)
	# Wedged against a rock (the slide barely moves it): try walking off at
	# an angle, so it rounds the rock instead of pressing into it.
	if step > 0.0 and Game.flat_dist(global_position, next) < step * 0.25:
		for ang in [0.785, -0.785, 1.571, -1.571]:
			var alt: Vector3 = Game.slide_past_rocks(global_position, global_position + dir.rotated(Vector3.UP, ang) * step, radius)
			if Game.flat_dist(global_position, alt) >= step * 0.5:
				next = alt
				break
	global_position = AirlockKit.clip(global_position, next)
	face_point(target)


## Match the direct approach until the route intersects a padded footprint.
## Then walk the tangent, choosing the same side until the path opens.
func _bypass_direction(a: Vector2, dir: Vector2, d: float, target: Vector3, hit: int) -> Vector2:
	if _bypass_version != Game.walk_obstacle_version or _bypass_radius != radius \
			or target.distance_to(_bypass_goal) > 1.0 or global_position.distance_to(_bypass_from) > 1.0 \
			or not _bypass_group.has(hit):
		_bypass_group = Game.structure_group(hit, radius)
		_bypass_version = Game.walk_obstacle_version
		_bypass_radius = radius
		if self is Champion and Game._raised_from < Game._walk_circles.size():
			for i in _bypass_group:
				if i >= Game._raised_from:
					_plan_blast_path(a, dir, d)
					return Vector2.ZERO
		var center := Vector2.ZERO
		for i in _bypass_group:
			var circle := Game._walk_circles[i]
			center += Vector2(circle.x, circle.y)
		var side := (center / _bypass_group.size() - a).cross(dir)
		_bypass_side = -1.0 if side < -0.0001 else 1.0
		if absf(side) < 0.0001 and self is Minion and self.lane != null:
			_bypass_side = -1.0 if (self.team == self.lane.team_a) == (self.lane_z > 0.0) else 1.0
		if not _bypass_clear(a, dir, _bypass_side) and _bypass_clear(a, dir, -_bypass_side):
			_bypass_side *= -1.0
	_bypass_goal = target
	_bypass_from = global_position
	var aim := _tangent(a, hit, _bypass_side)
	if _bypass_group.size() > 1:
		# A Blast Wall or two pylons too close to fit through. Follow
		# the outermost tangent on the chosen side of the entire row.
		for i in _bypass_group:
			var circle := Game._walk_circles[i]
			var rel := Vector2(circle.x, circle.y) - a
			if rel.dot(aim) > 0.0 and absf(rel.cross(aim)) < Game.steer_radius(circle, radius) - 0.001:
				aim = _tangent(a, i, _bypass_side)
	else:
		# A diagonal through an open gate can meet the second pylon
		# before the first is clear. Respect the nearer tangent too.
		var other := Game.structure_ahead(a, aim, minf(d, 1.0), radius, hit)
		if other >= 0:
			var c := Game._walk_circles[other]
			var v := Vector2(c.x, c.y) - a
			aim = _tangent(a, other, -1.0 if v.cross(aim) < 0.0 else 1.0)
	return aim


## Keep the chosen end when the runner changes direction behind the wall.
## The final straight is steered live. A clear direct order cancels the detour.
func _blast_still_useful(target: Vector3) -> bool:
	# No runner moves this far in one step: it is a new order, so plan again.
	var jumped := target.distance_to(_blast_goal) > 1.0
	_blast_goal = target
	if jumped:
		return false
	if target.distance_to(_bypass_goal) < 0.1:
		return true
	var goal := Vector2(target.x, target.z)
	var here := Vector2(global_position.x, global_position.z)
	if _blast_segment_clear(here, goal, Game._walk_circles):
		return false
	if _blast_wait:
		return target.distance_to(_bypass_goal) < 1.0
	var exit := _blast_path[-1]
	# A runner can move behind the rounded tip. Continue around it if
	# the original exit still connects to the runner on the far side.
	if Game.structure_ahead(exit, exit.direction_to(goal), exit.distance_to(goal), radius) < 0:
		return true
	var old := Vector2(_bypass_goal.x, _bypass_goal.z)
	return _blast_segment_clear(old, goal, Game._walk_circles)


## Paint each nearby obstacle in horizontal spans. No per-cell world queries.
func _blast_disk(grid: AStarGrid2D, center: Vector2, r: float) -> void:
	var p := (center - grid.offset) / grid.cell_size
	var size := r / grid.cell_size.x
	for y in range(ceili(p.y - size), floori(p.y + size) + 1):
		var dx := sqrt(maxf(0.0, size * size - (y - p.y) * (y - p.y)))
		var left := ceili(p.x - dx)
		grid.fill_solid_region(Rect2i(left, y, floori(p.x + dx) - left + 1, 1))


## Clip rows against the same inward half-planes as Game.inside_bounds.
func _blast_clip(grid: AStarGrid2D, box: Rect2, point: Vector2, normal: Vector2) -> void:
	var corner := box.get_center() - normal.sign() * box.size * 0.5
	if normal.dot(corner - point) >= radius + 0.045:
		return
	var limit := (radius + 0.045 - normal.dot(grid.offset - point)) / grid.cell_size.x
	var left := grid.region.position.x
	var right := grid.region.end.x
	for y in range(grid.region.position.y, grid.region.end.y):
		var cut := limit - y * normal.y
		if absf(normal.x) < 0.000001:
			if cut > 0.0:
				grid.fill_solid_region(Rect2i(left, y, right - left, 1))
		elif normal.x > 0.0:
			var end := clampi(ceili(cut / normal.x), left, right)
			if end > left:
				grid.fill_solid_region(Rect2i(left, y, end - left, 1))
		else:
			var start := clampi(floori(cut / normal.x) + 1, left, right)
			if start < right:
				grid.fill_solid_region(Rect2i(start, y, right - start, 1))


## Search both ends together, including terrain on the approach and exit.
func _plan_blast_path(a: Vector2, dir: Vector2, distance: float) -> void:
	const CELL := 0.25
	const PAD := Vector2i(21, 21)
	const REACH := 14.0
	var goal := a + dir * minf(distance, REACH)
	var end := Vector2i(((goal - a) / CELL).round())
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(end.min(Vector2i.ZERO) - PAD, end.abs() + PAD * 2 + Vector2i.ONE)
	grid.cell_size = Vector2.ONE * CELL
	grid.offset = a
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	var box := Rect2(a + Vector2(grid.region.position) * CELL, Vector2(grid.region.size) * CELL)
	if Game.in_arena(global_position):
		for normal in [Vector2.RIGHT, Vector2.DOWN]:
			_blast_clip(grid, box, Game.arena_rect.position, normal)
			_blast_clip(grid, box, Game.arena_rect.end, -normal)
	else:
		for i in Game._bounds_inward.size():
			_blast_clip(grid, box, Game.map_bounds[i], Game._bounds_inward[i])
	var nearby := PackedVector3Array()
	for c in Game._walk_circles:
		var center := Vector2(c.x, c.y)
		var r := c.z + radius + 0.045
		if box.grow(r).has_point(center):
			nearby.append(c)
			_blast_disk(grid, center, r)
	var walls = Game.walls_for(team)
	if walls != null:
		var r: float = walls.half + radius + 0.06
		for seg in walls.segments:
			var u := Vector2(seg.x, seg.y)
			var v := Vector2(seg.z, seg.w)
			if not box.grow(r).intersects(Rect2(u, v - u).abs(), true):
				continue
			var count := maxi(1, ceili(u.distance_to(v) / 0.5))
			for k in count + 1:
				_blast_disk(grid, u.lerp(v, float(k) / count), r)
	# A snapped goal can be inside the clearance margin.
	var finish := end
	if grid.is_point_solid(end):
		var closest := INF
		# A long order can put the intermediate goal deep inside a blocker.
		var span := PAD.x if distance > REACH else 3
		for x in range(end.x - span, end.x + span + 1):
			for y in range(end.y - span, end.y + span + 1):
				var cell := Vector2i(x, y)
				var dist := grid.get_point_position(cell).distance_squared_to(goal)
				if dist < closest and not grid.is_point_solid(cell):
					closest = dist
					finish = cell
	# Pressed into a corner, every cell around can be inside the clearance
	# margin. Step out to the nearest free one first.
	var begin := Vector2i.ZERO
	if grid.is_point_solid(begin):
		var closest := INF
		for x in range(-3, 4):
			for y in range(-3, 4):
				var cell := Vector2i(x, y)
				var dist := Vector2(cell).length_squared()
				if dist < closest and not grid.is_point_solid(cell):
					closest = dist
					begin = cell
	grid.set_point_solid(Vector2i.ZERO, false)
	var path := grid.get_point_path(begin, finish)
	if begin != Vector2i.ZERO and not path.is_empty():
		path.insert(0, a)
	_blast_index = 0
	_blast_wait = path.size() < 2
	if _blast_wait:
		# A sealed passage. Approach the obstruction once, then wait for
		# the obstacle version to change instead of trying wedged angles.
		var stop := a
		for i in range(1, int(minf(distance, REACH) / 0.1) + 1):
			var p := a + dir * (i * 0.1)
			if not Game.spot_clear(Vector3(p.x, 0, p.y), radius + 0.045):
				break
			stop = p
		_blast_path.append(stop)
		return
	# Skip grid turns wherever the full segment clears the terrain.
	var at := 0
	while at < path.size() - 1:
		var next := path.size() - 1
		while next > at + 1 and not _blast_segment_clear(path[at], path[next], nearby):
			next -= 1
		_blast_path.append(path[next])
		at = next
	# Release steering on the last straight so a moving goal stays live.
	if _blast_path.size() > 1:
		_blast_path.remove_at(_blast_path.size() - 1)


func _blast_segment_clear(a: Vector2, b: Vector2, nearby: PackedVector3Array) -> bool:
	for c in nearby:
		var p := Vector2(c.x, c.y)
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)) < c.z + radius + 0.04:
			return false
	var walls = Game.walls_for(team)
	return walls == null or not walls.crosses(a, b, radius + 0.04)


func _follow_blast_path(delta: float) -> void:
	_bypass_from = global_position
	var p := _blast_path[_blast_index]
	var target := Vector3(p.x, global_position.y, p.y)
	if _blast_wait and global_position.distance_to(target) < 0.001:
		return
	var dir := global_position.direction_to(target)
	var speed := current_move_speed()
	if self is Champion and self.clutch_time > 0.0 and TorqueKit.toward_enemy(self, dir):
		speed *= 1.0 + self.abilities.W.move_speed_pct
	global_position = Game.slide_past_rocks(global_position, global_position.move_toward(target, speed * delta), radius)
	face_point(global_position + dir)
	if not _blast_wait and global_position.distance_to(target) < 0.001:
		_blast_index += 1
		if _blast_index == _blast_path.size():
			_blast_path.clear()
			_bypass_version = -1


func _bypass_clear(a: Vector2, dir: Vector2, side: float) -> bool:
	var normal := Vector2(-dir.y, dir.x) * side
	var outer := -INF
	var edge := Vector2.ZERO
	for i in _bypass_group:
		var c := Game._walk_circles[i]
		var p := Vector2(c.x, c.y) + normal * Game.steer_radius(c, radius)
		if p.dot(normal) > outer:
			outer = p.dot(normal)
			edge = p
	# Check both shoulders of the turn as well as its widest point.
	# A rock just beyond the apex can otherwise trap the walker on exit.
	var entry := edge - dir * minf(1.4, maxf(0.0, (edge - a).dot(dir)))
	var exit := edge + dir * 1.4
	var walls = Game.walls_for(team)
	if walls != null and (walls.crosses(a, entry, radius) or walls.crosses(entry, exit, radius)):
		return false
	return Game.spot_clear(Vector3(edge.x, 0.0, edge.y), radius) \
		and Game.spot_clear(Vector3(entry.x, 0.0, entry.y), radius) \
		and Game.spot_clear(Vector3(exit.x, 0.0, exit.y), radius)


func _tangent(a: Vector2, i: int, side: float) -> Vector2:
	var c := Game._walk_circles[i]
	var toward := Vector2(c.x, c.y) - a
	var length := maxf(0.001, toward.length())
	var axis := toward / length
	var sine := minf(1.0, Game.steer_radius(c, radius) / length)
	return axis * sqrt(maxf(0.0, 1.0 - sine * sine)) + Vector2(-axis.y, axis.x) * (side * sine)


## Where to walk this frame to reach `target`: the target itself, or a
## waypoint round a lane wall (Game.walls_for its team). The answer is kept until the
## target moves, the waypoint is reached, or a moment passes, so the check
## costs almost nothing on most frames.
func _route_aim(target: Vector3, delta: float) -> Vector3:
	if Game.walls == null:
		return target
	_route_age += delta
	if _route_goal.distance_to(target) < 1.0:
		if _route_point == null:
			if _route_age < ROUTE_RECHECK:
				return target
		else:
			var remaining := Game.flat_dist(global_position, _route_point)
			if remaining > LaneWalls.WAYPOINT_REACHED:
				if _route_age < ROUTE_RECHECK:
					return _route_point
				if remaining < _route_distance - LaneWalls.WAYPOINT_REACHED:
					_route_distance = remaining
					_route_age = 0.0
					return _route_point
	_route_age = 0.0
	_route_goal = target
	var toward := target
	if Game.map_info.has("koi") and has_meta("route_bot") and get_meta("route_bot").get_ref() != null:
		toward = PrismKoiCamp.route_via(team, global_position, target, radius)
	var aim: Vector3 = Game.walls_for(team).aim(global_position, toward, radius)
	_route_point = null if aim == target else aim
	_route_distance = Game.flat_dist(global_position, aim)
	return aim


func face_point(p: Vector3) -> void:
	var dx := p.x - global_position.x
	var dz := p.z - global_position.z
	if absf(dx) + absf(dz) > 0.001:
		rotation.y = atan2(dx, dz)


# --------------------------------------------------------------- visuals

func _build_visual() -> void:
	var mi := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = radius
	cap.height = radius * 3.0
	mi.mesh = cap
	mi.position.y = cap.height * 0.5
	# Lit Hull fallback: neutral matte paint with an ink outline; the team
	# reads from the lit ring on the ground.
	mi.material_override = PropLook.body(ArtDirection.NEUTRAL[0], ArtDirection.INK_WIDTH)
	add_child(mi)
	add_child(ArtDirection.team_ring(team, team_color, radius + 0.12))


func _build_bar() -> void:
	_bar_root = Node3D.new()
	add_child(_bar_root)
	_bar_root.position = Vector3(0, bar_height_offset, 0)

	var bg := MeshInstance3D.new()
	var tall := VOYAGER_BAR_HEIGHT if voyager_bar else 0.13
	bg.mesh = bar_quad(Vector2(bar_width + 0.08, tall + 0.07))
	bg.material_override = bar_mat(Color(0, 0, 0, 0.92 if voyager_bar else 0.75), bar_priority)
	_bar_root.add_child(bg)

	_bar_fill = MeshInstance3D.new()
	_bar_fill.mesh = bar_quad(Vector2(bar_width, tall))
	_bar_fill_mat = make_overlay_mat(team_color.lightened(0.15), bar_priority + 1)
	_bar_fill.material_override = _bar_fill_mat
	_bar_root.add_child(_bar_fill)

	_shield_fill = MeshInstance3D.new()
	_shield_fill.mesh = _bar_fill.mesh
	_shield_fill.material_override = bar_mat(
		TeamColors.SHIELD_ON_PALE if TeamColors.is_pale(team_color) else Color(0.95, 0.95, 0.95, 0.9), bar_priority + 2)
	_shield_fill.visible = false
	_bar_root.add_child(_shield_fill)

	if voyager_bar:
		_bar_drain = HealthDrain.new()
		_drain_fill = MeshInstance3D.new()
		_drain_fill.name = "BarDrain"
		_drain_fill.mesh = _bar_fill.mesh
		_drain_mat = make_overlay_mat(HealthDrain.FRESH, bar_priority + 1)
		_drain_fill.material_override = _drain_mat
		_drain_fill.visible = false
		_bar_root.add_child(_drain_fill)
		_bar_marks = MeshInstance3D.new()
		_bar_marks.name = "BarMarks"
		_bar_marks.material_override = bar_mat(Color(0, 0, 0, 0.8), bar_priority + 3)
		_bar_root.add_child(_bar_marks)


## A Voyager's health bar, in meters.
const VOYAGER_BAR_WIDTH := 1.7
const VOYAGER_BAR_HEIGHT := 0.2
## Health between two marks on it, and between two full-height marks. Past
## BAR_FINE_MAX only the big ones are drawn, so they never crowd together.
const BAR_STEP := 250
const BAR_BIG_STEP := 1000
const BAR_FINE_MAX := 4000.0


## Draws the marks for the current max_hp: a short one every BAR_STEP health,
## a full-height one every BAR_BIG_STEP. A longer row of marks is a tougher
## Voyager, and what is left can be counted.
func _mark_bar() -> void:
	_marked_hp = max_hp
	var step := BAR_STEP if max_hp <= BAR_FINE_MAX else BAR_BIG_STEP
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	var at := step
	while at < max_hp - 1.0:
		any = true
		var big := at % BAR_BIG_STEP == 0
		var half := 0.016 if big else 0.009
		var x := bar_width * (at / max_hp - 0.5)
		var top := VOYAGER_BAR_HEIGHT * 0.5
		var low := -top if big else 0.0
		for v in [[-half, top], [half, top], [half, low], [-half, top], [half, low], [-half, low]]:
			st.set_normal(Vector3.BACK)
			st.add_vertex(Vector3(x + v[0], v[1], 0.0))
		at += step
	_bar_marks.mesh = st.commit() if any else null


func _bar_fill_ratio(health_ratio: float) -> float:
	return health_ratio


func _update_bar() -> void:
	if _bar_root == null:
		return
	if Game.camera != null and is_instance_valid(Game.camera):
		_bar_root.global_transform = Transform3D(Game.camera.global_transform.basis.scaled(Vector3.ONE * plate_scale * bar_grow), _bar_root.global_transform.origin)
	var health_ratio := clampf(hp / max_hp, 0.0, 1.0)
	var r := _bar_fill_ratio(health_ratio)
	if r != _bar_ratio:
		_bar_ratio = r
		_bar_fill.scale.x = maxf(r, 0.001)
		_bar_fill.position.x = -(1.0 - r) * bar_width * 0.5
	if _bar_drain != null:
		_drain_bar(health_ratio)
	if _bar_marks != null and max_hp != _marked_hp:
		_mark_bar()
	var col := _bar_color()
	if _bar_fill_mat.albedo_color != col:
		_bar_fill_mat.albedo_color = col
	var owed := minf(owed_health(), hp) / max_hp
	if owed > 0.0 and _owed_fill == null:
		_owed_fill = MeshInstance3D.new()
		var oq := QuadMesh.new()
		oq.size = Vector2(bar_width, 0.13)
		_owed_fill.mesh = oq
		_owed_fill.material_override = make_overlay_mat(Color(0, 0, 0, 0.55), bar_priority + 2)
		_bar_root.add_child(_owed_fill)
	if _owed_fill != null:
		_owed_fill.visible = owed > 0.0
		_owed_fill.scale.x = maxf(owed, 0.001)
		_owed_fill.position.x = -bar_width * 0.5 + bar_width * (health_ratio - owed * 0.5)
	if shield > 0.0:
		var s := clampf(shield / max_hp, 0.0, 1.0 - health_ratio)
		_shield_fill.visible = s > 0.0
		_shield_fill.scale.x = maxf(s, 0.001)
		_shield_fill.position.x = -bar_width * 0.5 + bar_width * health_ratio + bar_width * s * 0.5
	else:
		_shield_fill.visible = false


## The health just lost, as a pale chunk next to what is left. A Voyager
## coming out of the fog or back to life starts without one: what it lost
## unseen isn't shown.
func _drain_bar(health_ratio: float) -> void:
	var frame := Engine.get_process_frames()
	if not alive or frame - _drain_frame > 2:
		_bar_drain.reset()
	_drain_frame = frame
	var end := clampf(_bar_drain.step(hp, max_hp, get_process_delta_time()) / max_hp, 0.0, 1.0)
	var lost := end - health_ratio
	_drain_fill.visible = lost > 0.002
	if _drain_fill.visible:
		_drain_fill.scale.x = lost
		_drain_fill.position.x = bar_width * (health_ratio + lost * 0.5 - 0.5)
		_drain_mat.albedo_color = _bar_drain.color()


## Health this unit is about to lose (a kit that puts damage off): the dark end
## of its bar.
func owed_health() -> float:
	return 0.0


func _bar_color() -> Color:
	return team_color.lightened(0.15)


## Hides enemy units the player's team can't see. Presentation only: the
## simulation keeps running for hidden units. False when it hid this unit.
func _apply_fog() -> bool:
	var p = Game.player
	if p == null or not is_instance_valid(p):
		if Game.spectating:
			# A spectator: puppets don't simulate, so dead champions are
			# hidden here; the chosen team's fog hides what it can't see.
			var vt := Game.spectate_team
			visible = _shown_when_seen() and (vt < 0 or vt == team or Game.can_see(vt, self))
			return visible
		return true
	if Game.is_eliminated(p.team):
		visible = _shown_when_seen()
		return visible
	if p.team == team:
		return true
	visible = _shown_when_seen() and Game.can_see(p.team, self)
	return visible


## Whether this unit would be drawn if it were in sight (dead champions aren't;
## a destroyed structure isn't either: its rubble, StructureDebris, stands in).
func _shown_when_seen() -> bool:
	return alive if is_structure else true


static func make_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.8
	return m


static func make_overlay_mat(c: Color, priority: int) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = c
	m.no_depth_test = true
	m.render_priority = priority
	return m


static var _bar_quads := {}
static var _bar_mats := {}


## The one quad of `size` every health and mana bar shares. Never change it.
static func bar_quad(size: Vector2) -> QuadMesh:
	if not _bar_quads.has(size):
		var q := QuadMesh.new()
		q.size = size
		_bar_quads[size] = q
	return _bar_quads[size]


## make_overlay_mat, shared by every bar part whose color never changes.
static func bar_mat(c: Color, priority: int) -> StandardMaterial3D:
	var key := [c, priority]
	if not _bar_mats.has(key):
		_bar_mats[key] = make_overlay_mat(c, priority)
	return _bar_mats[key]


static func make_ground_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = c
	return m


## Stencil value written by units that must not set off the see-through-walls
## silhouette (Champion._apply_xray) when they stand in front of a Voyager.
const XRAY_STENCIL := 1


## Makes every opaque mesh under `root` write XRAY_STENCIL where it is drawn.
## The silhouette shader skips those pixels, so it shows only where a tower,
## wall or other terrain hides a Voyager, never where a Voyager's own robe or
## body (or another unit) is in front of its legs and arms.
static func mark_xray_blocker(root: Node) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		# A sculpted Voyager mesh (SculptedBody) has a material per surface.
		var mats := [mi.material_override]
		if mi.mesh != null:
			for s in mi.mesh.get_surface_count():
				mats.append(mi.get_surface_override_material(s))
		for m in mats:
			while m is BaseMaterial3D:
				if m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and m.stencil_mode != BaseMaterial3D.STENCIL_MODE_CUSTOM:
					m.stencil_mode = BaseMaterial3D.STENCIL_MODE_CUSTOM
					m.stencil_flags = BaseMaterial3D.STENCIL_FLAG_WRITE
					m.stencil_compare = BaseMaterial3D.STENCIL_COMPARE_ALWAYS
					m.stencil_reference = XRAY_STENCIL
				m = m.next_pass
