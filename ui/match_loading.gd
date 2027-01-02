class_name MatchLoading
extends CanvasLayer
## One overlay for the scene transfer and the build stages. The overlay can
## render while its match subtree is disabled during construction.

const TIPS := ["Hold {key:center_camera} To Center The Camera On Your Voyager.", "Use The Minimap To Watch Other Lanes.", "Open The Scoreboard To Inspect Both Teams."]
const FX := [preload("res://visuals/shaders/fx_ring.gdshader"), preload("res://visuals/shaders/fx_beam.gdshader"), preload("res://visuals/shaders/fx_ground.gdshader"),
	preload("res://visuals/shaders/fx_bubble.gdshader"), preload("res://visuals/shaders/fx_progress_ring.gdshader"), preload("res://visuals/shaders/epoch_clock.gdshader"),
	preload("res://visuals/shaders/hover_outline.gdshader"), preload("res://visuals/shaders/xray_silhouette.gdshader"),
	preload("res://visuals/shaders/fx_gate_field.gdshader"), preload("res://visuals/shaders/fx_lane.gdshader"), preload("res://visuals/shaders/fx_mote.gdshader"),
	preload("res://visuals/shaders/fx_puff.gdshader"), preload("res://visuals/shaders/fx_shot.gdshader"), preload("res://visuals/shaders/fx_swing.gdshader")]
## Every StandardMaterial3D feature mix that effects, health bars and markers
## build in code (visuals/*_fx.gd, entities/unit.gd, core/dark_relay.gd...).
## Godot compiles one shader per mix the first time it is drawn, which made
## the first cast of an effect hitch mid-match; drawing each once here moves
## that to the loading screen. Shaders in shipped resources are baked at
## export instead. "tex" = has an albedo texture. Add a row when new code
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
var bar := ProgressBar.new()
var stage := Label.new()
var title := Label.new()
var cards: LoadingCards
var connection: DedicatedServer
var tip := Label.new()
var tip_index := 0
var elapsed := 0.0
# This overlay owns the inert match until sliced teardown finishes.
var _retired: Node
var _destination: PackedScene
var cancelled := false
var target := ""
var on_failure: Callable

func live() -> bool:
	return not cancelled and is_inside_tree() and not is_queued_for_deletion()

func _exit_tree() -> void:
	cancelled = true
	ArtDirection.finish_lods()
	if is_instance_valid(_retired):
		_retired.queue_free()


func _ready() -> void:
	# FrameLog (core/frame_log.gd) tags slow frames with the loading stage.
	add_to_group("match_loading")
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	var bg := ColorRect.new()
	bg.color = VoyagerSelectLayout.BG
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	bg.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = 500
	col.add_theme_constant_override("separation", 12)
	center.add_child(col)
	title.add_theme_font_size_override("font_size", DarkRelay.FS_DISPLAY)
	title.add_theme_color_override("font_color", VoyagerSelectLayout.TITLE)
	stage.add_theme_color_override("font_color", VoyagerSelectLayout.SOFT)
	tip.add_theme_color_override("font_color", VoyagerSelectLayout.DIM)
	tip.add_theme_font_size_override("font_size", DarkRelay.FS_BODY)
	# A slim bar in the Voyager select's colors, no percent text.
	bar.show_percentage = false
	bar.custom_minimum_size.y = 8
	var track := StyleBoxFlat.new()
	track.bg_color = VoyagerSelectLayout.SEAT
	track.border_color = VoyagerSelectLayout.BORDER
	track.set_border_width_all(1)
	track.set_corner_radius_all(DarkRelay.R_CHIP)
	track.corner_detail = 1
	var fill := StyleBoxFlat.new()
	fill.bg_color = VoyagerSelectLayout.TITLE
	fill.set_corner_radius_all(DarkRelay.R_CHIP)
	fill.corner_detail = 1
	bar.add_theme_stylebox_override("background", track)
	bar.add_theme_stylebox_override("fill", fill)
	for control in [title, stage, bar, tip]:
		col.add_child(control)
	_show_tip()

func _show_tip() -> void:
	if tip_index == 0 and Keybinds.is_unbound("center_camera"):
		tip.text = "Set A Center Camera Key In Settings."
	else:
		tip.text = Tutorial.render_prompt(TIPS[tip_index], null)

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= 4.0:
		elapsed = 0.0
		tip_index = (tip_index + 1) % TIPS.size()
		_show_tip()
		if cards:
			cards.tip_text = tip.text
			cards.queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventMouse or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()

func lineups(rows: Array, map_id := "") -> void:
	if rows.is_empty() or rows.all(func(row): return row.is_empty()):
		return
	# A headless game shows no models or effects worth reading ahead.
	if DisplayServer.get_name() != "headless":
		MatchPrefetch.start(rows, map_id)
		ArtDirection.lods_later()
	if cards == null:
		cards = LoadingCards.new()
		add_child(cards)
		cards.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cards.tip_text = tip.text
		cards.caption = stage.text
	cards.populate(rows, map_id, connection)
	cards.refresh_progress(roundi(bar.value))


## Early welcomes can precede the scoreboard. Keep draft picks in seat order
## until the first public roster arrives with names and utility spells.
func online_lineups(net: DedicatedServer) -> Array:
	var rows := []
	var draft_teams: Array = net.draft_state.get("teams", [])
	if not draft_teams.is_empty():
		for team in draft_teams:
			var row := []
			for seat in team:
				var path := str(seat.get("pick", ""))
				row.append(DedicatedServer.load_champion(path) if not path.is_empty() else null)
			rows.append(row)
	else:
		for entry in net.last_roster:
			var team := int(entry[1])
			while rows.size() <= team:
				rows.append([])
			rows[team].append(DedicatedServer.load_champion(entry[2]))
	lineups(rows, str(net.lobby.get("map", "")))
	return rows


func bind_online(net: DedicatedServer) -> void:
	connection = net
	net.loading_changed.connect(_refresh_network_progress)
	if net.last_roster.is_empty():
		net.roster_received.connect(_initial_roster, CONNECT_ONE_SHOT)
	online_lineups(net)


func _initial_roster(_rows: Array) -> void:
	online_lineups(connection)


func _refresh_network_progress() -> void:
	if cards:
		cards.refresh_progress(roundi(bar.value))


func step(value: float, caption: String) -> bool:
	if not live():
		return false
	bar.value = value
	stage.text = caption
	if cards:
		cards.caption = caption
		cards.refresh_progress(roundi(value))
	if connection:
		connection.send_load_progress(roundi(value))
	if DisplayServer.get_name() != "headless":
		var tree := get_tree()
		await RenderingServer.frame_post_draw
		if not live():
			return false
		await tree.process_frame
	return live()

func warm(rows: Array) -> bool:
	if not live() or DisplayServer.get_name() == "headless":
		return live()
	ArtDirection.finish_lods()
	ArtDirection.lods_later()
	# Keep every effect shader this match draws, including the ones warmed
	# below, so recurring effects don't recompile (see ShaderKeep).
	ShaderKeep.watch(get_tree())
	var vp := SubViewport.new()
	vp.size = Vector2i(64, 64)
	# Draw in the match's own world (its environment, lights and shadows), so
	# the pipelines compiled here are the ones the match uses. A private world
	# has no environment or shadows, and the same materials compiled again on
	# the first match frame (about 1 s on a fast PC).
	vp.world_3d = get_viewport().find_world_3d()
	# Match the game view's render settings so the warmed shaders are the
	# same variants the match draws.
	vp.msaa_3d = get_viewport().msaa_3d
	vp.screen_space_aa = get_viewport().screen_space_aa
	vp.use_hdr_2d = get_viewport().use_hdr_2d
	add_child(vp)
	# High above the map with a short view, so this camera draws only the
	# warm-up models and the main camera never sees them.
	var stage := Node3D.new()
	stage.position = WARM_SPOT
	vp.add_child(stage)
	var cam := Camera3D.new()
	cam.far = 20.0
	stage.add_child(cam)
	cam.position = Vector3(0, 2, 5)
	cam.look_at(WARM_SPOT + Vector3.UP)
	var seen := {}
	var looks := {}
	var sounds := ResourceLoader.list_directory(Audio.SFX_DIR + "champions")
	# The Voyagers already in the world get their see-through-walls look now
	# (Champion._apply_xray), not on the first match frame: it gives every
	# body a new material variant, so the main view behind this screen
	# compiles them here.
	for u in Game.units:
		if u is Champion and is_instance_valid(u) and not u._xray_checked:
			u._apply_xray()
	# Present the interface before constructing the first model and its effects.
	if not await step(75, "Preparing Voyager Models"):
		return false
	if Audio.enabled:
		Audio.warm_match_intro()
	# Each Voyager is built in a frame of its own, but all of them are drawn
	# together at the end: the renderer starts compiling a model's or effect's
	# pipelines as soon as it is in the world, on its own threads, and drawing
	# it waits for them. Drawing each one alone made every Voyager wait in turn.
	var batches: Array[Node3D] = []
	for row in rows:
		for data in row:
			if data is ChampionData and not seen.has(data):
				seen[data] = true
				var batch := Node3D.new()
				stage.add_child(batch)
				var model := ChampionModel.create(data, Color.WHITE)
				if model:
					MergedBody.wear(model)
					batch.add_child(model)
					_warm_xray(model)
				_warm_voyager(batch, data, looks, sounds)
				_warm_channel(batch, data)
				batches.append(batch)
				if not await step(75 + mini(seen.size(), 15), "Preparing Voyager Models"):
					return false
	# Minions and jungle monsters (their sculpted bodies) and the base
	# teleport landing marker the bots open the match with.
	var npcs := Node3D.new()
	stage.add_child(npcs)
	_warm_npcs(npcs)
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	if not await step(92, "Preparing Minions"):
		return false
	npcs.free()
	for batch in batches:
		batch.free()
	for shader in FX:
		var mat := ShaderMaterial.new()
		mat.shader = shader
		_warm_mesh(stage, mat)
	for mix in MAT_MIXES:
		_warm_mesh(stage, mix_material(mix))
	ShaderWarm.shared(stage)
	for skin_id in _skins_worn():
		ShaderWarm.skin(stage, skin_id)
		if SkinKit.join_forms(skin_id) and not await step(93, "Preparing Voyager Models"):
			return false
	# What recalls, deaths and Reactor Modules are drawn with.
	MomentKit.warm(stage)
	_warm_utilities(stage, looks)
	# Shaders built in code rather than loaded from visuals/shaders/.
	for shader in [JammerModel._ring_shader(), BivouacFx.DomeFx._canvas_shader()]:
		var mat := ShaderMaterial.new()
		mat.shader = shader
		_warm_mesh(stage, mat)
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	if not await step(95, "Preparing Effects"):
		return false
	vp.queue_free()
	ArtDirection.finish_lods()
	MatchPrefetch.collect()
	return await step(100, "Ready")

## The skins worn in this match: on the field already (offline), or in the
## first scoreboard (online and in a replay).
func _skins_worn() -> PackedStringArray:
	var out := PackedStringArray()
	for u in Game.units:
		if u is Champion and is_instance_valid(u):
			out.append(VoyagerSkins.worn(u))
	var roster := []
	if connection != null and is_instance_valid(connection):
		roster = ReplayPlayer.scoreboard(get_tree()) if connection.replaying else connection.last_roster
	for entry in roster:
		if entry.size() > 18:
			out.append(str(entry[18]))
	var once := PackedStringArray()
	for skin_id in out:
		if VoyagerSkins.catalog().has(skin_id) and not once.has(skin_id):
			once.append(skin_id)
	return once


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
static func _warm_voyager(root: Node3D, data: ChampionData, seen: Dictionary, sounds: PackedStringArray) -> void:
	var id := data.resource_path.get_file().get_basename()
	if id.is_empty():
		return
	if Audio.enabled:
		Audio.warm_voyager_sounds(id, data.abilities, sounds)
	_warm_signature(root, id)
	ShaderWarm.voyager(root, id)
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

## The recall and teleport channel of this Voyager (RecallFx: its pad, ring,
## beam or own rite, and motes), shown charging as the bots' opening base
## teleports draw it on the first match frame. Needs the Voyager's unit in
## the match (offline and practice have it here); online it is skipped.
static func _warm_channel(root: Node3D, data: ChampionData) -> void:
	var champ: Champion = null
	for u in Game.units:
		if u is Champion and is_instance_valid(u) and u.data == data and u.alive:
			champ = u
			break
	if champ == null:
		return
	var r := RecallFx.for_champion(champ)
	root.add_child(r)
	# A long base teleport already under way: RecallFx keeps it showing
	# without starting its sound.
	r.kind = "base"
	r._tele = "base"
	r._chan_time = 600.0
	r._chan_left = 600.0
	r._on = true
	r._fade = 1.0
	r._build()

## Lane minions of every kind for each team in play, the jungle monsters of
## this map's camps (built once here, so their first spawn reuses them), the
## wards and drops every team shares and a base teleport marker, all with their match materials.
static func _warm_npcs(root: Node3D) -> void:
	for team in Game.teams():
		var col := Game.team_color(team)
		for kind in ["melee", "caster", "cannon"]:
			# Every look later waves and super minions wear, so none is
			# put together in the middle of a fight.
			for look in NpcModels.CREEP_LOOKS.size():
				var creep := NpcModels.lane_creep(kind, col, look)
				creep.add_child(NpcLook.minion_ring(team, col))
				root.add_child(creep)
	var camps := {}
	var world = Game.world
	var spots: Array = world.find_children("*", "JungleCamp", true, false) if world is Node and is_instance_valid(world) else []
	for camp in spots:
		var id: String = camp.model_id if camp.model_id != "" else camp.kind_id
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
	match id:
		"geyser":
			GeyserFx._chips(root, 3, Vector3.ZERO)
		"gyre", "oort":
			VeilFx.raise(root, ["FFFFFF", "FFFFFF", "FFFFFF"], 1.0, 1.0, 1.0)
			if id == "oort":
				OrbitBelt.Oort.sheet(root, 1.0, 1.0, 1.0)
		"coupler":
			var chain := CouplerFx.LinkLines.new()
			chain.process_mode = Node.PROCESS_MODE_DISABLED
			root.add_child(chain)
			chain._entry(0)
		"hawser":
			var swirl := HawserFx.Swirl.new()
			swirl.process_mode = Node.PROCESS_MODE_DISABLED
			root.add_child(swirl)
		"epoch":
			EpochFx.bell(root, Vector3.ZERO)
		"null":
			NullFx.land(root, rec, 2, 2, true, 1.0)
		"truss":
			TrussFx.dress_build(root, "turret")
			root.add_child(TrussModel.pylon(Color.WHITE))
			root.add_child(TrussModel.tripwire(Color.WHITE))
			root.add_child(TrussModel.wall_panel(Color.WHITE, rec.color, rec.accent))
		"bivouac":
			BivouacFx._foam_blob(root, Vector3.ZERO, 0.3)
		"zerus":
			ZerusFx.shatter(root, Vector3.ZERO, rec, 3)

static func _warm_recipe(root: Node3D, recipe: Dictionary, seen: Dictionary) -> void:
	# Runtime sprite textures are generated on first use and cached by AbilityFx.
	for accent in [false, true]:
		var motif := AbilityFx.motif_spec(recipe, "burst", 1.0, accent)
		AbilityFx.tex(motif.tex)
	# A Voyager kit draws its casts and grounds itself (visuals/fx_kits/).
	var kit := FxKit.for_rec(recipe)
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
		"rooted": a.root_duration > 0, "airborne": a.knockup or a.geyser_knockup > 0 or a.geyser_landing_knockup > 0,
		"revealed": a.reveal_duration > 0, "wounds": a.heal_cut_pct > 0, "steam_mantle": a.kind == "steam_mantle", "taunted": a.taunt_duration > 0,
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
	if mix.get("grow", false):
		m.grow = true
		m.grow_amount = 0.01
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


## A welcome may replace a lobby request before its resource is ready.
## One screen follows the latest destination; each requested resource is
## collected once, even when the host cancels or exits during the read.
static func change(host: Node, path: String, caption: String, failed: Callable) -> void:
	if not is_instance_valid(host) or not host.is_inside_tree():
		return
	var screen: MatchLoading = host.get_meta("scene_loading", null) if host.has_meta("scene_loading") else null
	if is_instance_valid(screen):
		screen.title.text = caption
		screen.target = path
		screen.on_failure = failed
		return
	screen = MatchLoading.new()
	host.set_meta("scene_loading", screen)
	host.add_child(screen)
	screen.target = path
	screen.on_failure = failed
	screen.title.text = caption
	screen.stage.text = "Loading Scene"
	var tree := host.get_tree()
	await tree.process_frame
	while is_instance_valid(screen) and screen.live():
		var requested := screen.target
		var packed: PackedScene = null
		if ResourceLoader.exists(requested, "PackedScene") and ResourceLoader.load_threaded_request(requested, "PackedScene") == OK:
			var progress := []
			while ResourceLoader.load_threaded_get_status(requested, progress) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				if is_instance_valid(screen) and screen.live() and not progress.is_empty():
					screen.bar.value = float(progress[0]) * 100.0
				await tree.process_frame
			var status := ResourceLoader.load_threaded_get_status(requested)
			packed = ResourceLoader.load_threaded_get(requested) as PackedScene
			if packed == null:
				# A threaded load now and then fails on a busy machine (seen in CI:
				# replay_smoke's replay never opened). Load it on this thread
				# instead of giving up.
				push_warning("MatchLoading: threaded load of %s failed (status %d); loading it directly" % [requested, status])
				packed = ResourceLoader.load(requested, "PackedScene") as PackedScene
		if not is_instance_valid(screen) or not screen.live():
			return
		if requested != screen.target:
			continue
		var failure := screen.on_failure
		var destination := screen.title.text
		screen.bar.value = 100
		cancel(host)
		if packed == null or tree.change_scene_to_packed(packed) != OK:
			if failure.is_valid():
				failure.call("Could Not Open " + destination + ".")
		return

## Leaves the match without freezing: the outgoing match is disabled, cut
## off from every signal outside it, and the next scene opens at once (so it
## binds the connection before more server messages arrive); the old match is
## then freed leaf-first a few milliseconds per frame behind this overlay.
static func leave_match(tree: SceneTree, packed: PackedScene) -> void:
	var screen := tree.root.get_node_or_null("MatchExit") as MatchLoading
	if screen != null and not screen.is_queued_for_deletion() and screen._retired == null:
		screen._destination = packed
		return
	screen = MatchLoading.new()
	screen.name = "MatchExit"
	screen._destination = packed
	tree.root.add_child(screen)
	screen.title.text = "Leaving Match"
	screen.stage.text = "Closing Match"
	screen._retire.call_deferred(tree.current_scene)


func _retire(scene: Node) -> void:
	var tree := get_tree()
	await tree.process_frame
	await tree.process_frame
	if scene != tree.current_scene or not is_instance_valid(scene):
		queue_free()
		return
	# Keep the match attached. Removing its root here would synchronously
	# deliver EXIT_TREE to every descendant in the handoff frame.
	scene.process_mode = Node.PROCESS_MODE_DISABLED
	if scene.has_method("retire_match_state"):
		scene.retire_match_state()
	_cut_outside_signals(scene)
	scene.name = "RetiredMatch"
	tree.current_scene = null
	if Game.world == scene:
		Game.clear_world_references()
	_drop_from_registries(scene)
	_retired = scene
	# Hand the name over so a later leave_match starts its own exit.
	name = "MatchExitFreeing"
	tree.change_scene_to_packed(_destination)
	# The next scene is live (and may have its own loading screen): stop
	# covering it and taking its input while the old match frees.
	hide()
	remove_from_group("match_loading")
	set_process(false)
	set_process_input(false)
	set_process_unhandled_input(false)
	while is_instance_valid(_retired):
		await tree.process_frame
		# This overlay may have left the tree (its _exit_tree queues the
		# match for freeing) while this frame was awaited.
		if cancelled or not is_instance_valid(_retired):
			break
		var node := _retired
		var deadline := Time.get_ticks_usec() + 4500
		while Time.get_ticks_usec() < deadline:
			if not is_instance_valid(node):
				break
			if node.get_child_count() > 0:
				node = node.get_child(-1)
				continue
			var parent := node.get_parent()
			var finished := node == _retired
			node.free()
			if finished:
				_retired = null
				break
			node = parent
	queue_free()


## Disconnects every signal from outside `scene` (the connection, autoloads,
## timers) into nodes or lambdas inside it, so nothing calls into a node the
## sliced teardown already freed.
static func _cut_outside_signals(scene: Node) -> void:
	var stack: Array[Node] = [scene]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n.get_child_count(true) > 0:
			stack.append_array(n.get_children(true))
		_quiet_match_node(n)
		# Native-only render nodes have no script methods or lambdas to cut.
		if n.get_script() == null:
			continue
		for c in n.get_incoming_connections():
			var sig: Signal = c.signal
			var source := sig.get_object()
			# Keep native engine hookups, including Control layout notifications.
			if source == null or not _script_callable(c.callable):
				continue
			if source is Node and (source == scene or scene.is_ancestor_of(source)):
				continue
			if sig.is_connected(c.callable):
				sig.disconnect(c.callable)


## Disabled collision objects leave the physics space. Explicit process modes
## (pause menus, loading overlays) must also inherit the disabled match.
static func _quiet_match_node(n: Node) -> void:
	if n.process_mode != Node.PROCESS_MODE_INHERIT and n.process_mode != Node.PROCESS_MODE_DISABLED:
		n.process_mode = Node.PROCESS_MODE_DISABLED
	if n is Hud:
		n.retire_mouse()
	if n is MatchLoading:
		n.cancelled = true
	if n is CanvasLayer:
		n.hide()
	elif n is Node3D and (n.top_level or not n.get_parent() is Node3D):
		n.hide()
	elif n is CanvasItem and (n.top_level or not n.get_parent() is CanvasItem):
		n.hide()
	if n is WorldEnvironment:
		# Hand the World3D's environment to the next scene right away.
		(n as WorldEnvironment).environment = null
	if n is Camera3D and n.current:
		n.clear_current(false)
	elif n is AudioStreamPlayer or n is AudioStreamPlayer2D or n is AudioStreamPlayer3D:
		n.stop()
	for group in n.get_groups():
		if not String(group).begins_with("_"):
			n.remove_from_group(group)


## Match-scoped static registries normally empty themselves in each node's
## _exit_tree. The retired match stays in the tree while it frees, so drop
## its nodes now, before the next scene can read them.
static func _drop_from_registries(scene: Node) -> void:
	var inside := func(v: Variant) -> bool:
		return v is Node and is_instance_valid(v) and (v == scene or scene.is_ancestor_of(v))
	var had_barriers := Construct.barriers.size()
	for list: Array in [Construct.barriers, VisionDome.concealing, ShelterDome.active, LineHazard.live, Skillshot.live,
			TrailZone.trails, AllyStorm.storms, Mirror.all, OrbitBelt.belts, PlanetOrbiter.all, TrussBuild.active]:
		for i in range(list.size() - 1, -1, -1):
			if inside.call(list[i]) or not is_instance_valid(list[i]):
				list.remove_at(i)
	if Construct.barriers.size() != had_barriers and Game != null:
		Game.invalidate_walk_obstacles()
	for key in Pickup.live.keys():
		if inside.call(Pickup.live[key]):
			Pickup.live.erase(key)


static var _script_methods := {}

## Script methods, lambdas and binds of them; never the engine's own
## hookups (native methods, which the engine undoes when nodes leave).
static func _script_callable(callable: Callable) -> bool:
	var target := callable.get_object()
	if target == null:
		return false
	var method := String(callable.get_method())
	# Engine hookups show up as "Class::method" (C++ method pointers).
	if method.contains("::") or ClassDB.class_has_method(target.get_class(), method):
		return false
	if callable.is_custom():
		return true
	var script = target.get_script()
	if not script is Script:
		return false
	var methods: Dictionary = _script_methods.get(script, {})
	if methods.is_empty():
		for m in (script as Script).get_script_method_list():
			methods[m.name] = true
		_script_methods[script] = methods
	return methods.has(method)


static func cancel(host: Node) -> void:
	if not host.has_meta("scene_loading"):
		return
	var screen: MatchLoading = host.get_meta("scene_loading")
	host.remove_meta("scene_loading")
	if is_instance_valid(screen):
		screen.cancelled = true
		screen.hide()
		screen.queue_free()
