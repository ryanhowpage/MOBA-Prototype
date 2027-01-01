# Leveling, Ultimates And Passives

_Skill points, rank unlocks, ultimates and passives._

## Leveling, ultimates and passives

Every match uses the same leveling rules:

- **Level cap 25.** XP needed per level rises from 200 (level 1 to 2) to 2550 (24 to 25); the table is in `data/leveling.tres`. XP comes from minions dying near you (shared between nearby enemies, with a small bonus for sharing) and from Voyager kills (150 + 25 per victim level).
- **Skill points.** Every level, including level 1, gives one skill point. You start with nothing learned: press Ctrl + the ability's key (or click its gold +) to learn a rank. Q, W and E have 4 ranks, learnable at levels 1, 3, 5 and 7; your ultimate R has 3, at levels 6, 12 and 18. Each rank raises damage, healing or shielding and can shorten cooldowns or lengthen stuns. Abilities no longer grow with Voyager level, only with rank.
- **Talents.** At levels 10, 15, 20 and 25 a talent choice opens (bottom left), and that level's skill point is saved for it: it can't go into an ability, and it waits, however long you take, until you pick one of the two talents. Several saved talents are picked lowest level first. The game never picks one for you. Every Voyager has its own, and each one changes how an ability works: Heave also stuns, Thruster Burst holds 2 charges, Supernova lands at the cursor, Shockwave pulls instead of pushing, a heal also cleanses, a hit gives back half the cooldown, a takedown resets the ultimate, and so on. The picker shows what each option does; the choice lasts the match. Hover your level badge to see the talents you've taken, and an ability to see the talents that changed it. An ability with charges shows how many are ready in its top right corner. The Voyagers screen lists every Voyager's talents.
- **Stat points.** By level 25 you have 6 more skill points than ranks and talents to spend them on. Once nothing else can take a point, a picker opens (bottom left): each point buys +2% Kinetic and Energy, +2% health, +4 ability haste or +2% move speed. Hover your level badge to see what you've bought.
- **Passives** work on their own, with no button. Hover the P box for what it does.
- **Bots** learn R whenever they can, then a talent, then one rank of each basic ability, then their Voyager's skill order. They pick the talent their Voyager's data favors (`bot_weight`), with a coin flip between equal ones, and spread leftover points over stats (damage first, or health first for engage, warden and tank Voyagers).

Every Voyager's ultimate, passive and talents are in the [Voyager Kit Reference](kit-reference.md).
