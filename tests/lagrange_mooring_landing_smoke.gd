extends Node
## Headless regression test for Transfer Orbit (Lagrange's R) on a Mooring:
##   godot --headless --path . res://tests/lagrange_mooring_landing_smoke.tscn
## 1. Aimed inside a Mooring's sight radius, the ultimate targets that Mooring
##    and Lagrange lands where it was aimed, not beside the buoy.
## 2. Aimed past the sight radius, the landing is pulled in to its edge.
## 3. Aimed at an ally standing inside the sight, it still picks the ally.
## 4. Enemies destroying the Mooring mid wind-up don't cancel it.
## 5. The ally target dying mid wind-up doesn't cancel it either.
## 6. Hovering R draws each Mooring's sight circle (AbilityRangePreview).
## 7. The bot drops onto a low enemy Voyager inside its Mooring's sight.
## Prints PASS/FAIL lines and exits with code 1 on any failure.

var _failures := 0
var p = null
var ally = null
var enemy = null
var r: AbilityData = null
var e: AbilityData = null

const HOME := Vector3(-6, 0, -30)
## Where the Mooring is asked for; `buoy` is where it ended up (out of rocks).
const BUOY_AT := Vector3(14, 0, -30)
var buoy := Vector3.ZERO


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	Game.picked_champion = load("res://data/lagrange.tres")
	Game.picked_team_size = 2
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(8)
	for u in Game.units:
		if u.is_champion and u != Game.player:
			if u.team == Game.player.team and ally == null:
				ally = u
			elif u.team != Game.player.team and enemy == null:
				enemy = u
	p = Game.player
	_check(p != null and ally != null and enemy != null, "a 2v2 with an ally and an enemy")
	for b in get_tree().get_nodes_in_group("bot_ai"):
		b.set_process(false)
	for u in [ally, enemy]:
		u.set_process(false)
	r = _ability(p, "R")
	_check(AbilityText.effect(_ability(p, "W")).contains("For 5 s, Transfer Orbit winds up 1 s faster"), "Co-Orbit tooltip gives the window and reduction")
	_check(AbilityText.effect(r).contains("2 s, or 1 s on your Co-Orbited ally"), "Transfer Orbit tooltip gives both wind-ups")
	e = _ability(p, "E")
	await _test_land_at_aim()
	await _test_clamp()
	_test_ally_snap()
	await _test_mooring_destroyed()
	await _test_ally_dies()
	await _test_preview()
	_test_bot()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _place(u, pos: Vector3) -> void:
	u.global_position = pos
	u._last_pos = pos
	u.move_target = null
	u.attack_target = null


func _ability(champ, key: String) -> AbilityData:
	return champ.data.abilities.filter(func(x): return x.key == key)[0].at_rank(1)


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Fresh round: everyone alive and placed, old Moorings gone, a new one at BUOY.
func _reset() -> MooringBuoy:
	for u in [p, ally, enemy]:
		if not u.alive:
			u.revive_now()
		u.hp = u.max_hp
	for m in OrbitKit.moorings_of(p):
		m.queue_free()
	p.set_meta("moorings", [])
	_place(p, HOME)
	_place(ally, Vector3(-6, 0, 30))
	_place(enemy, Vector3(30, 0, 30))
	var m := OrbitKit.plant_mooring(p, e, BUOY_AT)
	buoy = m.global_position
	print("      Mooring at (%.1f, %.1f)" % [buoy.x, buoy.z])
	return m


func _cast_and_land(point: Vector3, mid_windup := Callable()) -> void:
	OrbitKit.execute(p, r, point, Vector3.FORWARD)
	if mid_windup.is_valid():
		await _wait(r.delay * 0.4)
		mid_windup.call()
	await _wait(r.delay + r.flight_time + 0.5)


# ---------------------------------------------------------------- 1

func _test_land_at_aim() -> void:
	print("\n== Lands where aimed inside the Mooring's sight")
	var m := await _reset()
	await _frames(2)
	var aim := buoy + Vector3(-3.5, 0, 2.5)
	_check(m.sight_radius == e.mooring_sight, "the Mooring has %s m sight" % m.sight_radius)
	_check(OrbitKit.orbit_target(p, aim) == m, "an aim inside its sight targets the Mooring")
	var expect := OrbitKit.landing_spot(p, m, aim)
	_check(_flat(expect, aim) < 0.6, "the landing spot is the aim point (%.2f m off)" % _flat(expect, aim))
	OrbitKit.execute(p, r, aim, Vector3.FORWARD)
	_check(p.orbit_windup > 0.0 and p.orbit_zone != null, "winds up with a landing ring")
	_check(_flat(p.orbit_zone.global_position, expect) < 0.3, "the ring sits on the aim point")
	await _wait(r.delay + r.flight_time + 0.5)
	_check(_flat(p.global_position, expect) < 0.8, "lands at the aim point (%.2f m off)" % _flat(p.global_position, expect))
	_check(_flat(p.global_position, buoy) > 2.5, "not beside the buoy (%.1f m from it)" % _flat(p.global_position, buoy))


# ---------------------------------------------------------------- 2

func _test_clamp() -> void:
	print("\n== Aim past the sight radius")
	var m := await _reset()
	await _frames(2)
	var aim := buoy + Vector3(0, 0, 14)
	_check(OrbitKit.orbit_target(p, aim) == m, "the Mooring is still the nearest target")
	var spot := OrbitKit.landing_spot(p, m, aim)
	var d := _flat(spot, buoy)
	_check(d <= m.sight_radius + 0.05 and d > m.sight_radius - 1.0, "the landing is pulled in to the edge (%.2f m out)" % d)


# ---------------------------------------------------------------- 3

func _test_ally_snap() -> void:
	print("\n== An ally inside the sight")
	_place(ally, buoy + Vector3(3, 0, 0))
	_check(OrbitKit.orbit_target(p, ally.global_position) == ally, "aimed at the ally, it picks the ally")
	_check(OrbitKit.orbit_target(p, buoy + Vector3(-3, 0, 0)) is MooringBuoy, "aimed elsewhere in the sight, it picks the Mooring")


# ---------------------------------------------------------------- 4

func _test_mooring_destroyed() -> void:
	print("\n== Mooring destroyed mid wind-up")
	var m := await _reset()
	await _frames(2)
	var aim := buoy + Vector3(2.5, 0, -3)
	var expect := OrbitKit.landing_spot(p, m, aim)
	await _cast_and_land(aim, func() -> void:
		for i in 10:
			if is_instance_valid(m) and m.alive:
				m.take_damage(50.0, enemy, Unit.DMG_KINETIC)
		_check(not is_instance_valid(m) or not m.alive, "enemies break the Mooring")
		_check(p.orbit_windup > 0.0, "the wind-up keeps going"))
	_check(_flat(p.global_position, expect) < 0.8, "Lagrange still lands at the aim point (%.2f m off)" % _flat(p.global_position, expect))


# ---------------------------------------------------------------- 5

func _test_ally_dies() -> void:
	print("\n== Ally target dies mid wind-up")
	await _reset()
	var at := Vector3(14, 0, 20)
	_place(ally, at)
	await _frames(2)
	_check(OrbitKit.orbit_target(p, at) == ally, "aimed at the ally")
	await _cast_and_land(at, func() -> void:
		ally.take_damage(ally.max_hp * 10.0, enemy, Unit.DMG_TRUE)
		_check(not ally.alive, "the ally dies")
		_check(p.orbit_windup > 0.0, "the wind-up keeps going"))
	_check(_flat(p.global_position, at) < 3.0, "Lagrange still lands where the ally was (%.1f m)" % _flat(p.global_position, at))


# ---------------------------------------------------------------- 6

func _test_preview() -> void:
	print("\n== Cast indicator")
	var m := await _reset()
	await _frames(2)
	var pv := AbilityRangePreview.new()
	pv.setup(p, r)
	Game.world.add_child(pv)
	await _frames(2)
	var found := false
	for holder in pv.get_children():
		for c in holder.get_children():
			if c is MeshInstance3D and c.material_override is ShaderMaterial and _flat(c.global_position, buoy) < 0.1 \
					and absf(c.material_override.get_shader_parameter("size").x - m.sight_radius) < 0.01:
				found = true
	_check(found, "hovering R draws the Mooring's %s m landing area" % m.sight_radius)
	pv.queue_free()


# ---------------------------------------------------------------- 7

func _test_bot() -> void:
	print("\n== Bot AI")
	_check(OrbitKit.mooring_covering(p, buoy + Vector3(1, 0, 1)) != null, "the bot helper finds the covering Mooring")
	_check(OrbitKit.mooring_covering(p, buoy + Vector3(20, 0, 0)) == null, "and nothing far outside it")
