extends Node3D

var corvid: Champion
var ally: Champion
var failures := 0


func _champion(id: String, team: int) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/" + id + ".tres"), team)
	add_child(c)
	return c


func _minion() -> Minion:
	var m := Minion.new()
	m.configure("melee", Game.TEAM_RED)
	add_child(m)
	return m


func _case(label: String, target: Unit, delay: float, killer: Champion, refund: bool) -> void:
	corvid.mana = corvid.max_mana
	corvid.cooldowns.E = 0.0
	target.global_position = corvid.global_position + Vector3.RIGHT * 2.0
	corvid.note_flock_hit(target)
	if delay == 0.0:
		target.hp = 1.0
	var full := corvid.cooldown_after_haste(corvid.abilities.E)
	var ok := corvid.cast("E", target.global_position)
	if delay > 0.0:
		ok = ok and target.alive and is_equal_approx(corvid.cooldowns.E, full)
		Game.match_time += delay
		target.take_damage(target.max_hp * 10.0, killer)
	var expected: float = full * (1.0 - corvid.abilities.E.refund_on_kill) if refund else full
	ok = ok and not target.alive and is_equal_approx(corvid.cooldowns.E, expected)
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func _ready() -> void:
	Game.reset()
	Game.world = self
	Game.presentation = false
	corvid = _champion("corvid", Game.TEAM_BLUE)
	ally = _champion("coil", Game.TEAM_BLUE)
	corvid.order_level_ability("E")
	corvid.inventory.add(Shop.get_item("chrono_charm"))
	corvid.recalculate_stats()
	_case("Reform kills a Voyager", _champion("glass", Game.TEAM_RED), 0.0, corvid, true)
	_case("Reform kills a lane minion", _minion(), 0.0, corvid, true)
	var monster := Monster.new()
	monster.configure(load("res://data/map/minor_camp.tres"), false)
	add_child(monster)
	_case("Reform kills a jungle monster", monster, 0.0, corvid, true)
	_case("Corvid kills the target after 1 s", _minion(), 1.0, corvid, true)
	_case("An ally kills the target after 1 s", _minion(), 1.0, ally, false)
	_case("Corvid kills the target after the window", _minion(), 3.1, corvid, false)
	get_tree().quit(1 if failures else 0)
