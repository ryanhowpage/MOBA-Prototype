class_name FxKit
extends RefCounted
## One Voyager's own effects: real things that stand up off the deck. A
## Voyager with a kit has two files here:
##   <id>.gd        what its casts, landings, fields, shields, buffs and
##                  shots look like: the functions below, filled in.
##   <id>.gdshader  its ground patterns, drawn over the shared rim and team
##                  band (visuals/shaders/fx_ground_frame.gdshaderinc). The
##                  pattern is only the warning on the floor.
## <id> is the data file's name (data/flashpoint.tres). Nothing registers a
## kit: AbilityFx finds it by recipe key. Its colors stay in FxCatalog.RECIPES,
## whose ground and shape may name the kit's own, with "kit" for the form.
## Voyagers without a kit use the plain patterns, forms and shapes.
##
## Tools: FlameFx (fire), RiseFx (ice, plating, torn deck), and AbilityFx's
## own particles, beams and rings. See tests/voyager_fx_stage.gd to look at it.

## The kit's ground shader and pattern names; a name's place is its number.
var shader: Shader
var grounds: Array = []
## Projectile heads that head() can draw.
var shapes: Array = []

## Recipe key or Voyager id -> its kit, or null.
static var _kits := {}


## The kit for a recipe key ("rime:Q", "passive:rime"), or null.
static func of(key: String) -> FxKit:
	if not _kits.has(key):
		var id := key.trim_prefix("passive:").get_slice(":", 0).get_slice("/", 0)
		if id != key:
			_kits[key] = of(id)
		else:
			var path := "res://visuals/fx_kits/%s.gd" % id
			_kits[key] = load(path).new() if id != "fx_kit" and ResourceLoader.exists(path) else null
	return _kits[key]


## The cast itself, at the caster's feet. A passive going off draws it too.
func cast(_root: Node3D, _rec: Dictionary, _sc: float) -> void:
	pass


## Adds to a zone's warning `tel` while it waits to land.
func warn(_area, _tel: Node3D, _rec: Dictionary) -> void:
	pass


## The real thing: what comes up out of a zone when it lands, under `root`.
## `mat` is the ground flash under it.
func land(_area, _root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	pass


## Adds to a shield or buff riding on a unit (`root` follows it).
func aura(_root: Node3D, _rec: Dictionary, _life: float, _sc: float) -> void:
	pass


## Adds to a lasting zone; `zone` goes when the field does.
func fill(_field, _zone: Node3D, _rec: Dictionary) -> void:
	pass


## A shield or buff reaching `u` from `src` (may be null, or `u` itself).
## True when this is the whole picture and the plain link should stay away.
func help(_root: Node3D, _rec: Dictionary, _sc: float, _u, _src) -> bool:
	return false


## A projectile in one of `shapes`, flying toward -Z, `w` wide.
func head(_node: Node3D, _rec: Dictionary, _w: float) -> void:
	pass


## Adds sparks and light to something an ability builds in the world: a wall
## or a ring (`construct` is a Construct, `root` rides on it and goes when it
## does). Called as it is placed, so wait `construct.delay` before it stands.
func build(_construct, _root: Node3D, _rec: Dictionary) -> void:
	pass
