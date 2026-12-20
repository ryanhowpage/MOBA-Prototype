extends Node
## Headless test for Voyager motion styles (MotionStyle, Dec 2026): every
## Voyager has its own idle, walk, attack and cast motion. Run from the
## project folder:
##   godot --headless --path . res://tests/voyager_motion_smoke.tscn
## 1. Every Voyager with a model script and a data file has a motion style
##    (except the ones still listed in PENDING), its flourish and cast beat
##    are known names for its kind of body, and no two Voyagers move alike:
##    no two share both flourish and cast beat, and every pair's numbers
##    differ by at least MIN_DIST.
## 2. Each style plays: the idle flourish moves the body, and the sculpted
##    mesh still attaches (the style leaves the rest pose alone).
## 3. The style leaves nothing behind: after walking, attacking, casting,
##    idling and dying with the style on, switching it off gives exactly the
##    pose a model that never had it reaches from the same inputs.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

## Voyagers whose motion style is still being made (batch threads remove
## their names as they land; one name per line so batches merge cleanly).
## Empty once every Voyager has one.
const PENDING := [
	"accretor",
	"albedo",
	"ansible",
	"ballast",
	"beepis",
	"bivouac",
	"bloom",
	"breach",
	"bulkhead",
	"cadence",
	"capcom",
	"cinder",
	"coil",
	"comet",
	"cordon",
	"corona",
	"corvid",
	"coupler",
	"crucible",
	"drogue",
	"drone_druid",
	"drydock",
	"epoch",
	"equinox",
	"ferrite",
	"flashpoint",
	"geyser",
	"glass",
	"goobler",
	"gyre",
	"hawser",
	"hush",
	"ion",
	"kessler",
	"kite",
	"klaxon",
	"lagrange",
	"lodestar",
	"lumen",
	"magnetar",
	"meridian",
	"mirage",
	"monolith",
	"null",
	"oort",
	"orrery",
	"parsec",
	"payload",
	"perihelion",
	"photon",
	"quasar",
	"redshift",
	"regolith",
	"rime",
	"rivet",
	"roche",
	"rover",
	"sable",
	"salvor",
	"sharkbite",
	"shear",
	"solstice",
	"spall",
	"stowaway",
	"strafe",
	"summit",
	"tachyon",
	"torque",
	"truss",
	"umbra",
	"vela",
	"vesper",
	"vigil",
	"wane",
	"zerus",
]
## Smallest allowed distance between two Voyagers' style numbers
## (MotionStyle.vector(), each field scaled to about 0..1).
const MIN_DIST := 0.3
const DT := 1.0 / 60.0

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	var ids: Array[String] = []
	for f in DirAccess.get_files_at("res://entities/models/"):
		if f.ends_with(".gd") and f != "champion_model.gd" and ResourceLoader.exists("res://data/" + f.get_basename() + ".tres"):
			ids.append(f.get_basename())
	var styled := {}
	for n in ids:
		var m := _spawn(n)
		if m.motion == null:
			_check(n in PENDING, "%s has a motion style" % n)
		else:
			_check(not (n in PENDING), "%s has a style, so it is off the PENDING list" % n)
			styled[n] = m.motion
			_check_names(n, m)
			_check_plays(n, m)
		m.get_parent().free()
	for n in PENDING:
		_check(n in ids, "PENDING name %s is a Voyager" % n)
	_check_unique(styled)
	for n in styled:
		_check_residue(n)
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _spawn(n: String) -> ChampionModel:
	var data: ChampionData = load("res://data/%s.tres" % n)
	var m := ChampionModel.create(data, Color(0.3, 0.55, 1.0))
	var holder := Node3D.new()
	add_child(holder)
	holder.add_child(m)
	return m


func _check_names(n: String, m: ChampionModel) -> void:
	var s := m.motion
	var fidgets: Array = MotionStyle.FIDGETS if m.hips != null else MotionStyle.BODY_FIDGETS
	if m.hips == null:
		_check(m.motion_body != null, "%s has no humanoid joints, so it names the node its style moves (motion_body)" % n)
	_check(s.fidget in fidgets, "%s's idle flourish \"%s\" fits its body" % [n, s.fidget])
	_check(s.cast_accent in MotionStyle.ACCENTS, "%s's cast beat \"%s\" is a known beat" % [n, s.cast_accent])
	_check(s.fidget_every >= 5.0 and s.fidget_len <= s.fidget_every * 0.5, "%s's flourish comes round every %.1f s and lasts %.1f s" % [n, s.fidget_every, s.fidget_len])
	_check(s.atk_follow >= 2.0 and s.atk_follow <= 7.0, "%s's attack follow-through rate %.1f is in range" % [n, s.atk_follow])
	_check(s.cast_snap >= 1.5 and s.cast_snap <= 4.0, "%s's cast hold %.1f is in range" % [n, s.cast_snap])
	if SculptedBody.has_mesh(n):
		_check(m.sculpted != null, "%s's sculpted mesh still attaches with its style" % n)


## The pose of every joint, flattened.
static func _pose_of(m: ChampionModel) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var joints: Array = [m]
	joints.append_array(m.find_children("*", "Node3D", true, false).filter(
		func(x): return not (x is MeshInstance3D) and not (x is GPUParticles3D) and not (x is CPUParticles3D)))
	for j in joints:
		for v in [j.rotation, j.position, j.scale - Vector3.ONE]:
			out.append(v.x)
			out.append(v.y)
			out.append(v.z)
	return out


static func _diff(a: PackedFloat32Array, b: PackedFloat32Array) -> float:
	var d := 0.0
	for i in mini(a.size(), b.size()):
		d = maxf(d, absf(a[i] - b[i]))
	return d


## The idle flourish visibly moves the body somewhere along it.
func _check_plays(n: String, m: ChampionModel) -> void:
	var s := m.motion
	var start := s._first()
	var t := 0.0
	var most := 0.0
	while t < start + s.fidget_len:
		m.update_state(DT, 0.0, 3.8, false, false)
		t += DT
		if t > start and int(t / DT) % 6 == 0:
			var with := _pose_of(m)
			m.motion = null
			m.update_state(0.0, 0.0, 3.8, false, false)
			most = maxf(most, _diff(with, _pose_of(m)))
			m.motion = s
			m.update_state(0.0, 0.0, 3.8, false, false)
	_check(most > 0.05, "%s's idle flourish \"%s\" moves the body (%.2f)" % [n, s.fidget, most])


func _check_unique(styled: Dictionary) -> void:
	var names := styled.keys()
	var closest := INF
	var pair := ""
	for i in names.size():
		for j in range(i + 1, names.size()):
			var a: MotionStyle = styled[names[i]]
			var b: MotionStyle = styled[names[j]]
			if a.fidget == b.fidget and a.cast_accent == b.cast_accent:
				_check(false, "%s and %s share both flourish \"%s\" and cast beat \"%s\"" % [names[i], names[j], a.fidget, a.cast_accent])
			var va := a.vector()
			var vb := b.vector()
			var d := 0.0
			for k in va.size():
				d += (va[k] - vb[k]) * (va[k] - vb[k])
			d = sqrt(d)
			if d < MIN_DIST:
				_check(false, "%s and %s move differently (distance %.2f, need %.2f)" % [names[i], names[j], d, MIN_DIST])
			if d < closest:
				closest = d
				pair = "%s / %s" % [names[i], names[j]]
	_check(true, "%d styles checked pairwise; closest %s at %.2f" % [names.size(), pair, closest])


## Same inputs with and without the style end in the same pose once the
## style is switched off: what the style adds is undone each frame. The
## plain copy keeps the style's attack and cast timing (they change the
## model's own animation, not the layer on top).
func _check_residue(n: String) -> void:
	var a := _spawn(n)
	var b := _spawn(n)
	var style := a.motion
	var plain := MotionStyle.from({"atk_follow": style.atk_follow, "cast_snap": style.cast_snap})
	b.motion = plain
	for m in [a, b]:
		_drive(m)
	a.motion = plain
	a.update_state(DT, 0.0, 3.8, false, false)
	b.update_state(DT, 0.0, 3.8, false, false)
	var d := _diff(_pose_of(a), _pose_of(b))
	_check(d < 0.001, "%s's style leaves no trace once off (%.4f)" % [n, d])
	a.get_parent().free()
	b.get_parent().free()


## A fixed run of inputs: walk, attack, cast, idle through a flourish, die
## and respawn, idle again.
func _drive(m: ChampionModel) -> void:
	for i in 60:
		m.update_state(DT, 3.8, 3.8, i < 20, false)
		if i == 20:
			m.on_attack()
	m.cast_key = "Q"
	m.on_cast("")
	for i in 40:
		m.update_state(DT, 0.0, 3.8, false, false)
	for i in 400:
		m.update_state(DT, 0.0, 3.8, false, false)
	m.on_death()
	for i in 100:
		m.update_state(DT, 0.0, 3.8, false, false)
	m.on_revive()
	for i in 300:
		m.update_state(DT, 0.0, 3.8, false, false)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
