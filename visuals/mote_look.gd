class_name MoteLook
extends RefCounted
## What the game's particles are drawn with. Every emitter NpcFx._emit builds
## (so AbilityFx.particles too) takes its picture, size and fading from here.
##
## The pictures are the cells of one sheet (art/fx/mote_sheet.png, painted by
## tools/fx_sheet/mote_sheet.py), drawn by one shader with one material
## (visuals/shaders/fx_mote.gdshader): sparks lie along the way they fly, chips
## tumble and catch the light, smoke is lit from above, and everything burns
## away along its grain. Quads, curves and color ramps are kept and shared,
## because a fight builds dozens of emitters a second: never change one that
## an emitter came with, give the emitter a new one.

const SHADER := preload("res://visuals/shaders/fx_mote.gdshader")
const SHEET := preload("res://art/fx/mote_sheet.png")
## The sheet's cells, in order. For smoke and shards the shader picks one of
## several further on.
const CELLS := ["dot", "spark", "smoke", "shard", "flash", "ring", "frame", "square",
	"hex", "star", "petal", "flake", "bolt", "tri", "plus", "link",
	"cross", "chevron", "slash", "hand"]
## How long a picture is for its width; the rest are square.
const LONG := {"spark": 3.6, "shard": 1.0}
## How much of its picture a shape fills, made up for.
const FIT := {"shard": 0.85, "smoke": 1.3}
## Kept ramps and quads are dropped past this many.
const ROOM := 512

static var _mat: ShaderMaterial
static var _quads := {}
static var _ramps := {}
static var _curves := {}


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = SHADER
		_mat.set_shader_parameter("sheet", SHEET)
	return _mat


## Dresses emitter `p` in picture `kind`, `size` meters wide: light when
## `glow`, else something solid (or smoke) that covers what is behind it.
static func dress(p: CPUParticles3D, kind: String, size: float, glow: bool) -> void:
	var cell := maxi(CELLS.find(kind), 0)
	p.mesh = _quad(size * float(FIT.get(kind, 1.0)), float(LONG.get(kind, 1.0)))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var code := (cell + (0 if glow else 32)) / 64.0
	p.anim_offset_min = code
	p.anim_offset_max = code
	match kind:
		"spark":
			p.particle_flag_align_y = true
		"flash":
			p.angle_min = 0.0
			p.angle_max = 360.0


## Size over life. "flash" snaps open, "grow" swells to `to` times its size and
## slows down, "fade" pops in and shrinks.
static func size_curve(way: String, to := 1.0) -> Curve:
	var key := "%s:%.2f" % [way, to]
	if not _curves.has(key):
		var c := Curve.new()
		c.max_value = maxf(to, 1.0)
		match way:
			"flash":
				c.add_point(Vector2(0, 0.45), 0.0, 3.0)
				c.add_point(Vector2(0.35, 0.92))
				c.add_point(Vector2(1, 1.0))
			"grow":
				c.add_point(Vector2(0, 0.7), 0.0, (to - 0.7) * 2.2)
				c.add_point(Vector2(1, to))
			_:
				c.add_point(Vector2(0, 0.75))
				c.add_point(Vector2(0.12, 1.0))
				c.add_point(Vector2(0.55, 0.8))
				c.add_point(Vector2(1, 0.0))
		_curves[key] = c
	return _curves[key]


## `col` at birth, clear at the end: held for a moment first, or gone at once
## for a `quick` flash.
static func ramp(col: Color, quick := false) -> Gradient:
	var key := [col, quick]
	if not _ramps.has(key):
		if _ramps.size() > ROOM:
			_ramps.clear()
		var g := Gradient.new()
		g.set_color(0, col)
		g.set_color(1, Color(col, 0.0))
		g.add_point(0.35 if quick else 0.45, Color(col, col.a * (0.5 if quick else 0.8)))
		_ramps[key] = g
	return _ramps[key]


static func _quad(size: float, long: float) -> QuadMesh:
	var key := Vector2(snappedf(size, 0.001), long)
	if not _quads.has(key):
		if _quads.size() > ROOM:
			_quads.clear()
		var q := QuadMesh.new()
		q.size = Vector2(key.x, key.x * long)
		q.material = material()
		_quads[key] = q
	return _quads[key]
