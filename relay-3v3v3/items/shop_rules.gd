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
