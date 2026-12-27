class_name VisionDome
extends Node3D
## A dome of light that changes who can see what, `radius` wide, for
## `duration` seconds. Shared so later Voyagers can reuse it. Two modes
## (AbilityData flags), which can be combined:
##   blind   (Albedo's White Out): enemies inside can't see out of it. Each
##           tick their sight is capped to the part of the dome around them
##           (Unit.apply_sight_cap, so it reaches online clients like any
##           sight cap). They take the ability's damage once when it goes up
##           and are slowed while inside.
##   conceal (Mirage's Oasis): allies of the caster inside are hidden from
##           enemies outside it (Vision asks conceal() every rebuild), and
##           allied Voyagers inside heal the ability's damage per second.
## Online clients draw it with visual_only from a "dome" effect message; only
## the server runs the logic.

const TICK := 0.25
## Least sight an enemy inside a White Out keeps, so it can still fight.
const MIN_SIGHT := 1.5

## Every live dome that hides allies (not visual copies), for Vision.
static var concealing: Array = []

var caster = null
var team := 0
var ability: AbilityData = null
var radius := 6.0
var duration := 4.0
var blind := false
var conceal := false
## blind: the hit when it goes up. conceal: heal per second.
var amount := 0.0
var fx_style := ""
var visual_only := false
var _time := 0.0
var _next_tick := 0.0
var _root: Node3D
var _shell: MeshInstance3D
var _shell_mat: StandardMaterial3D
var _col := Color.WHITE
var _accent := Color.WHITE


func _ready() -> void:
	if fx_style == "" and caster != null and is_instance_valid(caster) and ability != null:
		fx_style = FxCatalog.key_for(caster, ability)
	# A spectator works out team vision on its own client (core/vision.gd),
	# so its visual copy of an Oasis has to hide units there too.
	if conceal:
		concealing.append(self)
	_build_visual()
	if not visual_only and blind:
		_burst.call_deferred()


func _exit_tree() -> void:
	concealing.erase(self)


func _process(delta: float) -> void:
	_time += delta
	_animate()
	if not visual_only:
		while _time >= _next_tick and _time < duration:
			_next_tick += TICK
			_tick()
	if _time >= duration:
		queue_free()


## Seconds left (an online client joining partway).
func time_left() -> float:
	return maxf(0.0, duration - _time)


func contains(p: Vector3, extra := 0.0) -> bool:
	return not AirlockKit.separated(global_position, p) and Game.flat_dist(p, global_position) <= radius + extra


# ------------------------------------------------------------ logic

## White Out going up: the flash hits every enemy inside.
func _burst() -> void:
	if is_inside_tree():
		AirlockKit.at_origin(global_position, _burst_from_center)


func _burst_from_center() -> void:
	if not is_inside_tree() or ability == null or amount <= 0.0:
		return
	var src = caster if (caster != null and is_instance_valid(caster)) else null
	if src == null:
		return
	var flash: AbilityData = ability.duplicate()
	flash.slow_pct = 0.0
	for e in Game.enemies_of(team):
		if not is_instance_valid(e) or not e.alive or e.is_structure or e.is_ward or not e.targetable:
			continue
		if contains(e.global_position, e.radius):
			AbilityRunner.hit(src, e, amount, flash)


func _tick() -> void:
	AirlockKit.at_origin(global_position, _tick_from_center)


func _tick_from_center() -> void:
	var src = caster if (caster != null and is_instance_valid(caster)) else null
	if blind:
		for e in Game.enemies_of(team):
			if not is_instance_valid(e) or not e.alive or not e.is_proc_target():
				continue
			var d := Game.flat_dist(e.global_position, global_position)
			if d > radius:
				continue
			# They see only the dome around them: from where they stand to its wall.
			if e.has_method("apply_sight_cap"):
				e.apply_sight_cap(maxf(MIN_SIGHT, radius - d), TICK + 0.2)
			if ability != null and ability.slow_pct > 0.0:
				e.apply_slow(ability.slow_pct, TICK + 0.2)
				e.mark_cc(src, TICK + 0.2, false)
	if conceal and amount > 0.0:
		for u in Game.units:
			if not (is_instance_valid(u) and u.alive and u.is_champion and u.team == team):
				continue
			if contains(u.global_position):
				var given := amount * TICK
				if src != null and u != src:
					given = AbilityRunner.ally_amount(src, u, given)
				u.heal(given, src)


## Vision hook (core/vision.gd): takes allies standing in a concealing dome
## out of `seen` (per team: instance id -> true) for every enemy team that
## has no sight source inside the same dome. `src` is Vision's per-team
## packed sight sources ({"pos": PackedVector2Array, ...}).
static func hidden_discs(team: int, sources = null) -> PackedVector3Array:
	var discs := PackedVector3Array()
	if concealing.is_empty() or Game.vision == null or team < 0:
		return discs
	if sources == null:
		sources = Game.vision.sight_sources(team)
	for dome in concealing:
		if not is_instance_valid(dome) or dome.is_queued_for_deletion() or dome.team == team:
			continue
		var p := Vector2(dome.global_position.x, dome.global_position.z)
		if not sources.any(func(u): return dome.contains(u.global_position)):
			discs.append(Vector3(p.x, p.y, dome.radius))
	return discs


static func filter_seen(seen: Array, src: Array) -> void:
	if concealing.is_empty():
		return
	for dome in concealing:
		if not is_instance_valid(dome) or dome.is_queued_for_deletion():
			continue
		var c := Vector2(dome.global_position.x, dome.global_position.z)
		var r2: float = dome.radius * dome.radius
		for t in range(seen.size()):
			if t == dome.team or not (t in Game.teams()):
				continue
			if _has_source_inside(src, t, c, r2):
				continue
			for u in Game.units:
				if not is_instance_valid(u) or not u.alive or u.team != dome.team or u.is_structure:
					continue
				if u.is_revealed_to(t):
					continue
				var p := Vector2(u.global_position.x, u.global_position.z)
				if p.distance_squared_to(c) <= r2 and not AirlockKit.separated(dome.global_position, u.global_position):
					seen[t].erase(u.get_instance_id())


static func _has_source_inside(src: Array, t: int, c: Vector2, r2: float) -> bool:
	if t < 0 or t >= src.size() or src[t].is_empty():
		return false
	var pos: PackedVector2Array = src[t].get("pos", PackedVector2Array())
	for p in pos:
		if p.distance_squared_to(c) <= r2 and not AirlockKit.separated(Vector3(c.x, 0.0, c.y), Vector3(p.x, 0.0, p.y)):
			return true
	return false


# ------------------------------------------------------------ visuals

func _build_visual() -> void:
	if not AbilityFx.enabled():
		return
	var rec := FxCatalog.recipe(fx_style, "dome", self)
	_col = rec.color
	_accent = rec.accent
	var tc := Game.team_color(team)
	_root = Node3D.new()
	add_child(_root)
	# The ground: the recipe's pattern rimmed with the team band.
	var holder := Node3D.new()
	_root.add_child(holder)
	var m := AbilityFx.ground_decal(holder, Vector3.ZERO, rec, radius, tc, rec.ground if rec.ground != "" else "rings")
	AbilityFx.mark_zone(m, team, ability)
	m.set_shader_parameter("spin", 0.4 if conceal else 1.2)
	# A Voyager's own effects draw what stands in it; the ground's team band
	# and the rim stay, so everyone sees where it ends and whose it is.
	var kit := FxKit.for_rec(rec)
	if kit != null and kit.dress(self, _root, rec):
		_add_rim(tc)
		return
	# The dome itself: a soft shell, bright and milky for White Out, a warm
	# shimmering haze for Oasis.
	_shell = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 32
	sm.rings = 16
	sm.is_hemisphere = true
	_shell.mesh = sm
	_shell_mat = DarkRelay.glow_mat(_col, 0.9 if blind else 0.6)
	_shell_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shell_mat.albedo_color.a = 0.32 if blind else 0.18
	_shell_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_shell.material_override = _shell_mat
	_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(_shell)
	_add_rim(_accent)
	_raise_flash.call_deferred()


func _add_rim(col: Color) -> void:
	var rim := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = radius - 0.1
	tm.outer_radius = radius + 0.1
	rim.mesh = tm
	rim.material_override = DarkRelay.glow_mat(col, 2.4)
	rim.position.y = 0.08
	_root.add_child(rim)


func _raise_flash() -> void:
	if not is_inside_tree():
		return
	var root := AbilityFx.spawn_root(global_position, 0.8)
	if root != null:
		AbilityFx.nova(root, Vector3(0, 0.5, 0), _col, radius, 0.5)
		if blind:
			AbilityFx.flash(root, Vector3(0, 1.5, 0), Color.WHITE, radius * 0.8, 0.35)


func _animate() -> void:
	if _shell == null:
		return
	var grow := clampf(_time / 0.25, 0.0, 1.0)
	var left := time_left()
	var fade := clampf(left / 0.4, 0.0, 1.0)
	_shell.scale = Vector3.ONE * (0.2 + 0.8 * ChampionModel.ease01(grow))
	var base_a := 0.32 if blind else 0.18
	_shell_mat.albedo_color.a = base_a * fade * (1.0 + 0.15 * sin(_time * (3.0 if conceal else 7.0)))
	_shell_mat.emission_energy_multiplier = (0.9 if blind else 0.6) + 0.25 * sin(_time * 4.0)
