class_name Shop
extends RefCounted
## Shop rules and the item catalog. All functions are static.
##
## Rules: you can only buy, sell or undo while standing in your own fountain
## or while dead and waiting to respawn (Champion.can_shop()). Buying an item uses the components you already
## own and charges only the difference. Selling returns ShopRules.sell_ratio
## (70%) of the item's total cost. Undo reverts the last buy or sell of the
## current fountain visit (or death) with a full refund.
##
## Game code and the UI should go through the champion's orders
## (order_buy, order_sell, order_undo) so a server can validate them later;
## the query functions here (can_buy, why_cannot_buy, buy_price, sell_price,
## items_by_tier, builds_into, ...) are safe to call from anywhere.
##
## Consumables (tier "consumable") take an item slot as one stack per item,
## up to the item's max_stack; buying more adds to the stack. Selling a stack
## sells one at a time. Custom builds can suggest them. Bots buy their starting
## consumables from ShopRules.starting_consumables.
##
## Items are every ItemData .tres in data/items/; adding an item needs no code.

const ITEMS_DIR := "res://data/items/"
const RULES_PATH := "res://data/items/shop_rules.tres"
const CHAMPION_BUILDS_PATH := "res://data/items/champion_builds.tres"

static var _items: Dictionary = {}   ## id -> ItemData
static var _sorted: Array = []
static var _rules: ShopRules = null
static var _champion_builds: ChampionBuilds = null


# ------------------------------------------------------------ categories

## The shop's category tabs, in rail order.
const CATEGORIES := ["attack", "ability", "defense", "utility"]
## Rough gold worth of one point of each stat, used only to sort items into
## shop categories (never for prices). [category, gold per point].
const CATEGORY_WEIGHTS := {
	"attack_damage": ["attack", 35.0], "attack_speed_pct": ["attack", 2500.0],
	"armor_pen": ["attack", 4000.0], "flat_armor_pen": ["attack", 30.0],
	"lifesteal": ["attack", 3000.0], "crit_chance": ["attack", 4000.0],
	"crit_damage": ["attack", 1500.0],
	"ability_power": ["ability", 20.0], "energy_pen": ["ability", 4000.0],
	"flat_energy_pen": ["ability", 30.0], "ability_haste": ["ability", 25.0],
	"max_mana": ["ability", 1.4], "mana_regen": ["ability", 60.0],
	"spell_crit_chance": ["ability", 4000.0], "spell_crit_damage": ["ability", 1500.0],
	"spell_drain": ["ability", 3000.0],
	"max_hp": ["defense", 2.7], "armor": ["defense", 20.0],
	"energy_resist": ["defense", 18.0], "hp_regen": ["defense", 40.0],
	"tenacity": ["defense", 2000.0], "max_hp_pct": ["defense", 5000.0],
	"move_speed": ["utility", 12.0], "heal_shield_power": ["utility", 4000.0],
}


## The shop category tab `item` belongs to: its shop_category if set, else
## "utility" for boots and items that give no stats, else the category its
## stats are mostly worth (CATEGORY_WEIGHTS).
static func category_of(item: ItemData) -> String:
	if item == null:
		return "utility"
	if item.shop_category != "":
		return item.shop_category
	if item.unique_group == "boots":
		return "utility"
	var worth := {}
	for f in CATEGORY_WEIGHTS:
		var w: Array = CATEGORY_WEIGHTS[f]
		worth[w[0]] = worth.get(w[0], 0.0) + absf(item.stat(f)) * float(w[1])
	var best := "utility"
	var best_worth := 0.0
	for c in CATEGORIES:
		if worth.get(c, 0.0) > best_worth:
			best = c
			best_worth = worth[c]
	return best


# ------------------------------------------------------------ class tabs

## The shop's class tabs across the top, in order (after All). Voyager
## classes are a shopping aid only: any Voyager can buy any item.
const CLASSES := ["Fighter", "Assassin", "Marksman", "Mage", "Tank", "Engage", "Warden", "Enchanter"]


## The class tabs `item` shows under (ItemData.shop_classes, known classes
## only). Consumables show under every class.
static func classes_of(item: ItemData) -> Array:
	if item == null:
		return []
	if item.tier == "consumable":
		return CLASSES.duplicate()
	var out: Array = []
	for c in CLASSES:
		if item.shop_classes.has(c):
			out.append(c)
	return out


## True if `item` shows under class tab `cls` ("all" matches every item).
static func in_class(item: ItemData, cls: String) -> bool:
	return cls == "all" or classes_of(item).has(cls)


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


## Buyable items of one tier (one of ItemData.TIERS), cheapest first.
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
	if item.effect == "forge_core":
		return ForgeRules.get_rules().price(champ)
	return item.cost - _plan(champ.inventory, item, [])


## Empty string if `champ` can buy `item` now, otherwise the reason (for tooltips).
static func why_cannot_buy(champ, item: ItemData) -> String:
	if item == null:
		return "Unknown item"
	if champ == null or not is_instance_valid(champ) or champ.inventory == null:
		return "No Voyager"
	if Game.game_over:
		return "The match is over"
	if not item.purchasable:
		return "Cannot be bought"
	if not champ.can_shop():
		return "Only at your fountain or while dead"
	var inv: Inventory = champ.inventory
	if item.effect == "forge_core":
		var why_forge := ForgeRules.get_rules().why_not(champ)
		if why_forge != "":
			return why_forge
		return "Not enough gold" if spendable_gold(champ) < buy_price(champ, item) else ""
	if item.is_consumable():
		var held := inv.consumable_count(item.id)
		if held >= item.max_stack:
			return "You can carry only %d" % item.max_stack
		if held == 0 and inv.free_slot_count() < 1:
			return "Inventory is full"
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
	if Game.pool != null and Game.is_team(champ.team) and Game.pool.items_unlocked[champ.team]:
		g += Game.pool.available(champ.team)
	return g


static func can_buy(champ, item: ItemData) -> bool:
	return why_cannot_buy(champ, item) == ""


## Buys `item`, consuming owned components. Prefer Champion.order_buy(id).
static func buy(champ, item: ItemData) -> bool:
	if not can_buy(champ, item):
		return false
	if item.effect == "forge_core":
		return _buy_forge_core(champ, item)
	var inv: Inventory = champ.inventory
	var used := []
	var price := item.cost - (0 if item.is_consumable() else _plan(inv, item, used))
	# Once unlocked, the team pool pays first and the player covers the rest.
	var from_pool := 0
	if spendable_gold(champ) > champ.gold:
		from_pool = mini(price, Game.pool.available(champ.team))
	inv.record_undo(-(price - from_pool), -from_pool, "Buy %s" % item.display_name)
	# The new item carries the pool gold spent on it and on its components.
	var pool_share := from_pool
	for i in used:
		pool_share += int(inv.pool_paid[i])
		inv.slots[i] = null
		inv.pool_paid[i] = 0
	var at := inv.add(item)
	if at >= 0:
		if item.is_consumable() and remember_consumable(inv, item.id):
			inv._undo.back()["first_consumable"] = item.id
		inv.pool_paid[at] = (int(inv.pool_paid[at]) if item.is_consumable() else 0) + pool_share
	if from_pool > 0:
		Game.pool.gold[champ.team] -= from_pool
		Game.pool.changed.emit(champ.team)
	champ.gold -= price - from_pool
	inv.notify_changed()
	return true


## A Forge Core takes no slot and can't be undone: pay (team pool first, as
## for items), count it, and roll the two stats on offer.
static func _buy_forge_core(champ, item: ItemData) -> bool:
	var price := buy_price(champ, item)
	var from_pool := 0
	if spendable_gold(champ) > champ.gold:
		from_pool = mini(price, Game.pool.available(champ.team))
	if from_pool > 0:
		Game.pool.gold[champ.team] -= from_pool
		Game.pool.changed.emit(champ.team)
	champ.gold -= price - from_pool
	champ.forge_bought += 1
	champ.forge_offer = ForgeRules.get_rules().roll(champ)
	# Undoing the item that unlocked the Core would refund it for free.
	champ.inventory._undo.clear()
	champ.inventory.notify_changed()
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

## For a consumable, the price of one from the stack.
static func sell_price(item: ItemData) -> int:
	if item == null:
		return 0
	return int(floor(item.cost * rules().sell_ratio))


## Of the sale price of one item from `slot`, the part that goes back to the
## team pool: the same share of it the pool paid when it was bought.
static func sell_to_pool(champ, slot: int) -> int:
	var inv: Inventory = champ.inventory
	var item := inv.get_slot(slot)
	if item == null or item.cost <= 0 or Game.pool == null or inv.pool_paid.size() <= slot:
		return 0
	var share := int(inv.pool_paid[slot]) / maxi(1, inv.count_at(slot))
	if share <= 0:
		return 0
	var value := sell_price(item)
	return mini(value, int(floor(value * float(share) / item.cost)))


static func can_sell(champ, slot: int) -> bool:
	if champ == null or not is_instance_valid(champ) or champ.inventory == null or Game.game_over:
		return false
	return champ.can_shop() and champ.inventory.get_slot(slot) != null


## Sells the item in `slot` (0-5, or Inventory.WARD_SLOT). Prefer Champion.order_sell(slot).
## The share bought with team pool gold goes back to the pool, not the seller.
static func sell(champ, slot: int) -> bool:
	if not can_sell(champ, slot):
		return false
	var inv: Inventory = champ.inventory
	var value := sell_price(inv.get_slot(slot))
	var to_pool := sell_to_pool(champ, slot)
	inv.record_undo(value - to_pool, to_pool, "Sell %s" % inv.get_slot(slot).display_name)
	inv.take_one(slot)
	if to_pool > 0:
		Game.pool.gold[champ.team] += to_pool
		Game.pool.changed.emit(champ.team)
	champ.gold += value - to_pool
	inv.notify_changed()
	return true


static func can_undo(champ) -> bool:
	if champ == null or not is_instance_valid(champ) or champ.inventory == null or Game.game_over:
		return false
	return champ.can_shop() and champ.inventory.can_undo()


## Reverts the last buy or sell of this fountain visit or death. Prefer Champion.order_undo().
static func undo(champ) -> bool:
	if not can_undo(champ):
		return false
	var inv: Inventory = champ.inventory
	var first: String = inv._undo.back().get("first_consumable", "")
	if first != "":
		inv.get_meta("bought_consumables").erase(first)
	return champ.inventory.undo_last()


# ---------------------------------------------------- suggested builds

## Suggested item ids for the champion's class (a suggestion, never a restriction).
## Armor items turn into their energy resist twins when the enemy team deals
## mostly energy damage, and back when it deals mostly kinetic damage
## (ShopRules energy_swaps / kinetic_swaps), and into anti-heal items when
## the enemy team heals a lot (heal_swaps). Bots follow this list: their
## Voyager's path in Champion.build_path when they picked one (see
## bot_build_path()), else their class build.
static func recommended_build(champ) -> Array:
	var path = champ.get("build_path")
	var ids: Array = path if path is Array else []
	if ids.is_empty():
		var builds: Dictionary = rules().recommended_builds
		var cls: String = champ.data.champion_class if champ.data != null else ""
		ids = builds.get(cls, builds.get("default", []))
	var share := enemy_energy_share(champ)
	if share < 0.0:
		return ids
	var r := rules()
	if share >= r.energy_threat_share:
		ids = swap_items(ids, r.energy_swaps)
	elif share <= r.kinetic_threat_share:
		ids = swap_items(ids, r.kinetic_swaps)
	if not r.heal_swaps.is_empty() and enemy_heal_threat(champ) >= r.heal_threat_count:
		ids = swap_items(ids, r.heal_swaps)
	return ids


## How many enemy Voyagers heal: 10%+ lifesteal from items, or a kit with a
## heal, drain or lifesteal buff. Bots answer with ShopRules.heal_swaps.
static func enemy_heal_threat(champ) -> int:
	if champ == null or not is_instance_valid(champ):
		return 0
	var n := 0
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team != champ.team and u.get("data") is ChampionData:
			if float(u.get("lifesteal") if u.get("lifesteal") != null else 0.0) >= 0.1 or kit_heals(u.data):
				n += 1
	return n


## True if a Voyager's abilities heal anyone (ally heals, medkits, drains,
## heal-on-cast or a lifesteal buff).
static func kit_heals(d: ChampionData) -> bool:
	for a in d.abilities:
		if a == null:
			continue
		if a.kind in ["ally_heal", "medkit"]:
			return true
		for f in ["drain_pct", "owner_heal_share", "lifesteal_buff_pct"]:
			var v = a.get(f)
			if v != null and float(v) > 0.0:
				return true
	return false


## Average energy share of the damage the champion's living-or-dead enemy
## champions deal (0 = all kinetic, 1 = all energy), or -1 with no enemies.
static func enemy_energy_share(champ) -> float:
	if champ == null or not is_instance_valid(champ):
		return -1.0
	var total := 0.0
	var n := 0
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team != champ.team and u.get("data") is ChampionData:
			total += u.data.energy_damage_share()
			n += 1
	return total / n if n > 0 else -1.0


## `ids` with each id found in `swaps` replaced, unless the replacement is
## already in the list (no item is suggested twice).
static func swap_items(ids: Array, swaps: Dictionary) -> Array:
	var out := []
	for id in ids:
		var to: String = swaps.get(id, id)
		out.append(id if (to != id and (ids.has(to) or out.has(to))) else to)
	return out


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
	return _champion_builds.paths_for(data)


# Sim batches can load provisional scores from outside res://. With the
# switch off we never read either file or consume a random number.
const BUILD_CANDIDATES := "res://data/bot_build_candidates.json"
const BUILD_WEIGHTS := "res://data/bot_build_weights.json"
static var _build_policy_loaded := false
static var _build_options := {}
static var _build_floor := 0.15


static func load_build_weights(path: String, catalog := BUILD_CANDIDATES) -> bool:
	_build_policy_loaded = true
	_build_options.clear()
	if not FileAccess.file_exists(path) or not FileAccess.file_exists(catalog):
		return false
	var weights = JSON.parse_string(FileAccess.get_file_as_string(path))
	var candidates = JSON.parse_string(FileAccess.get_file_as_string(catalog))
	if not (weights is Dictionary and weights.get("scores") is Dictionary and candidates is Dictionary):
		return false
	var share = weights.get("floor", 0.15)
	if not (share is float and is_finite(share)):
		return false
	_build_floor = clampf(share, 0.0, 1.0)
	for voyager in weights.scores:
		var scores = weights.scores[voyager]
		if not (scores is Dictionary and candidates.get(voyager) is Array):
			continue
		var valid := []
		for c in candidates[voyager]:
			if not (c is Dictionary and c.get("id") is String and c.get("items") is Array):
				continue
			var score = scores.get(c.id)
			if score is float and is_finite(score) and _valid_build(c.items):
				valid.append({"id": c.id, "items": c.items, "score": score})
		if not valid.is_empty():
			_build_options[voyager] = valid
	return not _build_options.is_empty()


static func _valid_build(ids: Array) -> bool:
	var seen := []
	var groups := {}
	var active := 0
	var slots := 0
	for id in ids:
		if not id is String or id in seen or _twin_listed(id, seen):
			return false
		var it := get_item(id)
		if it == null or not it.purchasable or it.tier not in ["starter", "completed"]:
			return false
		if it.unique_group != "":
			if groups.has(it.unique_group):
				return false
			groups[it.unique_group] = true
		if it.active != null:
			active += 1
		if it.tier == "completed":
			slots += 1
		elif not seen.is_empty():
			return false
		seen.append(id)
	return slots > 0 and slots <= Inventory.ITEM_SLOTS and active <= rules().max_active_items


static func _learned_build(data: Resource, rng: RandomNumberGenerator) -> Dictionary:
	if not _build_policy_loaded:
		load_build_weights(BUILD_WEIGHTS)
	var options: Array = _build_options.get(data.resource_path.get_file().get_basename(), [])
	if options.is_empty():
		return {}
	var peak: float = options[0].score
	for c in options:
		peak = maxf(peak, c.score)
	var total := 0.0
	for c in options:
		total += exp(c.score - peak)
	var roll := rng.randf()
	for c in options:
		roll -= _build_floor / options.size() + (1.0 - _build_floor) * exp(c.score - peak) / total
		if roll <= 0.0:
			return c
	return options.back()


## Item ids a bot follows for this champion data: one of its recommended
## paths (data/items/champion_builds.tres), picked with `rng` (or path
## `index` when given), in buy order (starter, boots, core, flex). Ids that
## are not items are dropped, and so is a flex pick whose resist twin is
## already on the path. When the path holds more items than the six slots
## (the starter is sold for the last one), random flex picks are dropped
## until it fits, so every flex pick gets bought by some bots. Empty if the
## Voyager has no paths, so the bot keeps its class build.
static func bot_build_path(data: Resource, rng: RandomNumberGenerator, index := -1, learned_for: Node = null) -> Array:
	if learned_for != null and index < 0 and data != null:
		var choice := _learned_build(data, rng)
		if not choice.is_empty():
			learned_for.set_meta(&"bot_build_id", choice.id)
			return choice.items.duplicate()
	var paths := recommended_paths(data)
	if paths.is_empty():
		return []
	var path: Dictionary = paths[index if index >= 0 and index < paths.size() else _bot_path_index(paths, rng)]
	var flex := []
	for pick in path.get("flex", []):
		flex.append(str(pick[0]))
	var out := []
	for id in ChampionBuilds.path_items(path):
		if get_item(str(id)) != null and not out.has(str(id)) and not _twin_listed(str(id), out):
			out.append(str(id))
	var extra := -Inventory.ITEM_SLOTS
	for id in out:
		if get_item(id).tier != "starter":
			extra += 1
	var droppable := flex.filter(func(id): return out.has(id))
	while extra > 0 and not droppable.is_empty():
		var drop: String = droppable.pop_at(rng.randi() % droppable.size())
		out.erase(drop)
		extra -= 1
	return out


## Which of a Voyager's paths a bot follows. A path may carry "bot_weight"
## (default 1.0): bots pick paths in proportion to it, and 0 keeps bots off
## a path players can still pick in the shop. With no "bot_weight" on any
## path (or all of them 0) every path is equally likely, using the same
## random draw as before so other Voyagers' sims are unchanged.
static func _bot_path_index(paths: Array, rng: RandomNumberGenerator) -> int:
	var total := 0.0
	var weighted := false
	for p in paths:
		if p is Dictionary and p.has("bot_weight"):
			weighted = true
		total += _bot_path_weight(p)
	if not weighted or total <= 0.0:
		return rng.randi() % paths.size()
	var roll := rng.randf() * total
	for i in paths.size():
		var w := _bot_path_weight(paths[i])
		if w <= 0.0:
			continue
		roll -= w
		if roll < 0.0:
			return i
	for i in range(paths.size() - 1, -1, -1):
		if _bot_path_weight(paths[i]) > 0.0:
			return i
	return 0


static func _bot_path_weight(path) -> float:
	if not path is Dictionary:
		return 0.0
	var w = path.get("bot_weight", 1.0)
	return maxf(float(w), 0.0) if (w is float or w is int) else 1.0


## True if `ids` already holds the armor / energy resist twin of `id`
## (ShopRules energy_swaps / kinetic_swaps): a path's "instead of" flex pick.
## recommended_build() swaps the one kept to suit the enemy team.
static func _twin_listed(id: String, ids: Array) -> bool:
	var r := rules()
	for swaps: Dictionary in [r.energy_swaps, r.kinetic_swaps]:
		if ids.has(swaps.get(id, "")):
			return true
	return false


## The consumables bots buy alongside their starter, as item ids in buy order
## (repeated for more than one): the class's list in
## ShopRules.starting_consumables, cut to what the starting gold covers after
## `starter` (an ItemData, or null for the whole list).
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


## The next item on the suggested build that the champion does not own yet.
## Starters are skipped once a component or completed item is owned.
static func next_build_target(champ) -> ItemData:
	return next_in_build(champ, recommended_build(champ))


## Credit components already consumed by an upgrade, including nested recipes.
static func _includes_component(item: ItemData, id: String) -> bool:
	for part in item.recipe:
		if part == id:
			return true
		var child := get_item(part)
		if child != null and _includes_component(child, id):
			return true
	return false


## The inventory belongs to one Voyager for one match. Only the first buy
## needs an undo entry. Manual refills do not change the build's progress.
static func remember_consumable(inv: Inventory, id: String) -> bool:
	if not inv.has_meta("bought_consumables"):
		inv.set_meta("bought_consumables", {})
	var bought: Dictionary = inv.get_meta("bought_consumables")
	if bought.has(id):
		return false
	bought[id] = true
	return true


## The next item in `ids` (a build in buy order) that the champion does not
## own yet. Starters are skipped once a component or completed item is owned.
## Custom builds can also suggest consumables and stop at inventory capacity.
## A consumable is suggested once per match, except in the last `refills` ids
## (the build's Consumables group), which come back whenever none is held.
static func next_in_build(champ, ids: Array, custom := false, refills := 0) -> ItemData:
	var inv: Inventory = champ.inventory
	for i in ids.size():
		var item := get_item(ids[i])
		if item == null or inv.has_item(item.id):
			continue
		if item.is_consumable():
			if not custom:
				continue
			if i < ids.size() - refills and inv.get_meta("bought_consumables", {}).has(item.id):
				continue
		if inv.slots.any(func(held): return held != null and _includes_component(held, item.id)):
			continue
		if item.tier == "starter" and inv.has_non_starter():
			continue
		if custom and inv.free_slot_count() == 0 and not item.ward_slot and item.effect != "forge_core":
			var components := []
			_plan(inv, item, components)
			if components.is_empty():
				continue
		if active_limit_reached(inv, item) or group_conflict(inv, item):
			continue
		return item
	return null


## True if the inventory holds another item of `item`'s unique_group (for
## example Hardlight Cocoon and Stasis Projector), one that is not part of
## `item`'s own recipe. Such an item can never be bought, so builds skip it.
static func group_conflict(inv: Inventory, item: ItemData) -> bool:
	if item == null or item.unique_group == "":
		return false
	var used := []
	_plan(inv, item, used)
	for i in Inventory.ITEM_SLOTS:
		var held: ItemData = inv.slots[i]
		if held != null and held.unique_group == item.unique_group and not used.has(i):
			return true
	return inv.ward != null and inv.ward.unique_group == item.unique_group


## What to buy right now to progress the suggested build: the next target if
## affordable, else one of its missing components, else null (save up).
static func next_purchase(champ) -> ItemData:
	return next_step_toward(champ, next_build_target(champ))


## What to buy right now toward `target`: the target itself if affordable,
## else the first of its missing components (top of the recipe first) that
## can be bought, else null (save up). Used by bots, the shop's Buy Next
## button and the quick-buy queue (QuickBuy).
static func next_step_toward(champ, target: ItemData) -> ItemData:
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
