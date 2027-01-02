class_name HoverOutline
extends Node
## Draws a thin white outline round the unit under the mouse (a Voyager,
## minion, monster, tower, objective or ward), so it's clear what a click will
## pick. It uses the same pick rule as a right-click, preferring enemies, so
## the outlined unit is the one an attack order would go to.
##
## Fog of war: only units the local player's team can see (Game.can_see) and
## that are drawn (visible) are ever outlined, and an outline comes off the
## moment its unit drops into fog, dies or stops being targetable. Online
## that's the server's word, since hidden units aren't even sent.
##
## The outline is a material_overlay on the unit's body meshes. Allied
## Voyagers already wear the see-through-walls silhouette there
## (Champion._apply_xray), so it is chained after the outline and restored
## when the hover moves on. Presentation only: nothing here touches the
## simulation.

const SHADER := preload("res://visuals/shaders/hover_outline.gdshader")
## Extra pick reach past a unit's radius, shared with PlayerController.
const PICK_SLACK := 0.7
## Meshes flatter than this (ground rings, team discs) are not outlined.
const MIN_HEIGHT := 0.12

## The unit currently outlined, or null.
var target = null
## Set by PlayerController: whose eyes decide what can be outlined.
var viewer = null

static var _base_mat: ShaderMaterial
## Outline materials that chain into an existing overlay, keyed by it.
static var _chained := {}
## MeshInstance3D -> its own overlay before the outline went on.
var _saved := {}


## The unit under the cursor that should be outlined for a viewer on `team`,
## or null. `p` is the mouse's ground point and `lean` the cursor ray's tilt
## (CameraRig.mouse_ray_lean), so a click on a unit's head still counts as
## on it. `exclude` (the player's own Voyager) is never picked. Enemies win
## over allies; after that the unit whose body edge is nearest the cursor
## wins, so a big unit (tower, core) isn't lost to a minion beside it.
static func pick(units: Array, team: int, p: Vector3, exclude = null, lean := Vector3.ZERO, only_champs := false):
	var best = null
	var best_score := INF
	var best_enemy := false
	var tilt := Vector2(lean.x, lean.z).length()
	for u in units:
		# Runs every frame over every unit, so the ones nowhere near the cursor
		# go first, before the sight checks.
		if u == null or not is_instance_valid(u) or not u.is_inside_tree():
			continue
		var at: Vector3 = u.global_position
		var reach: float = u.radius + PICK_SLACK + pick_height(u) * tilt + 0.01
		if absf(at.x - p.x) > reach or absf(at.z - p.z) > reach:
			continue
		if not outlinable(u, team) or u == exclude:
			continue
		# The Voyagers-only key (core/player_controller.gd): other enemies are skipped.
		if only_champs and u.team != team and not (u.is_champion or u is Decoy):
			continue
		var d := pick_distance(u, p, lean)
		if not within_pick_radius(u, d):
			continue
		var enemy: bool = u.team != team
		var score := pick_score(u, d)
		if (enemy and not best_enemy) or (enemy == best_enemy and score < best_score):
			best = u
			best_score = score
			best_enemy = enemy
	return best


static func within_pick_radius(u, distance: float) -> bool:
	return distance <= u.radius + PICK_SLACK and (not u is ShelterDome or distance >= u.radius - 1.0)


## Ground distance from `u` to the cursor ray (ground point `p`, tilt `lean`)
## anywhere between the ground and the top of its body (pick_height), so the
## whole standing model is clickable, not only its feet.
static func pick_distance(u, p: Vector3, lean := Vector3.ZERO) -> float:
	var c: Vector3 = u.global_position
	var h := pick_height(u)
	if h <= 0.0 or lean == Vector3.ZERO:
		return Game.flat_dist(p, c)
	var a := Vector2(p.x, p.z)
	var ab := Vector2(lean.x, lean.z) * h
	var ac := Vector2(c.x, c.z) - a
	var t := clampf(ac.dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return (a + ab * t).distance_to(Vector2(c.x, c.z))


## Height of `u`'s body for picking: three quarters of its health bar height
## (the bar floats above the model). Shelter Domes pick by their rim only.
static func pick_height(u) -> float:
	if u is ShelterDome:
		return 0.0
	var bar = u.get("bar_height_offset")
	return maxf(0.0, float(bar) * 0.75) if bar != null else 0.0


## Ranks units within pick reach: how far the cursor is outside the unit's
## body (negative when on it). Lower is better.
static func pick_score(u, distance: float) -> float:
	if u is ShelterDome:
		return absf(distance - u.radius)  # only its wall is clickable
	return distance - u.radius


## True if `u` may wear an outline for a viewer on `team`: alive, targetable,
## drawn, and seen by that team through the fog.
static func outlinable(u, team: int) -> bool:
	return u != null and is_instance_valid(u) and u.alive and u.targetable \
			and u.is_inside_tree() and u.visible and Game.can_see(team, u)


## The first active material includes both mesh and surface overrides.
static func body_material(mi: MeshInstance3D) -> Material:
	if mi.mesh == null or mi.mesh.get_surface_count() == 0:
		return mi.material_override
	if mi.material_override == null and mi.has_meta(MergedBody.FIRST):
		return mi.get_meta(MergedBody.FIRST)
	return mi.get_active_material(0)


## The meshes of `u` that make up its body: opaque, depth-tested and not flat.
## Health bars, name plates, range rings and ground discs are left out.
static func body_meshes(u) -> Array:
	var out := []
	for mi in u.find_children("*", "MeshInstance3D", true, false):
		# layers == 0: a part the sculpted mesh stands in for (never drawn).
		if mi.mesh == null or not mi.is_visible_in_tree() or mi.layers == 0:
			continue
		var mat := body_material(mi)
		if mat is ShaderMaterial:
			continue
		if mat is BaseMaterial3D and (mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or mat.no_depth_test):
			continue
		var h: float = mi.mesh.get_aabb().size.y * absf(mi.global_basis.get_scale().y)
		if h < MIN_HEIGHT:
			continue
		out.append(mi)
	return out


static func outline_mat(under: Material = null) -> ShaderMaterial:
	if _base_mat == null:
		_base_mat = ShaderMaterial.new()
		_base_mat.shader = SHADER
	if under == null:
		return _base_mat
	if not _chained.has(under):
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.next_pass = under
		_chained[under] = m
	return _chained[under]


## Outlines `u` (null clears). Safe to call every frame with the same unit.
func set_target(u) -> void:
	if u == target and (u == null or is_instance_valid(u)):
		return
	_clear()
	target = u
	if u == null:
		return
	for mi in body_meshes(u):
		var own = mi.material_overlay
		_saved[mi] = own
		mi.material_overlay = outline_mat(own)


## Gives each mesh its own overlay back, unless something else has changed it
## since (a Voyager that falls while outlined has dropped its silhouette).
func _clear() -> void:
	for mi in _saved.keys():
		if is_instance_valid(mi) and mi.material_overlay == outline_mat(_saved[mi]):
			mi.material_overlay = _saved[mi]
	_saved.clear()
	target = null


## Called each frame by PlayerController with the mouse's ground point, or
## null when the mouse is over the HUD (no outline then).
func update(p, lean := Vector3.ZERO, only_champs := false) -> void:
	if viewer == null or not is_instance_valid(viewer) or p == null or Game.game_over:
		set_target(null)
		return
	set_target(pick(Game.units, viewer.team, p, viewer, lean, only_champs))


func _exit_tree() -> void:
	_clear()
