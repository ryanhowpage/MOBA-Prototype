class_name PlanetOrbiter
extends Node3D
## An offensive orbiter: a small planet circling `host` for `duration`
## seconds on behalf of `owner` (Orrery). Planets never block shots (Oort
## owns that idea); they strike. The owner can fire every planet it owns at
## once (fire_all, Orrery's Align), and while the owner's Spin lasts
## (Unit.orbit_spin_time) its planets whirl fast and hit enemies they touch.
## A reusable system: any ability can grant() planets to a unit.
##
## Each host holds at most MAX_PER_HOST of one owner's planets (the oldest
## goes first). Online, each planet is an effect ("planet": host, owner,
## time left); clients build it with visual_only and it only circles (fast
## while the owner's spinning flag is on).

const MAX_PER_HOST := 4
const ORBIT_R := 1.15
const HEIGHT := 1.35
const SLOW_SPIN := 2.2
const FAST_SPIN := 7.5
## Spin: how close a planet must pass to hit, and how often one enemy can be hit.
const CONTACT_R := 0.55
const CONTACT_GAP := 0.6

## Every live planet (server and client), for planets_of / planets_on.
static var all: Array = []

var owner_unit = null
var host = null
var team := 0
var ability: AbilityData = null
var duration := 6.0
var fx_style := ""
var visual_only := false
var _time := 0.0
var _angle := 0.0
var _born := 0.0
var _body: MeshInstance3D
var _ring: MeshInstance3D
var _col := Color(0.6, 0.69, 1.0)
var _accent := Color.WHITE


## Gives `host` `n` of `owner`'s planets for `duration` seconds.
static func grant(owner, host, n: int, dur: float, ab: AbilityData = null, style := "") -> Array:
	var made := []
	if owner == null or host == null or not is_instance_valid(owner) or not is_instance_valid(host) \
			or not host.alive or Game.world == null or dur <= 0.0:
		return made
	for i in n:
		var mine := planets_on(host, owner)
		if mine.size() >= MAX_PER_HOST:
			mine.sort_custom(func(a, b): return a._born < b._born)
			mine[0].queue_free()
			all.erase(mine[0])
		var p := PlanetOrbiter.new()
		p.owner_unit = owner
		p.host = host
		p.team = owner.team
		p.ability = ab
		p.duration = dur
		p.fx_style = style
		Game.world.add_child(p)
		p.global_position = host.global_position
		made.append(p)
	return made


## `owner`'s live planets, on any host.
static func planets_of(owner) -> Array:
	var out := []
	for p in all:
		if is_instance_valid(p) and not p.is_queued_for_deletion() and p.owner_unit == owner and not p.visual_only:
			out.append(p)
	return out


## The live planets circling `host` (only `owner`'s when given).
static func planets_on(host, owner = null) -> Array:
	var out := []
	for p in all:
		if is_instance_valid(p) and not p.is_queued_for_deletion() and p.host == host and (owner == null or p.owner_unit == owner):
			out.append(p)
	return out


## Align: every one of `owner`'s planets fires at the nearest enemy within
## a.radius of it (Voyagers first) for `base`; an enemy hit by more than one
## takes a.extra_shot_share from each extra planet. Returns the shots fired.
static func fire_all(owner, a: AbilityData, base: float) -> int:
	var shots := 0
	var count := {}
	for p in planets_of(owner):
		var from: Vector3 = p.global_position
		var t = _nearest_enemy(owner, from, a.radius)
		if t == null:
			continue
		var n: int = count.get(t, 0)
		count[t] = n + 1
		var dmg := base if n == 0 else base * a.extra_shot_share
		shots += 1
		p.flare()
		SignalHop.launch(owner, from, t, a, maxf(a.speed, 16.0), func(hit_t):
			if is_instance_valid(owner) and is_instance_valid(hit_t) and hit_t.alive:
				AbilityRunner.hit(owner, hit_t, dmg, a))
	return shots


static func _nearest_enemy(owner, from: Vector3, r: float):
	var best = null
	var best_score := INF
	for e in Game.visible_enemies_of(owner.team):
		if not e.is_proc_target() or not e.targetable or not e.alive:
			continue
		var d := Game.flat_dist(from, e.global_position)
		if d > r + e.radius:
			continue
		var score := d - (3.0 if e.is_champion else 0.0)
		if score < best_score:
			best_score = score
			best = e
	return best


func _ready() -> void:
	all.append(self)
	_born = Game.match_time + randf() * 0.001
	if fx_style == "" and owner_unit != null and is_instance_valid(owner_unit) and ability != null:
		fx_style = FxCatalog.key_for(owner_unit, ability)
	_build_visual()


func _exit_tree() -> void:
	all.erase(self)


## The time left, for an online client joining partway.
func time_left() -> float:
	return maxf(0.0, duration - _time)


func spinning() -> bool:
	return owner_unit != null and is_instance_valid(owner_unit) and owner_unit.orbit_spin_time > 0.0


func _process(delta: float) -> void:
	_time += delta
	if _time >= duration or host == null or not is_instance_valid(host) or not host.alive:
		queue_free()
		return
	var fast := spinning()
	# Spread evenly with the host's other planets from the same owner.
	var mates := planets_on(host, owner_unit)
	var idx := mates.find(self)
	var n := maxi(mates.size(), 1)
	_angle += delta * (FAST_SPIN if fast else SLOW_SPIN)
	var a := _angle + TAU * float(maxi(idx, 0)) / float(n)
	var bob := sin(_time * 2.0 + idx) * 0.08
	global_position = host.global_position + Vector3(cos(a) * ORBIT_R, HEIGHT + bob, sin(a) * ORBIT_R)
	# Presentation only: planets on a host the viewer can't see would show
	# where it hides. The spin still hits.
	visible = AbilityFx.viewer_sees(host)
	if _body != null:
		_body.rotation.y += delta * 3.0
		var fade := clampf((duration - _time) / 0.6, 0.0, 1.0)
		_body.scale = Vector3.ONE * (0.4 + 0.6 * fade) * (1.25 if fast else 1.0)
	if fast and not visual_only:
		_contact()


## Each enemy shares one contact timer across all planets of the same owner.
func _contact() -> void:
	var spin_a = owner_unit.get_meta("spin_ability") if owner_unit.has_meta("spin_ability") else null
	if not (spin_a is AbilityData):
		return
	var now: float = Game.match_time
	for e in Game.enemies_of(team):
		if not is_instance_valid(e) or e.is_structure or e.is_ward or not e.alive or not e.targetable:
			continue
		if Game.flat_dist(global_position, e.global_position) > CONTACT_R + e.radius:
			continue
		# Keep the small owner list on the target so it leaves with that unit.
		if not e.has_meta("spin_contacts"):
			e.set_meta("spin_contacts", {})
		var touched: Dictionary = e.get_meta("spin_contacts")
		var id: int = owner_unit.get_instance_id()
		if now - float(touched.get(id, -10.0)) < CONTACT_GAP:
			continue
		touched[id] = now
		AbilityRunner.hit(owner_unit, e, AbilityRunner.scaled_damage(owner_unit, spin_a), spin_a)


## A bright flash as the planet fires (Align).
func flare() -> void:
	if not AbilityFx.enabled():
		return
	var root := AbilityFx.spawn_root(global_position, 0.4)
	if root != null:
		AbilityFx.flash(root, Vector3.ZERO, _accent, 0.7, 0.25)


# ------------------------------------------------------------ visuals

func _build_visual() -> void:
	if not AbilityFx.enabled():
		return
	var rec := FxCatalog.recipe(fx_style, "planet")
	_col = rec.color
	_accent = rec.accent
	# Each planet gets its own look from a small palette around the recipe:
	# a blue world, a warm ringed one and a violet one, like Orrery's own.
	var pick := absi(get_instance_id()) % 3
	var c := _col
	if pick == 1:
		c = Color(1.0, 0.72, 0.45)
	elif pick == 2:
		c = _col.lerp(Color(0.78, 0.6, 1.0), 0.6)
	_body = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.15
	sm.height = 0.3
	sm.radial_segments = 14
	sm.rings = 7
	_body.mesh = sm
	_body.material_override = DarkRelay.glow_mat(c, 2.2)
	_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_body)
	if pick == 1:
		_ring = MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.2
		tm.outer_radius = 0.25
		_ring.mesh = tm
		_ring.material_override = DarkRelay.glow_mat(_accent, 1.5)
		_ring.rotation_degrees = Vector3(20, 0, 0)
		_ring.scale = Vector3(1, 0.3, 1)
		_body.add_child(_ring)
	# A team-colored glint so you can tell whose planets they are.
	var glint := MeshInstance3D.new()
	var gm := SphereMesh.new()
	gm.radius = 0.05
	gm.height = 0.1
	glint.mesh = gm
	glint.material_override = DarkRelay.glow_mat(Game.team_color(team), 3.0)
	glint.position = Vector3(0, 0.16, 0)
	_body.add_child(glint)
	var spec := AbilityFx.motif_spec(rec, "trail", 0.5)
	spec["amount"] = 10
	AbilityFx.particles(self, spec)
