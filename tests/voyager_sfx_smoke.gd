extends Node
## Headless test: every Voyager makes its own sound for each ability (Q, W,
## E, R) and its basic attack, offline and online. Run from the project folder:
##   godot --headless --path . res://tests/voyager_sfx_smoke.tscn
## Add `-- names=astronaut,beepis` to check only some. For each Voyager it
## starts a 2v2 with bots frozen, learns every rank, casts each ability at
## an enemy (or an ally for ally abilities) and attacks once, and checks
## Audio played "champions/<voyager>_<slot>". Online, each of those Game.fx
## events goes the way the server sends it (FxDirector.describe, encode,
## decode) into Audio.play_net_event, which must play the same sound. Prints PASS/FAIL lines; exits
## 1 on any failure.

var _failures := 0
var _heard: Array = []
var _names: PackedStringArray = []
var _events: Array = []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("names="):
			_names = a.substr(6).split(",")
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	Audio.enabled = true
	Audio.cull_distance = INF
	Audio.played.connect(func(s: String) -> void: _heard.append(s))
	Game.fx.connect(func(kind: String, unit, pos: Vector3, info: Dictionary) -> void:
		if kind in ["cast", "attack"] and unit == Game.player:
			_events.append([kind, unit, pos, info]))
	for d in ChampionSelect.find_champions():
		var id: String = d.resource_path.get_file().get_basename()
		if not _names.is_empty() and not id in _names:
			continue
		await _voyager(d, id)
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _voyager(d: ChampionData, id: String) -> void:
	Game.picked_champion = d
	Game.picked_team_size = 2
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(6)
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.process_mode = Node.PROCESS_MODE_DISABLED
	# No fog: the test stands Voyagers wherever it likes.
	Game.vision = null
	var p = Game.player
	var ally = null
	var enemy = null
	for u in Game.units:
		if u.is_champion and u != p:
			if u.team == p.team and ally == null:
				ally = u
			elif u.team != p.team and enemy == null:
				enemy = u
	while p.level < 18:
		p.gain_xp(p.xp_to_next())
	p.skill_points = 20
	for k in p.ability_order:
		while p.order_level_ability(k):
			pass
	var at := Vector3(-4, 0, 0)
	_put(ally, at + Vector3(0, 0, 2.0))
	# Basic attack first, before any cast can launch or pull us.
	_put(p, at)
	_put(enemy, at + Vector3(minf(p.attack_range * 0.8, 3.0), 0, 0))
	_heard.clear()
	_events.clear()
	p.order_attack(enemy)
	var own_attack := ""
	var waited := 0.0
	while waited < 2.0 and not (_heard.has(own_attack) and _events.any(func(e): return e[0] == "attack")):
		await _frames(1)
		waited += get_process_delta_time()
		# Its attack-look sound (tools/sfx_gen/kits/), or its older own
		# sound for Voyagers whose attacks switch with a form or gun.
		own_attack = Audio.voyager_attack_sound(p)
		if own_attack == "":
			own_attack = "champions/%s_attack" % id
	_check(_heard.has(own_attack), "%s's basic attack plays its own sound (%s)" % [d.display_name, own_attack])
	_check("attack" in FxDirector.SOUND_KINDS, "the server sends Voyager attacks to clients for their sound")
	var attack_sounds := [own_attack]
	if id == "strafe":
		attack_sounds.append_array(["champions/strafe_attack_left", "champions/strafe_attack_both"])
	_check(await _online_plays("attack", attack_sounds), "online, %s's basic attack plays its own sound" % d.display_name)
	p.stop()
	await _wait(0.4)
	for k in p.ability_order:
		# A timed leap from the slot before (Bivouac's Bounce) must land first:
		# nobody can cast mid-air.
		var settle := 0
		while (p.dashing or p.carry != null or p.pad_locked()) and settle < 180:
			await _frames(1)
			settle += 1
		for held in [ally, enemy]:
			if held.carry != null:
				held.carry.finish("test")  # still riding from the key before
		_put(p, at)
		_put(ally, at + Vector3(0, 0, 2.0))
		enemy.stun_time = 0.0
		p.stun_time = 0.0
		p.cooldowns[k] = 0.0
		p.mana = p.max_mana
		var a: AbilityData = p.abilities[k]
		var gap := minf(4.0, a.cast_range * 0.7) if a.is_kit() and a.cast_range > 0.0 else 4.0
		_put(enemy, at + Vector3(gap, 0, 0))
		if a.kind in ["lug_wrench", "controlled_demolition"]:
			_put(enemy, at + Vector3.RIGHT * 1.5)
		var aim: Vector3 = ally.global_position if a.kind.begins_with("ally_") or a.kind in ["belt_lend", "storm"] else enemy.global_position
		_heard.clear()
		_events.clear()
		# Mark-and-strike kits (Corvid) need a live, marked enemy, and can't
		# cast while still scattered from the slot before.
		enemy.hp = enemy.max_hp
		p.scatter_time = 0.0
		if "flock_by" in enemy:
			enemy.flock_by = p
			enemy.flock_stacks = maxi(enemy.flock_stacks, 1)
		if a.kind == "gather":
			# Gather pulls the caster's own debris: drop one near the enemy.
			p._debris_ready_at = 0.0
			p.drop_debris(enemy.global_position)
			await _frames(2)
		var stow_minion: Minion = null
		if a.kind in ["gut_hook", "jump_ship", "outer_door"]:
			# Keep the enemy visible and within melee cast range.
			_put(enemy, at + Vector3(1.6, 0, 0))
			aim = enemy.global_position
			await _wait(0.3)
		if a.kind == "stow":
			# Stow rides a lane minion: give her one to dive into.
			stow_minion = Minion.new()
			stow_minion.configure("melee", p.team)
			stow_minion.acquire_range = 0.0
			p.get_parent().add_child(stow_minion)
			stow_minion.global_position = at + Vector3(-1.5, 0, 0)
			stow_minion.set_process(false)
			aim = stow_minion.global_position
		if a.kind == "drawbar":
			preload("res://tests/coupler_fixture.gd").link_enemy(p, enemy)
		# An ability may hold its own Voyager in stasis for a while.
		for i in 40:
			if not p.in_stasis():
				break
			await _wait(0.1)
		var ok: bool = p.cast(k, aim)
		if ok and a.is_charged():
			# Hold-to-charge (Reel In): pressing starts the charge; let go (a tap).
			p.release_charge(aim)
		await _frames(3)
		if stow_minion != null:
			StowawayKit.leave(p, false)
			stow_minion.queue_free()
		if a.kind == "phase_change":
			await _wait(a.delay + 0.1)
		var want := "champions/%s_%s" % [id, Audio.form_slot(p, k.to_lower())]
		_check(ok and _heard.has(want), "%s %s (%s, %s) plays %s %s" % [d.display_name, k, a.display_name, a.kind, want, "" if ok else "(cast refused)"])
		_check(await _online_plays("cast", [want]), "online, %s %s plays %s" % [d.display_name, k, want])
		await _wait(a.duration + 0.1 if a.kind == "blowhole" else 0.4)
		if p.kit is HooAhnKit and k == "W":
			await _test_cannon(p, enemy)


## Hoo-Ahn's attack and three abilities in Cannon form, once Unfold is done.
## Folds it again for the rest.
func _test_cannon(p: Champion, enemy: Champion) -> void:
	await _wait(0.6)
	_heard.clear()
	p.order_attack(enemy)
	await _wait(1.0)
	_check(_heard.has("champions/hoo_ahn_attack_second"), "Cannon form's basic attack plays its own sound")
	p.stop()
	for k in ["Q", "E", "R"]:
		_heard.clear()
		_events.clear()
		p.mana = p.max_mana
		var ok: bool = p.cast(k, enemy.global_position)
		await _frames(3)
		var want: String = "champions/hoo_ahn_c" + k.to_lower()
		_check(ok and _heard.has(want), "Cannon form's %s plays %s" % [k, want])
		_check(await _online_plays("cast", [want]), "online, Cannon form's %s plays %s" % [k, want])
		await _wait(0.8)
	p.kit.recast(p.abilities.R, Vector3.INF)
	p.kit.set_form(false)
	await _wait(0.2)


## Sends the last Game.fx `kind` event the way the server does and checks the
## client plays `want` for it.
func _online_plays(kind: String, sounds: Array) -> bool:
	var found = null
	for e in _events:
		if e[0] == kind:
			found = e
	if found == null:
		return false
	# Let the offline copy of the sound go, so the mix cap doesn't block it.
	for c in Audio.get_children():
		if c is AudioStreamPlayer3D:
			c.queue_free()
	await _frames(1)
	var ev := FxDirector.describe(found[0], found[1], found[2], found[3])
	var msg := FxDirector.encode(ev, func(u): return 7 if u == found[1] else 0)
	var back := FxDirector.decode(msg, func(i: int): return found[1] if i == 7 else null)
	_heard.clear()
	Audio.play_net_event(back)
	return sounds.any(func(sound): return _heard.has(sound))


func _put(u, at: Vector3) -> void:
	if u == null:
		return
	if not u.alive:
		u.revive_now()
	u.global_position = Vector3(at.x, u.global_position.y, at.z)
	if "_last_pos" in u:
		u._last_pos = u.global_position
	u.move_target = null
	u.attack_target = null


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1
