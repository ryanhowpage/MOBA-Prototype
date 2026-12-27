extends "res://visuals/fx_kits/maser.gd"
## Rock Star (Maser): sound waves as clean rings, sparks off the strings and a
## stage spotlight on whoever Standing Wave holds. Every width, range and time
## is Maser's own. (The rest comes out in the skin's violet and white by its tones.)

const Loud := preload("res://visuals/fx_kits/skins/loud.gd")
const Heroes := preload("res://visuals/fx_kits/skins/small_heroes.gd")
const STAGE := ["7A3FC0", "D59BFF", "FFF6FF"]
const WHITE := ["A79ABC", "F3EAFF", "FFFFFF"]


## Sparks thrown off the strings: short bright ones and a few small stars.
static func _strings(root: Node3D, at: Vector3, way: Vector3, count: int, size := 1.0) -> void:
	PilotFx.sparks(root, Color("FFF2FF"), at, way, count, 5.5 * size, 0.13 * size)
	AbilityFx.particles(root, {"tex": "star", "col": Color(1.5, 1.1, 1.8), "pos": at, "amount": maxi(count / 2, 2), "life": 0.5, "speed": 3.0 * size, "dir": (way + Vector3.UP * 0.4).normalized(), "spread": 55.0, "size": 0.17 * size, "gravity": Vector3(0, -3, 0), "once": true})


## Clean rings that run out over the floor from a stage: [radius, delay].
static func _floor(root: Node3D, rows: Array, life: float) -> void:
	var out := []
	for r: Array in rows:
		out.append([Transform3D(Basis.from_scale(Vector3(r[0], 1, r[0])), Vector3(0, 0.1, 0)), r[1], 0.15])
	StrandFx.up(root, StrandFx.hoop(), WHITE, out, life, {"swell": Vector2(0.15, 1.0), "taper": 0.0})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	super(root, rec, sc)
	match rec.ground:
		"long_pulse":
			_strings(root, Vector3(0, 1.1, 0.5) * sc, Vector3.UP, 10, sc)
			_floor(root, [[1.6 * sc, 0.0], [1.1 * sc, 0.07]], 0.5)
		"held_note":
			_strings(root, Vector3(0, 1.1, 0.4) * sc, Vector3.UP, 8, 0.9 * sc)
			_floor(root, [[1.2 * sc, 0.0], [1.2 * sc, 0.16], [1.2 * sc, 0.32]], 0.6)
		"kick_pulse":
			_strings(root, Vector3(0, 0.4, 0) * sc, Vector3.UP, 14, 1.1 * sc)
		"standing":
			# The first chord of the encore, and the lights come on.
			_strings(root, Vector3(0, 1.2, 0.5) * sc, Vector3.UP, 16, 1.2 * sc)
			_floor(root, [[2.2 * sc, 0.0], [1.6 * sc, 0.07], [1.0 * sc, 0.14]], 0.7)
			Loud.spotlight(root, STAGE, 0.85 * sc, 0.9, 4.6, Vector3.ZERO, 0.45)
		_:
			_strings(root, Vector3(0, 1.1, 0.5) * sc, Vector3.UP, 5, 0.8 * sc)


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	super(root, rec, sc, u, src)
	if rec.ground in ["long_pulse", "kick_pulse"]:
		_strings(root, Vector3.ZERO, Vector3.UP, 8, sc)


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	super(what, ev, u, target, root, rec)
	var n := clampi(int(ev.get("n", 1)), 1, 5)
	if what == "in_phase" or what.begins_with("passive_phase_"):
		_strings(root, Vector3(0, 1.05, 0), Vector3.UP, 2 + 2 * n, 0.6 + 0.08 * n)
	elif what == "r_break":
		_strings(root, Vector3(0, 1.05, 0), Vector3.UP, 18, 1.2)


func shot_landed(root: Node3D, _rec: Dictionary, _u) -> bool:
	_across(root, Vector3(0, 0.75, 0.65), [[0.45, 0.0]], 0.26)
	_strings(root, Vector3.ZERO, Vector3.UP, 4, 0.7)
	return true


func _lock() -> Lock:
	return Encore.new()


## Standing Wave with a spotlight that follows the one it holds.
class Encore extends "res://visuals/fx_kits/maser.gd".Lock:
	var _spot: Node3D
	var _light: RayFx.Rays

	func _ready() -> void:
		super()
		if power < 1.0:
			return
		_spot = Node3D.new()
		_spot.top_level = true
		add_child(_spot)
		_light = Loud.spotlight(_spot, WHITE, 1.05, 600.0, 5.2, Vector3.ZERO, 0.7)
		StrandFx.up(_spot, StrandFx.hoop(), STAGE, [[Transform3D(Basis.from_scale(Vector3(1.05, 1, 1.05)), Vector3(0, 0.09, 0)), 0.0, 0.12]], 600.0, {"taper": 0.0, "beads": 10.0, "bead_speed": 1.2, "bead_power": 1.0})

	func _follow(delta: float) -> void:
		super(delta)
		if _spot != null and AbilityFx._ok(to):
			_spot.global_transform = Transform3D(Basis.IDENTITY, to.global_position)
			_spot.visible = visible and _gone <= 0.0
			_light.power = 0.7 + 0.12 * sin(_t * 9.0)
