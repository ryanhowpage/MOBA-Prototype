extends Node3D
## Lumen's Mass Reboot folds any Voyager and brings the body back in 0.4 s:
## it lies still while it is down, stands as before afterwards, and a death on
## the way starts from where the body lies.

const DT := 1.0 / 60.0
var failures := 0


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: ", label)


func _ready() -> void:
	VoyagerSkins.show_unfinished()
	var seen := 0
	for f in DirAccess.get_files_at("res://entities/models/"):
		var id := f.get_basename()
		if not f.ends_with(".gd") or id == "champion_model" or not ResourceLoader.exists("res://data/%s.tres" % id):
			continue
		probe(id, "")
		seen += 1
	for row in [["breach", "door"], ["bulkhead", "door"], ["lumen", "beam"], ["vesper", "prone"]]:
		probe_from_hold(row[0], row[1])
	print("RESULT failures %d over %d models" % [failures, seen])
	get_tree().quit(int(failures > 0))


func step(m: ChampionModel, n: int) -> void:
	for i in n:
		m.update_state(DT, 0.0, 3.8, false, false)


func pose(m: ChampionModel) -> Dictionary:
	var out := {}
	for n in m.find_children("*", "Node3D", true, false):
		if n.get_class() == "Node3D":
			out[n] = n.global_transform.origin
	return out


func apart(a: Dictionary, b: Dictionary) -> float:
	var far := 0.0
	for n in a:
		if b.has(n):
			far = maxf(far, a[n].distance_to(b[n]))
	return far


func probe(id: String, skin: String) -> void:
	var m := ChampionModel.create(load("res://data/%s.tres" % id), Game.team_color(0), skin)
	add_child(m)
	step(m, 30)
	var up := pose(m)
	m.set_hold("collapsed")
	step(m, 60)
	var down := pose(m)
	check(apart(up, down) > 0.1, "%s goes down" % id)
	step(m, 30)
	check(apart(down, pose(m)) < 0.0001, "%s lies still" % id)
	m.set_hold("")
	step(m, 40)
	check(m._collapse_base.is_empty() and m.hold_w == 0.0, "%s let go" % id)
	m.set_hold("collapsed")
	step(m, 60)
	down = pose(m)
	m.on_death()
	step(m, 1)
	check(apart(down, pose(m)) < 0.35, "%s dies from where the body lies (%.2f m)" % [id, apart(down, pose(m))])
	m.free()


## Someone the kit already holds in a pose leaves it before going down, with no
## snap from one to the other.
func probe_from_hold(id: String, pose_name: String) -> void:
	var m := ChampionModel.create(load("res://data/%s.tres" % id), Game.team_color(0))
	add_child(m)
	m.set_hold(pose_name)
	step(m, 60)
	var last := pose(m)
	var most := 0.0
	for i in 60:
		m.set_hold("collapsed")
		step(m, 1)
		var now := pose(m)
		most = maxf(most, apart(last, now))
		last = now
	check(m.hold == "collapsed" and m.hold_w == 1.0, "%s goes down from %s" % [id, pose_name])
	check(most < 0.35, "%s leaves %s without a snap (%.2f m in a frame)" % [id, pose_name, most])
	m.free()
