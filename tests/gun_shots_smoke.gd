extends Node
## Headless test for the light that runs through open guns (GunShots). Run
## from the project folder:
##   godot --headless --path . res://tests/gun_shots_smoke.tscn
## 1. Every Voyager in GunShots.ROWS loads its light, on a gun node the model
##    script really has, and still uses its sculpted mesh.
## 2. Only the listed keys light the gun, and each of them is one of the
##    Voyager's abilities.
## 3. An attack lights the gun that fires it: one of a pair, or both.
## 4. A run without a display (the dedicated server) makes none of it.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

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
	for i in 4:
		_step(m, 0.18, true)
		m.on_attack()
		var lit := _lit_during(m, 0.1)
		var want: int = 1 if id == "strafe" else row.guns.size()
		_check(lit.size() == want, "%s attack %d lights %d gun(s), found %s" % [id, i + 1, want, lit])
		_step(m, 1.0)
		_check(_lit(m).is_empty(), "%s's gun goes dark after attack %d" % [id, i + 1])
	var keys := []
	for a in data.abilities:
		if a == null or a.key in keys:
			continue
		keys.append(a.key)
		m.cast_key = a.key
		m.on_cast(a.kind)
		var lead: float = row.casts[a.key][1] if row.casts.has(a.key) else 0.3
		var lit := _lit_during(m, lead + 0.1)
		_check(lit.is_empty() != row.casts.has(a.key), "%s %s %s the gun" % [id, a.key, "lights" if row.casts.has(a.key) else "does not light"])
		_step(m, 1.5)
	for k in row.casts:
		_check(k in keys, "%s has an ability on %s" % [id, k])
	m.on_attack()
	m.on_death()
	_step(m, 1.0)
	_check(_lit(m).is_empty(), "%s's gun is dark when dead" % id)
	m.free()
