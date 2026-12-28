# Voyagers And The Match

_The Voyager roster table, units, objectives and match flow. Moved out of the top-level README on 2026-12-12; see [the docs index](../README.md)._

## Before the match

Choose a [Reactor page](reactor-pages.md) in Voyager Select or the online draft. Recommended follows your Voyager's class. A saved page can change starting stats and add a Module that triggers during play.

## What's in the match

Voyagers spawn and respawn clear of the fountain turret. The health readout caps displayed health at the displayed maximum. The Core shield dome and Relay portal effects are visual cues.

Default is **2v2**: you (Beepis unless you pick someone else) and a Lumen bot against a Flashpoint bot and a Regolith bot. The default rosters go up to 5v5. Pick your Voyager and team size on the Voyager select screen; the default rosters live in `data/match_setup.tres` (see Tuning).

**Full kits:** [Voyager Kit Reference](kit-reference.md) lists all 78 Voyagers on DEV with passive, Q/W/E/R, talents and level 1 stats, in the in-game tooltip wording. It is generated from the data, so check it for current numbers; the table below is a short hand-kept summary of every Voyager's basic abilities (the Design Tools Rework page reads its rows). Sapper, Gemini, Airlock, Launchpad and Flyby, and the 12 of December 23 (Tardigrade, Compactor, Matriarch, Wingman, Torpor, Broadside, Maser, Retrograde, Infall, Wiretap, Knell and Stoker), are on the Voyager Test branch only. They join the kit reference when they merge to DEV. Stowaway, Torque and Klaxon are on DEV and reach LIVE after the Delta Cup.

When you cast an ability with multiple charges online, such as Photon's Place Mirror, the HUD shows the spent charge immediately. Spending another charge while one is recharging keeps the current timer running.

| Voyager | Class | Home | Q | W | E |
| --- | --- | --- | --- | --- | --- |
| Astronaut | Warden | Home | Safety Tether: hook that pulls and leashes; stuns if they stray past 6 m | Lifeline: reel an ally toward you and shield them | Momentum Shot: skillshot that stuns, longer if it pins them into a second enemy or a wall |
| Ballast | Tank (melee) | Drifter | Heave: dash in, hits where you land; slows | Ballast Plating: shield yourself, root enemies nearby | Dead Weight: lingering zone around you that slows |
| Bloom | Enchanter | Kestrel | Graft: heal an ally | Spore Cloud: lingering zone that slows | Bark Weave: shield an ally |
| Breach | Engage (melee) | Kestrel | Breaching Charge: dash in, hits where you land; stuns | Shockwave: knock nearby enemies away | Assault Plating: shield yourself |
| Summit | Engage (melee) | Home | Rockfall (stun the core, slow the outer ring) | Axe Drop (frontal slam) | Bound (leap and stun) |
| Bivouac | Tank (melee) | Home | Burst Seal: foam line that hits every enemy in it; slows | Patch: shield an ally (or yourself) | Bounce: leap in, knocks up enemies where you land |
| Bulkhead | Warden (melee) | Halcyon | Blast Door: knock nearby enemies away | Seal Off: shield an ally | Pressure Leak: lingering zone that slows |
| [Capcom](capcom.md) | Enchanter | Home | Drop Crate cycles Heal, Shield, and Speed | Comms Burst silences enemies in a line | Homing Beacon delivers crates to a tagged ally |
| Chorus | Enchanter | Halcyon | Uplink: speed up an ally | Patch Note: heal an ally | Feedback: skillshot that slows |
| Coil | Fighter (melee) | Drifter | Magnet Spin: spin that hits and slows every enemy within 2.5 m | Polar Slam: slam that stuns enemies within 2.5 m and shields you | Charged Fist: dash up to 4 m toward the cursor, reset your attack timer and empower your next attack |
| Truss | Mage | Halcyon | Arc Turret: build a turret that pulses, then zaps nearby enemies until destroyed (up to 2) | Blast Wall: a wall that blocks walking, dashes and blinks for everyone and stops the first skillshot | Tripwire: throw a hidden mine (2 charges) that slows. R Keystone: a pylon whose field slows enemies and powers up his constructs; passive Dug In: bonus health and NRG near his constructs, and 25% cheaper and faster paid ruin rebuilds |
| Epoch | Mage | Home | Second Hand: sets a clock on the first hit | Wind Up: adds time and a chime | Leap Second: blinks clear. Midnight strikes nearby clocks |
| Payload | Marksman | Kestrel | Paint: up to three delayed ground strikes (every 3rd attack also paints a target) | Overwatch: attack speed, and every strike lands sooner | Evac: dash away behind a slow zone. Danger Close drops a beam from orbit after a 1.5 s warning |
| Broadside | Marksman / Mage | Halcyon | Both Sides: a volley to her left and right at once, never forward; slows | Fresh Rack: reload at once and attack faster until that rack is empty | Hard To Port: slide left or right and load two shells. Attacks burst and the fifth shell bursts wide, then she reloads for 1.5 s. Rolling Barrage walks six rows of shells away from her |
| Thrum | Enchanter / Mage | Drifter | Brood Shift: cycle the three broods (melee, caster, cannon) | Strengthen nearby melee or caster minions, or claim allied cannons | Focus a Voyager with nearby minions. R spawns a minion of the current brood anywhere on the map |
| Drogue | Assassin (melee) | Drifter | Pod Spike: short line strike that hits again from behind | Radar Blackout: unseen, next attack slows | Ripcord: shake off slows and dash. Drop lands on one enemy Voyager from out of sight |
| Corona | Mage | Kestrel | Sunspot: lingering zone that slows | Coronal Drop: delayed circle that stuns | Flux Shield: shield yourself |
| Beepis | Marksman | Drifter | Rail Spike: skillshot that can score a kinetic crit | Thruster Burst: dash | Charged Slug: empowered next attack with 25% more reach, resets your attack timer |
| Flashpoint | Mage | Kestrel | Vent Flare: delayed circle | Plasma Bolt: skillshot | Heat Shield: shield yourself |
| Glass | Assassin (melee) | Drifter | Phase Knife: skillshot that deals more damage to wounded targets | Slipstream: dash | Shatter: circle around you that deals more damage to wounded targets |
| Q.U.I.N.N. (formerly Rover) | Tank (melee) | Home | Dozer Push charges through enemies and knocks them aside | Dust Cloud slows enemies in its area | Winch Line hooks an enemy and pulls them closer. Drill Anchor roots Q.U.I.N.N. and nearby enemies, reducing damage taken by Q.U.I.N.N. |
| Regolith | Engage (melee) | Kestrel | Ram Boost: dash in, slow everyone where you land, shield per Voyager hit | Seismic Charge: stun everyone around you | Ore Plating: shield yourself and speed up |
| Ion | Mage | Drifter | Arc Pulse: wide, slow skillshot that stuns, then slows | Static Field: lingering zone that slows | Static Fan: 60-degree cone blast in front of you |
| Cordon | Warden (melee) | Halcyon | Drag Line: skillshot that slows 50% | Hard-Light Barrier: shield an ally and yourself | Stand Firm: after a short yellow telegraph, stun everyone around you |
| Keel | Warden (melee) | Halcyon | Tow Cable: pull an ally toward you; they take less damage | Brace: shield an ally and yourself | Anchor Drop: delayed knock-up with a slowing shockwave |
| Kite | Marksman | Drifter | Drone Volley: skillshot that slows | Boost Pack: speed boost | Recoil Blast: knock nearby enemies away |
| Lumen | Enchanter | Halcyon | Glint: skillshot that slows | Nanite Mend: heal an ally | Halo Field: shield an ally and yourself, with extra resists |
| Monolith | Tank (melee) | Kestrel | Grav Well: pull and slow nearby enemies, then refresh the slow inside the well as it follows Monolith for 1.5 s | Mass Shell: shield yourself and gain 35% move speed that fades over 2.5 s; the remaining shield bursts | Gravity Hook: fire a 6.5 m line through minions, pulling the first enemy Voyager up to 3 m as you lunge up to 2.5 m toward them |
| Null | Assassin (melee) | Drifter | Blink: instant teleport that strikes where you land and shields you | Void Edge: empowered next attack that deals more damage to wounded targets | Void Cut: narrow cone strike with a true-damage center line |
| Rime | Tank (melee) | Drifter | Ice Lance: skillshot that slows | Cryo Field: lingering zone that slows | Frost Shell: shield yourself |
| Rivet | Fighter (melee) | Kestrel | Rivet Slam: empowered next attack | Shoulder Check: dash in, hits where you land; slows | Overtime: speed boost |
| Salvor | Engage (melee) | Drifter | Tow Line: hook that pulls the first enemy hit, or pulls you to a wall it hits first | Hull Patch: shield yourself, reset your attack, and your next attack roots | Magclamp: circle around you that stuns |
| Shear | Fighter (melee) | Kestrel | Spin Cut: circle around you that slows | Finishing Cut: empowered next attack that stuns | Cutting Torch Dash: dash |
| Vesper | Marksman | Halcyon | Longshot: skillshot | Proximity Mine: delayed circle that slows | Hair Trigger: speed boost |
| Wane | Mage | Halcyon | Lightless Bolt: skillshot | Shade Pool: lingering zone that slows | Starfall Step: instant teleport that bursts where you left |
| Wiretap | Mage / Enchanter | Drifter | Say Again: pulse that hits the first enemy, then fires again from the same spot 1 s later | Busy Signal: delayed circle that silences | Fast Forward: speed boost; a Say Again cast in that time repeats at once. Playback uses the last enemy ultimate Wiretap saw within 14 m, or a wide wave of static when nothing is recorded |
| Vigil | Fighter (melee) | Halcyon | Close the Gap: dash in, hits where you land; half cooldown back on a hit | Breakwater: empowered next attack | Shard Lash: skillshot that slows |
| Hush | Assassin (melee) | Halcyon | Feedback Spike: skillshot | Dead Air: circle around you that silences | Signal Jump: blink and strike the nearest enemy within 3 m. A Voyager takedown within 3 s restores one use. Long Feedback (level 20) extends Q to 10 m. |
| Spall | Marksman | Kestrel | Crystal Shot: skillshot through every enemy in the line that shreds Kinetic Resist | Kickback: dash, then faster attacks | Hot Seam: faster attacks and a little speed |
| Crucible | Warden (melee) | Kestrel | Ladle Sweep: knock nearby enemies away | Forge Ward: shield an ally | Quench: skillshot that slows, or stuns a target that just dashed |
| Roche | Enchanter | Halcyon | Fracture Line: skillshot that wounds; double damage into shields | Turn the Tide: cleanse an ally and shield them with your Tidal Mass | Tidebind: tether an enemy Voyager and drain its shield into yours |
| Vela | Marksman | Halcyon | Sail Shot: skillshot through every enemy in the line, 15% less per extra enemy (down to 55%) | Unfurl: fading speed boost that readies Full Sail | Tack: short dash that cuts Sail Shot's cooldown by 2 s |
| Accretor | Tank (melee) | Kestrel | Gather: pull your debris in; each piece hits enemies on its way | Dense: extra resists for 3 s | Roll: charge that hits and knocks back everyone in the path |
| Albedo | Tank (melee) | Halcyon | Flash: cone that hits and cuts sight to 2 m for 1 s | Mirror Plate: shield that sends the next enemy skillshot back | Step In: dash to an ally and shield you both |
| Ansible | Enchanter | Drifter | Ping: skillshot that reveals and heals your paired ally | Split Shield: shield an ally and yourself | Swap: trade places with an ally |
| Cadence | Enchanter | Halcyon | Carrier: signal that hops between allies and enemies, healing and hitting | Uptempo: zone that speeds allies up | Static: wave that silences |
| Cinder | Assassin (melee) | Drifter | Ember Slash: cone that burns | Flashover: ignite every burning trail | Re-Entry: dash with 2 charges that leaves a burning trail |
| Comet | Engage (melee) | Drifter | Ice Shard: skillshot that slows | Coma Shell: shield that pulses a slow when it ends | Tail Spin: knock nearby enemies away |
| Corvid | Assassin (melee) | Kestrel | Peck Swarm: fan of three shots | Scatter: become an untargetable flock and speed up | Reform: blink onto an enemy carrying a Flock Mark drone |
| Drydock | Tank (melee) | Kestrel | Bolt Gun: skillshot that slows, scaling with max health | Scaffold Wall: wall that stops enemy shots and heals allies behind it | Tow Clamp: dash in, hit and shield yourself |
| Equinox | Fighter (melee) | Halcyon | Balance Cut: cone that heals while you have the lower health share | Parry: block the next Voyager hit and stun the attacker | Step: short dash |
| Ferrite | Engage (melee) | Kestrel | Ore Throw: skillshot | Polarity Shield: shield that slows magnetized enemies who hit you | Rail Slide: dash to an enemy your abilities hit |
| Goobler | Fighter | Drifter | Intercept Course: send the Pickler leaping at an enemy; slows | Solar Flare: speed the Pickler up; its rams slow | Docking Burn: recall the Pickler and shield you both, or rebuild it |
| Gyre | Warden | Kestrel | Squall: cone that knocks back | Storm Wall: wrap an ally in a storm that pushes enemies out | Eye of the Storm: dash to an ally and shield you both |
| Torpor | Warden / Enchanter | Drifter | Wingbeat: cone that slows and dusts | Cocoon: shield an ally; half of what is left of it heals them | Drift: glide over walls, dust enemies below and speed up an ally where you land |
| Kessler | Mage | Kestrel | Shrapnel Burst: delayed circle that cuts healing | Scrap Field: zone that cuts healing and shielding | Clear Orbit: cleanse and shield an ally with your scrap shards |
| Lagrange | Engage (melee) | Halcyon | Lock Point: buoy that pulls enemies in and slows them | Co-Orbit: shield an ally anywhere on the map | Mooring Line: reel yourself forward and knock up the first Voyager you reach |
| Lodestar | Enchanter | Halcyon | Starline: slowing skillshot that shields the first ally it passes | Guiding Link: link an ally to cut their damage taken; recast to reel them in | Polaris Ward: shield an ally and clear slows |
| Knell | Enchanter / Warden | Drifter | Toll: a slow ring that heals allies and hurts enemies as it passes | Candle: a light on the ground; allies near it take less damage until it burns out or enemies knock it over | Carry Them: shield an ally and speed them up. Allies who fall near her leave a light; Call Back rings one back to life there, unless she is interrupted |
| Magnetar | Mage | Kestrel | Field Line: skillshot that leaves a slowing line | Repulse: knock nearby enemies away | Attract: delayed circle that pulls enemies together |
| Matriarch | Tank / Engage (melee) | Drifter | Hind Kick: kick behind her that knocks enemies away | Trumpet: after 0.5 s, frighten nearby enemy Voyagers into running from her | Ride Along: run forward through enemies and carry the first ally in her path. Stampede sends a herd down a lane; enemies it hits run the way it runs |
| Maser | Marksman | Halcyon | Long Pulse: hold to charge a beam through every enemy in the line | Hold The Note: attack speed, and In Phase keeps its count between targets | Kick Pulse: blast that slows everyone close and throws Maser back |
| Meridian | Warden (melee) | Halcyon | Draw Route: line that cuts damage taken by allies on it | Waypoint: marker you can blink to; both ends send out a shockwave | Fence: line that stops enemy dashes |
| Mirage | Enchanter | Drifter | Heat Haze: shield an ally | Double: decoy of an ally that taunts and attacks | Heat Fade: speed boost that lets skillshots pass through you |
| Oort | Warden | Drifter | Fling Shard: skillshot that slows | Lend Belt: move your shot-blocking belt to an ally | Glide: dash that leaves a slowing trail |
| Orrery | Enchanter | Halcyon | Set Orbit: shield an ally | Align: every planet fires at the nearest enemy | Spin: planets hit what they touch and speed up their carriers |
| Parsec | Engage (melee) | Drifter | Ram: dash that knocks up | Provoke: taunt nearby enemies and take less damage | Hop: short dash |
| Perihelion | Fighter (melee) | Kestrel | Swing In: dash in, hit and take less damage | Heat Flare: burn everyone near you for 3 s | Aphelion: dash that heals missing health |
| Photon | Marksman | Halcyon | Place Mirror: mirror that bounces your attacks (2 charges) | Focus: attack speed, and one more bounce per attack | Lightstep: blink to a mirror |
| Quasar | Mage | Drifter | Pulse: 10 m beam after a short delay | Lensing: lens that bends the next Pulse | Recoil: blink away from the cursor and burst where you stood |
| Redshift | Assassin (melee) | Drifter | Slip: dash through enemies; a takedown resets it | Blur: speed boost | Recall Image: swap places with your afterimage |
| Retrograde | Assassin / Mage (melee) | Home | Return Path: a bladed ring that flies out, turns and comes back to wherever he is, hitting both ways | Take It Back: return to where he was 3 s ago and heal part of the damage taken since | Cut Ahead: dash through enemies, hitting everyone he passes |
| Sable | Assassin (melee) | Halcyon | Cut: cone strike that marks | Throw: skillshot that marks | Night Step: dash to a marked enemy |
| Sharkbite | Fighter / Assassin (melee) | Drifter | Javelin of Jarvis: skillshot you can dash to | Circling: camouflage, then a lunging attack | Fin Hop: hop that bounces off units. A full Shark Bar lets him ride Jarvis with a second set of abilities |
| Solstice | Mage | Halcyon | Sunbolt: skillshot; slows at Night | Noon: burning zone by Day, delayed root at Night | Twilight: blink, burst and swap between Day and Night |
| Stoker | Fighter / Tank (melee) | Drifter | Shovel Load: the next attack swings in a wide arc. Last hits with it add Coal, which makes it hit harder for the rest of the match | Scatter Coals: burning cone that slows enemies and toughens him while he stands on it | Full Steam: shed slows, speed up and reach farther. Burn The Pile turns every attack into a Shovel Load |
| Strafe | Marksman | Drifter | Slide Step: dash that loads both guns | Hot Mags: attack speed and firing on the move | Pin Down: knockback burst that stuns against walls |
| Tachyon | Marksman | Kestrel | Echo Round: empowered attack that hits twice | Lead Shot: delayed circle that reveals | Step Back: dash away from the cursor |
| Tardigrade | Tank (melee) | Home | Hang On: lunge, grab the first enemy Voyager and ride along clawing and slowing them | Soak: heal over 2 s and take less damage while you drink | Belly Flop: hop to a spot; damage and slow around you |
| Umbra | Warden (melee) | Drifter | Crescent Snap: cone that slows and cuts healing | Totality: spend your Eclipse shield to cleanse and shield allies | Eclipse Step: dash to an enemy to knock it up, or to an ally to help it |
| Wingman | Warden / Marksman | Drifter | Marker Burst: line shot that marks an enemy for an ally's next attack | Foil Cloud: 3 m cloud on an ally that makes attacks from range miss | Form Up: fly to an ally, shield them and stay on their wing |
| Zerus | Mage | Drifter | Dust Bank: lingering zone that slows | Veil Ring: ring whose edge damages and slows | Inversion: collapse your fields to pull and root. Phase Change swaps to a melee form with its own Q, W and E |
| Klaxon | Engage / Tank (melee) | Kestrel | Siren Pulse sends a slowing wave. | Red Light absorbs damage and releases a pulse. | All Hands charges and taunts on impact. Parry blocks its taunt and Drawn Fire mark. Red Alert taunts nearby Voyagers and grants resists. |
| Torque | Fighter / Tank (melee) | Kestrel | Spanner Swing releases spin in a cone. | Clutch resists damage and crowd control. | Lug Wrench pulls an enemy behind him and stuns it on arrival. Parry blocks both effects. Redline releases spin with each attack. |
| Stowaway | Assassin (melee) | Drifter | Gut Hook: two stabs, the second harder on slowed targets | Stow: hide inside a lane minion and ride it | Jump Ship: leap out onto an enemy and silence it. Breakout marks an enemy Voyager, then bursts from a minion within reach of both Stowaway and her target |
| Coupler | Engage / Tank (melee) | Halcyon | Hitch Chain links nearby enemies. | Buffer shields him for each linked enemy in reach. | Drawbar pulls linked enemies toward each other. Runaway Train drags a chain of Voyagers behind him. |
| Compactor | Tank / Warden (melee) | Kestrel | Scrap Cube: skillshot that slows and leaves a cube to eat for a shield | Climb In: swallow an ally, carry them and spit them out with a shield | Snap Shut: cone that drags enemies in. Full Load swallows an enemy Voyager for up to 2 s; their team can break them out |
| Sapper | Fighter (melee) | Drifter | Shaped Charge plants a directional blast. | Blast Jump slows enemies on landing. | Blast Mat guards his front. Controlled Demolition plants a fuse that each hit shortens. |
| Airlock | Assassin / Engage (melee) | Kestrel | Pressure Cut slashes a line and slows cut-off Voyagers. | Overpressure pushes other enemies away from its target. | Vent Drag carries the target past its allies. Outer Door seals a duel inside a two-way barrier. |
| Flyby | Engage / Fighter (melee) | Halcyon | Close Pass dashes through an enemy. | Delta-V boosts move and attack speed. | Retroburn flips her back and shields her. Escape Velocity kicks an enemy Voyager along her approach line. |
| Geyser | Engage / Warden (melee) | Drifter | Crackline erupts after a delay. | Steam Mantle shields him and scalds nearby enemies. | Blowhole leaps into a group. Cryovolcano erupts in three rings. |
| Hawser | Fighter / Warden (melee cable) | Halcyon | Whipcrack slows at the tip. | Snag lets her Yank or Reel. | Belay anchors her and sweeps. Hard Over flings nearby Voyagers. |
| Hoo-Ahn | Tank / Marksman (melee, ranged unfolded) | Halcyon | Scattershot: a cone that marks Voyagers. Unfolded, Last Call: a long shot through everyone in a line that executes | Unfold: swap between Tank and Cannon form, known from level 1 | Keep Walking: speed and a shield while the cannon fires as it walks. Unfolded, Sights Up: more range and resist pen. R Groundbreaker knocks up everyone around it; No Retreat plants it for three long Last Calls. Tank form attacks grow with health and resists; Cannon form holds three shells |
| Infall | Mage / Tank (melee) | Kestrel | Tear Off sweeps a strip of her disc across an arc and returns its health cost on a Voyager. | Slow Clock puts off part of the damage she takes. | Drop In falls to a spot and slows. Point Of No Return is a ring that hits whoever leaves it. Abilities cost health; Hot Disc burns and heals her. |


Wane’s Lightless Bolt reaches 13.5 m and flies at 22.5 m/s.

Monolith’s Dense Core passive slows enemies within 2.5 m by 10%, gaining 5 percentage points each second up to 25% (Heavy Pull). Leaving the aura resets it. Gravity Hook keeps its 30% slow for 1 s and has a 16 s base cooldown. At level 20, Deep Hook extends its range to 8 m, or Tidal Lock stuns the Voyager it catches for 0.5 s.

**Nebula-Touched.** Wane, Vigil, Hush, Spall and Crucible are touched by the nebula itself, and each brings a new kind of effect:
- **Sight caps.** Wane's Nightfall (R) shrinks every enemy Voyager's sight to 4 m for 5/6/7 s; Hush's Dropout (R) does it to one target for 3 s. Fog of war follows the cap, so they really can't see past it. Wane's passive, Dark Adaptation, deals bonus damage and reveals a target that can't see her.
- **Grounded.** Crucible's Crucible (R) is a zone that slows and grounds: no dashes, blinks or engage dashes inside it (the HUD says "Grounded"). Her Quench (E) stuns a target that dashed in the last 2 s, and her passive, Heat Sink, shields her when an enemy dashes within 6 m.
- **Kinetic Resist shred.** Spall's attacks, Crystal Shot and Mother Lode (R) strip 5% Kinetic Resist per stack, up to 4 stacks, so kinetic damage hits harder. Energy Resist is untouched.
- **Spellblade.** Vigil's passive, Fixation, charges her next attack after an ability cast (once every 1.5 s): it deals 5% of the target's max health as true damage (2.5% against structures) and heals her for half. Let It Take Me (R) adds attack speed, move speed and 20% lifesteal, then costs 15% of her current health when it ends.
- **Isolation.** Hush's passive, Dead Signal, deals bonus damage to an enemy with no ally within 5 m.

**Nebula-Touched items (Starless).** Five completed items share one mechanic: after 2 s unseen by every enemy team, your next hit on an enemy Voyager (while still unseen, or within 3 s of being seen) is a Starless hit, at most once every 12 s. It caps the target's sight to 6 m for 1.5 s, and then:
- Umbral Lens (1650, Focus Matrix + Flux Cell; 60 NRG, 15 haste): 20% of that hit again.
- Fixation Brand (1600, Autoloader + Vibro Knife; 30 KIN, 20% attack speed): brands the target for 4 s; your hits on it deal 3% of its max health.
- Shardglass Repeater (1650, Autoloader + Tungsten Slug; 25 KIN, 15% attack speed, 8 kinetic pen): 2 Kinetic Resist shred stacks.
- Quench Anchor (1700, Hull Mesh + Ion Mesh; 250 health, 25 Kinetic Resist, 25 Energy Resist): grounds enemies within 5 m of the target for 1.5 s and shields you for 120 (+10 per level).
- Hollow Signal (1600, Breach Knife + Tempo Chip; 25 KIN, 150 health, 15 haste): 25% of that hit again if the target has no ally within 5 m.

You can carry one (`unique_group = "starless"`). The Voyager panel shows STARLESS when one is ready (offline; online it isn't shown yet). Tune them in `data/items/<id>.tres` (`effect = "starless"`). Test: `godot --headless --path . res://tests/starless_items_smoke.tscn`. `tests/nebula_touched_smoke.tscn` checks the new effects in a match, including Dead Air and Dead Signal. For the online mark smoke, run `tests/hush_online_server.tscn` with `-- --port=7787 --quick-draft --map=prime`, then `tests/hush_online_client.tscn` with `-- --port=7787`.

**Retrograde.** Everything he does uses where people walked in the last few seconds (`abilities/kits/retrograde_kit.gd`). Only spots his team could see are kept, so a path never shows anyone in the fog.
- **Retraced Steps (passive).** He alone sees boot prints along the path every enemy Voyager within 12 m walked in the last 3 s. On a path he moves 15% faster, and his next ability hit on its owner deals bonus energy damage (once every 4 s per enemy).
- **Walk It Back (R).** The enemy walks backward along their own path for 1 s: up to 3 s of it at rank 3 and 25 m at most. It counts as a stun, so tenacity makes the walk quicker and anything that removes stuns ends it. It stops at the edge of a fountain and can't undo a respawn, a base teleport or a Relay Transit.
- **The warning.** While Walk It Back is ready and he is within 8 m, an enemy sees a violet line on the floor to the spot he could send them to.

**Chorus.** Harmonics alternates between Resonance, which shields Chorus and nearby allies for 3 s, and Dissonance, which damages nearby enemy Voyagers. Both reach 7 m, have a 1 s cooldown and scale from 40 + 7 per level + 25% NRG. At rank one, Uplink lasts 4 s on an 8 s cooldown, Patch Note costs 50 mana on a 10 s cooldown and Feedback costs 35 mana.

**Astronaut** (from home) has the most unusual kit. His passive, **Field Samples**, drops a sample every 25 s from 0:05 at a random spot within 25 m of him; only his team sees it, and only he can collect it (allies can't) by walking over it, for good. Each sample grants 40 XP and a Sample Rush stack (+5% move speed per stack, up to 3, for 4 s; collecting another before it wears off adds a stack and 3 s more, up to 10 s). Every 8 s his next attack is a Charged Glove (20 + 6 per sample bonus energy damage and a 20% slow); each sample adds 0.15 m to Safety Tether (up to +3 m), 10 samples make Lifeline heal too, and 20 take 20 s off his ultimate. His R, **Slingshot Corridor**, opens a one-way corridor (20 / 28 / 36 m) for 10 s that crosses walls; any Voyager who steps into its mouth, ally or enemy, rides it at 3x speed and can't act until the far end, where allies get 25% move speed for 3 s. Talents can make the corridor allies-only (level 20) or add a Zero-G pulse at the exit that stuns enemies for 1 s (level 25). Tests: `godot --headless --path . res://tests/astronaut_smoke.tscn`, and on The Delta (three teams) `res://tests/astronaut_delta_smoke.tscn`.

**Goobler** (the first pet Voyager) fights alongside **the Pickler**, a four-legged star-probe that follows him, guards him (it attacks a Voyager who hits him), assists (it attacks what he attacks) and warps back if he gets more than 20 m away. The Pickler copies Goobler's level and stats, takes 50% damage from towers, pays 60 gold (no XP) to whoever kills it, and reboots after 24 s (2 s less per Docking Burn rank). Its rams count as Goobler's hits for on-hit items, ability-hit effects and Relics, and its kills are his. **Binary Lock**: when Goobler and the Pickler both hit a target within 2 s it is Hunted, and Goobler's next attack on it deals bonus damage. Q **Intercept Course** sends the Pickler leaping at the enemy nearest the cursor; W **Solar Flare** frenzies it (attack and move speed, slowing rams); E **Docking Burn** recalls and shields both, or rebuilds a downed Pickler at half health for twice the cooldown; R **Red Giant** makes it huge, slow-immune, and its rams stun and splash. Q and R say "The Pickler offline" while it's down. Goobler's death powers the Pickler down and his respawn rebuilds it. Test: `godot --headless --path . res://tests/pet_smoke.tscn`.

**Lodestar, Corvid and Drydock** bring built things and new tricks. **Lodestar** (Enchanter): **True North** speeds allies who move toward her; Q **Starline** shields the first ally it passes through, then hits an enemy; W **Guiding Link** tethers an ally for damage reduction (recast to reel them in); E **Polaris Ward** shields an ally and clears slows; R **North Star** plants a beacon that rushes allies toward it, shields them on arrival, and stuns enemies near it when it ends. **Corvid** (Assassin): **Flock Mark** stacks drones on enemies she hits and pops at three for missing-health damage and a reveal; Q **Peck Swarm** fires a fan of three drones; W **Scatter** breaks her into an untargetable drone cloud; E **Reform** blinks onto a marked enemy; R **Flock Strike** makes three passes through a marked enemy Voyager. **Drydock** (Tank): **Running Repairs** regenerates him and nearby allies after 4 s out of damage; Q **Bolt Gun** adds 4% of his max health as damage; W **Scaffold Wall** builds a wall that stops enemy shots (not tower shots) and heals allies behind it; E **Tow Clamp** dashes in and shields him; R **Dry Dock** raises a ring that pushes enemies out and heals allies inside. Walls, rings and beacons show online for both teams (protocol 31).

**Reading Comet's casts.** Two shards orbit a floating nucleus of rock and ice. Watch the tail and shards to tell the casts apart.

| Cast | What to watch for |
| --- | --- |
| Q, Ice Shard | The front shard shoots ahead as the tail whips back. |
| W, Coma Shell | The tail folds over the nucleus and the shards tuck in. |
| E, Tail Spin | The tail swings flat in a wide circle. |
| R, Long Burn | The nucleus pitches forward, its cracks brighten and the tail stretches out behind it. |

**Comet, Magnetar and Meridian** draw lines on the map. **Comet** (Engage): **Coma** builds frost while he moves 3 s in a straight line, so his next ability slows 25% more; Q **Ice Shard** chills a line; W **Coma Shell** shields him and pulses a chill when it ends; E **Tail Spin** throws nearby enemies back; R **Long Burn** charges across the fight, stuns the first enemy Voyager and freezes the path behind him. **Magnetar** (Mage): **Flux** stacks on enemy Voyager hits and at four yanks the next target toward her for bonus damage; Q **Field Line** leaves a slowing line; W **Repulse** pushes divers off; E **Attract** drags a group together; R **Neutron Core** pulls a fight inward before it detonates. **Meridian** (Warden, scales with **Pace**, his bonus move speed): **Mapped** speeds allies on Meridian's routes, and its Toll damages enemy Voyagers standing on any of his lines once a second; Q **Draw Route** cuts damage taken by allies on it; W **Waypoint** drops a marker to jump back to, and the jump leaves a marker behind, shockwaves both ends and joins them with a route; E **Fence** stops enemy dashes; R **Prime Meridian** cleanses and shields allies who cross it, slows enemies on it and hits them with a burst. Prime Meridian has 130 base damage and 80% NRG scaling. **Mirage** (Enchanter): Heat Haze has a base shield of 100. If an ally takes lethal damage within 3 s of receiving a shield from Mirage, Shimmer saves them at 1 health and hides them for 2 s, once per ally every 60 s. Double's decoys, and the one Shimmer leaves behind, taunt nearby enemy Voyagers, attack enemies in range and deal Feedback to anything that hits them. Lines, fences and markers show online for both teams.

**Oort, Gyre and Cinder** guard and burn. **Oort** (Warden): **Belt** keeps three ice shards circling Oort, and each one stops an enemy skillshot or homing ability shot before regrowing, plus one enemy Voyager's ranged attack every 4 s; Q **Fling Shard** is a slowing shot; W **Lend Belt** moves the belt onto an ally for 4 s; E **Glide** leaves a frost trail that slows; R **Heliopause** swells the belt to eight shards in a wide ring around the team. **Gyre** (Warden): **Pressure Front** slows enemies who dash near an ally Gyre has buffed; Q **Squall** knocks enemies back in a cone; W **Storm Wall** wraps an ally in a storm that shoves enemies out; E **Eye of the Storm** dashes to an ally and shields both; R **Great Red Spot** puts a big storm on an ally that hits and shoves enemies inside every second. **Cinder** (Assassin, scales with bonus Kinetic): **Afterburn** turns every dash into a burning trail, and Re-entry recharges faster while Cinder stands in it; Q **Ember Slash** burns a cone; W **Flashover** ignites every trail at once; E **Re-entry** is a two-charge dash; R **Burnout** dashes through up to three enemy Voyagers and leaves a long trail. Belts, storms and trails show online for both teams.

**Tachyon, Quasar and Solstice** play with time and light. **Tachyon** (Marksman, Kestrel): **Pre-fire** makes every 4th attack land instantly; Q **Echo Round** empowers her next attack, which hits again for 50% a second later; W **Lead Shot** marks a spot that is struck after a delay and reveals who it hits; E **Step Back** dashes away from the cursor and readies an instant shot; R **Causality Loop** replays each of her attacks a second later for 60/80/100%. **Quasar** (Mage, Drifter): **Feed** charges her core when her abilities hit Voyagers, and a full core makes the next damaging spell 30% stronger; Q **Pulse** strikes a line after 0.3 s; W **Lensing** places a lens that bends the next Pulse; E **Recoil** blinks backward and bursts where she stood; R **Quasar** channels a 20 m beam for 3 s that follows the mouse (bots steer it too). **Solstice** (Mage, Halcyon): **Season** puts her in Day (damage) or Night (control); Q **Sunbolt** and W **Noon** change with the stance (Night Sunbolt slows, Night Noon roots); E **Twilight** blinks, bursts where she lands and swaps stance; R **Solstice** puts her in both stances for 6 s. Delayed strikes, beams, lenses, the stance and the core charge show online (protocol 53).

**Ansible, Cadence and Orrery** are signal and orbit enchanters. **Ansible** (Enchanter): **Paired** Links the last ally her abilities buffed (both see 2 m farther, and 25% of her heals and shields echo to them); Q **Ping** damages, reveals and heals her Linked ally for part of the damage; W **Split Shield** shields an ally (her Linked one first) and herself; E **Swap** trades places with an ally; R **Quantum Pair** entangles her with an ally for 5 s: both move faster and every hit on either is split between them. **Cadence** (Enchanter): **Harmony** gives an ally hit by two different Cadence abilities within 4 s attack and move speed; Q **Carrier** hops between enemies and allies, damaging and healing; W **Uptempo** hastes allies in a zone; E **Static** silences in a line; R **Open Channel** makes Uptempo and Carrier's heal reach every ally within 10 m. **Orrery** (Enchanter): **Model** puts a planet around each ally she buffs; Q **Set Orbit** shields an ally; W **Align** fires every planet at the nearest enemy; E **Spin** whirls the planets so they hit what they touch; R **Grand Orrery** gives every ally 3 planets. Beams, hops and planets show online (protocol 53). (Test: `godot --headless --path . res://tests/signal_orbit_smoke.tscn`.)

Ally abilities go to the allied Voyager nearest your cursor (within range), or to you if no ally is in range. Stunned Voyagers show **STUNNED** next to their name; silenced ones (can move and attack, but not cast) show **SILENCED**; slowed ones show *slowed*. Yellow circles stun, orange circles only damage or slow. Violet zones stay for a few seconds, damaging and slowing every enemy inside them each half second. Hooks and knockbacks slide the enemy they hit, who can't act until they stop.

**Voyager models.** Lit Hull uses faction or individual paint, panel seams and a dark outline. Look for the lit strips and the ring underfoot to identify a team. Blue has a solid ring, red a notched ring and green a dashed ring. All 78 Voyagers have sculpted meshes in `art/voyager_meshes/`. The scripts in `entities/models/` attach each mesh to its animation rig. If a mesh cannot attach, the Voyager is drawn from its script's plain parts. Weapons and tools follow the hands as elbows bend, and coat hems swing with the legs. Sculpted models can bend at the knees and relax their elbows while keeping team lights and animated effects. The scripts animate idle, walking, the auto-attack wind-up (a weapon or eye charges up, so you can see the hit coming) and release, and casting. A Voyager without a model file falls back to the plain capsule.

**Setting: The Relay.** Two stranded stations, Halcyon and Kestrel, fight over the relay corridor through a dark nebula. Each Voyager has a home (Halcyon, Kestrel, Drifter for corridor freelancers, or Home for Astronaut, who came through the relay from the home side), a title and a line of lore, shown in Voyager Select. Home is story only: clone printing lets any Voyager play for either team. The story is told by Astronaut (the narrator, through his field log) and follows five main characters: Cordon, Flashpoint, Beepis, Lumen and Null. The Voyagers screen hides its Lore tab until the stories are finished. Backstories stay in the data (`backstory` and `story_role` in `data/<voyager>.tres`, written from `docs/lore/src/` with `python3 -I docs/lore/src/build.py . --sync-data`). The full setting (world bible, a backstory for every Voyager, a lore consistency review and a glossary) lives in `docs/lore/`; `python3 -I docs/lore/src/build.py . world-bible.pdf` rebuilds the PDF.

**Bots** play on both teams. They focus the closest, most hurt enemy Voyager they can see, trade when the fight odds around that enemy look good for their side (their allies and towers count, see [Bots as a team](maps-and-modes.md#5v5-mode-map-and-team-systems)), go all in on a kill they expect to land, heal and shield hurt allies, and back off when the odds turn. Bots prefer a safe basic attack for a last hit. If they would miss it, they can finish a minion with a damaging basic ability while saving enough mana for a full rotation. They never spend an ultimate on a last hit. A bot holding Salvager's Kit leaves last hits to a nearby ally (the pouch pays it for those), unless that ally holds a Kit too, so a shared lane still gets farmed.

**Team communication.** A ping started on a visible enemy follows the target while your team has vision. The feed identifies the target and shows health. A quick tap calls Focus. Smart pings on HUD slots report current availability, cooldowns or missing mana. Objective rows share their timers. These share the normal ping limit. Each player's minimap drawings use a distinct color and a separate rate limit. See [Controls](../guides/controls.md) for chat, muting and drawing.

**Pings:** tap V (or Alt + left-click) to ping "Look here" under the cursor, on the ground or on the minimap. Hold V (or hold Alt + left-click) and a wheel opens: move toward Need help, On my way, Objective, Danger or Enemy missing and let go. Only your team sees and hears your pings: a beam with the ping's word on the ground, a pulsing mark on the minimap, a line in the feed ("Beepis  Danger: Regolith" when it lands on a unit) and a sound for each kind. You get 4 quick pings, then one more every 1.6 s (data/ping_rules.tres). Bots listen: the two nearest healthy bots answer Need help and Objective with On my way and go fight there, bots near a Danger ping back off unless they are clearly winning, and Enemy missing makes nearby bots play safe for a few seconds. Online the server checks the spam limit too and passes pings to your team only. (Test: `godot --headless --path . res://tests/ping_smoke.tscn`; online add `-- --port=N` with a 2v2 server running.)

**Fog of war:** your team sees what its Voyagers, minions, towers and wards see. Everything else is darkened, and enemies in it disappear and can't be clicked. Skillshots and circles still hit what you can't see. Towers and cores are always visible.

**Sight follows terrain:** jungle blocks, lane walls and rocks block line of sight, so the fog takes the shape of the corridors around you instead of a circle, and an enemy around a corner is hidden until the line to them is clear (a unit half round the corner is seen). Towers and cores still see a full circle. Shots, dashes and blinks pass over walls as before; only sight stops. The same rules run on the server, which only sends each team what it sees.

**Static clouds (brush):** the teal patches of haze at lane entryways, river mouths and corridor pockets (24 on Relay Prime, from `clouds` and `river_clouds` in `data/map/three_lane.tres`; 18 on The Delta, from `clouds` and `axis_clouds` in `data/map/triangle.tres`; 8 on The Spire, `BRUSH` and `FLANK_BRUSH` in `map/lane_map.gd`). Anyone standing in one is hidden from enemies outside it, unless they come within touching distance (2.5 m), stand in the same cloud, or have true sight. From inside you see out normally. Attacking or casting from a cloud gives you away for 1 s.

**Reading vision.** A pale line with a dark outline marks the edge of team sight against the gray fog. The ward preview marks the landing spot and traces the visible area with a moving dashed line. Only your team sees the legs unfold and the sight boundary expand when the ward lands.

**Wards:** everyone starts with a free Sensor Buoy in the ward slot. Hold 7 to see what a ward would see at the cursor (its sight cut by walls and blocks, at the spot it would land up to 6 m away), and let go to place it; right-click cancels. It reveals the fog around it, following the terrain like any sight, and a ward inside a static cloud sees that cloud. Your ward's ring traces exactly what it sees. Enemies only see it with true sight: a Null Buoy, Sweep Flare, Sweeper Lens or Survey Drone. Three hits break it (15 gold to whoever breaks it, and the ward's team sees the breaker for 1.5 s); minions, towers and abilities ignore wards. Bots ward the side of the lane ahead that sees the most ground, or a static cloud close by.

**Null Buoy (75 gold, consumable):** press its item key to plant a visible counter-ward at the cursor. It reveals enemy wards and anyone hiding in a static cloud within 8 m (walls and blocks still block it), and enemy wards it can see go blind until it falls. It stands until destroyed (4 hits, 25 gold). One of yours stands at a time; carry up to 2. Bots pick one up after 6 minutes and plant it on enemy wards they spot.

**Last seen:** an enemy Voyager who drops out of sight leaves a fading dashed ring in their team color for 3 s where they were, with an arrow pointing the way they were heading, on the ground and on the minimap.

Null rework tests: `godot --headless --path . res://tests/null_rework_smoke.tscn`. For online prediction and Void Cut visuals, run `charge_online_server.tscn` with `--quick-draft`, then `charge_online_client.tscn` with `--voyager=null` on the same port.

Sight checks and the fog mask share a simplified outline around each jungle block. At rounded corners, sight can stop slightly outside the visible edge. When bots compare ward spots, the visibility calculation checks nearby grid cells for corners instead of scanning the whole map.

Tests: `godot --headless --path . res://tests/vision_perf_smoke.tscn` (line of sight, clouds, and how long a vision update takes) and `res://tests/null_buoy_smoke.tscn` (Null Buoy, ward preview, ward rings, last-seen ghosts). Screenshot the fog with `res://tests/fog_screenshot.tscn` (needs a display; see the file).
- Waves every 30 s (first at 0:05): 3 melee, 3 casters, plus a cannon every third wave. The Spire adds minions from 3v3 up and sends a cannon every second wave from 4v4 up.
- On The Spire, each side has two lane towers, a gate, two core towers and a core. Relay Prime has three towers and a gate on each lane, then two core towers and the core. A structure can't be hit until the one in front of it falls.
- Towers and minions switch to you if you hit the enemy Voyager near them.
- Gold only for last hits. XP is shared between enemy Voyagers within range of a dying minion.
- **Passive gold:** Every Voyager earns passive gold while alive or dead, including bots. Base income accrues at 5 gold per 10 seconds. It combines with item income, and each whole coin becomes spendable as soon as it accrues. The server pays it online. The team pool receives no share.
- **Kills and assists:** a Voyager kill pays the killer 300 gold. Enemies of the victim who damaged, stunned or slowed them in the last 10 seconds, or healed or shielded the killer or one of those Voyagers in that time, split 150 (half the kill gold) and earn an assist, also when a tower or minion landed the last hit. The scoreboard and your panel show K/D/A. All of these numbers are in `data/items/shop_rules.tres` (Income group). Test: `godot --headless --path . res://tests/gold_income_smoke.tscn`.
- **Kill streak bounties:** two kills in a row without dying put a 100 gold bounty on a Voyager, +75 for each kill after that, up to 500. Whoever ends the streak collects it on top of the kill gold, and the assisters split half of it on top of their assist gold (also when a tower or minion lands the last hit). Hold Tab to see bounties as gold badges next to Voyager names; the kill feed reads "Beepis shut down Kite (+325 bounty)". Bots go a little out of their way, and take slightly riskier fights, to end a big streak.
- **Comeback XP:** a Voyager 2 or more levels below the enemy they kill or assist on, on a team whose average level is lower, earns 15% of the victim's kill XP per level of difference as a bonus (up to 60%). The killer gets it on top of the kill XP; each assister gets the bonus. Bounty and comeback numbers are in `data/bounty_rules.tres`; the bots' bounty weights are in `data/bot_tuning.tres` (Bounties group). Test: `godot --headless --path . res://tests/bounty_smoke.tscn`.
- Every Voyager starts with 500 gold. You can only shop inside your own fountain or while dead. The bot buys its suggested build whenever it is there or dead, and recalls to shop once it can afford its next item.

Coupler bots save Buffer for an active chain or a recent hit with an enemy Voyager nearby. They aim Hitch Chain at enemies standing together. Against a lone Voyager, they keep enough mana for Buffer and throw Hitch Chain only when the target is low on health or the fight favors Coupler.

## Wiretap's recordings

- **Recording.** Wiretap records an enemy Voyager's ultimate when it is used within 14 m and in Wiretap's sight. It holds one, or two with the Two Tracks talent. Both teams see the recording's name on Wiretap's nameplate and its icon at the hip. Dying doesn't erase it.
- **Sound Bite.** An enemy Voyager's Q, W or E within the same 14 m and sight leaves a Sound Bite, at most once every 6 s. Wiretap holds one, and a green light on the head reel shows it to both teams. The first Say Again pulse or repeat to hit an enemy Voyager uses it up for 15 (+3 per level) (+10% NRG) bonus energy damage.
- **Playback.** The copy has the original's look, warning and range. It deals 80 / 90 / 100% of the damage, healing and shields, and its KIN scaling uses NRG. Its cooldown and mana cost are Playback's own.
- **What can be recorded.** Every other Voyager's ultimate. A copy brings the ultimate, never the owner's passive or other abilities, and takedowns don't refund it. Where an ultimate feeds on them, the copy brings what it needs: Coupler's links, two Clock marks on every enemy within 13 m for Epoch, two marks on every enemy within 10 m for Sable, a Pickler for Goobler. Ferrite's copy hits enemies who aren't magnetized. Voyagers with several ultimates (Thrum, Sharkbite) are recorded as the one they used.
- **Quick ultimates.** Thrum and Zerus use theirs every few seconds, so they are recorded only while the tape is empty. Their copies play stronger: three minions at once, or both of Zerus's forms for 4 s.
- **Adding a Voyager.** Every new Voyager joins the end of `CAN_RECORD` in `abilities/kits/wiretap_kit.gd` (clients are sent its position, so never reorder it). An ultimate that runs from its data file needs nothing more. A kit file runs as a guest on Wiretap. Rules that live in shared code need an entry in `abilities/kits/wiretap_loan.gd`, which lends the parts and takes them back. `wiretap_smoke` fails for a Voyager that is missing, casts every copy and interrupts each one; `-- audit only=<id>` prints a copy next to its owner's.

## Recognizing Voyager weapons

- **Blades.** Null wears a broad forearm blade with hooks along the back. Shear's plasma blade has a sawtooth spine, while Redshift carries a wide light blade with a hilt. Hush fights with two guarded daggers. Equinox carries pointed swords with pommels.
- **Firearms.** Look for the rails and charge coils on Beepis's railgun, the scope and heavy barrel on Photon's rifle, and the slides and trigger guards on Tachyon's pistols. Spall and Vesper carry rifles with muzzle brakes and magazines.
- **Grip animations.** Beepis keeps one hand on the grip and the other ahead of the coils as the railgun moves. Spall keeps both hands on his rifle throughout each pose.

## Finding a Voyager

Open **Collection > Voyagers**. Press Ctrl + F or / to search by name, title, faction or ability. Esc clears the search first. **Filters** shows the class, range, damage and faction buttons. Filters within a row match any selected option. Different rows narrow the list together. For example, select Assassin and Mage under Class, then Melee under Range to find melee Voyagers of either class.

The Voyagers show as a wall of art cards. While some are locked, the cards are sorted into Owned, Free and Unowned. Click a card (or use the arrow keys) to see that Voyager at the bottom of the screen, with a button that opens them with a Key when they aren't yours.

Click the card again, press Enter or use **Open Full Page** for the Voyager's own page: the model, base stats and mastery, with the other Voyagers in a strip along the bottom. Press Left or Right for the next Voyager, and Up or Down for the next ability. **Abilities** shows costs, scaling, rank values and related talents. **Talents** lists the choices at each level. **Bonds** shows partners and effects. **Skins** puts any look on the model, and wears it or opens it with Credits. **Splash Art** hides the model. Esc or **All Voyagers** goes back to the cards. The Lore tab is hidden until the stories are complete.

## Voyager skins

A skin is another look for a Voyager's model. It never changes size, range, timing or hitboxes. Team lights, visors, blades and ability effects keep their colors, so a Voyager reads the same in a fight. The basic set has one skin per Voyager: new colors and finish on the same model.

Every Voyager releases with a skin. Make it once the final sculpted mesh is in, because the colors are baked onto that mesh. `voyager_skins_smoke` fails if any Voyager in `data/` has none, so a Voyager can't merge without one.

- The list is `data/voyager_skins.json`: name, line, tier and color swaps for each skin. `visuals/voyager_skins.gd` explains the fields and paints the model. The basic set is tier 0. Tiers 1 to 4 are the higher tier skins below. `features` is unused.
- First Light (the eight starter Voyagers) is a matched set in pearl, deep indigo and dawn gold for the season. A Voyager can have any number of skins.
- A unit wears the skin named in its `skin` meta, set before its model is built. Its decoys and afterimages wear it too. An empty or unknown id is the default look. Never rename an id once it is on DEV.
- After changing a color swap or a Voyager's mesh, bake again: `godot --headless --path . res://tools/voyager_skins/bake.tscn` (add `-- only=id,id` for some). Then draw its splash art again (`art/splash/skins/<skin id>.jpg`, for the loading screen) with `res://tools/champion_portraits/portraits.tscn -- skins splash only=id,id`, which needs a display.
- Goobler's skin does not recolor the Pickler.
- Test: `godot --headless --path . res://tests/voyager_skins_smoke.tscn`.

### Higher tier skins

Dock, Orbit, Deep Space and Flagship skins have a model of their own instead of new colors. A Dock skin adds new gear to the Voyager's own body. An Orbit skin also changes the outfit, effect colors, recall and death. A Deep Space skin has its own effects, sounds and movement. A Flagship also changes form at levels 6 and 12, where the ultimate can be ranked up, and draws an effect round the edge of its owner's screen for a second after they take down an enemy Voyager.

- Size, hit area, ability edges and team lights never change, and effect colors stay away from team colors.
- Everyone in the match sees the same form, because it follows the Voyager's level.
- Only the owner sees the kill effect. **Skin Effects On Kills** in Settings turns it off, and it never plays in tournament matches.
- `data/voyager_skins.json` lists every higher tier skin. One appears in the game once its model is in `art/voyager_meshes/skins/`.
- A Deep Space or Flagship skin brings a title and a banner, and a Flagship also brings a ward look. Each has the skin's id in `data/cosmetics.json` and stays hidden until the skin's model is in the game. The banner art is in `tools/banners/skins.py`, and the wards are `ward_<skin id>` in `tools/npc_meshes`. A ward keeps the team's lens and ring and the usual size.
- `visuals/skin_kit.gd` lists the files a skin can have, and `tools/voyager_meshes/README.md` explains how to build one.

## Sharkbite in the Voyager browser

Sharkbite’s base abilities use the usual key labels. Jarvis abilities add the form name before the key, as in **Jarvis W** for Thrash. Both forms show cooldowns without a mana cost.

## Parrying Voyager abilities

A parry against Hawser’s cable blocks the tip heal, slow, tether and displacement. Online, Hawser can still see the Snag recast prompt if the tethered target enters fog. Parrying a Geyser eruption blocks its knock-up and any Cryovolcano slow.

Parrying Sharkbite’s Chomp, Thrash or Deep Dive leaves Bite Marks on the target and prevents Sharkbite from healing off them. A Voyager in stasis also avoids the mark from his javelin recast.

## Lore bonds

Each Voyager's card lists their bonds. Allied pairs trigger effects through specific actions. For example, Keep Up lets Glass use Slipstream to follow Null to his Blink landing point. Each pair's description gives its trigger and effect.

- **Polished Plates (Photon and Albedo).** When Photon's Laser passes through Albedo, it bends toward the nearest enemy. Her basic attacks can also bounce this way while Albedo has Mirror Plate up. The bond has a 6 s cooldown.
- **Shade and Green (Bloom and Mirage).** Graft or Verdant Ring heals for 25% more when Bloom or the recipient is in Mirage's Oasis or within 4 m of Mirage. The bond has an 8 s cooldown.
- **Yard and Builder (Drydock and Truss).** When Drydock comes within 4 m of Truss's turrets, they repair 5% of their max health per second and take 20% less damage for 5 s (cooldown 20 s). Turrets inside his Dry Dock ring get the same for as long as it stands.

Rival pairs form bonds across opposing teams. Taking down your rival awards bonus gold and a temporary buff. Crossed swords mark rivals on nameplates and scoreboards.

Three or more Star Command allies form Wayfinder Crew, marked with a star. When a crew member heals or shields another crew member below 40% health, the heal or shield is 20% stronger.

## Recognizing Voyagers

Astronaut wears a gold visor and a padded suit with joint bellows. Keel carries a curved anchor and wears a greatcoat that swings as he walks. Chorus floats in a pod with a telescoping mast and three dishes.

Among the Kestrel crew, look for Rivet's yellow pads on steel, Shear's leather apron, Drydock's olive and cream paint, Regolith's rust-colored ore and Breach's yellow on charcoal. Bulkhead has a concrete finish, Ballast combines bronze and iron, Salvor has copper and green patina, and Truss wears white and steel.

**Team markers.** Check the ring underfoot for team affiliation. Body colors and surface finishes identify individual Voyagers. Equinox, Umbra and Tachyon have broader limbs, so look for their contrasting plating and trim.

| Voyager | Distinguishing details |
| --- | --- |
| Glass, Hush, Null | Glass has teal facets on charcoal, Hush wears gray wraps with bone bands, and Null has silver plates over slate. |
| Sable, Spall, Vigil, Wane | Look for Sable's brown leather, Spall's brushed metal over tan, Vigil's ivory panels over teal and Wane's navy vest over lavender. |
| Beepis, Redshift, Kite | Beepis has teal panels on white, Redshift has burnt orange on charcoal and Kite has green on sand. |
| Kessler, Payload, Coil | Kessler wears orange pads over gunmetal, Payload wears sand pads over olive and Coil has copper plates over graphite. |
| Equinox, Umbra, Tachyon | Equinox wears ivory and navy, Umbra has gold trim on dark plum and Tachyon has violet plates on silver. |
| Hoo-Ahn | A white armored hull on four legs with amber stripes and one big lamp. Unfolded, its plates open and a barrel longer than its body runs out. |
| Matriarch | A gray elephant on four legs, the largest body on the roster, with violet night-sky ears, glass tusks and a red riding blanket. |
| Retrograde | A small banded planet in a tilted ring instead of a head, and a bladed ring floating behind his back. |
| Wiretap | A tape reel for a head, a tan trench coat with wine lapels and a take-up reel on the back. A green screen at the hip shows the ultimate it has recorded. |
| Klaxon, Hawser, Sharkbite | Klaxon has amber trim on charcoal, Hawser wears tan and teal, and Sharkbite has gray scales and white plates. |
