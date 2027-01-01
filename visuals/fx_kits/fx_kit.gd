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
## spell.gd and item.gd work the same way for every "spell:" and "item:" key.
##
## Tools: FlameFx (fire), PuffFx (dust, snow, steam, gas), StrandFx (glowing
## lines, hoops, spirals, cords and ropes), ArcFx (lightning), RayFx (thick
## beams), TideFx (water), RiseFx (ice, plating, torn
## deck), BeltFx (pieces that circle), TossFx (pieces thrown), PathFx (what a
## shot or dash leaves along its path), and AbilityFx's own particles, beams and
## rings. See tests/voyager_fx_stage.gd to look at it.

## The kit's ground shader and pattern names; a name's place is its number.
var shader: Shader
var grounds: Array = []
## Projectile heads that head() can draw.
var shapes: Array = []
## Which of those are wave fronts as wide as what they hit. They get a team
## band along their foot, like the plain "front", and not a round halo.
var fronts: Array = []
## False when the kit throws its own pieces, so the recipe's flat motes stay
## away from its landings, hits and buffs.
var motes := true
## False when the kit draws the whole of every cast, buff and hit, so none of
## the plain rings, shells, beams and arrivals are drawn with it (the kits
## for spells and items, whose keys share one file each).
var plain := true
## How wide its shots are when they hop from unit to unit (SignalHop), and
## whether those leave the recipe's motes behind them.
var hop_size := 0.5
var hop_trail := false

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


## The kit that draws recipe `rec`: its skin's own (SkinKit.effects), else its
## Voyager's.
static func for_rec(rec: Dictionary) -> FxKit:
	var own: FxKit = SkinKit.effects(rec.skin, int(rec.get("skin_form", 1))) if rec.has("skin") else null
	return own if own != null else of(rec.get("key", ""))


## The same script itself, to call functions of the Voyager's own kit that this
## class doesn't have. Until SkinKit.painting is null again, every color given to
## the effect tools comes out in the skin's.
static func script_for(rec: Dictionary) -> FxKit:
	var skin := SkinKit.of(rec.get("skin", ""))
	SkinKit.painting = skin.painter(rec) if skin != null else null
	var kit := for_rec(rec)
	return kit.kit if kit is ToneKit else kit


## For the five who draw in visuals/<id>_fx.gd (Sapper, Gemini, Airlock,
## Launchpad, Flyby): a skin's own picture of one of their casts (`ev.st`, such
## as "sapper:Q") or events (`ev.pe`, listed at the top of that file) in place
## of the usual one. True when this is the whole picture. `u` may be null or
## unseen. What a skin leaves to the usual picture comes out in its tones.
func own(_ev: Dictionary, _u, _rec: Dictionary) -> bool:
	return false


## A skin's own model for `thing`, something solid the Voyager puts in the world
## (Truss's "turret", Orrery's "planet"), or null for the usual one. It needs the
## same pivots, under the same names.
func model(_thing: String, _team_col: Color, _rec: Dictionary) -> Node3D:
	return null


## Extra geometry beyond cast(), confined to the loading screen's stand-in.
func warm_extra(_target: Node3D, _rec: Dictionary) -> void:
	pass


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


## A shield, heal or buff reaching `u` from `src` (may be null, or `u` itself).
## `rec.cue` is which: "shielded", "healed", "guarded" or "buffed". True when
## this is the whole picture and the plain link should stay away. Set
## `rec.quiet` to keep every plain spark off `u` too (Mirage's Double).
func help(_root: Node3D, _rec: Dictionary, _sc: float, _u, _src) -> bool:
	return false


## A projectile in one of `shapes`, flying toward +Z, `w` wide.
func head(_node: Node3D, _rec: Dictionary, _w: float) -> void:
	pass


## An ability hitting `u`, under `root` at its chest, on top of the plain burst.
func hit(_root: Node3D, _rec: Dictionary, _sc: float, _u, _src) -> void:
	pass


## A hook's or grapple's own line from `shot` back to its caster. True when it
## drew one, so the plain line stays away.
func tether(_shot, _rec: Dictionary) -> bool:
	return false


## `u` was caught by a hook, or reeled in, by `src`: the line that pulls it.
func caught(_rec: Dictionary, _u, _src) -> void:
	pass


## `u` starts a dash: what it leads with and leaves behind. True when this is
## the whole picture and the plain trail should stay away.
func dash(_u, _rec: Dictionary) -> bool:
	return false


## An always-on passive on `champ` (`root` rides on it for the whole match).
## Not for marks, stacks or buff counters (StatusFx draws those).
func idle(_root: Node3D, _rec: Dictionary, _champ) -> void:
	pass


## Something the ability puts in the world: a Pickup (crates), a Construct
## (beacons, walls), a CorridorEffect, a LineHazard (`root` runs +Z along it),
## a Mirror, a VisionDome, a LightBeam while it charges, a BeamEffect, a
## LensEffect or a SignalHop (a homing shot; `root` flies with it). Adds the
## glow, trail or landing under `root`. True when the plain floor drawing should
## stay away; for a beam, a lens or a hop, when the kit draws all of the light
## itself. A beam keeps thin edges at its real width.
func dress(_thing, _root: Node3D, _rec: Dictionary) -> bool:
	return false


## The cast again, right after cast(), for what needs its direction or its
## reach: `ev` is AbilityFx.cast()'s event (AbilityFx.aim_dir(ev, u), ev.rng)
## and `root` stays in the world where `u` cast it.
func acted(_ev: Dictionary, _u, _root: Node3D, _rec: Dictionary) -> void:
	pass


## A basic attack in flight, for a Voyager in HandShots.ROWS: what `u` throws
## and the trail it drags, under `node`, flying toward +Z.
func bolt(_node: Node3D, _rec: Dictionary, _u) -> void:
	pass


## That attack leaving the hand: `f` is where it leaves, facing +Z along the shot.
func loose(_f: Node3D, _rec: Dictionary, _u) -> void:
	pass


## That attack landing: `root` is on the target's chest, +Z the way it flew.
func landed(_root: Node3D, _rec: Dictionary, _u) -> void:
	pass


## The same for an attack that no hand threw (a gun, a blade), in a skin's own
## effects only: `root` is on the target's chest. True when this is the whole
## picture, so the plain burst stays away.
func shot_landed(_root: Node3D, _rec: Dictionary, _u) -> bool:
	return false


## A basic attack swung in reach: `pivot` is at the height of the blow, +Z
## toward the target `gap` meters away. True when the kit draws all of it.
func swung(_pivot: Node3D, _rec: Dictionary, _gap: float) -> bool:
	return false


## A cone's strike (abilities/cone_effect.gd): `root` faces +Z down its
## middle. True when this is the whole picture: only the edges that show the
## real reach are drawn with it, not the plain sparks.
func cone(_cone, _root: Node3D, _rec: Dictionary) -> bool:
	return false


## A damaging or slowing trail (abilities/trail_zone.gd), `root` at its middle
## with +Z along it. True when this is the whole picture: only the team edges
## are drawn with it. The kit then fades its own parts (zone.time_left()) and
## flares them when zone.flare() jumps to 1 (Flashover).
func trail(_zone, _root: Node3D, _rec: Dictionary) -> bool:
	return false


## The passive going off on `target`, right after cast() drew it on `u`. `ev`
## is the event (ev.pe names what happened) and `root` stays in the world at
## the target's feet. True when this is the whole picture, so the plain flash
## and sparks stay away.
func struck(_ev: Dictionary, _u, _target, _root: Node3D, _rec: Dictionary) -> bool:
	return false


## Something its kit file reported with VoyagerKit.moment(): `what` is the name
## it gave. `root` stands where it happened for moment_life(what) seconds. `u`
## is the Voyager and `target` the other unit; either may be null or unseen.
## `ev` carries r, dur, n, px and pz when the kit sent them.
func moment(_what: String, _ev: Dictionary, _u, _target, _root: Node3D, _rec: Dictionary) -> void:
	pass


## How long the root of moment(`what`) stays.
func moment_life(_what: String) -> float:
	return 2.0


## Its recall is over and it is gone from `root`. True when this is the whole
## picture, in place of the shared departures (VoyagerMoments.depart).
func leaves(_root: Node3D, _rec: Dictionary, _sc: float) -> bool:
	return false


## It fell at `root`; its body vanishes VoyagerMoments.BODY_GONE seconds later.
## True when this is the whole picture, in place of the shared deaths.
func dies(_root: Node3D, _rec: Dictionary, _sc: float) -> bool:
	return false


## A LightBeam firing from `a` to `b` (Photon's Laser and her bounces), drawn
## `w` thick. True when this is the whole picture instead of the plain beam.
func lit(_beam, _a: Vector3, _b: Vector3, _w: float, _rec: Dictionary) -> bool:
	return false


## A hold-to-charge ability getting ready. Called once; `root` stays at the
## Voyager's feet and shows only while it charges. charge.fraction() is how
## full it is, 0 to 1.
func charging(_charge: ChargeFx, _root: Node3D, _rec: Dictionary) -> void:
	pass
