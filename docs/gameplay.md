# Gameplay design reference

## Voyager kits and stats

| Voyager | Current behavior |
| --- | --- |
| Coil | Charged Fist dashes up to 4 m toward the cursor, resets the attack timer and empowers the next attack. Its base cooldown is 9 s. |
| Monolith | Grav Well pulls nearby enemies on cast. Its slow field follows Monolith for 1.5 s. |
| Null | Fade hits a 30-degree, 3 m cone for 55/85/115/145 +50% KIN kinetic damage and slows enemies by 30% for 1.5 s. Its 0.6 m center strip adds 25/40/55/70 +15% KIN true damage. Event Void holds 1/2/3 charges at levels 6/12/18. Each costs 100 mana. Casts must be at least 1 s apart and within 5 s of the previous cast. Spending the last charge or letting the window expire starts the 80/75/70 s cooldown. All charges return together. At level 20, Event Horizon adds a charge or Quick Collapse makes follow-ups free and increases their damage by 20%. |
| Shear | Shear starts with 620 health and 59 Kinetic. Spin Cut and Finishing Cut deal 55 and 46 base damage respectively. Finishing Cut stuns. The Smoldering Cut talent adds 60 burn damage over 3 s. Molten Breach deals 147 base damage and leaves a seam that deals 32 damage per second. |
| Solstice | Sunbolt deals 85 base damage in Day and 53 in Night. Noon deals 43 in either stance and Twilight deals 53. Her ultimate combines both stances for 6 s, grants 30 NRG and shortens cooldowns on abilities cast during the stance by 10%. On cast she also gains 15% move speed and a shield for 3 s. The shield scales with rank and NRG. |

Molten Spin on Shear, Supernova on Corona and Vent Flare on Flashpoint distribute their burn damage over 3 s.

## Items and recommended builds

Shear's Hull-cutter build uses Finishing Cut to stun its target. The recommended purchases are listed in [the build data](../data/items/champion_builds.tres).

## Modes and objectives

On The Delta, capturing the Reactor gives 150 gold to each allied Voyager and 150 to the team pool, and empowers three waves. Each allied Voyager also earns 3 gold per second until the Reactor reforms after 180 s. [Reactor rules](../data/reactor_rules.tres)

Regular camp XP depends on the camp. Scrap mites on Relay Prime and The Delta award 59 XP, Raider packs award 63, Scrap scouts award 45 and Drift jellies on The Spire award 65. [Camp data](../data/map)
