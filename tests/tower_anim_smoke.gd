extends Node
## Headless test: a tower's model charges up while its shot winds up, kicks
## when the shot leaves and settles back (visuals/tower_anim.gd). Run from
## the project folder:
##   godot --headless --path . res://tests/tower_anim_smoke.tscn
## Offline the kick comes from the tower's own shot, online from the server's
## "attack" event, and a tower that is only a puppet never kicks by itself.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const DT := 1.0 / 60.0

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _start() -> void:
	Game.presentation = true
	Game.world = Node3D.new()
	add_child(Game.world)
	var tower := _tower(false)
	var a := TowerAnim.of(tower)
	_check(a != null, "a tower's model has an animator")
	if a != null:
		_check(a.is_processing(), "it runs where someone is watching")
		a.set_process(false)
		_plays(tower, a)
		tower._release_attack(_tower(false, Game.TEAM_RED))
		_check(a._strike == 1.0, "the tower's own shot makes it kick")
		_online()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _tower(puppet: bool, team := Game.TEAM_BLUE) -> Tower:
	var t := Tower.new()
	t.configure(team)
	t.puppet = puppet
	add_child(t)
	t.set_process(false)
	return t


func _step(a: TowerAnim, secs: float) -> void:
	for i in roundi(secs / DT):
		a._process(DT)


## Every moving pivot's place, turn and size.
func _pivots(a: TowerAnim) -> Array:
	return [a._crown.transform, a._ring.position, a._ring.scale, a._orb.transform]


func _moved(x: Array, y: Array) -> bool:
	for i in x.size():
		if not x[i].is_equal_approx(y[i]):
			return true
	return false


## The same moment of the idle, resting, charging and kicking.
func _plays(tower: Tower, a: TowerAnim) -> void:
	a._t = 5.0
	a._pose(0.0)
	var rest := _pivots(a)
	tower._windup_left = 0.1
	_step(a, TowerAnim.WIND_TIME + 0.05)
	_check(a._wind == 1.0, "a wind-up charges it fully")
	a._t = 5.0
	a._pose(0.0)
	_check(_moved(rest, _pivots(a)), "charging moves the model")
	tower._windup_left = -1.0
	a.strike()
	a._t = 5.0
	a._pose(1.0)
	_check(_moved(rest, _pivots(a)), "the kick moves the model")
	_step(a, TowerAnim.STRIKE_TIME + 0.2)
	a._t = 5.0
	a._pose(a._strike_curve())
	_check(not _moved(rest, _pivots(a)), "it settles back to its idle")


func _online() -> void:
	var tower := _tower(true)
	var a := TowerAnim.of(tower)
	a.set_process(false)
	FxDirector.play({"e": "attack", "unit": tower, "tgt": null})
	_check(a._strike == 1.0, "online, the server's shot makes it kick")
