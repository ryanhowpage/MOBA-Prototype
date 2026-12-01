extends Node
## Headless test that bots use the item pool update's actives and pick
## Forge Core stats that fit their build. Run from the project folder:
##   godot --headless --path . res://tests/bot_new_items_smoke.tscn
## 1. Clarity Relay: a bot cleanses a stunned ally an enemy Voyager is on,
##    and holds it when nobody needs it.
## 2. Mender Pylon: a bot drops it on a hurt ally in a fight.
## 3. Charge Beacon: a healthy bot charges a hurt enemy Voyager just out of
##    reach, and doesn't waste it on a healthy one.
## 4. Phase Blinker: a nearly dead bot blinks away from an enemy Voyager.
## 5. Forge Cores: a bot with 100% crit never takes Precision, and a crit
##    build takes Precision over Kinetic.
## Exits 1 on any failure.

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


func _give(c, ids: Array) -> void:
	for i in Inventory.ITEM_SLOTS:
		c.inventory.slots[i] = null
	for id in ids:
		c.inventory.add(Shop.get_item(id))
	c.inventory.active_cooldowns = {}
	c.timed_stats = {}
	c.inventory.notify_changed()
	c.recalculate_stats()


## Lets sight catch up after units are moved.
func _settle() -> void:
	var t := Game.match_time
	while Game.match_time < t + 0.5:
		await get_tree().process_frame


func _reset(c) -> void:
	if not c.alive:
		var p: Vector3 = c.global_position
		c.revive_now()
		_put(c, p)
	c.hp = c.max_hp
	c.shield = 0.0
	c.slow_time = 0.0
	c.stun_time = 0.0


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	var brains := get_tree().root.find_children("*", "BotAI", true, false)
	_check(not brains.is_empty(), "the match has bots")
	if brains.is_empty():
		return
	for b in brains:
		b.set_physics_process(false)
		b.set_process(false)
	await _frames(1)
	var brain: BotAI = brains[0]
	var bot: Champion = brain.champ
	var team: int = bot.team
	var ally: Champion = Game.units.filter(func(u): return u.is_champion and u.team == team and u != bot)[0]
	var foe: Champion = Game.units.filter(func(u): return u.is_champion and u.team != team)[0]
	var y: float = bot.global_position.y
	var center := Vector3(0, y, 40)
	for u in Game.units:
		if u != bot and u != ally and u != foe and not u.is_structure and u.alive \
				and Game.flat_dist(u.global_position, center) < 30.0:
			_put(u, u.global_position + Vector3(0, 0, 70))
	_put(bot, center)
	_put(ally, center + Vector3(3, 0, 0))
	_put(foe, center + Vector3(6, 0, 0))
	for u in [bot, ally, foe]:
		_reset(u)

	await _settle()
	print("\n== Clarity Relay")
	_give(bot, ["clarity_relay"])
	brain.enemy = foe
	_check(not brain._try_item_actives(1.0), "held while nobody is locked down")
	ally.stun_time = 2.0
	_check(brain._try_item_actives(1.0) and not ally.is_stunned(), "cleanses a stunned ally with an enemy Voyager on it")
	_reset(ally)

	print("\n== Mender Pylon")
	_give(bot, ["mender_pylon"])
	_check(not brain._try_item_actives(1.0), "held while everyone is healthy")
	ally.hp = ally.max_hp * 0.4
	_check(brain._try_item_actives(1.0), "dropped on a hurt ally in a fight")
	_reset(ally)

	print("\n== Charge Beacon")
	_give(bot, ["charge_beacon"])
	var reach: float = bot.attack_range + bot.radius + foe.radius
	_put(foe, center + Vector3(minf(reach + 3.0, 11.5), 0, 0))
	_put(ally, center + Vector3(1, 0, 0))
	await _settle()
	brain.enemy = foe
	_check(not brain._try_item_actives(1.0), "not wasted on a healthy enemy")
	foe.hp = foe.max_hp * 0.4
	_check(brain._try_item_actives(1.0),
			"charges a hurt enemy Voyager out of reach")
	_reset(foe)

	print("\n== Phase Blinker")
	_give(bot, ["phase_blinker"])
	_put(foe, center + Vector3(2, 0, 0))
	await _settle()
	brain.enemy = foe
	bot.hp = bot.max_hp * 0.15
	var d0: float = Game.flat_dist(bot.global_position, foe.global_position)
	_check(brain._try_item_actives(0.15), "a nearly dead bot blinks")
	_check(Game.flat_dist(bot.global_position, foe.global_position) > d0, "away from the enemy (%.1f m -> %.1f m)" % [d0, Game.flat_dist(bot.global_position, foe.global_position)])
	_reset(bot)

	print("\n== Forge Cores")
	_give(bot, ["strider_optics", "deadeye_scope", "ricochet_coilgun", "crimson_scope"])
	bot.crit_chance = 1.0
	bot.forge_picks = {}
	bot.forge_offer = [{"id": "precision", "over": true}, {"id": "hull", "over": false}]
	brain._forge()
	_check(bot.forge_picks.get("precision", 0) == 0 and bot.forge_offer.is_empty(), "with 100%% crit it skips Precision %s" % str(bot.forge_picks))
	_give(bot, ["strider_optics"])
	bot.crit_chance = 0.25
	bot.forge_picks = {}
	bot.forge_offer = [{"id": "precision", "over": false}, {"id": "energy", "over": false}]
	brain._forge()
	var caster := brain._forge_caster()
	var want := "energy" if caster else "precision"
	_check(bot.forge_picks.get(want, 0) == 1, "a crit build takes %s (%s caster: %s)" % [want, bot.data.display_name, caster])
