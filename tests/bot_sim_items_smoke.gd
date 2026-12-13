extends Node

func _ready() -> void:
	var sim := preload("res://tests/bot_sim.gd").new()
	var c := Champion.new()
	c.apply_data(preload("res://data/payload.tres"), Game.TEAM_BLUE)
	Game.units.append(c)
	sim._items_path = "test"
	sim._watch_inventory(c)
	sim._sample_items()
	var items := Shop.items_by_tier("component")
	# A later purchase reuses an earlier slot before the next sample.
	c.inventory.slots[1] = items[0]
	c.inventory_changed.emit(c)
	c.inventory.slots[0] = items[1]
	c.inventory_changed.emit(c)
	var buys: Array = sim._inventories()[c.team][0].buys
	var ordered: bool = buys.size() == 2 and buys[0][1] == items[0].id and buys[1][1] == items[1].id
	c.inventory.slots[2] = items[2]
	sim._sample_items()
	sim._sample_items()
	var flushed: bool = buys.size() == 3 and buys.back()[1] == items[2].id and sim._item_events.size() == 3
	print("Ordered purchases: ", ordered, " Final reconciliation: ", flushed)
	Game.units.erase(c)
	c.free()
	sim.free()
	get_tree().quit(0 if ordered and flushed else 1)
