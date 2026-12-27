extends Node3D

var failures := 0


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func _ready() -> void:
	run.call_deferred()


func run() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	VoyagerSkins.show_unfinished()
	words()
	outlines()
	print("RESULT failures ", failures)
	get_tree().quit(int(failures > 0))


func words() -> void:
	const MATTERS := ["light","fire","ice","metal","rock","volt","air","void","glass","life","water"]
	for id in VoyagerSkins.every():
		var kit := SkinKit.of(id)
		if kit == null or kit.stuff.is_empty():
			continue
		var known: bool = kit.stuff.size() == 2 and kit.stuff[0] in MATTERS and (kit.stuff[1] == "shard" or MomentKit.mesh(kit.stuff[1]) != TossFx.shard())
		if not known:
			check(false,"D137 unknown material or piece for %s: %s" % [id,kit.stuff])


func outlines() -> void:
	for row in [["drone_druid_wild_hunt", 1], ["corvid_raven_court", 1], ["kite_sky_whale", 1],
			["ballast_sleeping_giant", 2], ["ballast_sleeping_giant", 3], ["capcom_mission_zero", 2]]:
		var id: String = row[0]
		var m := ChampionModel.create(load("res://data/%s.tres" % VoyagerSkins.every()[id].voyager), Game.team_color(0), id)
		add_child(m)
		m.set_form(row[1])
		m.update_state(0.016, 0, 4, false, false)
		var s := m.sculpted
		var last := s.drivers.back() as Node3D
		var before := []
		for i in s.drivers.size():
			before.append(s.skeleton.get_bone_global_pose(i))
		var ok := true
		var hidden := 0
		for shrink in [false, true]:
			last.visible = shrink
			last.scale = Vector3.ONE * 0.011
			last.position.x += 5.0
			s.sync()
			for i in s.drivers.size():
				var pose := s.skeleton.get_bone_global_pose(i)
				if s.drivers[i] == last:
					hidden += 1
					ok = ok and pose.origin.length() < 3.0 and pose.basis.x.length() < 0.002
				elif not last.is_ancestor_of(s.drivers[i]):
					ok = ok and pose.is_equal_approx(before[i])
		check(ok and hidden > 0, "E80 park only hidden pieces " + id)
		m.free()
