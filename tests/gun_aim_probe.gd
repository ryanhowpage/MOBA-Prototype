extends Node
## Where each open gun's barrel points when it fires (the guns in
## GunShots.ROWS). Prints degrees off straight ahead, up (+) or down (-) and to
## the side, and where the muzzle is, from the wind-up's end until the kick.
## "OFF" marks a barrel more than LIMIT degrees off while the shot is still
## leaving; the kick after that is free. Run it after a change to a pose:
##   godot --headless --path . res://tests/gun_aim_probe.tscn -- names=vela,photon
const LIMIT := 5.0
const DT := 1.0 / 60.0


func dirs(m: ChampionModel, id: String, judged: Array) -> String:
	var out := []
	for i in m.gun_shots._nodes.size():
		var g: Dictionary = GunShots.ROWS[id].guns[i]
		var b: int = m.gun_shots._bones[i]
		var x: Transform3D = m.sculpted.skeleton.get_bone_pose(b) if b >= 0 else BlendedBody.model_xform(m, m.gun_shots._nodes[i])
		var p: Array = g.path
		# The barrel: gun-space forward.
		var f: Vector3 = Vector3(0, -1, 0) if absf((p[-1] - p[0]).normalized().y) > 0.8 else Vector3(0, 0, 1)
		var d: Vector3 = (x.basis * f).normalized()
		var mz: Vector3 = x * p[-1]
		var up := rad_to_deg(asin(d.y))
		var side := rad_to_deg(atan2(d.x, d.z))
		var off := "OFF" if i in judged and maxf(absf(up), absf(side)) > LIMIT else "   "
		out.append("up %+4.0f side %+4.0f %s muzzle (%.2f %.2f %.2f)" % [up, side, off, mz.x, mz.y, mz.z])
	return " | ".join(out)


func _ready() -> void:
	GunCharge.force = true
	var rows: Array = GunShots.ROWS.keys()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("names="):
			rows = Array(a.substr(6).split(","))
	for id in rows:
		var data = load("res://data/%s.tres" % id)
		var m := ChampionModel.create(data, Color(0.3, 0.55, 1.0))
		add_child(m)
		for i in 40:
			m.update_state(DT, 0.0, 3.8, false, false)
		print("== ", id)
		if GunShots.ROWS[id].get("attack", 1) > 0:
			for n in (2 if id == "strafe" else 1):
				for i in 12:
					m.update_state(DT, 0.0, 3.8, true, false)
				print("  attack release     ", dirs(m, id, m.gun_shots._firing(true)))
				m.on_attack()
				for f in 6:
					m.update_state(DT, 0.0, 3.8, false, false)
					if f in [0, 2, 5]:
						print("  attack +%.2fs      " % ((f + 1) * DT), dirs(m, id, m.gun_shots._firing(false) if f <= 2 else []))
				for i in 60:
					m.update_state(DT, 0.0, 3.8, false, false)
		for k in GunShots.ROWS[id].casts:
			var lead: float = GunShots.ROWS[id].casts[k][1]
			for a in data.abilities:
				if a != null and a.key == k:
					m.cast_key = k
					m.on_cast(a.kind)
					break
			var t := 0.0
			var marks := [lead, lead + 0.07]
			while not marks.is_empty():
				m.update_state(DT, 0.0, 3.8, false, false)
				t += DT
				if t >= marks[0] - 0.001:
					print("  %s +%.2fs           " % [k, t], dirs(m, id, [0, 1] if marks.size() == 2 else []))
					marks.pop_front()
			for i in 100:
				m.update_state(DT, 0.0, 3.8, false, false)
		m.free()
	get_tree().quit()
