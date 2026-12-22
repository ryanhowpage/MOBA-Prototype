extends Node
## godot --headless --path . res://tests/reactor_page_modules_c_smoke.tscn

var failures := 0
var cues := {}


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.fx.connect(_fx)
	_run()
	print("reactor_page_modules_c_smoke: %d failures" % failures)
	get_tree().quit(1 if failures else 0)


func _fx(kind: String, _unit, _pos: Vector3, info: Dictionary) -> void:
	if kind == "reactor":
		cues[info.id] = true


func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func _page(c: Champion, id: String) -> void:
	c.reactor_page = {"module": id, "nodes": {}, "strain": ""}
	c.set_meta(ReactorPage.STATE_META, {})


func _spawn(team: int, x: float) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/flashpoint.tres"), team)
	add_child(c)
	c.position.x = x
	_page(c, "")
	return c


func _damage(c: Champion, target: Champion) -> float:
	return ReactorPage.damage_dealt_mult(c, target, 100.0, Unit.DMG_TRUE, false)


func _run() -> void:
	var owner := _spawn(Game.TEAM_BLUE, 0)
	var ally := _spawn(Game.TEAM_BLUE, 7)
	var other := _spawn(Game.TEAM_BLUE, 8)
	var enemy := _spawn(Game.TEAM_RED, 1)
	var ward := Unit.new()
	add_child(ward)
	_check(Game.units.has(ward) and Game.voyagers == [owner, ally, other, enemy], "Game.voyagers holds only the Voyagers, in order")
	ward.free()
	var gone := _spawn(Game.TEAM_RED, 30)
	gone.free()
	_check(Game.voyagers == [owner, ally, other, enemy], "a removed Voyager leaves Game.voyagers")
	_page(owner, "escort_link")
	ReactorPage.tick(owner, 0.25)
	_check(_damage(owner, enemy) == 1.05 and _damage(ally, enemy) == 1.05, "Escort links both ends at 7 m")
	_check(ReactorPage.move_speed_bonus(owner) == 0.15 and ReactorPage.move_speed_bonus(ally) == 0.15,
		"both ends gain speed")
	other.position.x = 3
	_check(_damage(other, enemy) == 1.05 and _damage(ally, enemy) == 1.0, "only nearest ally benefits")
	other.position.x = 11
	ally.position.x = 7.1
	_check(ReactorPage.move_speed_bonus(owner) == 0 and _damage(owner, enemy) == 1.0, "out of range")
	_check(ReactorPage.bonus_gold(owner, "assist", enemy) == 25 and ReactorPage.bonus_gold(owner, "champion", enemy) == 0,
		"assist reward only")

	_page(owner, "bodyguard")
	_page(ally, "bodyguard")
	ally.position.x = 4
	var hp := owner.hp
	var before := ally.hp
	var mult := ReactorPage.damage_taken_mult(ally, enemy, 100.0, Unit.DMG_TRUE)
	_check(mult == 0.85 and is_equal_approx(owner.hp, hp - 15.0) and before == ally.hp, "redirect once to a real guard")
	_check(not owner._taking_redirect, "redirect flag restored")
	owner._taking_redirect = true
	_check(ReactorPage.damage_taken_mult(owner, enemy, 15.0, Unit.DMG_TRUE) == 1.0 and ally.hp == before,
		"two Bodyguards cannot bounce a redirected hit")
	owner._taking_redirect = false
	_page(ally, "bulkhead_seal")
	ally.timed_stats["bulkhead_seal"] = {"until": Game.match_time + 1.0}
	hp = owner.hp
	mult = ReactorPage.damage_taken_mult(ally, enemy, 100.0, Unit.DMG_TRUE)
	_check(is_equal_approx(100.0 * mult + (hp - owner.hp), 88.0) and is_equal_approx(mult, 0.88 * 0.85),
		"Bodyguard splits the reduced hit without bypassing Bulkhead Seal")
	ally.timed_stats.erase("bulkhead_seal")
	_page(ally, "")
	other.position.x = 2
	_check(ReactorPage.damage_taken_mult(ally, enemy, 100.0, Unit.DMG_TRUE) == 1.0, "guard protects only nearest")
	other.position.x = 12
	ally.position.x = 4.1
	_check(ReactorPage.damage_taken_mult(ally, enemy, 100.0, Unit.DMG_TRUE) == 1.0, "guard breaks beyond 4 m")

	_page(owner, "perimeter")
	enemy.position.x = 6
	ReactorPage.tick(owner, 0.25)
	_check(enemy.is_revealed_to(owner.team) and not enemy.is_revealed_to(enemy.team), "team reveal")
	_check(_damage(ally, enemy) == 1.05 and _damage(owner, enemy) == 1.0, "only allies gain Perimeter damage")
	enemy.position.x = 7
	Game.match_time += 2.9
	ReactorPage.tick(owner, 0.25)
	_check(_damage(ally, enemy) == 1.05, "mark persists during reveal")
	Game.match_time += 0.2
	_check(not enemy.is_revealed_to(owner.team) and _damage(ally, enemy) == 1.0, "mark and reveal expire")

	_page(owner, "signal_boost")
	ally.position.x = 8
	var haste := ally.ability_haste
	ReactorPage.tick(owner, 0.25)
	Game.match_time += 0.25
	ReactorPage.tick(owner, 0.25)
	_check(ally.ability_haste == haste + 6 and not owner.timed_stats.has("signal_boost")
		and not other.timed_stats.has("signal_boost"), "haste refreshes without stacking")
	ally.position.x = 10
	Game.match_time += 0.6
	ally._tick_relic_state()
	_check(ally.ability_haste == haste, "haste expires away from source")

	_page(owner, "supply_line")
	var wallet := owner.gold
	var partner := ally.gold
	ReactorPage.on_ally_takedown(owner, ally, enemy)
	ReactorPage.on_ally_takedown(owner, other, enemy)
	_check(owner.gold == wallet + 15 and ally.gold == partner + 15, "both paid once inside 10 m")

	_page(owner, "power_share")
	ally.position.x = 8
	ally.mana = 0
	owner.mana = 0
	enemy.mana = 0
	other.position.x = 2
	other.max_mana = 0
	other.mana = 0
	for i in 4:
		ReactorPage.tick(owner, 0.25)
	_check(is_equal_approx(ally.mana, ally.max_mana * 0.005), "one second of mana")
	_check(other.mana == 0 and owner.mana == 0 and enemy.mana == 0, "mana allies only")
	ally.mana = ally.max_mana - 0.01
	ReactorPage.tick(owner, 0.25)
	_check(ally.mana == ally.max_mana, "mana capped")
	_check(cues.size() == 6, "all six module cues")
