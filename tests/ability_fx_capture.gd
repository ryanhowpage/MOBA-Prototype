extends Node
## Captures every ability, item active, spell and status effect to contact
## sheets, so effects can be reviewed without playing. Needs a window (it
## doesn't run with --headless). From the project folder:
##   godot --path . res://tests/ability_fx_capture.tscn -- out=/tmp/fx names=flashpoint,rime
## Leave out names= for everything. Writes one <champion>.png per champion
## (passive, Q, W, E, R), plus items.png, spells.png and statuses.png (name
## them, e.g. names=items,statuses, to make only those), then quits. Add
## view=enemy to draw the casts as an enemy would see them.

const TILE := Vector2i(560, 350)
const SHOT := Vector2i(1040, 650)
const CENTER := Vector3(-4.0, 0.0, 0.0)

var _out := "user://fx_capture"
var _names: PackedStringArray = []
var _enemy_view := false
var _cam: Camera3D
var _label: Label


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("names="):
			_names = a.substr(6).split(",")
		elif a == "view=enemy":
			_enemy_view = true
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _run() -> void:
	reparent(get_tree().root)
	for d in ChampionSelect.find_champions():
		var id: String = d.resource_path.get_file().get_basename()
		if not _names.is_empty() and not id in _names:
			continue
		await _champion_sheet(d, id)
	if _names.is_empty() or "items" in _names:
		await _items_sheet()
	if _names.is_empty() or "spells" in _names:
		await _spells_sheet()
	if _names.is_empty() or "statuses" in _names:
		await _status_sheet()
	get_tree().quit()


## Starts a 2v2 match as `d` with bots frozen, no fog, no HUD and our camera.
func _stage(d: ChampionData) -> Array:
	Game.picked_champion = d
	Game.picked_team_size = 2
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(6)
	for _i in 3000:
		if Game.player != null and Game.units.size() > 4:
			break
		await get_tree().process_frame
	await _frames(30)
	var main := get_tree().current_scene
	for n in main.get_children():
		if n is BotAI:
			n.process_mode = Node.PROCESS_MODE_DISABLED
		elif n is CanvasLayer:
			n.visible = false
		elif n is FogOverlay:
			n.visible = false
	Game.vision = null
	_cam = Camera3D.new()
	_cam.fov = 50.0
	main.add_child(_cam)
	_cam.global_position = CENTER + Vector3(0, 7.5, 7.0)
	_cam.look_at(CENTER + Vector3(0, 0.6, 0))
	_cam.make_current()
	var layer := CanvasLayer.new()
	layer.layer = 50
	main.add_child(layer)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 26)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 8)
	layer.add_child(_label)
	var r: Rect2i = _crop_rect()
	_label.position = Vector2(r.position) + Vector2(14, 8)
	var p = Game.player
	var ally = null
	var enemy = null
	for u in Game.units:
		if u.is_champion and u != p:
			if u.team == p.team and ally == null:
				ally = u
			elif u.team != p.team and enemy == null:
				enemy = u
	AbilityFx.viewer_team = enemy.team if _enemy_view else -1
	while p.level < 18:
		p.gain_xp(p.xp_to_next())
	p.skill_points = 20
	for k in p.ability_order:
		while p.order_level_ability(k):
			pass
	return [p, ally, enemy]


func _reset(cast: Array) -> void:
	var p = cast[0]
	var ally = cast[1]
	var enemy = cast[2]
	for u in [p, ally, enemy]:
		if not u.alive:
			u.revive_now()
		u.stun_time = 0.0
		u.slow_time = 0.0
		u.stasis_time = 0.0
		u.targetable = true
		u.shield = 0.0
		u.dashing = false
		u.knocked = false
		u.move_target = null
		u.attack_target = null
	_put(p, CENTER + Vector3(-2.5, 0, 0))
	_put(ally, CENTER + Vector3(-2.5, 0, 2.2))
	_put(enemy, CENTER + Vector3(2.0, 0, 0))
	p.face_point(enemy.global_position)
	enemy.face_point(p.global_position)
	enemy.hp = enemy.max_hp
	ally.hp = ally.max_hp * 0.5
	p.hp = p.max_hp
	p.mana = p.max_mana


func _put(u, at: Vector3) -> void:
	u.global_position = Vector3(at.x, u.global_position.y, at.z)
	if "_last_pos" in u:
		u._last_pos = u.global_position


func _crop_rect() -> Rect2i:
	var size := get_viewport().get_visible_rect().size
	var c := Vector2i(int(size.x / 2), int(size.y / 2))
	return Rect2i(c - SHOT / 2, SHOT)


func _grab() -> Image:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var r := _crop_rect()
	var tile := img.get_region(r)
	tile.resize(TILE.x, TILE.y, Image.INTERPOLATE_BILINEAR)
	return tile


## How long after the cast the effect looks most like itself.
func _hold(a: AbilityData) -> float:
	match a.kind:
		"skillshot", "hook", "grapple":
			return clampf(2.5 / maxf(a.speed, 1.0), 0.08, 0.25)
		"area":
			return a.delay + 0.07
		"field":
			return a.delay + 0.7
		"dash", "engage_dash", "ally_dash":
			return 0.12
		"blink":
			return 0.1
	return 0.15


func _champion_sheet(d: ChampionData, id: String) -> void:
	print("capturing %s" % id)
	var cast: Array = await _stage(d)
	var p = cast[0]
	var tiles: Array = []
	if d.passive != null:
		_reset(cast)
		await _wait(0.3)
		_label.text = "Passive  %s" % d.passive.display_name
		p._fire_passive(d.passive, cast[2])
		await _wait(0.1)
		tiles.append(await _grab())
	for k in p.ability_order:
		_reset(cast)
		await _wait(0.6)
		var a: AbilityData = p.abilities[k]
		_label.text = "%s  %s" % [k, a.display_name]
		p.cooldowns[k] = 0.0
		var aim: Vector3 = cast[1].global_position if a.kind.begins_with("ally_") else cast[2].global_position
		p.cast(k, aim)
		await _wait(_hold(a))
		tiles.append(await _grab())
		await _wait(0.5)
	_save_sheet(tiles, "%s/%s.png" % [_out, id], 5)


func _items_sheet() -> void:
	print("capturing items")
	var cast: Array = await _stage(ChampionSelect.find_champions()[0])
	var p = cast[0]
	var tiles: Array = []
	for it in Shop.all_items():
		if it.active == null:
			continue
		_reset(cast)
		for i in p.inventory.slots.size():
			p.inventory.slots[i] = null
		p.inventory.add(it)
		p.inventory.active_cooldowns = {}
		p.inventory.notify_changed()
		await _wait(0.6)
		_label.text = "Item  %s" % it.display_name
		var aim: Vector3 = cast[1].global_position if it.active.kind in ["ally_stasis", "ally_dash", "ally_amplify"] else cast[2].global_position
		p.use_active(0, aim)
		await _wait(_hold(it.active))
		tiles.append(await _grab())
		await _wait(0.4)
	_save_sheet(tiles, "%s/items.png" % _out, 4)


func _spells_sheet() -> void:
	print("capturing spells")
	var cast: Array = await _stage(ChampionSelect.find_champions()[0])
	var p = cast[0]
	var tiles: Array = []
	for s in Spells.all():
		_reset(cast)
		p.cc_immune_time = 0.0
		p.set_spells([s])
		p.hp = p.max_hp * 0.5
		await _wait(0.6)
		var aim: Vector3 = cast[2].global_position
		if s.kind == "salvage_claw":
			for u in Game.units:
				if u is Minion and u.team != p.team and u.alive:
					_put(u, CENTER + Vector3(1.5, 0, 1.0))
					aim = u.global_position
					break
		if s.kind == "transit":
			aim = p.spawn_point
		if s.kind == "revive":
			p.die(null)
			await _frames(2)
		Game.match_time = maxf(Game.match_time, s.usable_from + 1.0)
		_label.text = "Spell  %s" % s.display_name
		p.use_spell(0, aim)
		await _wait(0.6 if s.kind == "transit" else 0.15)
		if s.kind == "revive":
			_cam.global_position = p.global_position + Vector3(0, 7.5, 7.0)
			_cam.look_at(p.global_position + Vector3(0, 0.6, 0))
		tiles.append(await _grab())
		_cam.global_position = CENTER + Vector3(0, 7.5, 7.0)
		_cam.look_at(CENTER + Vector3(0, 0.6, 0))
		if p.has_method("cancel_channel"):
			p.cancel_channel()
		await _wait(0.4)
	_save_sheet(tiles, "%s/spells.png" % _out, 5)


func _status_sheet() -> void:
	print("capturing statuses")
	var cast: Array = await _stage(ChampionSelect.find_champions()[1])
	var u = cast[2]
	var tiles: Array = []
	# Park the other two out of the way; the shown unit keeps processing so
	# its StatusFx updates (the long timers outlast each shot).
	for i in 2:
		_put(cast[i], CENTER + Vector3(-30, 0, 0))
		cast[i].process_mode = Node.PROCESS_MODE_DISABLED
	for id in StatusFx.IDS:
		_put(u, CENTER + Vector3(0, 0, 0.5))
		u.move_target = null
		u.attack_target = null
		for other in StatusFx.IDS:
			_status(u, other, false)
		_status(u, id, true)
		_label.text = "Status  %s" % id
		await _wait(0.9)
		tiles.append(await _grab())
	for other in StatusFx.IDS:
		_status(u, other, false)
	_save_sheet(tiles, "%s/statuses.png" % _out, 4)


func _status(u, id: String, on: bool) -> void:
	var t := 30.0 if on else 0.0
	match id:
		"stun":
			u.stun_time = t
		"slow":
			u.slow_time = t
		"silence":
			u.silence_time = t
		"stasis":
			u.stasis_time = t
		"shield":
			u.shield = 100.0 if on else 0.0
		"burn":
			u.burn_time = t
		"wounds":
			u.wounded_time = t
		"jammed":
			u.jam_time = t
		"haste":
			u.haste_time = t
		"revealed":
			u.revealed_until = Game.match_time + t
		"empowered":
			u.empower_time = t
		"amplified":
			u.amplify_time = t
		"guarded":
			u.guard_time = t
		"immune":
			u.cc_immune_time = t
		"regen":
			u.hot_time = t
		"blinded":
			u.blind_time = t


func _save_sheet(tiles: Array, path: String, cols: int) -> void:
	if tiles.is_empty():
		return
	var rows := ceili(float(tiles.size()) / cols)
	var sheet := Image.create(TILE.x * mini(cols, tiles.size()), TILE.y * rows, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.02, 0.03, 0.05))
	for i in tiles.size():
		var t: Image = tiles[i]
		t.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(t, Rect2i(Vector2i.ZERO, TILE), Vector2i((i % cols) * TILE.x, (i / cols) * TILE.y))
	sheet.save_png(path)
	print("wrote %s" % path)
