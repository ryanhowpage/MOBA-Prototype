extends Node3D
## Headless test for the melee swing effect (visuals/attack_fx.gd). Run from
## the project folder:
##   godot --headless --path . res://tests/attack_swing_smoke.tscn
## Checks that every Voyager named in AttackFx.STYLES and HEIGHTS exists, then
## swings each melee Voyager at a target: the effect starts at the height of
## its weapon, points at the target, moves the way its style says, never goes
## past the target and is gone afterwards. A blow charged by Rivet Slam also
## draws the hit of the skin he wears, on its target. Every skin of a melee
## Voyager draws a swing too. Prints PASS/FAIL lines; exits 1 on any failure.

const Held := preload("res://tests/held.gd")
const TARGET_AT := Vector3(1.4, 0, 1.9)

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _run() -> void:
	AbilityFx.force = true
	Game.reset()
	Game.world = self
	var melee := []
	for file in ResourceLoader.list_directory("res://data"):
		if not file.ends_with(".tres"):
			continue
		var d := load("res://data/" + file) as ChampionData
		if d != null and d.attack_style() == "Melee":
			melee.append(file.get_basename())
	_check(melee.size() > 30, "found %d melee Voyagers" % melee.size())
	for id in AttackFx.STYLES:
		_check(ResourceLoader.exists("res://data/%s.tres" % id) or Held.out(id), "STYLES: %s is a Voyager" % id)
	for id in AttackFx.HEIGHTS:
		_check(ResourceLoader.exists("res://data/%s.tres" % id) or Held.out(id), "HEIGHTS: %s is a Voyager" % id)
	var target := _voyager("rivet", Game.TEAM_RED, TARGET_AT)
	var styles := {}
	for id in melee:
		styles[await _swing(id, target)] = true
		_in_skins(id, target)
	styles.erase("flash")
	_check(styles.size() == 4, "all four styles are in use: %s" % [styles.keys()])
	_charged(target)
	target.queue_free()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _charged(target: Champion) -> void:
	var u := _voyager("rivet", Game.TEAM_BLUE, Vector3.ZERO)
	u.set_meta("skin", "rivet_thunderhead")
	Game.player = u
	AbilityFx.viewer_team = u.team
	var drawn := func() -> int: return target.get_children().filter(func(c: Node) -> bool: return c.is_in_group("ability_fx")).size()
	var was: int = drawn.call()
	AttackFx.swing(u, target)
	_check(drawn.call() == was, "a plain blow in a skin draws no charged hit")
	AttackFx.swing(u, target, "Q")
	_check(drawn.call() == was + 1, "a charged blow draws the skin's hit on its target")
	u.set_meta("skin", "")
	AttackFx.swing(u, target, "Q")
	_check(drawn.call() == was + 1, "a charged blow in no skin stays as it was")
	# Rivet's passive makes every third attack stronger too; only his Q charges one.
	var sent := []
	var note := func(kind: String, unit, _pos, info: Dictionary) -> void:
		if kind == "attack" and unit == u:
			sent.append([info.empowered, info.get("charged", "")])
	Game.fx.connect(note)
	AbilityRunner._apply_empower(u, u.abilities.Q)
	u._release_attack(target)
	u.bonus_next_attack = 5.0
	u._release_attack(target)
	Game.fx.disconnect(note)
	_check(sent == [[true, "Q"], [true, ""]], "a blow says which ability charged it %s" % [sent])
	u.queue_free()


func _voyager(id: String, team: int, at: Vector3) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), team)
	add_child(c)
	c.global_position = at
	c.set_process(false)
	return c


func _in_skins(id: String, target: Champion) -> void:
	var u := _voyager(id, Game.TEAM_BLUE, Vector3.ZERO)
	Game.player = u
	AbilityFx.viewer_team = u.team
	var bare := []
	for skin: String in VoyagerSkins.of(id):
		u.set_meta("skin", skin)
		AttackFx.swing(u, target)
		var root := find_child("AttackSwing*", false, false)
		if root == null or root.get_child(0).get_child_count() == 0:
			bare.append(skin)
		if root != null:
			root.free()
	_check(bare.is_empty(), "%s: every skin draws a swing %s" % [id, bare])
	u.queue_free()


## Whether anything of the streak `mi` is still drawn.
func _shown(mi: MeshInstance3D) -> bool:
	var m := mi.material_override as ShaderMaterial
	if m.shader == ShotLook.SHADER:
		return float(m.get_shader_parameter("power")) > 0.0
	var gone: Variant = m.get_shader_parameter("gone")
	return gone == null or float(gone) < 1.0


func _swing(id: String, target: Champion) -> String:
	var u := _voyager(id, Game.TEAM_BLUE, Vector3.ZERO)
	Game.player = u
	AbilityFx.viewer_team = u.team
	await get_tree().process_frame
	var style := str(AttackFx.look(u).get("style", ""))
	AttackFx.swing(u, target)
	var root := find_child("AttackSwing*", false, false) as Node3D
	if root == null:
		_check(false, "%s: draws a swing" % id)
		u.queue_free()
		return style
	var ahead := TARGET_AT.normalized()
	var aim_ok := root.global_basis.z.normalized().dot(ahead) > 0.999
	var y_ok := root.global_position.y >= 0.5 and root.global_position.y <= 1.7
	if u.kit is HooAhnKit:
		# A cannon at arm's length: its kit draws a muzzle flash, not a blade.
		_check(aim_ok and y_ok and root.get_child(0).get_child_count() > 0, "%s: its own flash aims at the target (height %.2f)" % [id, root.global_position.y])
		root.free()
		u.queue_free()
		return "flash"
	var mi := root.get_child(0).get_child(0) as MeshInstance3D
	var first := mi.transform
	var far := 0.0
	var until := Time.get_ticks_msec() + 5000
	while is_instance_valid(mi) and _shown(mi) and Time.get_ticks_msec() < until:
		far = maxf(far, (mi.global_transform * mi.mesh.get_aabb()).end.dot(ahead) if style == "thrust" else 0.0)
		if style == "bash":
			far = maxf(far, mi.position.z)
		await get_tree().process_frame
	var last := mi.transform
	var moved := false
	match style:
		"thrust":
			moved = last.basis.z.length() > first.basis.z.length()
		"bash":
			moved = last.origin.z > first.origin.z and last.basis.x.length() > first.basis.x.length()
		_:
			moved = not last.basis.is_equal_approx(first.basis)
	_check(aim_ok and y_ok and moved and far <= TARGET_AT.length(),
			"%s: %s aims at the target, moves and stops there (height %.2f)" % [id, style, root.global_position.y])
	while is_instance_valid(root) and Time.get_ticks_msec() < until:
		await get_tree().process_frame
	if is_instance_valid(root):
		_check(false, "%s: the swing is removed afterwards" % id)
	u.queue_free()
	return style
