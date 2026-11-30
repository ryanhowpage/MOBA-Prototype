extends Node
## Captures a screenshot of combat text in a real match so its look can be
## reviewed without playing. Needs a window (not --headless):
##   godot --path . res://tests/combat_text_capture.tscn -- out=/tmp/ct.png

var _out := "user://combat_text.png"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
	_start.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _start() -> void:
	reparent(get_tree().root)
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.blue_team = [load("res://data/beepis.tres")]
	setup.red_team = [load("res://data/flashpoint.tres")]
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 1
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(10)
	for b in get_tree().root.find_children("*", "BotAI", true, false):
		b.queue_free()
	var me = Game.player
	var foe = null
	for u in Game.units:
		if u.is_champion and u.team != me.team:
			foe = u
	me.global_position = Vector3(-30, 0, 0)
	foe.global_position = Vector3(-26, 0, 1)
	foe.max_hp = 99999.0
	foe.hp = 99999.0
	me.max_hp = 99999.0
	me.hp = 50000.0
	await _frames(20)
	var m := Minion.new()
	m.configure("melee", foe.team)
	Game.world.add_child(m)
	m.global_position = Vector3(-27, 0, -3)
	await _frames(2)
	foe.global_position = Vector3(-26, 0, 1)
	foe.stop()
	foe.take_damage(180.0, me, Unit.DMG_KINETIC)
	m.take_damage(60.0, me, Unit.DMG_ENERGY)
	Unit.pending_crit = Crits.ATTACK
	foe.take_damage(320.0, me, Unit.DMG_KINETIC)
	Unit.pending_crit = Crits.NONE
	foe.take_damage(90.0, me, Unit.DMG_TRUE)
	me.take_damage(140.0, foe, Unit.DMG_ENERGY)
	me.heal(75.0, me)
	if OS.get_environment("CT_KILL") != "0":
		m.take_damage(99999.0, me, Unit.DMG_KINETIC)
	else:
		# Software renderers can crash on the minion death effect; draw the
		# same "+N gold" the kill would.
		Game.world.get_node("CombatText").show_event(CombatText.KIND_GOLD, m, m.global_position, 21.0)
	me.grant_shield(120.0, 3.0, me)
	await _frames(3)
	var img := get_viewport().get_texture().get_image()
	img.save_png(_out)
	print("saved ", _out)
	get_tree().quit()
