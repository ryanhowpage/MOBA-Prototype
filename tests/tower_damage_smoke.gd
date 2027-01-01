extends Node3D
## Headless test: a tower shows how worn it is (visuals/tower_damage.gd). Run
## from the project folder:
##   godot --headless --path . res://tests/tower_damage_smoke.tscn
## Checks: nothing above half health; cracks and sparks at half, fire and a
## lean when nearly dead, and repairs undo both; each tower has its own cracks;
## nothing in play changes; what the viewer didn't watch happens without a
## burst; and the falling copy keeps the lean, the cracks and the fire.
## Prints PASS/FAIL lines; exits 1 on any failure.

const DT := 1.0 / 30.0

var _failures := 0


func _ready() -> void:
	AbilityFx.force = true
	Game.presentation = true
	Game.world = self
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		_failures += 1


func _tower(at: Vector3) -> Tower:
	var t := Tower.new()
	t.configure(Game.TEAM_RED)
	t.puppet = true
	add_child(t)
	t.set_process(false)
	t.global_position = at
	TowerAnim.of(t).set_process(false)
	_step(t, DT)
	return t


func _step(t: Tower, secs: float) -> void:
	for i in maxi(roundi(secs / DT), 1):
		TowerAnim.of(t)._process(DT)


func _hurt(t: Tower, share: float, secs := 1.5) -> TowerDamage:
	t.hp = t.max_hp * share
	_step(t, secs)
	return TowerDamage.of(t)


## Whether the last pass of the tower's paint is its cracks.
func _cracked(model: Node3D) -> bool:
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m: Material = mi.material_override
		while m != null:
			if m is ShaderMaterial and m.shader == TowerDamage.CRACKS:
				return true
			m = m.next_pass
	return false


## Loose bursts in the world.
func _bursts() -> int:
	return get_children().filter(func(n: Node) -> bool: return n.get_child_count() > 0 and n.get_child(0) is CPUParticles3D).size()


func _run() -> void:
	var t := _tower(Vector3(10, 0, 4))
	var other := _tower(Vector3(30, 0, 4))
	var model: Node3D = t.get_node("Model")
	var reach := [t.attack_range, t.radius, t.projectile_origin_height, t.walk_circles()]
	_check(_hurt(t, 0.51) == null and not _cracked(model), "above half health it looks whole")

	var d := _hurt(t, 0.5)
	_check(d != null and _cracked(model), "at half health it cracks")
	_check(d._sparks.emitting and d._fire == null and model.basis.is_equal_approx(Basis.IDENTITY), "it throws sparks, without a fire or a lean")
	_check(_bursts() == 1, "it bursts once as it cracks (%d)" % _bursts())
	_check(not _cracked(other.get_node("Model")), "another tower stays whole")
	var run: float = d._cracks.get_shader_parameter("reach")
	_hurt(t, 0.3)
	_check(float(d._cracks.get_shader_parameter("reach")) > run + 0.2, "the cracks run further as it is worn down")

	_hurt(t, 0.2, DT)
	var early := model.basis.y.angle_to(Vector3.UP)
	_step(t, 1.5)
	var lean := model.basis.y.angle_to(Vector3.UP)
	_check(early < lean * 0.5 and is_equal_approx(lean, TowerDamage.LEAN), "nearly dead it tips over and stops (%.1f degrees)" % rad_to_deg(lean))
	_check(d._fire.visible and d._smoke.emitting and d._embers.emitting, "it burns and smokes")
	var orb: Node3D = model.get_node("Orb")
	var aside := Game.flat_dist(orb.global_position, t.global_position)
	_check(aside < 0.52, "its orb stays near where shots leave (%.2f m aside)" % aside)
	_check(reach == [t.attack_range, t.radius, t.projectile_origin_height, t.walk_circles()], "its reach and where it stands are the same")

	_hurt(t, 0.4)
	_check(_cracked(model) and not d._fire.visible and not d._smoke.emitting and model.basis.is_equal_approx(Basis.IDENTITY), "a repair puts the fire out and stands it up")
	_hurt(t, 0.9)
	_check(not _cracked(model) and not d._sparks.emitting, "a full repair takes the cracks away")
	_check(is_zero_approx(orb.position.x) and is_zero_approx(orb.position.z), "the orb is back in the middle")

	# Out of sight meanwhile: it has already happened.
	var before := _bursts()
	other.visible = false
	_hurt(other, 0.1)
	_check(TowerDamage.of(other) == null, "a tower in fog gives nothing away")
	other.visible = true
	_step(other, DT)
	_check(TowerDamage.of(other) != null and is_equal_approx(other.get_node("Model").basis.y.angle_to(Vector3.UP), TowerDamage.LEAN), "seen again, it already leans")
	_check(_bursts() == before, "and without a burst")

	# The fall goes on from there.
	var od := TowerDamage.of(other)
	var stood := {}
	for mi in other.get_node("Model").find_children("*", "MeshInstance3D", true, false):
		if mi.mesh != null:
			stood[mi.mesh] = mi.global_transform
	var rubble := StructureDebris.crumble(self, other)
	var shell: Node3D = rubble.get_node("Shell")
	_check(_cracked(shell), "the falling copy keeps the cracks")
	_check(shell.has_node("Fire") and shell.get_node("Fire").global_transform.is_equal_approx(od._fire.global_transform), "and the fire, in its place")
	var same := true
	for mi in shell.get_children():
		if mi is MeshInstance3D:
			same = same and mi.global_transform.is_equal_approx(stood[mi.mesh])
	_check(same, "it starts to fall from the pose it stood in")
	_check(rubble._tilt_axis.is_equal_approx(od.lean_axis()), "it falls over the side it leans to")
	other.free()
	for i in 40:
		rubble._process(DT)
	_check(is_instance_valid(rubble), "the copy burns on without its tower")
	var clean := _tower(Vector3(50, 0, 4))
	_check(not StructureDebris.crumble(self, clean).get_node("Shell").has_node("Fire"), "a whole tower that falls leaves no fire")

	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)
