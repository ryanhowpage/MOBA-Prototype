class_name Construct
extends Node3D
## Something a new BETA Voyager builds in the world, one class for all of
## them so they share the online path ("cons" effects):
##   "wall"  Drydock's Scaffold Wall: a segment from `a` to `b` that stops enemy
##           skillshots and attack projectiles crossing it (see blocks()) and
##           regenerates allies on the builder's side.
##   "ring"  Drydock's Dry Dock: a ring of `radius` that pushes enemies out when
##           it goes up, stops enemy shots from outside and heals allies inside.
##   "star"  Lodestar's North Star: speeds allies moving toward it, shields
##           each the first time it arrives, stuns enemies near it at the end.
##   "link"  Lodestar's Guiding Link: a beam from `caster` to `target` that cuts
##           the target's damage taken and gives it the caster's passive speed.
##   "flock" Corvid's Flock Strike: drones circling `target`, hitting it
##           `passes` times.
##   "fence" Meridian's Fence: a segment from `a` to `b` like a wall, but it
##           only stops enemy dashes (clip_dash); shots fly over it.
##   "waypoint" Meridian's Waypoint: a survey marker the caster can blink to
##           once (AbilityRunner.recast) while it stands.
##   "lock"  Perihelion's Orbit Lock: a beam from `caster` to `target`; the
##           caster is dragged back whenever it gets more than the ability's
##           leash_range from the target (see DuelKits).
##   "scales" Equinox's Even Scales: a beam from `caster` to `target` that
##           keeps their health shares within `amount` of each other.
##   "blast" Truss's Blast Wall: a segment from `a` to `b` that blocks walking
##           (Game's walk circles), dashes and blinks for EVERY team, the
##           builder too, and stops only the first skillshot from either
##           team that reaches it (never attacks). See TrussKit.
##   "delay" Redshift's Light Delay: a closing red ring on `target`; when it
##           ends the caster reappears behind the target and hits it for
##           `amount`, more for each Slip hit on it meanwhile (note_slip).
## Each one lives `delay` + `duration` seconds. Online clients build it with
## visual_only (drawn, no effect); the server runs the logic.

const TICK := 0.25

## Every live construct that can stop shots (walls and rings), for blocks().
static var barriers: Array = []

var kind := "wall"
var caster = null
var team := 0
var ability: AbilityData = null
var a := Vector3.ZERO
var b := Vector3.ZERO
var radius := 2.0
var delay := 0.0
var duration := 4.0
var target = null
## star: the shield; link: damage cut; flock: damage per pass; lock: damage
## amp; scales: the widest health share gap.
var amount := 0.0
var fx_style := ""
var visual_only := false
var _time := 0.0
var _next_tick := 0.0
var _up := false
## wall: which side of the line the builder stood on (+1 / -1).
var _side := 1.0
## blast: true once it has stopped its one skillshot.
var spent := false
## star: allies already shielded. flock: passes done.
var _reached := {}
var _passes_done := 0
var _root: Node3D
var _spin: Node3D
var _beam: MeshInstance3D
var _col := Color.WHITE
var _accent := Color.WHITE


func _ready() -> void:
	if fx_style == "" and caster != null and is_instance_valid(caster) and ability != null:
		fx_style = FxCatalog.key_for(caster, ability)
	if kind in ["wall", "fence", "blast"]:
		var mid := (a + b) * 0.5
		if caster != null and is_instance_valid(caster):
			_side = signf(_cross(b - a, caster.global_position - a))
			if _side == 0.0:
				_side = 1.0
		global_position = Vector3(mid.x, 0.0, mid.z)
	_build_visual()
	if delay <= 0.0:
		_go_up()


func _exit_tree() -> void:
	_unregister_barrier()


func _unregister_barrier() -> void:
	if not barriers.has(self):
		return
	barriers.erase(self)
	if kind == "blast" and Game != null:
		Game.invalidate_walk_obstacles()


func _process(delta: float) -> void:
	_time += delta
	if not _up and _time >= delay:
		_go_up()
	_animate(delta)
	if kind == "ring" and _up and not visual_only:
		LoreBondsB.dock_repair(self, delta)
	if kind == "lock" and _up and not visual_only:
		_hold_lock(delta)
		if is_queued_for_deletion():
			return
	if _up and not visual_only:
		while _time >= _next_tick:
			_next_tick += TICK
			_tick()
			if is_queued_for_deletion():
				return
	if _time >= delay + duration:
		_finish()


func _go_up() -> void:
	_up = true
	_next_tick = _time
	if _root != null:
		_root.visible = true
	if kind in ["wall", "ring", "fence", "blast"]:
		barriers.append(self)
	if kind == "blast":
		Game.invalidate_walk_obstacles()
	if visual_only:
		return
	if kind == "ring":
		_raise_ring()
	if kind == "blast":
		TrussKit.wall_rise(self)


## The time left for an online client joining partway.
func time_left() -> float:
	return maxf(0.0, delay + duration - _time)


# ------------------------------------------------------------ logic

func _tick() -> void:
	var previous = AirlockKit.effect_origin
	AirlockKit.effect_origin = global_position
	_tick_at_origin()
	AirlockKit.effect_origin = previous


func _tick_at_origin() -> void:
	var src = caster if (caster != null and is_instance_valid(caster)) else null
	match kind:
		"wall":
			if ability == null or ability.regen_pct <= 0.0:
				return
			for u in _allies():
				var p: Vector3 = u.global_position
				if signf(_cross(b - a, p - a)) == _side and _seg_dist(p) <= 3.0:
					u.heal(u.max_hp * ability.regen_pct * TICK, src)
		"ring":
			if ability == null:
				return
			var share := ability.ring_heal_pct * TICK / maxf(duration, 0.1)
			for u in _allies():
				if Game.flat_dist(u.global_position, global_position) <= radius:
					u.heal(u.max_hp * share, src)
		"star":
			var haste := ability.move_speed_pct if ability != null else 0.4
			var rng := ability.beacon_range if ability != null else 14.0
			for u in _allies():
				var d := Game.flat_dist(u.global_position, global_position)
				if d <= 1.6 + u.radius and not _reached.has(u):
					_reached[u] = true
					if amount > 0.0:
						u.grant_shield(amount, 3.0, src)
						Relics.on_support(src, u, "shield")
						Game.emit_fx("shielded", u, null, {"ability": ability, "source": src})
				elif d <= rng and Construct.moving_toward(u, global_position):
					u.apply_haste(haste, 0.0, TICK + 0.15)
		"link":
			if not _target_ok() or src == null or not src.alive:
				queue_free()
				return
			target.apply_damage_cut(amount, TICK + 0.15)
			var speed := 0.0
			if src.data != null and src.data.passive != null and src.data.passive.effect == "toward_haste":
				speed = src.data.passive.move_speed_pct
			if speed > 0.0:
				target.apply_haste(speed, 0.0, TICK + 0.15)
		"fence":
			# Meridian's Toll: enemy Voyagers at the fence pay it.
			if src == null or RouteToll.passive_of(src) == null:
				return
			for e in Game.enemies_of(team):
				if is_instance_valid(e) and e.alive and e.is_champion and _seg_dist(e.global_position) <= 0.5 + e.radius:
					RouteToll.try_toll(src, e)
		"flock", "delay", "blast":
			pass
		"scales":
			_even_scales()


## Orbit Lock: drag the caster back toward its target past leash_range.
func _hold_lock(delta: float) -> void:
	var src = caster if (caster != null and is_instance_valid(caster)) else null
	if src == null or not src.alive or not _target_ok() or not target.targetable \
			or Game.in_arena(src.global_position) != Game.in_arena(target.global_position):
		if src != null:
			src.lock_time = 0.0
			src.lock_target = null
		queue_free()
		return
	var leash := ability.leash_range if ability != null else 3.0
	var to: Vector3 = target.global_position - src.global_position
	to.y = 0.0
	var gap: float = to.length() - (src.radius + target.radius) - leash
	if gap > 0.05 and not src.in_stasis():
		if src.dashing or src.knocked:
			# A dash or knockback away is pulled back the moment it ends.
			return
		var step := minf(gap, maxf(src.current_move_speed() * 2.5, 9.0) * delta)
		var from: Vector3 = src.global_position
		var dest := Game.slide_past_rocks(from, from + to.normalized() * step, src.radius)
		src.global_position = Game.clamp_near(from, dest)


## Even Scales: whoever is ahead in health share loses health (true damage)
## down to the other's share plus the gap.
func _even_scales() -> void:
	var src = caster if (caster != null and is_instance_valid(caster)) else null
	if src == null or not src.alive or not _target_ok():
		queue_free()
		return
	var mine: float = src.hp / maxf(src.max_hp, 1.0)
	var theirs: float = target.hp / maxf(target.max_hp, 1.0)
	var rate := (ability.scales_rate if ability != null else 0.24) * TICK
	if theirs > mine + amount:
		var cut: float = minf(theirs - mine - amount, rate) * target.max_hp
		target.take_damage(cut, src, Unit.DMG_TRUE)
		Game.emit_fx("ability_hit", target, null, {"ability": ability, "source": src})
	elif mine > theirs + amount:
		src.hp = maxf(1.0, src.hp - minf(mine - theirs - amount, rate) * src.max_hp)


## Flock passes run on their own clock (pass_interval), not TICK.
func _animate(delta: float) -> void:
	if kind == "flock" and not visual_only and _up:
		var interval := ability.pass_interval if ability != null else 0.25
		var total := ability.passes if ability != null else 3
		while _passes_done < total and _time >= delay + interval * (_passes_done + 1):
			_passes_done += 1
			_flock_pass()
		if _passes_done >= total:
			duration = minf(duration, _time - delay + 0.2)
	if _spin != null:
		_spin.rotation.y += delta * (1.2 if kind in ["star", "waypoint"] else 5.0)
	if kind in ["link", "lock", "scales"] and _beam != null:
		if not _target_ok() or caster == null or not is_instance_valid(caster):
			_beam.visible = false
		else:
			_aim_beam(caster.global_position + Vector3(0, 1.1, 0), target.global_position + Vector3(0, 1.1, 0))
	if kind == "homing_beacon" and not _target_ok():
		queue_free()
		return
	if kind in ["flock", "delay", "homing_beacon"] and _target_ok():
		global_position = Vector3(target.global_position.x, 0.0, target.global_position.z)
	if kind == "delay" and _spin != null:
		# The ring closes in as the strike gets nearer.
		var left := clampf(1.0 - _time / maxf(delay + duration, 0.01), 0.0, 1.0)
		_spin.scale = Vector3.ONE * lerpf(0.45, 1.0, left)
	if kind == "delay" and not visual_only and not _target_ok():
		queue_free()


func _flock_pass() -> void:
	var src = caster if (caster != null and is_instance_valid(caster)) else null
	if not _target_ok() or src == null:
		return
	AbilityRunner.hit(src, target, amount, ability)
	Game.emit_fx("ability_hit", target, null, {"ability": ability, "source": src, "pass": _passes_done})


func _raise_ring() -> void:
	var src = caster if (caster != null and is_instance_valid(caster)) else null
	for e in Game.enemies_of(team):
		if not e.is_proc_target() or not e.alive:
			continue
		var to: Vector3 = e.global_position - global_position
		to.y = 0.0
		if to.length() > radius:
			continue
		if to.length() < 0.05:
			to = Vector3(1, 0, 0)
		e.knock_to(global_position + to.normalized() * (radius + e.radius + 0.3), 14.0)
		e.mark_cc(src, 0.4, false)
	if ability != null and ability.cleanses:
		for u in _allies():
			if Game.flat_dist(u.global_position, global_position) <= radius:
				u.cleanse(0.0)


func _finish() -> void:
	# A cast later in this frame must see the expired wall as clear ground.
	_unregister_barrier()
	if kind == "star" and not visual_only and ability != null and ability.stun_duration > 0.0:
		var src = caster if (caster != null and is_instance_valid(caster)) else null
		for e in Game.enemies_of(team):
			if not e.is_proc_target() or not e.alive:
				continue
			if Game.flat_dist(e.global_position, global_position) <= ability.radius + e.radius:
				e.apply_stun(ability.stun_duration)
				e.mark_cc(src, ability.stun_duration, true)
				Game.emit_fx("stunned", e, null, {"ability": ability, "source": src})
	if kind == "delay" and not visual_only and _target_ok():
		AbilityRunner.light_delay_land(caster, target, ability, amount, _passes_done)
	if kind == "star" and AbilityFx.enabled():
		var root := AbilityFx.spawn_root(global_position, 0.8)
		if root != null:
			AbilityFx.nova(root, Vector3(0, 0.2, 0), _col, ability.radius if ability != null else 2.5)
	queue_free()


## Light Delay: one more Slip hit on the target before it lands.
func note_slip() -> void:
	_passes_done += 1
	if AbilityFx.enabled() and _spin != null:
		_spin.rotation.y += 0.6


## Live constructs of `k` built by `who`.
static func of_kind(k: String, who) -> Array:
	var out := []
	if Game.world == null:
		return out
	for n in Game.world.get_children():
		if n is Construct and n.kind == k and n.caster == who and not n.is_queued_for_deletion():
			out.append(n)
	return out


func _allies() -> Array:
	var out := []
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u.is_champion and u.team == team and not AirlockKit.separated(global_position, u.global_position):
			out.append(u)
	return out


func _target_ok() -> bool:
	return target != null and is_instance_valid(target) and target.alive


## True if `u` is walking toward `point` (its velocity, or else its move
## order, points within 60 degrees of it).
static func moving_toward(u, point: Vector3) -> bool:
	var go := Vector3.ZERO
	var v = u.get("velocity")
	if v is Vector3 and Vector3(v.x, 0.0, v.z).length() > 0.5:
		go = Vector3(v.x, 0.0, v.z)
	else:
		var mt = u.get("move_target")
		if not (mt is Vector3):
			return false
		go = Vector3(mt.x - u.global_position.x, 0.0, mt.z - u.global_position.z)
	var to := Vector3(point.x - u.global_position.x, 0.0, point.z - u.global_position.z)
	if go.length() < 0.3 or to.length() < 0.3:
		return false
	return go.normalized().dot(to.normalized()) >= 0.5


# ------------------------------------------------------------ blocking

## True if a shot of team `shot_team` moving from `from` to `to` hits an enemy
## wall, or crosses into an enemy ring from outside.
## `visual` is true for an online client's drawn shots, which stop at the
## drawn walls the same way.
static func blocks(shot_team: int, from: Vector3, to: Vector3, visual := false, attack := false) -> bool:
	for c in barriers:
		if not is_instance_valid(c) or c.visual_only != visual or not c._up:
			continue
		if c.kind == "blast":
			# Truss's Blast Wall: the first skillshot of any team, never attacks.
			if not attack and not c.spent and _segments_cross(from, to, c.a, c.b):
				c.spent = true
				if not visual:
					# Clients mark their drawn copy too (FxDirector "truss_wall_spent").
					Game.emit_fx("truss_wall_spent", null, (c.a + c.b) * 0.5, {"r": c.line_angle()})
				return true
			continue
		if c.team == shot_team:
			continue
		if c.kind == "wall":
			if c.ability != null and not c.ability.blocks_shots:
				continue
			if _segments_cross(from, to, c.a, c.b):
				return true
		elif c.kind == "ring":
			var r: float = c.radius
			if Game.flat_dist(from, c.global_position) > r and Game.flat_dist(to, c.global_position) <= r:
				return true
	return false


## A spark where a shot hit a wall (drawn on every screen, server or client).
static func spark_at(pos: Vector3, col: Color) -> void:
	if not AbilityFx.enabled():
		return
	var root := AbilityFx.spawn_root(pos, 0.5)
	if root != null:
		AbilityFx.flash(root, Vector3.ZERO, col, 0.8)


## Where a dash of team `dash_team` from `from` toward `dest` stops: just short
## of the first enemy wall that blocks dashes (Reinforced), or `dest`.
static func clip_dash(dash_team: int, from: Vector3, dest: Vector3) -> Vector3:
	var best := INF
	for c in barriers:
		if not is_instance_valid(c) or not (c.kind in ["wall", "fence", "blast"]) or not c._up:
			continue
		if c.team == dash_team and c.kind != "blast":
			continue
		if c.kind == "wall" and (c.ability == null or not c.ability.blocks_dashes):
			continue
		if _segments_cross(from, dest, c.a, c.b):
			best = minf(best, _cross_t(from, dest, c.a, c.b))
	return _stop_short(from, dest, best)


## Where a blink from `from` to `dest` stops: short of the nearest Blast Wall
## it would cross (every team), or `dest`.
static func clip_blink(from: Vector3, dest: Vector3) -> Vector3:
	var best := INF
	for c in barriers:
		if not is_instance_valid(c) or c.kind != "blast" or not c._up or c.visual_only:
			continue
		if _segments_cross(from, dest, c.a, c.b):
			best = minf(best, _cross_t(from, dest, c.a, c.b))
	return _stop_short(from, dest, best)


## Just short of fraction `t` along from -> dest (dest itself when t is INF).
static func _stop_short(from: Vector3, dest: Vector3, t: float) -> Vector3:
	if t == INF:
		return dest
	var d := dest - from
	d.y = 0.0
	var stop := from + d * maxf(0.0, t - 0.6 / maxf(d.length(), 0.6))
	return Vector3(stop.x, dest.y, stop.z)


## The wall line's heading (radians, 0..PI), so two walls can be told apart.
func line_angle() -> float:
	return fposmod(atan2(b.z - a.z, b.x - a.x), PI)


## A client's drawn Blast Wall at `mid` along heading `angle` was spent on
## the server: mark the one closest match (never two walls for one shot).
static func mark_spent_near(mid: Vector3, angle: float) -> void:
	var best: Construct = null
	var best_score := INF
	for c in barriers:
		if not is_instance_valid(c) or c.kind != "blast" or not c.visual_only or c.spent:
			continue
		var turn := absf(angle_difference(c.line_angle() * 2.0, angle * 2.0)) * 0.5
		var score := Game.flat_dist((c.a + c.b) * 0.5, mid) + turn
		if score < best_score and score < 0.6:
			best = c
			best_score = score
	if best != null:
		best.spent = true


static func _cross(u: Vector3, v: Vector3) -> float:
	return u.x * v.z - u.z * v.x


static func _segments_cross(p1: Vector3, p2: Vector3, q1: Vector3, q2: Vector3) -> bool:
	var d1 := _cross(q2 - q1, p1 - q1)
	var d2 := _cross(q2 - q1, p2 - q1)
	var d3 := _cross(p2 - p1, q1 - p1)
	var d4 := _cross(p2 - p1, q2 - p1)
	return ((d1 > 0.0) != (d2 > 0.0)) and ((d3 > 0.0) != (d4 > 0.0))


## How far along p1 -> p2 (0-1) it meets the line q1 -> q2.
static func _cross_t(p1: Vector3, p2: Vector3, q1: Vector3, q2: Vector3) -> float:
	var r := p2 - p1
	var s := q2 - q1
	var den := _cross(r, s)
	if absf(den) < 0.0001:
		return 1.0
	return clampf(_cross(q1 - p1, s) / den, 0.0, 1.0)


func seg_dist(p: Vector3) -> float:
	return _seg_dist(p)


## blast: circles along the wall as (x, z, radius) for Game's walk circles,
## so units walk round it like a row of rocks.
func walk_circles() -> PackedVector3Array:
	var out := PackedVector3Array()
	var n := maxi(2, int(ceil(Game.flat_dist(a, b) / 0.45)) + 1)
	for i in n:
		var p := a.lerp(b, float(i) / float(n - 1))
		out.append(Vector3(p.x, p.z, 0.32))
	return out


## Every standing Blast Wall's walk circles.
static func blast_circles() -> PackedVector3Array:
	var out := PackedVector3Array()
	for c in barriers:
		if is_instance_valid(c) and c.kind == "blast" and c._up and not c.is_queued_for_deletion():
			out.append_array(c.walk_circles())
	return out


func _seg_dist(p: Vector3) -> float:
	var ab := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var ap := Vector3(p.x - a.x, 0.0, p.z - a.z)
	var t := clampf(ap.dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return (ap - ab * t).length()


# ------------------------------------------------------------ visuals

func _build_visual() -> void:
	if not AbilityFx.enabled():
		return
	var rec := FxCatalog.recipe(fx_style, kind)
	_col = rec.color
	_accent = rec.accent
	var tc := Game.team_color(team)
	_root = Node3D.new()
	add_child(_root)
	_root.visible = _up or delay <= 0.0
	match kind:
		"wall":
			# Scaffold: posts every meter, two rails, glowing struts in the team color.
			var len := Game.flat_dist(a, b)
			var dir := Vector3(b.x - a.x, 0.0, b.z - a.z).normalized()
			_root.rotation.y = atan2(dir.x, dir.z) + PI / 2.0
			var n := maxi(2, int(len) + 1)
			for i in n:
				var x := -len / 2.0 + len * float(i) / float(n - 1)
				_box(Vector3(0.12, 2.0, 0.12), Vector3(x, 1.0, 0), DarkRelay.hull_mat(Color(0.25, 0.25, 0.28)))
			for y in [0.5, 1.6]:
				_box(Vector3(len, 0.1, 0.1), Vector3(0, y, 0), DarkRelay.glow_mat(_col, 2.0))
			var panel := _box(Vector3(len, 1.9, 0.04), Vector3(0, 1.0, 0), DarkRelay.glow_mat(tc, 0.6))
			var pm: StandardMaterial3D = panel.material_override
			pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			pm.albedo_color.a = 0.22
		"homing_beacon":
			var ring := MeshInstance3D.new()
			var mesh := TorusMesh.new()
			mesh.inner_radius = 0.85
			mesh.outer_radius = 0.95
			ring.mesh = mesh
			ring.material_override = DarkRelay.glow_mat(tc, 1.6)
			ring.position.y = 0.12
			_root.add_child(ring)
		"ring":
			var t := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = radius - 0.12
			tm.outer_radius = radius + 0.12
			t.mesh = tm
			t.material_override = DarkRelay.glow_mat(_col, 2.5)
			t.position.y = 0.15
			_root.add_child(t)
			var wall := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = radius
			cm.bottom_radius = radius
			cm.height = 2.0
			cm.cap_top = false
			cm.cap_bottom = false
			wall.mesh = cm
			var wm := DarkRelay.glow_mat(tc, 0.5)
			wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			wm.albedo_color.a = 0.16
			wm.cull_mode = BaseMaterial3D.CULL_DISABLED
			wall.material_override = wm
			wall.position.y = 1.0
			_root.add_child(wall)
			_spin = Node3D.new()
			_root.add_child(_spin)
			for i in 8:
				var ang := TAU * i / 8.0
				var post := _box(Vector3(0.14, 2.2, 0.14), Vector3(cos(ang) * radius, 1.1, sin(ang) * radius), DarkRelay.hull_mat(Color(0.3, 0.28, 0.2)))
				post.reparent(_spin, false)
		"star":
			_spin = Node3D.new()
			_spin.position.y = 2.2
			_root.add_child(_spin)
			for i in 4:
				var ray := _box(Vector3(0.14, 0.14, 1.1), Vector3.ZERO, DarkRelay.glow_mat(_col, 3.5))
				ray.reparent(_spin, false)
				ray.rotation.y = TAU * i / 4.0
				ray.position = Vector3(sin(ray.rotation.y), 0, cos(ray.rotation.y)) * 0.45
			var core := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.22
			sm.height = 0.44
			core.mesh = sm
			core.material_override = DarkRelay.glow_mat(Color.WHITE.lerp(_col, 0.3), 4.0)
			_spin.add_child(core)
			var r := ability.radius if ability != null else 2.5
			var ring := MeshInstance3D.new()
			var tm2 := TorusMesh.new()
			tm2.inner_radius = r - 0.06
			tm2.outer_radius = r + 0.06
			ring.mesh = tm2
			ring.material_override = DarkRelay.glow_mat(_accent, 1.8)
			ring.position.y = 0.06
			_root.add_child(ring)
		"link", "lock", "scales":
			_beam = MeshInstance3D.new()
			var cm2 := CylinderMesh.new()
			var br := 0.04
			if kind == "lock":
				br = 0.08
			elif kind == "scales":
				br = 0.03
			cm2.top_radius = br
			cm2.bottom_radius = br
			cm2.height = 1.0
			_beam.mesh = cm2
			_beam.material_override = DarkRelay.glow_mat(_col, 3.0)
			_beam.top_level = true
			_root.add_child(_beam)
		"blast":
			# Blast Wall: riveted steel panels with hazard stripes, slammed up
			# out of the deck, and a team band at the foot.
			var blen := Game.flat_dist(a, b)
			var bdir := Vector3(b.x - a.x, 0.0, b.z - a.z).normalized()
			_root.rotation.y = atan2(bdir.x, bdir.z) + PI / 2.0
			var panels := maxi(3, int(round(blen / 1.25)))
			var pw := blen / float(panels)
			for i in panels:
				var x := -blen / 2.0 + pw * (float(i) + 0.5)
				var h := 1.9 if i % 2 == 0 else 2.2
				_box(Vector3(pw - 0.06, h, 0.28), Vector3(x, h / 2.0, 0), DarkRelay.hull_mat(Color(0.24, 0.42, 0.32)))
				for k in 2:
					var stripe := _box(Vector3(pw * 0.7, 0.14, 0.3), Vector3(x, 0.45 + k * 0.9, 0), DarkRelay.glow_mat(_accent, 1.6))
					stripe.rotation.z = 0.5
			_box(Vector3(blen, 0.12, 0.42), Vector3(0, 0.06, 0), DarkRelay.glow_mat(tc, 1.4))
			_box(Vector3(blen, 0.08, 0.32), Vector3(0, 2.0, 0), DarkRelay.glow_mat(_col, 2.2))
		"fence":
			# Survey fence: short stakes, a taut glowing line between them and
			# hazard tape low down, in the builder's colors (no panel: shots pass).
			var flen := Game.flat_dist(a, b)
			var fdir := Vector3(b.x - a.x, 0.0, b.z - a.z).normalized()
			_root.rotation.y = atan2(fdir.x, fdir.z) + PI / 2.0
			var fn := maxi(2, int(flen / 0.8) + 1)
			for i in fn:
				var x := -flen / 2.0 + flen * float(i) / float(fn - 1)
				_box(Vector3(0.1, 1.1, 0.1), Vector3(x, 0.55, 0), DarkRelay.hull_mat(Color(0.3, 0.32, 0.4)))
				_box(Vector3(0.14, 0.08, 0.14), Vector3(x, 1.12, 0), DarkRelay.glow_mat(_accent, 3.0))
			for y in [0.35, 0.95]:
				_box(Vector3(flen, 0.05, 0.05), Vector3(0, y, 0), DarkRelay.glow_mat(_col, 2.4))
			_box(Vector3(flen, 0.12, 0.02), Vector3(0, 0.65, 0), DarkRelay.glow_mat(tc, 1.6))
		"waypoint":
			# A surveyor's marker: a tripod, a spinning diamond and a ground ring.
			for i in 3:
				var ang := TAU * i / 3.0
				var leg := _box(Vector3(0.06, 1.3, 0.06), Vector3(cos(ang) * 0.25, 0.6, sin(ang) * 0.25), DarkRelay.hull_mat(Color(0.3, 0.32, 0.4)))
				leg.rotation = Vector3(sin(ang) * 0.3, 0, -cos(ang) * 0.3)
			_spin = Node3D.new()
			_spin.position.y = 1.45
			_root.add_child(_spin)
			var dm := MeshInstance3D.new()
			var pr := PrismMesh.new()
			pr.size = Vector3(0.3, 0.28, 0.3)
			dm.mesh = pr
			dm.material_override = DarkRelay.glow_mat(_col, 3.5)
			_spin.add_child(dm)
			var dm2 := MeshInstance3D.new()
			dm2.mesh = pr
			dm2.material_override = DarkRelay.glow_mat(_col, 3.5)
			dm2.rotation.x = PI
			dm2.position.y = -0.28
			_spin.add_child(dm2)
			var wring := MeshInstance3D.new()
			var wtm := TorusMesh.new()
			wtm.inner_radius = 0.6
			wtm.outer_radius = 0.7
			wring.mesh = wtm
			wring.material_override = DarkRelay.glow_mat(tc, 2.0)
			wring.position.y = 0.05
			_root.add_child(wring)
		"delay":
			# Light Delay: a red-shifted ring of light around the target that
			# closes in, with three streaks pointing at where she will land.
			_spin = Node3D.new()
			_spin.position.y = 0.08
			_root.add_child(_spin)
			var rim := MeshInstance3D.new()
			var rt := TorusMesh.new()
			rt.inner_radius = 1.5
			rt.outer_radius = 1.65
			rim.mesh = rt
			rim.material_override = DarkRelay.glow_mat(_col, 3.0)
			_spin.add_child(rim)
			for i in 3:
				var ang := TAU * i / 3.0
				var st := _box(Vector3(0.08, 0.04, 0.7), Vector3(cos(ang) * 1.9, 0.0, sin(ang) * 1.9), DarkRelay.glow_mat(_accent, 2.4))
				st.reparent(_spin, false)
				st.rotation.y = -ang + PI / 2.0
			var col := _box(Vector3(0.05, 2.4, 0.05), Vector3(0, 1.2, 0), DarkRelay.glow_mat(Color(_col, 0.8), 2.0))
			col.reparent(_spin, false)
		"flock":
			_spin = Node3D.new()
			_spin.position.y = 1.1
			_root.add_child(_spin)
			for i in 6:
				var ang := TAU * i / 6.0
				var dr := _box(Vector3(0.18, 0.08, 0.26), Vector3(cos(ang) * 1.1, sin(ang * 2.0) * 0.25, sin(ang) * 1.1), DarkRelay.hull_mat(Color(0.08, 0.08, 0.1)))
				dr.reparent(_spin, false)
				dr.rotation.y = -ang
				var eye := _box(Vector3(0.05, 0.05, 0.05), Vector3(0, 0.03, 0.13), DarkRelay.glow_mat(tc, 3.0))
				eye.reparent(dr, false)


func _box(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	_root.add_child(mi)
	return mi


func _aim_beam(p: Vector3, q: Vector3) -> void:
	var d := q - p
	var l := d.length()
	if l < 0.05:
		_beam.visible = false
		return
	_beam.visible = true
	var up := d / l
	var x := up.cross(Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(up).normalized()
	_beam.global_transform = Transform3D(Basis(x, up * l, z), (p + q) * 0.5)
