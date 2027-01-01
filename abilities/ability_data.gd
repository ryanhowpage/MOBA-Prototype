class_name AbilityData
extends Resource
## One ability. `kind` picks the behavior; the other fields tune it.
## skillshot: a straight projectile that hits the first enemy unit it touches.
## dash:      moves the caster toward the cursor, up to cast_range. With `pass_hit`,
##            it hits every enemy it passes through.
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
##             `duration` seconds, and the caster gets `resist_buff` Kinetic
##             Resist and Energy Resist for as long (Keel's Last Line).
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
##             `ride_speed` meters per second and can't act until it
##             gets there. See abilities/corridor_effect.gd.
## ally_link: links the ally nearest the cursor within cast_range for
##             `duration` seconds (max_links allies with a talent): they take
##             damage_cut_pct less damage and get the caster's passive speed.
##             Recast while linked to reel every linked ally to the caster's
##             side (like ally_pull, with pull_share and `damage` as a shield).
## beacon:    plants a star at the cursor (up to cast_range) for `duration`
##             seconds (abilities/construct.gd). Allies within beacon_range who
##             move toward it get move_speed_pct; each gets a `damage` shield
##             the first time it reaches the star. When it ends, enemies within
##             `radius` are stunned for stun_duration.
## scatter:   the caster breaks into a flock for `duration` seconds: it can't
##             be targeted, moves move_speed_pct faster, and can't attack or
##             cast. With phase_after > 0 it is hidden that long after it reforms.
## reform:    blinks next to the enemy nearest the cursor within cast_range
##             that carries the caster's Flock Mark and hits it for `damage`.
##             If that target dies within 3 s, refund_on_kill of the cooldown
##             comes back.
## flock_strike: after `delay`, dashes through the enemy champion nearest
##             the cursor within cast_range (hitting it once), then the flock
##             passes through it `passes` times, pass_interval apart, each
##             hit for `damage`.
## wall:      after `delay`, raises a wall wall_length long at the cursor (up
##             to cast_range), across the line from the caster, for `duration`
##             seconds. Enemy skillshots and attack projectiles that cross it
##             stop; units walk through. Allies on the caster's side within
##             3 m regenerate regen_pct of their max health per second.
## dock_ring: after `delay`, builds a ring of `radius` around the caster for
##             `duration` seconds. Enemies inside are pushed to its edge, enemy
##             shots from outside stop at it, and allies inside heal
##             ring_heal_pct of their max health over its duration.
## global_sight_cap: every living enemy champion, anywhere, has its sight
##             capped at `sight_cap_radius` meters for `sight_cap_duration`
##             seconds (Wane's Nightfall). Wards, towers and minions still see.
## pet_leap:  the caster's pet (ChampionData.pet, entities/pet.gd) crouches for
##             `delay` seconds, then leaps at the enemy nearest the cursor
##             within cast_range of the caster, rams it (damage, slow) and
##             stays on it for `duration` seconds. Needs the pet up.
## pet_frenzy: for `duration` seconds the pet gets attack_speed_pct and
##             move_speed_pct, and its rams slow (slow_pct, slow_duration),
##             cut healing (heal_cut_pct) and heal the caster (owner_heal_share).
##             With the pet down, the caster gets the attack speed instead.
## pet_heel:  the pet dashes back to the caster and both are shielded for
##             `duration` seconds. With the pet down it rebuilds at once at
##             rebuild_hp_share health, and the cooldown is rebuild_cooldown_mult
##             times longer. Each rank cuts the pet's reboot by
##             pet_respawn_cut_per_rank seconds.
## pet_grow:  after `delay` seconds the pet grows for `duration` seconds:
##             pet_scale size, pet_bonus_hp more health, its rams hit every
##             enemy within `radius` of the target, its first ram on each enemy
##             champion stuns for stun_duration, and it can't be slowed.
##             Needs the pet up.
## cone:       instantly hits every enemy within `cast_range` meters in front
##             of the caster, inside a `cone_angle`-degree wedge toward the
##             cursor (Ion's Static Fan). See abilities/cone_effect.gd.
## wave:       a wide front `width` meters across that travels `cast_range`
##             meters at `speed`, hitting every enemy it passes once (Ion's
##             Ion Storm). A Skillshot with a flat front; see skillshot.gd.
## trail_charge: charges toward the cursor up to cast_range at `speed`. The
##             first enemy Voyager it reaches takes `damage` and is stunned
##             for stun_duration, and the charge stops there. The path it
##             covered freezes into a line hazard (abilities/line_hazard.gd)
##             trail_width wide for trail_duration seconds that slows enemies
##             on it by trail_slow_pct (Comet's Long Burn).
## route_line: draws a line cast_range long from the caster toward the cursor,
##             trail_width wide, for `duration` seconds. Allied Voyagers on it
##             take damage_cut_pct less damage (Meridian's Draw Route).
## waypoint:  places a marker at the cursor (up to cast_range) for `duration`
##             seconds; casting again while it stands blinks the caster to it
##             once (Meridian's Waypoint).
## meridian_line: a line line_length long across the cursor (up to cast_range
##             away), trail_width wide, for `duration` seconds. Allied Voyagers
##             who cross it are cleansed (with `cleanses`) and shielded for
##             `damage` once each; enemies on it are slowed by slow_pct
##             (Meridian's Prime Meridian).
## supply_drop: after `delay`, a crate (abilities/pickup.gd) lands at the
##             cursor (up to cast_range). The first allied Voyager to touch it
##             gets it: heal crate_heal, shield crate_shield (for `duration`
##             s) or crate_speed_pct move speed (for `duration` s), each +
##             crate_per_rank per rank and ap_ratio of the caster's Energy
##             (heal and shield). Which type comes next cycles (Capcom's
##             Manifest passive). With drop_all, one crate of each type lands
##             around the caster at once, crate_power times as strong, and
##             allies within aura_radius receive aura_share of all three effects.
## homing_beacon: crates track the tagged ally while falling and open on landing.
## fortify:    the caster gets resist_buff Kinetic Resist and Energy Resist
##             for `duration` seconds (Accretor's Dense).
## ram:        charges toward the cursor up to cast_range at `speed`. Every
##             enemy within `radius` of the caster's path is hit once (damage,
##             crowd control) and knocked `knockback` meters: straight ahead
##             along the charge, or out to the side with knock_aside (Q.U.I.N.N.'s
##             Ram, Accretor's Roll).
## anchor:     after `delay`, roots the caster and every enemy within `radius`
##             for `duration` seconds; the caster takes damage_cut_pct less
##             damage while anchored (Q.U.I.N.N.'s Drill Anchor).
## gather:     pulls every one of the caster's pickups within cast_range to it
##             at `speed`; each piece hits every enemy it passes once for the
##             damage (Accretor's Gather), and the caster collects it.
## belt_lend: moves the caster's orbiting belt (passive effect "orbit_belt",
##             abilities/orbit_belt.gd) to the ally nearest the cursor within
##             cast_range for `duration` seconds (Oort's Lend Belt).
## belt_grow: for `duration` seconds the caster's belt grows to belt_shards
##             shards on a ring belt_radius meters out; every enemy skillshot
##             that crosses into it from outside breaks one, and so does an enemy
##             Voyager's basic attack every belt_attack_gap seconds (Oort's
##             Heliopause).
## storm:      wraps the ally nearest the cursor within cast_range (or the
##             caster) in a storm of `radius` for `duration` seconds
##             (abilities/ally_storm.gd). With storm_push_every 0 enemies who
##             enter are pushed straight back out; above 0, every that many
##             seconds enemies inside are pushed to its rim and take `damage`
##             (Gyre's Storm Wall and Great Red Spot).
## flashover:  ignites every trail the caster has burning
##             (abilities/trail_zone.gd): each enemy standing on one takes
##             `damage` once (Cinder's Flashover).
## burnout:    dashes up to cast_range toward the cursor and hits up to
##             max_hits enemy Voyagers within width/2 of the path for `damage`
##             each; its trail lasts trail_duration seconds (Cinder's Burnout).
## Any dash with trail_duration above 0 leaves a trail along its path that
## slows enemies on it by trail_slow_pct and burns them for trail_dps per
## second (Oort's Glide leaves frost).
## mirror:   sets a mirror (abilities/mirror.gd) at the cursor, up to
##             cast_range, for `duration` seconds; at most max_mirrors stand at
##             once (the oldest goes). The caster's attacks that pass within
##             mirror_reach of one bounce from it to the nearest other enemy
##             within mirror_bounce_range (Voyagers first) for mirror_share of
##             the damage; a laser passing one branches (Photon's Place Mirror).
## mirror_step: blinks to the caster's mirror nearest the cursor within
##             cast_range and refreshes its timer (Photon's Lightstep).
## laser:     after `delay`, a beam cast_range long and `width` wide fires
##             from where the caster stood toward the cursor and hits every
##             enemy in it once. Each of the caster's mirrors it passes sends a
##             branch up to branch_range toward the nearest enemy Voyager
##             (abilities/light_beam.gd; Photon's Laser).
## mirror_plate: for `duration` seconds, the next enemy skillshot that
##             reaches the caster flies back at whoever threw it, as the
##             caster's own (Albedo's Mirror Plate).
## dome:      a `radius` dome at the cursor (cast_range 0: on the caster) for
##             `duration` seconds (abilities/vision_dome.gd). dome_blind:
##             enemies inside can't see out (their sight shrinks to the dome),
##             take `damage` once when it goes up and are slowed while inside
##             (Albedo's White Out). dome_conceal: allies inside are hidden
##             from enemies outside it and heal `damage` per second (Mirage's
##             Oasis).
## decoy:     a decoy (entities/decoy.gd) of the ally nearest the cursor
##             within cast_range (or the caster) for `duration` seconds. It
##             copies their movement, and enemies attacking them switch to it
##             (Mirage's Double).
## delayed_shot: a shot aimed at the cursor (up to cast_range) that arrives
##             `delay` seconds later, hitting every enemy within `radius` of
##             the spot, and reveals it for reveal_duration (Tachyon's Lead
##             Shot). See abilities/delayed_strike.gd.
## beam:       after `delay` (a thin aiming line), an instant line cast_range
##             long and `width` wide from the caster toward the cursor, hitting
##             every enemy on it once (Quasar's Pulse). With an active lens
##             (kind "lens") the beam runs to the lens first, then bends 90
##             degrees toward the cursor's side. See abilities/beam_effect.gd.
## lens:       places a lens at the cursor (up to cast_range) for `duration`
##             seconds; the caster's next beam bends at it (Quasar's Lensing).
## channel_beam: after `delay`, the caster channels a beam cast_range long
##             for `duration` seconds, rooted; `damage` is per second, dealt in
##             ticks. It sweeps toward the cursor (a move order steers it) at
##             sweep_speed degrees a second (Quasar's Quasar). A stun, silence,
##             knock-up or stasis ends it.
## replay:     for `duration` seconds every auto-attack is replayed echo_delay
##             seconds later for replay_share of its damage (Tachyon's
##             Causality Loop).
## dual_stance: for `duration` seconds the caster is in both stances at once
##             (Solstice): abilities with a night_variant use Day's damage and
##             Night's control together.
## orbit_lock: tethers the caster to the enemy Voyager nearest the cursor within
##             cast_range for `duration` seconds (Perihelion's Orbit Lock): the
##             caster is dragged back whenever it gets more than leash_range
##             from them and deals damage_amp_pct more damage to them.
## parry:      for `duration` seconds the next attack or ability hit from an
##             enemy Voyager (or pet) is blocked and its source is stunned for
##             stun_duration (Equinox's Parry).
## even_scales: for `duration` seconds the caster and the enemy Voyager
##             nearest the cursor within cast_range keep their health shares
##             within health_gap of each other: whoever is higher loses health
##             (true damage, at most scales_rate of its max health per
##             second) down to the other's share + health_gap.
## long_jump:  the caster leaps out of sight for `delay` seconds (untargetable,
##             can't act) and lands at the cursor, up to cast_range away; a
##             `radius` circle there is telegraphed for the whole jump and hits
##             on landing (Parsec Jump). See abilities/duel_kits.gd.
## flare_aura: for `duration` seconds the caster burns every enemy within
##             `radius` of it for `damage` per second, in 0.5 s ticks, as it
##             moves (Perihelion's Heat Flare).
## ally_swap: trades places with the allied Voyager nearest the cursor within
##             cast_range, instantly (Ansible's Swap).
## quantum_pair: for `duration` seconds the caster and its Linked ally (or the
##             ally nearest the cursor within cast_range) split all damage
##             either takes, `split_share` going to the other, and both get
##             move_speed_pct (Ansible's Quantum Pair; abilities/entangle.gd).
## bounce_signal: a signal flies to the unit nearest the cursor within
##             cast_range (allied Voyager or enemy), then hops `bounces` more
##             times to the nearest unit it hasn't touched within
##             bounce_range. Allies are healed and enemies hit for `damage`
##             (Cadence's Carrier; abilities/signal_hop.gd).
## broadcast: for `duration` seconds the caster's ally abilities also reach
##             every allied Voyager within ally_radius of it (Cadence's Broadcast).
## planet_align: every planet the caster owns fires at the nearest enemy
##             within `radius` of it for `damage`; an enemy hit by more than
##             one takes extra_shot_share from each extra planet (Orrery's
##             Align; abilities/planet_orbiter.gd).
## planet_spin: for `duration` seconds the caster's planets spin fast and hit
##             enemies they touch for `damage` (each enemy at most every
##             0.6 s), and the caster and every ally carrying one get
##             move_speed_pct (Orrery's Spin).
## grand_orrery: every allied Voyager gets `planets` planets for `duration`
##             seconds (Orrery's Grand Orrery).
## mark_step:  dashes at `speed` to the enemy nearest the cursor within
##             cast_range that carries the caster's marks (StackMarks), then
##             adds marks_on_arrive more (Sable's Step).
## nightfall:  every enemy within `radius` of the caster that carries its
##             marks takes, for each mark, `damage` (+ ratios) plus a 1/count
##             share of the caster's Mark detonation, and the marks are spent
##             (Sable's Nightfall).
## rail_slide: dashes at `speed` to the enemy nearest the cursor within
##             cast_range that the caster has magnetized (Magnetize), hits
##             it for `damage` on arrival and refreshes the charge on it
##             (Ferrite's Rail Slide).
## slip:       dashes cast_range toward the cursor, hitting every enemy within
##             `width` of the path once for `damage` (Redshift's Slip).
## image_swap: swaps places with the caster's afterimage (entities/
##             afterimage.gd); needs one standing (Redshift's Recall Image).
## midnight: after delay, the caster strikes each of its clocks within radius.
## paint:      a ground spot at the cursor (up to cast_range), struck `delay`
##             later for `damage` within `radius`. Recast within recast_window
##             for up to paint_spots spots; a later strike of the same cast on
##             the same unit deals paint_repeat_mult (Payload's Paint;
##             abilities/payload_kit.gd).
## overwatch:  attack_speed_pct for `duration`; meanwhile every pending and
##             new strike of the caster lands strike_cut s sooner (Overwatch).
## evac:       dashes cast_range toward the cursor and leaves a `radius` zone
##             where it started for `duration` s that slows enemies inside by
##             slow_pct for slow_duration (Evac).
## pod_spike:  a cast_range line strike `width` wide in front of the caster;
##             a target whose back the caster stands in is hit again
##             back_hit_share as hard (Drogue's Pod Spike;
##             abilities/drogue_kit.gd).
## radar_blackout: unseen for `duration` (attacking or casting ends it); the
##             next attack within buff_duration slows by slow_pct for
##             slow_duration (Radar Blackout).
## ripcord:    removes the caster's slows, then dashes cast_range (Ripcord).
## drop:       picks the enemy Voyager nearest the cursor within cast_range,
##             flies out of sight for flight_time while a warning ring follows
##             it, then lands on it (or on where it was last seen) for
##             `damage` within `radius` (Drop).
## gut_hook:   two stabs `stab_delay` apart on the enemy nearest the cursor
##             within cast_range; the second deals slowed_bonus more to a
##             slowed target; slow_pct > 0 slows on the first stab (Stowaway's
##             Gut Hook; abilities/stowaway_kit.gd).
## stow:       hides inside a lane minion (either team, not cannon or super)
##             within cast_range for `duration` s, moving with it; recast to
##             hop to another within hop_range (`hops` times) or to leave. If
##             the minion dies she pops out stunned for stun_duration (Stow).
## jump_ship:  leaps onto the enemy nearest the cursor within cast_range
##             (stowed_cast_range from inside a minion) for `damage` and a
##             silence_duration silence (Jump Ship).
## breakout:   marks the enemy Voyager nearest the cursor within cast_range for
##             `duration` s; recast (`bursts` times) to burst out of the minion
##             within burst_range of it nearest the caster, straight onto it,
##             for `damage`. A takedown on it refunds mark_takedown_refund of
##             the cooldown (and gives takedown_camo s of camouflage) (Breakout).
## target_shot: a homing shot at the enemy Voyager nearest the cursor within cast_range.
## light_delay: marks the enemy Voyager nearest the cursor within cast_range
##             for `delay` seconds (a Construct "delay"); then the caster
##             reappears behind it and hits it for `damage`, +slip_bonus for
##             each of the caster's Slip hits on it meanwhile (Light Delay).
## lock_point: a gravity buoy flies toward the cursor and stops at the first
##             enemy Voyager within `width` of its path (or at cast_range);
##             after `delay` it collapses: a `radius` circle that hits for
##             `damage`, pulls center_pull meters inward and applies the
##             slow (Lagrange's Lock Point; abilities/orbit_kit.gd).
## co_orbit:   shields the allied Voyager nearest the cursor anywhere on the
##             map (or the caster) for `damage` (+ bonus_hp_ratio of the
##             caster's bonus health) for `duration` s; the caster also gets
##             ally_self_share of it when within ally_share_range, and
##             move_speed_pct for haste_duration. The ally is Co-Orbiting for
##             coorbit_time s (Lagrange's Co-Orbit).
## mooring_line: reels the caster up to cast_range toward the cursor at
##             `speed`; the first enemy Voyager within `width` of the path
##             stops it, takes `damage` and the knock-up. Where it stops it
##             leaves a Mooring buoy (entities/mooring_buoy.gd): mooring_sight
##             m of sight for mooring_life s, mooring_max at a time
##             (Lagrange's Mooring Line).
## transfer_orbit: picks the allied Voyager, allied tower or own Mooring
##             nearest the cursor anywhere on the map, winds up for `delay` s
##             (rooted; coorbit_cut s less on a Co-Orbiting ally; a stun,
##             silence or knock-up cancels it and refunds windup_refund of the
##             cooldown), then flies flight_time s out of sight and lands
##             beside it (on a Mooring: at the cursor, anywhere within the
##             buoy's sight radius). The `radius` landing ring shows to every team the
##             whole time; enemies inside take `damage` and the knock-up,
##             allies get landing_cut_pct less damage for landing_cut_duration
##             s. With crew_transfer, one ally within 4 m rides along
##             (Lagrange's Transfer Orbit).
## medkit, team_shield, burn, jammer, cleanse, salvage_claw, transit, revive:
##             utility spells only (data/spell_data.gd, abilities/spell_runner.gd).
##
## Any ability that hits enemies (skillshot, area, engage_dash, hook, field,
## repulse, pin_shot, cone, wave) also applies `stun_duration` and `slow_pct` / `slow_duration` to
## each enemy it hits, plus `missing_hp_ratio` bonus damage (empower too),
## and the "Vision, grounding and shred" effects below.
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
var slot: String:
	get: return key
@export var display_name := "Ability"
@export_enum("skillshot", "dash", "area", "empower", "shield", "ally_shield", "ally_heal", "engage_dash", "hook", "field", "haste", "repulse", "blink", "ally_amplify", "stasis", "ally_stasis", "ally_dash", "grapple", "reveal", "medkit", "team_shield", "burn", "jammer", "cleanse", "salvage_claw", "transit", "revive", "ally_pull", "pin_shot", "corridor", "global_sight_cap", "pet_leap", "pet_frenzy", "pet_heel", "pet_grow", "ally_link", "beacon", "scatter", "reform", "flock_strike", "wall", "dock_ring", "guard_allies", "cone", "wave", "trail_charge", "route_line", "waypoint", "meridian_line", "supply_drop", "fortify", "ram", "anchor", "gather", "belt_lend", "belt_grow", "storm", "flashover", "burnout", "orbit_lock", "parry", "even_scales", "long_jump", "flare_aura", "ally_swap", "quantum_pair", "bounce_signal", "broadcast", "planet_align", "planet_spin", "grand_orrery", "delayed_shot", "beam", "lens", "channel_beam", "replay", "dual_stance", "mirror", "mirror_step", "laser", "mirror_plate", "dome", "decoy", "mark_step", "nightfall", "rail_slide", "slip", "image_swap", "light_delay", "target_shot", "lock_point", "co_orbit", "mooring_line", "transfer_orbit", "ally_cleanse", "dust_bank", "veil_ring", "inversion", "wick", "seep", "crystallize", "phase_change", "midnight", "slide_step", "hot_mags", "pin_down", "twin_overclock", "totality", "eclipse_step", "full_eclipse", "clear_orbit", "kessler_syndrome", "turn_the_tide", "tidebind", "roche_limit", "unfurl", "tack", "solar_sail", "arc_turret", "blast_wall", "tripwire", "keystone", "paint", "overwatch", "evac", "pod_spike", "radar_blackout", "ripcord", "drop", "sprout", "thornhide", "overrun", "hornet_nest", "stinger_frenzy", "crossfire", "carapace_hatch", "commandeer", "bombard", "brood_shift", "whipcrack", "snag", "belay", "hard_over", "hitch_chain", "buffer", "drawbar", "runaway_train", "crackline", "steam_mantle", "blowhole", "cryovolcano", "javelin_of_jarvis", "circling", "fin_hop", "blood_trail", "chomp", "thrash", "deep_dive", "last_bite", "gut_hook", "stow", "jump_ship", "breakout", "spanner_swing", "clutch", "lug_wrench", "redline", "siren_pulse", "all_hands", "red_light", "red_alert", "close_pass", "delta_v", "retroburn", "escape_velocity", "flame_trench", "pad_down", "ignition", "go_for_launch", "pressure_cut", "overpressure", "vent_drag", "outer_door", "splitter", "rendezvous", "crossover", "undock", "shaped_charge", "blast_jump", "blast_mat", "controlled_demolition", "homing_beacon", "kit") var kind: String = "skillshot"
## Drone Druid form number used by cast visuals, icons and sounds.
@export var brood_slot := 0
@export var brood_health_pct := 0.0
@export var brood_cooldown_cut := 0.0
@export var brood_extra_spawn := false
@export var brood_sting := false
@export var brood_trample := false
## The Drone Druid's brood numbers (data, not code): Q spawn health bonus
## on R (brood_health_pct / brood_damage_pct, +per rank), Q Brood Maturity per
## Q rank (on Q), W buff
## KIN / health / attack speed with NRG ratios, E focus bonus damage, Bombard
## shield, Crossfire splash share. Durations use `duration`, ranges `radius`.
@export var brood_health_pct_per_rank := 0.0
@export var brood_maturity_pct := 0.0
@export var brood_damage_pct := 0.0
## Q Brood Shift passive: allied minions of the toggled brood near the Druid
## take this much less damage from Voyagers (+per rank; 0 before a Q rank).
@export var brood_guard_pct := 0.0
@export var brood_guard_pct_per_rank := 0.0
@export var brood_damage_pct_per_rank := 0.0
@export var brood_kin := 0.0
@export var brood_kin_per_rank := 0.0
@export var sapper_count := 0
@export var sapper_structure_count := 0
@export var sapper_sticky_time := 0.0
@export var sapper_sticky_damage := 0.0
@export var sapper_sticky_per_rank := 0.0
@export var sapper_sticky_ratio := 0.0
@export var sapper_structure_mult := 0.0
@export var sapper_cone := 0.0
@export var sapper_push := 0.0
@export var sapper_guard_arc := 0.0
@export var sapper_guard_cut := 0.0
@export var sapper_minion_range := 0.0
@export var sapper_hp_share := 0.0
@export var sapper_structure_damage := 0.0
@export var sapper_structure_per_rank := 0.0
@export var sapper_fuse_step := 0.0
@export var flyby_overshoot := 0.0
@export var flyby_facing_distance := 0.0
@export var flyby_second_window := 0.0
@export var flyby_second_distance := 0.0
@export var flyby_kick_distance := 0.0
@export var flyby_kick_speed := 0.0
@export var flyby_wall_stun := 0.0
@export var flyby_land_stun := 0.0
@export var flyby_pass_stun := 0.0

@export var brood_kin_ratio := 0.0
@export var brood_hp := 0.0
@export var brood_hp_per_rank := 0.0
@export var brood_hp_ratio := 0.0
@export var brood_as_pct := 0.0
@export var brood_as_pct_per_rank := 0.0
@export var brood_focus_pct := 0.0
@export var brood_focus_pct_per_rank := 0.0
@export var brood_shield := 0.0
@export var brood_shield_per_rank := 0.0
@export var brood_shield_ratio := 0.0
@export var brood_splash_pct := 0.0
@export_multiline var kit_text := ""
## Numbers for a kit in abilities/kits/: name -> one value, or one per rank.
## Talents may raise them by name. Read them with num().
@export var kit_nums: Dictionary = {}
## What it costs instead of mana, for the tooltip and its key ("{cost%} Health").
@export var cost_label := ""
## What a kit ability does, for the rules that ask: "damage" (it deals
## damage), "moves" (it moves the caster: grounded blocks it), "recast_moves"
## (its second press does), "area" (it hits everyone in an area) and
## "at_cursor" (it lands on a spot). "innate" is known from level 1 and takes no
## skill points. "aim_line", "aim_cone" and "aim_back" draw
## its aim (AbilityRangePreview). "looks_<kind>" keeps the cast effect and sound
## of a built-in kind ("looks_haste"; see look_kind). "stops_at_walls" ends a
## skillshot at the first wall (VoyagerKit.shot_hit hears of it).
## "farm": bots also use it on waves and camps, like the plain kind its aim
## is closest to (see farm_kind).
@export var kit_flags := PackedStringArray()
## Airlock: displacement distances, Chill Cut and Pressure Drop talent bonuses.
@export var push_distance := 0.0
@export var dash_distance := 0.0
@export var airlock_slow_all := 0.0
@export var airlock_door_bonus := 0.0
@export var cooldown := 6.0
@export var mana_cost := 40.0
## Base damage (or shield or heal amount) at rank 1. Grows with damage_per_rank.
@export var damage := 50.0
## Extra damage as a share of the caster's Kinetic.
@export var gemini_attack_bonus := 0.0
@export var gemini_bonus_per_rank := 0.0
@export var gemini_heal_missing := 0.0
@export var gemini_twin_health := 0.0
@export var gemini_twin_sight := 0.0
@export var gemini_twin_interval := 1.0
@export var ad_ratio := 0.0
## Extra damage (or shield) as a share of the caster's Energy (from items).
@export var ap_ratio := 0.0
## Extra damage (or shield) as a share of the caster's bonus Kinetic
## (Kinetic above its base for its level, from items and the like).
@export var bonus_ad_ratio := 0.0
## Extra damage (or shield) as a share of the caster's bonus Kinetic Resist
## plus bonus Energy Resist (above its base for its level, from items and the
## like). Ballast.
@export var resist_ratio := 0.0
## Extra damage (or shield) as a share of the caster's Pace: its bonus move
## speed (current move speed above its level-1 base) x 100, so +0.7 m/s from
## boots is 70 Pace. Meridian.
@export var pace_ratio := 0.0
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
## Seconds enemies hit count as isolated for the caster (Hush's Dead Air).
@export var signal_mark_duration := 0.0
## skillshot / hook: keeps flying through enemies, hitting each one once.
@export var pierce := false
## cone: the wedge's full width in degrees (60 = 30 to each side).
## A rectangular slam replaces the wedge when width is positive.
@export var rectangle_width := 0.0
## Rockfall's inner stun zone. Outside this zone only the slow applies.
@export var inner_radius := 0.0
@export var warning_lead := 0.0
@export var land_field_slow := 0.0
@export var blowout_radius := 0.0
@export var cone_angle := 60.0
## Full width of the center strip, in meters.
@export var band_width := 0.0
## True damage dealt to enemies centered inside the strip.
@export var band_true_damage := 0.0
## Share of the caster's kinetic power added to the strip hit.
@export var band_true_ad_ratio := 0.0
## cone: shields the caster for this share of its max health for each enemy
## Voyager the cone hits, for 2.5 s (Ion's Static Shield talent).
@export var shield_hp_per_champion_hit := 0.0

@export_group("Movement and buffs")
## hook: how far the enemy hit is pulled toward the caster, in meters.
@export var pull_distance := 0.0
## A dual-ended hook passes through minions and moves its caster on a Voyager hit.
@export var hook_lunge := 0.0
## hook: catching an enemy Voyager pulls it and the caster together, each half
## the way, so they meet in the middle at any distance. Minions and monsters,
## and anything caught while the caster can't be moved, use pull_distance.
@export var pull_meet := false
@export var follow_caster := false
@export var slow_field_duration := 0.0
@export var haste_fades := false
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
@export var reload_ad_ratio := 0.0
@export var slide_refund := 0.0
@export var gun_kin := 0.0
@export var gun_kin_per_rank := 0.0
@export var slide_camo := 0.0
@export var slide_cd_mult := 1.0
@export var takedown_extension := 0.0
@export var pin_stun := 0.0
## pin_shot: towers count as a wall to pin against.
@export var pin_on_towers := false
## corridor: every rider moves this many meters per second, whatever their
## own move speed, slows or boosts.
@export var ride_speed := 13.0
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

@export_group("Vision, grounding and shred")
## Each enemy champion hit sees at most this many meters for
## sight_cap_duration seconds (0 = off). Also read by global_sight_cap.
@export var sight_cap_radius := 0.0
@export var sight_cap_duration := 0.0
## Each enemy hit can't dash, blink or engage-dash for this many seconds.
## A field grounds everyone inside it on every tick.
@export var ground_duration := 0.0
## Each enemy hit gets shred_stacks stacks of armor shred, each cutting
## shred_pct of its armor, up to shred_max_stacks, for shred_duration seconds.
@export var shred_pct := 0.0
@export var shred_stacks := 1
@export var shred_max_stacks := 4
@export var shred_duration := 4.0
## An enemy hit that dashed or blinked within the last dash_punish_window
## seconds is stunned for dash_punish_stun seconds (instead of only slowed).
@export var dash_punish_stun := 0.0
@export var dash_punish_window := 2.0
## skillshot: apply the range to target centers, even on its final physics
## step, so a target just past max range is never clipped (Long Feedback).
@export var strict_shot_range := false
## blink: the closest enemy within `land_hit_radius` of the landing spot takes
## the ability's damage (Hush's Signal Jump).
@export var blink_land_hit := false
@export var land_hit_radius := 0.0
## A kill or assist on an enemy Voyager within this many seconds of casting
## resets the cooldown (one charge for charged abilities), once per cast.
@export var takedown_reset_window := 0.0
## blink: the spot you leave bursts after `delay` seconds, hitting every
## enemy within `radius` for the ability's damage.
@export var blink_burst := false
## haste: also lifesteal_buff_pct lifesteal on your attacks for `duration`;
## when it ends you lose end_hp_cost_pct of your current health (never lethal).
@export var lifesteal_buff_pct := 0.0
@export var end_hp_cost_pct := 0.0
@export_group("New Voyagers (BETA)")
## skillshot: also shields the first ally it passes through for this much.
@export var ally_pass_shield := 0.0
@export var ally_pass_shield_per_rank := 0.0
## skillshot: hits this many enemies before stopping (0 = the pierce flag
## decides: one, or all).
@export var max_hits := 0
## skillshot: fires this many shots in a fan spread_deg wide. A target hit by
## more than one takes extra_shot_share of the damage from each extra shot.
@export var shots := 1
@export var spread_deg := 0.0
@export var extra_shot_share := 0.5
## Damage also grows with this share of the caster's max health.
@export var target_max_hp_ratio := 0.0
@export var max_hp_ratio := 0.0
## skillshot: an enemy champion hit makes the caster's next wall go up this
## many seconds faster.
@export var wall_speedup := 0.0
## ally_shield: also removes slows from everyone it lands on.
@export var removes_slows := false
## ally_shield: allies within ally_radius of the target (not the target)
## get this share of the shield.
@export var splash_share := 1.0
## ally_link: damage reduction on linked allies, and how many at once.
@export var damage_cut_pct := 0.0
@export var damage_cut_pct_per_rank := 0.0
@export var max_links := 1
## beacon: allies this close who move toward the star get move_speed_pct.
@export var beacon_range := 14.0
## beacon: the star can be planted again within this many seconds (0 = once).
@export var replant_window := 0.0
## scatter: hidden this long after reforming, unless next to an enemy.
@export var phase_after := 0.0
## reform: range when the target was revealed by Flock Mark (0 = cast_range).
@export var revealed_range := 0.0
## reform: share of the cooldown refunded if the target dies within 3 s.
@export var refund_on_kill := 0.0
## flock_strike: passes after the dash, and the time between them.
@export var passes := 3
@export var pass_interval := 0.25
## flock_strike: a takedown during it resets these ability keys' cooldowns.
@export var takedown_resets: PackedStringArray = PackedStringArray()
## Any takedown (kill or assist on an enemy Voyager) resets this ability's
## cooldown (Corvid's Scatter).
@export var reset_on_takedown := false
## The stun is a knock-up: hit enemies are thrown into the air for
## stun_duration (it acts as a stun and shows as airborne). Keel's Anchor Drop.
@export var geyser_landing_knockup := 0.0
## Geyser's Crackline and Cryovolcano: the knock-up each eruption applies
## (through GeyserKit's caps, not the generic stun).
@export var geyser_knockup := 0.0
@export var knockup := false
## ally_shield: the caster also dashes to the chosen ally at `speed` (Keel's
## Brace), and the target can be an allied minion as well as a Voyager. A
## rooted caster can't cast it.
@export var empower_dash_distance := 0.0
@export var dash_to_ally := false
## area: a shockwave past `radius` out to this many meters slows the enemies
## it reaches by shockwave_slow_pct for shockwave_slow_duration (no damage).
@export var shockwave_radius := 0.0
@export var shockwave_slow_pct := 0.0
@export var shockwave_slow_duration := 0.0
## wall: its length; whether it also stops enemy dashes that would cross it;
## regen for allies behind it.
@export var wall_length := 5.0
@export var blocks_dashes := false
@export var regen_pct := 0.0
## dock_ring: share of max health allies inside heal over its duration, and
## whether it cleanses them when it goes up.
@export var ring_heal_pct := 0.0
@export var ring_heal_pct_per_rank := 0.0
## engage_dash: also shields the caster for this much (plus bonus_hp_ratio of
## its bonus health) for `duration` seconds.
## Any other kind shields the caster for self_shield (plus bonus_hp_ratio of
## its bonus health) for `duration` seconds when cast (Coil's Polar Slam).
@export var self_shield := 0.0
@export var self_shield_per_rank := 0.0
## dual_stance (Solstice's Corona): the cast shield lasts this long and adds
## this share of NRG; for the whole stance the caster gains stance_ability_power
## NRG and stance_cdr_pct less cooldown on abilities cast during it.
@export var self_shield_duration := 0.0
@export var self_shield_ap_ratio := 0.0
@export var stance_ability_power := 0.0
@export var stance_cdr_pct := 0.0
## engage_dash: plus this much more shield for each enemy Voyager within
## `radius` of where it lands.
@export var self_shield_per_target := 0.0
@export var self_shield_per_target_per_rank := 0.0
## area (cast_range 0, landing on the caster): first pulls every enemy within
## this many meters in to melee range of the caster, so the area's delayed
## hit catches them (Coil's Attract talent). 0 = no pull.
@export var pull_in_radius := 0.0
## shield: also roots every enemy within `radius` of the caster for this many
## seconds (no walking, dashing or blinking; they can still attack and cast).
@export var root_duration := 0.0
## shield: also resets your attack timer, and your next auto-attack within
## this many seconds carries next_attack_root (Salvor's Hull Patch).
@export var next_attack_window := 0.0
## The auto-attack readied by next_attack_window roots its target for this
## many seconds.
@export var next_attack_root := 0.0
## shield: the caster gains this much max health for the rest of the match for
## each enemy Voyager the root catches (Ballast Plating).
@export var perm_hp_per_champion := 0.0
## area: when it lands, pulls every enemy it hits up to this many meters in
## toward the caster, stopping at melee range (Monolith's Grav Well). 0 = none.
@export var land_pull := 0.0
## area: while it charges (its delay), drags every enemy inside toward its
## center at this many meters per second, so they can't simply walk out
## (Monolith's Singularity). 0 = no drag.
@export var drag_speed := 0.0
## shield: when the shield runs out, it bursts for this share of whatever is
## left of it, as damage to every enemy within shield_burst_radius (Monolith's
## Mass Shell). 0 = no burst.
@export var shield_burst_share := 0.0
@export var shield_burst_radius := 3.0

@export_group("Lines and routes (BETA)")
## skillshot: where the shot stops (a hit or its full range), the path it
## flew stays on the ground as a line hazard for this many seconds that slows
## enemies crossing it by trail_slow_pct (Magnetar's Field Line).
## trail_charge: how long the frozen path lasts.
@export var trail_duration := 0.0
## Line hazards (trail, route, meridian): how wide the line is.
@export var trail_width := 1.2
## Breach Surge bonuses per cast. Each application expires independently.
@export var cast_buff_ad_pct := 0.0
@export var cast_buff_lifesteal := 0.0
@export var cast_buff_move_pct := 0.0
@export var cast_buff_duration := 0.0
## Line hazards: the slow on enemies standing on the line, and how long it
## lingers after they step off.
@export var trail_slow_pct := 0.0
@export var trail_slow_linger := 0.6
## meridian_line: the line's length (it runs across the cast direction).
@export var line_length := 20.0
## shield: when its duration ends, enemies within expire_slow_radius of the
## caster are slowed by expire_slow_pct for expire_slow_duration (Comet's
## Frost Shell). 0 = nothing.
@export var expire_slow_pct := 0.0
@export var expire_slow_radius := 2.5
@export var expire_slow_duration := 1.5
## area: when it lands, every enemy it hit is pulled up to this many meters
## toward the circle's center (Magnetar's Attract). 0 = none.
@export var center_pull := 0.0
## meridian_line: how long the shield on allies who cross it lasts.
@export var shield_duration := 2.5
## meridian_line: a burst of damage to enemies standing on the line
## line_burst_delay s after it is drawn: line_burst (+line_burst_per_rank)
## + line_burst_ap_ratio x Energy + line_burst_pace_ratio x Pace. 0 = none.
@export var line_burst := 0.0
@export var line_burst_per_rank := 0.0
@export var line_burst_ap_ratio := 0.0
@export var line_burst_pace_ratio := 0.0
@export var line_burst_delay := 0.5
## waypoint: when the recast blink fires, a marker is left where the caster
## stood and, after `delay`, the marker and the waypoint each send out a
## shockwave (`radius`, `damage`, slow_pct for slow_duration). An enemy hit by
## both takes the second at repeat_hit_share. A route (trail_width wide, for
## trail_duration s) joins the two points.
@export var repeat_hit_share := 0.5
## decoy (Double, and Shimmer's decoy at Double's rank): the decoy attacks
## nearby enemies (Voyagers first) for decoy_attack_share of its copied ally's
## Kinetic, taunts enemy Voyagers within taunt_radius for taunt_duration
## (+taunt_per_rank) when it appears, and every enemy that hits it takes
## feedback_damage (+feedback_per_rank) + feedback_ap_ratio x the caster's
## Energy as energy damage, at most once per feedback_interval s each.
@export var decoy_attack_share := 0.0
@export var pulse_share := 0.0
@export var taunt_radius := 0.0
@export var taunt_per_rank := 0.0
@export var feedback_damage := 0.0
@export var feedback_per_rank := 0.0
@export var feedback_ap_ratio := 0.0
@export var feedback_interval := 0.5
## wall: enemy shots stop at it. False makes it a fence that only stops
## enemy dashes (Meridian's Fence).
@export var blocks_shots := true
@export_group("Pickups, sight and momentum")
## supply_drop: what each crate type gives, before ranks and ratios.
@export var crate_heal := 0.0
@export var crate_shield := 0.0
@export var crate_speed_pct := 0.0
## supply_drop: added to crate_heal and crate_shield per rank above 1.
@export var crate_per_rank := 0.0
## supply_drop: seconds a crate stays on the ground once it lands.
@export var crate_life := 10.0
## supply_drop: drops one crate of every type around the caster at once.
@export var drop_all := false
## supply_drop: crates from this cast are this many times as strong.
@export var crate_power := 1.0
## Resupply grants this share of each crate to allied Voyagers inside aura_radius.
@export var aura_share := 0.0
@export var aura_radius := 0.0
## Homing Beacon multiplies the contents of crates delivered before expiry.
@export var beacon_power_bonus := 0.0
## ram: knocks enemies out to the side of the charge instead of ahead of it.
@export var knock_aside := false
@export_group("Tachyon, Quasar, Solstice (BETA)")
## empower: the empowered attack reaches this share farther than your
## normal attack range (0.25 = 25% more) while it is ready (Beepis's
## Charged Slug).
@export var empower_range_pct := 0.0
## empower: the empowered attack echoes, hitting its target again echo_delay
## seconds later for this share of its damage (Tachyon's Echo Round).
@export var echo_share := 0.0
## empower / replay: seconds between an attack and its echo or replay.
@export var echo_delay := 1.0
## replay: share of each attack's damage its replay deals.
@export var replay_share := 0.0
@export var replay_share_per_rank := 0.0
## dash / blink: goes away from the cursor instead of toward it.
@export var backward := false
## dash: the caster's next auto-attack is a Pre-fire (lands instantly).
@export var prefire_next := false
## delayed_shot: the spot it lands on is revealed this long, and so is every
## enemy it hits.
@export var reveal_duration := 0.0
## channel_beam: how fast the beam turns toward the cursor, in degrees a second.
@export var sweep_speed := 35.0
## blink: the spot you land on bursts after `delay`, hitting every enemy
## within `radius` for the ability's damage (Solstice's Twilight).
@export var arrival_burst := false
## Casting switches the caster's stance between Day and Night (Solstice).
@export var swaps_stance := false
## Solstice: the ability as it is cast in Night stance. Ranked with this one
## (same rank, same talents). In dual stance an ability of the same kind is cast
## with Day's numbers plus Night's slows, roots and stuns; one of another kind
## is cast both ways.
@export var night_variant: AbilityData = null
@export var form_variant: AbilityData
## The second form's name on this variant, for the Voyager pages ("Cannon").
@export var form_label := ""
@export var field_reach := 0.0
@export var field_limit := 0
@export var field_tick_ap_ratio := 0.0
@export var residue_gain := 0
@export var pull_speed := 0.0
@export var shell_min_stacks := 0
@export var execute_stacks := 0
@export var missing_health_bonus_cap := 0.0
@export var shatter_assist_window := 0.0
@export var per_stack_execute := 0.0
@export var empower_window := 0.0
@export var jump_range := 0.0
@export var execute_threshold := 0.0
@export var execute_threshold_per_rank := 0.0
@export var per_stack_damage := 0.0
@export var per_stack_damage_per_rank := 0.0
@export var per_stack_ap_ratio := 0.0

## Picks a variant effect recipe: FxCatalog uses "<champion>:<key>/<variant>"
## when it has one (Solstice's Night casts: "night"; both at once: "dual").
@export var fx_variant := ""
@export_group("Duelists (Perihelion, Equinox, Parsec)")
## On cast: the caster takes this share less damage for self_damage_cut_duration s.
@export var self_damage_cut_pct := 0.0
@export var self_damage_cut_duration := 0.0
## On cast: the caster heals this share of its missing health (Aphelion).
@export var self_heal_missing_pct := 0.0
## Each hit heals the caster for this share of the damage dealt, but only
## while the caster's health share is below the target's (Balance Cut).
@export var heal_share_if_lower := 0.0
## Each enemy hit is taunted for this many seconds: it must attack the caster
## and can't cast or move on its own (Bulwark).
@export var taunt_duration := 0.0
## orbit_lock: extra damage the caster deals to the locked target.
@export var damage_amp_pct := 0.0
## even_scales: the widest gap in health share the two may have, and how
## fast (share of max health per second) the one ahead is pulled down.
@export var health_gap := 0.1
@export var scales_rate := 0.24
## area: only hits enemies the caster has magnetized (Ferrite's Slam).
@export var magnetized_only := false
## shield: while it lasts, an enemy the caster magnetized that hits the
## caster is slowed by magnet_slow_pct for magnet_slow_duration (Ferrite's
## Polarity Shield).
@export var magnet_slow_pct := 0.0
@export var magnet_slow_duration := 1.5
## mark_step: marks added to the target on arrival.
@export var marks_on_arrive := 0
## light_delay: bonus damage share for each Slip hit on the target during
## the delay (0.3 = +30% each).
@export var slip_bonus := 0.0

@export_group("Icebelt, storms and trails (BETA)")
## dash / burnout: trail_duration above leaves a trail along the path (0 =
## none; Cinder's passive gives Cinder's dashes their own), this wide, slowing
## enemies on it by trail_slow_pct and burning them for trail_dps a second.
@export var trail_dps := 0.0
## belt_grow: shards and ring radius while it lasts.
@export var belt_shards := 8
@export var belt_radius := 3.0
## belt_grow: seconds between two basic attacks the big ring stops (0 = none).
@export var belt_attack_gap := 0.0
## storm: 0 pushes out every enemy who enters; above 0, every this many
## seconds enemies inside are pushed to the rim and take `damage`.
@export var storm_push_every := 0.0
## Each enemy hit also burns for this much (flat) over burn_duration seconds.
@export var burn_flat := 0.0
@export var burn_flat_per_rank := 0.0
@export_group("Light and mirrors (BETA)")
## mirror: how many of the caster's mirrors can stand at once.
@export var max_mirrors := 2
## mirror: share of an attack's damage each bounce deals, how far a bounce
## reaches and how close the attack's path must pass a mirror's center.
@export var mirror_share := 0.0
@export var mirror_share_per_rank := 0.0
@export var mirror_bounce_range := 6.0
@export var mirror_reach := 1.5
## haste: while it lasts, the caster's attacks bounce this many more times
## off a mirror (Photon's Focus).
@export var mirror_bounces := 0
## laser: how far each mirror branch reaches.
@export var branch_range := 14.0
## dome: enemies inside can't see out of it, take `damage` once when it goes
## up, and are slowed by slow_pct while inside (White Out).
## Delayed line cast, fixed-time hop and shared shelter traits.
@export var projectile_windup := 0.0
@export var leap_seconds := 0.0
@export var self_shield_share := 1.0
@export var dome_hp := 0.0
@export var dome_hp_per_rank := 0.0
@export var dome_hp_ratio := 0.0
@export var dome_hp_mult := 1.0
@export var dome_dr := 0.0
@export var dome_push_time := 0.0
@export var dome_blind := false
## dome: allies inside are hidden from enemies outside it and heal `damage`
## (ranked, plus ratios) per second (Oasis).
@export var dome_conceal := false
## haste: for `duration`, enemy skillshots pass through the caster (Mirage's
## Fade).
@export var ghost := false

@export_group("Signal and orbit Voyagers (BETA)")
## skillshot: an enemy Voyager hit is revealed for this many seconds.
@export var reveal_on_hit := 0.0
## hitch_chain: enemies linked by Coupler share crowd control for this share
## of its duration, also when Runaway Train linked them.
@export var cc_share := 0.0
@export var cc_share_per_rank := 0.0
## skillshot: your Linked ally (Ansible's Paired) is healed for this share of
## the damage the hit deals.
@export var link_heal_share := 0.0
## ally_shield: with no other ally near the cursor, it lands on your Linked
## ally instead of only you.
@export var prefer_link := false
## quantum_pair: share of the damage either one takes that goes to the other.
@export var split_share := 0.5
## bounce_signal: extra hops after the first target, and their reach.
@export var bounces := 2
@export var bounce_range := 5.0
## haste: with zone_radius above 0 it lands on every allied Voyager within
## that many meters of the cursor (up to cast_range away) instead of one ally.
@export var zone_radius := 0.0
## field: allied Voyagers inside regenerate this share of max health per
## second (Mender Pylon).
@export var ally_heal_max_hp_pct := 0.0
## ally_dash: on arrival, the dasher gets this much Kinetic and Energy Resist
## per enemy Voyager within `radius` m for `duration` s (up to
## guard_resist_max_enemies), and enemies within `radius` are slowed by
## slow_pct for slow_duration (Interceptor Harness).
@export var guard_resist_per_enemy := 0.0
@export var guard_resist_max_enemies := 3
## ally_cleanse: removes stuns, slows, roots, silences and grounds from you
## and allied Voyagers within `radius` m, and gives them this much tenacity
## for `duration` s (Clarity Relay).
@export var cleanse_tenacity := 0.0
## grand_orrery: planets each ally gets.
@export var planets := 3
## Added per rank to move_speed_pct (Cadence's Tempo, Redshift's Blur).
@export var move_speed_pct_per_rank := 0.0

@export_group("Pets")
## pet_leap: a second ram right after the first, for this share of its damage
## (0 = one ram).
@export var repeat_share := 0.0
## pet_frenzy: the caster heals for this share of the damage the pet's rams
## deal while it lasts.
@export var owner_heal_share := 0.0
## pet_heel: shield also grows with this share of the caster's bonus health.
@export var bonus_hp_ratio := 0.0
## pet_heel: a dead pet rebuilds with this share of its health...
@export var rebuild_hp_share := 0.5
## ...and the cooldown is this many times longer.
@export var rebuild_cooldown_mult := 2.0
## pet_heel: each rank cuts the pet's reboot time by this many seconds.
@export var pet_respawn_cut_per_rank := 0.0
## pet_heel: within this many seconds of the cast, casting again swaps places
## with the pet (0 = no recast).
@export var recast_window := 0.0
## pet_grow: extra pet health while big, and its size.
@export var pet_bonus_hp := 0.0
@export var pet_bonus_hp_per_rank := 0.0
@export var pet_scale := 1.5
## pet_grow: a takedown while it lasts sets the time left to at least this
## many seconds (0 = off).
@export var refresh_on_takedown := 0.0

@export_group("Talent effects")
## These are usually 0 in a champion's data and switched on by talents
## (TalentOption.ability_mods), but any ability can use them.
## How many casts it holds. Charges refill individually unless burst_window is set.
@export var charges := 1
## Time to use the next charge before all remaining charges are lost.
@export var burst_window := 0.0
## Minimum time between casts in one burst.
@export var burst_gap := 0.0
@export var burst_free_recasts := false
@export var burst_recast_damage_mult := 0.0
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
## Cooldown share restored for each distinct hit after the first.
@export var refund_per_extra_hit := 0.0
## Roll attack crit chance and multiplier for this ability.
@export var attack_crit := false
## A takedown on an enemy champion gives back this share of the ability's
## cooldown (1.0 = a full reset).
@export var takedown_refund := 0.0
## For kinds other than haste and ally_amplify: casting also gives
## `move_speed_pct` and `attack_speed_pct` for this many seconds, to the caster
## (or, for ally_shield and ally_heal, to everyone it lands on).
@export var buff_duration := 0.0
## Casting also shields the caster for this share of its max health, for
## 2.5 s (added to any shield the ability gives).
@export var buffer_bonus_health_ratio := 0.0
@export var self_shield_hp_ratio := 0.0
## ally_shield / ally_heal / haste: also removes stuns, slows and silences
## from everyone it lands on.
@export var cleanses := false
## ally_heal: heals this much more (0.25 = +25%) for each allied Voyager
## who is dead when it is cast (Chorus's Broadcast).
@export var heal_per_dead_ally := 0.0
## ally_shield: everyone it shields also gets this much bonus armor and
## energy resist for the shield's duration (Lumen's Halo Field).
@export var resist_buff := 0.0
@export var resist_buff_per_rank := 0.0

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
## Above 0, the reach also grows with the charge: a tap reaches this many
## meters, a full charge cast_range (Shear's Molten Breach). A charged ram
## then always runs its whole charged reach toward the cursor.
@export var charge_min_range := 0.0
## An enemy Voyager killed by this ability (its hits, or the burn of the
## trail it leaves) refreshes its cooldown at once (Shear's Molten Breach).
@export var kill_reset := false

@export_group("Ranks")
## Added per rank above 1. Leave at 0 for values that don't change.
## Time and chimes added on repeat hits to a clock owned by this caster.
@export var clock_extend := 0.0
@export var clock_chimes := 0
## Midnight multiplies each clock's normal damage at detonation.
@export var strike_mult := 1.0
@export var strike_mult_per_rank := 0.0
@export var band_true_per_rank := 0.0
@export var charges_per_rank := 0
@export var damage_per_rank := 0.0
## Negative shortens the cooldown at higher ranks.
@export var cooldown_per_rank := 0.0
@export var mana_cost_per_rank := 0.0
@export var duration_per_rank := 0.0
@export var stun_per_rank := 0.0
@export var slow_pct_per_rank := 0.0
## Added per rank to trail_dps (Molten Breach's seam).
@export var trail_dps_per_rank := 0.0
## Dash healing for crossing a Voyager, jungle monster or lane minion.
@export var pass_heal := 0.0
@export var pass_heal_per_rank := 0.0
@export var pass_heal_hp_ratio := 0.0
@export var pass_heal_minion_mult := 1.0
@export var pass_heal_radius := 1.0
@export var pass_heal_max := 6
## dash: hits every enemy within half of `width` of the path, once per dash.
@export var pass_hit := false
@export var cast_range_per_rank := 0.0
@export var leash_stun_per_rank := 0.0
@export var pin_stun_per_rank := 0.0
## Added per rank to dash_punish_stun.
@export var dash_punish_stun_per_rank := 0.0
## Added per rank to sight_cap_duration.
@export var sight_cap_duration_per_rank := 0.0
## Added per rank to attack_speed_pct (haste).
@export var attack_speed_pct_per_rank := 0.0
## Champion levels at which each rank can be learned. Empty = the defaults
## in data/leveling.tres (basic abilities 1/3/5/7, ultimate 6/12/18).
@export var rank_levels: PackedInt32Array = PackedInt32Array()

@export_group("Lagrange (orbit kit)")
## co_orbit: the caster's share of the shield when the ally is this close.
@export var ally_self_share := 0.0
@export var ally_share_range := 10.0
## co_orbit: seconds of move_speed_pct for the caster.
@export var haste_duration := 0.0
## co_orbit: seconds the ally counts as Co-Orbiting.
@export var coorbit_time := 0.0
## transfer_orbit: seconds off the wind-up on a Co-Orbiting ally.
@export var coorbit_cut := 0.0
## mooring_line: the buoy it leaves.
@export var mooring_life := 45.0
@export var mooring_sight := 6.0
@export var mooring_max := 2
@export var mooring_hits := 3.0
## Hawser cable geometry and effects specific to each cast.
@export var cable_rules: Dictionary = {}
## transfer_orbit: seconds out of sight after the wind-up.
@export var launch_distance := 0.0
@export var launch_knockup := 0.0
@export var flight_time := 1.25
## transfer_orbit: share of the cooldown given back when the wind-up is cut.
@export var windup_refund := 0.5
## transfer_orbit: allies in the landing ring take this much less damage.
@export var landing_cut_pct := 0.0
@export var landing_cut_duration := 0.0
## transfer_orbit: one ally within 4 m at launch rides along.
@export var crew_transfer := false

@export_group("Roche (DEV)")
## skillshot: the part of the hit a shield absorbs deals double (Fracture Line).
@export var shield_double := false
## tidebind: share of the target's shield drained into Roche's each second.
@export var shield_drain_pct := 0.0
@export var shield_drain_pct_per_rank := 0.0
## roche_limit: the most shield shattered on each enemy Voyager on cast.
@export var shatter_cap := 0.0
@export var shatter_ap_ratio := 0.0
@export_group("Vela (DEV)")
## skillshot with pierce: each enemy after the first takes this share less
## (stacking), down to pierce_min_share of the full hit (Vela's Sail Shot).
@export var pierce_falloff := 0.0
@export var pierce_min_share := 1.0
## tack: seconds taken off Sail Shot's (Q's) current cooldown.
@export var refund_q_seconds := 0.0
## solar_sail: extra attack range while it lasts, and the most move speed stacks.
@export var attack_range_bonus := 0.0
@export var max_stacks := 0
@export_group("Truss (construct kit)")
## arc_turret / keystone: health of the turret or pylon, and its growth per rank.
@export var build_hp := 0.0
@export var build_hp_per_rank := 0.0
## arc_turret: damage of each bolt (+ bolt_ap_ratio x NRG), fired every
## bolt_interval seconds at an enemy within bolt_range once it has built
## for build_time seconds.
@export var bolt_damage := 0.0
@export var bolt_damage_per_rank := 0.0
@export var bolt_ap_ratio := 0.0
@export var bolt_range := 6.0
@export var bolt_interval := 1.0
@export var build_time := 0.5
## arc_turret / tripwire: how many can stand at once (a new one replaces
## the oldest). 0 = no limit.
@export var max_builds := 0
## arc_turret: multiplies its bolt damage (Hot Coils adds 0.5).
@export var build_damage_mult := 1.0
## arc_turret: share of its damage that towers take.
@export var tower_share := 1.0
## arc_turret / keystone: minions deal this share of their damage to it.
@export var minion_damage_share := 0.5
## keystone: the field around the pylon (enemies slowed by field_slow_pct;
## the caster's constructs inside can't be damaged, turrets fire
## field_fire_mult times as fast, walls and mines placed inside arm at once).
@export var field_radius := 0.0
@export var field_slow_pct := 0.0
@export var field_fire_mult := 2.0
## tripwire: seconds before a mine arms (and hides), its life, and how close
## an enemy Voyager or large monster must come to set it off.
@export var arm_time := 1.0
@export var mine_life := 60.0
@export var trigger_radius := 1.2

@export_group("Umbra and Kessler")
## Adds this share of the caster's bonus health to the ability's damage, for
## every kind (Umbra's abilities). bonus_hp_ratio stays the shield/skillshot one.
@export var bonus_hp_damage := 0.0
## A FieldEffect run by EclipseKits each tick: "full_eclipse" (Umbra R: blocks
## enemy healing and shielding inside, cleanses allies on first entry, feeds
## Eclipse shield) or "debris_field" (Kessler W: cuts enemy healing and
## shielding by zone_cut_pct and splashes what it stops onto allies inside).
@export var kit_zone := ""
## kit_zone: the healing and shield cut on enemies inside (1 = blocked).
@export var zone_cut_pct := 0.0
## Eclipse shield (Umbra): flat gain, plus this share of bonus health.
@export var eclipse_gain := 0.0
@export var eclipse_gain_hp_ratio := 0.0
## full_eclipse: the Eclipse shield cap while the dome stands.
@export var eclipse_cap := 0.0
@export var eclipse_cap_hp_ratio := 0.0
## totality: the shield shared when Umbra has none (flat + bonus health share).
@export var empty_share := 0.0
@export var empty_share_hp_ratio := 0.0
## clear_orbit: shield added per Cascade shard spent.
@export var per_shard_shield := 0.0
## kessler_syndrome: hits per cast before bonuses, the cap, the reach of each
## bounce, how often one enemy can be hit, the health share below which a hit
## on an enemy Voyager adds a bounce, and how long hit enemies can't gain
## shields.
@export var max_bounces := 8
@export var hits_per_target := 2
@export var bounce_below_hp := 0.4
@export var shield_lock_duration := 0.0
## full_eclipse: when the dome ends, enemies inside take its cast damage
## again (Corona Burst).
@export var end_burst := false
@export_group("Payload and Drogue (DEV)")
## paint: spots per cast (the first cast plus recasts).
@export var paint_spots := 3
## paint: damage share of a later strike of the same cast on the same unit.
@export var paint_repeat_mult := 0.5
## overwatch: seconds every strike of the caster lands sooner while it lasts.
@export var strike_cut := 0.0
## pod_spike: share of the first hit dealt again from behind.
@export var back_hit_share := 0.0
@export_group("Stowaway (DEV)")
## gut_hook: seconds between the two stabs, and the second stab's bonus
## against a slowed target.
@export var stab_delay := 0.2
@export var slowed_bonus := 0.5
## stow: hops to another minion per Stow, and how far a hop reaches.
@export var hops := 1
@export var hop_range := 3.0
## jump_ship: leap range when cast from inside a minion.
@export var stowed_cast_range := 5.0
## breakout: bursts per mark, reach from the minion to the target, takedown
## refund share and camouflage seconds.
@export var bursts := 1
@export var burst_range := 8.0
@export var mark_takedown_refund := 0.5
@export var takedown_camo := 0.0


## True for an ability that charges while its key is held (charge_time > 0).
func is_charged() -> bool:
	return charge_time > 0.0


## kit_flags "hold_free": a tap casts it as usual, and holding the key for all of
## charge_time does something else for no mana and no cooldown (VoyagerKit.held).
func hold_is_free() -> bool:
	return charge_time > 0.0 and "hold_free" in kit_flags


## 0 to 1: how full a charge held for `held` seconds is.
func charge_fraction(held: float) -> float:
	if charge_time <= 0.0:
		return 1.0
	return clampf(held / charge_time, 0.0, 1.0)


## A copy of this (ranked) ability as it fires after charging for `held`
## seconds: damage, its ratios and the missing-health bonus go from
## charge_min_share at a tap to all of
## them at full charge, and the stun from charge_min_stun to stun_duration.
func charged(held: float) -> AbilityData:
	var c: AbilityData = duplicate()
	var f := charge_fraction(held)
	var share := lerpf(clampf(charge_min_share, 0.0, 1.0), 1.0, f)
	c.damage = damage * share
	c.ad_ratio = ad_ratio * share
	c.ap_ratio = ap_ratio * share
	c.missing_hp_ratio = missing_hp_ratio * share
	if stun_duration > 0.0:
		c.stun_duration = lerpf(minf(charge_min_stun, stun_duration), stun_duration, f)
	if charge_min_range > 0.0:
		c.cast_range = lerpf(minf(charge_min_range, cast_range), cast_range, f)
	c.charge_time = 0.0
	return c


func is_ultimate() -> bool:
	return key == "R"


## Unit.DMG_KINETIC, DMG_ENERGY or DMG_TRUE for this ability's damage.
func damage_type_id() -> int:
	return Unit.resolve_damage_type(damage_type, ad_ratio, ap_ratio)


## True for kinds that damage enemies (when damage or a ratio is above 0).
func deals_damage() -> bool:
	return damaging_kind() and (damage > 0.0 or ad_ratio > 0.0 or ap_ratio > 0.0 or bolt_damage > 0.0)


## True when this kind hits enemies at all, whatever its numbers. Kit stats
## and tooltips (AbilityText) both read this list, so they always agree.
func damaging_kind() -> bool:
	return "damage" in kit_flags or kind in ["close_pass", "escape_velocity", "flame_trench", "ignition", "go_for_launch", "pressure_cut", "overpressure", "vent_drag", "outer_door", "splitter", "undock", "shaped_charge", "blast_jump", "blast_mat", "controlled_demolition", "gut_hook", "jump_ship", "breakout", "spanner_swing", "lug_wrench", "redline", "siren_pulse", "all_hands", "javelin_of_jarvis", "circling", "fin_hop", "blood_trail", "chomp", "thrash", "deep_dive", "last_bite", "pin_down", "dust_bank", "veil_ring", "inversion", "wick", "seep", "crystallize", "skillshot", "hook", "area", "field", "engage_dash", "empower", "repulse", "pin_shot", "pet_leap", "reform", "flock_strike", "cone", "wave", "trail_charge", "ram", "gather", "storm", "flashover", "burnout", "long_jump", "flare_aura", "bounce_signal", "planet_align", "planet_spin", "delayed_shot", "beam", "channel_beam", "laser", "nightfall", "slip", "light_delay", "target_shot", "lock_point", "mooring_line", "transfer_orbit", "waypoint", "paint", "pod_spike", "drop", "hitch_chain", "drawbar", "runaway_train", "whipcrack", "snag", "hard_over", "crackline", "steam_mantle", "blowhole", "cryovolcano", "arc_turret", "tripwire", "roche_limit", "eclipse_step", "full_eclipse", "kessler_syndrome", "rail_slide"] or (kind == "blink" and (blink_burst or arrival_burst or blink_land_hit or (damage > 0.0 and radius > 0.0))) or (kind == "dome" and dome_blind) or (kind == "dash" and pass_hit)


## Hits covering a region, including paths and cones. A search radius
## for picking one victim (or the next bounce) does not make a hit area damage.
func is_area_hit() -> bool:
	if "area" in kit_flags:
		return true
	match kind:
		"blink":
			return blink_burst or arrival_burst
		"skillshot", "pin_down":
			return pierce
		"shield":
			return shield_burst_share > 0.0
		"dome":
			return dome_blind
		"dash":
			return pass_hit
		"arc_turret":
			return not single_bolt
	return kind in [
		"area", "field", "engage_dash", "repulse", "cone", "wave", "beam", "channel_beam",
		"laser", "ram", "storm", "long_jump", "delayed_shot", "paint", "waypoint",
		"meridian_line", "flare_aura", "flashover", "burnout", "slip", "nightfall",
		"dust_bank", "veil_ring", "inversion", "crystallize", "full_eclipse", "roche_limit",
		"blast_wall", "tripwire", "keystone", "crackline", "steam_mantle", "blowhole",
		"cryovolcano", "lock_point", "transfer_orbit", "planet_spin", "pod_spike", "drop",
		"fin_hop", "chomp", "thrash", "deep_dive", "whipcrack", "hard_over", "runaway_train",
		"spanner_swing", "redline", "siren_pulse", "red_light", "gather",
	]


## Arc Turret's placement pulse hits an area, its subsequent bolts do not.
var single_bolt := false


## Kinds that move the caster on their own: a grounded caster can't use them.
func is_mobility() -> bool:
	return "moves" in kit_flags or kind in ["eclipse_step", "light_delay", "close_pass", "retroburn", "escape_velocity", "ignition", "go_for_launch", "blast_jump", "vent_drag", "stow", "jump_ship", "all_hands", "fin_hop", "chomp", "deep_dive", "slide_step", "seep", "dash", "blink", "engage_dash", "ally_dash", "grapple", "reform", "flock_strike", "trail_charge", "ram", "burnout", "long_jump", "ally_swap", "mirror_step", "mark_step", "rail_slide", "slip", "image_swap", "mooring_line", "transfer_orbit", "tack", "evac", "ripcord", "drop", "drawbar", "runaway_train", "blowhole"] \
		or (kind == "ally_shield" and dash_to_ally) or (kind == "empower" and empower_dash_distance > 0.0) \
		or (kind == "splitter" and not strict_shot_range) or (kind == "rendezvous" and self_shield <= 0.0)  # Gemini Near Q lunge, Far W hop


## Kinds whose recast moves the caster (Tow Back, Second Pass, Waypoint,
## Orbital Swap, Breakout's burst): a grounded caster can't recast them.
## (Stow's recast is handled in StowawayKit.recast: grounded, it can only
## leave the minion in place, never hop.)
func recast_moves_caster() -> bool:
	return "recast_moves" in kit_flags or kind in ["undock", "breakout", "javelin_of_jarvis", "engage_dash", "reform", "waypoint", "pet_heel"]


## "kinetic", "energy" or "true" ("auto" resolved), for tooltips.
func damage_type_name() -> String:
	return Unit.DAMAGE_TYPE_NAMES[damage_type_id()]


## Both variants share the hotkey and rank of the primary ability.
func alternate_form() -> AbilityData:
	return form_variant if form_variant != null else night_variant


## Several charges spent in one timed sequence share a single cooldown.
func is_burst() -> bool:
	return burst_window > 0.0 and charges > 1


## Run by the Voyager's own file in abilities/kits/ (kind "kit").
func is_kit() -> bool:
	return kind == "kit"


## The kind whose cast effect this plays: its own, or for a kit ability the one
## named by its "looks_<kind>" flag.
func look_kind() -> String:
	for f in kit_flags:
		if f.begins_with("looks_"):
			return f.trim_prefix("looks_")
	return kind


## The kind bots farm with it as: its own, or for a kit ability with the flag
## "farm" the plain kind it aims like.
func farm_kind() -> String:
	if not is_kit() or not "farm" in kit_flags:
		return kind
	if "aim_line" in kit_flags:
		return "skillshot"
	if "aim_cone" in kit_flags:
		return "cone"
	return "field" if duration > 0.0 else "area"


## A kit number (kit_nums) at this copy's rank.
func num(field: String, fallback := 0.0) -> float:
	var v = kit_nums.get(field, fallback)
	return float(v[0]) if v is Array else float(v)


## The kit number at rank `r`, before talents (tooltips list every rank).
func num_at(field: String, r: int) -> float:
	var v = kit_nums.get(field, 0.0)
	return float(v[clampi(r, 1, v.size()) - 1]) if v is Array else float(v)


## A copy of this ability with rank `r` applied (rank 0 is shown as rank 1).
## Talent modifiers (field -> amount) are added on top: numbers add (an int
## field stays an int), and a bool amount sets the field (pierce = true).
func at_rank(r: int, mods: Dictionary = {}) -> AbilityData:
	var c: AbilityData = duplicate()
	var n := float(maxi(r, 1) - 1)
	if not kit_nums.is_empty():
		c.kit_nums = {}
		for k in kit_nums:
			c.kit_nums[k] = num_at(k, maxi(r, 1))
	c.gemini_attack_bonus += gemini_bonus_per_rank * n
	c.strike_mult = strike_mult + strike_mult_per_rank * n
	c.charges = charges + charges_per_rank * int(n)
	c.band_true_damage = band_true_damage + band_true_per_rank * n
	c.sapper_sticky_damage += sapper_sticky_per_rank * n
	c.sapper_structure_damage += sapper_structure_per_rank * n
	c.damage = damage + damage_per_rank * n
	c.shield_drain_pct = shield_drain_pct + shield_drain_pct_per_rank * n
	c.execute_threshold += execute_threshold_per_rank * n
	c.per_stack_damage += per_stack_damage_per_rank * n
	c.cooldown = maxf(0.0, cooldown + cooldown_per_rank * n)
	c.mana_cost = maxf(0.0, mana_cost + mana_cost_per_rank * n)
	c.duration = maxf(0.0, duration + duration_per_rank * n)
	c.stun_duration = maxf(0.0, stun_duration + stun_per_rank * n)
	c.slow_pct = clampf(slow_pct + slow_pct_per_rank * n, 0.0, 0.99)
	c.radius = maxf(0.1, radius)
	c.trail_dps = maxf(0.0, trail_dps + trail_dps_per_rank * n)
	c.pass_heal = maxf(0.0, pass_heal + pass_heal_per_rank * n)
	c.cast_range = maxf(0.0, cast_range + cast_range_per_rank * n)
	c.leash_stun = maxf(0.0, leash_stun + leash_stun_per_rank * n)
	c.gun_kin = gun_kin + gun_kin_per_rank * n
	c.pin_stun = maxf(0.0, pin_stun + pin_stun_per_rank * n)
	c.dash_punish_stun = maxf(0.0, dash_punish_stun + dash_punish_stun_per_rank * n)
	c.sight_cap_duration = maxf(0.0, sight_cap_duration + sight_cap_duration_per_rank * n)
	c.attack_speed_pct = attack_speed_pct + attack_speed_pct_per_rank * n
	c.move_speed_pct = move_speed_pct + move_speed_pct_per_rank * n
	c.pet_bonus_hp = pet_bonus_hp + pet_bonus_hp_per_rank * n
	c.ally_pass_shield = ally_pass_shield + ally_pass_shield_per_rank * n
	c.damage_cut_pct = clampf(damage_cut_pct + damage_cut_pct_per_rank * n, 0.0, 0.9)
	c.ring_heal_pct = ring_heal_pct + ring_heal_pct_per_rank * n
	c.dome_hp = dome_hp + dome_hp_per_rank * n
	c.self_shield = self_shield + self_shield_per_rank * n
	c.self_shield_per_target = self_shield_per_target + self_shield_per_target_per_rank * n
	c.resist_buff = resist_buff + resist_buff_per_rank * n
	c.burn_flat = burn_flat + burn_flat_per_rank * n
	c.line_burst = line_burst + line_burst_per_rank * n
	c.feedback_damage = feedback_damage + feedback_per_rank * n
	c.taunt_duration = taunt_duration + taunt_per_rank * n
	c.replay_share = replay_share + replay_share_per_rank * n
	c.mirror_share = mirror_share + mirror_share_per_rank * n
	c.cc_share = cc_share + cc_share_per_rank * n
	c.build_hp = build_hp + build_hp_per_rank * n
	c.bolt_damage = bolt_damage + bolt_damage_per_rank * n
	c.brood_health_pct = brood_health_pct + brood_health_pct_per_rank * n
	c.brood_damage_pct = brood_damage_pct + brood_damage_pct_per_rank * n
	c.brood_guard_pct = brood_guard_pct + brood_guard_pct_per_rank * n
	c.brood_kin = brood_kin + brood_kin_per_rank * n
	c.brood_hp = brood_hp + brood_hp_per_rank * n
	c.brood_as_pct = brood_as_pct + brood_as_pct_per_rank * n
	c.brood_focus_pct = brood_focus_pct + brood_focus_pct_per_rank * n
	c.brood_shield = brood_shield + brood_shield_per_rank * n
	if night_variant != null:
		c.night_variant = night_variant.at_rank(r, mods)
	for f in mods:
		if kit_nums.has(f):
			c.kit_nums[f] = float(c.kit_nums[f]) + float(mods[f])
			continue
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
			TYPE_PACKED_STRING_ARRAY:
				c.set(f, PackedStringArray(mods[f]))
	c.charges = maxi(c.charges, 1)
	c.slow_pct = clampf(c.slow_pct, 0.0, 0.99)
	c.delay = maxf(c.delay, 0.0)
	c.cooldown = maxf(c.cooldown, 0.0)
	return c
