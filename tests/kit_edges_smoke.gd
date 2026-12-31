extends Node3D
## Rare moments of the reworked kits: the hit that ends a harsh note's host, a
## fright with a second press open, two reasons to be untargetable at once, a
## carrier that is gone, and what the other team is sent.

const DT := 1.0 / 30.0

var failures := 0


## Team 1 sees everything on the ground, but no Voyager in `hidden`, and nothing
## west of `fog_x`.
class Eyes:
	var hidden := []
	var fog_x := -INF

	func point_seen(_team: int, p: Vector2, _radius := 0.0) -> bool:
		return p.x >= fog_x

	func is_visible_to(team: int, u) -> bool:
		return u.team == team or not u in hidden


func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	failures += int(not ok)


func voyager(id: String, team: int, at: Vector3) -> Champion:
	var u := Champion.new()
	u.apply_data(load("res://data/%s.tres" % id), team)
	add_child(u)
	u.set_process(false)
	u.spawn_point = Vector3(-40 if team == 0 else 40, 0, 0)
	u.global_position = at
	u.level = 18
	u.recalculate_stats()
	for k in u.ability_order:
		u.ranks[k] = 3
		u._refresh_ability(k)
	u.hp = u.max_hp
	u.mana = u.max_mana
	return u


func run(seconds: float, who: Array) -> void:
	for i in ceili(seconds / DT):
		Game.match_time += DT
		for u in who:
			u._simulate(DT)


func zone_of(kind: String, by: Champion = null) -> KitZone:
	for z in KitZone.active:
		if z.kind == kind and (by == null or z.caster == by) and not z.is_queued_for_deletion():
			return z
	return null


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	test_last_hit_on_a_note()
	test_fright_and_sleep()
	test_two_reasons()
	test_carrier_gone()
	test_flare_keeps_other_shields()
	test_worn_zones_stay_hidden()
	test_crate_from_the_fog()
	test_rows()
	test_old_poses()
	print("kit_edges_smoke: %s" % ("OK" if failures == 0 else "%d failed" % failures))
	get_tree().quit(1 if failures > 0 else 0)


func test_last_hit_on_a_note() -> void:
	var c := voyager("chorus", 0, Vector3.ZERO)
	var ally := voyager("glass", 0, Vector3(2, 0, 0))
	var foe := voyager("null", 1, Vector3(4, 0, 0))
	c.passive_alternate = true
	c.cast("W", ally.global_position)
	run(0.2, [c])
	var had := foe.hp
	Unit.pending_source = "attack"
	ally.take_damage(99999.0, foe)
	Unit.pending_source = null
	# The note goes with its host before Chorus's next turn.
	zone_of("note").free()
	run(DT, [c])
	check(not ally.alive and foe.hp < had, "the hit that ends the host is still answered")


func test_fright_and_sleep() -> void:
	var c := voyager("corona", 0, Vector3(20, 0, 0))
	var foe := voyager("coil", 1, Vector3(22, 0, 0))
	c.cast("E", foe.global_position)
	run(0.1, [c])
	c.apply_fright(foe, 1.0)
	check(not c.can_cast("E"), "no second press while frightened")
	foe.apply_sleep(c, 2.0)
	Unit.pending_source = "item_dot"
	foe.take_damage(5.0, c)
	Unit.pending_source = "attack"
	check(foe.is_asleep(), "an item's burn doesn't wake a sleeper")
	foe.take_damage(5.0, c)
	Unit.pending_source = null
	check(not foe.is_asleep(), "a hit does")


func test_two_reasons() -> void:
	var c := voyager("regolith", 0, Vector3(0, 0, 20))
	var way := PackedVector3Array([c.global_position, c.global_position + Vector3(4, 0, 0)])
	c.veil(0.3)
	Carry.tunnel(c, way, 0.6)
	run(0.4, [c])
	check(c.carry != null and not c.targetable, "a veil that ends underground leaves them out of reach")
	run(0.3, [c])
	check(c.carry == null and c.targetable, "and up again they can be aimed at")
	c.veil(1.0)
	Carry.tunnel(c, way, 0.3)
	run(0.4, [c])
	check(c.carry == null and not c.targetable, "a veil outlasts the tunnel")
	run(1.0, [c])
	check(c.targetable, "until it ends")
	c.die(null)
	c.revive_at(c.global_position, 0.5, 0.5, 1.0)
	c.enter_stasis(0.3)
	run(0.5, [c])
	check(not c.targetable, "a short stasis doesn't end the safe time after a revive")
	run(0.7, [c])
	check(c.targetable, "the safe time ends by itself")


func test_carrier_gone() -> void:
	var by := voyager("breach", 0, Vector3(0, 0, 40))
	var u := voyager("ion", 1, Vector3(1, 0, 40))
	Carry.walk(u, by, PackedVector3Array([u.global_position, u.global_position + Vector3(9, 0, 0)]), 1.0)
	by.free()
	run(DT, [u])
	check(u.carry == null, "nobody is walked along by a carrier who is gone")


func test_flare_keeps_other_shields() -> void:
	var c := voyager("corona", 0, Vector3(20, 0, 20))
	c.grant_shield(600.0, 5.0, c)
	c.cast("E", Vector3.ZERO)
	run(0.1, [c])
	c.cast("E", Vector3.ZERO)
	check(is_equal_approx(c.shield, 600.0), "an early flare leaves a bigger shield alone")
	c.cooldowns.E = 0.0
	c.shield = 0.0
	c.mana = c.max_mana
	c.cast("E", Vector3.ZERO)
	run(0.1, [c])
	var had := c.shield
	c.cast("E", Vector3.ZERO)
	check(had > 0.0 and c.shield <= 0.01, "and takes its own along")


func test_worn_zones_stay_hidden() -> void:
	var eyes := Eyes.new()
	Game.vision = eyes
	for row in [["bulkhead", "W", "seal"], ["crucible", "W", "ward"], ["corona", "E", "flux"]]:
		var c := voyager(row[0], 0, Vector3(-20, 0, 0))
		c.cast(row[1], c.global_position)
		var z := zone_of(row[2], c)
		check(z != null and z.seen_by(1), "%s: enemies see it on someone they see" % row[0])
		eyes.hidden = [c]
		check(z != null and not z.seen_by(1) and z.seen_by(0), "%s: but it never gives a hidden ally away" % row[0])
		eyes.hidden = []
		c.free()
	Game.vision = null


func test_crate_from_the_fog() -> void:
	var c := voyager("ballast", 0, Vector3(0, 0, -20))
	c.cast("Q", Vector3(6, 0, -20))
	var z := zone_of("crate")
	var none := func(_u): return 0
	var eyes := Eyes.new()
	eyes.fog_x = 3.0
	Game.vision = eyes
	check(absf(z.describe(0, none)[12].x) < 0.1, "his team sees the crate leave his hands")
	check(z.describe(1, none)[12].x >= 2.9, "enemies see it from where their sight begins")
	Game.vision = null
	while z.flying():
		z._process(DT)
	check(not z.describe(1, none)[12].has("x"), "a crate that lies there doesn't tell where it came from")


func test_rows() -> void:
	var c := voyager("bulkhead", 0, Vector3(-20, 0, 20))
	c.cast("W", c.global_position)
	var ids := func(_u): return 0
	var unit := func(_i): return null
	var z := zone_of("seal")
	var row := z.describe(-1, ids)
	z.info["n"] = 0
	check(row[12].n > 0, "a row sent later still tells how it was")
	var rows := {z.serial: row}
	KitZone.apply_rows(rows, self, unit)
	KitZone.apply_rows({}, self, unit)
	KitZone.apply_rows(rows, self, unit)
	var shown := KitZone.active.filter(func(k): return k.visual_only and not k.is_queued_for_deletion())
	check(shown.size() == 1, "jumping back in a replay shows the zone again")


func test_old_poses() -> void:
	Game.presentation = true
	var c := voyager("regolith", 1, Vector3(20, 0, -20))
	var none := func(_i): return null
	c.model.cast_key = ""
	c.kit.apply_public({"o": 0, "p": 1, "k": "R"}, none)
	check(c.model.cast_key == "", "joining late plays no old pose")
	c.kit.apply_public({"o": 0, "p": 2, "k": "R"}, none)
	check(c.model.cast_key == "R", "a new one plays")
	c.model.cast_key = ""
	c.kit.apply_public({"o": 0, "p": 1, "k": "W"}, none)
	check(c.model.cast_key == "", "going back in a replay plays none")
	Game.presentation = false
