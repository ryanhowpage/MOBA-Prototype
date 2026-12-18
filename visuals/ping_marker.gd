class_name PingMarker
extends Node3D
## A team ping on the ground (core/pings.gd) in the Lit Hull look: a badge
## in the ping's color with a dark ink edge and its own shape and symbol
## (Look here a ringed eye in a circle, Danger "!" in a triangle, On my way
## arrows in a square, Enemy missing "?" in a diamond, Need help "+" in an
## octagon, Objective a crosshair in a hexagon), so pings read by shape as
## well as color. It drops in on a thin beam of light, lands over a ground
## marker like the NPC cues (visuals/npc_cue.gd: dashed crawling edge,
## inward chevrons, circling motes) that snaps in from wide, sends out shock
## rings with sparks, and shows the ping's word above ("DANGER"). Only the
## pinging team ever makes one. Presentation only; it frees itself when the
## ping runs out.

const BEAM_HEIGHT := 5.0
const PULSE_EVERY := 1.0
## Ground marker radius (m).
const MARK_RADIUS := 1.1
## Badge size (m) and the height it settles at.
const BADGE_SIZE := 0.95
const BADGE_Y := 1.9
## Badge texture size (px).
const TEX := 128

var type := Pings.ALERT
var color := Color.WHITE
var lifetime := 4.0
var _t := 0.0
var _next_pulse := 0.0
var _beam_mat: ShaderMaterial
var _badge: Sprite3D
var _mark: MeshInstance3D
var _label: Label3D

static var _badges := {}


func setup(ping_type: int, life: float) -> void:
	type = ping_type
	lifetime = maxf(0.5, life)
	color = Pings.type_info(type).color


func _ready() -> void:
	name = "PingMarker"
	var beam := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.02
	cyl.bottom_radius = 0.12
	cyl.height = BEAM_HEIGHT
	cyl.radial_segments = 10
	cyl.cap_top = false
	cyl.cap_bottom = false
	beam.mesh = cyl
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam_mat = ShaderMaterial.new()
	_beam_mat.shader = AbilityFx.BEAM_SHADER
	_beam_mat.set_shader_parameter("color", color)
	_beam_mat.set_shader_parameter("scroll", 2.5)
	beam.material_override = _beam_mat
	beam.position = Vector3(0, BEAM_HEIGHT * 0.5, 0)
	beam.name = "Beam"
	add_child(beam)

	_mark = NpcCue.marker(self, MARK_RADIUS, Color(color, 0.95), 6, 0.05, 0.28)
	_mark.name = "Mark"

	_badge = Sprite3D.new()
	_badge.texture = badge_texture(type)
	_badge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_badge.shaded = false
	_badge.no_depth_test = true
	_badge.render_priority = 2
	_badge.pixel_size = BADGE_SIZE / TEX
	_badge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_badge.name = "Badge"
	add_child(_badge)

	_label = Label3D.new()
	_label.text = Pings.type_info(type).short
	_label.font = DarkRelay.display_font(true)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.fixed_size = true
	_label.pixel_size = 0.0012
	_label.font_size = 26
	_label.outline_size = 8
	_label.modulate = color.lightened(0.25)
	_label.outline_modulate = Color(ArtDirection.INK, 0.9)
	_label.position = Vector3(0, BADGE_Y + 0.95, 0)
	_label.name = "Word"
	add_child(_label)
	# A landing burst of sparks in the ping's color.
	if Game.presentation:
		AbilityFx.particles(self, {"tex": "spark", "col": color.lightened(0.3), "amount": 10, "life": 0.45, "once": true,
			"ring": [0.1, 0.3], "radial": 7.0, "speed": 1.0, "dir": Vector3.UP, "spread": 60.0, "size": 0.12,
			"pos": Vector3(0, 0.1, 0)})
	_draw()


func _process(delta: float) -> void:
	_t += delta
	if _t >= lifetime:
		queue_free()
		return
	if _t >= _next_pulse and _t < lifetime - 0.5:
		_next_pulse += PULSE_EVERY
		AbilityFx.shock_ring(self, Vector3(0, 0.06, 0), color, 1.6, 0.55, 0.045)
	_draw()


func _draw() -> void:
	# The badge drops in over the first 0.25 s with a small bounce, then bobs;
	# the ground marker snaps in from wide; all fade out at the end.
	var drop := clampf(_t / 0.25, 0.0, 1.0)
	var settle := clampf((_t - 0.25) / 0.2, 0.0, 1.0)
	var bounce := sin(settle * PI) * 0.18 * (1.0 - settle)
	var fade := clampf((lifetime - _t) / 0.5, 0.0, 1.0)
	_badge.position = Vector3(0, lerpf(4.0, BADGE_Y, drop * drop) + bounce + 0.08 * sin(_t * 3.5) * settle, 0)
	_badge.modulate = Color(1, 1, 1, fade)
	var grow := lerpf(1.7, 1.0, ease(clampf(_t / 0.3, 0.0, 1.0), 0.4))
	_mark.scale = Vector3(grow, 1.0, grow)
	(_mark.material_override as ShaderMaterial).set_shader_parameter("edge_alpha", fade)
	_mark.transparency = 1.0 - fade
	_beam_mat.set_shader_parameter("alpha", 0.45 * fade * (0.8 + 0.2 * sin(_t * 9.0)))
	_label.modulate.a = fade
	_label.outline_modulate.a = 0.9 * fade


## The badge texture for ping `ping_type` (drawn once, then shared): the
## type's shape filled in its color, a dark ink edge and a light symbol.
static func badge_texture(ping_type: int) -> Texture2D:
	if _badges.has(ping_type):
		return _badges[ping_type]
	var col: Color = Pings.type_info(ping_type).color
	var fill := col.darkened(0.12)
	var glyph := DarkRelay.SIGNAL
	var ink := ArtDirection.INK
	var img := Image.create(TEX, TEX, false, Image.FORMAT_RGBA8)
	var px := 2.0 / TEX
	for y in TEX:
		for x in TEX:
			var p := Vector2((x + 0.5) / TEX * 2.0 - 1.0, (y + 0.5) / TEX * 2.0 - 1.0)
			var d := _shape(ping_type, p)
			var g := _glyph(ping_type, p)
			var c := Color(0, 0, 0, 0)
			# Soft outer light, then the ink edge, the fill and the symbol
			# with its own thin ink outline.
			var halo := 0.35 * exp(-maxf(d, 0.0) * 18.0) * (1.0 - smoothstep(-px, px, -d))
			c = Color(col, halo)
			c = _over(c, Color(ink, 1.0), 1.0 - smoothstep(-px, px, d))
			c = _over(c, fill, 1.0 - smoothstep(-px, px, d + 0.09))
			# A lighter top half, like a lit face.
			c = _over(c, Color(col.lightened(0.2), 1.0), (1.0 - smoothstep(-px, px, d + 0.09)) * 0.35 * clampf(-p.y * 1.5, 0.0, 1.0))
			c = _over(c, Color(ink, 1.0), 1.0 - smoothstep(-px, px, g - 0.045))
			c = _over(c, glyph, 1.0 - smoothstep(-px, px, g))
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	_badges[ping_type] = t
	return t


static func _over(under: Color, top: Color, k: float) -> Color:
	var a := top.a * clampf(k, 0.0, 1.0)
	var out_a := a + under.a * (1.0 - a)
	if out_a <= 0.0:
		return Color(0, 0, 0, 0)
	var rgb := (Color(top.r, top.g, top.b) * a + Color(under.r, under.g, under.b) * under.a * (1.0 - a)) / out_a
	return Color(rgb.r, rgb.g, rgb.b, out_a)


## Signed distance (negative inside) to the badge shape of `ping_type`, in
## [-1, 1]^2 with y down.
static func _shape(ping_type: int, p: Vector2) -> float:
	match ping_type:
		Pings.DANGER:
			return _tri(Vector2(p.x, -p.y + 0.12), 0.8)
		Pings.ON_MY_WAY:
			var q := Vector2(absf(p.x), absf(p.y)) - Vector2(0.62, 0.62)
			return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - 0.2
		Pings.MISSING:
			return (absf(p.x) + absf(p.y)) * 0.7071 - 0.66
		Pings.ASSIST:
			var a := Vector2(absf(p.x), absf(p.y))
			return maxf(maxf(a.x, a.y), (a.x + a.y) * 0.7071) - 0.76
		Pings.OBJECTIVE:
			var h := Vector2(absf(p.x), absf(p.y))
			return maxf(h.x * 0.866 + h.y * 0.5, h.y) - 0.78
		_:
			return p.length() - 0.8


## Signed distance to the symbol of `ping_type`.
static func _glyph(ping_type: int, p: Vector2) -> float:
	match ping_type:
		Pings.DANGER:
			var bar := _box(p - Vector2(0, -0.02), Vector2(0.075, 0.24))
			var dot := (p - Vector2(0, 0.38)).length() - 0.085
			return minf(bar, dot)
		Pings.ON_MY_WAY:
			# Two chevrons pointing down: heading there.
			return minf(_chev(p - Vector2(0, -0.2)), _chev(p - Vector2(0, 0.14)))
		Pings.MISSING:
			var q := p - Vector2(0, -0.16)
			var arc := absf(q.length() - 0.22) - 0.07
			# Open the bottom-left of the hook.
			if q.y > 0.0 and q.x < 0.08:
				arc = maxf(arc, 0.1)
			var stem := _box(p - Vector2(0, 0.17), Vector2(0.07, 0.11))
			var dot := (p - Vector2(0, 0.42)).length() - 0.08
			return minf(minf(arc, stem), dot)
		Pings.ASSIST:
			return minf(_box(p, Vector2(0.09, 0.36)), _box(p, Vector2(0.36, 0.09)))
		Pings.OBJECTIVE:
			var ring := absf(p.length() - 0.3) - 0.06
			var ticks := minf(_box(p, Vector2(0.05, 0.52)), _box(p, Vector2(0.52, 0.05)))
			ticks = maxf(ticks, -(p.length() - 0.18))
			return minf(ring, ticks)
		_:
			var eye := absf(p.length() - 0.36) - 0.07
			var dot := p.length() - 0.15
			return minf(eye, dot)


static func _box(p: Vector2, half: Vector2) -> float:
	var q := Vector2(absf(p.x), absf(p.y)) - half
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0)


## A chevron pointing down (y down), arms 0.3 long and 0.08 thick.
static func _chev(p: Vector2) -> float:
	var q := Vector2(absf(p.x), p.y)
	var dir := Vector2(0.7071, -0.7071)
	var t := clampf(q.dot(dir), 0.0, 0.4)
	return (q - dir * t).length() - 0.08


## Equilateral triangle of size `r`, point up (y up), signed distance.
static func _tri(p: Vector2, r: float) -> float:
	var k := sqrt(3.0)
	var q := Vector2(absf(p.x) - r, p.y + r / k)
	if q.x + k * q.y > 0.0:
		q = Vector2(q.x - k * q.y, -k * q.x - q.y) / 2.0
	q.x -= clampf(q.x, -2.0 * r, 0.0)
	return -q.length() * signf(q.y)
