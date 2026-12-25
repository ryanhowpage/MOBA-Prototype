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
##   art/splash/skins/<skin id>.jpg              its loading screen art
## A skin with its own model shows up in the game once that model is there
## (VoyagerSkins.catalog), so an unfinished one is never seen.

const DIR := "res://visuals/skins/"
const FX_DIR := "res://visuals/fx_kits/skins/"
## The levels a model that changes form (Flagship) takes its second and third
## form at: where the ultimate can be ranked up. The level is what every
## client knows about everyone, so all players see the same form.
const FORM_LEVELS := [6, 12]

var skin_id := ""
## Ability effect colors: {"Q": ["RRGGBB", "RRGGBB"]} is [color, accent] for
## recipe "<voyager>:Q" and every variant of it without an entry of its own
## ("Q/echo", "CQ"); "passive" is the passive's, also used by basic attacks,
## recall and death. A third to fifth item replace the recipe's ground, form
## and shape. Keep clear of the team hues (3 and 127 degrees, 30 either way).
var colors := {}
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


## The skin's own ability effects, or null.
static func effects(id: String) -> FxKit:
	if not _fx.has(id):
		var path := FX_DIR + id + ".gd"
		_fx[id] = load(path).new() if id != "" and ResourceLoader.exists(path) else null
	return _fx[id]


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


## Gives a decoy or an afterimage the form its Voyager shows.
static func match_form(copy) -> void:
	var m: ChampionModel = copy.model
	if m.skin_id != "":
		m.set_form(_forms.get([m.voyager_id, copy.team], 1))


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


## Paints recipe `rec` in the skin its caster wears.
static func dye(rec: Dictionary, by) -> Dictionary:
	var key: String = rec.key
	var bare := key.trim_prefix("passive:")
	var skin := worn_as(bare.get_slice(":", 0).get_slice("/", 0), by)
	var kit := of(skin)
	if kit == null and effects(skin) == null:
		return rec
	rec["skin"] = skin
	if kit == null:
		return rec
	var slot := "passive" + bare.trim_prefix(bare.get_slice("/", 0)) if key.begins_with("passive:") else bare.get_slice(":", 1)
	var row: Array = []
	for k in [slot, slot.get_slice("/", 0), slot.get_slice("/", 0).right(1)]:
		if kit.colors.has(k):
			row = kit.colors[k]
			break
	var into := ["color", "accent", "ground", "form", "shape"]
	for i in row.size():
		rec[into[i]] = Color(row[i]) if i < 2 else row[i]
	return rec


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
		if mat is StandardMaterial3D and mat.emission_enabled and mat != m.mat_team and mat != m.mat_hull:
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
