extends Node
## Headless test: what every Voyager's body gives off (ModelFxRows) still fits
## its model. Checks that each row names a real Voyager and real parts, that
## its effects build, light up while it stands or acts, die with it and come
## back when it revives, that nothing but the hidden stand-ins stops drawing,
## and that a server without a screen builds none.
##   godot --headless --path . res://tests/model_fx_smoke.tscn
## Prints PASS/FAIL lines; exits 1 on any failure.

const Held := preload("res://tests/held.gd")
## A pet has no data file of its own: it borrows its owner's, as Pet does.
const PETS := {"pickler": "goobler"}
const KINDS := ["flame", "jet", "blade", "arc", "orb", "gas", "mote"]
const SPEC_KEYS := ["kind", "on", "each", "at", "dir", "to", "to_at", "size", "col", "paint", "n", "ring", "up", "extra",
	"power", "keys", "of", "most", "always", "grow", "scaled", "trail", "dies", "set"]
## Most quads one Voyager may draw: ten of them are on screen at once.
const MOST_PIECES := 60
const MOST_DRAWS := 6
var _failures := 0
## Parts the sculpted body already bent, and bent again for their effect.
var _bent_twice := {}


static func data_of(id: String) -> ChampionData:
	return load("res://data/%s.tres" % PETS.get(id, id))


static func create(id: String, team_color: Color) -> ChampionModel:
	if not PETS.has(id):
		return ChampionModel.create(data_of(id), team_color)
	# The way a match builds it.
	var pet := Pet.new()
	pet.data = PetData.new()
	pet.data.model_id = id
	pet.team_color = team_color
	pet._build_visual()
	var m: ChampionModel = pet.model
	pet.remove_child(m)
	pet.free()
	return m


func _ready() -> void:
	AbilityFx.force = false
	var plain: ChampionModel = create("flashpoint", Color.WHITE)
	_check(plain.fx == null, "a server without a screen builds none")
	plain.free()
	AbilityFx.force = true
	_broken_row()
	for id: String in ModelFxRows.ROWS:
		if Held.out(id):
			continue
		_row(id, ModelFxRows.ROWS[id])
	AbilityFx.force = false
	print("model fx smoke: %s" % ("PASS" if _failures == 0 else "FAIL (%d)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _row(id: String, row: Dictionary) -> void:
	var m: ChampionModel = create(id, Color(0.3, 0.55, 1.0))
	add_child(m)
	if not _check(m != null and m.fx != null, "%s gives something off" % id):
		return
	var lost: Array = []
	var paths: Array = row.get("hide", []).duplicate()
	var emitters := 0
	for spec: Dictionary in row.fx:
		paths.append_array(spec.get("each", [spec.get("on", "")]))
		emitters += (spec.get("each", [0]) as Array).size()
		if spec.has("to"):
			paths.append(spec.to)
		if spec.has("of") and spec.of != "*":
			paths.append(spec.of)
		_check(spec.kind in KINDS and spec.has("size") and (spec.has("paint") or spec.col.size() == 3), "%s: a %s has a size and colors" % [id, spec.kind])
		for k: String in spec:
			if not k in SPEC_KEYS:
				lost.append(k)
		if spec.has("paint") and not m.get(spec.paint) is StandardMaterial3D:
			lost.append(spec.paint)
	for path: String in paths:
		if ModelFx.find(m, path) == null:
			lost.append(path)
	_check(lost.is_empty(), "%s: every part it names is there %s" % [id, lost if not lost.is_empty() else ""])
	_check(m.fx._emitters.size() == emitters, "%s: all %d effects are built" % [id, emitters])
	var pieces := 0
	var draws := m.fx.get_children()
	for d: MultiMeshInstance3D in draws:
		pieces += d.multimesh.instance_count * (d.multimesh.mesh.surface_get_array_index_len(0) / 30)
	_check(pieces <= MOST_PIECES and draws.size() <= MOST_DRAWS, "%s: stays cheap (%d pieces, %d draws)" % [id, pieces, draws.size()])

	if id == "sharkbite":
		# Jarvis burns only while he is ridden.
		m._target = 1.0

	# Every effect shows at some point: standing, walking, attacking or casting.
	var seen := {}
	_run(m, 20, 0.0, false, seen)
	_run(m, 20, 3.8, false, seen)
	_run(m, 10, 0.0, true, seen)
	m.on_attack()
	_run(m, 10, 0.0, false, seen)
	var data: ChampionData = data_of(id)
	for i in mini(data.abilities.size(), 4):
		m.cast_key = "QWER"[i]
		m.on_cast(data.abilities[i].kind)
		_run(m, 25, 0.0, false, seen)
	_check(seen.size() == emitters, "%s: every effect lights up (%d of %d)" % [id, seen.size(), emitters])
	_check(_bent_twice.is_empty(), "%s: an elbow or knee bends its effects once %s" % [id, _bent_twice.keys() if not _bent_twice.is_empty() else ""])
	_bent_twice.clear()
	_fog(id, m)
	m.on_death()
	_run(m, 90, 0.0, false, {})
	var burning := 0
	for e in m.fx._emitters:
		burning += 1 if e.shown > 0.03 else 0
	_check(burning == 0, "%s: its fire dies with it (%d still burn)" % [id, burning])
	m.on_revive()
	if id == "zerus":
		# His kit puts him back in Shroud Form; the test has no kit.
		m._target = 0.0
	elif id == "sharkbite":
		m._target = 1.0
	var again := {}
	_run(m, 30, 0.0, false, again)
	_check(not again.is_empty() or seen.size() == 0 or _only_acts(row), "%s: and is back when it revives" % id)
	m.free()


## Out of the fog somewhere else, nothing trails from where it was last seen.
func _fog(id: String, m: ChampionModel) -> void:
	for i in 10:
		m.position.x += 0.12
		m.update_state(1.0 / 30.0, 3.8, 3.8, false, false)
	m.visible = false
	m.position.x += 0.6
	m.update_state(1.0 / 30.0, 0.0, 3.8, false, false)
	m.visible = true
	m.update_state(1.0 / 30.0, 0.0, 3.8, false, false)
	var still := true
	for e in m.fx._emitters:
		still = still and e.wind == Vector3.ZERO
	_check(still, "%s: comes out of the fog without a gust" % id)


## A renamed part or material costs its own effect, never the match.
func _broken_row() -> void:
	var m: ChampionModel = create("flashpoint", Color.WHITE)
	var fx := ModelFx.new()
	fx.model = m
	var good := {"kind": "orb", "on": "torso", "size": Vector3.ONE, "col": ["FFFFFF", "FFFFFF", "FFFFFF"]}
	var row: Array = [good]
	for bad: Dictionary in [{"on": "_no_such"}, {"to": "_no_such"}, {"of": "_no_such"}, {"paint": "_no_such"}]:
		row.append(good.merged(bad, true))
	fx._build({"fx": row})
	fx.update(0.0)
	_check(fx._emitters.size() == 1, "a row that names what is not there loses only that effect")
	fx.free()
	m.free()


## True if nothing in a row burns while the Voyager just stands.
func _only_acts(row: Dictionary) -> bool:
	for spec: Dictionary in row.fx:
		if float((spec.get("power", [1.0]) as Array)[0]) > 0.0 and not spec.has("of"):
			return false
	return true


func _run(m: ChampionModel, frames: int, speed: float, winding: bool, seen: Dictionary) -> void:
	for i in frames:
		m.update_state(1.0 / 30.0, speed, 3.8, winding, false)
		for e in m.fx._emitters:
			if e.shown > 0.05:
				seen[e] = true
		if m.sculpted != null:
			for p in m.sculpted.kept_parts:
				if not m.sculpted.drawn_xform(p).is_equal_approx(BlendedBody.model_xform(m, p)):
					_bent_twice[p.name] = true


func _check(ok: bool, what: String) -> bool:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok
