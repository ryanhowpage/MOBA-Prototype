class_name EffectWarmup
extends Node
## Draws every material a match's Voyagers and effects use once, out of sight,
## in the first moments of the match while everyone still stands in the base.
## The renderer compiles a shader the first time it is drawn, so without this
## the first cast of each ability would hitch in the middle of a fight.
##
## One Voyager is prepared per frame. A Voyager that shows up later (online,
## an enemy's body is only built when we first hear of it) is prepared then.
## Presentation only: it plays no sound, registers no unit and changes nothing
## in the match. It does nothing without a display.

const FX := [preload("res://visuals/shaders/fx_ring.gdshader"), preload("res://visuals/shaders/fx_beam.gdshader"), preload("res://visuals/shaders/fx_ground.gdshader"),
	preload("res://visuals/shaders/fx_bubble.gdshader"), preload("res://visuals/shaders/fx_progress_ring.gdshader"),
	preload("res://visuals/shaders/hover_outline.gdshader"), preload("res://visuals/shaders/xray_silhouette.gdshader"),
	preload("res://visuals/shaders/fx_gate_field.gdshader")]
## Every StandardMaterial3D feature mix that effects, health bars and markers
## build in code (visuals/*_fx.gd, entities/unit.gd, core/dark_relay.gd...).
## Godot compiles one shader per mix the first time it is drawn, which made
## the first cast of an effect hitch mid-match; drawing each once here moves
## that to the first seconds in the base. Shaders in shipped resources are
## baked at export instead. "tex" = has an albedo texture. Add a row when new code
## builds a material with a new mix of these flags.
const MAT_MIXES := [
	# Jammer capture smoke and sparks. Sparks billboard without keeping scale.
	{"unshaded": true, "alpha": true, "vcol": true},
	{"unshaded": true, "alpha": true, "vcol": true, "emission": true, "billboard": BaseMaterial3D.BILLBOARD_PARTICLES, "keep_scale": false},
	{"unshaded": true},
	{"unshaded": true, "alpha": true},
	{"unshaded": true, "alpha": true, "tex": true},
	{"unshaded": true, "alpha": true, "add": true},
	{"unshaded": true, "alpha": true, "add": true, "tex": true},
	{"unshaded": true, "alpha": true, "add": true, "tex": true, "billboard": BaseMaterial3D.BILLBOARD_ENABLED},
	{"unshaded": true, "alpha": true, "add": true, "tex": true, "billboard": BaseMaterial3D.BILLBOARD_PARTICLES, "vcol": true},
	{"unshaded": true, "alpha": true, "add": true, "cull": BaseMaterial3D.CULL_DISABLED},
	{"unshaded": true, "alpha": true, "add": true, "cull": BaseMaterial3D.CULL_DISABLED, "vcol": true},
	{"unshaded": true, "alpha": true, "add": true, "cull": BaseMaterial3D.CULL_DISABLED, "tex": true},
	{"unshaded": true, "alpha": true, "add": true, "cull": BaseMaterial3D.CULL_DISABLED, "tex": true, "emission": true},
	{"unshaded": true, "alpha": true, "add": true, "cull": BaseMaterial3D.CULL_FRONT},
	{"unshaded": true, "alpha": true, "cull": BaseMaterial3D.CULL_DISABLED},
	{"unshaded": true, "alpha": true, "cull": BaseMaterial3D.CULL_DISABLED, "vcol": true},
	{"unshaded": true, "alpha": true, "no_depth": true},
	{"unshaded": true, "alpha": true, "no_depth": true, "billboard": BaseMaterial3D.BILLBOARD_ENABLED},
	{"unshaded": true, "emission": true},
	{"cull": BaseMaterial3D.CULL_FRONT, "emission": true},
	{"alpha_prepass": true},
	{"unshaded": true, "alpha": true, "add": true, "billboard": BaseMaterial3D.BILLBOARD_PARTICLES, "vcol": true},
	{"unshaded": true, "alpha": true, "tex": true, "billboard": BaseMaterial3D.BILLBOARD_PARTICLES, "vcol": true},
	{"unshaded": true, "alpha": true, "billboard": BaseMaterial3D.BILLBOARD_PARTICLES, "vcol": true, "emission": true},
	{"unshaded": true, "alpha": true, "emission": true},
	{"unshaded": true, "alpha": true, "cull": BaseMaterial3D.CULL_DISABLED, "emission": true},
	{"emission": true},
	{"alpha": true, "emission": true},
	{"alpha": true, "cull": BaseMaterial3D.CULL_DISABLED, "emission": true},
	{"cull": BaseMaterial3D.CULL_DISABLED},
]
const XRAY_SHADER := preload("res://visuals/shaders/xray_silhouette.gdshader")
## Where the warm-up models stand in the match world: far above every map.
const WARM_SPOT := Vector3(0, 600, 0)
## Frames a warmed node stays, so the renderer has drawn it.
const HOLD_FRAMES := 3

var _view: SubViewport
var _stage: Node3D
var _voyagers := {}   ## ChampionData already prepared.
var _looks := {}
var _step := 0
var _old: Array = []  ## [node, frames left] still being drawn.


## Starts the warm-up for the match in `world`. Safe to call more than once.
static func attach(world: Node) -> void:
	if DisplayServer.get_name() == "headless" or not Game.presentation or world.get_node_or_null("EffectWarmup") != null:
		return
	var w := EffectWarmup.new()
	w.name = "EffectWarmup"
	world.add_child(w)


func _ready() -> void:
	ShaderKeep.watch(get_tree())
	var view := get_viewport()
	_view = SubViewport.new()
	_view.size = Vector2i(64, 64)
	# The match's own world and render settings, so these are the same shader
	# variants the match draws.
	_view.world_3d = view.find_world_3d()
	_view.msaa_3d = view.msaa_3d
	_view.screen_space_aa = view.screen_space_aa
	_view.use_hdr_2d = view.use_hdr_2d
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	_stage = Node3D.new()
	_stage.position = WARM_SPOT
	_view.add_child(_stage)
	var cam := Camera3D.new()
	cam.far = 20.0
	_stage.add_child(cam)
	cam.position = Vector3(0, 2, 5)
	cam.look_at(WARM_SPOT + Vector3.UP)


func _process(_delta: float) -> void:
	for row in _old:
		row[1] -= 1
		if row[1] <= 0 and is_instance_valid(row[0]):
			row[0].queue_free()
	_old = _old.filter(func(row): return row[1] > 0)
	var batch := Node3D.new()
	_stage.add_child(batch)
	_step += 1
	match _step:
		1:
			_warm_shaders(batch)
		2:
			_warm_npcs(batch)
		3:
			_warm_utilities(batch, _looks)
		_:
			var data := _next_voyager()
			if data == null:
				batch.queue_free()
				if _old.is_empty():
					_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
				return
			_voyagers[data] = true
			var model := ChampionModel.create(data, Color.WHITE)
			if model != null:
				batch.add_child(model)
				_warm_xray(model)
			_warm_voyager(batch, data, _looks)
	_old.append([batch, HOLD_FRAMES])
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS


func _next_voyager() -> ChampionData:
	for u in Game.units:
		if u is Champion and is_instance_valid(u) and u.data != null and not _voyagers.has(u.data):
			return u.data
	return null


func _warm_shaders(root: Node3D) -> void:
	for shader in FX:
		var mat := ShaderMaterial.new()
		mat.shader = shader
		_warm_mesh(root, mat)
	for mix in MAT_MIXES:
		_warm_mesh(root, mix_material(mix))
	# What recalls, deaths and Reactor Modules are drawn with.
	MomentKit.warm(root)


## Visible to the local viewer, but never registered as a unit. Attachments
## disappear with the stage. A null source skips links into the live world.
class WarmTarget extends Node3D:
	var team := Game.viewer_team()
	var radius := 0.55


static func _warm_utilities(stage: Node3D, seen: Dictionary) -> void:
	# Enemy and bot loadouts may still be unknown.
	for key: String in FxCatalog.RECIPES:
		if not (key.begins_with("spell:") or key.begins_with("item:")):
			continue
		var target := WarmTarget.new()
		stage.add_child(target)
		var rec := FxCatalog.recipe(key)
		_warm_recipe(target, rec, seen)
		FxKit.of(key).warm_extra(target, rec)


## Build presentation geometry directly in the private viewport. Running casts on
## real units here would also play sounds, register zones and change the match.
static func _warm_voyager(root: Node3D, data: ChampionData, seen: Dictionary) -> void:
	var id := data.resource_path.get_file().get_basename()
	if id.is_empty():
		return
	_warm_signature(root, id)
	if data.attack_range >= 3.0 and not seen.has("attack projectile"):
		seen["attack projectile"] = true
		var shot := Projectile.new()
		shot.visual_only = true
		shot.process_mode = Node.PROCESS_MODE_DISABLED
		root.add_child(shot)
	var prefix := id + ":"
	var passive := "passive:" + id
	for key: String in FxCatalog.RECIPES:
		if key.begins_with(prefix) or key == passive or key.begins_with(passive + "/"):
			_warm_recipe(root, FxCatalog.recipe(key), seen)
	for a in data.abilities:
		if not FxCatalog.RECIPES.has(prefix + a.key):
			_warm_recipe(root, FxCatalog.recipe(prefix + a.key, a.kind), seen)
		if a.kind == "field" and not seen.has("field zone"):
			seen["field zone"] = true
			var field := FieldEffect.new()
			field.ability = a
			field.fx_style = prefix + a.key
			field.visual_only = true
			field.process_mode = Node.PROCESS_MODE_DISABLED
			root.add_child(field)
		_warm_statuses(root, a, seen)


## Gives a warm-up Voyager model the materials a match Voyager wears: the
## stencil write and the allied see-through-walls overlay (Champion._apply_xray).
static func _warm_xray(model: Node3D) -> void:
	Unit.mark_xray_blocker(model)
	var xray := ShaderMaterial.new()
	xray.shader = XRAY_SHADER
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mi.layers != 0:
			mi.material_overlay = xray


## Lane minions of every kind for each team in play, the jungle monsters of
## this map's camps (built once here, so their first spawn reuses them), the
## wards and drops every team shares and a base teleport marker, all with their match materials.
static func _warm_npcs(root: Node3D) -> void:
	for team in Game.teams():
		var col := Game.team_color(team)
		for kind in ["melee", "caster", "cannon"]:
			var creep := NpcModels.lane_creep(kind, col)
			creep.add_child(NpcLook.minion_ring(team, col))
			root.add_child(creep)
	var camps := {}
	var world = Game.world
	var spots: Array = world.find_children("*", "JungleCamp", true, false) if world is Node and is_instance_valid(world) else []
	for camp in spots:
		var id: String = camp.model_id if camp.model_id != "" else ("major" if camp.is_major else "")
		if id == "":
			continue
		camps[[id, false]] = true
		if id != "major":
			camps[[id, true]] = true
	for key in camps:
		root.add_child(NpcModels.jungle(key[0], key[1]))
	SharedGear.warm(root)
	Unit.mark_xray_blocker(root)
	var marker := TeleportMarker.new()
	marker.name = "TeleportMarker"
	marker.kind = "base"
	marker.duration = 600.0
	marker.rec = FxCatalog.recipe("")
	marker.team_color = Game.team_color(Game.TEAM_BLUE)
	root.add_child(marker)


static func _warm_signature(root: Node3D, id: String) -> void:
	var rec := FxCatalog.recipe(id + ":Q")
	KitProps.warm(root, id)
	PlacedGear.warm(root, id)
	if id == "null":
		NullFx.land(root, rec, 2, 2, true, 1.0)


static func _warm_recipe(root: Node3D, recipe: Dictionary, seen: Dictionary) -> void:
	# Runtime sprite textures are generated on first use and cached by AbilityFx.
	for accent in [false, true]:
		var motif := AbilityFx.motif_spec(recipe, "burst", 1.0, accent)
		AbilityFx.tex(motif.tex)
	# A Voyager kit draws its casts and grounds itself (visuals/fx_kits/).
	var kit := FxKit.of(recipe.key)
	var form_key: String = "form:" + recipe.form
	if recipe.form == "kit":
		form_key += recipe.key
	if not seen.has(form_key):
		seen[form_key] = true
		AbilityFx.cast_form(root, recipe)
	var shape_key: String = "shot:" + recipe.shape
	if recipe.shape != "" and not seen.has(shape_key):
		seen[shape_key] = true
		AbilityFx._shape(root, recipe, 0.6)
	var decal_key := "decal"
	if kit != null and recipe.ground in kit.grounds:
		decal_key += kit.shader.resource_path
	if recipe.ground != "" and not seen.has(decal_key):
		seen[decal_key] = true
		AbilityFx.ground_decal(root, Vector3.ZERO, recipe, 1.0, Color.WHITE, recipe.ground)


static func _warm_statuses(root: Node3D, a: AbilityData, seen: Dictionary) -> void:
	var statuses := {"stun": a.stun_duration > 0, "slow": a.slow_pct > 0, "silence": a.silence_duration > 0,
		"rooted": a.root_duration > 0, "airborne": a.knockup,
		"revealed": a.kind == "reveal", "wounds": a.heal_cut_pct > 0,
		"haste": a.move_speed_pct > 0 or a.attack_speed_pct > 0, "shield": a.self_shield > 0 or a.kind.contains("shield")}
	for id in statuses:
		if statuses[id] and not seen.has(id):
			seen[id] = true
			# Only the size of a unit is needed to build these visual nodes.
			var sample := Unit.new()
			var status := StatusFx.for_unit(sample)
			root.add_child(status)
			status.set_process(false)
			status._build(id)
			sample.free()
			status.unit = null


## One material for a MAT_MIXES row (public so a smoke test can check it).
static func mix_material(mix: Dictionary) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	if mix.get("unshaded", false):
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if mix.get("alpha", false):
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if mix.get("alpha_prepass", false):
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	if mix.get("add", false):
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	if mix.has("cull"):
		m.cull_mode = mix.cull
	if mix.has("billboard"):
		m.billboard_mode = mix.billboard
		m.billboard_keep_scale = mix.get("keep_scale", mix.billboard == BaseMaterial3D.BILLBOARD_PARTICLES)
	if mix.get("vcol", false):
		m.vertex_color_use_as_albedo = true
	if mix.get("no_depth", false):
		m.no_depth_test = true
	if mix.get("emission", false):
		m.emission_enabled = true
	if mix.get("tex", false):
		var g := GradientTexture2D.new()
		g.width = 4
		g.height = 4
		m.albedo_texture = g
	return m


static func _warm_mesh(root: Node3D, mat: Material) -> void:
	var fx := MeshInstance3D.new()
	# A sphere shows front and back faces, so CULL_FRONT mixes draw too.
	var sphere := SphereMesh.new()
	sphere.radial_segments = 8
	sphere.rings = 4
	fx.mesh = sphere
	fx.material_override = mat
	root.add_child(fx)
	ShaderKeep.hold(mat)
