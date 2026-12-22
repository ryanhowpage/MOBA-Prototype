extends Node
## Headless test for Voyager ability and death animations. Run from the
## project folder:
##   godot --headless --path . res://tests/voyager_anims_smoke.tscn
## 1. Models: every Voyager listed in ANIMATED has a move for each of Q, W,
##    E and R (ChampionModel.custom_casts), four different moves, and each
##    cast visibly moves the body away from its idle pose and from the other
##    three casts. Its death animation drops the body to the floor and fades
##    its glow, and on_revive() puts it back.
## 2. In a match: a Voyager that dies stays drawn while it falls (bars
##    hidden), hides when the fall ends, and stands up straight on respawn.
##    A puppet (online) falls when the death message arrives.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

## Ryan (Dec 11): every animation must be unique, so every Voyager poses
## its own casts (ChampionModel.custom_casts); none may use the shared
## library moves (ability_anims). tests/voyager_cast_overlap_smoke.gd checks
## that no two Voyagers' casts move the body alike.

## Voyagers checked: every one with a model script and a data file, so a
## new Voyager without its animations fails here.
var ANIMATED: PackedStringArray = []
const DT := 1.0 / 60.0

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	for f in DirAccess.get_files_at("res://entities/models/"):
		if f.ends_with(".gd") and f != "champion_model.gd" and ResourceLoader.exists("res://data/" + f.get_basename() + ".tres"):
			ANIMATED.append(f.get_basename())
	_check(ANIMATED.size() >= 33, "found %d Voyager models" % ANIMATED.size())
	# Online, other players' casts are posed from the cast effect key.
	for pair in [["ion:Q", "Q"], ["solstice:Q/night", "Q"], ["drone_druid:W2", "W"], ["drone_druid:R3", "R"],
			["zerus:CQ", "CQ"], ["item:hexdrive", ""], ["spell:flash", ""], ["", ""]]:
		_check(FxDirector.puppet_cast_key(pair[0]) == pair[1], "a puppet's cast effect %s poses key %s" % [pair[0], pair[1]])
	for n in ANIMATED:
		_test_model(n)
	_test_condensed_shatter()
	_test_quasar_rings()
	await _test_match()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _spawn(n: String) -> ChampionModel:
	var data: ChampionData = load("res://data/%s.tres" % n)
	var m := ChampionModel.create(data, Color(0.3, 0.55, 1.0))
	var holder := Node3D.new()
	add_child(holder)
	holder.add_child(m)
	return m


## The sculpt still reads the transforms after the shards have disappeared.
func _test_condensed_shatter() -> void:
	var m = _spawn("zerus")
	m.cast_key = "R"
	m.on_cast("")
	for i in 30:
		m.update_state(DT, 0.0, 3.8, false, false)
	m.on_death()
	for i in int(ChampionModel.DEATH_TIME / DT) + 5:
		m.update_state(DT, 0.0, 3.8, false, false)
	var intact: bool = m._death_condensed and not m._plates.is_empty()
	for part in [m._blade_l, m._blade_r] + m._plates:
		intact = intact and part.basis.determinant() != 0.0 and part.scale.length() < 0.01
	_check(intact, "Condensed Zerus: shattered blades and plates shrink without singular transforms")
	m.get_parent().queue_free()


## A smaller model changes the ring radius, never the path of its rotation.
func _test_quasar_rings() -> void:
	var normal := _spawn("quasar")
	var small := _spawn("quasar")
	small.scale = Vector3.ONE * 0.75
	normal.on_death()
	small.on_death()
	var error := 0.0
	for frame in 96:
		normal.update_state(DT, 0.0, 3.8, false, false)
		small.update_state(DT, 0.0, 3.8, false, false)
		for k in 2:
			var ring: Node3D = normal.get("_rings")[k]
			var other: Node3D = small.get("_rings")[k]
			var fall := small.ease01((small.death_t - 0.13 - 0.09 * k) / 0.61)
			var expected := ring.global_basis.scaled(Vector3.ONE * lerpf(0.75, 1.0, fall))
			for axis in 3:
				error = maxf(error, expected[axis].distance_to(other.global_basis[axis]))
	_check(error < 0.001, "Quasar's falling rings keep their orientation at reduced model scale (%.6f)" % error)
	normal.get_parent().free()
	small.get_parent().free()


## Every joint's rotation, position and scale, flattened, to compare poses.
## Joints are the model and every Node3D under it that isn't a mesh.
func _pose_of(m: ChampionModel) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var joints: Array = [m]
	joints.append_array(m.find_children("*", "Node3D", true, false).filter(
		func(n): return not (n is MeshInstance3D) and not (n is GPUParticles3D) and not (n is CPUParticles3D)))
	for n in joints:
		for v in [n.rotation, n.position, n.scale - Vector3.ONE]:
			out.append(v.x)
			out.append(v.y)
			out.append(v.z)
	return out


static func _diff(a: PackedFloat32Array, b: PackedFloat32Array) -> float:
	var d := 0.0
	for i in mini(a.size(), b.size()):
		d += absf(a[i] - b[i])
	return d


## The pose `secs` into a cast of `key` ("" for no cast at all).
func _cast_pose(n: String, key: String, secs: float) -> PackedFloat32Array:
	var m := _spawn(n)
	for i in 20:
		m.update_state(DT, 0.0, 3.8, false, false)
	if key != "":
		m.cast_key = key
		m.on_cast("")
	for i in int(secs / DT):
		m.update_state(DT, 0.0, 3.8, false, false)
	var p := _pose_of(m)
	m.get_parent().queue_free()
	return p


func _test_model(n: String) -> void:
	print("\n== %s" % n)
	var m := _spawn(n)
	var anims: Dictionary = m.ability_anims
	var moves := {}
	var covered := 0
	for k in ["Q", "W", "E", "R"]:
		if anims.has(k):
			moves[str(anims[k]).get_slice(":", 0)] = true
			covered += 1
		elif m.custom_casts.has(k):
			covered += 1
	_check(covered == 4, "%s has an animation for each of Q, W, E and R (%s, own poses %s)" % [n, anims, m.custom_casts])
	_check(anims.is_empty(), "%s poses its own casts (no shared library moves)" % n)
	_check(moves.size() == anims.size(), "%s's listed abilities use different moves" % n)
	m.get_parent().queue_free()
	var idle := _cast_pose(n, "", 0.2)
	var poses := {}
	for k in ["Q", "W", "E", "R"]:
		# Two moments of the move, so a wind-up and a strike both count.
		var p := _cast_pose(n, k, 0.12)
		p.append_array(_cast_pose(n, k, 0.24))
		poses[k] = p
		var still := idle.duplicate()
		still.append_array(idle)
		_check(_diff(p, still) > 0.6, "%s's %s cast moves the body (%.2f from idle)" % [n, k, _diff(p, still)])
	var keys := ["Q", "W", "E", "R"]
	var closest := INF
	for i in keys.size():
		for j in range(i + 1, keys.size()):
			closest = minf(closest, _diff(poses[keys[i]], poses[keys[j]]))
	_check(closest > 0.6, "%s's four casts look different from each other (closest pair %.2f apart)" % [n, closest])

	# Death.
	m = _spawn(n)
	for i in 10:
		m.update_state(DT, 0.0, 3.8, false, false)
	var glow_before := m.mat_core.emission_energy_multiplier
	var head_before: float = _top(m)
	m.on_death()
	for i in int(ChampionModel.DEATH_TIME / DT) + 5:
		m.update_state(DT, 0.0, 3.8, false, false)
	var head_after: float = _top(m)
	_check(head_after < head_before * 0.75, "%s falls (%s): top %.2f m -> %.2f m" % [n, m.death_style, head_before, head_after])
	_check(m.mat_core.emission_energy_multiplier < glow_before * 0.5, "%s's glow fades as it dies" % n)
	m.on_cast("")
	_check(m.cast_pulse == 0.0, "%s can't start a cast pose while dead" % n)
	m.on_revive()
	m.update_state(DT, 0.0, 3.8, false, false)
	_check(m.rotation.length() < 0.001 and m.position.length() < 0.001 and is_equal_approx(m.mat_core.emission_energy_multiplier, glow_before) and not m.dying,
		"%s stands back up with its glow on revive" % n)
	m.get_parent().queue_free()


## Height of the head, or of the highest mesh for bodies without one.
func _top(m: ChampionModel) -> float:
	if m.head != null:
		return m.head.global_position.y
	var top := 0.0
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		if mi.is_visible_in_tree():
			top = maxf(top, mi.global_position.y)
	return top


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _test_match() -> void:
	print("\n== In a match")
	var setup: MatchSetup = load("res://data/match_setup.tres")
	var old_blue := setup.blue_team.duplicate()
	var old_red := setup.red_team.duplicate()
	var vd: ChampionData = load("res://data/vigil.tres")
	setup.blue_team = [vd]
	setup.red_team = [load("res://data/corvid.tres")]
	Game.picked_champion = vd
	Game.picked_team_size = 1
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	setup.blue_team = old_blue
	setup.red_team = old_red
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	await _frames()
	var me = null
	var foe = null
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion:
			if u.team == Game.TEAM_BLUE:
				me = u
			else:
				foe = u
	_check(me != null and foe != null and me.model != null, "Voyagers spawned with models")
	if me == null or foe == null:
		return
	me.take_damage(me.max_hp * 10.0 + me.shield + 10000.0, foe, Unit.DMG_TRUE)
	await _frames(3)
	_check(not me.alive and me.visible and me.is_dying() and me.model.dying, "a dead Voyager stays drawn while it falls")
	var bars_hidden := true
	for c in me.get_children():
		if c != me.model and c is Node3D and c.visible:
			bars_hidden = false
	_check(bars_hidden, "its health bar, name and status looks hide while it falls")
	await get_tree().create_timer(ChampionModel.DEATH_TIME + 0.4).timeout
	_check(not me.visible and not me.is_dying(), "the body hides once the fall ends")
	me.respawn_left = 0.01
	await get_tree().create_timer(0.3).timeout
	_check(me.alive and me.visible and not me.model.dying and me.model.rotation.length() < 0.001, "on respawn it stands up straight")

	# Online: a puppet falls when the death message arrives. The server only
	# sends events the team can see, so the client's own vision answers here.
	var local_vision = Game.vision
	Game.vision = ClientVision.new()
	foe.puppet = true
	var ev := {"e": "cast", "unit": foe, "st": "corvid:R", "ak": "dash"}
	foe.model.cast_key = "R"
	foe.model.on_cast("dash")
	foe.model.update_state(DT, 0.0, 0.0, false, false)
	var pulse: float = foe.model.cast_pulse
	FxDirector.play(ev, true)
	_check(pulse < 1.0 and foe.model.cast_pulse == pulse, "predicted FX do not restart a cast")
	foe.dashing = true
	foe._update_model(DT)
	_check(foe.model.cast_pulse < pulse, "a dash snapshot does not restart an active pose")
	foe.dashing = false
	foe._update_model(DT)
	foe.model.cast_pulse = 0.0
	foe.dashing = true
	foe._update_model(DT)
	_check(foe.model.cast_key == "" and foe.model.cast_pulse > 0.0, "an idle puppet gets a plain dash")
	foe.dashing = false
	FxDirector.play(ev)
	_check(foe.model.cast_key == "R" and foe.model.cast_pulse == 1.0, "a remote event still poses the puppet")
	Game.vision.free()
	Game.vision = local_vision
	foe.alive = false
	Game.unit_died.emit(foe, me)
	await _frames(3)
	_check(foe.is_dying() and foe.model.dying, "a puppet plays its fall from the death message")
	foe.alive = true
	await _frames(3)
	_check(not foe.model.dying and foe.model.rotation.length() < 0.001, "a puppet that comes back alive stands up")
