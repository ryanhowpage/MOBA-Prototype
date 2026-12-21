extends Node
## Headless test for tenacity. Run:
##   godot --headless --path . res://tests/tenacity_smoke.tscn
## 1. Only Armored Thrusters and Insulated Thrusters carry tenacity.
## 2. Holding one shortens stuns, slows and silences by that share.
## 3. Without boots, crowd control lasts its full time.
## Exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 1
	get_tree().change_scene_to_file("res://main.tscn")
	for i in 5:
		await get_tree().process_frame
	# Check base stats and kit effects without Reactor bonuses.
	for u in Game.units:
		if u is Champion:
			u.reactor_page = {}
			u.recalculate_stats()
	_run()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _run() -> void:
	print("== Which items have tenacity")
	var with_ten := []
	for it in Shop.all_items():
		if it.tenacity > 0.0:
			with_ten.append(it.id)
	with_ten.sort()
	_check(with_ten == ["insulated_greaves", "plated_greaves", "unyielding_core"], "only Armored and Insulated Thrusters and Unyielding Core have tenacity (%s)" % [with_ten])
	_check(Shop.get_item("plated_greaves").stat_text().contains("tenacity"), "the stat line shows tenacity")

	print("\n== Crowd control on the player")
	var me = Game.player
	var inv: Inventory = me.inventory
	for i in Inventory.ITEM_SLOTS:
		inv.slots[i] = null
	me.recalculate_stats()
	_check(me.tenacity == 0.0, "no tenacity without boots")
	me.apply_stun(2.0)
	_check(is_equal_approx(me.stun_time, 2.0), "a 2 s stun lasts 2 s without boots (%.2f)" % me.stun_time)
	me.stun_time = 0.0

	var boots := Shop.get_item("plated_greaves")
	inv.slots[0] = boots
	me.recalculate_stats()
	var ten: float = boots.tenacity
	_check(is_equal_approx(me.tenacity, ten), "Armored Thrusters give %d%% tenacity" % roundi(ten * 100.0))
	me.apply_stun(2.0)
	_check(is_equal_approx(me.stun_time, 2.0 * (1.0 - ten)), "stun shortened to %.2f s" % me.stun_time)
	me.stun_time = 0.0
	me.apply_slow(0.5, 2.0)
	_check(is_equal_approx(me.slow_time, 2.0 * (1.0 - ten)) and is_equal_approx(me.slow_pct, 0.5), "slow keeps its strength, lasts %.2f s" % me.slow_time)
	me.slow_time = 0.0
	me.slow_pct = 0.0
	me.apply_silence(2.0)
	_check(is_equal_approx(me.silence_time, 2.0 * (1.0 - ten)), "silence shortened to %.2f s" % me.silence_time)
	me.silence_time = 0.0

	inv.slots[0] = null
	me.recalculate_stats()
	_check(me.tenacity == 0.0, "selling the boots removes tenacity")
	_check(Champion.MAX_TENACITY < 1.0, "tenacity is capped below 100%")
