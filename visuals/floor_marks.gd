class_name FloorMarks
extends MultiMeshInstance3D
## The scorch, cracks and frost big abilities leave on the floor for a few
## seconds. Presentation only.
##
## AbilityFx lays a mark where a big zone lands or ends (zone), where a
## reworked kit's own blow lands (BLOWS), and where a big beam or burning line
## was (line). What it looks like follows the effect's motif, so a skin that
## turns fire to ice leaves frost, and a new ability whose zones are the usual
## ones needs nothing here. Healing, light and signal effects leave none.
##
## A mark is only a memory of something the viewer saw: nothing is laid for a
## landing in the fog, and marks lie under the fog, so ground that goes dark
## takes its marks with it. They also lie under every zone and warning, and
## have no rim and no team color, so they never pass for one.
##
## One lives in each match world with a display (FxDirector.attach). All marks
## are one draw, and the node sleeps while there are none.

const SHADER := preload("res://visuals/shaders/fx_floor_mark.gdshader")
enum {SCORCH, CRACKS, FROST}

## Marks at once; past this many, the one closest to gone makes room.
const MAX_MARKS := 24
## A zone at least this wide (radius, meters) leaves one. An ultimate always does.
const BIG := 2.4
## No mark is larger than this, however far an ability reaches (radius, meters).
const WIDEST := 5.0
## The mark of a long jump that lands with no zone of its own (Drogue's Drop).
const LANDING := 1.8
const LIFE := 5.0
const ULT_LIFE := 7.0
## When a new mark covers the middle of an old one, the old one has this long left.
const COVERED := 1.0
## Above the floors of the pits and objective decks (up to 0.06). Brush haze,
## warnings and fog still cover it: they are drawn later (render_priority).
const HEIGHT := 0.065

const KINDS := {
	"molten": SCORCH, "embers": SCORCH, "blast": SCORCH, "cinders": SCORCH, "slag": SCORCH, "reentry": SCORCH,
	"jets": SCORCH, "arcs": SCORCH, "rails": SCORCH, "scope": SCORCH, "designator": SCORCH, "prism": SCORCH,
	"solar": SCORCH, "void": SCORCH, "tracers": SCORCH,
	"debris": CRACKS, "rivets": CRACKS, "scrap": CRACKS, "scree": CRACKS, "grit": CRACKS, "dust": CRACKS,
	"gravity": CRACKS, "magnet": CRACKS, "field": CRACKS, "filings": CRACKS, "accrete": CRACKS, "crystal": CRACKS,
	"cable": CRACKS, "chain": CRACKS, "moonchips": CRACKS, "shards": CRACKS, "steam": CRACKS, "cargo": CRACKS,
	"drones": CRACKS, "panels": CRACKS,
	"frost": FROST, "icebelt": FROST, "comet": FROST, "vent": FROST,
}
## Abilities whose motif says something else than what they do to a floor.
const OWN := {"corona": SCORCH}
## Moments of a reworked kit (VoyagerKit.moment) that are a blow to the floor:
## Ballast's crates, Regolith's charges and drill, Rime's block of ice.
const BLOWS := ["r_land", "r_more", "breakout", "blast", "shatter"]

static var _here: FloorMarks


class Mark:
	var slot := 0
	var at := Vector3.ZERO
	var radius := 0.0
	var born := 0.0
	var life := 0.0
	var kind := 0
	var tint := Color.WHITE
	## Half its length, for a beam's; 0 for a round one.
	var half_length := 0.0

	func over() -> float:
		return born + life


var _marks: Array[Mark] = []
var _now := 0.0
var _mat := ShaderMaterial.new()


func _init() -> void:
	name = "FloorMarks"
	var quad := PlaneMesh.new()
	quad.size = Vector2(2, 2)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = MAX_MARKS
	_mat.shader = SHADER
	# Drawn before every other effect on the floor, and before the fog.
	_mat.render_priority = -1
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Marks can be anywhere on the map: don't work out a new box for each.
	custom_aabb = AABB(Vector3(-500, -1, -500), Vector3(1000, 2, 1000))
	_wipe()


func _enter_tree() -> void:
	_here = self


func _ready() -> void:
	Display.effect_changed.connect(_on_setting)


func _on_setting(key: String, on: bool) -> void:
	if key == "floor_marks" and not on:
		_wipe()


func _exit_tree() -> void:
	if _here == self:
		_here = null


## What an effect drawn in recipe `rec` leaves: SCORCH, CRACKS, FROST or -1.
static func kind_of(rec: Dictionary) -> int:
	var id := str(rec.get("key", "")).get_slice(":", 0)
	return OWN.get(id, KINDS.get(rec.get("motif", ""), -1))


## True for recipe key "<Voyager>:R" and its variants ("solstice:R/night").
static func is_ult(rec: Dictionary) -> bool:
	return str(rec.get("key", "")).get_slice(":", 1).begins_with("R")


## Marks the floor where a zone of `team`'s landed or ended, if it is a big one
## and the viewer sees the spot (or `all_see` it).
static func zone(rec: Dictionary, team: int, pos: Vector3, radius: float, all_see := false) -> void:
	if not is_instance_valid(_here) or not Display.effect("floor_marks") or radius < BIG and not is_ult(rec):
		return
	var kind := kind_of(rec)
	if kind < 0 or not all_see and not Game.viewer_sees_landing(team, pos):
		return
	var r := minf(radius, WIDEST)
	_here._lay(kind, rec, pos, Vector2(r, r), 0.0)


## Marks the floor along an ultimate's beam or burning line, `width` meters
## across, on the stretch the viewer sees.
static func line(rec: Dictionary, team: int, from: Vector3, to: Vector3, width: float) -> void:
	if not is_instance_valid(_here) or not Display.effect("floor_marks") or not is_ult(rec):
		return
	var kind := kind_of(rec)
	var flat := Vector3(to.x - from.x, 0.0, to.z - from.z)
	var steps := ceili(flat.length())
	if kind < 0 or steps < 1:
		return
	# The longest run of seen meters, as steps [first, end).
	var best := Vector2i.ZERO
	var first := 0
	for i in steps + 1:
		if i == steps or not Game.viewer_sees_landing(team, from + flat * ((i + 0.5) / steps)):
			if i - first > best.y - best.x:
				best = Vector2i(first, i)
			first = i + 1
	var length := flat.length() * (best.y - best.x) / steps
	if length < 1.0:
		return
	var middle := from + flat * ((best.x + best.y) * 0.5 / steps)
	_here._lay(kind, rec, middle, Vector2(maxf(width * 0.5, 0.4), length * 0.5), atan2(flat.x, flat.z))


## Takes every mark away (a replay jumped to another moment).
static func clear() -> void:
	if is_instance_valid(_here):
		_here._wipe()


func _lay(kind: int, rec: Dictionary, pos: Vector3, half: Vector2, turn: float) -> void:
	var m := Mark.new()
	m.kind = kind
	m.at = Vector3(pos.x, HEIGHT, pos.z)
	m.radius = minf(half.x, half.y)
	m.half_length = 0.0 if is_equal_approx(half.x, half.y) else half.y
	m.born = _now
	m.life = ULT_LIFE if is_ult(rec) else LIFE
	m.tint = (rec.color as Color).srgb_to_linear()
	for old: Mark in _marks.duplicate():
		if old.half_length > 0.0 or m.half_length > 0.0 or Game.flat_dist(old.at, m.at) > maxf(old.radius, m.radius) * 0.5:
			continue
		if _now - old.born < 0.6 and old.radius >= m.radius:
			return  # The same landing's second ring, or a smaller blow on top of it.
		if _now - old.born < 0.6:
			_marks.erase(old)
			_hide(old.slot)
		elif old.over() - _now > COVERED:
			# Fades from how it looks now, instead of piling up under the new one.
			old.life = _now - old.born + COVERED
			_write(old)
	m.slot = _free_slot()
	multimesh.set_instance_transform(m.slot, Transform3D(Basis(Vector3.UP, turn).scaled_local(Vector3(half.x, 1.0, half.y)), m.at))
	_marks.append(m)
	_write(m)
	visible = true
	set_process(true)


func _write(m: Mark) -> void:
	multimesh.set_instance_color(m.slot, Color(m.tint, 1.0))
	multimesh.set_instance_custom_data(m.slot, Color(m.kind, fposmod(m.at.x * 0.37 + m.at.z * 0.73, 1.0), m.born, m.life))


func _free_slot() -> int:
	var used := {}
	var next: Mark = null
	for m in _marks:
		used[m.slot] = true
		if next == null or m.over() < next.over():
			next = m
	if _marks.size() >= MAX_MARKS:
		_marks.erase(next)
		return next.slot
	for i in MAX_MARKS:
		if not used.has(i):
			return i
	return 0


func _hide(slot: int) -> void:
	multimesh.set_instance_transform(slot, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))


func _wipe() -> void:
	_marks.clear()
	for i in MAX_MARKS:
		_hide(i)
	_now = 0.0
	visible = false
	set_process(false)


func _process(delta: float) -> void:
	_now += delta
	for i in range(_marks.size() - 1, -1, -1):
		if _marks[i].over() <= _now:
			_hide(_marks[i].slot)
			_marks.remove_at(i)
	if _marks.is_empty():
		_wipe()
		return
	_mat.set_shader_parameter("now", _now)
