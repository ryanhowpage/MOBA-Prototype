extends Node3D
## Headless test for basic attacks thrown from a hand (HandShots). Run from
## the project folder:
##   godot --headless --path . res://tests/hand_shots_smoke.tscn
## 1. Every Voyager with a flying attack has an open gun or a row here, so
##    none of them is back to a plain ball.
## 2. The bolt leaves from a part the model script has, close to the body and
##    never from someone hidden or dead.
## 3. Every one of them draws its own bolt, release and hit, and no two bolts
##    are built the same.
## 4. The shot itself is untouched: same place, speed and landing with the
##    drawing on or off.
## 5. A decoy's bolt is its Voyager's, so it doesn't give it away.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const DT := 1.0 / 60.0
var _failures := 0


func _ready() -> void:
	GunCharge.force = true
	AbilityFx.force = true
	Game.world = self
	for path in DirAccess.get_files_at("res://data"):
		if not path.ends_with(".tres"):
			continue
		var data := load("res://data/" + path) as ChampionData
		if data != null and data.projectile_speed > 0.0 and data.attack_range >= 3.0:
			var id := path.get_basename()
			_check(HandShots.ROWS.has(id) or GunShots.ROWS.has(id) or id == "beepis", "%s's attack has a look of its own" % id)
	var seen := {}
	for id: String in HandShots.ROWS:
		_test(id, seen)
	_test_flight()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _voyager(id: String, team: int, at: Vector3) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), team)
	add_child(c)
	c.global_position = at
	return c


## The parts under `n`, as text: what tells two bolts apart.
func _built(n: Node) -> String:
	var out := ""
	for c in n.find_children("*", "", true, false):
		if c is MultiMeshInstance3D:
			out += "%s x%d;" % [c.name.rstrip("0123456789@"), c.multimesh.instance_count]
			var mat := c.material_override as ShaderMaterial
			if mat != null:
				out += "%s%s;" % [mat.get_shader_parameter("mid"), mat.get_shader_parameter("low")]
		elif c is MeshInstance3D:
			out += "%s;" % c.mesh.get_class()
	return out


func _test(id: String, seen: Dictionary) -> void:
	var u := _voyager(id, Game.TEAM_BLUE, Vector3.ZERO)
	AbilityFx.viewer_team = Game.TEAM_BLUE
	_check(HandShots.id_of(u) == id, "%s is known by its row" % id)
	for i in 12:
		u.model.update_state(DT, 0.0, 3.8, true, false)
	u.model.on_attack()
	for i in 4:
		u.model.update_state(DT, 0.0, 3.8, false, false)
	var tip: Variant = HandShots.tip(u)
	_check(tip != null, "%s's bolt has a place to start" % id)
	if tip != null:
		var off: Vector3 = tip - u.global_position
		_check(Vector2(off.x, off.z).length() < 1.8 and off.y > 0.3 and off.y < 3.2, "%s's bolt starts at the body, %s" % [id, off])
	var rec := AttackFx.look(u)
	_check(rec.get("hand", false), "%s's look comes from its kit" % id)
	var parts := {}
	for part in ["bolt", "loose", "landed"]:
		var root := Node3D.new()
		add_child(root)
		FxKit.of(rec.key).call(part, root, rec, u)
		parts[part] = _built(root)
		_check(parts[part] != "", "%s draws its %s" % [id, part])
		root.free()
	_check(not seen.has(parts.bolt), "%s's bolt is not %s's" % [id, seen.get(parts.bolt, "anyone")])
	seen[parts.bolt] = id
	if id == "mirage":
		var d := Decoy.spawn(u, Game.TEAM_BLUE, 5.0, Vector3(2, 0, 0))
		_check(HandShots.id_of(d) == id and AttackFx.look(d) == rec, "a decoy throws what she throws")
		_check(HandShots.tip(d) != null, "a decoy's bolt leaves its own lantern")
		d.free()
	u.visible = false
	_check(HandShots.tip(u) == null, "%s's bolt has no start out of sight" % id)
	u.visible = true
	u.alive = false
	_check(HandShots.tip(u) == null, "%s's bolt has no start when dead" % id)
	u.free()


## Where a shot is, frame by frame, until it is gone.
func _fly(drawn: bool) -> Array:
	Game.presentation = drawn
	var a := _voyager("oort", Game.TEAM_BLUE, Vector3.ZERO)
	var b := _voyager("bloom", Game.TEAM_RED, Vector3(3.6, 0, 0))
	a.set_process(false)
	b.set_process(false)
	var shot := Projectile.new()
	shot.setup(a, b, 10.0, a.projectile_speed, Color.WHITE)
	add_child(shot)
	shot.set_process(false)
	shot.global_position = Vector3(0, a.projectile_origin_height, 0)
	var out := [b.hp]
	for i in 90:
		if shot.is_queued_for_deletion():
			break
		shot._process(DT)
		out.append(shot.global_position)
	out.append(b.hp)
	shot.free()
	a.free()
	b.free()
	Game.presentation = true
	return out


func _test_flight() -> void:
	var plain := _fly(false)
	var drawn := _fly(true)
	_check(plain == drawn, "the shot flies and lands the same with its bolt drawn (%d frames)" % (drawn.size() - 2))
	_check(drawn[0] > drawn[-1], "it hits")
