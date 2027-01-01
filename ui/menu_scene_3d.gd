class_name MenuScene3D
extends Control
## The main menu's live 3D background: a ship. In the gate room your most
## played Voyager, in the skin you wear on it, stands on a lit pedestal in front
## of a Relay Gate (show_voyager), on a hex deck that fades into a nebula, with
## two more Voyagers on smaller pedestals behind it, Salvage drones circling the
## gate and dust drifting through the light. Without an account a featured
## Voyager stands there instead, and every HERO_SECONDS it beams out and the next
## one beams in. The first is the Voyager you played last this session, else a
## random one.
##
## Each room has one view (SHOTS). `go_to` flies the camera from wherever it is
## to another room's view: closer to the gate for Play, and through a door frame
## into the crew hall for the Collection or the show room for the Shop
## (ui/menu_ship.gd). `near` tells the menu when to bring in the screen. Settings
## > Video > Menu Camera Movement turns the flights off. At rest the camera
## drifts slowly and leans a little toward the mouse.
##
## The scene renders in the menu's own viewport (no extra render target), uses
## one shadowed light (off when Settings > Video > Shadow Quality is Off) and
## no screen-space effects, so it stays cheap. It starts behind a dark veil
## and fades in once its first frames have drawn (_reveal). The deck, the light column and
## the dust cast no shadows (nothing under them would show one), the two back
## Voyagers and the drones drop to
## lighter mesh detail sooner (FAR_LOD_BIAS), and the sky computes its haze
## at half resolution with the stars drawn sharp on top. The menu hides the
## scene while an opaque screen (Collection, Shop, Patch Notes) covers it. Settings > Video > Menu
## Background can swap it for the older fight clips (ui/menu_key_art.gd).
## Presentation only: nothing here touches a match. None of it moves a button
## or a label.

## The camera is close enough to `room` for its screen to come in.
signal near(room: StringName)
## Another Voyager stands on the pedestal.
signal hero_changed

const MAIN := &"main"
const PLAY := &"play"
const HALL := &"hall"
const SHOW := &"show"
## Each room's view: where the camera is, the point it aims at, where that
## point sits on screen (-1 to 1 each way) and the field of view.
const SHOTS := {
	MAIN: [Vector3(0.3, 2.0, 5.7), Vector3(0, 1.9, 0), Vector2(0.0, 0.0), 36.0],
	PLAY: [Vector3(-2.2, 3.3, -1.3), Vector3(0.4, 4.4, -8.5), Vector2(0.0, 0.02), 54.0],
	HALL: [Vector3(-23.8, 2.2, 6.9), Vector3(-24, 1.65, 0), Vector2(0.56, -0.02), 34.0],
	SHOW: [Vector3(23.8, 2.1, 7.2), Vector3(24, 1.75, 0), Vector2(0.30, 0.16), 36.0],
}
## Seconds a flight takes, inside the gate room and to another one.
const FLIGHT_SHORT := 0.9
const FLIGHT_FAR := 1.15
## How much of a flight is done when `near` fires.
const NEAR := 0.6
## Building a Voyager takes a few frames' time, so the ship's other Voyagers come
## while the veil still hides the world, for this long (ms) at most. Any left
## then come one at a time once the menu has been up CREW_AFTER seconds.
const CREW_VEILED_MS := 700
const CREW_AFTER := 0.5
const CREW_EVERY := 0.25
## Seconds each featured Voyager stays before the next beams in.
const HERO_SECONDS := 14.0
## Seconds the beam-out and beam-in each take.
const BEAM_TIME := 0.35
## Seconds between the featured Voyager's idle flourishes.
const FLOURISH_EVERY := 5.0
const DATA_DIR := "res://data/"
## Where the featured Voyager stands; the gate and the other two stand behind.
const HERO_POS := Vector3(0, 0, 0)
const FLANK_POS := [Vector3(-4.6, 0, -4.2), Vector3(5.0, 0, -4.0)]
const GATE_POS := Vector3(0.4, 0, -8.5)
const GATE_SCALE := 1.35
## Mesh detail bias for the small far models (the two back Voyagers and the
## drones): lower switches to lighter levels of detail sooner. The same
## setting the sculpted minions use in a match (NpcSculpt.LOD_BIAS).
const FAR_LOD_BIAS := 0.35
## Audio.play_loop slot for the gate's hum (tools/sfx_gen/world.py), which
## plays while the scene shows; each swap plays "world/menu_swap".
const HUM_SLOT := "menu_gate_hum"
## Frames the 3D world draws under the veil before it fades in, and the
## fade's length in seconds.
const REVEAL_FRAMES := 2
const REVEAL_FADE := 0.45

## Without a picture there is nothing to fly through or fade, so headless runs
## open every screen at once. A test can set it to see the flights anyway.
static var drawn := DisplayServer.get_name() != "headless"

## The room the camera is in, or on its way to.
var room := MAIN
var _world := Node3D.new()
var _cam := Camera3D.new()
var _sun: DirectionalLight3D
var _spot: SpotLight3D
var _hero_pivot := Node3D.new()
var _hero: ChampionModel = null
var _hero_data: ChampionData = null
var _hero_plinth: Node3D
var _hero_mats: Array[StandardMaterial3D] = []
var _beam_mat: ShaderMaterial
var _flanks: Array[ChampionModel] = []
var _drones: Array[Node3D] = []
var _paths: PackedStringArray = []
var _order: Array[int] = []
var _next := 0
var _hero_left := HERO_SECONDS
var _flourish := FLOURISH_EVERY * 0.5
var _flourish_count := 0
var _beam_t := -1.0
var _swapped := false
var _time := 0.0
var _look := Vector2.ZERO
## The skin the Voyager in front wears ("" for the default look).
var _hero_skin := ""
## The Voyager and skin show_voyager asked for; null while they take turns.
var _pinned: ChampionData = null
var _pinned_skin := ""
## The view the camera left, and how far its flight to `room` is (1: there).
var _from: Array = SHOTS[MAIN]
var _flight := 1.0
var _flight_time := FLIGHT_SHORT
var _told_near := true
var _ship := MenuShip.new()
var _crew_in := CREW_AFTER
var _crew_called := false
var _revealed := false
## The veil is fading or gone.
var _settled := false
## Covers the 3D world until its first frames have drawn (_reveal).
var _veil := ColorRect.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paths = _voyager_paths()
	_order.assign(range(_paths.size()))
	_order.shuffle()
	add_child(_world)
	_build_world()
	_veil.name = "Veil"
	_veil.color = DarkRelay.VOID
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_veil)
	_add_shade()
	var first: ChampionData = Game.picked_champion
	if first == null or not ResourceLoader.exists(MODEL_DIR + first.resource_path.get_file().get_basename() + ".gd"):
		first = _next_voyager()
	if _pinned != null:
		_set_hero(_pinned, _pinned_skin)
	else:
		_set_hero(first)
	for i in FLANK_POS.size():
		_add_flank(i)
	# The menu can add this while hidden (behind the Voyager browser), when
	# visibility_changed won't fire, so start from the current state.
	_sync_world()
	visibility_changed.connect(_sync_world)
	_reveal()


## Draws the 3D world only while the scene is shown and revealed. With its
## camera off too, the viewport skips 3D entirely (no sky, glow or fog pass).
func _sync_world() -> void:
	var on := _revealed and is_visible_in_tree()
	_world.visible = on
	# The gate's low hum plays while the scene shows (Audio.play_loop).
	if on:
		Audio.play_loop(HUM_SLOT, "world/menu_gate_hum", "UI", 1.2, self)
	else:
		Audio.stop_loop(HUM_SLOT, 0.4, self)
	if _cam.is_inside_tree():
		# clear_current(false): don't hand the viewport to another camera
		# (a match still tearing down after Leave Match keeps its rig).
		if on:
			_cam.make_current()
		else:
			_cam.clear_current(false)


## The menu's 2D buttons draw first, over the dark veil. One frame later the
## 3D world starts drawing (its first frame compiles the scene's shaders,
## which can take a moment on a cold shader cache), and once it has drawn
## the veil fades away, so the menu never sits on a blank window.
func _reveal() -> void:
	await get_tree().process_frame
	if not is_inside_tree():
		return
	_revealed = true
	_sync_world()
	for i in REVEAL_FRAMES:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	var start := Time.get_ticks_msec()
	while flies() and Time.get_ticks_msec() - start < CREW_VEILED_MS and _next_of_crew():
		await get_tree().process_frame
		if not is_inside_tree():
			return
	_settled = true
	var tw := create_tween()
	tw.tween_property(_veil, "color:a", 0.0, REVEAL_FADE)
	tw.tween_callback(_veil.hide)


func _exit_tree() -> void:
	Audio.stop_loop(HUM_SLOT, 0.4, self)
	if Display.shadows_enabled_changed.is_connected(_sun.set_shadow):
		Display.shadows_enabled_changed.disconnect(_sun.set_shadow)


## res:// paths of every Voyager data file (exported builds list ".remap").
static func _voyager_paths() -> PackedStringArray:
	var out := PackedStringArray()
	var dir := DirAccess.open(DATA_DIR)
	if dir == null:
		return out
	for f in dir.get_files():
		var file := f.trim_suffix(".remap")
		if file.ends_with(".tres") and ResourceLoader.exists(MODEL_DIR + file.get_basename() + ".gd"):
			out.append(DATA_DIR + file)
	return out

const MODEL_DIR := "res://entities/models/"


## The next Voyager in the shuffled order that isn't on stage already.
func _next_voyager() -> ChampionData:
	for tries in _order.size():
		var path := _paths[_order[_next % _order.size()]]
		_next += 1
		var d = load(path)
		if d is ChampionData and d != _hero_data and d != _pinned and not _on_flank(d):
			return d
	return null


func _on_flank(d: ChampionData) -> bool:
	for m in _flanks:
		if m != null and m.has_meta("voyager") and m.get_meta("voyager") == d.resource_path:
			return true
	return false


func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = Shader.new()
	sky_mat.shader.code = SKY_SHADER
	sky_mat.set_shader_parameter("base", DarkRelay.VOID)
	sky_mat.set_shader_parameter("haze", DarkRelay.NEBULA)
	sky_mat.set_shader_parameter("haze2", DarkRelay.UI_LINE)
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = DarkRelay.LIGHT_AMBIENT
	env.ambient_light_energy = 0.5
	# Metal and visors mirror a studio (the sky's cube pass), not the nebula.
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY if VoyagerFinish.is_on() else Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.85
	env.glow_strength = 1.0
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.fog_enabled = true
	env.fog_light_color = DarkRelay.VOID.lerp(DarkRelay.NEBULA, 0.25)
	env.fog_density = 0.018
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	_world.add_child(we)

	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-42, -28, 0)
	_sun.light_color = Color(0.8, 0.85, 1.0)
	_sun.light_energy = 0.85
	_sun.shadow_enabled = Display.shadow_quality != 0
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.directional_shadow_max_distance = 30.0
	_world.add_child(_sun)
	if not Display.shadows_enabled_changed.is_connected(_sun.set_shadow):
		Display.shadows_enabled_changed.connect(_sun.set_shadow)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-16, 160, 0)
	rim.light_color = DarkRelay.NEBULA.lightened(0.35)
	rim.light_energy = 1.0
	_world.add_child(rim)
	# A spotlight straight down on the featured Voyager, in its class color.
	_spot = SpotLight3D.new()
	_spot.position = HERO_POS + Vector3(0, 7.0, 1.2)
	_spot.rotation_degrees = Vector3(-80, 0, 0)
	_spot.spot_angle = 20.0
	_spot.spot_range = 12.0
	_spot.light_energy = 5.0
	_world.add_child(_spot)
	var gate_light := OmniLight3D.new()
	gate_light.position = GATE_POS + Vector3(0, 3.1 * GATE_SCALE, 0.8)
	gate_light.light_color = DarkRelay.MANA
	gate_light.light_energy = 2.2
	gate_light.omni_range = 10.0
	_world.add_child(gate_light)

	var deck := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(160, 80)
	deck.mesh = plane
	var deck_mat := ShaderMaterial.new()
	deck_mat.shader = Shader.new()
	deck_mat.shader.code = DECK_SHADER
	deck_mat.set_shader_parameter("plate", DarkRelay.HULL)
	deck_mat.set_shader_parameter("seam", DarkRelay.UI_LINE)
	deck_mat.set_shader_parameter("center", Vector2(HERO_POS.x, HERO_POS.z))
	deck_mat.set_shader_parameter("hall", Vector2(MenuShip.HALL.x, MenuShip.HALL.z))
	deck_mat.set_shader_parameter("show_room", Vector2(MenuShip.SHOW.x, MenuShip.SHOW.z))
	deck.material_override = deck_mat
	deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world.add_child(deck)

	_world.add_child(_ship)
	var gate := NpcModels.relay_gate()
	gate.position = GATE_POS
	gate.scale = Vector3.ONE * GATE_SCALE
	_world.add_child(gate)
	for i in 2:
		var drone := NpcModels.salvage_drone(i == 1)
		drone.scale = Vector3.ONE * 0.55
		set_lod_bias(drone, FAR_LOD_BIAS)
		_world.add_child(drone)
		_drones.append(drone)

	_hero_plinth = VoyagerPedestal.build_plinth(DarkRelay.UI_LINE, 1.05, _hero_mats)
	_hero_plinth.position = HERO_POS
	_world.add_child(_hero_plinth)
	var beam := VoyagerPedestal.light_column(1.1, 6.0)
	beam.position += HERO_POS
	beam.position.y += 0.1
	_beam_mat = beam.material_override
	_beam_mat.set_shader_parameter("strength", 0.16)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world.add_child(beam)
	_hero_pivot.position = HERO_POS + Vector3(0, 0.42, 0)
	_world.add_child(_hero_pivot)
	_world.add_child(_dust())

	_cam.near = 0.2
	_cam.far = 120.0
	_world.add_child(_cam)
	# _sync_world makes it current once the scene is revealed and shown.


func _add_flank(i: int) -> void:
	var d := _next_voyager()
	if d == null:
		return
	var plinth := VoyagerPedestal.build_plinth(DarkRelay.NEBULA.lightened(0.15), 0.85)
	plinth.position = FLANK_POS[i]
	_world.add_child(plinth)
	var m := ChampionModel.create(d, Game.team_color(i))
	if m == null:
		return
	m.set_meta("voyager", d.resource_path)
	m.position = FLANK_POS[i] + Vector3(0, 0.34, 0)
	# Turned a little toward the featured Voyager.
	m.rotation_degrees.y = 28.0 if i == 0 else -32.0
	VoyagerFinish.close_up(m)
	set_lod_bias(m, FAR_LOD_BIAS)
	_world.add_child(m)
	m.update_state(0.0, 0.0, 1.0, false, false)
	_flanks.append(m)


## Drifting dust in the light: a few hundred tiny additive specks.
func _dust() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.amount = 160
	p.lifetime = 10.0
	p.preprocess = 10.0
	p.visibility_aabb = AABB(Vector3(-12, -1, -12), Vector3(24, 10, 24))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(9, 3, 6)
	pm.gravity = Vector3(0, 0.03, 0)
	pm.direction = Vector3(0.3, 1, 0)
	pm.spread = 60.0
	pm.initial_velocity_min = 0.05
	pm.initial_velocity_max = 0.2
	pm.scale_min = 0.5
	pm.scale_max = 1.4
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 0.8, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	pm.color_ramp = ramp
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.035, 0.035)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(DarkRelay.MANA, 0.7)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	quad.material = m
	p.draw_pass_1 = quad
	p.position = HERO_POS + Vector3(0, 3, -1)
	return p


## Puts `d` on the featured pedestal, lit in its class color.
func _set_hero(d: ChampionData, skin := "") -> void:
	if _hero != null:
		_hero.queue_free()
		_hero = null
	_hero_data = d
	_hero_skin = skin
	hero_changed.emit()
	if d == null:
		return
	_hero = ChampionModel.create(d, Game.team_color(Game.TEAM_BLUE), skin)
	if _hero == null:
		return
	VoyagerFinish.close_up(_hero)
	_hero_pivot.add_child(_hero)
	_hero.rotation_degrees.y = -14.0
	_hero.update_state(0.0, 0.0, 1.0, false, false)
	var accent := VoyagerSelectLayout.class_color(d)
	for m in _hero_mats:
		m.albedo_color = accent
		m.emission = accent
	_beam_mat.set_shader_parameter("tint", accent)
	_spot.light_color = accent.lerp(DarkRelay.SIGNAL, 0.55)
	_flourish = 1.2
	_flourish_count = 0


## Sets the mesh detail bias on every mesh and particle node under `root`.
static func set_lod_bias(root: Node, bias: float) -> void:
	for g in root.find_children("*", "GeometryInstance3D", true, false):
		g.lod_bias = bias
	if root is GeometryInstance3D:
		root.lod_bias = bias


## Keeps `d` in skin `skin` on the pedestal. null lets Voyagers take turns.
func show_voyager(d: ChampionData, skin := "") -> void:
	_pinned = d
	_pinned_skin = skin
	if d == null or not is_node_ready() or d == _hero_data and skin == _hero_skin:
		return
	if _revealed and is_visible_in_tree():
		if _beam_t < 0.0 or _swapped:
			next_hero()
	else:
		_set_hero(d, skin)


## The Voyager on the pedestal.
func hero() -> ChampionData:
	return _hero_data


func hero_skin() -> String:
	return _hero_skin


## Beams the Voyager out and the next one in right away.
func next_hero() -> void:
	_hero_left = HERO_SECONDS
	_beam_t = 0.0
	_swapped = false
	if _revealed and is_visible_in_tree():
		Audio.play_ui("world/menu_swap")


## A soft shade along the bottom edge so the caption reads.
func _add_shade() -> void:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(DarkRelay.VOID, 0.0), Color(DarkRelay.VOID, 0.7)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 1
	gt.height = 64
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	var t := TextureRect.new()
	t.texture = gt
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	t.offset_top = -120
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(t)


## Whether the camera flies between rooms.
static func flies() -> bool:
	return Display.menu_camera and drawn


## Flies the camera to `to`, or puts it there `at_once`.
func go_to(to: StringName, at_once := false) -> void:
	if to == room and not at_once:
		return
	_from = _view()
	var far: bool = absf(_from[0].x - SHOTS[to][0].x) > MenuShip.DOOR_X
	room = to
	_flight_time = FLIGHT_FAR if far else FLIGHT_SHORT
	_flight = 1.0 if at_once else 0.0
	_told_near = at_once


func flying() -> bool:
	return _flight < 1.0


## Where the camera is now, without its drift: a SHOTS entry, or a point
## between two on the way.
func _view() -> Array:
	var to: Array = SHOTS[room]
	if _flight >= 1.0:
		return to
	var k := _flight * _flight * _flight * (_flight * (_flight * 6.0 - 15.0) + 10.0)
	var mid := sin(k * PI)
	var pos: Vector3 = _from[0].lerp(to[0], k)
	var aim: Vector3 = _from[1].lerp(to[1], k)
	var across: float = to[0].x - _from[0].x
	var far := absf(across) > MenuShip.DOOR_X
	if far:
		# From the gate it swings out to reach the door, and it looks ahead.
		pos.z += mid * (3.2 if _from[0].z < 0.0 or to[0].z < 0.0 else 0.5)
		aim += Vector3(signf(across) * 3.0, 0, 2.5) * mid
	return [pos, aim, _from[2].lerp(to[2], k), lerpf(_from[3], to[3], k) + mid * (10.0 if far else 6.0)]


func _move_camera(delta: float) -> void:
	if _flight < 1.0:
		# A slow frame must not skip half the flight.
		_flight = minf(1.0, _flight + minf(delta, 0.05) / _flight_time)
	if not _told_near and _flight >= NEAR:
		_told_near = true
		near.emit(room)
	var vp := get_viewport_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		return
	var view := _view()
	var drift := Vector3(sin(_time * 0.11) * 0.25 + _look.x * 0.45, sin(_time * 0.07) * 0.1 - _look.y * 0.2, cos(_time * 0.09) * 0.15)
	_cam.fov = view[3]
	_cam.position = view[0] + drift
	_cam.look_at(view[1])
	var half := tan(deg_to_rad(_cam.fov * 0.5))
	_cam.rotate_object_local(Vector3.UP, atan(view[2].x * half * vp.x / vp.y))
	_cam.rotate_object_local(Vector3.RIGHT, -atan(view[2].y * half))
	# Only the rooms the camera can see into are drawn.
	_ship.hall.visible = _cam.position.x < -MenuShip.DOOR_X * 0.5
	_ship.show_room.visible = _cam.position.x > MenuShip.DOOR_X * 0.5


## Brings in what is left of the crew, one at a time, while the camera rests.
func _call_crew(delta: float) -> void:
	_crew_in -= delta
	if _crew_in > 0.0 or _flight < 1.0 or not flies():
		return
	_crew_in = CREW_EVERY
	_next_of_crew()


## Builds the next Voyager of the other rooms. False when all of them stand.
func _next_of_crew() -> bool:
	if not _crew_called:
		_crew_called = true
		var crew := crew_of_player()
		while crew.size() <= MenuShip.CREW.size():
			var d := _next_voyager()
			if d == null:
				break
			if not crew.any(func(c: Array) -> bool: return c[0] == d):
				crew.append([d, ""])
		var offers := ShopOffer.featured(ShopOffer.week(Time.get_unix_time_from_system()), AccountProgress.current())
		_ship.invite(crew, [offers[0].voyager, offers[0].id] if not offers.is_empty() else [])
	return _ship.build_next()


## The Voyagers you play most, each as [Voyager, the skin you wear on it]. They
## are remembered, so the right ones come before the account service has answered.
func crew_of_player() -> Array:
	if not AccountSession.signed_in():
		return []
	if _paths.is_empty():
		_paths = _voyager_paths()
	var cfg := ConfigFile.new()
	cfg.load(MainMenu.FAVORITE_PATH)
	var known: Array = []
	var xp = AccountProgress.current().get("mastery", {}).get("xp", {})
	if xp is Dictionary and not xp.is_empty():
		var ids: Array = xp.keys()
		ids.sort_custom(func(a: String, b: String) -> bool: return xp[a] > xp[b])
		ids = ids.filter(func(id: String) -> bool: return DATA_DIR + id + ".tres" in _paths).slice(0, MenuShip.CREW.size() + 1)
		known = ids.map(func(id: String) -> Array: return [id, AccountProgress.worn_skin(load(DATA_DIR + id + ".tres"))])
		if cfg.get_value("crew", "account", "") != AccountSession.account_id() or cfg.get_value("crew", "voyagers", []) != known:
			cfg.set_value("crew", "account", AccountSession.account_id())
			cfg.set_value("crew", "voyagers", known)
			cfg.save(MainMenu.FAVORITE_PATH)
	elif cfg.get_value("crew", "account", "") == AccountSession.account_id():
		known = cfg.get_value("crew", "voyagers", []).filter(func(k: Array) -> bool: return DATA_DIR + k[0] + ".tres" in _paths)
	return known.map(func(k: Array) -> Array: return [load(DATA_DIR + k[0] + ".tres") as ChampionData, k[1]])


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	# The camera's small lean toward the mouse.
	var vp := get_viewport_rect().size
	var mouse := get_viewport().get_mouse_position()
	var want := Vector2.ZERO
	if vp.x > 0.0 and vp.y > 0.0:
		want = (mouse / vp - Vector2(0.5, 0.5)).clamp(Vector2(-0.5, -0.5), Vector2(0.5, 0.5))
	_look = _look.lerp(want, 1.0 - exp(-delta * 2.0))
	_move_camera(delta)
	if _settled:
		_call_crew(delta)
	_ship.animate(delta, _time)
	# Drones circle the gate at different heights.
	for i in _drones.size():
		var a := _time * (0.22 + i * 0.07) + i * PI
		var r := 5.0 + i * 1.2
		var p := GATE_POS + Vector3(cos(a) * r, 3.0 + i * 0.9 + sin(_time * 0.8 + i) * 0.3, sin(a) * r * 0.6)
		_drones[i].position = p
		_drones[i].rotation.y = -a + (PI * 0.5 if i == 0 else -PI * 0.5)
	for m in _flanks:
		m.update_state(delta, 0.0, 1.0, false, false)
	if _pinned == null:
		_hero_left -= delta
	if _hero_left <= 0.0 and _beam_t < 0.0:
		next_hero()
	_beam(delta)
	if _hero == null:
		return
	_hero.rotation_degrees.y = -14.0 + 10.0 * sin(_time * TAU / 11.0)
	_hero.update_state(delta, 0.0, 1.0, false, false)
	_flourish -= delta
	if _flourish <= 0.0:
		_flourish = FLOURISH_EVERY
		_flourish_count += 1
		if _flourish_count % 2 == 1:
			_hero.on_cast("")
		else:
			_hero.on_attack()


## The swap: the featured Voyager shrinks into the light column, which flares,
## and the next one grows back out of it.
func _beam(delta: float) -> void:
	if _beam_t < 0.0:
		return
	_beam_t += delta / BEAM_TIME
	var flare := 0.0
	if _beam_t < 1.0:
		var k := _beam_t * _beam_t
		_hero_pivot.scale = Vector3(1.0 - k * 0.9, 1.0 + k * 0.6, 1.0 - k * 0.9)
		flare = _beam_t
	elif _beam_t < 2.0:
		if not _swapped:
			_swapped = true
			if _pinned != null:
				_set_hero(_pinned, _pinned_skin)
			else:
				_set_hero(_next_voyager())
		var k := _beam_t - 1.0
		var e := 1.0 - pow(1.0 - k, 3.0)
		_hero_pivot.scale = Vector3(0.1 + e * 0.9, 1.6 - e * 0.6, 0.1 + e * 0.9)
		flare = 1.0 - k
	else:
		_hero_pivot.scale = Vector3.ONE
		_swapped = false
		_beam_t = -1.0
		if _hero != null:
			_hero.on_cast("")
	_beam_mat.set_shader_parameter("strength", 0.16 + flare * 0.9)


const SKY_SHADER := """
shader_type sky;
// The haze is soft, so it renders at half resolution; the stars are drawn
// sharp on top in the full-resolution pass.
render_mode use_half_res_pass;
uniform vec4 base : source_color;
uniform vec4 haze : source_color;
uniform vec4 haze2 : source_color;
""" + VoyagerFinish.STUDIO + """
float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float fbm(vec3 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * noise(p);
		p *= 2.02;
		a *= 0.5;
	}
	return v;
}
void sky() {
	vec3 d = normalize(EYEDIR);
	vec3 col;
	float n;
	if (AT_CUBEMAP_PASS) {
		COLOR = studio(d);
	} else {
	if (AT_HALF_RES_PASS) {
		n = fbm(d * 2.2 + vec3(3.1, 0.0, 1.7));
		float n2 = fbm(d * 4.5 + vec3(9.0, 2.0, 5.0));
		// Haze sits low along the horizon band and thins out overhead.
		float band = 1.0 - smoothstep(0.0, 0.75, abs(d.y - 0.12));
		col = base.rgb * 0.9;
		col = mix(col, haze.rgb * 0.55, smoothstep(0.42, 0.8, n) * band * 0.85);
		col += haze2.rgb * pow(smoothstep(0.5, 0.85, n2), 2.0) * band * 0.22;
	} else {
		col = HALF_RES_COLOR.rgb;
		n = HALF_RES_COLOR.a;
	}
	if (AT_HALF_RES_PASS) {
		// The haze density rides along in alpha so the stars can dim behind it.
		COLOR = col;
		ALPHA = n;
	} else {
		// Stars: one chance per cell on the sphere, dimmer behind the haze.
		vec3 cell = floor(d * 260.0);
		float s = hash(cell);
		float star = step(0.9965, s) * (0.4 + 0.6 * hash(cell + 7.0));
		col += vec3(0.85, 0.9, 1.0) * star * (1.0 - smoothstep(0.5, 0.8, n) * 0.6);
		COLOR = col;
	}
	}
}
"""


const DECK_SHADER := """
shader_type spatial;
render_mode cull_back;
uniform vec4 plate : source_color;
uniform vec4 seam : source_color;
uniform vec2 center = vec2(0.0);
uniform vec2 hall = vec2(-24.0, 0.0);
uniform vec2 show_room = vec2(24.0, 0.0);
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
float h21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
void fragment() {
	// Hex plating, 1.6 m across.
	vec2 p = (wp.xz - center) / 1.6;
	const vec2 s = vec2(1.0, 1.7320508);
	vec4 hc = floor(vec4(p, p - vec2(0.5, 1.0)) / s.xyxy) + 0.5;
	vec4 h = vec4(p - hc.xy * s, p - (hc.zw + 0.5) * s);
	vec4 g = dot(h.xy, h.xy) < dot(h.zw, h.zw) ? vec4(h.xy, hc.xy) : vec4(h.zw, hc.zw + 0.5);
	vec2 a = abs(g.xy);
	float edge = 0.5 - max(dot(a, s * 0.5), a.x);
	float w = fwidth(edge) * 1.5;
	float line = 1.0 - smoothstep(0.012, 0.012 + w, edge);
	// One pool of deck light per room.
	float r = min(length(wp.xz - center), min(length(wp.xz - hall), length(wp.xz - show_room)));
	float fade = 1.0 - smoothstep(5.0, 24.0, r);
	float cell = h21(g.zw);
	// A slow signal ring that rolls out from the pedestal every few seconds.
	float wave = exp(-pow((r - mod(TIME * 2.4, 26.0)) * 0.9, 2.0));
	ALBEDO = plate.rgb * (0.55 + 0.35 * cell) * fade;
	// Matte enough that the back light doesn't wash the far deck out.
	METALLIC = 0.25;
	ROUGHNESS = 0.85;
	SPECULAR = 0.15;
	float glow = line * (0.18 + 0.9 * wave) * (1.0 - smoothstep(3.0, 18.0, r));
	EMISSION = seam.rgb * glow;
}
"""
