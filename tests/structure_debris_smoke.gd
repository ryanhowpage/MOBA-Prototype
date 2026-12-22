extends Node3D
## Headless test: destroyed towers, lane gates and cores crumble into rubble
## that stays (visuals/structure_debris.gd). Run from the project folder:
##   godot --headless --path . res://tests/structure_debris_smoke.tscn
## Checks: each structure kind leaves debris (other units leave none); the
## structure is hidden and its copied shell sinks and is freed; chunks end up
## on the ground around the base and stop moving; the node stops processing;
## a tower on a ruin map leaves no stump (its TowerRuin draws one), on The
## Spire it does; a second fall on the same spot replaces the old rubble;
## show_near hides and shows settled rubble; busy_near is true only while
## crumbling; fast recaptures hide unsettled rubble; a puppet hidden early
## still leaves a full shell; destroyed structures stay hidden; and an FxDirector turns Game.unit_died into debris.
## Prints PASS/FAIL lines; exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	AbilityFx.force = true
	Game.world = self
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		_failures += 1


func _tower(at: Vector3, team := 0) -> Tower:
	var t := Tower.new()
	t.configure(team, 0)
	t.team_color = Game.team_color(team)
	add_child(t)
	t.global_position = at
	return t


## Steps `d` like frames until it settles (or `limit` seconds pass).
func _settle(d: StructureDebris, limit := 6.0) -> float:
	var t := 0.0
	while is_instance_valid(d) and not d.settled and t < limit:
		d._process(1.0 / 30.0)
		t += 1.0 / 30.0
	return t


func _run() -> void:
	Game.map_id = MatchSetup.MAP_SPIRE
	var tw := _tower(Vector3(10, 0, 4))
	# An energy shield still fading out when the structure falls.
	var bubble := MeshInstance3D.new()
	bubble.mesh = SphereMesh.new()
	var bubble_mat := ShaderMaterial.new()
	bubble_mat.shader = AbilityFx.BUBBLE_SHADER
	bubble.material_override = bubble_mat
	tw.add_child(bubble)
	var d := StructureDebris.crumble(self, tw)
	_check(d != null and d.kind == "tower", "a tower leaves debris")
	_check(not tw.visible, "the tower itself is hidden once its shell takes over")
	var shell := d.get_node_or_null("Shell")
	_check(shell != null and shell.get_child_count() > 0, "the shell copies the tower's meshes (%d)" % (shell.get_child_count() if shell else 0))
	var has_ring := false
	if shell != null:
		for mi in shell.get_children():
			if mi.get_aabb().size.y < 0.15:
				has_ring = true
	_check(shell != null and not shell.get_children().any(func(mi): return mi.mesh == bubble.mesh), "a shield bubble is not copied")
	_check(not has_ring, "flat rings and the range marker are not copied")
	_check(StructureDebris.busy_near(get_tree(), Vector3(10, 0, 4)), "busy while crumbling")
	var took := _settle(d)
	_check(d.settled and took <= StructureDebris.SETTLE_TIME + 0.1, "settles in %.1f s" % took)
	_check(not d.is_processing(), "stops processing once settled")
	_check(d.get_node_or_null("Shell") == null or d.get_node("Shell").is_queued_for_deletion(), "the shell is freed after sinking")
	_check(not StructureDebris.busy_near(get_tree(), Vector3(10, 0, 4)), "not busy once settled")
	var mm: MultiMesh = (d.get_node("Rubble") as MultiMeshInstance3D).multimesh
	_check(mm.instance_count == 16 + 5, "Spire tower: 16 chunks + 5 stump pieces (%d)" % mm.instance_count)
	var on_ground := true
	var spread := 0.0
	_check(d.pieces.size() == mm.instance_count, "every piece has a resting place")
	for xf in d.pieces:
		if xf.origin.y < -0.01 or xf.origin.y > 1.0:
			on_ground = false
		if xf.basis.get_scale().length() < 0.01:
			on_ground = false
		spread = maxf(spread, Vector2(xf.origin.x, xf.origin.z).length())
	_check(on_ground, "every piece rests on the ground and is drawn")
	_check(spread > 1.0 and spread < 5.5, "chunks land around the base (out to %.1f m)" % spread)
	tw.free()

	# A second fall on the same spot replaces the rubble.
	var tw2 := _tower(Vector3(10, 0, 4), 1)
	var d2 := StructureDebris.crumble(self, tw2)
	_check(d.is_queued_for_deletion() and d2 != null, "a second fall on the spot replaces the old rubble")
	_settle(d2)
	StructureDebris.show_near(get_tree(), Vector3(10, 0, 4), false)
	_check(not d2.visible, "show_near hides settled rubble")
	StructureDebris.show_near(get_tree(), Vector3(10, 0, 4), true)
	_check(d2.visible, "show_near shows it again")
	tw2.free()

	# Ruin maps: no stump (TowerRuin draws it).
	Game.map_id = MatchSetup.MAP_PRIME
	var tw3 := _tower(Vector3(-20, 0, 0))
	var d3 := StructureDebris.crumble(self, tw3)
	_settle(d3)
	_check((d3.get_node("Rubble") as MultiMeshInstance3D).multimesh.instance_count == 16, "a tower with a ruin leaves chunks only")
	var inner := INF
	for xf in d3.pieces:
		var o: Vector3 = xf.origin
		inner = minf(inner, Vector2(o.x, o.z).length())
	_check(inner > 1.2, "chunks clear the ruin's stump (closest %.2f m)" % inner)
	tw3.free()

	# A fast recapture (before the rubble settles) still hides it.
	var tw5 := _tower(Vector3(-40, 0, 0))
	var d5 := StructureDebris.crumble(self, tw5)
	d5._process(0.5)
	StructureDebris.show_near(get_tree(), Vector3(-40, 0, 0), false)
	_check(not d5.visible and d5.settled and not d5.is_processing(), "hiding unsettled rubble settles it hidden")
	tw5.free()

	# Online the death snapshot can hide the puppet first: the shell still copies it.
	var tw6 := _tower(Vector3(-60, 0, 0))
	tw6.visible = false
	var d6 := StructureDebris.crumble(self, tw6)
	_check(d6.get_node("Shell").get_child_count() > 0, "a structure already hidden still leaves a full shell")
	tw6.free()

	# Destroyed structures stay hidden in fog updates (rubble stands in).
	var tw7 := _tower(Vector3(-80, 0, 0))
	tw7.alive = false
	_check(not tw7._shown_when_seen(), "a destroyed structure isn't drawn when seen")
	tw7.alive = true
	_check(tw7._shown_when_seen(), "a standing one is")
	tw7.free()

	# Tutorial / practice (no map id, no ruins): the stump stays.
	Game.map_id = ""
	var tw8 := _tower(Vector3(-100, 0, 0))
	var d8 := StructureDebris.crumble(self, tw8)
	_settle(d8)
	_check(d8.pieces.size() == 16 + 5, "no map id: the tower leaves its stump")
	tw8.free()

	# Gate and core.
	var gate := LaneGate.new()
	gate.configure(0, 3000.0, 40.0)
	gate.team_color = Game.team_color(0)
	add_child(gate)
	gate.global_position = Vector3(0, 0, 30)
	var dg := StructureDebris.crumble(self, gate)
	_check(dg != null and dg.kind == "gate", "a lane gate leaves debris")
	if dg != null:
		_settle(dg)
		_check(dg.settled, "the gate's rubble settles")
	gate.free()
	var core := CoreStructure.new()
	core.configure(1)
	core.team_color = Game.team_color(1)
	add_child(core)
	core.global_position = Vector3(40, 0, 30)
	var dc := StructureDebris.crumble(self, core)
	_check(dc != null and dc.kind == "core", "a core leaves debris")
	if dc != null:
		_settle(dc)
		_check(dc.settled, "the core's rubble settles")
	core.free()

	# Not a structure: nothing.
	var m := Minion.new()
	add_child(m)
	_check(StructureDebris.crumble(self, m) == null, "a minion leaves no structure debris")
	m.free()

	# FxDirector: Game.unit_died -> debris.
	var holder := Node3D.new()
	add_child(holder)
	var fxd := FxDirector.attach(holder)
	var before := get_tree().get_nodes_in_group("structure_debris").size()
	var tw4 := _tower(Vector3(60, 0, -10))
	Game.unit_died.emit(tw4, null)
	_check(get_tree().get_nodes_in_group("structure_debris").size() == before + 1, "a tower's death message makes debris (FxDirector)")
	tw4.free()
	if fxd != null:
		fxd.queue_free()

	print("structure_debris_smoke: %s" % ("FAIL (%d)" % _failures if _failures > 0 else "PASS"))
	get_tree().quit(1 if _failures > 0 else 0)
