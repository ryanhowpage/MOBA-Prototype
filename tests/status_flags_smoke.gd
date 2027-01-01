extends Node
## StatusFx.extra_flags reads unit timers directly because the server calls it
## for every unit on every tick. This checks that it still says what
## StatusFx.active says, for each status alone and for random mixes, on a
## Voyager, a minion, a pet and a tower. StatusFx.apply_extra_flags2 is checked
## the same way: every field in the FLAGS2 table a unit has gets its own bit.
## Also checks Game.enemy_towers_of.

const BITS := {
	"haste": StatusFx.FLAG_HASTE, "jammed": StatusFx.FLAG_JAMMED, "burn": StatusFx.FLAG_BURN,
	"wounds": StatusFx.FLAG_WOUNDS, "revealed": StatusFx.FLAG_REVEALED, "empowered": StatusFx.FLAG_EMPOWERED,
	"amplified": StatusFx.FLAG_AMPLIFIED, "guarded": StatusFx.FLAG_GUARDED, "immune": StatusFx.FLAG_IMMUNE,
	"regen": StatusFx.FLAG_REGEN, "leashed": StatusFx.FLAG_LEASHED, "sight_capped": StatusFx.FLAG_SIGHT_CAPPED,
	"grounded": StatusFx.FLAG_GROUNDED, "shredded": StatusFx.FLAG_SHREDDED, "marked": StatusFx.FLAG_MARKED,
	"branded": StatusFx.FLAG_BRANDED, "frenzied": StatusFx.FLAG_FRENZIED, "hunted": StatusFx.FLAG_HUNTED,
	"enlarged": StatusFx.FLAG_ENLARGED, "flocked": StatusFx.FLAG_FLOCKED, "scattered": StatusFx.FLAG_SCATTERED,
}
## Timers behind those statuses; a unit without one skips it.
const TIMERS := ["haste_time", "jam_time", "burn_time", "wounded_time", "empower_time", "amplify_time",
	"guard_time", "cc_immune_time", "hot_time", "leash_time", "sight_cap_time", "grounded_time", "shred_time",
	"mark_time", "brand_time", "frenzy_time", "hunted_time", "grow_time", "scatter_time", "heal_block_time"]

var _failed := 0


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failed += 1


func _from_active(u) -> int:
	var on := StatusFx.active(u)
	var f := 0
	for id in BITS:
		if on.has(id):
			f |= BITS[id]
	return f


func _apply(u, timers: Array) -> void:
	for t in TIMERS:
		if t in u:
			u.set(t, 3.0 if timers.has(t) else 0.0)
	u.flock_stacks = 2 if timers.has("flock") else 0
	u.revealed_until = Game.match_time + (3.0 if timers.has("revealed") else -1.0)
	if u is Champion:
		u.wound_strength = 0.4
		u.timed_stats.erase("hot_mags")
		if timers.has("hot_mags"):
			u.timed_stats["hot_mags"] = {}
		u.heal_cuts.clear()
		if timers.has("cut"):
			u.heal_cuts["test"] = {"key": "test", "pct": 0.3, "until": Game.match_time + 3.0, "heals": true, "shields": false, "owner": null}


## The fields of `u` that the second status word `bits` left wrong. `defer_jump`
## leaves "jump_time" alone.
func _wrong_fields(u, bits: int, defer_jump: bool) -> Array:
	var wrong := []
	for id in StatusFx.FLAGS2:
		var field: String = StatusFx.FLAGS2[id][1]
		if field in u:
			u.set(field, 7.0)
	StatusFx.apply_extra_flags2(u, bits, defer_jump)
	for id in StatusFx.FLAGS2:
		var field: String = StatusFx.FLAGS2[id][1]
		if not field in u:
			continue
		var want := 1.0 if bits & (1 << int(StatusFx.FLAGS2[id][0])) else 0.0
		if defer_jump and field == "jump_time":
			want = 7.0
		if float(u.get(field)) != want:
			wrong.append(field)
	return wrong


## The FLAGS2 statuses of `u` that active() misses, or shows with no field set.
## Each one is tried alone, so its field must be in the quick "nothing is on"
## checks (is_plain, _is_plain_voyager) that active() asks first.
func _missed_alone(u) -> Array:
	var missed := []
	for id in StatusFx.FLAGS2:
		var field: String = StatusFx.FLAGS2[id][1]
		if not field in u:
			continue
		if StatusFx.active(u).has(id):
			missed.append("%s without its field" % id)
		u.set(field, 1.0)
		var on := StatusFx.active(u)
		# Only some viewers see the shimmer of a minion that carries Stowaway.
		if not on.has(id) and not (id == "stow_carrying" and not StatusFx.sees_stow(u)):
			missed.append(id)
		u.set(field, 0.0)
	return missed


func _run() -> void:
	reparent(get_tree().root)
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	for i in 5:
		await get_tree().process_frame
	# From here on nothing awaits, so no unit's timers move while we set them.
	var picks := {}
	for u in Game.units:
		if is_instance_valid(u) and u.alive:
			var kind := "Voyager" if u is Champion else "tower" if u is Tower else ""
			if kind != "" and not picks.has(kind):
				picks[kind] = u
	for extra in [["minion", Minion.new()], ["pet", Pet.new()]]:
		extra[1].team = Game.TEAM_BLUE
		extra[1].puppet = true
		Game.world.add_child(extra[1])
		picks[extra[0]] = extra[1]
	_check(picks.has("Voyager") and picks.has("tower"), "the match has a Voyager and a tower to test")
	var names := TIMERS + ["flock", "revealed", "hot_mags", "cut"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for kind in picks:
		var u = picks[kind]
		u.alive = true
		var wrong := []
		var seen := 0
		for n in names:
			_apply(u, [n])
			seen |= StatusFx.extra_flags(u)
			if StatusFx.extra_flags(u) != _from_active(u):
				wrong.append(n)
		for i in 300:
			var mix := names.filter(func(_n): return rng.randf() < 0.3)
			_apply(u, mix)
			if StatusFx.extra_flags(u) != _from_active(u):
				wrong.append(mix)
		_check(wrong.is_empty(), "%s: the snapshot flags match the statuses shown (%s)" % [kind, wrong.slice(0, 3)])
		_check(seen != 0, "%s: the statuses set flags at all" % kind)
		_apply(u, names)
		u.alive = false
		_check(StatusFx.extra_flags(u) == 0, "%s: a fallen unit sends none" % kind)
		u.alive = true
		_apply(u, [])
		var off := []
		for i in 200:
			off.append_array(_wrong_fields(u, rng.randi(), i % 2 == 1))
		_wrong_fields(u, 0, false)
		_check(off.is_empty(), "%s: each bit of the second status word sets its own field (%s)" % [kind, off.slice(0, 3)])
		var alone := _missed_alone(u)
		_check(alone.is_empty(), "%s: each status of the second word shows when it is the only one (%s)" % [kind, alone])
	for team in Game.teams():
		var want := Game.enemies_of(team).filter(func(u): return u is Tower)
		_check(not want.is_empty() and Game.enemy_towers_of(team) == want, "team %d: the enemy tower list matches the full scan" % team)
	var t = picks.tower
	Game.unregister(t)
	_check(not Game.towers.has(t), "a removed tower leaves the list")
	Game.register(t)
	picks.minion.free()
	picks.pet.free()
	print("ALL PASSED" if _failed == 0 else "%d FAILED" % _failed)
	get_tree().quit(1 if _failed > 0 else 0)
