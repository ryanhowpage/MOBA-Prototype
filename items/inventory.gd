class_name Inventory
extends RefCounted
## One champion's items: six item slots and one ward slot. A consumable takes
## an item slot like any item, as a stack of up to its max_stack. Items can be
## rearranged between the six slots (swap_slots); number keys 1-6 use the
## item in that slot. Sums item stats for
## Champion.recalculate_stats() and runs item passives (the utility quest,
## wounds, razorwire, the low-health shield, ward charges, resist shred, energy bursts,
## frost slows, stacking resists) and tracks item active
## cooldowns. The buying and selling rules live in Shop;
## this class only holds the items and their per-match state.
##
## Every change ends in notify_changed(), which rebuilds the champion's stats
## and emits Champion.inventory_changed.

const ITEM_SLOTS := 6
## Slot index that means "the ward slot" in Shop.sell() and get_slot().
const WARD_SLOT := 6
const MAX_UNDO := 20
const ENERGY_SHRED_KEY := "item_energy_shred"
const STACKING_RESIST_KEY := "item_stacking_resist"

var champ = null
## ITEM_SLOTS entries, each an ItemData or null.
var slots: Array = []
var ward: ItemData = null
## Gold the utility quest item has earned so far. Resets if it is sold.
var quest_gold := 0.0
## Wards the ward-slot item can place right now (Champion.order_place_ward).
var ward_charges := 0
## Seconds until the next ward charge comes back.
var ward_recharge_left := 0.0
## Item id -> seconds until its active is ready again. Kept by id, so selling
## and rebuying an item does not reset its cooldown.
var active_cooldowns := {}
## How many are stacked in each item slot. Only read for consumables; any
## other item counts as 1.
var counts: Array = []
## Team pool gold spent on what each slot holds (0-5, then WARD_SLOT), so a
## sale pays the pool's share back to the pool instead of to the seller.
var pool_paid: Array = []
## Consumables working right now: [{id, hp_rate, mana_rate, left}]. Their
## cooldowns live in active_cooldowns, keyed by item id like the actives.
var restores: Array = []

var _quest_hit_cooldown := 0.0
## Seconds the utility quest item has been held toward its next passive payout.
var _quest_passive_time := 0.0
var _last_stand_cooldown := 0.0
## Seconds until "energy_burst" (Zerus Blade) and "frost_slow" (Sword of Snow)
## can fire again.
var _energy_burst_cooldown := 0.0
var _frost_cooldown := 0.0
## Starless (Nebula-Touched items): seconds unseen by every enemy team, the
## seconds left to land a Starless hit after being seen again, and the
## cooldown between Starless hits.
var shroud_time := 0.0
var _starless_window := 0.0
var _starless_cooldown := 0.0
## "brand" Starless: the enemy it marked and how long the mark lasts.
var _brand_target = null
var _brand_time := 0.0
var _brand_tick := 0.0
## True while a pet's hit is being credited to this champion (Pet): Starless
## only fires on the Voyager's own hits, so a pet can't hit from the dark for them.
var pet_hit := false
## "stacking_resist" (Mask of Marples) stacks right now. They live in the
## champion's timed_stats under STACKING_RESIST_KEY and drop to 0 when it expires.
var resist_stacks := 0
## The ward item the charges belong to; a new ward item starts fresh.
var _charged_ward: ItemData = null
## Seconds since the champion last dealt or took damage (for "roaming").
var _out_of_combat := 0.0
var _roaming_active := false
## Snapshots taken before each buy or sell (at the fountain or while dead), newest last.
var _undo: Array = []


func _init(owner_champ) -> void:
	champ = owner_champ
	slots.resize(ITEM_SLOTS)
	counts.resize(ITEM_SLOTS)
	counts.fill(0)
	pool_paid.resize(ITEM_SLOTS + 1)
	pool_paid.fill(0)


# ---------------------------------------------------------------- queries

## The item in `slot` (0-5, or WARD_SLOT), or null.
func get_slot(slot: int) -> ItemData:
	if slot == WARD_SLOT:
		return ward
	if slot < 0 or slot >= ITEM_SLOTS:
		return null
	return slots[slot]


## Every item held, ward slot included.
func items() -> Array:
	var out := []
	for it in slots:
		if it != null:
			out.append(it)
	if ward != null:
		out.append(ward)
	return out


func has_item(id: String) -> bool:
	for it in items():
		if it.id == id:
			return true
	return false


## True if any item slot (not the ward slot) holds a component or completed item.
func has_non_starter() -> bool:
	for it in slots:
		if it != null and it.tier != "starter" and not it.is_consumable():
			return true
	return false


func free_slot_count() -> int:
	var n := 0
	for it in slots:
		if it == null:
			n += 1
	return n


func first_free_slot() -> int:
	for i in ITEM_SLOTS:
		if slots[i] == null:
			return i
	return -1


## First item slot holding `id` whose index is not in `exclude`, or -1.
func find_slot_with(id: String, exclude: Array) -> int:
	for i in ITEM_SLOTS:
		var it: ItemData = slots[i]
		if it != null and it.id == id and not exclude.has(i):
			return i
	return -1


## The ward-slot item if it places wards (effect "ward"), otherwise null.
func ward_item() -> ItemData:
	return ward if ward != null and ward.effect == "ward" else null


## Held items with an active, in slot order: index 0 fires with Z, 1 with X.
## Never longer than ShopRules.max_active_items.
func active_items() -> Array:
	var out := []
	for it in slots:
		if it != null and it.active != null:
			out.append(it)
	return out.slice(0, Shop.rules().max_active_items)


## The item whose active fires with button `index` (0 = Z, 1 = X), or null.
func active_item(index: int) -> ItemData:
	var list := active_items()
	return list[index] if index >= 0 and index < list.size() else null


## Seconds until `it`'s active is ready (0 = ready).
func active_cooldown(it: ItemData) -> float:
	return float(active_cooldowns.get(it.id, 0.0)) if it != null else 0.0


func start_active_cooldown(it: ItemData) -> void:
	active_cooldowns[it.id] = it.active.cooldown


func find_effect(effect: String) -> ItemData:
	for it in items():
		if it.effect == effect:
			return it
	return null


## How many items the stack in `slot` holds (1 for a non-consumable, 0 if empty).
func count_at(slot: int) -> int:
	var it := get_slot(slot)
	if it == null:
		return 0
	if slot == WARD_SLOT or not it.is_consumable():
		return 1
	return maxi(1, int(counts[slot]))


## How many of consumable `id` are held (it keeps one stack).
func consumable_count(id: String) -> int:
	var i := find_slot_with(id, [])
	return count_at(i) if i >= 0 else 0


## Consumable id -> count, for every consumable held.
func consumable_counts() -> Dictionary:
	var out := {}
	for i in ITEM_SLOTS:
		var it: ItemData = slots[i]
		if it != null and it.is_consumable():
			out[it.id] = count_at(i)
	return out


## Seconds left on the restore from consumable `id` (0 if it isn't working).
func restore_left(id: String) -> float:
	for r in restores:
		if r.id == id:
			return r.left
	return 0.0


## Summed stats of every held item, keyed by ItemData.STAT_FIELDS.
func stat_totals() -> Dictionary:
	var out := {}
	for f in ItemData.STAT_FIELDS:
		out[f] = 0.0
	for it in items():
		for f in ItemData.STAT_FIELDS:
			out[f] += it.stat(f)
	if _roaming_active:
		var roam := find_effect("roaming")
		if roam != null:
			out["move_speed"] += roam.param("bonus_move_speed", 0.8)
	return out


# --------------------------------------------------------------- changes

## Puts `item` in the ward slot, on its consumable stack, or in the first free
## item slot. Shop checks space first. Returns the slot it went to (-1 if none).
func add(item: ItemData) -> int:
	if item.is_consumable():
		var held := find_slot_with(item.id, [])
		if held >= 0:
			counts[held] = count_at(held) + 1
			return held
	if item.ward_slot:
		ward = item
		pool_paid[WARD_SLOT] = 0
		return WARD_SLOT
	var i := first_free_slot()
	if i >= 0:
		slots[i] = item
		counts[i] = 1
		pool_paid[i] = 0
	return i


## Swaps the contents of item slots `a` and `b` (0-5); either may be empty.
## Prefer Champion.order_swap_slots(a, b).
func swap_slots(a: int, b: int) -> bool:
	if a == b or a < 0 or b < 0 or a >= ITEM_SLOTS or b >= ITEM_SLOTS:
		return false
	if slots[a] == null and slots[b] == null:
		return false
	var it = slots[a]
	slots[a] = slots[b]
	slots[b] = it
	var n = counts[a]
	counts[a] = counts[b]
	counts[b] = n
	var p = pool_paid[a]
	pool_paid[a] = pool_paid[b]
	pool_paid[b] = p
	notify_changed()
	return true


## Removes one item from the stack in `slot` (clearing the slot at zero).
func take_one(slot: int) -> void:
	if count_at(slot) > 1:
		counts[slot] = count_at(slot) - 1
	else:
		clear_slot(slot)


func clear_slot(slot: int) -> void:
	var it := get_slot(slot)
	if it == null:
		return
	if it.effect == "utility_quest":
		quest_gold = 0.0
		_quest_passive_time = 0.0
	if slot == WARD_SLOT:
		ward = null
	else:
		slots[slot] = null
		counts[slot] = 0
	pool_paid[slot] = 0


func notify_changed() -> void:
	champ.recalculate_stats()
	champ.inventory_changed.emit(champ)


# ------------------------------------------------------------------ undo

## Called by Shop before a buy or sell. `gold_change` is what the
## transaction adds to the champion's gold (negative for a purchase).
## `pool_change` is the team pool's share of a purchase (5v5), refunded to
## the pool on undo.
func record_undo(gold_change: int, pool_change := 0) -> void:
	_undo.append({
		"slots": slots.duplicate(),
		"ward": ward,
		"quest_gold": quest_gold,
		"counts": counts.duplicate(),
		"pool_paid": pool_paid.duplicate(),
		"gold_change": gold_change,
		"pool_change": pool_change,
	})
	if _undo.size() > MAX_UNDO:
		_undo.pop_front()


## True if there is a buy or sell to revert and its gold can be paid back
## (a sale's gold, or the pool's share of it, may have been spent since).
func can_undo() -> bool:
	if _undo.is_empty():
		return false
	var snap: Dictionary = _undo.back()
	if snap.is_empty():
		return true  # online client: the server holds the real history
	if int(snap["gold_change"]) > champ.gold:
		return false
	var pool_change: int = snap.get("pool_change", 0)
	if pool_change > 0 and (Game.pool == null or Game.pool.available(champ.team) < pool_change):
		return false
	return true


## Reverts the newest buy or sell: items back as they were, gold refunded or
## repaid. Refused when the gold to pay back is no longer there.
func undo_last() -> bool:
	if not can_undo():
		return false
	var snap: Dictionary = _undo.pop_back()
	slots = snap["slots"]
	ward = snap["ward"]
	quest_gold = snap["quest_gold"]
	counts = snap.get("counts", counts)
	pool_paid = snap.get("pool_paid", pool_paid)
	champ.gold -= int(snap["gold_change"])
	var pool_change: int = snap.get("pool_change", 0)
	if pool_change != 0 and Game.pool != null:
		Game.pool.gold[champ.team] -= pool_change
		Game.pool.changed.emit(champ.team)
	notify_changed()
	return true


# ---------------------------------------------------------------- passives

## Called every simulation frame by the champion.
func tick(delta: float) -> void:
	_quest_hit_cooldown = maxf(0.0, _quest_hit_cooldown - delta)
	_tick_quest_passive(delta)
	_last_stand_cooldown = maxf(0.0, _last_stand_cooldown - delta)
	_energy_burst_cooldown = maxf(0.0, _energy_burst_cooldown - delta)
	_frost_cooldown = maxf(0.0, _frost_cooldown - delta)
	_tick_starless(delta)
	if resist_stacks > 0 and not champ.timed_stats.has(STACKING_RESIST_KEY):
		resist_stacks = 0
	for id in active_cooldowns.keys():
		active_cooldowns[id] = maxf(0.0, active_cooldowns[id] - delta)
	_tick_restores(delta)
	_tick_ward_charges(delta)
	_out_of_combat += delta
	_update_roaming()
	# Undo only lasts for the current fountain visit or death (respawning
	# in the fountain keeps it until you walk out).
	if not _undo.is_empty() and not champ.can_shop():
		_undo.clear()


# ------------------------------------------------------------ consumables

## Why consumable `it` can't be used now, or "" if it can. Consumables work
## while silenced, not while stunned, knocked, dashing or in stasis, and not
## when everything they restore is already full.
func why_cannot_use(it: ItemData) -> String:
	if it == null or not it.is_consumable():
		return "Not a consumable"
	if consumable_count(it.id) <= 0:
		return "None left"
	if not champ.alive or champ.in_stasis() or champ.dashing or champ.knocked or champ.is_stunned():
		return "Can't use that now"
	if active_cooldown(it) > 0.0:
		return "Cooling down"
	if it.effect == "null_ward":
		return ""
	var wants_hp: bool = it.param("hp", 0.0) > 0.0 and champ.hp < champ.max_hp
	var wants_mana: bool = it.param("mana", 0.0) > 0.0 and champ.mana < champ.max_mana
	if not wants_hp and not wants_mana:
		return "Already full"
	return ""


## Spends one of consumable `it` and starts its restore and cooldown. A
## second use of the same item while one runs replaces it (the cooldown
## normally prevents that). Prefer Champion.order_use_consumable(id).
func use_consumable(it: ItemData) -> bool:
	if why_cannot_use(it) != "" or it.effect != "restore":
		return false
	take_one(find_slot_with(it.id, []))
	var duration := maxf(0.1, it.param("duration", 10.0))
	restores = restores.filter(func(r): return r.id != it.id)
	restores.append({
		"id": it.id, "left": duration,
		"hp_rate": it.param("hp", 0.0) / duration,
		"mana_rate": it.param("mana", 0.0) / duration,
	})
	active_cooldowns[it.id] = it.param("cooldown", 10.0)
	_undo.clear()
	notify_changed()
	return true


## Restores tick health (through Champion.heal, so wounds cut it) and mana.
func _tick_restores(delta: float) -> void:
	if restores.is_empty():
		return
	if not champ.alive:
		restores.clear()
		champ.inventory_changed.emit(champ)
		return
	var ended := false
	for r in restores:
		var step := minf(delta, r.left)
		r.left -= delta
		if r.hp_rate > 0.0:
			champ.heal(r.hp_rate * step, champ)
		if r.mana_rate > 0.0:
			champ.mana = minf(champ.max_mana, champ.mana + r.mana_rate * step)
		if r.left <= 0.0:
			ended = true
	if ended:
		restores = restores.filter(func(r): return r.left > 0.0)
		champ.inventory_changed.emit(champ)


## Ward charges refill one at a time up to the item's `charges`.
func _tick_ward_charges(delta: float) -> void:
	var it := ward_item()
	if it != _charged_ward:
		_charged_ward = it
		ward_charges = int(it.param("start_charges", 1.0)) if it != null else 0
		ward_recharge_left = it.param("recharge_time", 90.0) if it != null else 0.0
		champ.inventory_changed.emit(champ)
	if it == null:
		return
	var max_charges := int(it.param("charges", 2.0))
	if ward_charges >= max_charges:
		ward_recharge_left = it.param("recharge_time", 90.0)
		return
	ward_recharge_left -= delta
	if ward_recharge_left <= 0.0:
		ward_charges += 1
		ward_recharge_left = it.param("recharge_time", 90.0)
		champ.inventory_changed.emit(champ)


## The champion dealt `amount` damage of type `kind` (Unit.DMG_*) to
## `target` (attacks and abilities).
func on_damage_dealt(target, amount: float, kind: int = Unit.DMG_KINETIC) -> void:
	if amount > 0.0:
		_enter_combat()
	if amount <= 0.0 or not target.is_champion or target.team == champ.team:
		return
	for it in items():
		if not target.alive:
			return
		match it.effect:
			"wounds":
				target.apply_wounds(it.param("heal_reduction", 0.4), it.param("duration", 3.0))
			"energy_shred":
				if kind == Unit.DMG_ENERGY:
					target.add_timed_stats(ENERGY_SHRED_KEY,
							{"energy_resist": -it.param("amount", 15.0)}, it.param("duration", 4.0))
			"energy_burst":
				if kind == Unit.DMG_ENERGY and _energy_burst_cooldown <= 0.0:
					# Cooldown first: the burst is energy damage too and lands back here.
					_energy_burst_cooldown = it.param("cooldown", 8.0)
					var burst: float = it.param("damage", 50.0) + it.param("ap_ratio", 0.25) * champ.ability_power
					target.take_damage(burst, champ, Unit.DMG_ENERGY)
			"starless":
				_on_starless_hit(it, target, amount, kind)
			"frost_slow":
				if kind == Unit.DMG_KINETIC and _frost_cooldown <= 0.0:
					_frost_cooldown = it.param("cooldown", 4.0)
					var dur: float = it.param("duration", 1.5)
					target.apply_slow(it.param("slow_pct", 0.25), dur)
					target.mark_cc(champ, dur, false)
			"utility_quest":
				if _quest_hit_cooldown <= 0.0:
					_quest_hit_cooldown = it.param("hit_cooldown", 8.0)
					_earn_quest_gold(it, it.param("gold_per_champion_hit", 12.0))


## "razorwire": an enemy Voyager's basic attack landed on this champion.
## They take thorns damage and are wounded. Called before the attacker's
## lifesteal, so that heal is already cut.
func on_attacked_by(attacker) -> void:
	if attacker == null or not is_instance_valid(attacker) or not attacker.is_champion \
			or attacker.team == champ.team or not attacker.alive or not champ.alive:
		return
	var it := find_effect("razorwire")
	if it == null:
		return
	attacker.apply_wounds(it.param("heal_reduction", 0.4), it.param("duration", 3.0))
	var thorns: float = it.param("thorns", 10.0) + it.param("thorns_bonus_armor_ratio", 0.1) * bonus_armor()
	Game.emit_fx("ability_hit", attacker, null, {"source": champ, "fx_key": "item:razorwire_plating"})
	if thorns > 0.0:
		attacker.take_damage(thorns, champ, Unit.DMG_KINETIC)


## "razorwire": this champion just stunned enemy `target`.
func on_stunned_enemy(target) -> void:
	if target == null or not is_instance_valid(target) or not target.is_champion \
			or target.team == champ.team or not target.alive:
		return
	var it := find_effect("razorwire")
	if it == null:
		return
	target.apply_wounds(it.param("stun_heal_reduction", 0.6), it.param("stun_duration", 3.0))
	Game.emit_fx("ability_hit", target, null, {"source": champ, "fx_key": "item:razorwire_plating"})


## Kinetic Resist above the champion's base for its level.
func bonus_armor() -> float:
	if champ.data == null:
		return 0.0
	return maxf(0.0, champ.armor - (champ.data.armor + champ.data.armor_per_level * float(champ.level - 1)))


## The champion took damage from `source` (may be null); its health has
## already dropped.
func on_damaged(source = null) -> void:
	_enter_combat()
	if not champ.alive or champ.hp <= 0.0:
		return
	if source != null and is_instance_valid(source) and source.is_champion and source.team != champ.team:
		_stack_resists()
	if _last_stand_cooldown > 0.0:
		return
	var it := find_effect("last_stand")
	if it == null or champ.hp > champ.max_hp * it.param("hp_threshold", 0.3):
		return
	_last_stand_cooldown = it.param("cooldown", 60.0)
	var amount: float = it.param("shield", 150.0) + it.param("shield_per_level", 15.0) * champ.level
	champ.grant_shield(amount, it.param("duration", 3.0), champ)


## Any unit died. Enemy minions dying near the champion without its last hit
## pay the utility quest item, or once it is done, a little through the
## ward-slot item's `trickle_gold` (Relay Beacon).
func on_unit_died(u, killer) -> void:
	if not champ.alive or u.is_champion or u.is_structure or u.is_ward or u.is_monster or u.team == champ.team:
		return
	if killer == champ:
		return
	var it := find_effect("utility_quest")
	if it == null:
		# After the quest: a ward-slot item with trickle_gold keeps paying a little.
		var w := ward_item()
		if w != null and w.param("trickle_gold", 0.0) > 0.0 \
				and Game.flat_dist(champ.global_position, u.global_position) <= w.param("trickle_radius", 12.0):
			Game.award_gold(champ, w.param("trickle_gold", 0.0))
		return
	if Game.flat_dist(champ.global_position, u.global_position) > it.param("radius", 12.0):
		return
	_earn_quest_gold(it, it.param("gold_per_minion", 4.0))


## "stacking_resist": one more stack of armor and energy resist (up to
## max_stacks), all of them refreshed to the full duration.
func _stack_resists() -> void:
	var it := find_effect("stacking_resist")
	if it == null:
		return
	resist_stacks = mini(resist_stacks + 1, int(it.param("max_stacks", 5.0)))
	champ.add_timed_stats(STACKING_RESIST_KEY, {
		"armor": it.param("armor_per_stack", 6.0) * resist_stacks,
		"energy_resist": it.param("energy_resist_per_stack", 6.0) * resist_stacks,
	}, it.param("duration", 4.0))


func _enter_combat() -> void:
	_out_of_combat = 0.0
	_update_roaming()


## Turns the roaming speed bonus on or off; stats rebuild only when it changes.
func _update_roaming() -> void:
	var roam := find_effect("roaming")
	var active: bool = roam != null and champ.alive \
			and _out_of_combat >= roam.param("out_of_combat_delay", 5.0)
	if active != _roaming_active:
		_roaming_active = active
		champ.recalculate_stats()


## The utility quest item pays `passive_gold` every `passive_gold_interval`
## seconds while held, alive or dead, like base passive income (unskimmed). It
## does not count toward the quest, so the quest still asks for play.
func _tick_quest_passive(delta: float) -> void:
	var it := _passive_gold_item()
	if it == null:
		_quest_passive_time = 0.0
		return
	var amount := it.param("passive_gold", 0.0)
	var interval := it.param("passive_gold_interval", 10.0)
	if amount <= 0.0 or interval <= 0.0:
		return
	_quest_passive_time += delta
	while _quest_passive_time >= interval:
		_quest_passive_time -= interval
		Game.award_gold(champ, amount, false)


## Gold per `passive_gold_interval` the champion's items add to base passive
## income right now (the utility quest item's passive_gold, or after the
## quest its ward-slot upgrade's), for the HUD.
func item_passive_gold() -> float:
	var it := _passive_gold_item()
	return it.param("passive_gold", 0.0) if it != null else 0.0


## The item paying passive income: the utility quest item, else a ward-slot
## item with `passive_gold` (Relay Beacon). Selling it ends the income.
func _passive_gold_item() -> ItemData:
	var it := find_effect("utility_quest")
	if it == null and ward != null and ward.param("passive_gold", 0.0) > 0.0:
		it = ward
	return it


func _earn_quest_gold(it: ItemData, amount: float) -> void:
	Game.award_gold(champ, amount)
	quest_gold += amount
	if quest_gold >= it.param("gold_to_upgrade", 500.0):
		_complete_quest(it)
	else:
		champ.inventory_changed.emit(champ)


## The quest item leaves its slot, pays its `completion_gold` reward
## (unskimmed, like objective rewards) and its upgrade takes the ward slot
## (replacing a plain ward if one is there).
func _complete_quest(it: ItemData) -> void:
	var i := slots.find(it)
	if i >= 0:
		slots[i] = null
		pool_paid[i] = 0
	quest_gold = 0.0
	_quest_passive_time = 0.0
	Game.award_gold(champ, it.param("completion_gold", 0.0), false)
	var upgrade: ItemData = Shop.get_item(it.upgrades_to)
	if upgrade != null:
		ward = upgrade
	_undo.clear()
	notify_changed()


# ------------------------------------------------------------------ starless

## True while no enemy team can see the champion.
func is_shrouded() -> bool:
	for t in Game.TEAMS:
		if t != champ.team and t < Game.team_count and Game.can_see(t, champ):
			return false
	return true


## True if the next hit on an enemy Voyager would be a Starless hit.
func starless_ready() -> bool:
	var it := find_effect("starless")
	if it == null or _starless_cooldown > 0.0:
		return false
	return shroud_time >= it.param("shroud_time", 2.0) or _starless_window > 0.0


func _tick_starless(delta: float) -> void:
	_starless_cooldown = maxf(0.0, _starless_cooldown - delta)
	_starless_window = maxf(0.0, _starless_window - delta)
	_brand_time = maxf(0.0, _brand_time - delta)
	_brand_tick = maxf(0.0, _brand_tick - delta)
	var it := find_effect("starless")
	if it == null or not champ.alive:
		shroud_time = 0.0
		_starless_window = 0.0
		return
	if is_shrouded():
		shroud_time += delta
	else:
		if shroud_time >= it.param("shroud_time", 2.0):
			_starless_window = it.param("window", 3.0)
		shroud_time = 0.0


func _on_starless_hit(it: ItemData, target, amount: float, kind: int) -> void:
	if pet_hit:
		return
	# A branded target takes its bonus from every hit, Starless or not.
	if it.param_str("starless") == "brand" and target == _brand_target and _brand_time > 0.0 \
			and _brand_tick <= 0.0 and is_instance_valid(target):
		_brand_tick = it.param("brand_interval", 0.5)
		target.take_damage(target.max_hp * it.param("brand_max_hp_ratio", 0.03), champ, kind)
		if not target.alive:
			return
	if not starless_ready():
		return
	# Cooldown first: the bonus damage below lands back in on_damage_dealt.
	_starless_cooldown = it.param("cooldown", 12.0)
	_starless_window = 0.0
	shroud_time = 0.0
	target.apply_sight_cap(it.param("sight_cap_radius", 6.0), it.param("sight_cap_duration", 1.5))
	match it.param_str("starless"):
		"bonus_damage":
			target.take_damage(amount * it.param("bonus_pct", 0.2), champ, kind)
		"brand":
			_brand_target = target
			_brand_time = it.param("brand_duration", 4.0)
			_brand_tick = 0.0
			target.apply_brand(_brand_time)
		"shred":
			target.apply_shred(it.param("shred_pct_per", 0.05), int(it.param("shred_stacks", 2.0)),
					int(it.param("shred_max_stacks", 4.0)), it.param("shred_duration", 4.0))
		"ground":
			var r := it.param("ground_radius", 5.0)
			for u in Game.units:
				if is_instance_valid(u) and u.alive and u.team != champ.team and not u.is_structure \
						and Game.flat_dist(u.global_position, target.global_position) <= r:
					u.apply_grounded(it.param("ground_duration", 1.5))
			champ.grant_shield(it.param("shield", 120.0) + it.param("shield_per_level", 10.0) * champ.level,
					it.param("shield_duration", 3.0), champ)
		"isolated":
			var alone := true
			for u in Game.units:
				if is_instance_valid(u) and u != target and u.alive and u.is_champion and u.team == target.team \
						and Game.flat_dist(u.global_position, target.global_position) <= it.param("isolated_radius", 5.0):
					alone = false
					break
			if alone:
				target.take_damage(amount * it.param("bonus_pct", 0.25), champ, kind)
