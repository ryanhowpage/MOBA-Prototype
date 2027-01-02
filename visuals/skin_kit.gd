class_name SkinKit
extends RefCounted
## What a higher tier skin changes besides the model and its paint. One script
## per skin, visuals/skins/<skin id>.gd, that extends this and fills in the
## variables in _init(). Presentation only, like every skin: no size, range,
## timing or hitbox changes, and team colors stay what they are.
##
## The rest of a skin is found by name, so nothing registers it:
##   art/voyager_meshes/skins/<skin id>.res      its own model (tools/voyager_meshes)
##   art/voyager_meshes/skins/<skin id>_2.res    how that looks in its second form, _3 in its third
##   entities/models/skins/<skin id>.gd          its model script, if it adds pivots or moves differently
##   visuals/fx_kits/skins/<skin id>.gd          its ability effects, extending the Voyager's own kit
##   audio/sfx/skins/<skin id>_<slot>.wav        a sound in place of champions/<voyager id>_<slot>.wav
##   audio/sfx/skins/<skin id>_<slot>_2.wav      that sound from its second form on, _3 from its third
##   art/splash/skins/<skin id>.jpg              its loading screen art
## A skin with its own model shows up in the game once that model is there
## (VoyagerSkins.catalog), so an unfinished one is never seen.

const DIR := "res://visuals/skins/"
const FX_DIR := "res://visuals/fx_kits/skins/"
## The levels a model that changes form (Flagship) takes its second and third
## form at: where the ultimate can be ranked up. The level is what every
## client knows about everyone, so all players see the same form.
const FORM_LEVELS := [6, 12]

## Red's and green's hue, and how far from them every effect stays.
const TEAM_HUES := [3.0 / 360.0, 127.0 / 360.0]
const HUE_ROOM := 27.0 / 360.0

var skin_id := ""
var _from := []
## Ability effect colors: {"Q": ["RRGGBB", "RRGGBB"]} is [color, accent] for
## recipe "<voyager>:Q" and every variant of it without an entry of its own
## ("Q/echo", "CQ"); "passive" is the passive's, also used by basic attacks,
## recall and death. A third to fifth item replace the recipe's ground, form
## and shape. Keep clear of the team hues (3 and 127 degrees, 30 either way).
var colors := {}
## Two colors ("RRGGBB") for all of its effects at once: what the Voyager's main
## and second effect color become. Everything in between moves along, and light
## stays light. `colors` above still wins where it has an entry.
var tones := []
## How it recalls, departs and dies: [channel, departure, death], names from
## VoyagerMoments. Empty keeps the Voyager's own.
var moments := []
## What that is made of: [matter, thing] (MomentKit.STUFF).
var stuff := []
## What its body gives off, one row like ModelFxRows.ROWS, or one per form in
## `body_fx_forms`. Null keeps the Voyager's own row, {} gives off nothing.
var body_fx = null
var body_fx_forms := []
## The color its lamps, visors and blades glow in ("RRGGBB"), or "" for the
## Voyager's own. The team light never changes.
var glow := ""
## How many forms the model has (1, or 3 for Flagship).
var forms := 1
## Flagship: the shader of the screen effect its owner sees for a moment after
## taking down an enemy Voyager (visuals/skins/kills/<kill>.gdshader).
var kill := ""

## The skin whose effects are being drawn right now (ToneKit), or null.
static var painting: SkinKit = null

static var _kits := {}
static var _fx := {}
## Voyager id -> {team: skin id}, for effects that only know their team.
static var _in_match := {}
## [Voyager id, team] -> the form it shows now, for its copies.
static var _forms := {}
## The later forms' bodies, loaded before the match instead of in it.
static var _bodies := []


## The kit of skin `id`, or null when it has none (every basic skin).
static func of(id: String) -> SkinKit:
	if id == "":
		return null
	if not _kits.has(id):
		var path := DIR + id + ".gd"
		var kit: SkinKit = load(path).new() if ResourceLoader.exists(path) and not VoyagerSkins.catalog().get(id, {}).is_empty() else null
		if kit != null:
			kit.skin_id = id
		_kits[id] = kit
	return _kits[id]


## Kits with delayed callbacks can opt into one immutable instance per
## recipe form. The callback then keeps its original colors even after growth.
static var _by_form := {}


## The skin's own ability effects or the Voyager's in the skin's tones.
static func effects(id: String, form := 1) -> FxKit:
	if not _fx.has(id):
		var path := FX_DIR + id + ".gd"
		var fx: FxKit = load(path).new() if id != "" and ResourceLoader.exists(path) else null
		if fx != null and fx.has_method("bind_skin_form"):
			_by_form[id] = {1: fx}
			fx.call("bind_skin_form", 1)
		var kit := of(id)
		if kit != null and not kit.tones.is_empty():
			if fx == null:
				fx = FxKit.of(kit.voyager())
			if fx != null:
				fx = ToneKit.new(fx, kit)
		_fx[id] = fx
	form = clampi(form, 1, 3)
	if form == 1 or not _by_form.has(id):
		return _fx[id]
	var variants: Dictionary = _by_form[id]
	if not variants.has(form):
		var variant: FxKit = variants[1].get_script().new()
		variant.call("bind_skin_form", form)
		variants[form] = ToneKit.new(variant, of(id)) if _fx[id] is ToneKit else variant
	return variants[form]


func voyager() -> String:
	return str(VoyagerSkins.catalog().get(skin_id, {}).get("voyager", ""))


## Voyager `unit` is on the field: what its team's effects are drawn in.
static func joined(unit) -> void:
	var id := FxCatalog.champion_id(unit)
	if id != "":
		if not _in_match.has(id):
			_in_match[id] = {}
		var skin := VoyagerSkins.worn(unit)
		_in_match[id][unit.team] = skin
		var kit := of(skin)
		for f in range(2, kit.forms + 1 if kit != null else 0):
			var body := SculptedBody.DIR + VoyagerSkins.mesh_of(id, skin, f) + ".res"
			if ResourceLoader.exists(body):
				_bodies.append(load(body))


## Joins the later forms of skin `id` while the match loads (MergedBody), so
## growing in the middle of a fight finds the joined body ready. True when it
## has some, which takes a few frames' time.
static func join_forms(id: String) -> bool:
	var kit := of(id)
	if kit == null or kit.forms < 2:
		return false
	var d: ChampionData = load("res://data/%s.tres" % kit.voyager())
	var m := ChampionModel.create(d, Color.WHITE, id)
	if m == null:
		return false
	MergedBody.wear(m)
	for f in range(2, kit.forms + 1):
		m.set_form(f)
		if m.sculpted != null and m.sculpted.merged != null:
			_bodies.append(m.sculpted.body.mesh)
	m.free()
	return true


## Gives Voyager `unit` the form for its level. True when that changed it.
static func grow(unit) -> bool:
	var m: ChampionModel = unit.model
	var kit := of(m.skin_id) if m.skin_id != "" else null
	if kit == null or kit.forms < 2 or m.dying:
		return false
	var was := m.form
	m.set_form(form_at(unit.level))
	_forms[[m.voyager_id, unit.team]] = m.form
	return m.form != was


## Gives a decoy or an afterimage the form its Voyager shows. True when that
## changed it: it then has a new body.
static func match_form(copy) -> bool:
	var m: ChampionModel = copy.model
	var was := m.form
	if m.skin_id != "":
		m.set_form(_forms.get([m.voyager_id, copy.team], 1))
	return m.form != was


## The form `team`'s Voyager `id` shows now, for effects and sounds that grow
## with it. Without a team it is the only one on the field, if there is one.
static func form_of(id: String, team: int) -> int:
	if team < 0 and _in_match.get(id, {}).size() == 1:
		team = _in_match[id].keys()[0]
	return _forms.get([id, team], 1)


## A new match starts: nobody is on the field.
static func clear_match() -> void:
	_in_match.clear()
	_forms.clear()
	_bodies.clear()


## The skins with a kit that Voyager `id` wears on the field.
static func in_match(id: String) -> Array:
	return _in_match.get(id, {}).values().filter(func(s: String) -> bool: return of(s) != null)


## The skin Voyager `id` wears as far as `by` can tell: a unit, or anything
## with a team (a shot, an area). A unit that isn't that Voyager, or nothing at
## all, still finds the only one there is.
static func worn_as(id: String, by) -> String:
	var here = is_instance_valid(by) and by is Object
	if here and FxCatalog.champion_id(by) == id:
		return VoyagerSkins.worn(by)
	var teams: Dictionary = _in_match.get(id, {})
	if teams.is_empty():
		return ""
	if here and by.get("team") != null and teams.has(by.team):
		return teams[by.team]
	return teams.values()[0] if teams.size() == 1 else ""


## The form Voyager `id` shows as far as `by` can tell (see worn_as). A kit
## reads it from `rec.skin_form`, for effects that grow with a Flagship skin.
static func form_shown(id: String, by) -> int:
	if is_instance_valid(by) and by is Object and by.get("team") != null:
		# A known wearer may still be at form one before its first growth update.
		if _forms.has([id, by.team]) or _in_match.get(id, {}).has(by.team):
			return form_of(id, by.team)
	for k: Array in _forms:
		if k[0] == id:
			return _forms[k]
	return 1


## The skin `team`'s Voyager `id` wears, or "".
static func worn_by_team(id: String, team: int) -> String:
	return _in_match.get(id, {}).get(team, "")


## Paints recipe `rec` in the skin its caster wears.
static func dye(rec: Dictionary, by) -> Dictionary:
	var key: String = rec.key
	var bare := key.trim_prefix("passive:")
	var skin := worn_as(bare.get_slice(":", 0).get_slice("/", 0), by)
	var kit := of(skin)
	if kit == null and effects(skin) == null:
		return rec
	rec["skin"] = skin
	rec["skin_form"] = form_shown(bare.get_slice(":", 0).get_slice("/", 0), by)
	if kit == null:
		return rec
	var slot := "passive" + bare.trim_prefix(bare.get_slice("/", 0)) if key.begins_with("passive:") else bare.get_slice(":", 1)
	var row: Array = []
	for k in [slot, slot.get_slice("/", 0), slot.get_slice("/", 0).right(1)]:
		if kit.colors.has(k):
			row = kit.colors[k]
			break
	if not kit.tones.is_empty():
		rec.color = kit.tone(rec.color)
		rec.accent = kit.tone(rec.accent)
	var into := ["color", "accent", "ground", "form", "shape"]
	for i in row.size():
		rec[into[i]] = Color(row[i]) if i < 2 else row[i]
	return rec


## `c` in the skin being drawn, for the effect tools.
static func toned(c: Color) -> Color:
	return painting.tone(c) if painting != null else c


## A delayed draw can run while another effect is being painted. Restore its
## caller's palette even when this draw used an original, unskinned kit.
static func draw_with(skin: SkinKit, draw: Callable, args: Array) -> void:
	var previous := painting
	painting = skin
	if draw.is_valid():
		draw.callv(args)
	painting = previous


## Pieces made after the projectile or dash leaves the caster need the
## palette from creation, even if another kit is drawing on this frame.
class Trail extends Node3D:
	var _skin := SkinKit.painting

	func _process(delta: float) -> void:
		if SkinKit.painting == _skin:
			_advance(delta)
		else:
			SkinKit.draw_with(_skin, _advance, [delta])

	func _advance(_delta: float) -> void:
		pass


## The same for a tool's list of colors, given as Colors or "RRGGBB".
static func toned_all(list: Array) -> Array:
	if painting == null:
		return list
	return list.map(func(c) -> Variant: return painting.tone(Color(c)) if c is String or c is Color else c)


## Moves `c` from the Voyager's effect colors to this skin's (`tones`).
func tone(c: Color) -> Color:
	if tones.is_empty() or c.s < 0.12:
		return c
	if _from.is_empty():
		var row: Array = FxCatalog.RECIPES.get("passive:" + voyager(), ["FFFFFF", "FFFFFF"])
		_from = [Color(row[0]), Color(row[1])]
	var to := Color(tones[0])
	var was: Color = _from[0]
	if _from[1].s > 0.2 and _hue_gap(c.h, _from[1].h) < _hue_gap(c.h, _from[0].h):
		to = Color(tones[1])
		was = _from[1]
	# A color that is already the skin's stays put.
	for t in tones:
		if Color(t).s > 0.12 and _hue_gap(c.h, Color(t).h) < 0.01:
			return c
	var h := to.h
	# Its place beside the main color, so a gradient stays one.
	if was.s > 0.2:
		h = to.h + clampf(wrapf(c.h - was.h, -0.5, 0.5) * 0.3, -0.04, 0.04)
	var s := minf(c.s * clampf(to.s / maxf(was.s, 0.25), 0.1, 1.5), 1.0)
	if s > 0.3:
		for team in TEAM_HUES:
			var off := wrapf(fposmod(h, 1.0) - team, -0.5, 0.5)
			if absf(off) < HUE_ROOM:
				h = team + HUE_ROOM * (1.0 if off >= 0.0 else -1.0)
	return Color.from_hsv(fposmod(h, 1.0), s, c.v, c.a)


## The piece Hawser's lines are laid from in place of strands of rope, one unit
## long along +Z (World Anchor's chain), or null.
func strand() -> Mesh:
	return null


## Whose tones recipe `rec` is drawn in: these, or another palette's for some of
## its abilities (Plague Doctor's Condensed Form).
func painter(_rec: Dictionary) -> SkinKit:
	return self


static func _hue_gap(a: float, b: float) -> float:
	return absf(wrapf(a - b, -0.5, 0.5))


## Turns every light of model `m` but the team's to this skin's glow, keeping
## how strong and how white each one is.
func relight(m: ChampionModel) -> void:
	if glow == "":
		return
	var c := Color(glow)
	var mats := [m.mat_tint, m.mat_core]
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		if not mats.has(mi.material_override):
			mats.append(mi.material_override)
	for mat in mats:
		if mat is StandardMaterial3D and mat.emission_enabled and mat != m.mat_team and mat != m.mat_hull and not mat.emission.is_equal_approx(m.team_color):
			var was: Color = mat.emission
			var now := c.lerp(Color.WHITE, clampf(0.65 - was.s, 0.0, 0.6)) * maxf(was.v, 0.5)
			mat.emission = Color(now.r, now.g, now.b)
			mat.albedo_color = Color(now.r, now.g, now.b, mat.albedo_color.a)


## The form a Voyager of `level` shows, 1 to `forms`.
static func form_at(level: int) -> int:
	var f := 1
	for at in FORM_LEVELS:
		f += 1 if level >= at else 0
	return f
