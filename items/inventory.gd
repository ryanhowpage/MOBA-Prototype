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
var passives_a := ItemPassivesA.new()
## Slot index that means "the ward slot" in Shop.sell() and get_slot().
const WARD_SLOT := 6
const MAX_UNDO := 20
const ENERGY_SHRED_KEY := "item_energy_shred"
const STACKING_RESIST_KEY := "item_stacking_resist"

var passives_c := ItemPassivesC.new()
var champ = null
var passives_b := ItemPassivesB.new()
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
var passives_d := ItemPassivesD.new()
var _last_stand_cooldown := 0.0
## Seconds until "energy_burst" (Zerus Blade) and "frost_slow" (Sword of Snow)
## can fire again.
var _energy_burst_cooldown := 0.0
var _frost_cooldown := 0.0
## Seconds until "drag_field" (Snare Dynamo) can slow again.
var _drag_cooldown := 0.0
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
## The last ward item's charges when it left the ward slot ({charges, left,
## at}), so swapping ward items doesn't refill them. Empty until then.
var _ward_saved := {}
var _ward_extra_ready_at := -1.0
## Seconds since the champion last dealt or took damage (for "roaming").
var _out_of_combat := 0.0
var _roaming_active := false
## New item passives (see ItemData's effect list). Per-champion state:
var _since_damaged := 99.0
var _aura_tick := 0.0
var _immolate_tick := 0.0
var _spin_stacks := 0
var _spin_until := 0.0
var _primed_until := 0.0
var _primer_cooldown := 0.0
var _lifeline_cooldown := 0.0
var _bailout_cooldown := 0.0
var _reactive_cooldown := 0.0
var _chime_cooldown := 0.0
var _double_tap_cooldown := 0.0
## "dash_guard": per item id, when its damage cut ends and when it can fire again.
var _dash_guard_until := {}
var _dash_guard_ready := {}
## "grounding" (Dielectric Scope): a shield that absorbs only one damage
## type, its amount, type, end time and cooldown.
var _grounding_shield := 0.0
var _grounding_kind := Unit.DMG_ENERGY
var _grounding_until := 0.0
var _grounding_cooldown := 0.0
## The last dash or blink start (Unit.last_dash_at) the dash guards have seen.
var _dash_seen := -100.0
## [time, amount] of recent damage from enemy Voyagers (reactive).
var _recent_hits: Array = []
var _momentum := 0.0
var _momentum_shown := -1.0
var _last_pos = null
## Ally the bond item points at (the last one healed or shielded).
var bonded = null
## Enemy instance id -> match time of your last hit on them (opener) / of
## your last slow-ground on them / [ability key, time] (double_tap).
var _last_hit_on := {}
var _ground_ready := {}
var _tap_last := {}
## Snapshots taken before each buy or sell (at the fountain or while dead), newest last.
var _undo: Array = []
## Online client: what the server's newest undo would revert ("Buy Arc
## Cutter"), from the private state. Offline the record itself carries it.
var remote_undo_label := ""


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
	for it in slots:
		if it != null and it.id == id:
			return true
	return ward != null and ward.id == id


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


## The ward-slot item if it uses ward charges (effect "ward", or "sweeper"
## for the Sweeper Lens), otherwise null.
func ward_item() -> ItemData:
	return ward if ward != null and (ward.effect == "ward" or ward.effect == "sweeper") else null


## Held items with an active, in inventory slot order.
## Never longer than ShopRules.max_active_items.
func active_items() -> Array:
	var out := []
	for it in slots:
		if it != null and it.active != null:
			out.append(it)
	return out.slice(0, Shop.rules().max_active_items)


## The active item at `index` in the list of held actives, or null.
func active_item(index: int) -> ItemData:
	var list := active_items()
	return list[index] if index >= 0 and index < list.size() else null


## Seconds until `it`'s active is ready (0 = ready).
func active_cooldown(it: ItemData) -> float:
	return float(active_cooldowns.get(it.id, 0.0)) if it != null else 0.0


func start_active_cooldown(it: ItemData) -> void:
	active_cooldowns[it.id] = it.active.cooldown


func find_effect(effect: String) -> ItemData:
	for it in slots:
		if it != null and it.effect == effect:
			return it
	return ward if ward != null and ward.effect == effect else null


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
	var count := count_at(slot)
	if count > 1:
		pool_paid[slot] -= int(pool_paid[slot]) / count
		counts[slot] = count - 1
	else:
		clear_slot(slot)


func clear_slot(slot: int) -> void:
	var it := get_slot(slot)
	if it == null:
		return
	if it.effect == "shroud_heal":
		_stop_shroud_heal()
	if it.effect == "utility_quest":
		quest_gold = 0.0
	if slot == WARD_SLOT:
		ward = null
	else:
		slots[slot] = null
		counts[slot] = 0
	pool_paid[slot] = 0


func notify_changed() -> void:
	passives_a.inventory_changed(self)
	champ.recalculate_stats()
	champ.inventory_changed.emit(champ)


# ------------------------------------------------------------------ undo

## Called by Shop before a buy or sell. `gold_change` is what the
## transaction adds to the champion's gold (negative for a purchase).
## `pool_change` is the team pool's share of a purchase (5v5), refunded to
## the pool on undo.
func record_undo(gold_change: int, pool_change := 0, label := "") -> void:
	_undo.append({
		"label": label,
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


## What Undo would revert, for its button ("Buy Arc Cutter"), or "".
func undo_label() -> String:
	if _undo.is_empty():
		return ""
	var snap: Dictionary = _undo.back()
	return str(snap.get("label", remote_undo_label))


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
	notify_changed()
	return true


# ---------------------------------------------------------------- passives

## Called every simulation frame by the champion.
func tick(delta: float) -> void:
	_quest_hit_cooldown = maxf(0.0, _quest_hit_cooldown - delta)
	_tick_quest_passive(delta)
	_last_stand_cooldown = maxf(0.0, _last_stand_cooldown - delta)
	_grounding_cooldown = maxf(0.0, _grounding_cooldown - delta)
	if _grounding_shield > 0.0 and Game.match_time >= _grounding_until:
		_grounding_shield = 0.0
	_energy_burst_cooldown = maxf(0.0, _energy_burst_cooldown - delta)
	_frost_cooldown = maxf(0.0, _frost_cooldown - delta)
	_drag_cooldown = maxf(0.0, _drag_cooldown - delta)
	_tick_starless(delta)
	if resist_stacks > 0 and not champ.timed_stats.has(STACKING_RESIST_KEY):
		resist_stacks = 0
	for id in active_cooldowns:
		active_cooldowns[id] = maxf(0.0, active_cooldowns[id] - delta)
	_tick_restores(delta)
	_tick_ward_charges(delta)
	_out_of_combat += delta
	_update_roaming()
	passives_c.tick_burns(champ, delta)
	_tick_new_passives(delta)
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
	if it.effect == "null_ward" or it.effect == "sweep":
		return ""
	var wants_hp: bool = it.param("hp", 0.0) > 0.0 and champ.hp < champ.max_hp
	var wants_mana: bool = champ.shark == null and it.param("mana", 0.0) > 0.0 and champ.mana < champ.max_mana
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
		if _charged_ward != null:
			# Remember where the old item's charges stood, so a free swap at
			# the fountain (sell, buy the other ward item, swap back) can't
			# hand out fresh charges.
			if _charged_ward.id == "scout_ward":
				_ward_extra_ready_at = Game.match_time + ward_recharge_left if ward_charges == 1 else -1.0
			elif ward_charges == 0:
				_ward_extra_ready_at = -1.0
			_ward_saved = {"charges": ward_charges, "left": ward_recharge_left, "at": Game.match_time}
		_charged_ward = it
		if it == null:
			ward_charges = 0
			ward_recharge_left = 0.0
		else:
			var start := int(it.param("start_charges", 1.0))
			var recharge: float = it.param("recharge_time", 90.0)
			ward_charges = start
			ward_recharge_left = recharge
			if not _ward_saved.is_empty() and int(_ward_saved.charges) < start:
				# Charges keep refilling while no ward item is held.
				var charges := int(_ward_saved.charges)
				var left := minf(float(_ward_saved.left), recharge)
				var waited := Game.match_time - float(_ward_saved.at)
				while waited >= left and charges < start:
					waited -= left
					charges += 1
					left = recharge
				ward_charges = charges
				ward_recharge_left = left - waited if charges < start else recharge
			if it.id == "scout_ward" and ward_charges == 1 and _ward_extra_ready_at >= 0.0:
				ward_recharge_left = clampf(_ward_extra_ready_at - Game.match_time, 0.0, recharge)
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
		# Spend damage-based Starless on the main hit before any item can re-enter.
		if target.is_champion and target.alive and target.team != champ.team \
				and (shroud_time > 0.0 or _starless_window > 0.0):
			var starless := find_effect("starless")
			if starless != null and starless.param_str("starless") in ["bonus_damage", "isolated"]:
				_on_starless_hit(starless, target, amount, kind)
		passives_b.on_hit(self, target, amount, kind)
		passives_c.ability_hit(self, target)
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
					_item_damage(target, burst, Unit.DMG_ENERGY, it)
			"starless":
				if not it.param_str("starless") in ["bonus_damage", "isolated"]:
					_on_starless_hit(it, target, amount, kind)
			"frost_slow":
				if kind == Unit.DMG_KINETIC and _frost_cooldown <= 0.0:
					_frost_cooldown = it.param("cooldown", 4.0)
					var dur: float = it.param("duration", 1.5)
					target.apply_slow(it.param("slow_pct", 0.25), dur)
					target.mark_cc(champ, dur, false)
					target.chill(dur)
			"drag_field":
				if kind == Unit.DMG_ENERGY and _drag_cooldown <= 0.0:
					_drag_cooldown = it.param("cooldown", 4.0)
					var drag: float = it.param("duration", 1.5)
					target.apply_slow(it.param("slow_pct", 0.25), drag)
					target.mark_cc(champ, drag, false)
					champ.add_timed_stats("item_drag_field", {"move_speed": it.param("move_speed", 0.4)},
							it.param("haste_duration", 1.5))
			"hit_haste":
				champ.add_timed_stats("item_hit_haste", {"move_speed": it.param("move_speed", 0.5)}, it.param("duration", 2.0))
			"opener":
				_opener(it, target)
			"utility_quest":
				if _quest_hit_cooldown <= 0.0:
					_quest_hit_cooldown = it.param("hit_cooldown", 8.0)
					_earn_quest_gold(it, it.param("gold_per_champion_hit", 12.0))
			_:
				_on_damage_dealt_more(it, target)


## "razorwire": an enemy Voyager's basic attack landed on this champion.
## They take thorns damage and are wounded. Called before the attacker's
## lifesteal, so that heal is already cut.
func on_attacked_by(attacker) -> void:
	if attacker == null or not is_instance_valid(attacker) or not attacker.is_champion \
			or attacker.team == champ.team or not attacker.alive or not champ.alive:
		return
	var slow_it := find_effect("attacker_slow")
	if slow_it != null and attacker.has_method("add_timed_stats"):
		attacker.add_timed_stats("item_attacker_slow", {"attack_speed_pct": -slow_it.param("attack_speed_pct", 0.2)}, slow_it.param("duration", 2.0))
		Game.emit_fx("ability_hit", attacker, null, {"source": champ, "fx_key": "item:" + slow_it.id})
	var it := find_effect("razorwire")
	if it == null:
		return
	attacker.apply_wounds(it.param("heal_reduction", 0.4), it.param("duration", 3.0))
	var thorns: float = it.param("thorns", 10.0) + it.param("thorns_bonus_armor_ratio", 0.1) * bonus_armor()
	Game.emit_fx("ability_hit", attacker, null, {"source": champ, "fx_key": "item:razorwire_plating"})
	if thorns > 0.0:
		var was_source = Unit.pending_source
		Unit.pending_source = "reflect"
		attacker.take_damage_as(it, thorns, champ, Unit.DMG_KINETIC)
		Unit.pending_source = was_source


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
func on_damaged(source = null, taken := 0.0) -> void:
	_enter_combat()
	_since_damaged = 0.0
	if not champ.alive or champ.hp <= 0.0:
		return
	_on_damaged_more(source, taken)
	if taken > 0.0 and is_instance_valid(source) and source.team != champ.team:
		if source.is_champion:
			_stack_resists()
		if source.is_champion or source.is_pet:
			_start_shroud_heal()
	_check_grounding()
	passives_d.on_damaged(self, taken)
	if _last_stand_cooldown > 0.0:
		return
	var it := find_effect("last_stand")
	if it == null or champ.hp > champ.max_hp * it.param("hp_threshold", 0.3):
		return
	_last_stand_cooldown = it.param("cooldown", 60.0)
	var amount: float = it.param("shield", 150.0) + it.param("shield_per_level", 15.0) * champ.level
	champ.grant_shield(amount, it.param("duration", 3.0), champ)


## "shroud_heal" (Faraday Shroud): damage from an enemy Voyager heals
## `missing_pct` of your missing health (measured at the hit) over
## `duration` s. A new hit restarts the heal with the new amount.
var _shroud_rate := 0.0
var _shroud_left := 0.0


func _start_shroud_heal() -> void:
	var it := find_effect("shroud_heal")
	if it == null or not champ.alive:
		return
	var dur: float = maxf(0.1, it.param("duration", 5.0))
	_shroud_rate = it.param("missing_pct", 0.01) * maxf(0.0, champ.max_hp - champ.hp) / dur
	_shroud_left = dur


func _stop_shroud_heal() -> void:
	_shroud_left = 0.0
	_shroud_rate = 0.0


func _tick_shroud_heal(delta: float) -> void:
	if _shroud_left <= 0.0 or champ.puppet:
		return
	if not champ.alive or find_effect("shroud_heal") == null:
		_shroud_left = 0.0
		return
	var dt: float = minf(delta, _shroud_left)
	_shroud_left -= delta
	if _shroud_rate > 0.0:
		champ.heal(_shroud_rate * dt, null)


## "grounding" (Dielectric Scope): dropping below `hp_threshold` of max
## health gives a shield of `shield` + `shield_per_level` x level that
## absorbs only `damage_type` damage, for `duration` s, every `cooldown` s.
func _check_grounding() -> void:
	if _grounding_cooldown > 0.0:
		return
	var it := find_effect("grounding")
	if it == null or champ.hp > champ.max_hp * it.param("hp_threshold", 0.3):
		return
	_grounding_cooldown = it.param("cooldown", 60.0)
	var amount: float = it.param("shield", 100.0) + it.param("shield_per_level", 10.0) * champ.level
	# Shield locks and shielding cuts (Kessler, Umbra) apply as to any shield.
	var mult: float = champ.shield_gain_mult()
	if mult < 1.0:
		var prevented := amount * (1.0 - mult)
		amount -= prevented
		champ._note_cut(prevented, true)
		if amount <= 0.0:
			return
	_grounding_kind = _dtype(str(it.effect_params.get("damage_type", "energy")))
	_grounding_shield = amount
	_grounding_until = Game.match_time + it.param("duration", 3.0)
	_fx(champ, it)


## Damage `dmg` (after resists) of type `kind` landing on this champion,
## less what a "grounding" shield absorbs. Called before ordinary shields.
func absorb_typed(dmg: float, kind: int) -> float:
	if _grounding_shield <= 0.0 or kind != _grounding_kind or dmg <= 0.0:
		return dmg
	if Game.match_time >= _grounding_until:
		_grounding_shield = 0.0
		return dmg
	# Roche's Fracture Line deals double to shields, this one included.
	var ps = Unit.pending_source
	var mult := 2.0 if (ps is AbilityData and ps.shield_double) else 1.0
	var absorbed := minf(_grounding_shield, dmg * mult)
	_grounding_shield -= absorbed
	return dmg - absorbed / mult


## What is left of a "grounding" shield that blocks `kind` damage (0 if none).
func typed_shield(kind: int) -> float:
	if _grounding_shield <= 0.0 or kind != _grounding_kind or Game.match_time >= _grounding_until:
		return 0.0
	return _grounding_shield


## The champion died: item shields and damage cuts from this life end.
func on_death() -> void:
	passives_d.wind_until = 0.0
	_stop_shroud_heal()
	_grounding_shield = 0.0
	_dash_guard_until.clear()
	passives_b.guard_until = 0.0


## Any unit died. Enemy minions dying near the champion without its last hit
## pay the utility quest item, or once it is done, a little through the
## ward-slot item's `trickle_gold` (Relay Beacon).
func on_unit_died(u, killer) -> void:
	if not champ.alive or not u is Minion or u.team == champ.team:
		return
	if killer == champ:
		return
	var it := find_effect("utility_quest")
	if it == null:
		# After the quest: a ward-slot item with trickle_gold keeps paying a little.
		var w := ward_item()
		if w != null and w.param("trickle_gold", 0.0) > 0.0 \
				and Game.flat_dist(champ.global_position, u.global_position) <= w.param("trickle_radius", 12.0):
			Game.award_gold(champ, w.param("trickle_gold", 0.0), true, "item")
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
		return
	var amount := it.param("passive_gold", 0.0)
	var interval := it.param("passive_gold_interval", 10.0)
	if amount <= 0.0 or interval <= 0.0:
		return
	champ.accrue_passive_gold(delta * amount / interval, true)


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
	Game.award_gold(champ, amount, true, "item")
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
	Game.award_gold(champ, it.param("completion_gold", 0.0), false, "item")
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
		_item_damage(target, target.max_hp * it.param("brand_max_hp_ratio", 0.03), kind, it)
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
			_item_damage(target, _before_resist(target, amount, kind) * it.param("bonus_pct", 0.2), kind, it)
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
				_item_damage(target, _before_resist(target, amount, kind) * it.param("bonus_pct", 0.25), kind, it)


# ------------------------------------------------------- new item passives
# Item passives added with the item pool update (crit, on-hit, burns, auras,
# speed, support, tank and assassin items). Each reads its numbers from
# effect_params (see ItemData's effect list).

func _now() -> float:
	return Game.match_time


func _fx(target, it: ItemData) -> void:
	if target != null and is_instance_valid(target):
		Game.emit_fx("ability_hit", target, null, {"source": champ, "fx_key": "item:" + it.id})


## Every item holding `effect`, in slot order.
func find_effects(effect: String) -> Array:
	var out := []
	for it in slots:
		if it != null and it.effect == effect:
			out.append(it)
	if ward != null and ward.effect == effect:
		out.append(ward)
	return out


## Bonus damage from an item passive: it is not an attack or ability, so it
## sets no crit and no on-hit source while it lands.
func _item_damage(target, amount: float, kind: int, it: ItemData = null, reflected := false, item_dot := false) -> float:
	if amount <= 0.0 or target == null or not is_instance_valid(target) or not target.alive:
		return 0.0
	var was_source = Unit.pending_source
	var was_crit := Unit.pending_crit
	# Item burns bypass Parry without granting ability spell drain.
	Unit.pending_source = "reflect" if reflected else ("item_dot" if item_dot else null)
	Unit.pending_crit = Crits.NONE
	var dealt: float = target.take_damage_as(it if it != null else "Items", amount, champ, kind)
	Unit.pending_source = was_source
	Unit.pending_crit = was_crit
	return dealt


## `landed` damage of type `kind` (already past `target`'s resist) scaled
## back up to what it was before the resist, so a bonus of "N% of that hit"
## lands as N% of what landed instead of going through the resist twice.
func _before_resist(target, landed: float, kind: int) -> float:
	var through: float = champ.damage_after_resist(1.0, target, kind)
	return landed / through if through > 0.0 else landed


static func _dtype(name: String) -> int:
	return Unit.DMG_ENERGY if name == "energy" else (Unit.DMG_TRUE if name == "true" else Unit.DMG_KINETIC)


func base_attack_damage() -> float:
	if champ.data == null:
		return champ.attack_damage
	return champ.data.attack_damage + champ.data.ad_per_level * float(champ.level - 1)


func bonus_attack_damage() -> float:
	return maxf(0.0, champ.attack_damage - base_attack_damage())


func bonus_health() -> float:
	if champ.data == null:
		return 0.0
	return maxf(0.0, champ.max_hp - (champ.data.max_hp + champ.data.hp_per_level * float(champ.level - 1)))


func _enemy_champ(t) -> bool:
	return t != null and is_instance_valid(t) and t.alive and t.is_champion and t.team != champ.team


## True while an ability (not a basic attack or item passive) is landing.
static func ability_hit_now() -> bool:
	return Unit.pending_source is AbilityData


## The item effects that need an ability to land on an enemy Voyager.
func _on_damage_dealt_more(it: ItemData, target) -> void:
	if not ability_hit_now():
		return
	match it.effect:
		"cast_haste":
			champ.apply_haste(it.param("move_pct", 0.2), 0.0, it.param("duration", 1.5))
		"censer":
			target.censer_by = champ
			target.censer_until = _now() + it.param("duration", 3.0)
			target.censer_healed = []
			_fx(target, it)
		"double_tap":
			_double_tap(it, target)
		"immolate":
			if it.param("ability_bonus", 0.0) > 0.0 \
					and Game.flat_dist(champ.global_position, target.global_position) <= it.param("radius", 3.0) + target.radius:
				_item_damage(target, it.param("ability_bonus", 0.0), Unit.DMG_ENERGY, it)
		"burn":
			_apply_burns(target)


## Every burn item adds into one item burn on the target.
func _apply_burns(target) -> void:
	var dps := 0.0
	var dur := 0.0
	for b in find_effects("burn"):
		dps += b.param("damage", 0.0) + b.param("ap_ratio", 0.0) * champ.ability_power \
				+ b.param("max_hp_ratio", 0.0) * target.max_hp
		dur = maxf(dur, b.param("duration", 3.0))
	if dps > 0.0 and target.has_method("apply_item_burn"):
		var fresh: bool = target.item_burn_time <= 0.0
		target.apply_item_burn(dps, dur, champ)
		if fresh:
			_fx(target, find_effect("burn"))


## A basic attack of this champion landed on `target` for `amount`
## (Champion._on_attack_landed). `crit` is true for a critical hit.
func on_attack_landed(target, amount: float, crit: bool) -> void:
	ItemPassivesA.split_plating(self, target, amount, crit)
	if target == null or not is_instance_valid(target) or target.team == champ.team:
		return
	passives_c.attack(self, target, amount, crit)
	if target.is_ward:
		return
	var is_unit: bool = not target.is_champion and not target.is_structure
	for it in items():
		if not is_instance_valid(target) or not target.alive:
			return
		match it.effect:
			"minion_bonus":
				if is_unit and not target.is_monster and not target.is_pet:
					_item_damage(target, it.param("damage", 6.0), Unit.DMG_KINETIC, it)
			"on_hit":
				if not target.is_structure:
					_on_hit(it, target)
			"spin_up":
				if target.is_champion:
					_spin_up(it, target)
			"primer":
				if _primed_until > _now() and _primer_cooldown <= 0.0:
					_primed_until = 0.0
					_primer_cooldown = it.param("cooldown", 1.5)
					var dmg: float = it.param("base_ad_ratio", 0.0) * base_attack_damage() + it.param("damage", 0.0) \
							+ it.param("ap_ratio", 0.0) * champ.ability_power
					_item_damage(target, dmg, _dtype(it.param_str("damage_type", "kinetic")), it)
					_fx(target, it)
			"crit_haste":
				if crit:
					champ.add_timed_stats("item_crit_haste", {"move_speed": it.param("move_speed", 0.4)}, it.param("duration", 1.5))
			"crit_bounce":
				if crit:
					_crit_bounce(it, target, amount)
			"momentum":
				if _momentum >= 1.0 and _enemy_champ(target):
					_momentum = 0.0
					target.apply_slow(it.param("slow_pct", 0.5), it.param("slow_duration", 1.0))
					target.mark_cc(champ, it.param("slow_duration", 1.0), false)
					_item_damage(target, it.param("damage", 0.0) + it.param("damage_per_level", 0.0) * champ.level, Unit.DMG_KINETIC, it)
					_fx(target, it)
	# Harmonic Conduit's buff on this champion (given by an allied enchanter).
	if champ.conduit_until > _now() and not target.is_structure and is_instance_valid(target) and target.alive:
		_item_damage(target, champ.conduit_damage, Unit.DMG_ENERGY, Shop.get_item("harmonic_conduit"))


func _on_hit(it: ItemData, target) -> void:
	var dmg: float = it.param("damage", 0.0) + it.param("ap_ratio", 0.0) * champ.ability_power \
			+ it.param("base_ad_ratio", 0.0) * base_attack_damage() \
			+ it.param("self_max_hp_ratio", 0.0) * champ.max_hp \
			+ it.param("target_hp_ratio", 0.0) * target.hp
	dmg = maxf(dmg, it.param("min_damage", 0.0))
	if not target.is_champion and it.param("max_vs_units", 0.0) > 0.0:
		dmg = minf(dmg, it.param("max_vs_units", 0.0))
	_item_damage(target, dmg, _dtype(it.param_str("damage_type", "kinetic")), it)


func _spin_up(it: ItemData, target) -> void:
	var dur: float = it.param("duration", 3.0)
	var max_stacks := int(it.param("max_stacks", 6.0))
	if _spin_until < _now():
		_spin_stacks = 0
	_spin_stacks = mini(_spin_stacks + 1, max_stacks)
	_spin_until = _now() + dur
	champ.add_timed_stats("item_spin_up", {"attack_speed_pct": it.param("as_per_stack", 0.05) * _spin_stacks}, dur)
	if _spin_stacks >= max_stacks:
		_item_damage(target, it.param("max_damage", 20.0), Unit.DMG_KINETIC, it)
		_fx(target, it)


func _crit_bounce(it: ItemData, target, amount: float) -> void:
	var best = null
	var best_d: float = it.param("radius", 4.0)
	for e in Game.enemies_of(champ.team):
		if not is_instance_valid(e) or e == target or not e.alive or not e.is_proc_target() or not e.targetable:
			continue
		var d := Game.flat_dist(e.global_position, target.global_position)
		if d <= best_d:
			best = e
			best_d = d
	if best != null:
		_item_damage(best, amount * it.param("share", 0.4), champ.attack_damage_type, it)
		_fx(best, it)


func _opener(it: ItemData, target) -> void:
	if not _enemy_champ(target):
		return
	var id: int = target.get_instance_id()
	var last: float = float(_last_hit_on.get(id, -999.0))
	_last_hit_on[id] = _now()
	if _now() - last < it.param("reset_time", 4.0):
		return
	_item_damage(target, it.param("damage", 60.0) + it.param("bonus_ad_ratio", 0.2) * bonus_attack_damage(), Unit.DMG_KINETIC, it)
	_fx(target, it)


## A hit that deals no damage but still counts as its own ability for
## Nightfall Shard (Sharkbite's javelin recast reaching an impaled Voyager).
func note_ability_hit(target, key: String) -> void:
	var it := find_effect("double_tap")
	if it == null or not is_instance_valid(target) or not target.is_champion or target.team == champ.team:
		return
	# Only a hit that could land counts: not on the dead, the untargetable, a
	# target in stasis or one across an Airlock Outer Door.
	if not target.alive or not target.targetable or target.in_stasis() or AirlockKit.blocked(champ, target):
		return
	_double_tap(it, target, key)


func _double_tap(it: ItemData, target, key := "") -> void:
	if key == "":
		var a = Unit.pending_source
		if not (a is AbilityData):
			return
		key = a.key
	var id: int = target.get_instance_id()
	var prev: Array = _tap_last.get(id, [])
	_tap_last[id] = [key, _now()]
	if _double_tap_cooldown > 0.0 or prev.is_empty():
		return
	if str(prev[0]) == key or _now() - float(prev[1]) > it.param("window", 2.0):
		return
	_double_tap_cooldown = it.param("cooldown", 8.0)
	_item_damage(target, it.param("damage", 50.0) + it.param("ap_ratio", 0.25) * champ.ability_power, Unit.DMG_ENERGY, it)
	_fx(target, it)


## The champion cast an ability (Champion._fire).
func on_cast(_a: AbilityData) -> void:
	passives_d.on_cast(self, _a)
	var it := find_effect("primer")
	if it != null:
		_primed_until = _now() + it.param("window", 6.0)


## The champion healed or shielded allied champion `target` (not itself).
func on_support(target) -> void:
	if target == null or not is_instance_valid(target) or target == champ or not target.alive:
		return
	for it in items():
		match it.effect:
			"support_haste":
				target.apply_haste(it.param("move_pct", 0.15), 0.0, it.param("duration", 1.5))
			"conduit":
				var dur: float = it.param("duration", 3.0)
				target.add_timed_stats("item_conduit", {"attack_speed_pct": it.param("attack_speed_pct", 0.2)}, dur)
				target.conduit_until = _now() + dur
				target.conduit_damage = it.param("damage", 15.0) + it.param("ap_ratio", 0.1) * champ.ability_power
			"bond":
				if bonded != target:
					bonded = target
					_fx(target, it)
			"chime":
				if _chime_cooldown <= 0.0 and ability_hit_now():
					_chime_cooldown = it.param("cooldown", 2.0)
					var a: AbilityData = Unit.pending_source
					champ.mana = minf(champ.max_mana, champ.mana + a.mana_cost * it.param("mana_refund", 0.1))
					for k in champ.cooldowns:
						if k != "R" and k != a.key:
							champ.cooldowns[k] = maxf(0.0, champ.cooldowns[k] - it.param("cooldown_cut", 0.5))


## Heal/shield amount multiplier for `caster`'s items on ally `t` (Sanctum Lens).
static func ally_power_mult(caster, t) -> float:
	var inv = caster.get("inventory") if caster != null else null
	if inv == null or t == null or not is_instance_valid(t) or t == caster:
		return 1.0
	var mult := 1.0
	for it in inv.find_effects("low_hp_power"):
		if t.hp < t.max_hp * it.param("hp_threshold", 0.4):
			mult += it.param("bonus_pct", 0.2)
	return mult


## Healing past an ally's max health from this champion becomes a shield
## (Overflow Vessel). Called by Champion.heal on the target.
func on_overheal(target, excess: float) -> void:
	var it := find_effect("overflow")
	if it == null or excess <= 0.0 or target == champ:
		return
	var cap: float = it.param("cap", 150.0) + it.param("cap_ap_ratio", 0.2) * champ.ability_power
	target.grant_shield(minf(excess * it.param("share", 0.5), cap), it.param("duration", 3.0), champ)


## Damage multiplier for this champion's hits on `target` (execute, crit
## execute, burn amp). Read by Champion.outgoing_damage_mult.
func outgoing_mult(target) -> float:
	if target == null or not is_instance_valid(target) or not target.is_champion or target.team == champ.team:
		return 1.0
	var mult := 1.0
	for it in items():
		match it.effect:
			"execute":
				var frac: float = target.hp / maxf(1.0, target.max_hp)
				var full: float = it.param("full_at", 0.2)
				mult += it.param("max_bonus", 0.2) * clampf((1.0 - frac) / maxf(0.01, 1.0 - full), 0.0, 1.0)
			"crit_execute":
				if Unit.pending_crit == Crits.ATTACK and target.hp < target.max_hp * it.param("hp_threshold", 0.5):
					mult += it.param("bonus_pct", 0.15)
			"burn":
				if target.get("item_burn_source") == champ and target.item_burn_time > 0.0:
					mult += it.param("amp_pct", 0.0)
	return mult * passives_b.damage_mult(self)


## Lifesteal multiplier on a crit (Crimson Scope).
func crit_lifesteal_mult() -> float:
	var mult := 1.0
	for it in find_effects("crit_heal"):
		mult += it.param("bonus_pct", 0.3)
	return mult


func _on_damaged_more(source, amount: float) -> void:
	if source != null and is_instance_valid(source) and (source.is_champion or source.is_pet) and source.team != champ.team:
		_recent_hits.append([_now(), amount])
	var frac: float = champ.hp / maxf(1.0, champ.max_hp)
	var lf := find_effect("lifeline")
	if lf != null and _lifeline_cooldown <= 0.0 and frac < lf.param("hp_threshold", 0.3):
		_lifeline_cooldown = lf.param("cooldown", 60.0)
		var dur: float = lf.param("duration", 3.0)
		champ.apply_lifesteal_buff(lf.param("lifesteal", 0.2), dur, 0.0)
		champ.add_timed_stats("item_lifeline", {"move_speed": lf.param("move_speed", 0.4)}, dur)
		_fx(champ, lf)
	var bo := find_effect("bailout")
	if bo != null and _bailout_cooldown <= 0.0 and frac < bo.param("hp_threshold", 0.35):
		_bailout_cooldown = bo.param("cooldown", 45.0)
		champ.slow_time = 0.0
		champ.apply_haste(bo.param("move_pct", 0.6), 0.0, bo.param("duration", 1.0))
		_fx(champ, bo)
	var re := find_effect("reactive")
	if re != null and _reactive_cooldown <= 0.0:
		var window: float = re.param("window", 3.0)
		var total := 0.0
		for h in _recent_hits:
			if _now() - float(h[0]) <= window:
				total += float(h[1])
		if total >= re.param("threshold", 400.0):
			_reactive_cooldown = re.param("cooldown", 10.0)
			_recent_hits.clear()
			_reactive_pulse(re)


func _reactive_pulse(it: ItemData) -> void:
	AirlockKit.at_origin(champ.global_position, _pulse_from_owner.bind(it))


func _pulse_from_owner(it: ItemData) -> void:
	var dmg: float = it.param("damage", 60.0) + it.param("bonus_hp_ratio", 0.08) * bonus_health()
	var r: float = it.param("radius", 3.5)
	for e in Game.enemies_of(champ.team):
		if not is_instance_valid(e) or not e.alive or e.is_structure or e.is_ward:
			continue
		if AirlockKit.separated(champ.global_position, e.global_position) or Game.flat_dist(e.global_position, champ.global_position) > r + e.radius:
			continue
		_item_damage(e, dmg, Unit.DMG_ENERGY, it, true)
		if is_instance_valid(e) and e.alive:
			e.apply_slow(it.param("slow_pct", 0.3), it.param("slow_duration", 1.5))
			e.mark_cc(champ, it.param("slow_duration", 1.5), false)
	_fx(champ, it)


## The champion was stunned or rooted (Unyielding Core).
func on_hard_cc() -> void:
	var it := find_effect("unyielding")
	if it == null:
		return
	var r: float = it.param("resist", 15.0)
	champ.add_timed_stats("item_unyielding", {"armor": r, "energy_resist": r}, it.param("duration", 3.0))
	_fx(champ, it)


## This champion just slowed or stunned enemy `target` (Unit.mark_cc).
func on_cc_applied(target) -> void:
	var it := find_effect("slow_ground")
	if it == null or target == null or not is_instance_valid(target) or not target.alive or target.team == champ.team:
		return
	if target.is_structure or not target.is_slowed():
		return
	var id: int = target.get_instance_id()
	if float(_ground_ready.get(id, 0.0)) > _now():
		return
	_ground_ready[id] = _now() + it.param("cooldown", 6.0)
	target.apply_grounded(it.param("ground_duration", 0.5))
	_fx(target, it)


## Takedowns and assists on enemy Voyagers (Champion.on_takedown / on_assist).
func on_takedown() -> void:
	for it in items():
		match it.effect:
			"takedown_haste":
				champ.add_timed_stats("item_takedown_haste", {"move_speed": it.param("move_speed", 0.8)}, it.param("duration", 3.0))
				_fx(champ, it)
			"takedown_refund":
				for k in champ.abilities:
					if k == "R" or not champ.cooldowns.has(k) or champ.cooldowns[k] <= 0.0:
						continue
					champ.cooldowns[k] = maxf(0.0, champ.cooldowns[k] - champ.cooldown_after_haste(champ.abilities[k]) * it.param("share", 0.4))
				_fx(champ, it)


func _tick_new_passives(delta: float) -> void:
	_tick_shroud_heal(delta)
	_since_damaged += delta
	_primer_cooldown = maxf(0.0, _primer_cooldown - delta)
	_lifeline_cooldown = maxf(0.0, _lifeline_cooldown - delta)
	_bailout_cooldown = maxf(0.0, _bailout_cooldown - delta)
	_reactive_cooldown = maxf(0.0, _reactive_cooldown - delta)
	_chime_cooldown = maxf(0.0, _chime_cooldown - delta)
	_double_tap_cooldown = maxf(0.0, _double_tap_cooldown - delta)
	if not _recent_hits.is_empty() and _now() - float(_recent_hits[0][0]) > 6.0:
		_recent_hits.pop_front()
	if not champ.alive or champ.puppet:
		_last_pos = null
		return
	_tick_recovery(delta)
	_tick_momentum(delta)
	_tick_dash_guards()
	_aura_tick -= delta
	if _aura_tick <= 0.0:
		_aura_tick = 0.25
		_tick_auras()
	_immolate_tick -= delta
	if _immolate_tick <= 0.0:
		_immolate_tick = 0.5
		_tick_immolate(0.5)


func _tick_recovery(delta: float) -> void:
	var it := find_effect("recovery")
	if it == null or _since_damaged < it.param("delay", 6.0) or champ.hp >= champ.max_hp:
		return
	var pct: float = it.param("max_hp_pct", 0.02)
	# Doesn't stack with Drydock's Running Repairs: the higher one applies.
	var p = champ.data.passive if champ.data != null else null
	if p != null and p.effect == "repairs":
		pct = maxf(0.0, pct - float(p.get("regen_pct")))
	if pct > 0.0:
		champ.heal(champ.max_hp * pct * delta, null)


func _tick_momentum(delta: float) -> void:
	var it := find_effect("momentum")
	if it == null:
		_momentum = 0.0
		_last_pos = null
		# Sold or undone: drop the speed it gave. The bonus lives in a
		# one-hour timed stat, so leaving it kept the speed after the sale.
		if _momentum_shown >= 0.0 or champ.timed_stats.has("item_momentum"):
			_momentum_shown = -1.0
			if champ.timed_stats.erase("item_momentum"):
				champ.recalculate_stats()
		return
	var pos: Vector3 = champ.global_position
	var moving: bool = _last_pos != null and Game.flat_dist(pos, _last_pos) > 0.5 * delta
	_last_pos = pos
	var build: float = maxf(0.1, it.param("build_time", 3.0))
	_momentum = clampf(_momentum + (delta / build if moving else -delta), 0.0, 1.0)
	# Shown in steps of a tenth so the stats don't rebuild every frame.
	var shown := snappedf(_momentum, 0.1)
	if shown != _momentum_shown:
		_momentum_shown = shown
		champ.add_timed_stats("item_momentum", {"move_speed": it.param("max_move_speed", 0.6) * shown}, 3600.0)


## "dash_guard" (Slipguard Blade, Arcguard Blade): starting a dash or blink
## starts a short cut to one damage type, then a cooldown.
func _tick_dash_guards() -> void:
	if champ.last_dash_at <= _dash_seen:
		return
	_dash_seen = champ.last_dash_at
	var now := Game.match_time
	for it in find_effects("dash_guard"):
		if now < float(_dash_guard_ready.get(it.id, -1.0)):
			continue
		_dash_guard_until[it.id] = now + it.param("duration", 2.0)
		_dash_guard_ready[it.id] = now + it.param("cooldown", 12.0)
		_fx(champ, it)


## Damage of type `kind` (Unit.DMG_*) this champion takes is multiplied by
## this, before resists. "dash_guard" cuts its damage type while it holds.
func incoming_mult(kind: int) -> float:
	var mult := passives_b.guard_mult(self)
	if _dash_guard_until.is_empty():
		return mult
	var now := Game.match_time
	for it in find_effects("dash_guard"):
		if now < float(_dash_guard_until.get(it.id, -1.0)) \
				and kind == _dtype(str(it.effect_params.get("damage_type", "kinetic"))):
			mult *= 1.0 - it.param("reduction", 0.15)
	return mult


func _tick_auras() -> void:
	_tick_enemy_auras()
	for it in find_effects("aura"):
		var stats: Dictionary = it.effect_params.get("stats", {})
		for u in Game.units:
			if not is_instance_valid(u) or u == champ or not u.alive or not u.is_champion or u.team != champ.team:
				continue
			if not AirlockKit.separated(champ.global_position, u.global_position) and Game.flat_dist(u.global_position, champ.global_position) <= it.param("radius", 6.0):
				u.add_timed_stats("item_aura_" + it.id, stats, 0.5)
	var bond_it := find_effect("bond")
	if bond_it == null:
		bonded = null
	elif bonded != null and is_instance_valid(bonded) and bonded.alive \
			and not AirlockKit.separated(champ.global_position, bonded.global_position) and Game.flat_dist(bonded.global_position, champ.global_position) <= bond_it.param("radius", 8.0):
		bonded.add_timed_stats("item_bond", bond_it.effect_params.get("stats", {}), 0.5)


## "enemy_aura" (Rustbloom Plating, Staticbloom Mantle): enemy Voyagers
## within `radius` m get `stats` (negative resists) for 0.5 s, refreshed
## every tick. Every copy shares timed-stat `key`, so two auras of the same
## key don't stack, and a bigger strip already under that key (Codito's
## Cloak uses "item_energy_shred") is left alone until it runs out.
func _tick_enemy_auras() -> void:
	for it in find_effects("enemy_aura"):
		var stats: Dictionary = it.effect_params.get("stats", {})
		var key: String = str(it.effect_params.get("key", "item_enemy_aura_" + it.id))
		var strength := 0.0
		for v in stats.values():
			strength += absf(float(v))
		for u in Game.units:
			if not _enemy_champ(u) or not u.alive or not u.has_method("add_timed_stats"):
				continue
			if AirlockKit.separated(champ.global_position, u.global_position) or Game.flat_dist(u.global_position, champ.global_position) > it.param("radius", 4.0):
				continue
			var held = u.timed_stats.get(key)
			if held != null and float(held.get("until", 0.0)) > Game.match_time + 0.5:
				var had := 0.0
				for v in (held.get("stats", {}) as Dictionary).values():
					had += absf(float(v))
				if had > strength:
					continue
			u.add_timed_stats(key, stats, 0.5)


func _tick_immolate(step: float) -> void:
	if _out_of_combat > 4.0:
		return
	for it in find_effects("immolate"):
		var dps: float = it.param("damage", 10.0) + it.param("ap_ratio", 0.0) * champ.ability_power \
				+ it.param("bonus_hp_ratio", 0.0) * bonus_health()
		var r: float = it.param("radius", 3.5)
		var healed := 0.0
		var any := false
		for e in Game.enemies_of(champ.team):
			if not is_instance_valid(e) or not e.alive or e.is_structure or e.is_ward or not e.targetable:
				continue
			if Game.flat_dist(e.global_position, champ.global_position) > r + e.radius:
				continue
			var amt := dps * step
			if not e.is_champion:
				amt *= it.param("unit_mult", 1.0)
			var was_source = Unit.pending_source
			Unit.pending_source = "dot"
			var dealt: float = e.take_damage_as(it, amt, champ, Unit.DMG_ENERGY)
			Unit.pending_source = was_source
			any = true
			if e.is_champion:
				healed += dealt
		if healed > 0.0 and it.param("heal_share", 0.0) > 0.0:
			champ.heal(healed * it.param("heal_share", 0.0), champ)
		if any:
			_fx(champ, it)
