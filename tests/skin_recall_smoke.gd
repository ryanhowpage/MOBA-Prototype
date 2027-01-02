extends Node
## The recalls and deaths higher tier skins act out themselves
## (ChampionModel.acts_recall, SkinProps): whatever they fold, hide or bring
## out is put away again, whether the recall is broken off, finishes or ends in
## a death. A second model that only stands there shows what "again" means.
##   godot --headless --path . res://tests/skin_recall_smoke.tscn [-- ids=umbra_the_count]

const DT := 1.0 / 60.0
## Standard, Spire and shortened recall clocks.
const TIMES := [8.0, 6.0, 4.5]
var _failures := 0


func _ready() -> void:
	VoyagerSkins.show_unfinished()
	var only: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("ids="):
			only = a.substr(4).split(",")
	var seen := 0
	for id: String in VoyagerSkins.every():
		if not ResourceLoader.exists(ChampionModel.SKIN_DIR + id + ".gd") or not (only.is_empty() or id in only):
			continue
		# Its moves can land before its model does.
		if not ResourceLoader.exists("%sskins/%s.res" % [SculptedBody.DIR, id]):
			print("  skip  %s has no model yet" % id)
			continue
		var probe := _make(id)
		_check(probe.sculpted != null, "%s: its mesh fits the model" % id)
		var props: Dictionary = probe.get("props") if probe.get("props") is Dictionary else {}
		_check(props.size() == _wanted(id), "%s: has its props" % id)
		if id == "salvor_davys_locker":
			probe.call("_heap_parts", false)
			props["coins"].visible = true
			probe.on_death()
			_check(props["coins"].get_child(0).visible, "Salvor restores the heap as soon as the coin bite ends in death")
		var acts := probe.acts_recall
		var forms := SkinKit.of(id).forms
		probe.free()
		if not acts:
			continue
		seen += 1
		for f in range(1, forms + 1):
			_one(id, f)
	print("%d skin(s) act out their recall" % seen)
	print("PASS" if _failures == 0 else "FAILED: %d failure(s)" % _failures)
	get_tree().quit(0 if _failures == 0 else 1)


func _wanted(id: String) -> int:
	var n := 0
	var parts := SkinProps.parts_of(id)
	for p in parts:
		n += 1 + parts[p].size()
	return n


func _make(id: String, form := 1) -> ChampionModel:
	var d: ChampionData = load("res://data/%s.tres" % VoyagerSkins.every()[id]["voyager"])
	var m := ChampionModel.create(d, Game.team_color(Game.TEAM_BLUE), id)
	add_child(m)
	if form > 1:
		m.set_form(form)
	return m


func _one(id: String, form: int) -> void:
	var what := id if form == 1 else "%s form %d" % [id, form]
	for total: float in TIMES:
		var m := _make(id, form)
		var still := _make(id, form)
		_run([m, still], 0.5)
		if id == "zerus_plague_doctor" and total == 4.5:
			_recall(m, still, 0.75, total)
			_check(m.props["watch/cover"].rotation.y < -2.5 and not m.props["bag"].visible, "the watch opens before the bag appears")
			m.set_recall(false, 0.0, total)
			_run([m, still], 1.5)
		# Broken off after two seconds, and once more just before it leaves.
		for at: float in [2.0, total - 0.6]:
			_recall(m, still, at, total)
			_check(_apart(m, still) != "", "%s: does something in its %.1f s recall" % [what, total])
			m.set_recall(false, 0.0, total)
			_run([m, still], 3.0)  # Capes and cables swing out first (LooseParts).
			_same(m, still, "%s: stands as before after a recall broken off at %.1f of %.1f s" % [what, at, total])
		# Finished: the frame after, it stands at the fountain.
		_recall(m, still, total, total)
		m.set_recall(false, 0.0, total)
		for x: ChampionModel in [m, still]:
			if x.loose != null:
				x.loose.clear()  # As the jump there does.
		_run([m, still], DT * 2.0)
		_same(m, still, "%s: nothing comes along to the fountain" % what)
		# The same pose at another frame rate, five seconds in.
		var slow := _make(id, form)
		_run([slow], 0.5, 1.0 / 30.0)
		var fast := _make(id, form)
		_run([fast], 0.5)
		_recall(slow, null, minf(5.0, total - 0.5), total, 1.0 / 30.0)
		_recall(fast, null, minf(5.0, total - 0.5), total)
		_same(slow, fast, "%s: the recall looks the same at 30 and 60 frames a second" % what, 0.03)
		slow.free()
		fast.free()
		# Killed in the middle of one, then back on its feet.
		_recall(m, still, 3.0, total)
		for x: ChampionModel in [m, still]:
			x.on_death()
		m.set_recall(false, 0.0, total)
		_run([m, still], 1.0)
		_same(m, still, "%s: dies the same way in the middle of a recall" % what)
		_run([m, still], ChampionModel.DEATH_TIME)
		var fresh := _make(id, form)
		for x: ChampionModel in [m, still]:
			x.on_revive()
			x.time = 0.5
		_run([m, still], 1.0)
		fresh.time = 0.5
		_run([fresh], 1.0)
		_same(m, fresh, "%s: whole again after a death" % what)
		for x: ChampionModel in [m, still, fresh]:
			x.free()


func _recall(m: ChampionModel, still: ChampionModel, secs: float, total: float, step := DT) -> void:
	for i in roundi(secs / step):
		m.set_recall(true, total - (i + 1) * step, total)
		m.update_state(step, 0.0, 3.8, false, false)
		if still != null:
			still.update_state(step, 0.0, 3.8, false, false)


func _run(ms: Array, secs: float, step := DT) -> void:
	for i in maxi(1, roundi(secs / step)):
		for m: ChampionModel in ms:
			m.update_state(step, 0.0, 3.8, false, false)


func _same(a: ChampionModel, b: ChampionModel, what: String, room := 0.004) -> void:
	var off := _apart(a, b, room)
	_check(off == "", what + ("" if off == "" else " (%s)" % off))


## The first node that is not where or as `b` has it, "" when all are. What is
## hidden in both may lie anywhere.
func _apart(a: Node, b: Node, room := 0.004) -> String:
	for i in mini(a.get_child_count(), b.get_child_count()):
		var x := a.get_child(i)
		var y := b.get_child(i)
		if not (x is Node3D and y is Node3D) or x is ModelFx or x is Skeleton3D:
			if x is Node3D and y is Node3D and x.visible != y.visible:
				return "%s is %s" % [x.name, "shown" if x.visible else "hidden"]
			continue
		if x.visible != y.visible:
			return "%s is %s" % [_name(x), "shown" if x.visible else "hidden"]
		if not x.visible:
			continue
		var t: Transform3D = x.transform
		var u: Transform3D = y.transform
		if not t.is_finite():
			return "%s has no valid place" % _name(x)
		var d := maxf(t.origin.distance_to(u.origin), maxf(t.basis.x.distance_to(u.basis.x), maxf(t.basis.y.distance_to(u.basis.y), t.basis.z.distance_to(u.basis.z))))
		# A prop that outgrows its shrinking body is a thousand times its size there.
		d /= maxf(1.0, t.basis.x.length())
		if d > room:
			return "%s is off by %.3f" % [_name(x), d]
		var deeper := _apart(x, y, room)
		if deeper != "":
			return deeper
	return ""


## The model variable that holds `n`, else its name.
func _name(n: Node) -> String:
	var m := n
	while m != null and not (m is ChampionModel):
		m = m.get_parent()
	if m != null:
		for p in m.get_property_list():
			if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
				var v = m.get(p.name)
				if v is Node and v == n:
					return p.name
				if v is Array:
					for i in v.size():
						if is_same(v[i], n):
							return "%s[%d]" % [p.name, i]
	return str(n.name)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1
