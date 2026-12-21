extends Node3D
## Observe real dispatches even with the neutral effect stubs on reactor-base.
var failures := 0
var seen := {}


func check(ok: bool, label: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		failures += 1


func _ready() -> void:
	run.call_deferred()


func make_champ(team: int) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/vesper.tres"), team)
	ReactorPage.assign(c, ReactorPage.empty_page())
	add_child(c)
	return c


func run() -> void:
	Game.reset()
	Game.rules = load("res://data/team_rules.tres")
	Game.world = self
	var a := make_champ(0)
	var b := make_champ(1)
	var ally := make_champ(0)
	b.position = Vector3(2, 0, 0)
	var draft := Draft.new()
	draft.setup(load("res://data/draft_rules.tres"), 2, 1, ChampionSelect.find_champions())
	draft.set_human(0, 0, true, 1)
	draft.seats[0][0].pick = a.data
	draft.seats[1][0].pick = b.data
	var custom := ReactorPage.empty_page()
	check(draft.set_reactor_page(0, 0, custom) == "", "accept a custom page")
	check(draft.set_reactor_page(0, 0, {"nodes": {"no_such_node": 1}}) != "", "reject illegal picks")
	check(draft.set_reactor_page(0, 0, {"nodes": {"bad": []}}) != "", "reject invalid point types")
	check(draft.reactor_pages()[0][0] == custom, "rejected picks preserve the last valid page")
	check(draft.reactor_pages()[1][0] == ReactorPage.recommended(b.data.champion_class), "bot takes Recommended")
	draft.set_human(0, 0, false)
	check(draft.reactor_page_for(0, 0) != custom, "seat release clears personal page")
	var slots := []
	for i in 12:
		slots.append({"name": str(i), "page": custom})
	check(PlayerProfile._page_slots(slots).size() == 10, "save limit")
	ReactorPage.hook_observer = func(hook, who):
		seen[hook] = int(seen.get(hook, 0)) + 1
		if hook == &"on_ally_takedown":
			check(who == ally, "only the killer's living teammate receives ally credit")
	a._simulate(0.125)
	check(not seen.has(&"tick"), "no early page tick")
	a._simulate(0.125)
	check(seen.get(&"tick") == 1, "one tick at a quarter second")
	a.current_move_speed()
	seen.erase(&"heal_received_mult")
	a.hp -= 20.0
	a.heal(5.0, ally)
	a.grant_shield(5.0, 1.0, ally)
	a.add_shield(5.0, 1.0, ally)
	check(seen.get(&"heal_received_mult", 0) == 3, "heal and both shield paths")
	var ward := Ward.new()
	ward.configure(0, a, Shop.get_item("scout_ward"))
	ward.free()
	a.ranks["Q"] = 1
	a._refresh_ability("Q")
	a.cast("Q", b.position)
	AbilityRunner.hit(a, b, 10.0, a.abilities.Q)
	a._on_attack_landed(b, 10.0)
	a.set_spells(Spells.from_ids(["jump_drive", "sprint_jets"]))
	a.use_spell(0, Vector3(3, 0, 0))
	a.start_dash(Vector3(5, 0, 0), 30.0)
	a._tick_dash(1.0)
	check(seen.get(&"on_self_moved", 0) >= 2, "blink and dash both report their landing")
	b.knock_to(Vector3(4, 0, 0), 10.0)
	b.apply_knockup(0.2)
	a.start_recall()
	a.recall_left = 0.01
	a._simulate(0.02)
	var drone := SalvageDrone.new()
	drone.configure_drone(Game.rules)
	drone.is_last = true
	add_child(drone)
	Game._on_unit_died(drone, a)
	Game.award_gold(a, Game.rules.drop_gold_each, false, "drone")
	a.on_takedown(b)
	ally.on_assist(b)
	b._on_death(a)
	b._respawn()
	a.puppet = true
	var before: int = seen.get(&"on_attack_landed", 0)
	a._on_attack_landed(b, 5.0)
	check(seen.get(&"on_attack_landed", 0) == before, "client puppets skip effect dispatch")
	ReactorPage.hook_observer = Callable()
	for name in [
		"on_ability_hit", "on_attack_landed", "on_damaged", "on_takedown",
		"on_ally_takedown", "on_epic_kill", "on_self_moved", "on_ability_cast",
		"on_spell_cast", "on_mana_spent", "on_recall_done", "on_camp_cleared",
		"on_respawn", "tick", "damage_dealt_mult", "damage_taken_mult",
		"heal_received_mult", "gold_mult", "bonus_gold", "spell_cooldown_mult",
		"recall_time_delta", "respawn_mult", "ward_life_bonus", "displacement_mult",
		"move_speed_bonus",
	]:
		check(seen.has(StringName(name)), name)
	print("Reactor wiring failures: ", failures)
	get_tree().quit(1 if failures else 0)
