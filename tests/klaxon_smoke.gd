extends Node3D
## Deterministic combat checks for Klaxon.

class RingView extends ClientWorld:
	func _ready() -> void:
		pass

var failures := 0


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func voyager(id: String, team: int) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), team)
	add_child(c)
	return c


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	var c := voyager("klaxon", 0)
	var ally := voyager("glass", 0)
	var first := voyager("glass", 1)
	var next := voyager("glass", 1)
	var off := voyager("glass", 1)
	c.position = Vector3.ZERO
	ally.position = Vector3.LEFT * 2.0
	first.position = Vector3.RIGHT * 2.0
	next.position = Vector3.RIGHT * 4.0
	off.position = Vector3.FORWARD * 2.0
	for key in c.ability_order:
		c.ranks[key] = 1
		c._refresh_ability(key)
	AbilityRunner.execute(c, c.abilities.Q, first.position)
	check(first.is_slowed() and next.is_slowed() and not off.is_slowed(), "Siren Pulse hits the line only")
	AbilityRunner.execute(c, c.abilities.E, next.position)
	c._tick_dash(1.0)
	check(not c.dashing and first.taunt_by == c and not next.is_taunted(), "All Hands stops on the first Voyager even on one long frame")
	check(is_equal_approx(first.take_damage(50.0, ally, Unit.DMG_TRUE), 56.0), "Allied Voyager damage benefits from Drawn Fire")
	check(is_equal_approx(first.take_damage(50.0, c, Unit.DMG_TRUE), 50.0), "Klaxon's damage is excluded")
	var turret_hit := AbilityData.new()
	turret_hit.kind = "arc_turret"
	turret_hit.damage_type = "true"
	var before_construct := first.hp
	AbilityRunner.hit(ally, first, 20.0, turret_hit)
	check(is_equal_approx(before_construct - first.hp, 20.0), "Drawn Fire excludes construct hits credited to a Voyager")
	var tower := Tower.new()
	tower.team = c.team
	check(is_equal_approx(first.take_damage(50.0, tower, Unit.DMG_TRUE), 50.0), "Tower damage is excluded")
	first.taunt_time = 0.0
	first.taunt_by = null
	first._tick_status(0.9)
	check(first.drawn_fire_time > 0.0, "Drawn Fire lingers after a cleanse")
	first._tick_status(0.11)
	check(is_equal_approx(first.take_damage(50.0, ally, Unit.DMG_TRUE), 50.0), "Drawn Fire ends one second later")
	c.armor = 0.0
	first.armor = 0.0
	AbilityRunner.execute(c, c.abilities.W, c.position)
	var hp0 := c.hp
	c.take_damage(100.0, first, Unit.DMG_TRUE)
	check(is_equal_approx(hp0 - c.hp, 65.0) and is_equal_approx(c.red_light_absorbed, 35.0), "Red Light reduces and counts the incoming hit")
	hp0 = first.hp
	KlaxonKit.tick_brace(c, 2.0)
	check(is_equal_approx(hp0 - first.hp, 10.5), "Red Light deals 30 percent of the damage absorbed")
	off.position = Vector3.FORWARD * 12.0
	# A stun during the warning cancels Red Alert: no taunt.
	AbilityRunner.execute(c, c.abilities.R, c.position)
	var ring = c.alert_ring
	var host := DedicatedServer.new()
	var view := RingView.new()
	add_child(view)
	view.set_process(false)
	var wire := host._zone_effect(ring)
	view._on_effects([wire.fx])
	var remote := view.get_node("RedAlert%d" % ring.get_instance_id()) as AreaEffect
	remote._process(1.0)
	check(not remote._fired, "A delayed result cannot make the remote warning explode")
	var results := []
	Game.fx.connect(func(kind, unit, pos, info):
		if kind == "red_alert_result":
			results.append(FxDirector.encode(FxDirector.describe(kind, unit, pos, info), host._id_of))
	)
	c.apply_stun(0.1)
	check(c.alert_time == 0.0 and not first.is_taunted(), "A stun cancels Red Alert's warning")
	check(ring != null and (not is_instance_valid(ring) or ring.is_queued_for_deletion()) and c.alert_ring == null, "A cancelled Red Alert removes its warning ring")
	view._on_effects(results)
	check(remote.is_queued_for_deletion(), "The authoritative cancel removes the remote ring without a visible caster")
	var local := NetChampion.new()
	local.alert_time = 0.75
	local._count_down(0.8)
	check(local.alert_time == 0.0, "The local windup expires without another private snapshot")
	local.free()
	c.stun_time = 0.0
	AbilityRunner.execute(c, c.abilities.R, c.position)
	check(not c.can_cast("Q") and not first.is_taunted(), "Red Alert locks actions during its warning")
	results.clear()
	view._on_effects([host._zone_effect(c.alert_ring).fx])
	var completed := view.get_node("RedAlert%d" % c.alert_ring.get_instance_id()) as AreaEffect
	KlaxonKit.tick_alert(c, 0.74)
	check(not first.is_taunted(), "No taunt before the warning ends")
	c.recalculate_stats()
	var armor0 := c.armor
	KlaxonKit.tick_alert(c, 0.02)
	view._on_effects(results)
	check(completed._fired and not completed.is_queued_for_deletion(), "A successful Red Alert lands on the client")
	check(first.taunt_by == c and next.taunt_by == c and not off.is_taunted(), "Red Alert taunts every enemy Voyager in range")
	check(is_equal_approx(c.armor, armor0 + 30.0), "Red Alert gains resists for each successful taunt")
	c.talent_picks[20] = 1
	c._refresh_ability("E")
	next.position = first.position + Vector3.FORWARD * 0.5
	next.taunt_time = 0.0
	next.taunt_by = null
	c.position = Vector3.ZERO
	AbilityRunner.execute(c, c.abilities.E, first.position)
	c._tick_dash(0.5)
	check(next.taunt_by == c, "Pile On taunts a second nearby Voyager")
	c.talent_picks[25] = 1
	c._refresh_ability("R")
	AbilityRunner.execute(c, c.abilities.R, c.position)
	var despawned := Node.new()
	Game.units.push_front(despawned)
	despawned.free()
	KlaxonKit.tick_alert(c, 0.76)
	Game.units.pop_front()
	check(is_equal_approx(ally.current_haste_move_pct(), 0.15), "Battle Stations hastes nearby allies")
	c.position = Vector3.ZERO
	first.taunt_time = 0.0
	first.drawn_fire_time = 0.0
	first.parry_time = 1.0
	first.parry_stun = 0.5
	var before_parry := first.hp
	AbilityRunner.execute(c, c.abilities.E, first.position)
	c._tick_dash(0.5)
	check(c.is_stunned() and first.hp == before_parry and not first.is_taunted() and first.drawn_fire_time == 0.0, "Parry blocks All Hands taunt and Drawn Fire")
	c.stun_time = 0.0
	c.apply_grounded(3.0)
	check(not c.can_cast("E"), "Grounding blocks All Hands")
	host.free()
	tower.free()
	print("Klaxon: %d failures" % failures)
	get_tree().quit(1 if failures else 0)
