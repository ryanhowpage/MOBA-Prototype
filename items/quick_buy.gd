class_name QuickBuy
extends RefCounted
## The player's quick-buy queue: up to MAX_PINS items pinned in the shop.
## Whenever the player can shop (at their own fountain or while dead), it
## buys toward the first pinned item with the gold they have: the item itself
## if affordable, else its missing components (Shop.next_step_toward). When
## nothing more toward that item is affordable it stops and saves up, so
## gold is never spent on a later pin first. Finished pins drop off.
##
## Purely a client helper: every purchase goes through champ.order_buy, the
## same order the shop's Buy button sends, so the server validates it online
## and nothing new crosses the network.
##
## One buy is in flight at a time: online the inventory and gold only change
## with the next snapshot, so it waits for inventory_changed (or
## PENDING_TIMEOUT) before working out the next step.
##
## After a manual sell or Undo it pauses until the player leaves the fountain
## (or respawns), so it never buys back what the player just sold or undid.

const MAX_PINS := 3
## Seconds between automatic buys. Online the inventory only updates with the
## next snapshot, so buys are spaced out instead of fired every frame.
const BUY_INTERVAL := 0.4
## Longest wait for the inventory to change after a buy before trying again.
const PENDING_TIMEOUT := 2.0

signal changed

var champ = null
## Pinned item ids, in buy order.
var pins: Array[String] = []
var _wait := 0.0
var _paused := false
var _could_shop := false
## Seconds left waiting for the last buy to show in the inventory (0: none).
var _pending := 0.0


func _init(c = null) -> void:
	champ = c
	if champ != null and champ.has_signal("inventory_changed"):
		champ.inventory_changed.connect(func(_c) -> void: _pending = 0.0)


## True if `item` can be pinned at all (consumables, Forge Cores and
## ward-slot items can't).
static func pinnable(item: ItemData) -> bool:
	return item != null and item.purchasable and not item.is_consumable() \
			and item.effect != "forge_core" and not item.ward_slot


func has(id: String) -> bool:
	return pins.has(id)


func is_full() -> bool:
	return pins.size() >= MAX_PINS


## Adds `item` to the end of the queue. Returns false if it can't be pinned,
## is already pinned or the queue is full.
func pin(item: ItemData) -> bool:
	if not pinnable(item) or has(item.id) or is_full():
		return false
	if is_instance_valid(champ) and champ.inventory != null and champ.inventory.has_item(item.id):
		return false
	pins.append(item.id)
	_wait = 0.0
	changed.emit()
	return true


func unpin(id: String) -> void:
	if pins.has(id):
		pins.erase(id)
		changed.emit()


## Pins `item`, or unpins it if it is pinned. Returns true if it is pinned now.
func toggle(item: ItemData) -> bool:
	if item != null and has(item.id):
		unpin(item.id)
		return false
	return pin(item)


## Stops automatic buys until the player next leaves the shop (a manual sell
## or Undo calls this).
func pause_visit() -> void:
	_paused = true


func paused() -> bool:
	return _paused


## The pinned items, first to buy first.
func items() -> Array:
	var out := []
	for id in pins:
		var it := Shop.get_item(id)
		if it != null:
			out.append(it)
	return out


## The item that would be bought right now for the first pin that can still
## be worked on, or null (nothing pinned, or saving up).
func next_step() -> ItemData:
	var target := active_target()
	return Shop.next_step_toward(champ, target) if target != null else null


## Call every frame. Drops finished pins and, while the player can shop,
## buys one step at a time.
func tick(delta: float) -> void:
	if champ == null or not is_instance_valid(champ) or champ.inventory == null:
		return
	_drop_finished()
	var can_shop: bool = champ.can_shop()
	if can_shop != _could_shop:
		_could_shop = can_shop
		if not can_shop:
			_paused = false
	_wait = maxf(0.0, _wait - delta)
	_pending = maxf(0.0, _pending - delta)
	if not can_shop or _paused or _wait > 0.0 or _pending > 0.0 or pins.is_empty():
		return
	var step := next_step()
	if step == null:
		return
	_wait = BUY_INTERVAL
	# Set first: inventory_changed clears it, during order_buy offline and
	# with the next snapshot online.
	_pending = PENDING_TIMEOUT
	if not champ.order_buy(step.id):
		_pending = 0.0


## The pin being bought toward: the first one with a step to buy now. A pin
## that only lacks gold stops the search (save up for it rather than spend on
## a later pin); one blocked for another reason (unique group, active cap, no
## free slot) is skipped. Null if nothing is pinned or it is saving up.
func active_target() -> ItemData:
	if champ == null or not is_instance_valid(champ) or champ.inventory == null:
		return null
	for id in pins:
		var it := Shop.get_item(id)
		if it == null:
			continue
		if Shop.group_conflict(champ.inventory, it) or Shop.active_limit_reached(champ.inventory, it):
			continue
		if Shop.next_step_toward(champ, it) != null:
			return it
		# Save up only when gold is all that's missing; a full inventory
		# (checked before gold) or another block moves on to the next pin.
		if Shop.why_cannot_buy(champ, it) == "Not enough gold":
			return null
	return null


func _drop_finished() -> void:
	var before := pins.size()
	var finished := {}
	for id in pins:
		if champ.inventory.has_item(id) or Shop.get_item(id) == null:
			_mark_finished(id, finished)
	for id in finished:
		pins.erase(id)
	if pins.size() != before:
		changed.emit()


## Buying a finished pin also satisfies any pins in its recipe tree.
func _mark_finished(id: String, finished: Dictionary) -> void:
	if finished.has(id):
		return
	finished[id] = true
	var item := Shop.get_item(id)
	if item != null:
		for component in item.recipe:
			_mark_finished(component, finished)
