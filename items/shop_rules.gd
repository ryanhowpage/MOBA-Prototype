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
## Consumables suggested with the starter item, per champion class: item
## ids in buy order, repeated for more than one. Bots buy them at the start
## and restock them; recommended paths that list no consumables of their own
## show them too. Only what the starting gold covers after the starter is
## suggested. "default" covers classes without their own list.
@export var starting_consumables: Dictionary = {}
## Bots keep buying consumables back up to their starting list on each
## fountain visit until they own this many completed items.
@export var bot_restock_until_completed := 2
