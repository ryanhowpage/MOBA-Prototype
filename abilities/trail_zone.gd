class_name TrailZone
extends Node3D
## A trail left along a dash, in one reusable script (Cinder's burn trails,
## Oort's frost). It covers the segment `a` -> `b`, `width` meters across,
## for `duration` seconds. Every TICK each enemy on it is slowed by slow_pct
## and burned for dps a second. ignite() makes it flare (Flashover); the
## damage of that is the caster's ability, this only draws it.
## Online clients get a visual_only copy ("trail" effect message); the server
## runs the logic.

const TICK := 0.25

## Every live trail (TrailZone.of / any_covers look here).
static var trails: Array = []

var caster = null
var team := 0
var a := Vector3.ZERO
var b := Vector3.ZERO
var width := 1.6
var duration := 3.0
var slow_pct := 0.0
var dps := 0.0
var damage_type := Unit.DMG_KINETIC
## "burn" or "frost": how it looks.
var look := "burn"
var fx_style := ""
## The ability that laid it, when its burn kills should count as that
## ability's (kill_reset); null otherwise.
var ability: AbilityData = null
var visual_only := false
var _time := 0.0
var _next_tick := 0.0
var _flare := 0.0
var _root: Node3D
var _mat: StandardMaterial3D
var _col := Color(1.0, 0.42, 0.24)
var _accent := Color.WHITE
## A Voyager's own effects draw this trail (FxKit.trail) and animate it.
var _own := false
var _edges: Node3D
var _edge_mat: StandardMaterial3D


## Makes a trail for `caster` from `from` to `to` and adds it to the world.
static func lay(caster, from: Vector3, to: Vector3, secs: float, w: float, slow: float, burn_dps: float, look_kind: String, style: String, kind := Unit.DMG_KINETIC) -> TrailZone:
	if Game.world == null or secs <= 0.0:
		return null
	var t := TrailZone.new()
	t.caster = caster
	t.team = caster.team
	t.a = Vector3(from.x, 0.0, from.z)
	t.b = Vector3(to.x, 0.0, to.z)
	if t.a.distance_to(t.b) < 0.3:
		# A dash that went nowhere still leaves a patch where it started.
		var f := Vector3(sin(caster.rotation.y), 0.0, cos(caster.rotation.y))
		t.b = t.a + f * 0.6
	t.duration = secs
	t.width = w
	t.slow_pct = slow
	t.dps = burn_dps
	t.look = look_kind
	t.fx_style = style
	t.damage_type = kind
	Game.world.add_child(t)
	return t


func _ready() -> void:
	trails.append(self)
	global_position = (a + b) * 0.5
	_build_visual()
	# Its own sound as it catches (Molten Breach's seam sizzle), if it has
	# one; the online copy plays it too, so everyone who sees it hears it.
	Audio.play_trail(caster, fx_style, global_position)


func _exit_tree() -> void:
	trails.erase(self)


func time_left() -> float:
	return maxf(0.0, duration - _time)


## How hard it flares after ignite(): 1 at once, then down to 0 in half a second.
func flare() -> float:
	return _flare


func _process(delta: float) -> void:
	_time += delta
	_flare = maxf(0.0, _flare - delta * 2.0)
	_animate()
	if not visual_only:
		while _time >= _next_tick and _next_tick < duration:
			_next_tick += TICK
			_tick()
	if _time >= duration:
		queue_free()


func _tick() -> void:
	AirlockKit.at_origin(global_position, _tick_from_center)


func _tick_from_center() -> void:
	if slow_pct <= 0.0 and dps <= 0.0:
		return
	var src = caster if (caster != null and is_instance_valid(caster)) else null
	for e in enemies_on():
		if slow_pct > 0.0 and e.is_proc_target():
			e.apply_slow(slow_pct, TICK + 0.3)
			e.mark_cc(src, TICK, false)
		if dps > 0.0:
			var was_source = Unit.pending_source
			if ability != null:
				Unit.pending_source = ability
			var dealt: float = e.take_damage(dps * TICK, src, damage_type)
			Unit.pending_source = was_source
			if dealt > 0.0 and ability != null and ability.refund_on_kill > 0.0 and e.is_champion and e.alive and is_instance_valid(src):
				src.watch_refund(e, ability, 3.0)


## Enemy units standing on the trail now.
func enemies_on() -> Array:
	var out := []
	for e in Game.units:
		if not is_instance_valid(e) or not e.alive or not e.targetable or e.team == team or e.is_structure or e.is_ward:
			continue
		if covers(e.global_position, e.radius):
			out.append(e)
	return out


## True if a body of radius `r` at `p` touches the trail.
func covers(p: Vector3, r := 0.0) -> bool:
	var ab := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var ap := Vector3(p.x - a.x, 0.0, p.z - a.z)
	var t := clampf(ap.dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return not AirlockKit.separated(global_position, p) and (ap - ab * t).length() <= width * 0.5 + r


## `caster`'s live trails.
static func of(caster) -> Array:
	var out := []
	for t in trails:
		if is_instance_valid(t) and t.caster == caster and not t.is_queued_for_deletion():
			out.append(t)
	return out


## True if `u` stands on one of its own trails.
static func on_own_trail(u) -> bool:
	for t in trails:
		if is_instance_valid(t) and t.caster == u and t.covers(u.global_position, 0.0):
			return true
	return false


## Flashover: a bright flare along the trail (drawn on every screen).
func ignite() -> void:
	_flare = 1.0
	if _own or not AbilityFx.enabled():
		return
	var n := maxi(2, int(a.distance_to(b) / 1.2) + 1)
	for i in n:
		var p := a.lerp(b, float(i) / float(n - 1))
		var root := AbilityFx.spawn_root(p, 0.8)
		if root != null:
			AbilityFx.flash(root, Vector3(0, 0.4, 0), _accent.lerp(Color.WHITE, 0.3), 1.0, 0.35)
			AbilityFx.pillar(root, Vector3.ZERO, _col, 1.6, 0.35, 0.45)


# ------------------------------------------------------------ visuals

func _animate() -> void:
	if _root == null:
		return
	var fade := clampf(minf(_time / 0.15, (duration - _time) / 0.5), 0.0, 1.0)
	if _own:
		# The entire trail can still deal damage on the last tick.
		_edge_mat.albedo_color.a = lerpf(0.5, 1.0, fade)
		return
	_root.scale = Vector3(1.0, 1.0, 1.0) * maxf(fade, 0.01)
	if _mat != null:
		var flick := 0.25 * sin(_time * 17.0) if look == "burn" else 0.0
		_mat.emission_energy_multiplier = (1.6 + flick + _flare * 4.0) * fade


func _build_visual() -> void:
	if not AbilityFx.enabled():
		return
	var rec := FxCatalog.recipe(fx_style, "", self)
	_col = rec.color
	_accent = rec.accent
	var tc := Game.team_color(team)
	var length := a.distance_to(b)
	var dir := (b - a).normalized() if length > 0.01 else Vector3.FORWARD
	_root = Node3D.new()
	add_child(_root)
	_root.rotation.y = atan2(dir.x, dir.z)
	var kit := FxKit.for_rec(rec)
	_own = kit != null and kit.trail(self, _root, rec)
	if _own:
		_build_edges(tc, length)
		return
	_build_edges(tc, length)
	var strip := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(width * 0.8, 0.04, length + width * 0.5)
	strip.mesh = bm
	_mat = DarkRelay.glow_mat(_col, 1.6)
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.albedo_color.a = 0.55
	strip.material_override = _mat
	strip.position.y = 0.03
	_root.add_child(strip)
	var accent_mat := DarkRelay.glow_mat(_accent, 1.8 if look == "frost" else 2.6)
	var n := maxi(2, int(length / 0.7) + 1)
	for i in n:
		var z := -length * 0.5 + length * float(i) / float(n - 1)
		var x := (randf() - 0.5) * width * 0.5
		var m := MeshInstance3D.new()
		if look == "frost":
			# Ice spikes standing up out of the frost.
			var pm := PrismMesh.new()
			pm.size = Vector3(0.16, 0.35 + randf() * 0.25, 0.16)
			m.mesh = pm
			m.position = Vector3(x, pm.size.y * 0.5, z)
			m.rotation.z = (randf() - 0.5) * 0.6
		else:
			# Embers: little glowing coals and licks of flame.
			var pm2 := PrismMesh.new()
			pm2.size = Vector3(0.12, 0.25 + randf() * 0.3, 0.12)
			m.mesh = pm2
			m.position = Vector3(x, pm2.size.y * 0.5, z)
		m.material_override = accent_mat
		_root.add_child(m)


## Team edges down both sides: whose trail it is and how wide it really is.
func _build_edges(tc: Color, length: float) -> void:
	_edges = Node3D.new()
	_root.add_child(_edges)
	var em := BoxMesh.new()
	em.size = Vector3(0.06, 0.05, length + width * 0.5)
	_edge_mat = DarkRelay.glow_mat(tc, 1.4 if AbilityFx.is_hostile(team) else 0.8)
	if _own:
		_edge_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for s in [-1.0, 1.0]:
		var edge := MeshInstance3D.new()
		edge.mesh = em
		edge.material_override = _edge_mat
		edge.position = Vector3(s * width * (0.5 if _own else 0.45), 0.04, 0)
		_edges.add_child(edge)
