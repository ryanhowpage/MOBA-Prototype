# Leveling, Ultimates And Passives

_Skill points, rank unlocks, ultimates and passives. Moved out of the top-level README on 2026-12-12; see [the docs index](../README.md)._

## Leveling, ultimates and passives

Leveling echoes Dota 2, with numbers that suit a shorter, one-lane match:

- **Level cap 25.** XP needed per level rises from 200 (level 1 to 2) to 2550 (24 to 25); the table is in `data/leveling.tres`. XP comes from minions dying near you (shared between nearby enemies, with a small bonus for sharing) and from Voyager kills (150 + 25 per victim level).
- **Skill points.** Every level, including level 1, gives one skill point. You start with nothing learned: press Ctrl + the ability's key (or click its gold +) to learn a rank. Q, W and E have 4 ranks, learnable at levels 1, 3, 5 and 7; your ultimate R has 3, at levels 6, 12 and 18. Each rank raises damage, healing or shielding and can shorten cooldowns or lengthen stuns. Abilities no longer grow with Voyager level, only with rank.
- **Talents.** At levels 10, 15, 20 and 25 a talent choice opens (bottom left): spend a skill point to take one of two talents. Every Voyager has its own, and each one changes how an ability works: Heave also stuns, Thruster Burst holds 2 charges, Supernova lands at the cursor, Shockwave pulls instead of pushing, a heal also cleanses, a hit gives back half the cooldown, a takedown resets the ultimate, and so on. The picker shows what each option does; the choice lasts the match. Hover your level badge to see the talents you've taken, and an ability to see the talents that changed it. An ability with charges shows how many are ready in its top right corner. The Voyagers screen lists every Voyager's talents.
- **Stat points.** By level 25 you have 6 more skill points than ranks and talents to spend them on. Once nothing else can take a point, a picker opens (bottom left): each point buys +2% Kinetic and Energy, +2% health, +4 ability haste or +2% move speed. Hover your level badge to see what you've bought.
- **Passives** work on their own, with no button. Hover the P box for what it does.
- **Bots** learn R whenever they can, then a talent, then one rank of each basic ability, then their Voyager's skill order. They pick the talent their Voyager's data favors (`bot_weight`), with a coin flip between equal ones, and spread leftover points over stats (damage first, or health first for engage, warden and tank Voyagers).

| Voyager | Ultimate (R) | Passive |
| --- | --- | --- |
| Beepis | Long Haul: homing shot that slows one enemy Voyager within 26 m and can score a kinetic crit | Courier's Rhythm: casting arms the next attack to fire a second round for 50% KIN |
| Flashpoint | Core Meltdown: big delayed circle that stuns | Residual Heat: hitting an enemy Voyager with an ability deals bonus damage (3 s cooldown) |
| Regolith | Core Drill: long dash, stuns everyone in a wide circle where you land | Ore Reserves: below 35% health, gain a shield for 4 s (45 s cooldown) |
| Cordon | Bastion Protocol: shield an ally, yourself and every ally near them | Sworn Guard: hitting an enemy Voyager with an ability shields you and nearby allies (8 s cooldown) |
| Lumen | Mass Reboot: heal yourself and every ally within 12 m over 3 s | Triage Protocol: every ability you cast heals you and allies within 6 m |
| Roche | Roche Limit: 7 m zone that hits, pulls 2 m and breaks shields on cast, then steals 50% of enemy healing and shielding inside and cleanses allies who enter | Tidal Tithe: enemy Voyagers within 6 m lose 25% of their healing and shielding to your lowest-health ally and your Tidal Mass bank |
| Vela | Solar Sail: for 6 s, attacks reach 1.5 m farther, deal bonus energy damage, and each hit on a Voyager or monster gives 5% move speed (up to 5 stacks) | Trade Wind: bonus attack speed gives move speed (1% per 10%, up to 10%); after 3 s of moving, Full Sail's next attack reaches 1 m farther and hits harder |

The other 18 Voyagers get their ultimates and passives next, in the same format.
