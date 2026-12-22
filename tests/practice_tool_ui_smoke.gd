extends Node
## Headless test for the Practice Tool window (ui/practice_panel.gd), the
## docked damage meter (ui/practice_meter.gd) and the dummy settings card
## (ui/practice_dummy_card.gd). Run from the project folder:
##   godot --headless --path . res://tests/practice_tool_ui_smoke.tscn
## 1. The tool opens with four tabs; each tab shows only its page; the time
##    bar and the meter are up; the practice keys exist.
## 2. Voyager tab: + and Max raise the level, +1,000 adds gold, the cheat
##    boxes switch the range's flags (Invulnerable, Lock Health), Refill.
## 3. Game tab: Pause on the time bar stops the clock and says Resume,
##    Spawn Wave Now brings minions, Kill All Minions clears them, Practice
##    Turrets adds a turret per team.
## 4. Dummies tab: placing a dummy uses the chosen kind, team and New Dummy
##    Settings; the list shows it; its card edits it (level, K.Res) and
##    Remove takes it off the deck; Remove All empties the list; Default Row
##    brings five back.
## 5. Meter: hits on a dummy fill the Last Combo view with a type split and
##    rows; Taken lists a hit on you; Compact hides the rows; the meter key
##    hides and shows it.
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


func _range() -> PracticeRange:
	return get_tree().current_scene as PracticeRange


func _press(b: BaseButton) -> void:
	if b is CheckBox or b.toggle_mode:
		b.button_pressed = not b.button_pressed
	b.pressed.emit()


## The first button (or check box) under `root` whose text is `text`.
func _find(root: Node, text: String) -> BaseButton:
	for n in root.find_children("*", "BaseButton", true, false):
		if n is BaseButton and n.get("text") == text:
			return n
	return null


func _count_minions() -> int:
	var n := 0
	for u in Game.units:
		n += 1 if is_instance_valid(u) and u is Minion and u.alive else 0
	return n


func _run() -> void:
	PracticeRange.no_cooldowns = false
	PracticeRange.infinite_mana = false
	PracticeRange.free_items = false
	PracticeRange.level = 1
	PracticeRange.gold = 0
	PracticeRange.carried_items = []
	PracticeRange.carried_bots = []
	PracticeMeter.shown = true
	PracticeMeter.compact = false
	PracticeMeter.view = "combo"
	PracticePanel.tab = 0
	Game.picked_champion = null
	get_tree().change_scene_to_file("res://practice.tscn")
	await _frames(8)
	var r := _range()
	var p: PracticePanel = r.panel
	_check(p != null and p._box.visible and p._tab_buttons.size() == 4, "Practice Tool opens with four tabs")
	for i in 4:
		p._tab_buttons[i].pressed.emit()
		await _frames(1)
		var only := true
		for k in 4:
			only = only and p._pages[k].visible == (k == i)
		_check(only and PracticePanel.tab == i, "tab %s shows only its page" % PracticePanel.TABS[i])
	_check(p._timebar.visible and p._timebar.get_global_rect().size.x > 100, "time bar is up")
	_check(p.meter_view != null and p.meter_view.visible, "damage meter is docked")
	for a in ["practice_meter", "practice_refill", "practice_teleport", "practice_place_dummy", "practice_spawn_wave"]:
		_check(InputMap.has_action(a) and not InputMap.action_get_events(a).is_empty(), "key bound: %s" % a)

	# 2. Voyager tab.
	p._show_tab(0)
	var plus := _find(p._pages[0], "+")
	var maximum := Champion.max_level()
	p._refresh = PracticePanel.REFRESH
	for lv in range(2, maximum + 1):
		r.player.gain_xp(0.9 * r.player.xp_to_next())
		_press(plus)
		_check(r.player.level == lv and r.player.xp == 0.0 and p._level_num.text == str(lv),
			"+ with 90%% XP immediately shows level %d" % lv)
	_press(_find(p._pages[0], "Level 1"))
	await _frames(8)
	_check(_range() == r and r.player.level == 1, "Level 1 stays in the same session")
	_press(plus)
	_check(r.player.level == 2 and p._level_num.text == "2", "Max to Level 1 to +")
	r.set_clock_paused(true)
	r.fast_forward(300)
	_press(plus)
	_check(r.player.level == 3 and p._level_num.text == "3", "paused clock and fast forward step once")
	r.set_clock_paused(false)
	r.player.gain_xp(r.player.xp_to_next())
	await _frames(2)
	_check(p._level_num.text == "4", "real XP updates the stepper immediately")
	_press(_find(p._pages[0], "Max (%d)" % maximum))
	await _frames(2)
	_check(r.player.level == maximum, "Max raises to max level")
	var g: int = r.player.gold
	_press(_find(p._pages[0], "+1,000"))
	_check(r.player.gold == g + 1000, "+1,000 adds gold (%d -> %d)" % [g, r.player.gold])
	_press(p._checks["invulnerable"])
	_check(PracticeRange.invulnerable, "Invulnerable box sets the flag")
	var hp: float = r.player.hp
	r.player.take_damage(300.0, r.dummies[0], Unit.DMG_ENERGY)
	_check(r.player.hp == hp, "Invulnerable: no damage taken")
	_press(p._checks["invulnerable"])
	_check(not PracticeRange.invulnerable, "Invulnerable box clears the flag")
	r.player.take_damage(300.0, r.dummies[0], Unit.DMG_ENERGY)
	_check(r.player.hp < r.player.max_hp, "damage lands again")
	_press(_find(p._pages[0], "Refill"))
	_check(r.player.hp == r.player.max_hp, "Refill heals to full")

	# 3. Game tab and time bar.
	p._show_tab(1)
	var pause := _find(p._timebar, "Pause")
	_press(pause)
	await _frames(1)
	p._update_clock()
	var t := Game.match_time
	var frozen := p._clock.text
	await get_tree().create_timer(1.1).timeout
	p._update_clock()
	_check(PracticeRange.clock_paused and Game.match_time > t and p._clock.text == frozen, "Pause freezes only the time bar")
	_check(p.hud._top._clock_text() == frozen, "HUD clock stays paused with the time bar")
	_check(pause.text == "Resume", "Pause button reads Resume")
	_press(pause)
	_check(not PracticeRange.clock_paused, "Resume starts the clock")
	await get_tree().create_timer(1.1).timeout
	p._update_clock()
	_check(p.hud._top._clock_text() == p._clock.text and p._clock.text != frozen, "both clocks resume together")
	_press(_find(p._pages[1], "Spawn Wave Now"))
	await get_tree().create_timer(5.0).timeout
	_check(_count_minions() >= 6, "Spawn Wave Now brings minions (%d)" % _count_minions())
	_press(_find(p._pages[1], "Kill All Minions"))
	await _frames(3)
	_check(_count_minions() == 0, "Kill All Minions clears them")
	_press(p._checks["practice_turrets"])
	await _frames(3)
	var teams := {}
	for u in Game.units:
		if is_instance_valid(u) and u.is_structure:
			teams[u.team] = true
	_check(teams.has(Game.TEAM_BLUE) and teams.has(Game.TEAM_RED), "Practice Turrets adds a turret per team")
	_press(p._checks["practice_turrets"])
	await _frames(3)

	# 4. Dummies tab.
	p._show_tab(2)
	await _frames(2)
	_check(p._dummy_list.get_child_count() == r.dummies.size(), "list shows every dummy (%d)" % r.dummies.size())
	PracticePanel.place_kind = TrainingDummy.Kind.SHIELDED
	PracticePanel.place_team = Game.TEAM_BLUE
	p._new_sliders["k_res"].slider.value = 70.0
	# Place immediately, before the slider settles.
	var before := r.dummies.size()
	p._place_dummy_at(Vector3(-4, 0, 3))
	await _frames(2)
	_check(r.dummies.size() == before + 1, "Place adds a dummy")
	var placed: TrainingDummy = r.dummies[r.dummies.size() - 1]
	_check(placed.kind == TrainingDummy.Kind.SHIELDED and placed.team == Game.TEAM_BLUE and is_equal_approx(placed.armor, 70.0),
		"placed dummy has the chosen kind, team and K.Res")
	PracticePanel.place_team = Game.TEAM_RED
	p._update_dummy_list()
	_check(p._dummy_list.get_child_count() == r.dummies.size(), "list grows with it")
	p.open_dummy_card(placed)
	await _frames(2)
	var card: PracticeDummyCard = p._card
	_check(card != null and card.visible, "dummy card opens")
	p.open_bot_picker()
	var picker: BotVoyagerPicker = p._picker
	var cancelled := []
	picker.cancelled.connect(func(): cancelled.append(true))
	p.hud._shop.toggle()
	_check(p._picker == null and picker.is_queued_for_deletion(), "Shop dismisses the open picker")
	_check(not p.visible and not p.mouse_over() and not card.is_visible_in_tree()
		and not p.meter_view.is_visible_in_tree() and not p._timebar.is_visible_in_tree(), "shop owns the clicks")
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	picker._unhandled_input(esc)
	_check(cancelled.is_empty(), "hidden picker ignores Escape before deletion")
	get_viewport().push_input(esc)
	_check(not p.hud._shop.visible, "first Escape closes the Shop")
	_check(p.visible and card.is_visible_in_tree() and p.meter_view.is_visible_in_tree(), "shop close restores practice controls")
	placed.shield = 0
	r.refill_dummy(placed)
	_check(placed.shield == TrainingDummy.SHIELD_AMOUNT and placed.shield_time > 0, "refill restores the shield")
	card._rows["level"].slider.value = 9.0
	card._rows["k_res"].slider.value = 120.0
	card._apply_now()
	_check(placed.level == 9 and is_equal_approx(placed.armor, 120.0), "card edits the dummy (Lv %d, K.Res %d)" % [placed.level, roundi(placed.armor)])
	_press(_find(card, "Remove"))
	await _frames(3)
	_check(not r.dummies.has(placed) and p._card == null, "Remove takes it off the deck and closes the card")
	_press(_find(p._pages[2], "Remove All"))
	await _frames(2)
	p._update_dummy_list()
	_check(r.dummies.is_empty() and p._dummy_list.get_child_count() == 0, "Remove All empties the deck (%d dummies, %d rows)" % [r.dummies.size(), p._dummy_list.get_child_count()])
	_press(_find(p._pages[2], "Default Row"))
	await _frames(2)
	_check(r.dummies.size() == TrainingDummy.NAMES.size(), "Default Row brings five back")

	for dummy in r.dummies:
		if dummy.kind == TrainingDummy.Kind.FIGHTER:
			p.open_dummy_card(dummy)
			_check(p._card._casts.disabled and p._card._casts.button_pressed, "fighter casting is mandatory")
			p._card.close()
			break
	var key := InputEventAction.new()
	key.action = "practice_panel"
	key.pressed = true
	p.open_bot_picker()
	p._unhandled_input(key)
	_check(p._box.visible, "picker blocks practice shortcuts")
	p._close_picker()
	var old_settings = Audio._settings_panel
	var settings := AudioSettings.new()
	add_child(settings)
	Audio._settings_panel = settings
	settings.set_open(true)
	p._unhandled_input(key)
	_check(Audio.settings_open() and p._box.visible, "settings block practice shortcuts")
	settings.set_open(false)
	Audio._settings_panel = old_settings
	settings.queue_free()
	p._unhandled_input(key)
	_check(not p._box.visible, "shortcut works again after closing settings")
	p.show_panel()

	# 5. Meter.
	var m: PracticeMeter = p.meter_view
	r.meter.reset()
	var target: TrainingDummy = r.dummies[0]
	Unit.pending_source = r.player.abilities.get("Q")
	target.take_damage(200.0, r.player, Unit.DMG_ENERGY)
	Unit.pending_source = "attack"
	target.take_damage(100.0, r.player, Unit.DMG_KINETIC)
	Unit.pending_source = null
	PracticeMeter.view = "combo"
	m._update()
	_check(m._rows.get_child_count() >= 2, "Last Combo lists a row per source (%d)" % m._rows.get_child_count())
	_check(m._split.parts.size() == 3 and float(m._split.parts[0][0]) > 0.0 and float(m._split.parts[1][0]) > 0.0, "split bar has kinetic and energy")
	_check(m._tiles.total.text != "0", "total shows (%s)" % m._tiles.total.text)
	r.player.take_damage(150.0, target, Unit.DMG_ENERGY)
	PracticeMeter.view = "taken"
	m._update()
	_check(m._rows.get_child_count() >= 1, "Taken lists the hit on you")
	PracticeMeter.view = "combo"
	_press(m._compact_button)
	_check(not m._rows.visible, "Compact hides the rows")
	_press(m._compact_button)
	p.set_meter_shown(false)
	_check(not m.visible and not PracticeMeter.shown, "meter hides")
	p.set_meter_shown(true)
	_check(m.visible, "meter shows again")
	r.set_level(7)
	r.set_gold(321)
	PracticeRange.infinite_mana = true
	PracticeRange.no_cooldowns = true
	r.set_free_items(true)
	r.open_leave_prompt()
	r._leave.confirmed.emit()
	await _frames(8)
	_check(PracticeRange.gold == 0 and PracticeRange.level == 1 and not PracticeRange.infinite_mana
		and not PracticeRange.no_cooldowns and not PracticeRange.free_items, "leave prompt clears the visit")
