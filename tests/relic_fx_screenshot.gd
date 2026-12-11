extends Node
## Screenshots each relic's visual cue (visuals/relic_fx.gd) on Relay Prime,
## triggered through the real relic code. Needs a display:
##   godot --path . --resolution 1600x900 res://tests/relic_fx_screenshot.tscn -- /tmp/shots

var _dir := "user://"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
	_start.call_deferred()


func _start() -> void:
	get_tree().current_scene = null
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(30)
	var hud: Hud = get_tree().root.find_children("*", "Hud", true, false)[0]
	hud._set_help_expanded(false)
	var me: Champion = Game.player
	var ally: Champion = null
	var foes: Array = []
	for u in Game.units:
		if u is Champion and u != me:
			if u.team == me.team and ally == null:
				ally = u
			elif u.team != me.team:
				foes.append(u)
	for u in Game.units:
		if u is Champion:
			u.set_process(false)  # hold still for the pictures
	var base := Vector3(0, 0, 0)
	me.global_position = base
	ally.global_position = base + Vector3(-2.5, 0, 1.5)
	foes[0].global_position = base + Vector3(2.5, 0, 1.0)
	foes[1].global_position = base + Vector3(4.5, 0, 2.0)
	if Game.camera is CameraRig:
		Game.camera.global_position = Vector3(base.x, Game.camera.global_position.y, base.z + 0)
	await _frames(60)
	Game.vision = null  # show the enemy-side cues too
	for f in foes:
		f.visible = true
	await _frames(5)
	var give := func(id: String):
		me.relic = Relics.by_id(id)
		me.relic_tier = 3
		me.relic_ready_at = 0.0
		me.recalculate_stats()
	var shots := [
		["won", func(): give.call("railcharge"); Game.emit_fx("relic", me, null, {"relic": me.relic, "cue": "won"})],
		["railcharge", func():
			give.call("railcharge")
			me.relic_counter = 0
			for i in 3:
				Relics.on_attack(me, foes[0])],
		["singularity_lens", func():
			give.call("singularity_lens")
			var a := AbilityData.new()
			a.kind = "area"
			Relics.on_ability_hit(me, foes[0], a)],
		["phase_drive_opener", func():
			give.call("phase_drive")
			me.set_meta("phase_combat_at", -INF)
			Relics.on_attack_landed(me, foes[0], 10.0)],
		["phase_drive_reset", func():
			give.call("phase_drive")
			me.cooldowns["Q"] = 8.0
			me.on_assist(foes[0])],
		["gravity_anchor", func(): give.call("gravity_anchor"); Relics.use_active(me)],
		["bastion_field", func(): give.call("bastion_field"); Relics.on_cc(me, foes[0])],
		["momentum_core", func(): give.call("momentum_core"); me.relic_stack = 0.0; Relics.on_damaged(me, 5000.0)],
		["hull_plating", func(): give.call("hull_plating"); me.shield = 0.0; Relics.on_damaged(me, 300.0)],
		["resonance_prism", func(): give.call("resonance_prism"); ally.set_meta("resonance_prism_ready", -INF); Relics.on_support(me, ally, "heal")],
	]
	for s in shots:
		await _skip_real(1.2)
		# The cloud renderer draws ~1 frame a second: slow game time so the
		# shot lands near each cue's peak (about 0.1 s in).
		Engine.time_scale = 0.05
		(s[1] as Callable).call()
		await _frames(2)
		await _shot("relic_fx_%s.png" % s[0])
		Engine.time_scale = 1.0
		await _skip_real(0.6)
		await _shot("relic_fx_%s_late.png" % s[0])
	get_tree().quit()


func _skip_real(secs: float) -> void:
	await get_tree().create_timer(secs).timeout


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir.path_join(file))
	print("saved ", file)
