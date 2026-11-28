class_name ShopRules
extends Resource
## Economy and shop numbers that are not tied to a single item. Lives at
## data/items/shop_rules.tres.

## Gold each champion starts the match with.
@export var starting_gold := 500
## Share of an item's total cost returned when selling it.
@export var sell_ratio := 0.7
## Items with an active (ItemData.active) one champion can hold at once. The
## first fires with Z, the second with X.
@export var max_active_items := 2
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
