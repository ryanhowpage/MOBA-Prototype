class_name NetChampion
extends Champion
## The player's own champion in an online match. It is a puppet (the server
## runs the real one), but PlayerController, the HUD, the shop and the talent
## picker talk to it exactly as they do offline: every order_* call is sent to
## the server instead of changing anything here. The answer shows up in the
## next snapshots, which net/client_world.gd copies onto this node.
##
## Holding right-click calls order_move every frame; moves are sent at most
## MOVE_SEND_RATE times a second (the newest point wins) so the server's order
## limit is never used up by steering.

const MOVE_SEND_RATE := 10.0

var net: DedicatedServer = null
## Base teleport (T, 5v5), from the server's private state: why it can't
## start now ("" if it can) and the destinations ({"pos", "label"}) to light
## on the minimap while picking.
var teleport_why := "Base teleport is only on the 5v5 map"
var teleport_dests: Array = []
var _pending_move = null    ## Vector3 waiting to be sent, or null.
var _move_wait := 0.0


func _process(delta: float) -> void:
	super._process(delta)
	_move_wait = maxf(0.0, _move_wait - delta)
	if _pending_move != null and _move_wait <= 0.0:
		_flush_move()
	# Drop a local attack intent once the target is gone, so holding
	# right-click steers again.
	if attack_target != null and (not is_instance_valid(attack_target) or not attack_target.alive):
		attack_target = null


func _flush_move() -> void:
	net.send_move(_pending_move)
	_pending_move = null
	_move_wait = 1.0 / MOVE_SEND_RATE


func order_move(p: Vector3) -> void:
	if not alive:
		return
	attack_target = null
	_pending_move = Game.clamp_to_map(p)
	if _move_wait <= 0.0:
		_flush_move()


func order_attack(t) -> void:
	if not alive or t == null or not t.has_meta("net_id"):
		return
	_pending_move = null
	attack_target = t
	net.send_attack(t.get_meta("net_id"))


func stop() -> void:
	_pending_move = null
	attack_target = null
	if net != null:
		net.send_stop()


func cast(key: String, target_point: Vector3) -> bool:
	if not can_cast(key):
		return false
	net.send_cast(key, target_point)
	return true


func use_active(index: int, target_point: Vector3) -> bool:
	if not can_use_active(index):
		return false
	net.send_use_active(index, target_point)
	return true


## D / F: the server checks again and answers with a notice if it did nothing.
func use_spell(index: int, target_point: Vector3) -> bool:
	last_spell_error = why_cannot_spell(index)
	if last_spell_error != "":
		return false
	net.send_use_spell(index, target_point)
	return true


func order_level_ability(key: String) -> bool:
	if not can_level_ability(key):
		return false
	net.send_level_ability(key)
	return true


func order_pick_talent(index: int) -> bool:
	if pending_talent_tier() == null:
		return false
	net.send_pick_talent(index)
	return true


func order_stat_point(index: int) -> bool:
	if not can_buy_stat_point(index):
		return false
	net.send_stat_point(index)
	return true


func order_buy(item_id: String) -> bool:
	var item := Shop.get_item(item_id)
	if item == null or not Shop.can_buy(self, item):
		return false
	net.send_buy(item_id)
	return true


func order_sell(slot: int) -> bool:
	if not Shop.can_sell(self, slot):
		return false
	net.send_sell(slot)
	return true


func order_undo() -> bool:
	if not Shop.can_undo(self):
		return false
	net.send_undo()
	return true


func order_swap_slots(a: int, b: int) -> bool:
	if inventory == null or a == b or a < 0 or b < 0 or a >= Inventory.ITEM_SLOTS or b >= Inventory.ITEM_SLOTS:
		return false
	if inventory.get_slot(a) == null and inventory.get_slot(b) == null:
		return false
	net.send_swap_slots(a, b)
	return true


func order_use_consumable(item_id: String) -> bool:
	var it := Shop.get_item(item_id)
	if it == null or inventory == null or inventory.why_cannot_use(it) != "":
		return false
	net.send_use_consumable(item_id)
	Game.emit_fx("consumable_use", self, null, {"item": it})
	return true


func order_place_ward(p: Vector3) -> bool:
	if not alive or inventory == null or inventory.ward_item() == null or inventory.ward_charges <= 0:
		return false
	net.send_place_ward(p)
	return true


func start_recall() -> void:
	if alive and not is_recalling():
		net.send_recall()


## T then a click (5v5): base teleport to the destination nearest `p`. The
## server checks it and answers with a notice if it didn't start.
func order_base_teleport(p: Vector3) -> void:
	if alive:
		net.send_base_teleport(p)


## G (5v5): recapture a ruin or pick up the salvage. The server checks range
## and gold and answers with a notice if it didn't work.
func order_interact() -> void:
	if alive:
		net.send_interact()
