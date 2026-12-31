class_name LightBeam
extends Node3D
## A straight beam of light from `start` to `end`, `width` wide. During its
## `delay` it shows a thin telegraph line (both teams see it); then it fires
## once, hitting every enemy under it, and fades. Shared so later light
## Voyagers can reuse it:
##   Photon's Laser: the main beam, plus a branch from each of the caster's
##     mirrors it passes (toward the nearest enemy Voyager within
##     branch_range, or bent 35 degrees off the beam if there is none).
##   Photon's mirrors: a damage-free flash (flash_only) showing an attack
##     bouncing off a mirror.
## Every beam from one cast shares `hits`, so an enemy is hit once per cast.
## Online clients draw it with visual_only from a "beam" effect message.

## Seconds the fired beam takes to fade.
const FADE := 0.35
## How far a branch bends off the beam when no enemy Voyager is in reach.
const BEND_DEG := 35.0

var caster = null
var team := 0
var ability: AbilityData = null
var start := Vector3.ZERO
var end := Vector3.ZERO
var width := 1.2
var delay := 0.0
var damage := 0.0
## Spawns branches off the caster's mirrors when it fires (the main beam only).
var branches := true
## Just the light: no hits, no telegraph (a mirror's bounce flash).
var flash_only := false
## Drawn from an open gun's muzzle (GunShots), so it starts as thin as the barrel.
var from_gun := false
var fx_style := ""
var visual_only := false
## Shared by every beam of one cast: enemy -> true once hit.
var hits := {}
## Mirrors already used for a branch this cast.
var used_mirrors: Array = []
var _time := 0.0
var _fired := false
## The warning on the ground: its root, the fill that spreads as it charges,
## and every material with the alpha it starts at.
var _tele: Node3D
var _tele_fill: MeshInstance3D
var _tele_mats: Array = []
var _col := Color(1.0, 0.95, 0.6)
var _accent := Color.WHITE


func _ready() -> void:
	if fx_style == "" and caster != null and is_instance_valid(caster) and ability != null:
		fx_style = FxCatalog.key_for(caster, ability)
	global_position = Vector3(start.x, 0.0, start.z)
	if AbilityFx.enabled():
		var rec := FxCatalog.recipe(fx_style, "laser", self)
		_col = rec.color
		_accent = rec.accent
		if delay > 0.0 and not flash_only:
			_build_telegraph()
			var kit := FxKit.for_rec(rec)
			if kit != null:
				kit.dress(self, self, rec)


func _process(delta: float) -> void:
	_time += delta
	if _tele != null:
		# The light spreads from the middle and reaches the edges as it fires.
		var k := clampf(_time / maxf(delay, 0.01), 0.0, 1.0)
		_tele_fill.scale = Vector3(maxf(k, 0.02), 1.0, 1.0)
	if not _fired and _time >= delay:
		_fire()
	if _fired and _time >= delay + FADE:
		queue_free()


## Seconds left (an online client joining partway).
func time_left() -> float:
	return maxf(0.0, delay + FADE - _time)


func length() -> float:
	return Game.flat_dist(start, end)


func direction() -> Vector3:
	var d := Vector3(end.x - start.x, 0.0, end.z - start.z)
	return d.normalized() if d.length() > 0.001 else Vector3.FORWARD


func _fire() -> void:
	_fired = true
	if _tele != null:
		# The strip that shows what it hits fades out with the light.
		var tw := _tele.create_tween().set_parallel()
		for m: StandardMaterial3D in _tele_mats:
			tw.tween_property(m, "albedo_color:a", 0.0, FADE)
		_tele = null
	# The cast's main beam sounds its own shot, offline and on a client's copy
	# (its branches come out at once and stay quiet).
	if delay > 0.0 and not flash_only and Game.viewer_sees_landing(team, start):
		Audio.play_landing(fx_style, start, team)
	if not visual_only and not flash_only:
		if branches and ability != null and ability.kind == "laser":
			LoreBondsA.bend_laser(self)
		_hit_line()
		if branches:
			_spawn_branches()
	if AbilityFx.enabled():
		var a := Vector3(start.x, 1.1, start.z)
		var b := Vector3(end.x, 1.1, end.z)
		var w := 0.06 if flash_only else width * 0.32
		# Out of an open gun: from the muzzle, as wide as the barrel.
		var gun: Variant = null if flash_only else (caster if caster != null else GunShots.shooter_at(fx_style, team, start))
		var muzzle: Variant = GunShots.muzzle(gun)
		if muzzle != null and Game.flat_dist(start, gun.global_position) < 1.0:  # not a branch off a mirror
			from_gun = true
			a = muzzle
			b.y = a.y  # level, as the gun points
			w = GunShots.bore(gun) * 1.5
		var rec := FxCatalog.recipe(fx_style, "laser", self)
		var kit := FxKit.for_rec(rec)
		if kit != null and kit.lit(self, a, b, w, rec):
			return
		AbilityFx.beam(a, b, _col, FADE, w)
		if not flash_only:
			AbilityFx.beam(a, b, Color.WHITE.lerp(_accent, 0.3), FADE * 0.7, w * 0.35)
			var root := AbilityFx.spawn_root(a, 0.5)
			if root != null:
				AbilityFx.flash(root, Vector3.ZERO, _col, 1.4)
		else:
			var root2 := AbilityFx.spawn_root(b, 0.4)
			if root2 != null:
				AbilityFx.flash(root2, Vector3.ZERO, _col, 0.6)


## Hits every enemy (not structures or wards) under the line once per cast.
func _hit_line() -> void:
	var src = caster if (caster != null and is_instance_valid(caster)) else null
	if src == null:
		return
	for e in Game.enemies_of(team):
		if not is_instance_valid(e) or not e.alive or e.is_structure or e.is_ward or not e.targetable:
			continue
		if hits.has(e):
			continue
		if not AirlockKit.separated(start, e.global_position) and LightBeam.seg_dist(start, AirlockKit.clip(start, end), e.global_position) <= width * 0.5 + e.radius:
			hits[e] = true
			AbilityRunner.hit(src, e, damage, ability)


## One branch per mirror of the caster the beam passes (each mirror once).
func _spawn_branches() -> void:
	var src = caster if (caster != null and is_instance_valid(caster)) else null
	if src == null:
		return
	var reach := ability.branch_range if ability != null else 14.0
	var d := direction()
	var side := 1.0
	while true:
		var m = Mirror.passed(src, start, end, width * 0.5, used_mirrors)
		if m == null:
			break
		used_mirrors.append(m)
		var from: Vector3 = m.ground()
		var aim = _branch_target(from, reach)
		var dir: Vector3
		if aim != null:
			dir = Vector3(aim.global_position.x - from.x, 0.0, aim.global_position.z - from.z).normalized()
		else:
			dir = d.rotated(Vector3.UP, deg_to_rad(BEND_DEG) * side)
			side = -side
		var b := LightBeam.new()
		b.caster = src
		b.team = team
		b.ability = ability
		b.start = from
		b.end = Game.clamp_to_map(from + dir * reach)
		b.width = width * 0.75
		b.delay = 0.0
		b.damage = damage
		b.branches = false
		b.hits = hits
		b.used_mirrors = used_mirrors
		b.fx_style = fx_style
		Game.world.add_child(b)


## The visible enemy Voyager nearest `from` within `reach` not hit yet, or null.
func _branch_target(from: Vector3, reach: float):
	var best = null
	var best_d := INF
	for e in Game.visible_enemies_of(team):
		if not e.is_champion or not e.alive or not e.targetable or hits.has(e):
			continue
		var dd := Game.flat_dist(from, e.global_position)
		if dd <= reach and dd < best_d:
			best_d = dd
			best = e
	return best


## Distance on the ground from `p` to the segment a-b.
static func seg_dist(a: Vector3, b: Vector3, p: Vector3) -> float:
	var ab := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var ap := Vector3(p.x - a.x, 0.0, p.z - a.z)
	var t := clampf(ap.dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return (ap - ab * t).length()


## A damage-free flash from `a` to `b` (an attack bouncing off a mirror).
static func flash_between(c, a: Vector3, b: Vector3, style: String) -> void:
	if Game.world == null:
		return
	var f := LightBeam.new()
	f.caster = c
	f.team = c.team if c != null and is_instance_valid(c) else 0
	f.start = Vector3(a.x, 0.0, a.z)
	f.end = Vector3(b.x, 0.0, b.z)
	f.flash_only = true
	f.branches = false
	f.width = 0.2
	f.fx_style = style
	Game.world.add_child(f)


## The line warning every hazard line uses (LineHazard): a faint strip as wide
## as the beam hits, between rails in the team's color, thicker for enemies.
func _build_telegraph() -> void:
	var len := length()
	if len < 0.1:
		return
	_tele = Node3D.new()
	add_child(_tele)
	var d := direction()
	_tele.rotation.y = atan2(d.x, d.z)
	_tele.position = Vector3(d.x, 0.0, d.z) * len * 0.5
	var hostile := AbilityFx.is_hostile(team)
	var tc: Color = Game.team_color(team)
	_tele_quad(Vector2(width, len), Vector3(0, 0.04, 0), tc.lerp(_col, 0.35), 0.1, 0.7)
	_tele_fill = _tele_quad(Vector2(width, len), Vector3(0, 0.05, 0), tc.lerp(_col, 0.35), 0.2, 0.9)
	var rail := 0.14 if hostile else 0.06
	for s in [-1.0, 1.0]:
		_tele_quad(Vector2(rail, len), Vector3(s * (width - rail) * 0.5, 0.06, 0), tc, 0.85, 1.6)
	# A cap where it ends, so its reach can be read too.
	_tele_quad(Vector2(width, rail), Vector3(0, 0.06, (len - rail) * 0.5), tc, 0.85, 1.6)


func _tele_quad(size: Vector2, pos: Vector3, col: Color, alpha: float, energy: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	mi.mesh = pm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := DarkRelay.glow_mat(col, energy)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color.a = alpha
	mi.material_override = m
	mi.position = pos
	_tele.add_child(mi)
	_tele_mats.append(m)
	return mi
