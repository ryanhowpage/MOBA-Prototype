class_name ShopRules
extends Resource
## Economy and shop numbers that are not tied to a single item. Lives at
## data/items/shop_rules.tres.

## Gold each champion starts the match with.
@export var starting_gold := 500

@export_group("Income")
## Every champion, players and bots alike, earns `passive_gold` every
## `passive_gold_interval` seconds of match time, alive or dead. Paid by the
## simulation (the server online) and never skimmed into the team pool.
@export var passive_gold := 5.0
@export var passive_gold_interval := 10.0
## Gold for the champion who lands the killing blow on an enemy champion.
@export var kill_gold := 300.0
## Enemies of the victim who damaged, stunned or slowed them in the last
## `assist_window` seconds, or healed or shielded one of those champions (or
## the killer) in that time, earn an assist.
@export var assist_window := 10.0
## Assisters split this share of kill_gold evenly (0.5 of 300: one assister
## gets 150, three get 50 each). Paid on top of the killer's kill_gold, and
## also when a tower or minion lands the last hit.
@export var assist_gold_share := 0.5
## A Voyager finished off by a minion, tower, monster or other non-Voyager
## counts as killed by the last enemy Voyager who damaged them within this
## many seconds (kill gold, kill feed, streaks). 0 turns it off.
@export var kill_credit_window := 15.0
## Award environmental finishes to the last enemy Voyager who dealt damage within kill_credit_window.
@export var credit_last_enemy_hitter := true
@export_group("")
## Share of an item's total cost returned when selling it.
@export var sell_ratio := 0.7
## Items with an active (ItemData.active) one champion can hold at once. 6
## (every item slot) means no cap in practice (Ryan, 6 Dec 2026).
@export var max_active_items := 6
## Suggested build order per champion class (item ids), used by the bot and the
## shop window's "Suggested next" button. A suggestion only: anyone can buy any item.
## "default" covers classes without their own list.
@export var recommended_builds: Dictionary = {}
## Consumables bots buy with their starter, per champion class: item ids in
## buy order, repeated for more than one. Bots buy what their gold covers
## after the starter and restock later. Not shown in builds: consumables
## never affect item builds. "default" covers classes without their own list.
@export var starting_consumables: Dictionary = {}
## Bots keep buying consumables back up to their starting list on each
## fountain visit until they own this many completed items.
@export var bot_restock_until_completed := 2

@export_group("Resist swaps")
## When the enemy team's average ChampionData.energy_damage_share() is at
## least this, recommended_build() swaps items with `energy_swaps` (armor item
## id -> energy resist item id), so bots buy energy resist against casters.
@export var energy_threat_share := 0.55
@export var energy_swaps: Dictionary = {}
## When it is at most this (mostly kinetic damage), `kinetic_swaps` turns
## energy resist items back into their armor twins.
@export var kinetic_threat_share := 0.3
@export var kinetic_swaps: Dictionary = {}

@export_group("Heal swaps")
## When at least this many enemy Voyagers heal (lifesteal, drains, heals; see
## Shop.enemy_heal_threat), recommended_build() also swaps items with
## `heal_swaps` (item id -> anti-heal item id), so bots buy anti-heal
## against sustain teams.
@export var heal_threat_count := 2
@export var heal_swaps: Dictionary = {}
