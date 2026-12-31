extends Node
## Headless test for floating combat text (visuals/combat_text.gd). Run:
##   godot --headless --path . res://tests/combat_text_smoke.tscn
## 1. Rules: which events concern the local player (damage dealt by them or
##    their pet, damage they take, heals and shields given or received, their
##    own last hits) and that packed network events draw the same numbers.
## 2. In a 1v1 match: your hits show in their damage type's color, crits
##    end in "!", fast hits merge into one number, enemy-on-minion damage
##    shows nothing, damage you take is red "-N", heals "+N", shields "[+N]",
##    a last hit shows "+N gold" with the coin sound (and only the sound with
##    the popup turned off), damage numbers turn off, and a big fight never
##    puts more than MAX_POPUPS numbers on screen.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0
var _heard: Array = []


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	await _run()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _champ(team: int):
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team == team:
			return u
	return null


func _minion(team: int, pos: Vector3) -> Minion:
	var m := Minion.new()
	m.configure("melee", team)
	Game.world.add_child(m)
	m.global_position = pos
	return m


func _last_label(ct: CombatText) -> Label3D:
	var out: Label3D = null
	for c in ct.get_children():
		if c is Label3D and not c.is_queued_for_deletion():
			out = c
	return out


func _clear(ct: CombatText) -> void:
	for p in ct._popups.duplicate():
		ct._drop(p)


func _run() -> void:
	var old_numbers: bool = Display.damage_numbers
	var old_gold: bool = Display.gold_popups
	Display.damage_numbers = true
	Display.gold_popups = true
	_check_rules()
	await _check_match()
	Display.damage_numbers = old_numbers
	Display.gold_popups = old_gold


func _check_rules() -> void:
	print("== Rules")
	var me := Node3D.new()
	var ally := Node3D.new()
	var foe := Node3D.new()
	_check(CombatText.relevant(CombatText.KIND_DAMAGE, foe, me, me), "damage you deal concerns you")
	_check(CombatText.relevant(CombatText.KIND_DAMAGE, me, foe, me), "damage you take concerns you")
	_check(not CombatText.relevant(CombatText.KIND_DAMAGE, foe, ally, me), "an ally's damage doesn't")
	_check(CombatText.relevant(CombatText.KIND_HEAL, ally, me, me) and CombatText.relevant(CombatText.KIND_SHIELD, me, ally, me), "heals and shields you give or get concern you")
	_check(not CombatText.relevant(CombatText.KIND_HEAL, me, null, me), "regen (no source) doesn't")
	_check(CombatText.relevant(CombatText.KIND_GOLD, foe, me, me) and not CombatText.relevant(CombatText.KIND_GOLD, foe, ally, me), "only your own last hits show gold")
	_check(not CombatText.relevant(CombatText.KIND_DAMAGE, foe, me, null), "nothing shows without a local player (spectators)")
	var buf := PackedInt32Array()
	CombatText.pack(buf, CombatText.KIND_DAMAGE, Unit.DMG_ENERGY, Crits.SPELL, 77, 123.4, Vector3(-61.3, 0, 42.7))
	_check(buf.size() == 4 and buf[1] == 77 and buf[2] == 123, "an event packs into 4 ints")
	var xz := buf[3]
	_check(is_equal_approx(float(((xz >> 16) & 0xFFFF) - 32768) / 10.0, -61.3) and is_equal_approx(float((xz & 0xFFFF) - 32768) / 10.0, 42.7), "the position survives packing")
	_check((buf[0] & 0xF) == CombatText.KIND_DAMAGE and ((buf[0] >> 4) & 0xF) == Unit.DMG_ENERGY and ((buf[0] >> 8) & 0xF) == Crits.SPELL, "kind, damage type and crit survive packing")
	_check(DedicatedServer.PROTOCOL_VERSION >= 44, "protocol bumped for combat text")
	_check(ResourceLoader.exists("res://audio/sfx/last_hit_coin.wav") and Audio.MIX.has("last_hit_coin"), "the coin sound exists and is mixed")
	me.free()
	ally.free()
	foe.free()


func _check_match() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	var beepis: ChampionData = load("res://data/beepis.tres")
	var flashpoint: ChampionData = load("res://data/flashpoint.tres")
	var old_blue := setup.blue_team.duplicate()
	var old_red := setup.red_team.duplicate()
	setup.blue_team = [beepis]
	setup.red_team = [flashpoint]
	Game.picked_champion = beepis
	Game.picked_team_size = 1
	AbilityFx.force = true
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	setup.blue_team = old_blue
	setup.red_team = old_red
	for b in get_tree().root.find_children("*", "BotAI", true, false):
		b.queue_free()
	await _frames()
	Audio.enabled = true
	Audio.played.connect(func(s: String) -> void: _heard.append(s))

	print("\n== Match")
	var ct: CombatText = Game.world.get_node_or_null("CombatText")
	var me = Game.player
	var foe = _champ(Game.TEAM_RED)
	_check(ct != null and me != null and foe != null, "combat text is in the match world")
	if ct == null or me == null or foe == null:
		AbilityFx.force = false
		return
	# Keep everyone alive and out of each other's way.
	me.global_position = Vector3(0, 0, 30)
	foe.global_position = Vector3(3, 0, 30)
	foe.max_hp = 100000.0
	foe.hp = 100000.0
	me.max_hp = 100000.0
	me.hp = 100000.0
	# Numbers only show over units your team can see: let fog catch up
	# with the move before hitting.
	if Game.vision != null:
		Game.vision.rebuild()
	_clear(ct)

	foe.take_damage(100.0, me, Unit.DMG_KINETIC)
	var l := _last_label(ct)
	_check(l != null and ct._popups.size() == 1, "your hit draws a number")
	if l != null:
		_check(l.modulate.is_equal_approx(Color(DarkRelay.KINETIC_TEXT, 1.0)), "Kinetic damage is orange (%s)" % l.text)
	var first := int(l.text) if l != null else 0
	foe.take_damage(100.0, me, Unit.DMG_KINETIC)
	_check(ct._popups.size() == 1 and l != null and int(l.text) > first, "a quick second hit merges into it (%d -> %s)" % [first, l.text if l != null else "?"])
	foe.take_damage(100.0, me, Unit.DMG_ENERGY)
	var le := _last_label(ct)
	_check(ct._popups.size() == 2 and le != null and le.modulate.is_equal_approx(Color(DarkRelay.ENERGY_TEXT, 1.0)), "Energy damage gets its own violet number")
	foe.take_damage(100.0, me, Unit.DMG_TRUE)
	var lt := _last_label(ct)
	_check(lt != null and lt.modulate.is_equal_approx(Color(DarkRelay.TRUE_TEXT, 1.0)), "true damage is white")
	_clear(ct)
	Unit.pending_crit = Crits.ATTACK
	foe.take_damage(150.0, me, Unit.DMG_KINETIC)
	Unit.pending_crit = Crits.NONE
	var lc := _last_label(ct)
	_check(lc != null and lc.text.ends_with("!") and lc.font_size == CombatText.SIZE_CRIT, "a crit is bigger and ends in \"!\" (%s)" % (lc.text if lc != null else "none"))
	_clear(ct)

	var m := _minion(Game.TEAM_BLUE, Vector3(-3, 0, 30))
	await _frames()
	m.take_damage(20.0, foe, Unit.DMG_KINETIC)
	_check(ct._popups.size() == 0, "an enemy hitting your minion shows nothing")
	me.take_damage(80.0, foe, Unit.DMG_ENERGY)
	var lh := _last_label(ct)
	_check(lh != null and lh.text.begins_with("-") and lh.modulate.is_equal_approx(Color(DarkRelay.HURT_TEXT, 1.0)), "damage you take is red \"-N\" (%s)" % (lh.text if lh != null else "none"))
	_clear(ct)
	me.heal(60.0, me)
	var lhe := _last_label(ct)
	_check(lhe != null and lhe.text == "+60" and lhe.modulate.is_equal_approx(Color(DarkRelay.HEAL_TEXT, 1.0)), "a heal is green \"+N\" (%s)" % (lhe.text if lhe != null else "none"))
	_clear(ct)
	me.heal(5.0)
	_check(ct._popups.size() == 0, "regen with no source shows nothing")
	me.grant_shield(90.0, 3.0, me)
	var ls := _last_label(ct)
	_check(ls != null and ls.text == "[+90]", "a shield shows \"[+N]\" (%s)" % (ls.text if ls != null else "none"))
	_clear(ct)

	print("\n== Last hits")
	var red_m := _minion(Game.TEAM_RED, Vector3(1, 0, 32))
	await _frames()
	_heard.clear()
	var gold0: int = me.gold
	red_m.take_damage(99999.0, me, Unit.DMG_KINETIC)
	var texts := _texts(ct)
	var gold_text := ""
	for t in texts:
		if str(t).ends_with(" Gold"):
			gold_text = t
	var paid: int = me.gold - gold0
	_check(gold_text != "" and int(gold_text.trim_prefix("+")) == paid, "a minion last hit shows \"%s\" (gold went up %d)" % [gold_text, paid])
	_check(_heard.has("last_hit_coin"), "and plays the coin sound %s" % [_heard])
	_clear(ct)
	var red_m2 := _minion(Game.TEAM_RED, Vector3(1, 0, 33))
	await _frames()
	red_m2.take_damage(99999.0, foe, Unit.DMG_KINETIC)
	_check(not _texts(ct).any(func(t): return str(t).ends_with(" Gold")), "someone else's last hit shows no gold")
	_clear(ct)
	Display.gold_popups = false
	var red_m3 := _minion(Game.TEAM_RED, Vector3(1, 0, 34))
	await _frames()
	_heard.clear()
	red_m3.take_damage(99999.0, me, Unit.DMG_KINETIC)
	_check(not _texts(ct).any(func(t): return str(t).ends_with(" Gold")) and _heard.has("last_hit_coin"), "with gold popups off, only the coin sound plays")
	Display.gold_popups = true
	_clear(ct)
	foe.hp = 10.0
	gold0 = me.gold
	foe.take_damage(99999.0, me, Unit.DMG_TRUE)
	var champ_gold := ""
	for t in _texts(ct):
		if str(t).ends_with(" Gold"):
			champ_gold = t
	_check(champ_gold != "" and int(champ_gold.trim_prefix("+")) == me.gold - gold0, "a Voyager takedown shows its kill gold (%s)" % champ_gold)
	_clear(ct)

	print("\n== Clutter")
	Display.damage_numbers = false
	var red_m4 := _minion(Game.TEAM_RED, Vector3(4, 0, 36))
	await _frames()
	red_m4.take_damage(1.0 + 5.0, me, Unit.DMG_TRUE)
	_check(ct._popups.size() == 0, "with damage numbers off, hits show nothing")
	Display.damage_numbers = true
	var crowd := []
	for i in 40:
		var cm := _minion(Game.TEAM_RED, Vector3(-20 + i, 0, 40))
		cm.max_hp = 100000.0
		cm.hp = 100000.0
		crowd.append(cm)
	await _frames()
	for cm in crowd:
		cm.take_damage(30.0, me, Unit.DMG_KINETIC)
		cm.take_damage(30.0, me, Unit.DMG_ENERGY)
	_check(ct._popups.size() <= CombatText.MAX_POPUPS, "80 hits in a fight keep at most %d numbers up (%d)" % [CombatText.MAX_POPUPS, ct._popups.size()])
	await get_tree().create_timer(CombatText.GOLD_LIFE + 0.2).timeout
	_check(ct._popups.size() == 0, "numbers fade away")

	print("\n== Network")
	var target := _minion(Game.TEAM_RED, Vector3(4, 0, 30)) # short of the brush at x = 5.5
	await _frames()
	var buf := PackedInt32Array()
	CombatText.pack(buf, CombatText.KIND_DAMAGE, Unit.DMG_ENERGY, 0, 5, 42.0, target.global_position)
	CombatText.pack(buf, CombatText.KIND_GOLD, 0, 0, 999, 21.0, Vector3(9, 0, 9))
	ct.show_packed(buf, func(id: int): return target if id == 5 else null)
	var net_texts := _texts(ct)
	_check(net_texts.has("42") and net_texts.has("+21 Gold"), "packed events from the server draw the same numbers %s" % [net_texts])
	_clear(ct)
	# The server queues each player only their own events.
	var ds := DedicatedServer.new()
	ds.is_server = true
	ds.world = Game.world
	ds._peers = {11: {"champ": me}, 12: {"champ": foe}}
	target.set_meta("net_id", 5)
	Game.fx.connect(ds._on_game_fx)
	target.take_damage(10.0, me, Unit.DMG_KINETIC)
	var m5 := _minion(Game.TEAM_BLUE, Vector3(7, 0, 30))
	m5.take_damage(10.0, target, Unit.DMG_KINETIC)
	Game.fx.disconnect(ds._on_game_fx)
	var mine: PackedInt32Array = ds._combat_text.get(11, PackedInt32Array())
	_check(mine.size() == 4 and mine[1] == 5, "the server queues your hit for you only (%d ints for you, %d for the enemy)" % [mine.size(), ds._combat_text.get(12, PackedInt32Array()).size()])
	_check(not ds._combat_text.has(12), "the enemy player gets nothing for a hit that isn't theirs")
	ds.free()
	AbilityFx.force = false


## The texts `ct` has on screen, oldest first.
func _texts(ct: CombatText) -> Array:
	var out := []
	for p in ct._popups:
		if is_instance_valid(p.label):
			out.append(p.label.text)
	return out
