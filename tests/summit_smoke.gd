extends Node3D
## Exercise the real cast, hit, interrupt, snapshot and talent paths.
var failures := 0
var axe_strikes := 0

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func spawn(file: String, side: int, at: Vector3) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/" + file + ".tres"), side)
	add_child(c)
	c.position = at
	c.spawn_point = Vector3(-35, 0, -35)
	return c


func latest(cls):
	for i in range(get_child_count() - 1, -1, -1):
		if is_instance_of(get_child(i), cls):
			return get_child(i)
	return null


func check_peak_snapshot(s: Champion) -> void:
	Game.presentation = true
	var puppet := spawn("summit", s.team, Vector3(-40, 0, -40))
	puppet.puppet = true
	var client := ClientWorld.new()
	client.net = DedicatedServer.new()
	client.net.my_team = s.team
	client._units[1] = puppet
	var cache := {}
	# Crew Transfer supplies no cast ability. Receive that snapshot first.
	var rider := spawn("summit", s.team, Vector3.ZERO)
	rider.start_long_jump(Vector3.RIGHT, 1.5)
	var ride := DedicatedServer._quantize_row(1, rider)
	client._on_snapshot(0, DedicatedServer.unpack_rows(DedicatedServer._pack_row(ride, DedicatedServer.ROW_ALL), cache), {})
	puppet.model._pose_r(0.31, puppet)
	check(not rider.hidden_in_peak_drop() and not puppet.hidden_in_peak_drop() and puppet.model._r_phase == 0, "Crew Transfer does not trigger Peak Drop locally or on a puppet")
	var landings := []
	var listen := func(kind, who, _pos, _info):
		if kind == "landed" and who == rider:
			landings.append(kind)
	Game.fx.connect(listen)
	rider._tick_long_jump(1.51)
	Game.fx.disconnect(listen)
	check(landings.size() == 1, "Crew Transfer gives Summit the normal landing effect")
	rider.free()
	var legacy := cache[1] as Array
	legacy = legacy.duplicate()
	legacy[11] = 0
	client._on_snapshot(0, [legacy], {})
	check(puppet.hidden_in_peak_drop(), "unmarked recordings keep Summit's original airborne pose")
	var row := DedicatedServer._quantize_row(1, s)
	var bytes := DedicatedServer._pack_row(row, DedicatedServer.ROW_ALL)
	client._on_snapshot(0, DedicatedServer.unpack_rows(bytes, cache), {})
	puppet._process(0.0)
	var minimap := Minimap.new()
	minimap.champ = s
	check(not puppet._bar_root.visible and not puppet._name_label.visible and not minimap._visible(puppet), "an ally's full airborne snapshot hides HUD and map dot")
	check(not puppet._stasis_shell.visible and not StatusFx.active(puppet).has("stasis"), "an airborne puppet hides both stasis visuals")
	puppet.model._pose_r(0.31, puppet)
	puppet.model._pose_r(4.0, puppet)
	check(not puppet.model.hips.visible and puppet.model._r_phase == 2, "a mid-jump snapshot drives the model without a cast or fallback timeout")
	s._tick_long_jump(1.51)
	var landed := DedicatedServer._quantize_row(1, s)
	bytes = DedicatedServer._pack_row(landed, DedicatedServer._changed_mask(landed, row))
	client._on_snapshot(0, DedicatedServer.unpack_rows(bytes, cache), {})
	puppet.model._pose_r(0.01, puppet)
	puppet.model._pose_r(0.01, puppet)
	puppet._process(0.0)
	check(puppet._bar_root.visible and puppet._name_label.visible and minimap._visible(puppet) and puppet.model.hips.visible, "landing delta restores the puppet and starts its landing pose")
	minimap.free()
	Game.presentation = false
	client.net.free()
	client.free()
	puppet.free()


## The bot doesn't swing Axe Drop at towers (it can't hurt them) and doesn't
## leap onto Voyagers under an enemy tower or while low.
func check_bot_safety() -> void:
	var at := Vector3(80, 0, 80)
	var s := spawn("summit", 0, at)
	for k in ["Q", "W", "E", "R"]:
		s.ranks[k] = 1
	s.mana = s.max_mana
	var bot := BotAI.new()
	bot.champ = s
	var tower := Tower.new()
	tower.configure(1)
	add_child(tower)
	tower.set_process(false)
	tower.position = at + Vector3(2.5, 0, 0)
	check(not bot._try_summit("W", s.abilities.W, 1.0) and s.cooldowns.W == 0.0, "bot won't Axe Drop a tower")
	var nearby := spawn("glass", 1, at + Vector3(2.0, 0, -1.0))
	check(bot._try_summit("W", s.abilities.W, 1.0), "bot still Axe Drops a Voyager by the tower")
	nearby.free()
	var a := spawn("glass", 1, at + Vector3(3.5, 0, 0))
	var b := spawn("glass", 1, at + Vector3(3.5, 0, 1.0))
	for u in [a, b]:
		u.set_process(false)
	check(not bot._try_summit("E", s.abilities.E, 1.0) and s.cooldowns.E == 0.0, "bot won't Bound onto Voyagers under their tower")
	check(bot._try_summit("Q", s.abilities.Q, 0.3), "Rockfall (Q) isn't held back by the leap guards, even low and by a tower")
	tower.free()
	check(not bot._try_summit("E", s.abilities.E, 0.3) and s.cooldowns.E == 0.0, "bot won't Bound in below half health")
	check(bot._try_summit("E", s.abilities.E, 1.0), "bot Bounds onto grouped Voyagers away from towers")
	bot.free()


func _ready() -> void:
	Game.reset()
	Game.world = self
	Game.presentation = false
	var s := spawn("summit", 0, Vector3.ZERO)
	var center := spawn("glass", 1, Vector3(6, 0, 0))
	var outer := spawn("glass", 1, Vector3(6, 0, 2.0))
	var beyond := spawn("glass", 1, Vector3(6, 0, 3.7))
	var q: AbilityData = s.abilities.Q
	var w: AbilityData = s.abilities.W
	var e: AbilityData = s.abilities.E
	var r: AbilityData = s.abilities.R
	Game.fx.connect(func(kind, _unit, _pos, _info):
		if kind == "axe_drop_strike":
			axe_strikes += 1)
	var hp0 := center.hp
	AbilityRunner.execute(s, q, center.position)
	var zone: AreaEffect = latest(AreaEffect)
	zone._process(0.49)
	check(center.hp == hp0, "Rockfall waits for the telegraph")
	zone._process(0.02)
	check(center.hp < hp0 and is_equal_approx(center.stun_time, 0.75) and center.slow_time == 0.0, "center hit stuns without a slow")
	check(outer.hp < hp0 and outer.stun_time == 0.0 and is_equal_approx(outer.slow_pct, 0.5) and is_equal_approx(outer.slow_time, 1.5), "outer ring damages and slows")
	check(beyond.hp == hp0, "outside target is untouched")
	center.position = Vector3(3,0,1.4)
	outer.position = Vector3(-1,0,0)
	beyond.position = Vector3(2,0,1.6)
	var before := [center.hp, outer.hp, beyond.hp]
	AbilityRunner.execute(s, w, Vector3.RIGHT * 4)
	var slam: ConeEffect = latest(ConeEffect)
	slam._process(0.24)
	check(center.hp == before[0], "Axe Drop winds up")
	slam._process(0.02)
	check(center.hp < before[0] and outer.hp == before[1] and beyond.hp < before[2], "Axe Drop includes a body overlapping its side and misses a body behind it")
	check(axe_strikes == 1, "one completed Axe Drop emits one crack")
	for interrupt in ["death", "stun", "silence"]:
		var interrupted_hp := center.hp
		AbilityRunner.execute(s, w, Vector3.RIGHT * 4)
		slam = latest(ConeEffect)
		slam._process(0.12)
		if interrupt == "death":
			s.alive = false
		elif interrupt == "stun":
			s.apply_stun(0.5)
		else:
			s.silence_time = 0.5
		slam._process(0.14)
		check(center.hp == interrupted_hp and axe_strikes == 1, "Axe Drop cancels damage and crack on " + interrupt)
		s.alive = true
		s.silence_time = 0.0
		s.stun_time = 0.0
	center.position = Vector3.RIGHT * 5
	center.stun_time = 0
	hp0 = center.hp
	AbilityRunner.execute(s, e, Vector3.RIGHT * 20)
	s._tick_dash(0.39)
	check(s.dashing, "Bound is airborne before 0.4 seconds")
	s._tick_dash(0.02)
	latest(AreaEffect)._process(0.01)
	check(is_equal_approx(s.position.x, 5) and is_equal_approx(center.stun_time, 0.5) and center.hp == hp0, "Bound caps travel at five meters and stuns without damage")
	check(s.call_for_help_time > 0, "Bound triggers the normal champion hit pipeline")
	center.stun_time = 0
	center.parry_time = 1
	center.parry_stun = 0.5
	AbilityRunner.execute(s, e, s.position)
	s._tick_dash(0.2)
	check(s.dashing, "a stationary Bound waits for its air time")
	s._tick_dash(0.21)
	latest(AreaEffect)._process(0.01)
	check(not s.dashing and center.stun_time == 0 and center.parry_time == 0 and s.stun_time > 0, "Parry blocks Bound and stuns Summit")
	var status := StatusFx.new()
	status.unit = s
	add_child(status)
	var jumping := status._build("jumping")
	check(not jumping.get_children().any(func(n): return n is StatusFx.Launch), "Summit model owns the Peak Drop pose")
	status.queue_free()
	s.position = Vector3.ZERO
	center.position = Vector3.RIGHT * 20
	center.stun_time = 0
	AbilityRunner.execute(s, r, Vector3.RIGHT * 40)
	zone = latest(AreaEffect)
	check(s.in_stasis() and not s.targetable and is_equal_approx(s.jump_time, 1.5) and not zone.show_all and zone.warning_lead == 0.75, "Peak Drop blocks action and schedules a vision-limited final warning")
	zone._process(1.49)
	check(center.hp == hp0, "Peak Drop waits for the fall")
	zone._process(0.02)
	check_peak_snapshot(s)
	check(is_equal_approx(s.position.x,20) and s.targetable and center.hp < hp0 and center.stun_time >= 0.99, "Peak Drop caps at 20 meters and knocks up on impact")
	s.hp = s.max_hp * 0.41
	s.take_damage(s.max_hp * 0.03, null, Unit.DMG_TRUE)
	check(s.second_wind_active and is_equal_approx(s.shield,150 + s.max_hp * 0.08) and s.shield_time == 4.0 and s.haste_time == 3.0 and s.haste_move_pct == 0.2, "Second Wind grants shield and haste at the threshold")
	check(DedicatedServer._flags_of(s) & DedicatedServer.FLAG_UNIT_MODE != 0, "the snapshot carries Second Wind")
	hp0 = s.hp
	s._simulate(1.0)
	check(is_equal_approx(s.hp - hp0, s.hp_regen * 3.5), "Second Wind multiplies total regeneration by 3.5")
	s._simulate(4.0)
	check(not s.second_wind_active and is_equal_approx(s.passive_cooldown_left, 85.0), "five seconds end the buff while its 90-second cooldown continues")
	s.hp = s.max_hp * 0.41
	s.shield = 0
	s.take_damage(s.max_hp * 0.03, null, Unit.DMG_TRUE)
	check(not s.second_wind_active and s.shield == 0, "a second threshold crossing cannot bypass the cooldown")
	var expect := [["Q","inner_radius",1.6],["Q","slow_duration",2.5],["W","slow_pct",0.5],["P","cooldown",60.0],["E","cast_range",7.0],["E","stun_duration",0.85],["R","cast_range",28.0],["R","slow_field_duration",2.0]]
	for i in expect.size():
		var tier: TalentTier = s.data.talents[i / 2]
		var opt: TalentOption = tier.options[i % 2]
		var row: Array = expect[i]
		if row[0] == "P":
			check(is_equal_approx(s.data.passive.cooldown + float(opt.passive_mods.cooldown), row[2]), opt.display_name)
		else:
			var mods := {}
			opt.add_mods_for(row[0], mods)
			var modded: AbilityData = s.abilities[row[0]].at_rank(1,mods)
			check(is_equal_approx(modded.get(row[1]), row[2]), opt.display_name)
			if opt.display_name == "Avalanche":
				AbilityRunner.execute(s, modded, s.position)
				latest(AreaEffect)._process(1.51)
				var field: FieldEffect = latest(FieldEffect)
				check(field != null and field.ability.slow_pct == 0.5 and field.ability.radius == 3.0, "Avalanche creates its slowing field")
	check_bot_safety()
	print("Summit failures: ", failures)
	get_tree().quit(1 if failures else 0)
