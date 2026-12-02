extends Node3D
## Zerus's Crystallize execute respects Mirage's Shimmer death-save (N16).

var failures := 0

func check(ok: bool, description: String) -> void:
	print(("PASS " if ok else "FAIL ") + description)
	if not ok:
		failures += 1

func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	var c := Champion.new()
	c.apply_data(load("res://data/zerus.tres"), Game.TEAM_BLUE)
	add_child(c)
	c.ranks.E = 1
	c._refresh_ability("E")
	c.zerus.change_form(c, "condensed")
	var crystal: AbilityData = c.abilities.E
	var t := Champion.new()
	t.apply_data(load("res://data/glass.tres"), Game.TEAM_RED)
	add_child(t)
	t.position = Vector3.RIGHT * 2
	t.energy_resist = 0
	var m := Champion.new()
	m.apply_data(load("res://data/mirage.tres"), Game.TEAM_RED)
	add_child(m)
	m.position = Vector3.RIGHT * 6

	# The shatter itself is lethal: Shimmer saves at 1 health and the execute must not override it.
	m.note_ally_shield(t)
	t.hp = 5
	shatter_now(c, t, crystal, 6)
	check(t.alive and t.hp == 1.0, "a Shimmer save on the shatter hit is not overridden by the execute")

	# The shatter leaves the target under the execute threshold: Shimmer saves from the execute.
	reset(t)
	m._shimmer_ready.clear()
	m.note_ally_shield(t)
	t.max_hp = 100000
	t.hp = t.max_hp * c.abilities.R.execute_threshold * 0.9
	shatter_now(c, t, crystal, 6)
	check(t.alive and t.hp == 1.0 and not t.targetable, "Shimmer saves a Voyager from the Crystallize execute")

	# Without Shimmer the execute still kills.
	reset(t)
	t.hp = t.max_hp * c.abilities.R.execute_threshold * 0.9
	shatter_now(c, t, crystal, 6)
	check(not t.alive, "Crystallize still executes when no Shimmer is ready")
	print("Zerus Shimmer execute failures: ", failures)
	get_tree().quit(1 if failures else 0)

## Back to full health, out of Shimmer's veil.
func reset(t: Champion) -> void:
	t._respawn()
	t.veil_time = 0.0
	t.stealthed = false
	t.targetable = true

func shatter_now(c: Champion, target: Champion, a: AbilityData, n: int) -> void:
	c.zerus.shells[target] = {"a": a, "n": n, "at": Game.match_time}
	c.zerus.tick(c, 0)
