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
## Extra pick reach past a unit's radius, matching PlayerController.PICK_SLACK.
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


## The unit at ground point `p` that should be outlined for a viewer on
## `team`, or null. `exclude` (the player's own Voyager) is never picked.
## Enemies win over allies; after that the nearest centre wins.
static func pick(units: Array, team: int, p: Vector3, exclude = null):
	var best = null
	var best_d := INF
	var best_enemy := false
	for u in units:
		if not outlinable(u, team) or u == exclude:
			continue
		var d: float = Game.flat_dist(p, u.global_position)
		if d > u.radius + PICK_SLACK:
			continue
		var enemy: bool = u.team != team
		if (enemy and not best_enemy) or (enemy == best_enemy and d < best_d):
			best = u
			best_d = d
			best_enemy = enemy
	return best


## True if `u` may wear an outline for a viewer on `team`: alive, targetable,
## drawn, and seen by that team through the fog.
static func outlinable(u, team: int) -> bool:
	return u != null and is_instance_valid(u) and u.alive and u.targetable \
			and u.is_inside_tree() and u.visible and Game.can_see(team, u)


## The meshes of `u` that make up its body: opaque, depth-tested and not flat.
## Health bars, name plates, range rings and ground discs are left out.
static func body_meshes(u) -> Array:
	var out := []
	for mi in u.find_children("*", "MeshInstance3D", true, false):
		# layers == 0: a part a blended body stands in for (never drawn).
		if mi.mesh == null or not mi.is_visible_in_tree() or mi.layers == 0:
			continue
		var mat = mi.material_override
		if mat == null and mi.mesh.get_surface_count() > 0:
			mat = mi.get_active_material(0)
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


func _clear() -> void:
	for mi in _saved:
		# Unless something else has changed it since (a Voyager that falls
		# while outlined has dropped its silhouette).
		if is_instance_valid(mi) and mi.material_overlay == outline_mat(_saved[mi]):
			mi.material_overlay = _saved[mi]
	_saved.clear()
	target = null


## Called each frame by PlayerController with the mouse's ground point, or
## null when the mouse is over the HUD (no outline then).
func update(p) -> void:
	if viewer == null or not is_instance_valid(viewer) or p == null or Game.game_over:
		set_target(null)
		return
	set_target(pick(Game.units, viewer.team, p, viewer))


func _exit_tree() -> void:
	_clear()
