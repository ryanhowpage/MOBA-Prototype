# Maps And Modes

_Relay Prime (5v5), The Delta (3v3v3) and The Spire, and the 5v5 team systems._

## Practice Range

Choose **Play > Practice Range** and press **F4**. The [practice controls](../guides/controls.md#practice-range) also work with the window closed.

- **Voyager** lets you switch characters while keeping your items, settings and bots. Load a saved build, adjust level and gold, or reset skills. For repeated casts, enable No Cooldowns and Infinite Mana.
- **Game** controls the clock, waves and practice turrets. Pause stops the clock, waves and minions. You, bots and dummies can still act. Buff durations, combo windows and the damage meter keep counting while the range clock is paused. To practice last hits, select a side and wave type, then send waves manually or enable automatic waves.
- **Dummies** lets you place an ally or enemy. Alt-click a dummy or select it in the list to change its health, level, resistances and walk speed. Compare the same combo against different defenses using the damage meter on the right.
- **Bots** lets you choose a Voyager or Random, then add an ally or enemy.

Restarting or swapping Voyagers keeps your earned level and gold. Leaving the range resets both and clears No Cooldowns, Infinite Mana and Free Items. Removing a bot also removes its pets. Refill restores a Shielded dummy's shield.

Use the rulers on both sides of the deck to judge reach from the firing line. Identify dummies by their equipment. Stationary dummies have clamps, Moving dummies have skids, Shielded dummies carry a shield, Healing dummies have medical canisters and Fights Back dummies raise their fists.

The meter separates Kinetic, Energy and True damage by source. Switch between your last combo, recent damage, the session and damage taken. **Reset Everything** clears items, gold, bots and extra dummies and turns off cheats.

## Maps and modes

Relay Prime, The Delta and The Spire use warm lane plating, a gray deck and dark jungle blocks. The Spire is a frozen comms station above a cloud sea: a cold blue-gray deck with drifted snow, icy walls, and winches and vent fans on its cover blocks (`map/looks/spire.gd`; the snow and clouds are baked by `tools/spire_art/bake_spire.py`, so rerun it if the Spire's layout changes). The outer faces of sculpted walls and jungle blocks follow the collision boundary. Rounded edges slope inward. A low bank of mist marks the edge of static clouds, and allies remain visible inside. Props on top of the blocks are decorative and leave movement and vision unchanged. Each map has its own color grade: Relay Prime has warm lane light over cool steel shadows, The Spire is cold and crisp with violet shadows, and The Delta has sooty brown shadows with firelit highlights. All three also get the same extra contrast and color (`PUNCH`, `PIVOT` and `VIBRANCE` in `visuals/post_fx.gd`), so Voyagers and effects stand out from the floor. **Settings > Video > Post-Processing** (Off, Low, High) controls the contact shadows (ambient occlusion) and the dark outline round everything that stands up. Low uses faster contact shadows; Off turns both off to improve performance on slower hardware. The color grade stays on at every level.

**Settings > Video > Ability Light** toggles the light abilities and fires throw on the ground around them (`visuals/fx_lights.gd`). Only the map takes it, so Voyagers stay darker than the floor and easy to see. Effects you can't see give no light, and at most 12 lights show at once. The sun stands behind the scene (`MapLook.KEY_ANGLES`), so shadows fall toward the player, on the lanes too. Each map's floors and blocks carry warm and cool painted patches (`MapLook.PAINT`).

**Settings > Video > Map Detail** toggles the painted wear on floors and walls and the props along the walls. It starts off on graphics built into the processor. Every map shares six painted surfaces (`map/map_paint.gd`, painted by `tools/map_look/bake_surfaces.py`). The props (`map/looks/prime_props.gd`, `delta_props.gd`, `spire_props.gd`) are merged into a few large meshes while the map loads, hug the walls and never stand on a lane or a camp. Corners and glow on the floor come from one picture per map (`map/map_light.gd`) and stay on. After changing a map's layout, look or props, make that picture again with `tools/map_look/light_dump.tscn` and `bake_light.py`.

**Settings > Video > Map Atmosphere** toggles ambient lighting, particles, water effects and wildlife. Parting Brush, Snow Footprints and Base Crews And Ships have boxes of their own beside it and need it on. These effects leave movement and vision unchanged. Light shafts stay off lanes and the river. Only visible units leave wakes.

**Settings > Video > Visual Effects > Changing Skies** (`visuals/map_mood.gd`) makes each map's sky and light grow more tense during a match. The clock brings on most of it slowly, from 5:00 to 26:00 (The Spire from 3:30 to 16:54; it follows `minion_look_seconds`). The rest comes when a base is close to falling: a gate down, a core tower down, then the core open and losing health. Relay Prime's nebula turns into a plum storm cloud, The Delta's molten rivers swell and light the smoke, and The Spire's cloud sea turns violet. Soft lightning gathers over the base in trouble, in the sky only. The sunlight keeps its direction and nearly all of its strength, so Voyagers stand out as before, and it shows nothing that the buildings' health bars don't. Test: `tests/map_mood_smoke.tscn`.

| Map | Ambient effects |
| --- | --- |
| Relay Prime | Violet dust, moths in cool light shafts, river ripples and void rays gliding below the deck edge |
| The Delta | Embers, warm light shafts, ripples in coolant puddles and scrap gulls over the jungle |
| The Spire | Wind streaks, frost, cold light shafts and sky whales in the cloud sea below the deck |

A dashed rim with inward chevrons marks tower range and jungle camps. A tower's rim shows only while your own living Voyager is within 6 m of it or inside it, online and offline. During Leviathan, Salvage Hauler and Sentinel wind-ups, the fill spreads toward the toothed rim as the hit approaches.

> **Maps and modes.** One client plays every mode. The main menu's **Play** >
> **Play Vs Bots** shows three map buttons, each with its mode under the name:
> **Relay Prime** (5v5), **The Delta** (3v3v3), three teams of three on a
> triangle map, and **The Spire** (1v1 To 5v5), the single-lane modes.
> Picking one opens Voyager select. Voyager select can still switch team size
> and The Delta. Host game and the lobby pick any of the three maps
> online (`--map=prime|delta|spire` on the dedicated server).
>
> **Play > Tutorial > The Delta** teaches the map in 11 steps ([how it works](../guides/menus-and-features.md)).
>
> **How The Delta is won: last team standing.** When a core falls, its team
> is out: its Voyagers stay dead (they can watch), its towers, gates and
> minions leave the map, and nobody counts it as an enemy. Each Voyager on the team that destroyed the core
> gets 250 gold. The other two teams play on, and the last team left wins.
> From then on every wave on the lane those two teams share comes out as super
> minions, and towers, gates and cores take 1.5x damage. Both core towers must fall before their core can be hit,
> including the tower facing the eliminated team.
>
> **The side lane.** The two lanes that led to the knocked-out team join into one
> long side lane (about 240 m, against 117 m for the shared lane) that runs
> through its empty base, inside the walls. Each remaining team keeps sending
> waves from its own end, and they meet in the middle, in the fallen base. A wave
> that wins walks on up the other half and attacks the outer tower, inner tower,
> gate, core towers and core there, as on any lane. Side lane waves are normal
> minions until the gate at the far end falls, then super minions. Minions
> already in those two lanes when the core falls keep walking. Towers rebuilt
> from ruins along the way fight for whoever holds them. The lane's plating and a line
> on the minimap show it, half in each team's color. One bot per team plays the
> side lane and the others group on the shared one. In code: `Game.refresh_lanes`,
> `Lane.joined`, `BotTeamPlan.side_laner`; settings `final_duel_side_lane` and
> `final_duel_side_super_minions` in `delta.tres`. Pictures:
> `tests/side_lane_capture.tscn`.
> **Per-mode numbers** live in `data/modes/delta.tres` (`ModeRules`):
> `elimination_gold` (250) and `ally_heal_shield_mult` (1.2: heals and
> shields you give other Voyagers, from abilities and passives, are 20%
> stronger on The Delta; heals on yourself are not). Other modes use the
> defaults in `data/mode_rules.gd` (1.0x, no elimination gold, no final-duel
> boosts). Test:
> `godot --headless --path . res://tests/delta_elimination_smoke.tscn`.
>
> **The Delta's map and objective.** The triangle is about 20% larger than
> it was (96 m lanes, outer towers 32 m from each base) and has terrain like
> Relay Prime: solid hull blocks shape each jungle, brush clouds hide you,
> and a rim plus a walkable outline (`Game.map_bounds`) keeps everyone on the
> deck. Terrain is laid out once in `data/map/triangle.tres` for one sixth of
> the map and mirrored and turned, so all three jungles match. There are no
> Salvage drones, Relay gate or relics on The Delta (`salvage_drones`,
> `relay_gate` in `delta.tres`); base teleport opens at 11:00 and pool items
> unlock at 18:00. Lane minions pay 30% more (`minion_gold_mult`) and camps
> read `data/map/delta_*_camp.tres`. Its objective is the **Reactor** at the
> center (`entities/capture_reactor.gd`, numbers in `data/reactor_rules.tres`):
> it opens at 8:00 (every team is warned 45 s before); stand in its ring with no enemy Voyager there for 20 s to
> capture it (each extra allied Voyager in the ring charges it 25% faster; two teams in it freeze the charge, leaving drains yours) for
> 150 gold each, 150 pool gold and 4 empowered waves (+50%). Each allied Voyager also earns
> 1 gold per second, and the team deals 15% more damage to structures, until the Reactor reforms 3 minutes later. Tests: `res://tests/triangle_map_smoke.tscn`,
> `res://tests/reactor_smoke.tscn`, `res://tests/three_team_objectives_smoke.tscn`.

On all three maps, the visible faces and rounded corners of jungle and cover blocks follow the movement boundary. The gap between blocks shows where a unit can walk, provided its body fits.

## Destroyed structures

When a tower, lane gate or Core falls, its remains stay visible. You can walk through the rubble. On Relay Prime and The Delta, a tower ruin appears through the dust. Recapturing the tower clears the debris. The same sequence plays offline and online.

## Fountain and structure markers

Inward ticks break up the dashed team line around each fountain pad. A similar line with drifting motes surrounds a protected Core while you cannot hit it. On Relay Prime, look for the dark alloy rim and slowly circling motes around the Relay gate pit.

## 5v5 mode: map and team systems

**Relay Prime jungle routes.** In each quadrant, follow the side lane, cut through the camps or run along the river. Large walls separate these routes. Leave the side lane through a gap in the wall and check the brush just inside. The old passage behind the lane is gone. Look for the Overclock Sentinel, Scrap scouts and Raider pack in clearings along the lane route. The minimap shows the revised walls and openings.

**Relay Prime landmarks.** The big rock in the middle of each jungle quarter carries its own landmark: a drill rig on the left, receiver dishes at the top, fuel tanks on the right and a container yard at the bottom (`map/looks/prime_landmarks.gd`). They are scenery only.

**Minimap timers.** Repair Nodes show as a small cross, filled while lit. Under an empty camp or a used node the minimap counts down its last 60 seconds. It shows only what your team knows: something an enemy took unseen looks untouched.

Jungle blocks stop vision at their visible edges. Fog of war follows the same boundary, so units just behind the edge stay hidden unless another source reveals them.

Pick **5v5** on Voyager select to play the three-lane map. 1v1 to 3v3 stay on the single lane.

**Map.** A mirrored square about 139 m across: blue bottom-left, red top-right. Three lanes (top, middle, bottom), each with three towers and a gate per team, then two core towers and the core. Each tower is shielded until the one in front of it falls, and a gate opens once the last tower in front of it falls; destroying it makes the other team's minions on that lane spawn as super minions, and opens the core towers (any one gate is enough). Waves come out with heavier plating as the match goes on (from 10:00 and 20:00, on The Spire from 7:00 and 13:00: `minion_look_seconds` in the mode rules), and super minions have a look of their own. Only the look changes, never a number (test: `tests/minion_looks_smoke.tscn`). Towers take half damage for the first 6 minutes. Tower shots ramp up on Voyagers: 100%, 140%, then 180% damage from the third shot in a row (150, 210 and 270 for an outer tower), kept when the tower switches Voyagers; at full ramp each bolt also splashes half its damage on enemies within 2.5 m. The ramp drops after 2 shots in a row at minions or 5 s without a Voyager shot (`data/tower_rules.tres`; test: `tests/tower_ramp_smoke.tscn`). A river runs corner to corner, with the **Salvage drone** pit on one side and the **Relay gate** pit on the other. On Relay Prime the land camps first appear at 0:30. Each river half has a Prism Koi at 3:15, returning 150 seconds after capture. The killing team gains 30% movement speed inside that half for 30 seconds and a 75-second Wake Beacon. Each jungle quadrant holds minor camps and one major camp, and each half of the map adds an Overclock Sentinel, a Scrap scouts and a Raider pack camp along the lane route. Clearing the Sentinel gives Overclock for 90 seconds: 15% attack speed and 15 ability haste. Anyone can clear the camps, monsters fight back and walk home if you pull them too far. Bots spread across the lanes, and a bot set to Jungle plays the jungle instead (see below).

**Team gold pool** (shown on the Team Ordnance strip on the left): whenever a Voyager earns gold, they keep all of it and their team's pool gains an extra 10% on top. It pays for ruin recaptures, Team Ordnance, and for items once your team has unlocked that with Salvage drones.

**G** interacts with what's next to you: recapture a ruin, pick up salvage, or spend one of your team's stored relay cells. **T** in your fountain starts a base teleport.

- **Recapturable ruins.** A destroyed tower leaves a ruin. Stand next to it and press G to bring it back for your team (pool gold first, then your own; damage cancels the channel). Each flip costs more and comes back stronger: 300 / 450 / 675 gold at 40 / 50 / 60% strength, then x1.5 cost and +10% strength each time, no cap. Truss's Dug In reduces the gold price and paid channel time by 25% (225 / 338 / 506 gold and a 3-second channel). Destroying a recaptured tower pays a third of what it cost. A recaptured tower never re-gates what's behind it.
- **Salvage drones.** At 6:00 three drones spawn in their pit and fight back as a pack (1600 health, 35 Kinetic and Energy Resist, 60 damage shots). Only the last drone drops salvage; either team can pick it up (G, 1.5 s, damage cancels) for 250 gold each and 400 to the pool. The next pack comes 5 minutes after one is taken. Later packs pay more: +50 gold each and +100 to the pool per pack, up to four steps. The first team to take two can buy items with pool gold right away, the other team 2:30 later, and both at 30:00.
- **Repair Nodes.** Six glowing pads: one in each loop around mid, and one in the pocket off the bottom lane on blue's side and off the top lane on red's. Walk over a lit one to get 15% of your max health and mana back. They light up at 3:00 and return 90 s after each use.
- **Relay cells.** Each side has a major camp that gives a **Power Cell** and one that gives a **Signal Cell** (3-minute respawn). The team that lands the last hit on the camp stores its cell: nobody picks anything up or carries it. A team stores up to 2 of each kind until they are spent, and a third is lost. Any teammate spends one with G where they stand, and the HUD says what G will do. Power Cell: G at an empty ruin recaptures it free, G at an allied tower that isn't overloaded yet overloads it (+50% damage and range for 120 s), G in your fountain cashes it in for 150 pool gold. Signal Cell: G anywhere else outside the fountain plants a 90 s beacon that reveals a wide area and is a base-teleport destination; enemies can destroy it. A cancelled channel keeps the cell. After an overload or a cash-in, G waits 0.75 s before it spends anything else, so a double press uses one cell. Your team's counts show in the top-left panel; enemies can't see them. Bots spend only the cells they earned themselves. Rules: `core/team_cells.gd` and `core/team_systems.gd`; the store: `core/team_pool.gd`.
- **Base teleport.** Press T in your fountain, then left-click near a lit destination on the map or minimap: any Signal Cell beacon your team has planted. (`teleport_to_towers` and `teleport_to_ruins` in `data/team_rules.tres` add towers and held ruins.) 3 s channel on a chevron relay pad; both teams see a marker charge where you'll land (with a lock-on sound), then a column of light where you left and a beam slamming down where you arrive. Open for the first 90 s, then off until the second Salvage drone pack spawns, then on for good. Works the same online: the server sends your destinations and checks the teleport, and says why if it can't start.
- **Team Ordnance.** Four calldowns on the strip on the left (click one; no keys are set by default, bind them in Settings > Controls). Capture the enemy [Jammer](gameplay.md#relay-prime-objectives) to unlock them; both teams have them by 25:00. Each team can use each calldown once per match, with a 20-second lockout after any use. The cost comes from pool gold first, then your own. **Recon Satellite** (300 gold): a scan crosses the map in 3 s and reveals the enemy Voyagers it passes for 10 s, and enemy wards for 60 s. **Supply Pod** (400 gold): lands within 12 m of you after 2 s, damages and knocks back enemies, then lets each ally collect it once for a shield, a heal and move speed. **Rail Strike** (600 gold): hits a 5 m circle on ground your team can see after 2.5 s, then slows enemies there for 3 s. **Siege Walker** (500 gold): drops a heavy siege minion in the lane you pick. The strip also shows which calldowns the enemy has used. Bots use them too.
- **Relay Leviathan.** At 18:00 the creature appears in the river gate pit. Attack it to start a 90-second fight. Winning participants receive relics, and every allied Voyager receives 100 gold plus 50 for each previous win. From the third win onward, the winner gains 150 seconds of stronger waves and structure damage. The creature reforms after three minutes.
- **Salvage Hauler.** A team's second drone pack kill unlocks the Hauler. From then on it docks at the Salvage drone pit in place of each new drone pack, on the same five-minute timer. Defeat it for 150 gold and 300 XP per allied Voyager and an allied ship that pushes the lane with the most enemy towers for up to two minutes.
- **Relics.** Each Voyager brings three relics: by default their own class's relic and the next two, or pick three yourself in the "Relics (pick 3)" row on Voyager select (5v5 offline). Winning a gate fight lets you pick one of them (20 s, the first is chosen if time runs out); winning again with the same relic upgrades it, up to tier 3. The relic shows under the Team Ordnance strip. **Gravity Anchor** (Engage, active on 8): pull nearby enemies toward you. **Bastion Field** (Warden): when you crowd-control an enemy Voyager or heal, shield or buff an ally, allies near you get bonus Kinetic and Energy Resist. **Resonance Prism** (Enchanter): your heals and shields also give move speed and a small extra shield. **Singularity Lens** (Mage): your area abilities slow. **Railcharge** (Marksman): every fourth attack (every third at tier 3) pierces to an enemy behind the target. **Momentum Core** (Fighter): damage taken builds Kinetic. **Hull Plating** (Tank): part of the damage you take comes back as a shield. **Phase Drive** (Assassin): after 5 s away from enemy Voyagers, your next hit on one deals bonus true damage, and a takedown shortens your Q, W and E cooldowns. Tier numbers are in each relic's tooltip.
- **Lore bonds.** Voyager select previews the bonds formed by locked team picks, and the match HUD shows yours above the ability bar. With Trust Your Gut, Astronaut can set up an enemy for Capcom’s Comms Burst. With Two Hunters, Sable and Null reveal and slow an enemy they hit together. Rivals such as Beepis and Redshift form a bond on opposing teams. Three Star Command members on one team form Wayfinder Crew. When a bond activates in sight, both teams see its effect and hear its sting. See [Voyager bonds](voyagers-and-match.md#lore-bonds) for triggers and team requirements.


**Tuning:** `data/map/three_lane.tres` (layout, structures, super minions, which major camp gives which cell), `data/map/minor_camp.tres` and `major_camp.tres` (monsters), `data/team_rules.tres` (pool, ruins, drones, relay cells, teleport, the Ordnance lockout, Leviathan timers, rewards and combat), `data/team_buffs/*.tres` (one file per calldown, with its cost), `data/relics/*.tres` (one file per relic, numbers per tier), `data/synergies/*.tres` (one file per bond).

**Walking around structures.** Units stop at the edge of a tower's hexagonal pad. At a lane gate, both pylons block movement and the space beneath the light bar is open, even while the gate is shielded.

**Jungle bots.** A bot on Jungle routes between camps by how soon it can start each one: the walk, or the wait for the camp to respawn if that is longer, so it heads for a camp that will be up when it gets there. Camps on the enemy's side cost a little extra and open from level 5, or from level 3 when the enemy's top monster farmer is seen elsewhere or dead (counter-jungling). It takes the major camps from level 4 once it reckons it can win the fight alone, and uses their relay cell: it plants a Signal Cell where it is, and takes a Power Cell to the nearest allied tower to overload it (or to the fountain to cash in). It takes the Salvage drones from level 9, or level 6 with an ally at the pit, and picks up the salvage. From level 3 it ganks an enemy Voyager it can see near it when that enemy is hurt or already fighting one of its allies and the fight odds there are good, and gives up after 10 s or at an enemy tower. While it's still too weak for a camp, or nothing respawns soon, it helps the nearest lane. Its thresholds are exports on `core/jungle_ai.gd` and in `data/bot_tuning.tres`.

**Bots as a team.** Bots weigh every fight by *fight odds*: the health and damage of both sides near the spot, towers included (1.0 is even). They trade in lane when the odds are good, go all in on an enemy they expect to kill in a few seconds, stay in a winning fight down to 18% health instead of 30%, and back off when the odds turn. Each bot rolls its own temperament, a little braver or more careful. Each team also makes one call on the neutral objectives (`core/bot_team_plan.gd`): it gathers at the Salvage pit just before the drones spawn (three bots early, the whole team from 14:00; the jungle bot keeps farming until it is time to walk over), gathers for the Relay Leviathan at 18:00, contests the Hauler and escorts or defends its push, and comes to defend a major camp an enemy is taking. When the enemy team shows up at the objective, healthy allies nearby come to help and they fight it out while the odds allow (on The Delta, fight odds count only the team they are fighting, since the third team is as likely to hit either side); when they are clearly losing there, the team backs off for a moment. All of these numbers live in `data/bot_tuning.tres`.

**When bots leave a wave.** For an uncontested objective, bots compare the time until it opens with their travel time. Healthy bots can finish nearby minions before leaving or recalling to shop. A contested objective takes priority. During a regular late push, a full squad can send one healthy bot to clear a safe wave on another lane on its own side of the map. The bot rejoins when the wave is gone or enemies contest the push. See [Bot lane presence](tuning.md#bot-lane-presence) for the settings.

**Bot last hits.** Lane bots account for incoming minion and tower attacks when choosing a target. They can wait for a finishing blow or prepare a minion under a friendly tower. When pushing, they attack a healthier minion if they have time to swing again before a last hit comes due. Bots defending against a siege use the same timing.

**Bots pushing and picking fights.** Bots hit enemy towers while two or more of their minions stand in the tower's reach and the tower isn't shooting them (or when they can finish it off), and hit gates and the core whenever the enemy Voyagers there don't outweigh them. They step back out when a tower turns on them. When a team has two more Voyagers alive than the enemy (after a won fight), or from 20:00 whenever the numbers are even, it calls a group push down the lane whose enemy structure is closest, most hurt and has its own wave furthest up; the push ends when the enemy respawns or the team loses the fight there. When two or more enemy Voyagers gather at one of their structures, the nearest bots come to defend it. In fights a bot focuses the enemy Voyager it can kill fastest, favoring one its allies are already hitting and avoiding one under its own tower, steps in for a free hit when an enemy goes for a last hit, and walks out of a fight its side is losing before it gets low. The numbers are under Targeting and Pushing in `data/bot_tuning.tres`.

**The Spire's rules:** The Spire has its own tuning file, `data/modes/spire.tres` (see `data/mode_rules.gd`): shorter respawns (4 s + 1.7 s per level, instead of 6 s + 2.5 s), a 6 s recall, 400 extra starting gold (900 in all), bigger minion waves as teams grow (`wave_extra_minions`, `cannon_every_by_size`) and overtime (`overtime_seconds`): from then on every wave is super minions and structures take 50% more damage, plus 25% more each minute (`overtime_ramp_per_minute`), and the kill feed announces it. Test: `godot --headless --path . res://tests/spire_rules_smoke.tscn`.

**Capture markers.** On The Delta and The Spire, watch the Reactor or Beacon ring fill outward in the capturing team's color. A flash, shockwave and column of light signal when the objective opens or a team takes it. During recharge the ring keeps the holder's color. The text above the objective fades while Voyagers fight there.

**The Spire's layout (the Switchback):** one lane that swings through the middle in an S (`map/lane_map.gd`, about 113 m from spawn to spawn). The map is the same for both teams turned half way round, so everything is written for blue's half and red's copy of a point (x, z) is (-x, -z). Each team's outer tower guards its own bend. The ground behind it, across the big wedge, is that team's home yard: two camps, brush and a door into the base. The team that is behind can still farm and has more than one way out. Ten cover blocks (`LaneMap.cover_blocks()`) and the base walls make up the map's `LaneWalls`, so they block walking and sight and units path round their corners. The Practice Range keeps the older, narrower deck with a straight lane.

**Team doors:** each base wall has two doors (`LaneMap.DOORS`, `map/team_doors.gd`) that only its own team walks through. To the enemy, their minions and jungle monsters a door is a wall: `Game.walls_for(team)` holds that team's walls with the other doors closed, for finding a way round, and `TeamDoors.stop()` holds them at its face. Doors don't block sight, and dashes, blinks, knockbacks and shots pass over them as over any wall. Your own doors show chevrons, the enemy's show bars. Test: `res://tests/spire_doors_smoke.tscn`.

**The Spire's gate comes back:** a destroyed gate stands again after 3 minutes (`gate_rebuild_seconds` in `data/modes/spire.tres`, `LaneGate.rebuild`), at full health and worth no gold. The enemy's minions come out normal again and the core towers left can't be hit until it falls. Both teams see the timer. In overtime it stays down.

**The Spire Beacon:** The Spire's capture objective (`data/spire_beacon.tres`, a `ReactorRules` with the "beacon" look; `ModeRules.reactor` in `data/modes/spire.tres`). It opens at 5:00 at mid-lane while both teams have lost as many towers. Once one team has lost more, it opens where that team's outer tower stood (`opens_by_trailing_team`); the spot is picked 45 s before it opens and the feed says where. Hold its ring alone for 15 s to capture it: 100 gold for each Voyager, and enemies within 14 m are revealed while you hold it. The 2 empowered waves (+30%) go only to a team that has lost more towers than the other (`waves_for_trailing_team_only`). It recharges 2:30 later. Main ticks it, because The Spire has no team systems. `Game.reactor()` returns it, or The Delta's Reactor. Bots group for it through `BotTeamPlan`. Tests: `res://tests/spire_beacon_smoke.tscn`, and online `res://tests/spire_beacon_online_client.tscn` against a `--map=spire` server. Screenshots: `res://tests/spire_beacon_capture.tscn -- <folder>` (needs a display).

**Spire home camps:** each yard has two camps (`LaneMap.HOME_CAMPS`, `data/map/spire_camp.tres`), about 11 s from their own fountain and 20 s from the enemy's. Anyone can take them. At 3v3 and up, the last bot of each team is a `JungleAI` that farms them (`Main.SPIRE_CAMP_BOT_SIZE`). Test: `res://tests/spire_flanks_smoke.tscn`.

**Bot sim (optional):** `godot --headless --path . --fixed-fps 30 res://tests/bot_sim.tscn -- --minutes=30` plays a 5v5 with ten bots (add `--delta` for a 3v3v3 on The Delta, where `--roster-seed=N` draws the three teams and `--rotate=1` or `2` turns them round the bases, or `--spire --team-size=N` for The Spire at 1v1 to 5v5, which also reports each team's average level, gold earned and CS) as fast as the machine allows and prints team fights, fights and contests at neutral objectives, jungle CS, objectives taken and match length, structures lost per team, won team fights and how many led to a structure within 90 s, and deaths under enemy towers, plus a `SIM_JSON` line. `--items=path.json` also writes every Voyager's item buys and sells with match time, level and gold. `--tune=name=value` tries another `data/bot_tuning.tres` value and `--verbose` prints a line a minute. Bots roll dice, so run it a few times and average.

**Tests:** `tests/jungle_bot_smoke.tscn` (bot picks, lanes, jungle bots), `tests/map_5v5_smoke.tscn` (map, waves, bots, jungle, gating), `tests/team_systems_smoke.tscn` (pool, ruins, drones, teleport, relay cells), `tests/team_buffs_smoke.tscn` (Team Ordnance), `tests/relay_gate_smoke.tscn` (on-map Leviathan, relics), `tests/relay_gate_bots.tscn` (bots take the gate), `tests/synergy_smoke.tscn` (bonds), `tests/minion_lane_smoke.tscn` (minions stay in their lanes), `tests/relay_prime_bounds_smoke.tscn` (movement stays on Relay Prime: walks, dashes, blinks, leaps, knockbacks, every Voyager's abilities, bots; rim wall and Relay floor nodes). Screenshots of the edge and the Relay floor: `godot --path . res://tests/relay_prime_walls_capture.tscn -- <folder>`.
