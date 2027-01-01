extends Node
## Talent points are stored: an ability rank never takes the point of an open
## talent, several talents wait side by side, and a talent is taken only when
## the player picks it. Online, a fast second press can't take the next one.
## Run: godot --headless --path . res://tests/talent_points_smoke.tscn

var _failures := 0


## Stands in for the connection: counts what a client sends.
class FakeNet extends DedicatedServer:
	var sent := 0
	func send_pick_talent(_i: int) -> void: sent += 1


func _ready() -> void:
	_run()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _to_level(c, lv: int) -> void:
	while c.level < lv:
		c._level_up()


func _learn_all(c) -> void:
	for _i in 30:
		for k in c.ability_order:
			c.order_level_ability(k)


func _ranks(c) -> int:
	var n := 0
	for k in c.ability_order:
		n += c.ability_rank(k)
	return n


func _run() -> void:
	var data: ChampionData = load("res://data/vesper.tres")
	var c := Champion.new()
	c.apply_data(data, 0)
	add_child(c)
	c.set_process(false)
	_to_level(c, 9)
	_learn_all(c)
	_check(_ranks(c) == 9 and c.skill_points == 0, "nine points go into nine ranks")
	_to_level(c, 10)
	_check(c.ability_points() == 0 and ["Q", "W", "E", "R"].all(func(k) -> bool: return not c.order_level_ability(k)),
		"at level 10 no ability can take the talent's point")
	_check(c.skill_points == 1 and c.pending_talent_tier() != null and c.talent_picks.is_empty(), "the point waits and nothing is picked")
	_to_level(c, 16)
	_check(c.ability_points() == 5 and c.open_talent_count() == 2, "two talents are stored beside five ability points")
	_learn_all(c)
	_check(c.skill_points >= 2 and c.pending_talent_tier().level == 10 and not c.has_leftover_point(), "after every rank both talent points are left")
	_check(c.order_pick_talent(1) and c.talent_picks == {10: 1} and c.pending_talent_tier().level == 15, "the level 10 talent first, then level 15")
	_check(c.order_pick_talent(0) and c.pending_talent_tier() == null and c.talent_picks == {10: 1, 15: 0}, "both stored talents are taken")
	_to_level(c, 25)
	for _i in 4:
		c.order_pick_talent(0)
	_learn_all(c)
	_check(c.talent_picks.size() == 4 and _ranks(c) == 15 and c.skill_points == 6 and c.has_leftover_point(), "level 25: 15 ranks, 4 talents, 6 stat points")

	var me := NetChampion.new()
	me.apply_data(data, 0)
	add_child(me)
	me.set_process(false)
	var net := FakeNet.new()
	me.net = net
	me.level = 15
	me.skill_points = 2
	_check(me.order_pick_talent(0) and not me.order_pick_talent(0) and net.sent == 1, "online, a second press before the answer is not sent")
	me.talent_picks = {10: 0}
	me.skill_points = 1
	_check(me.order_pick_talent(1) and net.sent == 2, "after the answer the next talent can be picked")
	me.net = null
	net.free()
	print("RESULT: %s" % ("PASS" if _failures == 0 else "%d FAILED" % _failures))
	get_tree().quit(mini(_failures, 1))
