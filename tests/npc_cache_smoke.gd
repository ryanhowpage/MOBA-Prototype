extends Node
## godot --headless --path . res://tests/npc_cache_smoke.tscn

var _failures := 0


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		push_error(what)


func _pair(a: NpcModels.Rig, b: NpcModels.Rig, label: String) -> void:
	var left := a.find_children("*", "MeshInstance3D", true, false)
	var right := b.find_children("*", "MeshInstance3D", true, false)
	_check(left.size() == right.size() and not left.is_empty(), label + " mesh count")
	for i in mini(left.size(), right.size()):
		_check(left[i] != right[i] and left[i].mesh == right[i].mesh and
			left[i].material_override == right[i].material_override, label + " shared geometry")
		_check(left[i].transform.is_equal_approx(right[i].transform), label + " transform")
	_check(a.parts.size() == b.parts.size() and a._anims.size() == b._anims.size(), label + " rig")
	a.free()
	for part in b.parts.values():
		_check(is_instance_valid(part) and b.is_ancestor_of(part), label + " pose ref")
	for anim in b._anims:
		_check(is_instance_valid(anim[0]) and b.is_ancestor_of(anim[0]), label + " idle ref")
	b._process(0.01)
	b.free()


func _ready() -> void:
	for kind in ["melee", "caster", "cannon"]:
		for color in [Color.BLUE, Color.RED]:
			var a := NpcModels.lane_creep(kind, color)
			var b := NpcModels.lane_creep(kind, color)
			_check(b.get_node("CreepAnim").team_color == color, kind + " team color")
			_pair(a, b, kind)
	for lead in [false, true]:
		_pair(NpcModels.salvage_drone(lead), NpcModels.salvage_drone(lead), "drone")
		for id in ["minor_a", "minor_b", "minor_c", "prism_koi", "scrap_scout", "major",
				"raider", "sentinel", "salvage_hauler", "relay_beast"]:
			var a := NpcModels.jungle(id, lead)
			var b := NpcModels.jungle(id, lead)
			var anim := b.get_node("MonsterAnim")
			_check(anim.model_id == id and anim.get_script() == a.get_node("MonsterAnim").get_script(), id + " moves")
			_pair(a, b, id)
	_camps.call_deferred()


func _camps() -> void:
	var d := CampData.new()
	d.first_spawn_seconds = 3.0
	d.count = 2
	var camps := []
	for i in 2:
		var c := JungleCamp.new()
		c.setup(d, false)
		add_child(c)
		c.set_process(false)
		camps.append(c)
		c._process(0.1)
		_check(c.monsters.is_empty() and not c.is_alive(), "no early registration")
	_check(camps[0]._prepared.size() == 2 and camps[1]._prepared.is_empty(), "one camp per frame")
	camps[1].data = null
	# A deferred startup can run before the first process_frame signal.
	await get_tree().process_frame
	await get_tree().process_frame
	camps[1]._process(0.1)
	var shell: Monster = camps[1]._prepared[1]
	var puppet := JungleCamp.puppet(get_tree(), d.model_id, false)
	_check(puppet == shell and not puppet.is_inside_tree(), "online shell")
	puppet.free()
	camps[0]._process(2.91)
	_check(camps[0].monsters.size() == 2 and camps[0].is_alive(), "on-time spawn")
	print("NPC CACHE: %d failures" % _failures)
	get_tree().quit(1 if _failures else 0)
