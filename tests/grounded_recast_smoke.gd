extends Node3D
## Grounded (or rooted) blocks mobility recasts without using them up, and a
## grounded Waypoint recast keeps the Waypoint (N29).
var failures := 0

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func unit(id: String, side: int, at: Vector3) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), side)
	c.position = at
	add_child(c)
	c.set_process(false)
	for k in c.ability_order:
		c.ranks[k] = 1
		c._refresh_ability(k)
	c.mana = c.max_mana
	return c


func open_window(c: Champion, key: String) -> void:
	c._recast_until[key] = Game.match_time + 5.0


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self

	# Drydock Tow Back (engage_dash).
	var dock := unit("drydock", Game.TEAM_BLUE, Vector3.ZERO)
	open_window(dock, "E")
	dock._dash_origin = Vector3.RIGHT * 5.0
	dock.grounded_time = 1.0
	check(not dock.cast("E", Vector3.ZERO) and not dock.dashing, "grounded Drydock can't Tow Back")
	check(dock._recast_until.get("E", 0.0) > Game.match_time, "grounded Tow Back keeps its recast window")
	dock.grounded_time = 0.0
	check(dock.cast("E", Vector3.ZERO) and dock.dashing, "Tow Back works once Grounded ends")
	dock.free()

	# Rooted counts as grounded too.
	var rooted := unit("drydock", Game.TEAM_BLUE, Vector3.ZERO)
	open_window(rooted, "E")
	rooted._dash_origin = Vector3.RIGHT * 5.0
	rooted.root_until = Game.match_time + 1.0
	check(not rooted.cast("E", Vector3.ZERO) and not rooted.dashing, "rooted Drydock can't Tow Back")
	rooted.free()

	# Corvid Second Pass (reform).
	var corvid := unit("corvid", Game.TEAM_BLUE, Vector3.ZERO)
	open_window(corvid, "E")
	corvid.grounded_time = 1.0
	check(not corvid.cast("E", Vector3.ZERO), "grounded Corvid can't Second Pass")
	check(corvid._recast_until.get("E", 0.0) > Game.match_time, "grounded Second Pass keeps its recast window")
	corvid.free()

	# Goobler Orbital Swap (pet_heel).
	var goob := unit("goobler", Game.TEAM_BLUE, Vector3.ZERO)
	open_window(goob, "E")
	goob.grounded_time = 1.0
	check(not goob.can_cast("E"), "grounded Goobler can't Orbital Swap")
	goob.grounded_time = 0.0
	check(goob.can_cast("E"), "Orbital Swap recast is open once Grounded ends")
	goob.free()

	# Meridian Waypoint: placing it isn't mobility, the jump is.
	var mer := unit("meridian", Game.TEAM_BLUE, Vector3.ZERO)
	check(mer.cast("W", Vector3.RIGHT * 6.0), "Meridian places a Waypoint")
	var wp = mer._waypoint
	check(wp != null and mer._recast_until.get("W", 0.0) > Game.match_time, "Waypoint opens its recast window")
	mer.grounded_time = 1.0
	check(not mer.cast("W", Vector3.ZERO), "grounded Meridian can't jump to the Waypoint")
	check(is_instance_valid(wp) and not wp.is_queued_for_deletion() and mer._waypoint == wp, "grounded jump attempt keeps the Waypoint")
	check(mer.position.is_zero_approx(), "grounded Meridian stays put")
	# Even a direct recast while grounded (no can_cast gate) keeps the Waypoint.
	AbilityRunner.jump_to_waypoint(mer, mer.abilities.W)
	check(is_instance_valid(wp) and not wp.is_queued_for_deletion() and mer._waypoint == wp, "a grounded jump never frees the Waypoint")
	mer.grounded_time = 0.0
	check(mer.cast("W", Vector3.ZERO) and is_equal_approx(mer.position.x, 6.0), "the jump works once Grounded ends")
	mer.free()

	print("Grounded recast failures: ", failures)
	get_tree().quit(1 if failures else 0)
