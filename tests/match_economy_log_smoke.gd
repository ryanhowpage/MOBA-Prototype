extends Node
## MatchEconomyLog: buy times, gold by minute and the person flag reach result rows.

func _ready() -> void:
	var log := MatchEconomyLog.new()
	var c := Champion.new()
	c.apply_data(preload("res://data/payload.tres"), Game.TEAM_BLUE)
	c.set_meta("net_id", 7)
	Game.units.append(c)
	var items := Shop.items_by_tier("completed")
	log.tick(Game.units, 0.0)
	c.inventory.slots[0] = items[0]
	c.stats.gold_earned = 900.0
	log.tick(Game.units, 61.2)
	log.tick(Game.units, 61.5)  # inside the sample interval: ignored
	c.inventory.slots[1] = items[1]
	c.set_meta("human_peer", 3)
	c.stats.gold_earned = 1600.0
	log.tick(Game.units, 125.0)
	var rows := [{"id": 7}, {"id": 99}]
	log.annotate(rows, Game.units)
	var r: Dictionary = rows[0]
	var buys_ok: bool = r.buys.size() == 2 and r.buys[0] == [61.0, items[0].id] and r.buys[1] == [125.0, items[1].id]
	var gold_ok: bool = r.gold_by_minute == [900, 1600]
	var person_ok: bool = r.played_by_person == true and not rows[1].has("buys")
	# A new match (time goes back) starts a clean record.
	log.tick(Game.units, 0.0)
	var rows2 := [{"id": 7}]
	log.annotate(rows2, Game.units)
	var reset_ok: bool = rows2[0].buys.size() == 2 and rows2[0].gold_by_minute.is_empty()
	print("Buys: ", buys_ok, " Gold: ", gold_ok, " Person: ", person_ok, " Reset: ", reset_ok)
	Game.units.erase(c)
	c.free()
	get_tree().quit(0 if buys_ok and gold_ok and person_ok and reset_ok else 1)
