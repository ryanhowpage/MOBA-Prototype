class_name HandShots
extends RefCounted
## Basic attacks that leave a hand, a staff or a lantern (and Broadside's
## closed cannon, whose shell is drawn the same way). Ryan, December 21:
## a bolt from a hand must not be just a ball that comes out of it. Each
## Voyager here throws something of its own, drawn by its kit
## (visuals/fx_kits/<id>.gd): bolt() in flight with its trail, loose() as it
## leaves the hand and landed() where it hits. This table says where the hand,
## or whatever throws it, is. GunShots does the same for open guns, and its
## FromMuzzle starts the drawing there. Presentation only: the shot itself
## flies and lands as always.
##
## A row is [the model script's variable for the part it leaves from ("hand" for
## whichever hand is out in front, "palms" for between the two), where on it, how much room the bolt and its trail take up behind (meters)]: the bolt
## leaves small and grows to its size over that much flight.
const FINGERS := Vector3(0, -0.12, 0)
const ROWS := {
	"oort": ["_gauntlet", Vector3(0, -0.22, 0), 1.2],
	"gyre": ["hand", Vector3(0, -0.16, 0), 1.1],
	"broadside": ["_gun", Vector3(0, 0, 0.86), 0.9],
	"hoo_ahn": ["_tube_b", Vector3(0, 0, 1.66), 0.9],
	"astronaut": ["hand", FINGERS, 1.2],
	"kite": ["_drones", Vector3(0.75, 0, 0), 1.4],
	"bloom": ["hand", FINGERS, 1.1],
	"capcom": ["_tablet", Vector3.ZERO, 0.9],
	"chorus": ["_crown", Vector3(0, 0.15, 0), 1.1],
	"corona": ["_lantern", Vector3(0, -0.22, 0), 1.1],
	"drone_druid": ["_lantern", Vector3.ZERO, 0.9],
	"flashpoint": ["_plasma", Vector3.ZERO, 1.2],
	"ion": ["palms", FINGERS, 1.5],
	"lumen": ["_eye", Vector3.ZERO, 1.4],
	"mirage": ["_lantern", Vector3(0, -0.2, 0), 1.2],
	"roche": ["hand", FINGERS, 1.1],
	"solstice": ["hand", FINGERS, 1.1],
	"zerus": ["_bolt", Vector3.ZERO, 1.2],
	"magnetar": ["hand", FINGERS, 1.1],
	"quasar": ["hand", FINGERS, 1.5],
	"epoch": ["hand", FINGERS, 0.7],
	"kessler": ["hand_r", Vector3(0, -0.08, 0.1), 1.1],
	"knell": ["_bell", Vector3(0, -0.25, 0), 0.9],
	"orrery": ["hand", FINGERS, 1.0],
	"wane": ["hand", FINGERS, 1.3],
	"wiretap": ["_clamp", Vector3(0, 0, 0.22), 1.0],
	"ansible": ["hand", FINGERS, 1.1],
	"cadence": ["_lyre", Vector3(0, 0.2, 0), 1.2],
	"lodestar": ["hand", FINGERS, 1.3],
	"torpor": ["hand", FINGERS, 1.1],
}
## The way a bolt's trail runs: Y along it, from the nose back.
const BACK := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
## Y the way it flies.
const FORE := Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))
## How long a bolt's pieces keep going: longer than any shot flies.
const FLIGHT := 60.0


## The Voyager whose attacks `u` has: itself, or the one a decoy copies, whose
## shots must not give it away. "" for anyone without a row.
static func id_of(u: Variant) -> String:
	if u == null or not is_instance_valid(u) or not (u is Decoy or u.get("is_champion") == true):
		return ""
	var id := FxCatalog.champion_id(u)
	return id if ROWS.has(id) else ""


## Where `u`'s attack leaves its hand (world space), read from the arm as it is
## drawn; null for anyone else, or when the viewer can't see it.
static func tip(u: Variant) -> Variant:
	var id := id_of(u)
	if id == "" or not GunShots._in_sight(u):
		return null
	var m := u.model as ChampionModel
	if m == null or not m.is_inside_tree():
		return null
	var row: Array = ROWS[id]
	match row[0]:
		"hand":
			var r: Vector3 = _drawn(m, m.hand_r, row[1])
			var l: Vector3 = _drawn(m, m.hand_l, row[1])
			var ahead: Vector3 = u.global_basis.z
			return r if (r - l).dot(ahead) > -0.05 else l
		"palms":
			return (_drawn(m, m.hand_r, row[1]) + _drawn(m, m.hand_l, row[1])) * 0.5
	var held: Variant = m.get(row[0])
	var node := (held[int(m.get("_dart"))] if held is Array else held) as Node3D
	return _drawn(m, node, row[1]) if node != null else null


## `at` on the part `node` of model `m`, in world space, where it is drawn: the
## sculpted mesh bends the elbows, so a hand is not quite where its own node
## says.
static func _drawn(m: ChampionModel, node: Node3D, at: Vector3) -> Vector3:
	return m.global_transform * (m.sculpted.drawn(node) if m.sculpted != null else BlendedBody.model_xform(m, node)) * at


## How far back the bolt of `u` reaches at full size; 0 without a row.
static func room(u: Variant) -> float:
	var id := id_of(u)
	return ROWS[id][2] if id != "" else 0.0


# ------------------------------------------------------------ shared pieces

## A streak of light `long` meters behind `at`, `wide` where it starts.
static func streak(node: Node3D, colors: Array, long: float, wide: float, at := Vector3.ZERO, flow := 6.0) -> RayFx.Rays:
	return RayFx.light(node, colors, [[at, Vector3(0, 0, -long), wide, 0.0]], FLIGHT, {"foot": 0.02, "tip": 0.85, "taper": 0.75, "flow": flow})


## Soft lines trailing behind, spread `r` around the middle.
static func threads(node: Node3D, colors: Array, count: int, r: float, long: float, wide: float, look := {}) -> StrandFx.Strands:
	var out := []
	for i in count:
		var a := TAU * i / count + 0.5
		out.append([Transform3D(BACK * Basis.from_scale(Vector3(1, long * (1.0 if i % 2 == 0 else 0.7), 1)), Vector3(cos(a), sin(a), 0) * r), 0.0, wide])
	return StrandFx.up(node, StrandFx.line(), colors, out, FLIGHT, {"wriggle": 0.05, "wisp": 0.35}.merged(look, true))


## A ring of light across the way it flies, that opens to `r` as it fades.
static func hoop(f: Node3D, colors: Array, r: float, life := 0.25, ahead := 0.1, wide := 0.12, delay := 0.0) -> void:
	StrandFx.up(f, StrandFx.hoop(), colors, [[Transform3D(FORE * Basis.from_scale(Vector3.ONE * r), Vector3(0, 0, ahead)), delay, wide]], life,
			{"swell": Vector2(0.25, 1.0), "taper": 0.0})


## Flame that flies: each tongue is [where, width, length, the way it runs].
static func flame(node: Node3D, colors: Array, tongues: Array, life: float) -> void:
	var out := []
	for t: Array in tongues:
		out.append([t[0], t[1], t[2], 0.0, (t[3] as Vector3).normalized()])
	FlameFx.light(node, colors, out, life, Vector2.ZERO, false).mat.set_shader_parameter("lean", 0.0)


## Rays that burst from the middle, mostly `ahead`: 1 the way the shot goes,
## -1 back off what it hit.
static func burst(root: Node3D, colors: Array, count: int, long: float, wide: float, life := 0.22, ahead := 1.0) -> void:
	var rays := []
	for i in count:
		var a := TAU * (i + 0.5 * RiseFx.odd(i)) / count
		var way := Vector3(cos(a), 0.6 * sin(a) + 0.25, (0.35 + 0.6 * RiseFx.odd(i * 3)) * ahead).normalized()
		rays.append([way * 0.08, way * long * (0.6 + 0.6 * RiseFx.odd(i * 5)), wide, 0.0])
	RayFx.light(root, colors, rays, life, {"tip": 0.9, "taper": 0.85, "boil": 0.3})


## Puffs thrown forward and out of the middle.
static func puffs(count: int, size: float, out: float, ahead: float) -> Array:
	var all := []
	for i in count:
		var a := TAU * i / count
		all.append([Vector3(cos(a), sin(a), 0) * size * 0.25, Vector3(cos(a) * out, sin(a) * out * 0.6 + 0.3, ahead * (0.5 + 0.8 * RiseFx.odd(i * 3))), size * (0.7 + 0.6 * RiseFx.odd(i)), 0.01 * i])
	return all


## Turns under `node` as it flies, `rate` radians a second round its way.
static func spinner(node: Node3D, rate: float) -> AbilityFx.Spin:
	var s := AbilityFx.Spin.new()
	s.axis = Vector3.BACK
	s.rate = rate
	node.add_child(s)
	return s
