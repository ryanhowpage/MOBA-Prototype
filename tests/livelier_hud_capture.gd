extends Node
## Films the livelier HUD in a staged fight on Relay Prime: lost health that
## drains off the bars, abilities that light up when they come back, a ready
## ultimate's glow, then a Double Kill, a Triple Kill and a team wipe. Needs a
## window (not --headless). From the project folder:
##   godot --path . --fixed-fps 15 --resolution 1280x720 res://tests/livelier_hud_capture.tscn -- out=/tmp/hud
## Options: out= (folder), me= (your Voyager's file name in data/), every=N
## (save only each Nth picture). Turn the pictures into a clip with ffmpeg.

var _out := "/tmp/hud"
var _me := "corona"
var _every := 1


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("me="):
			_me = a.substr(3)
		elif a.begins_with("every="):
			_every = int(a.substr(6))
	DirAccess.make_dir_recursive_absolute(_out)
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	get_tree().current_scene = null
	Game.picked_champion = load("res://data/%s.tres" % _me)
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	# The loading screen waits for drawn frames; draw them small.
	get_viewport().scaling_3d_scale = 0.25
	while Game.player == null or not get_tree().root.find_children("*", "MatchLoading", true, false).is_empty():
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = false
	for i in 8:
		await get_tree().process_frame
	print("match up after %d ms" % Time.get_ticks_msec())
	for n in get_tree().root.find_children("*", "", true, false):
		if n is BotAI or n is JungleAI:
			n.queue_free()
	var hud: Hud = get_tree().root.find_children("*", "Hud", true, false)[0]
	hud._set_help_expanded(false)
	hud._feed.clear_lines()
	hud._kill_banner._age = 10.0
	Game.match_time = 900.0
	var me = Game.player
	var mates := Game.voyagers.filter(func(u) -> bool: return u.team == me.team and u != me)
	var foes := Game.voyagers.filter(func(u) -> bool: return u.team != me.team)
	var spot := Vector3(0, 0, 0)
	me.global_position = spot + Vector3(-3.0, 0, 1.5)
	hud._talents.set_process(false)
	hud._talents.hide()
	for i in mates.size():
		mates[i].global_position = spot + Vector3(-4.0 - i % 2 * 2.0, 0, -2.5 + i * 2.2)
	for i in foes.size():
		foes[i].global_position = spot + Vector3(2.0 + i % 2 * 2.5, 0, -3.5 + i * 1.9)
	for u in Game.voyagers:
		u.level = Champion.max_level()
		u.recalculate_stats()
		u.hp = u.max_hp
	me.skill_points = 0
	for key in me.ability_order:
		me.ranks[key] = me.max_rank(key)
	me.mana = me.max_mana
	me.cooldowns.Q = 2.4
	me.cooldowns.W = 3.6
	me.cooldowns.E = 9.0
	me.cooldowns.R = 4.6
	# Everyone stands their ground.
	var stand := {}
	for u in Game.voyagers:
		stand[u] = u.global_position
	for i in 20:
		await get_tree().process_frame
	get_viewport().scaling_3d_scale = 1.0
	# Second -> what happens then.
	var hit := func(u, share: float, by) -> void: u.take_damage(u.max_hp * share, by, Unit.DMG_TRUE)
	var plan := [
		[0.6, func() -> void: hit.call(me, 0.22, foes[0])], [1.3, func() -> void: hit.call(foes[0], 0.35, me)],
		[1.9, func() -> void: hit.call(me, 0.28, foes[1])], [2.2, func() -> void: hit.call(foes[1], 0.5, me)],
		[3.0, func() -> void: hit.call(foes[2], 0.4, me)], [5.2, func() -> void: hit.call(foes[0], 2.0, me)],
		[6.0, func() -> void: hit.call(foes[1], 2.0, me)], [8.0, func() -> void: hit.call(foes[2], 2.0, me)],
		[9.5, func() -> void: hit.call(foes[3], 2.0, mates[0])], [11.6, func() -> void: hit.call(foes[4], 2.0, mates[0])]]
	var t := 0.0
	var n := 0
	while t < 15.5:
		# With every=N the pictures between aren't drawn, so particles and
		# shader time run slow there: use every=1 for the real clip.
		RenderingServer.render_loop_enabled = n % _every == 0
		await get_tree().process_frame
		t += get_process_delta_time()
		for u in stand:
			if u.alive and not u.is_queued_for_deletion() and t < 14.0 and u.respawn_left <= 0.0:
				u.global_position = stand[u]
				u.move_target = null
		while not plan.is_empty() and t >= plan[0][0]:
			plan.pop_front()[1].call()
		if n % _every == 0:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(_out.path_join("%04d.jpg" % n), 0.93)
		n += 1
	get_tree().quit()
