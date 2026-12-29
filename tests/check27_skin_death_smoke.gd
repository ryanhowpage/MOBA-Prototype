extends Node3D

const Held := preload("res://tests/held.gd")

var failures := 0


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func _ready() -> void:
	run.call_deferred()


func run() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	VoyagerSkins.show_unfinished()
	AbilityFx.force = true
	deaths()
	AbilityFx.force = false
	print("RESULT failures ", failures)
	get_tree().quit(int(failures > 0))


func make(id: String, form := 1) -> ChampionModel:
	var data = load("res://data/%s.tres" % VoyagerSkins.every()[id].voyager)
	var m := ChampionModel.create(data, Game.team_color(0), id)
	add_child(m)
	m.set_form(form)
	check(m.form == form, "%s form %d" % [id,form])
	return m


func deaths() -> void:
	for id in ["ansible_first_contact","ion_plasma_peacock","torque_drill_dragon"]:
		if id == "torque_drill_dragon" and Held.out("torque"):
			continue
		for form in range(1,SkinKit.of(id).forms+1):
			var m := make(id,form)
			var body: bool = id == "torque_drill_dragon"
			var part: Node3D = m.hips if body else m.fx
			for i in 24:
				m.set_recall(true, 0.25 + (23-i)/60.0, 8.0)
				m.update_state(1.0/60.0,0,0,false,false)
			if part == null or part.visible:
				check(false,"D138/D139 expected hidden part before death " + id)
				m.free()
				continue
			m.on_death()
			m.set_recall(false,0,8)
			var shown := 0
			for i in 60:
				m.update_state(1.0/60.0,0,0,false,false)
				shown += int(part.visible)
			check(shown == 60,"D138/D139 %s f%d death visible %d/60" % [id,form,shown])
			m.free()
