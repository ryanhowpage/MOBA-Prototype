extends Node3D
## Headless test for Settings > Video > Visual Effects (Display.EFFECTS): each
## switch is saved, stops its effect, and takes away what was showing. Run from
## the project folder:
##   godot --headless --path . res://tests/effect_switches_smoke.tscn

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _voyager(id: String, team: int, at: Vector3) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), team)
	add_child(c)
	c.set_process(false)
	c.global_position = at
	return c


func _run() -> void:
	var old_path := Display.settings_path
	var scratch := "user://effect-switches-smoke-%d.cfg" % Time.get_ticks_usec()
	Display.settings_path = scratch
	Display.load_settings()
	AbilityFx.force = true
	Game.reset()
	Game.world = self
	Game.match_time = 10.0
	_saving()
	_presets()
	await _turns()
	_bodies()
	_floor()
	_tower()
	_bars()
	_minions()
	_map()
	await _panel()
	Display.settings_path = old_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path(scratch))
	Display.load_settings()
	AbilityFx.force = false
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _saving() -> void:
	_check(Display.EFFECTS.all(func(r: Array) -> bool: return Display.effect(r[0])), "every effect starts on")
	var heard := []
	var listen := func(key: String, on: bool) -> void: heard.append([key, on])
	Display.effect_changed.connect(listen)
	Display.set_effect("floor_marks", false)
	Display.set_effect("no_such_effect", false)
	Display.effect_changed.disconnect(listen)
	_check(heard == [["floor_marks", false]], "a switch tells the match once")
	Display.load_settings()
	_check(not Display.effect("floor_marks") and Display.effect("tower_damage"), "the choice is saved")
	Display.set_all_effects(false)
	Display.load_settings()
	_check(Display.EFFECTS.all(func(r: Array) -> bool: return not Display.effect(r[0])) and not Display.map_atmosphere and not Display.map_detail
		and not Display.ability_light and not Display.splash_motion and not Display.menu_camera and not Display.kill_banners
		and not Display.camera_option("screen_impact"), "all off is saved")
	_check(Display.camera_option("ally_keys") and Display.damage_numbers and Display.effects_off.size() == Display.EFFECTS.size(), "and touches nothing else")
	Display.set_all_effects(true)
	Display.load_settings()
	_check(Display.effects_off.is_empty() and Display.map_atmosphere and Display.kill_banners and Display.camera_option("screen_impact"), "all on brings them back")


func _presets() -> void:
	_check(Display.preset() == Display.PRESET_HIGH, "the defaults are the High preset")
	var covered: Array = Display.PRESETS[0].keys()
	_check(Display.PRESETS.all(func(p: Dictionary) -> bool: return p.keys() == covered and p.off.all(func(k: String) -> bool:
		return Display.EFFECTS.any(func(r: Array) -> bool: return r[0] == k))), "every preset covers the same settings and real effects")
	Display.set_fps_cap(144)
	Display.set_kill_banners(false)
	for level in [Display.PRESET_LOW, Display.PRESET_MEDIUM, Display.PRESET_HIGH]:
		Display.set_preset(level)
		Display.load_settings()
		_check(Display.preset() == level, "%s is set and saved" % Display.PRESET_NAMES[level])
	_check(Display.fps_cap == 144 and not Display.kill_banners, "a preset leaves personal choices alone")
	Display.set_fps_cap(0)
	Display.set_kill_banners(true)
	Display.set_antialiasing(Display.AA_OFF)
	_check(Display.preset() == Display.PRESET_CUSTOM, "one change of your own makes it Custom")
	Display.set_preset(Display.PRESET_CUSTOM)
	_check(Display.antialiasing == Display.AA_OFF, "Custom changes nothing")
	Display.set_preset(Display.PRESET_HIGH)
	var own := RenderingDevice.DEVICE_TYPE_DISCRETE_GPU
	var built_in := RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU
	var new_cpu := "AMD Ryzen 7 9800X3D 8-Core Processor"
	for row in [
		[own, "NVIDIA GeForce RTX 5080", new_cpu, 16, Display.PRESET_HIGH],
		[own, "NVIDIA GeForce RTX 2070", "AMD Ryzen 7 3800X 8-Core Processor", 16, Display.PRESET_MEDIUM],
		[own, "NVIDIA GeForce RTX 4070", "AMD Ryzen 7 3800X 8-Core Processor", 16, Display.PRESET_MEDIUM],
		[own, "NVIDIA GeForce RTX 3060 Laptop GPU", "11th Gen Intel(R) Core(TM) i7-11800H @ 2.30GHz", 16, Display.PRESET_HIGH],
		[own, "NVIDIA GeForce RTX 3060", "12th Gen Intel(R) Core(TM) i5-12400F", 12, Display.PRESET_HIGH],
		[own, "NVIDIA GeForce RTX 3060", "Intel(R) Core(TM) i7-9700K CPU @ 3.60GHz", 8, Display.PRESET_MEDIUM],
		[own, "NVIDIA GeForce RTX 3060", "Intel(R) Core(TM) i7-4770K CPU @ 3.50GHz", 8, Display.PRESET_LOW],
		[own, "NVIDIA GeForce RTX 3060", "Intel(R) Core(TM) i3-7100 CPU @ 3.90GHz", 4, Display.PRESET_LOW],
		[own, "NVIDIA GeForce GTX 1660 SUPER", new_cpu, 16, Display.PRESET_MEDIUM],
		[own, "NVIDIA GeForce GTX 1050 Ti", new_cpu, 16, Display.PRESET_LOW],
		[own, "NVIDIA GeForce MX450", new_cpu, 16, Display.PRESET_LOW],
		[own, "AMD Radeon RX 580 Series", new_cpu, 16, Display.PRESET_MEDIUM],
		[own, "Radeon RX 560 Series", new_cpu, 16, Display.PRESET_LOW],
		[own, "AMD Radeon RX 7800 XT", new_cpu, 16, Display.PRESET_HIGH],
		[own, "A Card Nobody Listed", "A Processor Nobody Listed", 16, Display.PRESET_HIGH],
		[built_in, "Intel(R) Iris(R) Xe Graphics", "11th Gen Intel(R) Core(TM) i7-1165G7 @ 2.80GHz", 8, Display.PRESET_LOW],
		[RenderingDevice.DEVICE_TYPE_OTHER, "llvmpipe (LLVM 20.1.2, 256 bits)", "", 4, Display.PRESET_HIGH],
		[RenderingDevice.DEVICE_TYPE_OTHER, "Intel(R) UHD Graphics 620", new_cpu, 8, Display.PRESET_LOW],
		[RenderingDevice.DEVICE_TYPE_OTHER, "AMD Radeon(TM) Graphics", new_cpu, 16, Display.PRESET_LOW],
		[own, "NVIDIA GeForce 940MX", new_cpu, 16, Display.PRESET_LOW],
		[own, "Radeon RX Vega", new_cpu, 16, Display.PRESET_MEDIUM],
		[own, "Intel(R) Arc(TM) B580 Graphics", new_cpu, 16, Display.PRESET_HIGH],
		[own, "NVIDIA GeForce RTX 3060", "AMD FX(tm)-8350 Eight-Core Processor", 8, Display.PRESET_LOW],
		[RenderingDevice.DEVICE_TYPE_CPU, "llvmpipe (LLVM 15.0.7, 256 bits)", "", 4, Display.PRESET_HIGH],
	]:
		_check(Display.suggested_preset(row[0], row[1], row[2], row[3]) == row[4], "%s with %s starts on %s" % [row[1], row[2], Display.PRESET_NAMES[row[4]]])


## Full-Rate Animation off: a minion is posed on every other frame and loses no time.
func _turns() -> void:
	var a := Node.new()
	get_tree().root.add_child(a)
	_check(not Offstage.skips_turn(a), "on, nothing sits a frame out")
	Display.set_effect("full_motion", false)
	var skipped := 0
	for i in 10:
		await get_tree().process_frame
		skipped += int(Offstage.skips_turn(a))
	_check(skipped == 5, "off, a minion sits out every other frame (%d of 10)" % skipped)
	Display.set_effect("full_motion", true)
	a.free()
	_check(NpcFx.thinned(20) == 20, "all particles show")
	Display.set_effect("full_particles", false)
	_check(NpcFx.thinned(20) == 10 and NpcFx.thinned(1) == 1, "off, half do, and a flash stays")
	Display.set_effect("full_particles", true)


func _bodies() -> void:
	var c := _voyager("rivet", Game.TEAM_RED, Vector3.ZERO)
	var m := c.model
	m.watch_hits(c, 0.02)
	c.hp -= c.max_hp * 0.3
	m.watch_hits(c, 0.02)
	_check(m.hits.active(), "a heavy hit staggers")
	Display.set_effect("hit_reactions", false)
	m.watch_hits(c, 0.02)
	_check(not m.hits.active(), "off, the stagger ends at once")
	c.hp -= c.max_hp * 0.3
	m.watch_hits(c, 0.02)
	_check(not m.hits.active(), "and hits show none")
	Display.set_effect("hit_reactions", true)
	m.watch_hits(c, 0.02)
	_check(not m.hits.active(), "back on, old damage is not a hit")

	for on in [true, false, true]:
		Display.set_effect("move_weight", on)
		for i in 6:
			c.global_position.x += 0.1
			m.watch_walk(c, 0.02, true)
		_check(m.weight.active() == on and (on or m.weight.lag == 0.0), "movement weight %s" % ["off" if not on else "on"])

	c.puppet = true
	c.burn_time = 1.0
	var fx := StatusFx.for_unit(c)
	c.add_child(fx)
	fx.set_process(false)
	fx._process(0.02)
	var body := fx._body
	_check(is_instance_valid(body) and body.burning, "a burning Voyager chars")
	Display.set_effect("status_bodies", false)
	fx._process(0.02)
	_check(fx._body == null and body.is_queued_for_deletion() and fx._on.has("burn"), "off, the body is clean and the sign stays")
	Display.set_effect("status_bodies", true)
	fx._process(0.02)
	_check(fx._body != null, "and it chars again")
	c.free()


func _floor() -> void:
	var f := FloorMarks.new()
	add_child(f)
	f.set_process(false)
	var rec := FxCatalog.recipe("flashpoint:R")
	FloorMarks.zone(rec, Game.TEAM_RED, Vector3.ZERO, 3.0)
	_check(f._marks.size() == 1, "an ultimate marks the floor")
	Display.set_effect("floor_marks", false)
	_check(f._marks.is_empty() and not f.visible, "off, the marks go")
	FloorMarks.zone(rec, Game.TEAM_RED, Vector3.ZERO, 3.0)
	FloorMarks.line(FxCatalog.recipe("photon:R"), Game.TEAM_RED, Vector3.ZERO, Vector3(9, 0, 0), 1.0)
	_check(f._marks.is_empty(), "and none are laid")
	Display.set_effect("floor_marks", true)
	f.free()


func _tower() -> void:
	var t := Tower.new()
	t.configure(Game.TEAM_RED)
	t.puppet = true
	add_child(t)
	t.set_process(false)
	t.global_position = Vector3(10, 0, 4)
	var anim := TowerAnim.of(t)
	anim.set_process(false)
	t.hp = t.max_hp * 0.2
	for i in 90:
		anim._process(0.02)
	var model: Node3D = t.get_node("Model")
	_check(TowerDamage.of(t) != null and model.basis.y.angle_to(Vector3.UP) > 0.1, "a worn tower burns and leans")
	Display.set_effect("tower_damage", false)
	anim._process(0.02)
	var cracked := false
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m: Material = mi.material_override
		while m != null:
			cracked = cracked or m is ShaderMaterial and m.shader == TowerDamage.CRACKS
			m = m.next_pass
	_check(TowerDamage.of(t) == null and not cracked and model.transform.is_equal_approx(Transform3D.IDENTITY), "off, it stands whole")
	Display.set_effect("tower_damage", true)
	for i in 60:
		anim._process(0.02)
	_check(TowerDamage.of(t) != null and model.basis.y.angle_to(Vector3.UP) > 0.1, "on again, it leans over again")
	t.free()


func _bars() -> void:
	var c := _voyager("keel", Game.TEAM_RED, Vector3.ZERO)
	c._drain_bar(1.0)
	c.hp = c.max_hp * 0.6
	c._drain_bar(0.6)
	_check(c._drain_fill.visible, "lost health stays on the bar")
	Display.set_effect("lost_health", false)
	c._drain_bar(0.6)
	_check(not c._drain_fill.visible, "off, only the health left shows")
	Display.set_effect("lost_health", true)

	var p := ChampionPanel.new()
	p.champ = c
	p._watch(0.02)
	p._flashes["Q"] = 0.3
	Display.set_effect("ready_glow", false)
	p._watch(0.02)
	_check(p._flashes.is_empty() and p._watched.is_empty(), "no ready flash while it is off")
	Display.set_effect("ready_glow", true)
	p._watch(0.02)
	_check(p._flashes.is_empty() and not p._watched.is_empty(), "nothing flashes just for switching it on")
	p.free()
	c.free()


## The meshes a lane creep of `look` is made of.
func _worn(look: int) -> Array:
	var m := NpcModels.lane_creep("melee", Color.RED, look)
	var out := m.find_children("*", "MeshInstance3D", true, false).map(func(mi: MeshInstance3D) -> Mesh: return mi.mesh)
	m.free()
	return out


func _minions() -> void:
	var plain := _worn(0)
	var heavy := _worn(2)
	var super_one := _worn(3)
	_check(plain != heavy, "later minions look heavier")
	Display.set_effect("minion_looks", false)
	_check(_worn(2) == plain and _worn(1) == plain, "off, they look like the first ones")
	_check(_worn(3) == super_one and super_one != plain, "a super minion still stands out")
	Display.set_effect("minion_looks", true)


func _map() -> void:
	BrushSway.force = true
	SnowPrints.force = true
	BaseLife.force = true
	var info := LaneMap.build(self)
	Game.map_id = MatchSetup.MAP_SPIRE
	var parts := {"brush_sway": BrushSway.attach(self), "snow_prints": SnowPrints.attach(self), "base_life": BaseLife.attach(self, Game.map_id, info)}
	for key: String in parts:
		var n: Node = parts[key]
		if n == null:
			_check(false, "%s is there" % key)
			continue
		var all: bool = n.is_processing()
		Display.set_effect(key, false)
		_check(all and not n.is_processing(), "%s rests when it is off" % key)
		Display.set_map_atmosphere(false)
		Display.set_effect(key, true)
		_check(not n.is_processing(), "%s needs Map Atmosphere" % key)
		Display.set_map_atmosphere(true)
		_check(n.is_processing(), "%s works again" % key)
	Display.set_effect("match_ending", false)
	MatchEnding.enabled = true
	_check(not MatchEnding.wanted(get_tree()), "no ending while it is off")
	MatchEnding.enabled = false
	Display.set_effect("match_ending", true)
	Display.set_effect("voyager_materials", false)
	_check(not VoyagerFinish.is_on(), "plain materials while they are off")
	Display.set_effect("voyager_materials", true)
	# A copy made after the switch must look like its Voyager.
	VoyagerFinish.when_headless = true
	var c := _voyager("mirage", Game.TEAM_RED, Vector3.ZERO)
	Display.set_effect("voyager_materials", false)
	var copy := ChampionModel.create(c.data, c.team_color, VoyagerSkins.worn(c))
	_check(copy.sculpted.body.mesh == c.model.sculpted.body.mesh, "a copy made after the switch looks like its Voyager")
	copy.free()
	c.free()
	Display.set_effect("voyager_materials", true)
	VoyagerFinish.when_headless = false
	BrushSway.force = false
	SnowPrints.force = false
	BaseLife.force = false


func _panel() -> void:
	var panel := AudioSettings.new()
	add_child(panel)
	await get_tree().process_frame
	var boxes := {}
	for b in panel.find_children("*", "CheckBox", true, false):
		_check(not boxes.has(b.text), "%s is there once" % b.text)
		boxes[b.text] = b
	var mine := Display.EFFECTS.map(func(r: Array) -> String: return r[1])
	mine.append_array(["Map Atmosphere", "Map Detail", "Ability Light", "Screen Impact", "Kill Banners", "Animated Splash Art", "Menu Camera Movement"])
	_check(mine.all(func(t: String) -> bool: return boxes.has(t) and boxes[t].button_pressed), "a ticked box for every effect")
	boxes["Floor Marks"].button_pressed = false
	_check(not Display.effect("floor_marks"), "a box switches its effect")
	(panel.find_child("EffectsOff", true, false) as Button).pressed.emit()
	_check(mine.all(func(t: String) -> bool: return not boxes[t].button_pressed) and not Display.effect("tower_damage"), "Turn All Off clears every box")
	(panel.find_child("EffectsOn", true, false) as Button).pressed.emit()
	_check(mine.all(func(t: String) -> bool: return boxes[t].button_pressed) and Display.effects_off.is_empty(), "Turn All On ticks them")
	var pick := panel.find_child("GraphicsPreset", true, false) as OptionButton
	_check(pick.selected == Display.PRESET_HIGH, "the picker shows the preset in use")
	pick.select(Display.PRESET_LOW)
	pick.item_selected.emit(Display.PRESET_LOW)
	_check(Display.preset() == Display.PRESET_LOW and not boxes["Floor Marks"].button_pressed and boxes["Kill Banners"].button_pressed, "Low sets the boxes below")
	boxes["Floor Marks"].button_pressed = true
	_check(pick.selected == Display.PRESET_CUSTOM, "and a change of your own shows Custom")
	panel.free()
