extends Node3D

var failures := 0
var crit_events := 0


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func spawn(id: String, team: int) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/" + id + ".tres"), team)
	add_child(c)
	return c


func _ready() -> void:
	Game.reset()
	Game.world = self
	Game.presentation = false
	var ion := spawn("ion", 0)
	var salvor := spawn("salvor", 0)
	var partner := spawn("null", 0)
	var foe := spawn("glass", 1)
	# Practice Range clears a Voyager while the rest of the match stays live.
	var removed := spawn("glass", 1)
	ion.note_assist(removed)
	ion.note_assist(foe)
	var objective := Unit.new()
	add_child(objective)
	objective.stat_hitters[removed] = Game.match_time
	objective.stat_hitters[foe] = Game.match_time
	removed.free()
	check(ion.assist_marks.keys() == [foe] and objective.stat_hitters.keys() == [foe],
			"clearing a Voyager removes only its assist and objective marks")
	ion.assist_marks.clear()
	objective.free()
	foe.apply_leash(ion, 1.0, 6.0, 0.5)
	check(foe.cc_by == ion and not foe.cc_was_stun, "intact leash credits its source")
	foe.slow_time = 0.0
	var slow := AbilityData.new()
	slow.slow_pct = 0.3
	slow.slow_duration = 1.0
	AbilityRunner.hit(salvor, foe, 1, slow)
	check(foe.cc_by == salvor and foe.slow_time > 0, "an ability credits its slow")
	ion.kit.charge(foe, 4)
	AbilityRunner.hit(ion, foe, 1, ion.abilities.Q)
	check(foe.cc_by == ion and foe.cc_was_stun, "Static Charge credits its stun")
	var hit := AbilityData.new()
	hit.stun_duration = 1.0
	foe.cc_by = null
	foe.cc_immune_time = 2
	AbilityRunner.hit(partner, foe, 1, hit)
	check(foe.cc_by == null, "immune target gives no CC credit")
	foe.cc_immune_time = 0
	var syn := Synergies.new()
	Game.synergies = syn
	var combo_hits := [0]
	syn.ability_hit.connect(func(_caster, _target, _ability): combo_hits[0] += 1)
	AbilityRunner.hit(partner, foe, 1, AbilityData.new())
	check(combo_hits[0] == 1, "a landed ability reaches the bonds")
	foe.stasis_time = 1.0
	syn.on_ability_hit(partner, foe)
	check(combo_hits[0] == 1, "stasis keeps the hit from the bonds")
	foe.stasis_time = 0
	foe.parry_time = 1
	var before := foe.hp
	AbilityRunner.hit(partner, foe, 50, AbilityData.new())
	check(foe.hp == before and foe.parry_time == 0 and combo_hits[0] == 1, "Parry blocks the ability and keeps it from the bonds")
	Game.synergies = null
	syn.free()
	Game.fx.connect(func(kind, _unit, _pos, _info):
		if kind == "crit":
			crit_events += 1)
	partner.inventory.add(Shop.get_item("zerus_blade"))
	Unit.pending_crit = Crits.SPELL
	foe.take_damage(5, partner, Unit.DMG_ENERGY)
	Unit.pending_crit = Crits.NONE
	check(crit_events == 1, "energy burst does not inherit the triggering crit")
	foe.cc_by = null
	AbilityRunner.hit(partner, foe, foe.max_hp * 10, hit)
	check(not foe.alive and foe.cc_by == null, "a lethal hit gives no subsequent CC credit")
	get_tree().quit(1 if failures else 0)
