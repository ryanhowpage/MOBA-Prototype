extends Node
## Headless test for the NRG fighter items (Galvanic Shard, Surge Bracer,
## Snare Dynamo). Run from the project folder:
##   godot --headless --path . res://tests/nrg_fighter_items_smoke.tscn
## 1. Each item loads with an icon, its stats, a price that covers its recipe,
##    and sits in the shop's Ability tab.
## 2. Galvanic Shard builds into both completed items.
## 3. Snare Dynamo's Drag Field: energy damage to an enemy Voyager slows them
##    and speeds you up, kinetic damage does not, and it waits out its cooldown.
## Exits 1 on any failure.

const IDS := {
	"galvanic_shard": {"cost": 850, "ability_power": 20.0, "max_hp": 175.0},
	"surge_bracer": {"cost": 1500, "ability_power": 35.0, "max_hp": 150.0, "armor": 30.0},
	"snare_dynamo": {"cost": 1650, "ability_power": 45.0, "max_hp": 250.0, "ability_haste": 10.0},
}

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	await _run()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _put(c, p: Vector3) -> void:
	c.global_position = p
	c._last_pos = p
	c.stop()


func _hit(c, t, kind: int) -> void:
	Unit.pending_source = "attack"
	t.take_damage(60.0, c, kind)
	Unit.pending_source = null


func _run() -> void:
	print("\n== Data")
	for id in IDS:
		var it := Shop.get_item(id)
		if it == null:
			_check(false, "%s loads" % id)
			continue
		var want: Dictionary = IDS[id]
		var parts := 0
		for r in it.recipe:
			var p := Shop.get_item(r)
			parts += p.cost if p != null else 999999
		var stats_ok := true
		for f in want:
			if f != "cost" and not is_equal_approx(it.stat(f), want[f]):
				stats_ok = false
		_check(it.icon != null and it.cost == want["cost"] and it.cost >= parts and stats_ok and it.purchasable,
				"%s: icon, %d g covers its parts (%d g), %s" % [it.display_name, it.cost, parts, it.stat_text()])
		_check(Shop.category_of(it) == "ability", "%s is in the Ability tab" % it.display_name)
	var into := Shop.builds_into("galvanic_shard").map(func(x): return x.id)
	_check(into.has("surge_bracer") and into.has("snare_dynamo"), "Galvanic Shard builds into Surge Bracer and Snare Dynamo")

	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	await _frames(1)
	var me: Champion = Game.player
	var foe: Champion = Game.units.filter(func(u): return u.is_champion and u.team != me.team)[0]
	var center := Vector3(0, me.global_position.y, 40)
	_put(me, center)
	_put(foe, center + Vector3(-2, 0, 0))
	for i in Inventory.ITEM_SLOTS:
		me.inventory.slots[i] = null
	me.inventory.add(Shop.get_item("snare_dynamo"))
	me.inventory.notify_changed()
	me.timed_stats = {}

	print("\n== Drag Field")
	foe.slow_time = 0.0
	_hit(me, foe, Unit.DMG_KINETIC)
	_check(foe.slow_time <= 0.0 and not me.timed_stats.has("item_drag_field"), "kinetic damage doesn't trigger Drag Field")
	foe.hp = foe.max_hp
	_hit(me, foe, Unit.DMG_ENERGY)
	_check(foe.slow_time > 1.0, "energy damage slows the enemy Voyager (%.1f s)" % foe.slow_time)
	_check(me.timed_stats.has("item_drag_field"), "and speeds you up")
	foe.slow_time = 0.0
	foe.hp = foe.max_hp
	_hit(me, foe, Unit.DMG_ENERGY)
	_check(foe.slow_time <= 0.0, "it waits out its 4 s cooldown")
	await get_tree().create_timer(4.2).timeout
	foe.hp = foe.max_hp
	_hit(me, foe, Unit.DMG_ENERGY)
	_check(foe.slow_time > 1.0, "and slows again after the cooldown")
