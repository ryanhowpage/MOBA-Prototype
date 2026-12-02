extends Node
## Headless test for item actives. Run from the project folder:
##   godot --headless --path . res://tests/active_items_smoke.tscn
## 1. Ion Lance, Burst Capacitor and Amplifier Array load with actives, and
##    the shop allows at most ShopRules.max_active_items (2) of them.
## 2. Active items fire from their inventory slot keys; each has
##    a fixed cooldown that ability haste doesn't shorten and that survives
##    selling and rebuying.
## 3. Each active does its job: Ion Lance damages and slows the first enemy,
##    Burst Capacitor gives attack and move speed, Amplifier Array gives an
##    ally attack speed and bonus damage on attacks and ability hits.
## 4. Actives work while silenced but not while stunned or dead.
## 5. Bots skip an active item on their build once they hold the limit, and
##    use their actives in a fight.
## Exits 1 on any failure.

var _failures := 0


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


func _key(k: Key) -> void:
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		ev.keycode = k
		ev.pressed = pressed
		Input.parse_input_event(ev)
	Input.flush_buffered_events()
	await _frames(3)


func _start_match(keep_bots := false) -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	if not keep_bots:
		for n in get_tree().root.find_children("*", "BotAI", true, false):
			n.queue_free()
	await _frames(1)


func _put(c, p: Vector3) -> void:
	c.global_position = p
	c._last_pos = p
	c.stop()


## Clears `c`'s items and gives it `ids` straight into its slots.
func _give(c, ids: Array) -> void:
	for i in Inventory.ITEM_SLOTS:
		c.inventory.slots[i] = null
	for id in ids:
		c.inventory.add(Shop.get_item(id))
	c.inventory.active_cooldowns = {}
	c.inventory.notify_changed()


func _run() -> void:
	print("\n== Data")
	var lance := Shop.get_item("ion_lance")
	var burst := Shop.get_item("burst_capacitor")
	var amp := Shop.get_item("amplifier_array")
	for it in [lance, burst, amp]:
		_check(it != null and it.active != null and it.active.cooldown > 0.0 and it.icon != null,
				"%s loads with an active and an icon" % (it.id if it != null else "?"))
	_check(Shop.rules().max_active_items == 2, "two active items allowed")
	_check(not InputMap.has_action("item_active_1") and not InputMap.has_action("item_active_2"), "legacy active actions are absent")

	await _start_match()
	var me: Champion = Game.player
	var blue := Game.TEAM_BLUE
	var allies: Array = Game.units.filter(func(u): return u.is_champion and u.team == blue and u != me)
	var foes: Array = Game.units.filter(func(u): return u.is_champion and u.team != blue)
	var ally: Champion = allies[0]
	var foe: Champion = foes[0]

	print("\n== Shop limit")
	_give(me, [])
	_put(me, me.spawn_point)
	me.gold = 20000
	_check(me.order_buy("amplifier_array"), "buy Amplifier Array")
	_check(me.order_buy("burst_capacitor"), "buy Burst Capacitor")
	var why := Shop.why_cannot_buy(me, lance)
	_check(why.contains("active") and not me.order_buy("ion_lance"), "third active refused (%s)" % why)
	_check(me.order_buy("blazing_codex"), "a passive item still buys")
	_check(me.inventory.active_items() == [amp, burst], "held actives follow slot order")
	var hud: Hud = get_tree().current_scene.find_children("*", "Hud", true, false)[0]
	hud._shop._select(lance, -1)
	_check(hud._shop._d_desc.text.contains("its slot's key"), "an unowned active describes its slot key")
	hud._shop._select(burst, -1)
	_check(hud._shop._d_desc.text.contains("Active (2)"), "an owned active shows its actual slot key")
	_check(me.can_use_active(0) and me.can_use_active(1), "both start ready")
	_check(not me.can_use_active(2), "no third button")

	print("\n== Burst Capacitor (slot key)")
	_put(me, Vector3(0, me.global_position.y, 0))
	await _key(KEY_2)
	_check(me.haste_time > 3.5 and is_equal_approx(me.haste_attack_pct, 0.4), "Slot 2: +40%% attack speed for 4 s (%.2f for %.1f s)" % [me.haste_attack_pct, me.haste_time])
	var cd := me.inventory.active_cooldown(burst)
	_check(cd > 74.0 and cd <= 75.0, "75 s cooldown starts (%.1f)" % cd)
	_check(not me.use_active(1, me.global_position), "can't use it again while cooling")

	print("\n== Amplifier Array")
	_put(ally, Vector3(4, me.global_position.y, 0))
	var bonus := 20.0 + 0.25 * me.ability_power
	var plain := ally.attack_damage
	_check(me.use_active(0, ally.global_position), "Amplifier Array on an ally")
	_check(is_equal_approx(ally.amplify_bonus(), bonus), "ally gets %.1f bonus per hit (%.1f)" % [bonus, ally.amplify_bonus()])
	_check(ally.haste_time > 4.5 and is_equal_approx(ally.haste_attack_pct, 0.25), "ally gets +25% attack speed")
	_check(is_equal_approx(ally._attack_damage_against(foe), plain + bonus), "ally's attacks carry the bonus")
	_check(is_zero_approx(me.amplify_bonus()), "the caster isn't amplified when it picks an ally")
	_put(foe, Vector3(8, me.global_position.y, 0))
	foe.shield = 0.0
	var hp0 := foe.hp
	AbilityRunner.hit(ally, foe, 10.0, null)
	var with_bonus := hp0 - foe.hp
	foe.hp = hp0
	ally.amplify_time = 0.0
	AbilityRunner.hit(ally, foe, 10.0, null)
	var without := hp0 - foe.hp
	foe.hp = hp0
	_check(with_bonus > without + 1.0, "ability hits carry the bonus (%.1f vs %.1f landed)" % [with_bonus, without])

	print("\n== Cooldowns and haste")
	_give(me, [])
	_put(me, me.spawn_point)
	me.ability_haste = 0.0
	_check(me.order_buy("ion_lance"), "buy Ion Lance")
	_check(me.inventory.active_item(0) == lance, "Ion Lance is the first held active")
	me.ability_haste = 200.0
	me.use_active(0, me.global_position + Vector3(5, 0, 0))
	await _frames(2)
	cd = me.inventory.active_cooldown(lance)
	_check(cd > 59.0, "ability haste doesn't shorten it (%.1f)" % cd)
	var slot := me.inventory.slots.find(lance)
	_check(me.order_sell(slot) and me.order_buy("ion_lance"), "sell and rebuy")
	_check(me.inventory.active_cooldown(lance) > 58.0, "cooldown survives a rebuy")
	me.recalculate_stats()

	print("\n== Ion Lance")
	me.inventory.active_cooldowns = {}
	_put(me, Vector3(0, me.global_position.y, 0))
	_put(foe, Vector3(6, me.global_position.y, 0))
	for u in Game.units:
		if u != me and u != foe and not u.is_structure and u.alive and Game.flat_dist(u.global_position, me.global_position) < 14.0:
			_put(u, u.global_position + Vector3(0, 0, 30))
	foe.shield = 0.0
	hp0 = foe.hp
	_check(me.use_active(0, foe.global_position), "fire Ion Lance at an enemy")
	for i in 60:
		await _frames(1)
		if foe.hp < hp0:
			break
	_check(foe.hp < hp0, "the bolt hits (%.0f -> %.0f)" % [hp0, foe.hp])
	_check(foe.is_slowed(), "and slows")

	print("\n== Silence, stun, death")
	me.inventory.active_cooldowns = {}
	me.apply_silence(2.0)
	_check(me.can_use_active(0), "usable while silenced")
	me.apply_stun(1.0)
	_check(not me.can_use_active(0), "not while stunned")
	me.stun_time = 0.0
	me.silence_time = 0.0
	me.take_damage(99999.0, foe)
	_check(not me.alive and not me.can_use_active(0), "not while dead")

	print("\n== Bots")
	await _start_match(true)
	var bot: Champion = null
	for u in Game.units:
		if u.is_champion and u != Game.player:
			bot = u
			break
	_give(bot, ["ion_lance", "burst_capacitor"])
	_check(Shop.active_limit_reached(bot.inventory, amp), "a bot holding two actives is at the limit")
	var target := Shop.next_build_target(bot)
	_check(target == null or target.active == null, "its next build target isn't a third active (%s)" % (target.id if target != null else "none"))
	_check(Shop.active_limit_reached(bot.inventory, amp, [bot.inventory.slots.find(lance)]) == false,
			"a slot about to be consumed doesn't count")

	# A bot with Burst Capacitor attacking an enemy champion uses it.
	var red_bot: Champion = null
	var blue_bot: Champion = null
	for u in Game.units:
		if not u.is_champion or u == Game.player:
			continue
		if u.team == blue and blue_bot == null:
			blue_bot = u
		elif u.team != blue and red_bot == null:
			red_bot = u
	_give(blue_bot, ["burst_capacitor"])
	blue_bot.hp = blue_bot.max_hp
	_put(blue_bot, Vector3(0, blue_bot.global_position.y, 40))
	_put(red_bot, Vector3(2.5, red_bot.global_position.y, 40))
	var used := false
	for i in 240:
		blue_bot.order_attack(red_bot)
		red_bot.hp = red_bot.max_hp
		blue_bot.hp = blue_bot.max_hp
		await _frames(1)
		if blue_bot.inventory.active_cooldown(Shop.get_item("burst_capacitor")) > 0.0:
			used = true
			break
	_check(used, "a bot uses Burst Capacitor while attacking a Voyager")
