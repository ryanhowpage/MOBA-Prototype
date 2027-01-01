extends Node

const Held := preload("res://tests/held.gd")

var failures := 0


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for id in ["cordon_unbroken_line", "corvid_murder_of_crows", "drone_druid_wild_hunt", "strafe_double_trouble",
			"klaxon_last_trumpet", "mirage_oasis", "geyser_old_faithful", "truss_master_builder"]:
		if id == "klaxon_last_trumpet" and Held.out("klaxon"):
			continue
		var rec := {"skin": id, "skin_form": 3}
		var late := FxKit.script_for(rec)
		rec.skin_form = 1
		var early := FxKit.script_for(rec)
		check(late != null and early != null and late != early, id + " isolates form callbacks")
		rec.skin_form = 3
		check(late == FxKit.script_for(rec), id + " reuses the same form")
		SkinKit.painting = null

	var owner_unit := Champion.new()
	owner_unit.team = 1
	SkinKit._in_match["truss"] = {0: "truss_master_builder", 1: "truss_master_builder"}
	SkinKit._forms[["truss", 0]] = 3
	check(SkinKit.form_shown("truss", owner_unit) == 1, "a new wearer never borrows the other team's form")
	SkinKit._forms.erase(["truss", 0])
	SkinKit._in_match.erase("truss")
	owner_unit.free()

	var tab := Control.new()
	tab.hide()
	add_child(tab)
	var gear := GearView.make("")
	tab.add_child(gear)
	gear.size = Vector2(120, 120)
	ModelPicture.of(tab, "tower")
	var port := gear.get_child(0) as SubViewport
	var picture := tab.get_child(1) as ModelPicture
	await get_tree().process_frame
	check(port.render_target_update_mode == SubViewport.UPDATE_DISABLED and picture.render_target_update_mode == SubViewport.UPDATE_DISABLED, "hidden pictures wait")
	tab.show()
	await get_tree().process_frame
	check(port.render_target_update_mode == SubViewport.UPDATE_ONCE and picture.render_target_update_mode == SubViewport.UPDATE_WHEN_VISIBLE, "show redraws the ward once and keeps tower animation live")

	port.render_target_update_mode = SubViewport.UPDATE_DISABLED
	gear.size = Vector2(180, 180)
	await get_tree().process_frame
	check(port.render_target_update_mode == SubViewport.UPDATE_ONCE, "ward redraws on resize")

	var old := ClientWorld.new()
	old._loading = true
	Game.offline_loading = true
	old.retire_match_state()
	check(not Game.offline_loading and old._cues_retired, "retirement releases loading and audio immediately")
	Game.offline_loading = true
	old.retire_match_state()
	check(Game.offline_loading, "late cleanup preserves the next loading screen")
	Game.offline_loading = false
	old.free()

	var previous := Game.presentation
	Game.presentation = true
	var root := Node3D.new()
	add_child(root)
	var stars := AbilityFx.particles(root, {"delay": 0.05, "once": true})
	check(not stars.emitting, "delayed stars wait")
	await get_tree().process_frame
	await get_tree().create_timer(0.15).timeout
	await get_tree().process_frame
	check(stars.emitting, "delayed stars start")
	Game.presentation = previous

	var panel := preload("res://ui/spire_select.gd").new()
	add_child(panel)
	panel.display({"teams": [[{"pick": "res://project.godot"}]], "confirmed": false, "phase": Draft.PHASE_PICK,
			"shared": false, "options": ["res://project.godot", "res://data/../bad.tres", "res://data/ferrite.tres"]}, 0, 0)
	check(panel._choices.get_child_count() == 1 and panel.choice == "res://data/ferrite.tres", "Spire skips invalid paths and shows the first valid choice")
	print("UI and skin failures: ", failures)
	get_tree().quit(int(failures > 0))
