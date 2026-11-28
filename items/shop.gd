class_name Shop
extends RefCounted
## Shop rules and the item catalog. All functions are static.
##
## Rules: you can only buy, sell or undo while standing in your own fountain
## (Champion.at_fountain()). Buying an item uses the components you already
## own and charges only the difference. Selling returns ShopRules.sell_ratio
## (70%) of the item's total cost. Undo reverts the last buy or sell of the
## current fountain visit with a full refund.
##
## Game code and the UI should go through the champion's orders
## (order_buy, order_sell, order_undo) so a server can validate them later;
## the query functions here (can_buy, why_cannot_buy, buy_price, sell_price,
## items_by_tier, builds_into, ...) are safe to call from anywhere.
##
## Consumables (tier "consumable") go on a stack instead of a slot, up to the
## item's max_stack, and are used up rather than sold.
##
## Items are every ItemData .tres in data/items/; adding an item needs no code.

const ITEMS_DIR := "res://data/items/"
const RULES_PATH := "res://data/items/shop_rules.tres"
const CHAMPION_BUILDS_PATH := "res://data/items/champion_builds.tres"

static var _items: Dictionary = {}   ## id -> ItemData
static var _sorted: Array = []
static var _rules: ShopRules = null
static var _champion_builds: ChampionBuilds = null


# ---------------------------------------------------------------- catalog

static func _ensure_loaded() -> void:
	if not _items.is_empty():
		return
	for f in DirAccess.get_files_at(ITEMS_DIR):
		# Exported builds list resources as "name.tres.remap".
		var file: String = f.trim_suffix(".remap")
		if not (file.ends_with(".tres") or file.ends_with(".res")):
			continue
		var res = load(ITEMS_DIR + file)
		if res is ItemData:
			if res.id == "" or _items.has(res.id):
				push_warning("Item %s has an empty or duplicate id; skipped." % file)
				continue
			_items[res.id] = res
	# Insertion sort: the list is small, and it avoids static Callables.
	_sorted = []
	for it in _items.values():
		var at := _sorted.size()
		while at > 0 and _sort_items(it, _sorted[at - 1]):
			at -= 1
		_sorted.insert(at, it)


static func _sort_items(a: ItemData, b: ItemData) -> bool:
	var ta := ItemData.TIERS.find(a.tier)
	var tb := ItemData.TIERS.find(b.tier)
	if ta != tb:
		return ta < tb
	if a.cost != b.cost:
		return a.cost < b.cost
	return a.display_name < b.display_name


static func rules() -> ShopRules:
	if _rules == null:
		if ResourceLoader.exists(RULES_PATH):
			_rules = load(RULES_PATH) as ShopRules
		if _rules == null:
			_rules = ShopRules.new()
	return _rules


static func starting_gold() -> int:
	return rules().starting_gold


static func get_item(id: String) -> ItemData:
	_ensure_loaded()
	return _items.get(id)


## Every item, sorted by tier, then cost. Includes items you cannot buy.
static func all_items() -> Array:
	_ensure_loaded()
	return _sorted.duplicate()


## Buyable items of one tier ("starter", "component" or "completed"), cheapest first.
static func items_by_tier(tier: String) -> Array:
	_ensure_loaded()
	var out := []
	for it in _sorted:
		if it.tier == tier and it.purchasable:
			out.append(it)
	return out


## Items whose recipe uses `id`.
static func builds_into(id: String) -> Array:
	_ensure_loaded()
	var out := []
	for it in _sorted:
		if it.recipe.has(id) and it.purchasable:
			out.append(it)
	return out


# -------------------------------------------------------------- buying

## Gold `champ` would pay for `item` right now, after owned components.
static func buy_price(champ, item: ItemData) -> int:
	if item == null:
		return 0
	return item.cost - _plan(champ.inventory, item, [])


## Empty string if `champ` can buy `item` now, otherwise the reason (for tooltips).
static func why_cannot_buy(champ, item: ItemData) -> String:
	if item == null:
		return "Unknown item"
	if champ == null or not is_instance_valid(champ) or champ.inventory == null:
		return "No champion"
	if Game.game_over:
		return "The match is over"
	if not item.purchasable:
		return "Cannot be bought"
	if not champ.at_fountain():
		return "Only at your fountain"
	var inv: Inventory = champ.inventory
	if item.is_consumable():
		if inv.consumable_count(item.id) >= item.max_stack:
			return "You can carry only %d" % item.max_stack
		if spendable_gold(champ) < item.cost:
			return "Not enough gold"
		return ""
	if item.unique and inv.has_item(item.id):
		return "Already owned"
	var used := []
	var price := item.cost - _plan(inv, item, used)
	if item.unique_group != "":
		for i in Inventory.ITEM_SLOTS:
			var held: ItemData = inv.slots[i]
			if held != null and held.unique_group == item.unique_group and not used.has(i):
				return "You already have %s" % held.display_name
		if inv.ward != null and inv.ward.unique_group == item.unique_group:
			return "You already have %s" % inv.ward.display_name
	if active_limit_reached(inv, item, used):
		return "You can carry only %d items with an active" % rules().max_active_items
	if item.ward_slot:
		if inv.ward != null:
			return "Ward slot is full"
	elif inv.free_slot_count() + used.size() < 1:
		return "Inventory is full"
	if spendable_gold(champ) < price:
		return "Not enough gold"
	return ""


## True if `item` has an active and the inventory already holds the most
## active items allowed (ShopRules.max_active_items), not counting the
## slots in `used` (components the purchase would consume).
static func active_limit_reached(inv: Inventory, item: ItemData, used: Array = []) -> bool:
	if item == null or item.active == null:
		return false
	var held := 0
	for i in Inventory.ITEM_SLOTS:
		var it: ItemData = inv.slots[i]
		if it != null and it.active != null and not used.has(i):
			held += 1
	return held >= rules().max_active_items


## Gold `champ` can spend on items: their own, plus their team's pool once
## Salvage drones have unlocked pool-funded items (5v5).
static func spendable_gold(champ) -> int:
	var g: int = champ.gold
	if Game.pool != null and champ.team <= Game.TEAM_RED and Game.pool.items_unlocked[champ.team]:
		g += Game.pool.available(champ.team)
	return g


static func can_buy(champ, item: ItemData) -> bool:
	return why_cannot_buy(champ, item) == ""


## Buys `item`, consuming owned components. Prefer Champion.order_buy(id).
static func buy(champ, item: ItemData) -> bool:
	if not can_buy(champ, item):
		return false
	var inv: Inventory = champ.inventory
	var used := []
	var price := item.cost - (0 if item.is_consumable() else _plan(inv, item, used))
	# Once unlocked, the team pool pays first and the player covers the rest.
	var from_pool := 0
	if spendable_gold(champ) > champ.gold:
		from_pool = mini(price, Game.pool.available(champ.team))
	inv.record_undo(-(price - from_pool), -from_pool)
	for i in used:
		inv.slots[i] = null
	inv.add(item)
	if from_pool > 0:
		Game.pool.gold[champ.team] -= from_pool
		Game.pool.changed.emit(champ.team)
	champ.gold -= price - from_pool
	inv.notify_changed()
	return true


## Walks the recipe tree. Components the inventory already holds (and that are
## not yet claimed in `used`) are claimed; missing ones are planned as bought,
## which may claim their own components. Returns the gold saved.
static func _plan(inv: Inventory, item: ItemData, used: Array) -> int:
	var saved := 0
	for cid in item.recipe:
		var comp := get_item(cid)
		if comp == null:
			continue
		var i := inv.find_slot_with(comp.id, used)
		if i >= 0:
			used.append(i)
			saved += comp.cost
		else:
			saved += _plan(inv, comp, used)
	return saved


# ------------------------------------------------------- selling and undo

static func sell_price(item: ItemData) -> int:
	if item == null:
		return 0
	return int(floor(item.cost * rules().sell_ratio))


static func can_sell(champ, slot: int) -> bool:
	if champ == null or not is_instance_valid(champ) or champ.inventory == null or Game.game_over:
		return false
	return champ.at_fountain() and champ.inventory.get_slot(slot) != null


## Sells the item in `slot` (0-5, or Inventory.WARD_SLOT). Prefer Champion.order_sell(slot).
static func sell(champ, slot: int) -> bool:
	if not can_sell(champ, slot):
		return false
	var inv: Inventory = champ.inventory
	var value := sell_price(inv.get_slot(slot))
	inv.record_undo(value)
	inv.clear_slot(slot)
	champ.gold += value
	inv.notify_changed()
	return true


static func can_undo(champ) -> bool:
	if champ == null or not is_instance_valid(champ) or champ.inventory == null or Game.game_over:
		return false
	return champ.at_fountain() and champ.inventory.can_undo()


## Reverts the last buy or sell of this fountain visit. Prefer Champion.order_undo().
static func undo(champ) -> bool:
	if not can_undo(champ):
		return false
	return champ.inventory.undo_last()


# ---------------------------------------------------- suggested builds

## Suggested item ids for the champion's class (a suggestion, never a restriction).
static func recommended_build(champ) -> Array:
	var builds: Dictionary = rules().recommended_builds
	var cls: String = champ.data.champion_class if champ.data != null else ""
	return builds.get(cls, builds.get("default", []))


## Build paths for this champion: the player's own saved builds first
## (SavedBuilds, made in the build creator), then the recommended paths from
## data/items/champion_builds.tres, best first. Empty if there are none. Shown
## in the shop; bots use recommended_build() instead.
static func champion_paths(champ) -> Array:
	if champ == null:
		return []
	return SavedBuilds.paths_for(champ.data) + recommended_paths(champ.data)


## The recommended paths for a champion's data (data/items/champion_builds.tres),
## without the player's saved builds.
static func recommended_paths(data: Resource) -> Array:
	if _champion_builds == null:
		if ResourceLoader.exists(CHAMPION_BUILDS_PATH):
			_champion_builds = load(CHAMPION_BUILDS_PATH) as ChampionBuilds
		if _champion_builds == null:
			_champion_builds = ChampionBuilds.new()
	var out := []
	for path in _champion_builds.paths_for(data):
		out.append(with_starting_consumables(path, data))
	return out


## The consumables to buy alongside a starter, as item ids in buy order
## (repeated for more than one): the class's list in
## ShopRules.starting_consumables, cut to what the starting gold covers after
## `starter` (an ItemData, or null).
static func starting_consumables(data: Resource, starter: ItemData) -> Array:
	var lists: Dictionary = rules().starting_consumables
	var cls: String = data.champion_class if data != null and "champion_class" in data else ""
	var wanted: Array = lists.get(cls, lists.get("default", []))
	var budget := rules().starting_gold - (starter.cost if starter != null else 0)
	var out := []
	for id in wanted:
		var it := get_item(str(id))
		if it == null or not it.is_consumable() or it.cost > budget:
			continue
		budget -= it.cost
		out.append(it.id)
	return out


## A copy of a build path with `consumables` filled in from
## starting_consumables() if the path doesn't list its own.
static func with_starting_consumables(path: Dictionary, data: Resource) -> Dictionary:
	if path.has("consumables"):
		return path
	var p := path.duplicate(true)
	var starter: ItemData = get_item(path["start"][0]) if path.has("start") else null
	var picks := []
	for id in starting_consumables(data, starter):
		picks.append([id, "Leftover starting gold"])
	if not picks.is_empty():
		p["consumables"] = picks
	return p


## The next item on the suggested build that the champion does not own yet.
## Starters are skipped once a component or completed item is owned.
static func next_build_target(champ) -> ItemData:
	return next_in_build(champ, recommended_build(champ))


## The next item in `ids` (a build in buy order) that the champion does not
## own yet. Starters are skipped once a component or completed item is owned.
##
## Consumables in `ids` count by copies: listing one twice wants two. Like
## starters, they are only suggested before the first component.
static func next_in_build(champ, ids: Array) -> ItemData:
	var inv: Inventory = champ.inventory
	var wanted := {}
	for id in ids:
		var item := get_item(id)
		if item == null:
			continue
		if item.is_consumable():
			wanted[item.id] = int(wanted.get(item.id, 0)) + 1
			if inv.has_non_starter() or inv.consumable_count(item.id) >= wanted[item.id]:
				continue
			return item
		if inv.has_item(item.id):
			continue
		if item.tier == "starter" and inv.has_non_starter():
			continue
		if active_limit_reached(inv, item):
			continue
		return item
	return null


## What to buy right now to progress the suggested build: the next target if
## affordable, else one of its missing components, else null (save up).
static func next_purchase(champ) -> ItemData:
	var target := next_build_target(champ)
	if target == null:
		return null
	if can_buy(champ, target):
		return target
	var missing := []
	_missing_components(champ.inventory, target, [], missing)
	for comp in missing:
		if can_buy(champ, comp):
			return comp
	return null


static func _missing_components(inv: Inventory, item: ItemData, used: Array, out: Array) -> void:
	for cid in item.recipe:
		var comp := get_item(cid)
		if comp == null:
			continue
		var i := inv.find_slot_with(comp.id, used)
		if i >= 0:
			used.append(i)
		else:
			out.append(comp)
			_missing_components(inv, comp, used, out)
