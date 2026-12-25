extends Node
## Headless test for the light that runs through open guns (GunShots). Run
## from the project folder:
##   godot --headless --path . res://tests/gun_shots_smoke.tscn
## 1. Every Voyager in GunShots.ROWS loads its light, on a gun node the model
##    script really has, and still uses its sculpted mesh.
## 2. Only the listed keys light the gun, and each of them is one of the
##    Voyager's abilities.
## 3. An attack lights the gun that fires it: one of a pair, or both.
## 4. The flying shot is as thick as the barrel, whatever its recipe draws.
## 5. Strafe's guns fire different shots: the Right one's burns, the Left
##    one's is an arc, a burst from both is both (StrafeGuns).
## 6. Nothing comes out of the gun of someone hidden or dead.
## 7. A run without a display (the dedicated server) makes none of it.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

## Stands in for the Champion that wears the model.
class Wearer extends Node3D:
	var model: ChampionModel


const DT := 1.0 / 60.0
var _failures := 0


func _ready() -> void:
	GunCharge.force = false
	var plain := _spawn(GunShots.ROWS.keys()[0])
	_check(plain.gun_shots == null, "a run without a display makes no gun light")
	plain.free()
	GunCharge.force = true
	for id in GunShots.ROWS:
		_test(id)
	_test_strafe()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _spawn(id: String) -> ChampionModel:
	var m := ChampionModel.create(load("res://data/%s.tres" % id), Color(0.3, 0.55, 1.0))
	add_child(m)
	return m


func _step(m: ChampionModel, seconds: float, winding := false) -> void:
	for i in roundi(seconds / DT):
		m.update_state(DT, 0.0, 3.8, winding, false)


## Which of the model's guns are lit now.
func _lit(m: ChampionModel) -> Array:
	var out := []
	for i in m.gun_shots._guns.size():
		if m.gun_shots._guns[i].phase in [GunCharge.CHARGING, GunCharge.LEAVING, GunCharge.DRAINING]:
			out.append(i)
	return out


## Every gun that was lit at any moment of the next `seconds`.
func _lit_during(m: ChampionModel, seconds: float) -> Array:
	var seen := {}
	for i in roundi(seconds / DT):
		_step(m, DT)
		for g in _lit(m):
			seen[g] = true
	return seen.keys()


## Puts the gun in use, for a Voyager who also fights without it.
func _take_gun(m: ChampionModel, row: Dictionary) -> void:
	if row.has("when"):
		m.set(row.when, true)


func _test(id: String) -> void:
	var row: Dictionary = GunShots.ROWS[id]
	var data: ChampionData = load("res://data/%s.tres" % id)
	var m := _spawn(id)
	_check(m.gun_shots != null, "%s has a gun light" % id)
	if m.gun_shots == null:
		return
	_check(m.sculpted != null, "%s keeps its sculpted mesh" % id)
	_step(m, 0.5)
	_check(_lit(m).is_empty(), "%s's gun is dark at rest" % id)
	_take_gun(m, row)
	for i in 4:
		_step(m, 0.18, true)
		m.on_attack()
		var lit := _lit_during(m, 0.1)
		var want: int = row.get("attack", 1)
		_check(lit.size() == want, "%s attack %d lights %d gun(s), found %s" % [id, i + 1, want, lit])
		_step(m, 1.0)
		_check(_lit(m).is_empty(), "%s's gun goes dark after attack %d" % [id, i + 1])
	var keys := []
	for a in data.abilities:
		if a == null or a.key in keys:
			continue
		keys.append(a.key)
		_take_gun(m, row)
		m.cast_key = a.key
		m.on_cast(a.kind)
		var lead: float = row.casts[a.key][1] if row.casts.has(a.key) else 0.3
		var lit := _lit_during(m, lead + 0.1)
		_check(lit.is_empty() != row.casts.has(a.key), "%s %s %s the gun" % [id, a.key, "lights" if row.casts.has(a.key) else "does not light"])
		_step(m, 1.5)
	for k in row.casts:
		_check(k in keys, "%s has an ability on %s" % [id, k])
	var u := Wearer.new()
	add_child(u)
	m.reparent(u)
	u.model = m
	if row.has("when"):
		m.set(row.when, false)
		_check(GunShots.muzzle(u) == null, "%s has no muzzle while the gun is away" % id)
	_take_gun(m, row)
	_check(GunShots.muzzle(u) != null, "%s's muzzle can be found" % id)
	u.visible = false
	_check(GunShots.muzzle(u) == null, "%s's muzzle can't be found out of sight" % id)
	u.visible = true
	for key in ["passive:" + id, id + ":Q", id + ":E", id + ":R"]:
		var look := Node3D.new()
		add_child(look)
		AbilityFx._shape(look, FxCatalog.recipe(key), 0.75)
		GunShots.fit(look, u)
		var thick := GunShots._thickness(look, Transform3D.IDENTITY)
		_check(thick <= GunShots.bore(u) + 0.001, "%s shot is %.3f thick in a %.3f barrel" % [key, thick, GunShots.bore(u)])
		look.free()
	m.on_attack()
	m.on_death()
	_step(m, 1.0)
	_check(_lit(m).is_empty(), "%s's gun is dark when dead" % id)
	_check(GunShots.muzzle(u) == null, "%s's muzzle can't be found when dead" % id)
	u.free()


func _test_strafe() -> void:
	var w := Wearer.new()
	add_child(w)
	w.model = _spawn("strafe")
	w.model.reparent(w)
	_step(w.model, 0.1)
	_check(w.model._flash_r.mesh != w.model._flash_l.mesh, "Strafe's muzzle flashes are two shapes")
	var shots := {"R": [true, false], "L": [false, false], "both": [false, true]}
	for gun: String in shots:
		w.model._last_right = shots[gun][0]
		w.model._last_both = shots[gun][1]
		var look := Node3D.new()
		w.add_child(look)
		StrafeGuns.dress(w, look, w)
		var shot := look.get_child(0)
		shot._process(DT)
		var burns := false
		var arcs := false
		for part in shot.get_children():
			burns = burns or part is FlameFx.Fire
			arcs = arcs or part is StrafeGuns.Arc
		_check(shot.gun == gun and burns == (gun != "L") and arcs == (gun != "R"), "Strafe's %s shot looks like its gun" % gun)
		look.free()
	# The gun the shot carries counts, not the one the model has moved on to.
	w.model._last_both = false
	w.model._last_right = false
	var fired := Projectile.new()
	fired.strafe_gun = "R"
	var held := Node3D.new()
	w.add_child(held)
	StrafeGuns.dress(fired, held, w)
	held.get_child(0)._process(DT)
	_check(held.get_child(0).gun == "R", "Strafe's shot keeps its own gun when she fires again")
	fired.free()
	# Someone without a model is nobody's shooter, and no crash.
	var bare := Champion.new()
	_check(not GunShots._in_sight(bare), "a Voyager without a model has no muzzle")
	bare.free()
	w.free()
