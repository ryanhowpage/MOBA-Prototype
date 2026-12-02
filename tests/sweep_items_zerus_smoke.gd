extends Node3D
## Regression checks for Neon's 2026-12-02 sweep: Crystallize's execute and
## Mirage's Shimmer (N16), Pressurized in damage previews (N17), Inertia
## Plating's speed after selling it (N30), ward-slot swaps refilling charges
## (N32), and Zerus's passive sounds (N46 shatter timing, N47 decay ticks).

var failures := 0
var sounds: Array = []

func check(ok: bool, description: String) -> void:
	print(("PASS " if ok else "FAIL ") + description)
	if not ok:
		failures += 1

func _champ(path: String, team: int, pos: Vector3) -> Champion:
	var c := Champion.new()
	c.apply_data(load(path), team)
	add_child(c)
	c.position = pos
	return c

func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	_shimmer_vs_execute()
	_pressurized_preview()
	_inertia_sold()
	_ward_swap()
	await _zerus_sounds()
	print("sweep_items_zerus_smoke: %s" % ("FAIL" if failures else "OK"))
	get_tree().quit(1 if failures else 0)

func _clear() -> void:
	for u in Game.units.duplicate():
		if is_instance_valid(u):
			Game.units.erase(u)
			u.free()
	Game.units.clear()

func _shimmer_vs_execute() -> void:
	var z := _champ("res://data/zerus.tres", Game.TEAM_BLUE, Vector3.ZERO)
	var t := _champ("res://data/glass.tres", Game.TEAM_RED, Vector3.RIGHT * 2)
	var m := _champ("res://data/mirage.tres", Game.TEAM_RED, Vector3.RIGHT * 4)
	for k in ["Q", "W", "E"]:
		z.ranks[k] = 1
		z._refresh_ability(k)
	z.zerus.change_form(z, "condensed")
	t.energy_resist = 0
	t.max_hp = 10000
	# Above zero after the shatter but under the execute line: the execute
	# is the lethal blow, so an armed Shimmer must save the target.
	t.hp = 600
	m.note_ally_shield(t)
	var a: AbilityData = z.abilities.E
	z.zerus.shells[t] = {"a": a, "n": a.execute_stacks, "at": Game.match_time}
	z.zerus.tick(z, 0)
	check(t.alive and t.hp >= 1.0, "N16: Shimmer saves a Crystallize execute (alive %s, hp %.0f)" % [t.alive, t.hp])
	_clear()

func _pressurized_preview() -> void:
	var z := _champ("res://data/zerus.tres", Game.TEAM_BLUE, Vector3.ZERO)
	var b := _champ("res://data/bivouac.tres", Game.TEAM_RED, Vector3.RIGHT * 2)
	b.hp = b.max_hp
	check(b.passive_active, "N17: Bivouac is Pressurized at full health")
	var preview := b.preview_damage(300.0, z, Unit.DMG_ENERGY)
	var hp_before := b.hp
	var shield_before := b.shield
	b.take_damage(300.0, z, Unit.DMG_ENERGY)
	var taken := hp_before - b.hp + shield_before - b.shield
	check(absf(preview - taken) < 0.5, "N17: preview_damage matches take_damage on Pressurized Bivouac (%.1f vs %.1f)" % [preview, taken])
	_clear()

func _inertia_sold() -> void:
	var c := _champ("res://data/glass.tres", Game.TEAM_BLUE, Vector3.ZERO)
	var base_speed := c.move_speed
	var slot := c.inventory.add(Shop.get_item("inertia_plating"))
	c.recalculate_stats()
	var with_item := c.move_speed
	for i in 40:
		c.position += Vector3.RIGHT * 0.5
		c.inventory._tick_momentum(0.1)
	check(c.timed_stats.has("item_momentum"), "N30: Inertia Plating builds momentum while moving")
	c.inventory.clear_slot(slot)
	c.inventory._tick_momentum(0.1)
	c.recalculate_stats()
	check(not c.timed_stats.has("item_momentum") and is_equal_approx(c.move_speed, base_speed), "N30: selling Inertia Plating removes its move speed (%.2f vs base %.2f, with item %.2f)" % [c.move_speed, base_speed, with_item])
	_clear()

func _ward_swap() -> void:
	var c := _champ("res://data/glass.tres", Game.TEAM_BLUE, Vector3.ZERO)
	var inv = c.inventory
	inv.ward = Shop.get_item("scout_ward")
	inv._tick_ward_charges(0.0)
	inv.ward_charges = 0
	inv.ward = Shop.get_item("sweeper_lens")
	inv._tick_ward_charges(0.0)
	inv.ward_charges = 0
	inv.ward = Shop.get_item("scout_ward")
	inv._tick_ward_charges(0.0)
	check(inv.ward_charges == 0, "N32: swapping back to Sensor Buoy keeps its spent charges (%d)" % inv.ward_charges)
	inv.ward = Shop.get_item("sweeper_lens")
	inv._tick_ward_charges(0.0)
	check(inv.ward_charges == 0, "N32: swapping back to Sweeper Lens keeps its spent charge (%d)" % inv.ward_charges)
	inv.ward = Shop.get_item("scout_ward")
	inv._tick_ward_charges(0.0)
	Game.match_time += 61.0
	inv.ward = Shop.get_item("sweeper_lens")
	inv._tick_ward_charges(0.0)
	check(inv.ward_charges == 1, "N32: a swapped-out ward item still recharges over time (%d)" % inv.ward_charges)
	_clear()

func _zerus_sounds() -> void:
	var z := _champ("res://data/zerus.tres", Game.TEAM_BLUE, Vector3.ZERO)
	var t := _champ("res://data/glass.tres", Game.TEAM_RED, Vector3.RIGHT * 2)
	Audio.enabled = true
	Audio.played.connect(func(s: String) -> void: sounds.append(s))
	Audio._play_zerus_target("residue", t.position, 0.0, true)
	check(not sounds.has("champions/zerus_passive_residue"), "N47: Residue decay is silent")
	Audio._play_zerus_target("residue", t.position, 0.0, false)
	check(sounds.has("champions/zerus_passive_residue"), "N47: gaining Residue still ticks")
	# The kit marks decay events, and they reach online clients.
	z.zerus.add_mark(z, t, 3)
	var seen := []
	var cb := func(kind: String, _u, _p, info: Dictionary) -> void:
		if kind == "passive" and info.get("effect") == "residue":
			seen.append(info.duplicate())
	Game.fx.connect(cb)
	Game.match_time += 4.1
	z.zerus.tick(z, 0)
	Game.fx.disconnect(cb)
	check(seen.size() == 1 and seen[0].get("decay", false), "N47: decay event is flagged")
	var ev := FxDirector.describe("passive", z, t.position, {"effect": "residue", "target": t, "stacks": 2, "decay": true})
	check(ev.get("dc", false), "N47: decay flag reaches the network event")
	sounds.clear()
	Audio._play_zerus_target("crystallize", t.position, 0.5, false)
	check(not sounds.has("champions/zerus_passive_crystallize"), "N46: no shatter sound when the shell forms")
	await get_tree().create_timer(0.6).timeout
	check(sounds.has("champions/zerus_passive_crystallize"), "N46: shatter sound plays when the shell breaks")
	_clear()
