extends Node
## Headless test: no two Voyagers' casts move the body the same way (Ryan,
## Dec 12: every ability animation unique across Voyagers). Run from the
## project folder:
##   godot --headless --path . res://tests/voyager_cast_overlap_smoke.tscn
## For every Voyager's Q, W, E and R it samples the shared body rig (root,
## hips, torso, head, arms and legs: rotation, plus root and hip offset from
## idle) through the cast, then compares each cast with every other
## Voyager's casts, as is and mirrored left to right. The score is the
## distance between the two over their mean motion. Props differ per model
## and are ignored, so a low score means the silhouette moves the same way.
## LIMIT sits under the closest pair inside any one kit (about 0.40 when this
## was written). Models with no humanoid rig (drones, crawlers) move too
## little here to compare and are skipped; check those by eye.
## Prints the closest pairs and exits with code 1 if any pair is under LIMIT.

const DT := 1.0 / 60.0
const TIMES := [0.05, 0.1, 0.16, 0.24, 0.34]
const LIMIT := 0.35
## Below this much rig motion a cast is a prop-only move (no humanoid body).
const MIN_MOTION := 3.0
## Per sample: 8 joints x 3 rotation, then root and hips x 3 position.
const STRIDE := 30
const MIRROR_JOINT := [0, 1, 2, 3, 5, 4, 7, 6]

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _spawn(n: String) -> ChampionModel:
	var data: ChampionData = load("res://data/%s.tres" % n)
	var m := ChampionModel.create(data, Color(0.3, 0.55, 1.0))
	var holder := Node3D.new()
	add_child(holder)
	holder.add_child(m)
	return m


func _rig(m: ChampionModel, out: PackedFloat32Array) -> void:
	for j in [m, m.hips, m.torso, m.head, m.arm_l, m.arm_r, m.leg_l, m.leg_r]:
		var r: Vector3 = j.rotation if j != null else Vector3.ZERO
		out.append(r.x)
		out.append(r.y)
		out.append(r.z)
	for j in [m, m.hips]:
		var p: Vector3 = j.position if j != null else Vector3.ZERO
		out.append(p.x * 2.0)
		out.append(p.y * 2.0)
		out.append(p.z * 2.0)


## The cast's rig track, as offsets from the idle pose.
func _track(n: String, key: String) -> PackedFloat32Array:
	var m := _spawn(n)
	for i in 20:
		m.update_state(DT, 0.0, 3.8, false, false)
	var idle := PackedFloat32Array()
	_rig(m, idle)
	m.cast_key = key
	m.on_cast("")
	var out := PackedFloat32Array()
	var t := 0.0
	for s in TIMES:
		while t < s:
			m.update_state(DT, 0.0, 3.8, false, false)
			t += DT
		var p := PackedFloat32Array()
		_rig(m, p)
		for i in p.size():
			out.append(p[i] - idle[i])
	m.get_parent().queue_free()
	return out


## The same track as if the move were done with the other side of the body.
static func _mirror(v: PackedFloat32Array) -> PackedFloat32Array:
	var o := v.duplicate()
	for s in range(0, v.size(), STRIDE):
		for j in 8:
			var src: int = s + MIRROR_JOINT[j] * 3
			o[s + j * 3] = v[src]
			o[s + j * 3 + 1] = -v[src + 1]
			o[s + j * 3 + 2] = -v[src + 2]
		for j in 2:
			o[s + 24 + j * 3] = -v[s + 24 + j * 3]
	return o


static func _l1(a: PackedFloat32Array, b: PackedFloat32Array) -> float:
	var d := 0.0
	for i in mini(a.size(), b.size()):
		d += absf(a[i] - b[i])
	return d


func _start() -> void:
	reparent(get_tree().root)
	var names: PackedStringArray = []
	for f in DirAccess.get_files_at("res://entities/models/"):
		if f.ends_with(".gd") and f != "champion_model.gd" and ResourceLoader.exists("res://data/" + f.get_basename() + ".tres"):
			names.append(f.get_basename())
	var casts := []
	var skipped := 0
	for n in names:
		for k in ["Q", "W", "E", "R"]:
			var v := _track(n, k)
			var motion := 0.0
			for x in v:
				motion += absf(x)
			if motion < MIN_MOTION:
				skipped += 1
				continue
			casts.append({"name": n, "key": k, "v": v, "mirror": _mirror(v), "motion": motion})
		await get_tree().process_frame
	print("compared %d casts from %d Voyagers (%d prop-only casts skipped)" % [casts.size(), names.size(), skipped])
	var closest := []
	for i in casts.size():
		for j in range(i + 1, casts.size()):
			var a: Dictionary = casts[i]
			var b: Dictionary = casts[j]
			if a.name == b.name:
				continue
			var mean: float = 0.5 * (float(a.motion) + float(b.motion))
			var same: float = _l1(a.v, b.v) / mean
			var flip: float = _l1(a.v, b.mirror) / mean
			var score := minf(same, flip)
			closest.append([score, "%s %s vs %s %s%s" % [a.name, a.key, b.name, b.key, " (mirrored)" if flip < same else ""]])
	closest.sort_custom(func(p, q): return p[0] < q[0])
	for p in closest.slice(0, 5):
		print("closest  %.3f  %s" % p)
	for p in closest:
		if p[0] >= LIMIT:
			break
		print("FAIL  %s move the body the same way (%.3f, limit %.2f)" % [p[1], p[0], LIMIT])
		_failures += 1
	if _failures == 0:
		print("PASS  no two Voyagers' casts are under %.2f apart" % LIMIT)
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)
