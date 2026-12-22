class_name TransitGate
extends Node3D
## The gate Relay Transit opens at both ends: three relay horns come up out of
## the deck around the spot, lean in over it, and lightning runs between their
## tips while a column of light fills the middle as the channel charges. One
## stands around the Voyager (visuals/fx_kits/spell.gd), the other where it
## will land (visuals/teleport_marker.gd). It goes when the channel does.

const STEEL := Color("4A4660")
const HORNS := 3
const TALL := 2.1

var champ
var duration := 4.0
var colors: Array
var size := 1.0
## True for the gate the Voyager stands in: it hides while an enemy viewer
## can't see the Voyager, so it never shows a canceled channel in the fog.
var with_champ := false
## Seconds since the channel stopped, or -1 while it runs.
var _over := -1.0
var _t := 0.0
var _horns: Array[Node3D] = []
var _light: RayFx.Rays
var _bolts: ArcFx.Bolts
var _crown: Array[StrandFx.Strands] = []


## Raises a gate on `parent` for `u`'s channel of `secs` seconds, glowing `col`
## with lightning in `spark`.
static func raise(parent: Node3D, u, secs: float, col: Color, spark: Color, sc := 1.0) -> TransitGate:
	var g := TransitGate.new()
	g.name = "TransitGate"
	g.champ = u
	g.duration = maxf(secs, 0.2)
	g.colors = [col, spark]
	g.size = sc
	parent.add_child(g)
	return g


## One horn standing on its foot, curling toward -X at its tip.
static func horn() -> ArrayMesh:
	return RiseFx.cut("transit_horn", PackedVector2Array([Vector2(-0.10, 0), Vector2(0.20, 0), Vector2(0.24, 0.30), Vector2(0.16, 0.66),
		Vector2(-0.06, 0.92), Vector2(-0.34, 1.0), Vector2(-0.10, 0.80), Vector2(0.02, 0.58), Vector2(0.06, 0.30)]), 0.22, 0.5)


## The lit channel down its inner edge.
static func vein() -> ArrayMesh:
	return RiseFx.cut("transit_vein", PackedVector2Array([Vector2(0.02, 0.06), Vector2(0.09, 0.06), Vector2(0.125, 0.30), Vector2(0.07, 0.60),
		Vector2(-0.08, 0.82), Vector2(-0.28, 0.975), Vector2(-0.12, 0.80), Vector2(0.01, 0.58), Vector2(0.055, 0.30)]), 0.27, 0.5)


func _ready() -> void:
	var r := 1.25 * size
	var tips := []
	for i in HORNS:
		# None straight in front of the camera (+Z), where it would hide who stands inside.
		var a := PI + TAU * i / HORNS
		var side := Vector3(sin(a), 0, cos(a))
		var h := Node3D.new()
		add_child(h)
		h.position = side * r
		h.basis = Basis(Vector3.UP, a - PI / 2.0)
		var tall := TALL * size * (1.0 - 0.25 * maxf(side.z, 0.0))
		var at := Transform3D(Basis.from_scale(Vector3.ONE * tall), Vector3.ZERO)
		GearFx.prop(h, horn(), STEEL, at)
		GearFx.prop(h, vein(), colors[1], at, 1.6, colors[1])
		_horns.append(h)
		tips.append(side * (r - 0.32 * tall) + Vector3(0, tall * 0.98, 0))
	var glow := StrandFx.tint(colors[0])
	var bolts := []
	for i in HORNS:
		bolts.append([tips[i], tips[(i + 1) % HORNS], 0.4 * size, 0.3])
		bolts.append([tips[i], Vector3(0, 0.15, 0), 0.5 * size, duration * (0.35 + 0.15 * i)])
	_bolts = ArcFx.strike(self, StrandFx.tint(colors[1]), bolts, duration * 1.5, 0.35)
	var hoops := []
	for i in 3:
		hoops.append([Transform3D(Basis.from_scale(Vector3.ONE * r * (0.95 - 0.12 * i)), Vector3(0, (0.12 + 0.55 * i) * size, 0)), 0.15 + 0.12 * i, 0.16])
	_crown.append(StrandFx.up(self, StrandFx.hoop(), glow, hoops, duration * 1.6, {"spin": 2.4, "taper": 0.0, "beads": 4.0, "bead_speed": 0.8}))
	_light = RayFx.light(self, glow, [RayFx.column(Vector3.ZERO, 1.5 * size, 5.5)], duration * 2.2, {"floor": r, "flow": -4.0, "tip": 0.7})
	AbilityFx.particles(self, {"tex": "dot", "col": colors[1], "amount": 16, "life": 1.0, "speed": 1.8, "size": 0.09,
		"ring": [0.3 * r, 0.95 * r], "dir": Vector3.UP, "spread": 6.0})
	_draw()


func _process(delta: float) -> void:
	_t += delta
	if _over < 0.0 and (_t > duration + 0.1 or _stopped()):
		_over = 0.0
	if with_champ and not is_instance_valid(champ):
		visible = false
	elif with_champ and _over < 0.0:
		var vt := Game.viewer_team()
		visible = vt < 0 or Game.can_see(vt, champ)
	if _over >= 0.0:
		_over += delta
		if _over > 0.35:
			queue_free()
			return
	_draw()


## Whether the channel ended early, going by the RecallFx riding on the Voyager.
## The far gate can't tell when this client doesn't know the Voyager (an enemy
## channeling in the fog), so it stands for the channel's time.
func _stopped() -> bool:
	if not is_instance_valid(champ):
		return with_champ
	var r = champ.get_node_or_null("RecallFx")
	return r != null and _t > 0.15 and not r.teleporting()


func _draw() -> void:
	var p := clampf(_t / duration, 0.0, 1.0)
	var up := smoothstep(0.0, 0.35, _t) if _over < 0.0 else 1.0 - smoothstep(0.0, 0.3, _over)
	for h in _horns:
		h.position.y = -(1.0 - up) * TALL * size * 1.05
		h.visible = up > 0.01
	var lit := up * (0.15 + 0.85 * p * p)
	_light.power = lit
	_bolts.visible = _over < 0.0
	for c in _crown:
		c.mat.set_shader_parameter("strength", up * (0.35 + 0.65 * p))
