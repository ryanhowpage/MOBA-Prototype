# Gameplay design reference

## Reactor loadouts

[Reactor pages](reactor-pages.md) apply across modes. Each player can spend points in Weapons, Hull and Systems, equip a Module and accept an optional Strain for more points. The reference lists each effect and the Recommended Module for each class.

## Bot lane coverage

When a standoff at Salvage drones or the gate stalls, bots return to farming before trying again. While the team waits at an uncontested objective, nearby bots can break away to clear unguarded waves. An allied minion walking toward a target no longer causes a bot to skip a last hit. See the objective stall and lane cover settings in `data/bot_tuning.tres`.

## Relay Prime objectives

In 5v5 Voyager Select, the captain has 15 seconds after picks lock to place the team's Jammer at one of five marked sites. Teammates can see the captain's hover. Bot captains and expired timers choose a random site.

Both Jammers come online at 8:30. The objective timer gives 45 seconds of warning. Stand inside the enemy Jammer's six-meter ring for 20 seconds alone, 15 with two Voyagers or 12 with three or more. A living defender freezes progress. An empty ring loses 10% per second. Camp monsters can share the ring. A capture unlocks Team Ordnance and pays every capturing teammate 50 gold. The powered-down body stays in place. Both teams gain access to Ordnance by 25:00.

A team's second Salvage drone pack kill unlocks the Salvage Hauler. From then on it docks at the Salvage drone pit in place of each new drone pack, on the drone respawn timer (5 minutes; the objective timer and 45-second warning name it). It has 6,000 health plus 150 per full minute after 12:00, and 40 Kinetic Resist and 40 Energy Resist. The Hauler is a big armored war drone. Every four seconds it slams a three-meter radius around its biggest damage dealer over the last five seconds for 90 damage. A gold ring marks the spot 0.75 seconds before the slam lands. Ten seconds without damage resets it.

Each winning Voyager receives 150 gold and 300 XP. A friendly Hauler with 75% of the neutral ship's health, resists and damage leaves the fountain for the lane with the most enemy towers, favoring mid on a tie. It deals double damage to structures and lasts two minutes. Destroying it splits 100 gold among the opposing Voyagers. The next neutral Hauler docks five minutes after its death.

At 18:00 the Relay Leviathan appears at the gate pit. The first hit starts a 90-second fight. The killing team earns the usual gold, participating Voyagers receive relics, and the third win onward triggers the Leviathan siege. A minion's killing blow wins the objective for its team. Thrums earn participation credit through minions they spawn or Commandeer. After a kill or timeout the creature reforms in three minutes. The Leviathan fights the nearest Voyager with Tail Lash (110 kinetic, 4.5 m). Every 7 seconds it uses Void Slam: a 5 m ring shows for 1.4 seconds, then deals 160 energy damage. Every 12 seconds it uses Wing Gust: an 8 m, 90-degree cone shows for 1 second, then deals 120 energy damage and knocks Voyagers back 3 m. Once per fight, below half health, it uses Abyssal Dive: it can't be hit for 1.5 seconds, a 3 m ring shows under the farthest fighter for the last 1.2 seconds, then it bursts up there for 200 energy damage and a 0.75-second knockup. For the fight's last 20 seconds it enrages and attacks 30% faster. All numbers live in data/team_rules.tres.

## Voyager kits and stats

| Voyager | Current behavior |
| --- | --- |
| Coil | Charged Fist dashes up to 4 m toward the cursor, resets the attack timer and empowers the next attack. Its base cooldown is 9 s. |
| Thrum | The Voyager browser and draft hover card show the Hornet and Carapace brood abilities alongside the base kit. |
| Drogue | When High Orbit is ready, the range previews for Q and E show their extended reach. The passive panel shows when the boost is available. |
| Hush | Dead Signal adds 30 energy damage, plus 5 per additional level and 20% NRG, on ability hits against a Voyager with no allied Voyager within 5 m. Minions do not count. Feedback Spike deals 85 energy damage, plus 35 per additional rank and 60% NRG. Dead Air deals 60 energy damage, plus 30 per additional rank and 45% NRG. It silences and slows by 30% for 1 s. Its own hit and Hush's follow-up ability hits for 1 s trigger Dead Signal even beside allied Voyagers. Long Silence extends both the silence and slow to 1.5 s. Dropout deals 175 energy damage, plus 100 per additional rank and 70% NRG, and caps victims' sight at 3 m for 3 s. Signal Jump blinks up to 6 m and strikes the nearest enemy within 3 m for 50 energy damage, plus 25 per additional rank and 40% NRG. A Voyager kill or assist within 3 s restores one use, including one charge with Ghost Signal. Long Feedback at level 20 extends Feedback Spike from 8 m to 10 m. |
| Monolith | Grav Well pulls nearby enemies on cast. Its slow field follows Monolith for 1.5 s. |
| Null | Void Cut hits a 30-degree, 3 m cone for 55/85/115/145 +50% KIN kinetic damage and slows enemies by 30% for 1.5 s. Its 0.6 m center strip adds 25/40/55/70 +15% KIN true damage. Event Void holds 1/2/3 charges at levels 6/12/18. Each costs 100 mana. Casts must be at least 1 s apart and within 5 s of the previous cast. Spending the last charge or letting the window expire starts the 80/75/70 s cooldown. All charges return together. At level 20, Event Horizon adds a charge or Quick Collapse makes follow-ups free and increases their damage by 20%. |
| Payload | The strike reticle follows the shorter time to impact while Overwatch is active. |
| Roche | The passive panel shows stored Tidal Mass. Tidebind draws a beam between Roche and the target while the tether holds, including during pauses. |
| Shear | Shear starts with 620 health and 59 Kinetic. Spin Cut and Finishing Cut deal 55 and 46 base damage respectively. Finishing Cut stuns. The Smoldering Cut talent adds 60 burn damage over 3 s. Molten Rush deals 147 base damage and leaves a seam that deals 32 damage per second. |
| Solstice | Sunbolt deals 85 base damage in Day and 53 in Night. Noon deals 43 in either stance and Twilight deals 53. Her ultimate combines both stances for 6 s, grants 30 NRG and shortens cooldowns on abilities cast during the stance by 10%. On cast she also gains 15% move speed and a shield for 3 s. The shield scales with rank and NRG. |
| Truss | Dug In reduces the price and channel time of paid tower rebuilds by 25%, even with no nearby constructs. Power Cells still give a free rebuild at their usual range and channel time. Truss loses the bonus health and energy power from Dug In on death. When its Tripwire charges are full, a Truss bot can place a mine by an exposed Arc Turret. Arc Turrets scan while idle. When a turret fires, its head follows the target and a green bolt marks each shot from muzzle to impact. |

Molten Spin on Shear, Supernova on Corona and Vent Flare on Flashpoint distribute their burn damage over 3 s.

## Items and recommended builds

Shear's Hull-cutter build uses Finishing Cut to stun its target. The recommended purchases are listed in [the build data](../../data/items/champion_builds.tres).

### Relay gate relics

Each relic grants stats at each tier alongside its effect. Hover over the equipped relic to see its bonuses. Phase Drive, Momentum Core and Resonance Prism grant adaptive power. A build that favors NRG receives the listed amount as NRG. A build that favors KIN receives 60% of that amount as KIN, rounded to the nearest whole point. When the build is tied, the Voyager's kit decides.

- **Phase Drive.** After five seconds out of combat with enemy Voyagers, your next attack or ability to hit one deals extra true damage equal to 5%, 7.5% or 11% of its maximum health, depending on tier. A kill or assist removes 30%, 40% or 50% of the time left on Q, W and E.
- **Bastion Field.** Crowd-controlling an enemy Voyager or casting a heal, shield or buff on an ally grants you and allied Voyagers within 6 m both Kinetic and Energy Resist. The three tiers grant 15, 30 and 45 of each resist for 4, 4 and 6 seconds respectively. The effect can trigger once every 8 seconds.

Each relic has a distinct visual and sound cue that other players can see and hear online. The [relic data](../../data/relics/) lists all eight effects and their tier values.

## Modes and objectives

On The Delta, capturing the Reactor gives 150 gold to each allied Voyager and 150 to the team pool, and empowers four waves. Until the Reactor reforms after 180 s, each allied Voyager also earns 1 gold per second and the team deals 15% more damage to structures. [Reactor rules](../../data/reactor_rules.tres)

Relay Prime land camps first spawn at 0:30. Each river half has one Prism Koi at 3:15. It swims away along the river when hit (4.2 m/s), takes 30% less damage during its two-second dart, can't dart again for three seconds after one ends, and returns home to heal after eight seconds without damage. It stays in its river half: never more than 12 m from its spot and never into a lane or the brush by mid. It awards 70 gold and 120 XP, and returns after 150 seconds. The killing team gains River Current (+30% movement speed while inside that half for 30 seconds) and a Wake Beacon revealing the half for 75 seconds.

Offline games show a ring around each tower marking its attack range. In online matches the ring is hidden for players and spectators.

When a rebuilt tower becomes solid, living mobile units overlapping its footprint move clear immediately. Units undergoing knockback and Voyagers mid-dash or mid-jump finish their forced movement normally.

Regular camp XP depends on the camp. Scrap mites on Relay Prime and The Delta award 59 XP, Raider packs award 63, Scrap scouts award 45 and Drift jellies on The Spire award 65. [Camp data](../../data/map)

Bots consider the nearby minion wave before trading and check tower coverage at the spot they would attack from. When a jungler decides whether to start or continue a clear, it considers incoming damage and visible enemy Voyagers. Injured bots also retreat from monsters that are attacking them.

Drogue bots check their health, enemy tower coverage and the Voyagers near the landing spot before diving with Drop or Ripcord. They reserve Drop for targets already low on health or close to a lethal hit after shields and damage resistance. When slowed near an enemy, they use Ripcord to retreat if the dive is unsafe.

Tournament lobbies on the event server require matching client builds and game data. Lobby leaders can try Tournament on DEV and LIVE without that check. On DEV, referees can join with the configured referee password.

On DEV, the lobby opens a First Selection screen before a two-team tournament draft. The team holding First Selection chooses either its side (Blue or Red) or its draft order (first or second). The other team chooses from the remaining category. A referee can assign First Selection in the lobby or make the choice for the team whose turn it is. The opening game uses a coin flip when no holder has been assigned. The loser of each game holds First Selection for the next. Teams with no human players choose automatically. A preset first-pick team skips this step.

On DEV, if the background loader returns no scene for a match or replay, the loading screen retries the same scene directly.

Online matches smooth movement when updates arrive unevenly. Spectators see the action slightly later so that Voyagers and minions keep moving between updates.

In tournament drafts, spectators see the broadcast board for the map. Referees start in the lobby view. The Broadcast overlay key (B by default) switches between the two views during draft and toggles the event score bar during play. Hiding the HUD leaves the stream bar visible and still allows spectators to see the results. The spectator scoreboard shows the remaining respawn time when joining live or watching a replay that recorded the timers.

Environmental finishes record both the unit that landed the killing blow and the Voyager who receives kill credit. By default, a recent enemy Voyager hit can earn credit for a tower or minion finish. A decoy kill belongs to its maker.
