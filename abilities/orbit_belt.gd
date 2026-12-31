class_name OrbitBelt
extends Node3D
## Shards that orbit a unit and stop enemy skillshots (Oort's Belt), in one
## reusable script so a later Voyager can carry a belt too. Every champion
## whose passive effect is "orbit_belt" gets one as a child (so it hides in
## fog with its owner).
##
## Normally `count` shards circle `radius` meters out from the host: the
## owner, or an ally it was lent to (lend()). An enemy skillshot that crosses
## into the ring from outside breaks one shard and stops (blocks()); a broken
## shard regrows after regrow_time seconds. grow() swaps in a bigger ring for
## a while (Heliopause) with its own shards, which don't regrow; when it ends
## the normal shards are back as they were.
##
## Homing ability shots (SignalHop) break shards the same way. A basic attack
## does too when a Voyager fires it at a Voyager on the belt's side, at most
## one every attack_gap seconds (blocks_attack()), so attacks alone never use
## up the shards kept for skillshots. Other attacks (towers, minions) pass.
##
## The server (and offline play) runs the logic. An online client builds a
## visual_only copy whose state follows the owner's passive events
## ("belt_break", "belt_lend", "belt_grow"; apply_event()). Its drawn shots
## stop at drawn shards the same way, without breaking them: only the
## server's event does that.

## Shots wider than this (fronts like Ion Storm) roll through the belt.
const MAX_SHOT_WIDTH := 2.5
## How far round from its shard the middle of each tail is (radians).
const TAIL := -0.45
const BIG_TAIL := 0.3
## Ice, snow and chips: Oort's effects.
const Oort := preload("res://visuals/fx_kits/oort.gd")

## Every live belt, for blocks().
static var belts: Array = []

var owner_unit = null
var host = null
var team := 0
var count := 3
var radius := 1.5
var regrow_time := 8.0
## Seconds between two basic attacks the belt stops (0 = stops none), and the
## same while the big ring is up.
var attack_gap := 0.0
var visual_only := false
var fx_style := ""
## Match time each normal shard regrows at (0 = whole).
var _regrow_at: Array = []
var _lend_until := 0.0
var _big_until := 0.0
var _big_count := 8
var _big_radius := 3.0
var _big_left := 0
var _big_attack_gap := 0.0
## Match time the belt last stopped a basic attack.
var _attack_at := -INF
var _spin := 0.0
var _was_up := true
var _root: Node3D
var _shards: Array = []
var _big_shards: Array = []
## The cold light each shard trails, small belt and big.
var _tails: StrandFx.Strands
var _big_tails: StrandFx.Strands
## Heliopause's floor and curtain, and how far out its shards have flown.
var _edge: Node3D
var _reach := 1.5
var _col := Color(0.66, 0.85, 1.0)


func _ready() -> void:
	top_level = true
	_regrow_at.resize(count)
	_regrow_at.fill(0.0)
	if fx_style == "" and owner_unit != null and is_instance_valid(owner_unit):
		fx_style = "passive:" + FxCatalog.champion_id(owner_unit)
	belts.append(self)
	_build_visual()


func _exit_tree() -> void:
	belts.erase(self)
	if _root != null and is_instance_valid(_root) and _root.get_parent() != self:
		if _root.get_parent() == null:
			_root.free()
		else:
			_root.queue_free()
		_root = null


## Sets up a belt for `champ` from its passive (PassiveData with effect
## "orbit_belt") and adds it as the champion's child.
## Without `shards` it only ever holds Heliopause's ring (WiretapLoan).
static func attach(champ, p: PassiveData, shards := true) -> OrbitBelt:
	var b := OrbitBelt.new()
	b.owner_unit = champ
	b.host = champ
	b.team = champ.team
	b.count = maxi(1, p.count) if shards else 0
	if not shards:
		b.fx_style = "passive:oort"
	b.radius = p.belt_radius
	b.regrow_time = p.regrow_time
	b.attack_gap = p.belt_attack_gap
	b.visual_only = champ.puppet
	b.name = "OrbitBelt"
	champ.add_child(b)
	return b


# ------------------------------------------------------------ state

## Who the belt circles right now: the ally it was lent to while that lasts
## (and the ally lives), otherwise its owner.
func current_host():
	if _lend_until > Game.match_time and host != null and is_instance_valid(host) and host.alive:
		return host
	return owner_unit


func is_big() -> bool:
	return _big_until > Game.match_time


func active_radius() -> float:
	return _big_radius if is_big() else radius


## Shards that can still stop a shot.
func alive_count() -> int:
	if is_big():
		return _big_left
	var n := 0
	for t in _regrow_at:
		if t <= Game.match_time:
			n += 1
	return n


func is_up() -> bool:
	return owner_unit != null and is_instance_valid(owner_unit) and owner_unit.alive


func center() -> Vector3:
	var h = current_host()
	if h == null or not is_instance_valid(h):
		return global_position
	return Vector3(h.global_position.x, 0.0, h.global_position.z)


## Lend Belt: the belt circles `ally` for `secs` seconds.
func lend(ally, secs: float) -> void:
	host = ally
	_lend_until = Game.match_time + secs
	if not visual_only:
		_event("belt_lend", ally, {"dur": secs})


## Heliopause: `shards` shards on a ring `r` out for `secs` seconds, stopping
## a basic attack every `gap` seconds (0 = none).
func grow(shards: int, r: float, secs: float, gap := 0.0) -> void:
	_big_attack_gap = gap
	_big_count = maxi(1, shards)
	_big_left = _big_count
	_big_radius = r
	_big_until = Game.match_time + secs
	_rebuild_big()
	_bloom(secs)
	if not visual_only:
		_event("belt_grow", current_host(), {"dur": secs, "n": _big_left, "r": r})


## Owner died or respawned: every shard whole, nothing lent or grown.
func reset() -> void:
	_regrow_at.fill(0.0)
	_lend_until = 0.0
	_big_until = 0.0
	_attack_at = -INF
	host = owner_unit


## The puppet survives a seek, but its world-owned drawing does not.
## A second seek can even arrive before the deferred join of the first.
func rewind() -> void:
	reset()
	_was_up = is_up()
	_spin = 0.0
	_big_left = 0
	_reach = radius
	if is_instance_valid(_root) and not _root.is_queued_for_deletion():
		if _root.get_parent() == null:
			_root.free()
		else:
			_root.queue_free()
	_root = null
	_edge = null
	_tails = null
	_big_tails = null
	_shards.clear()
	_big_shards.clear()
	# Unlike _ready, rewind runs after the world finished adding puppets.
	# A paused jump to zero can finish before deferred calls run.
	_build_visual(true)
	_process(0.0)


## Restore a recorded passive without playing another shatter or cast.
func restore_event(ev: Dictionary) -> void:
	if ev.pe != "belt_break":
		apply_event(ev)
		if ev.pe == "belt_grow":
			_reach = _big_radius
	elif is_big():
		_big_left = clampi(int(ev.n), 0, _big_count)
	else:
		# Each surviving break represents one seed with its own deadline.
		for i in _regrow_at.size():
			if _regrow_at[i] <= Game.match_time:
				_regrow_at[i] = Game.match_time + float(ev.dur)
				break
	_process(0.0)


## Breaks one shard (the big ring's while it lasts).
func break_one() -> void:
	if is_big():
		_big_left = maxi(0, _big_left - 1)
		_shatter(_big_shards, _big_left)
	else:
		var rt := regrow_time
		if not visual_only and owner_unit != null and is_instance_valid(owner_unit) and owner_unit.has_method("passive_value"):
			# Talents can shorten it (passive_mods "regrow_time").
			rt = maxf(1.0, owner_unit.passive_value("regrow_time"))
		for i in _regrow_at.size():
			if _regrow_at[i] <= Game.match_time:
				_regrow_at[i] = Game.match_time + rt
				_shatter(_shards, i)
				break
	if not visual_only:
		_event("belt_break", current_host(), {"n": alive_count()})


## Online: follows the owner's passive event `ev` (FxDirector.play).
func apply_event(ev: Dictionary) -> void:
	var pe: String = ev.get("pe", "")
	var tgt = ev.get("tgt")
	match pe:
		"belt_lend":
			lend(tgt, float(ev.get("dur", 4.0)))
		"belt_grow":
			grow(int(ev.get("n", 8)), float(ev.get("r", 3.0)), float(ev.get("dur", 5.0)))
		"belt_break":
			_set_alive(int(ev.get("n", 0)))


## Makes exactly `n` shards whole (the server's count wins over the drawn one).
func _set_alive(n: int) -> void:
	if is_big():
		var had := _big_left
		_big_left = clampi(n, 0, _big_count)
		for i in range(_big_left, had):
			_shatter(_big_shards, i)
		return
	var whole := alive_count()
	for i in _regrow_at.size():
		if whole > n and _regrow_at[i] <= Game.match_time:
			_regrow_at[i] = Game.match_time + regrow_time
			_shatter(_shards, i)
			whole -= 1
		elif whole < n and _regrow_at[i] > Game.match_time:
			_regrow_at[i] = 0.0
			whole += 1


func _event(pe: String, tgt, extra: Dictionary) -> void:
	var info := {"effect": pe, "target": tgt}
	info.merge(extra)
	Game.emit_fx("passive", owner_unit, null, info)


# ------------------------------------------------------------ blocking

## True if a shot of team `shot_team` (half-width `half_w`) moving from
## `from` to `to` crosses into an enemy belt that has a shard left; that
## shard breaks (unless `visual`, an online client's drawn shot, which only
## stops at drawn belts).
static func blocks(shot_team: int, from: Vector3, to: Vector3, half_w: float, visual := false) -> bool:
	if half_w * 2.0 > MAX_SHOT_WIDTH:
		return false
	for b in belts:
		if not is_instance_valid(b) or b.team == shot_team or b.visual_only != visual or not b.is_up():
			continue
		if b.alive_count() <= 0:
			continue
		var c: Vector3 = b.center()
		if not _enters(c, b.active_radius() + half_w, from, to):
			continue
		b._stop(to)
		if not visual:
			b.break_one()
		return true
	return false


## True if a basic attack by `source` at `target` moving from `from` to `to`
## crosses into the belt of an enemy of `source` that can stop it; a shard
## breaks. Only a Voyager's attack on a Voyager of the belt's own team counts,
## so standing beside minions doesn't cost anyone last hits. A decoy counts as
## the Voyager it copies, or the belt would give it away.
static func blocks_attack(source, target, from: Vector3, to: Vector3) -> bool:
	if not _is_voyager(source) or not _is_voyager(target):
		return false
	for b in belts:
		if not is_instance_valid(b) or b.visual_only or b.team != target.team or b.team == source.team or not b.is_up():
			continue
		if b.alive_count() <= 0 or not b.attack_ready():
			continue
		if not _enters(b.center(), b.active_radius(), from, to):
			continue
		b._attack_at = Game.match_time
		b._stop(to)
		b.break_one()
		# Online clients' drawn copy of the attack must not land.
		Game.emit_fx("belt_stop", target, null, {"source": source})
		return true
	return false


## An online client's drawn attack that the server says a belt stopped: true
## (with the burst) once it crosses into a drawn belt on `target`'s side.
static func stops_drawn(target, from: Vector3, to: Vector3) -> bool:
	for b in belts:
		if is_instance_valid(b) and b.visual_only and b.team == target.team and b.is_up() \
				and _enters(b.center(), b.active_radius(), from, to):
			b._stop(to)
			return true
	return false


## True once enough time has passed since the last basic attack it stopped.
func attack_ready() -> bool:
	var gap := _big_attack_gap if is_big() else attack_gap
	return gap > 0.0 and Game.match_time - _attack_at >= gap


static func _is_voyager(u) -> bool:
	return u != null and is_instance_valid(u) and (u.is_champion or u is Decoy)


## True if the step from `from` to `to` enters the circle `r` around `c`.
static func _enters(c: Vector3, r: float, from: Vector3, to: Vector3) -> bool:
	return Game.flat_dist(from, c) > r and _seg_dist(c, from, to) <= r


static func _seg_dist(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var ap := Vector3(p.x - a.x, 0.0, p.z - a.z)
	var t := clampf(ap.dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return (ap - ab * t).length()


# ------------------------------------------------------------ visuals

func _process(delta: float) -> void:
	var up := is_up()
	if up and not _was_up:
		# Back from the dead: a whole belt.
		reset()
	_was_up = up
	global_position = center()
	if _root == null:
		return
	# The shards are drawn in the world, not under Oort, so a lent belt
	# shows or hides with the ally it circles, never with Oort; nobody sees
	# a belt on someone they can't see.
	if _root.is_inside_tree():
		_root.global_position = global_position
	_root.visible = up and AbilityFx.viewer_sees(current_host())
	_spin += delta * (2.6 if is_big() else 1.1)
	var big := is_big()
	var n := _shards.size()
	for i in n:
		var s: Node3D = _shards[i]
		s.visible = not big
		if big:
			continue
		var ang := _spin + TAU * float(i) / float(n)
		s.position = Vector3(cos(ang) * radius, 1.15 + sin(_spin * 1.7 + i * 2.1) * 0.12, sin(ang) * radius)
		s.rotation.y = -ang
		s.rotation.x += delta * 1.5
		var left: float = _regrow_at[i] - Game.match_time if i < _regrow_at.size() else 0.0
		if left > 0.0:
			# Regrowing: a faint seed that swells back to full size.
			var f := clampf(1.0 - left / maxf(regrow_time, 0.1), 0.0, 1.0)
			s.scale = Vector3.ONE * lerpf(0.15, 0.6, f)
		else:
			s.scale = s.scale.lerp(Vector3.ONE, minf(1.0, delta * 8.0))
	# Heliopause throws the shards out from the small belt.
	_reach = move_toward(_reach, _big_radius, delta * 7.0) if big else radius
	for i in _big_shards.size():
		var s: Node3D = _big_shards[i]
		s.visible = big and i < _big_left
		if not s.visible:
			continue
		var ang := -_spin + TAU * float(i) / float(_big_shards.size())
		s.position = Vector3(cos(ang) * _reach, 1.0 + sin(_spin * 2.0 + i) * 0.15, sin(ang) * _reach)
		s.rotation.y = -ang
	_tail(_tails, _shards, radius, -_spin, TAIL, not big)
	_tail(_big_tails, _big_shards, _reach, _spin, BIG_TAIL, big)
	if not big and _edge != null:
		_edge.queue_free()
		_edge = null


func _build_visual(immediate := false) -> void:
	if not AbilityFx.enabled():
		return
	var rec := FxCatalog.recipe(fx_style, "", self)
	_col = rec.color
	_root = Node3D.new()
	_root.name = "OrbitBeltShards"
	var world = Game.world
	if world != null and is_instance_valid(world) and world.is_inside_tree():
		if immediate:
			_join(world)
		else:
			# Deferred: the world may be busy adding Oort right now.
			_join.call_deferred(world)
	else:
		add_child(_root)
	_add_shards(_shards, count, 1.0)
	_rebuild_big()
	_tails = _add_tails(count, 0.8, TAIL)


## Puts the shards in the world, unless the belt left before they got there.
func _join(world: Node) -> void:
	if _root != null and _root.get_parent() == null:
		world.add_child(_root)


func _rebuild_big() -> void:
	if _root == null:
		return
	if _big_shards.size() >= _big_count:
		return
	_add_shards(_big_shards, _big_count - _big_shards.size(), 0.8)
	if _big_tails != null:
		_big_tails.queue_free()
	_big_tails = _add_tails(_big_shards.size(), 0.5, BIG_TAIL)


## The shards share their meshes and materials. Only the nodes animate.
func _add_shards(shards: Array, amount: int, size: float) -> void:
	var rec := FxCatalog.recipe(fx_style, "", self)
	var kit := FxKit.for_rec(rec)
	for i in amount:
		var s := Node3D.new()
		_root.add_child(s)
		var ice := kit.model("shard", Game.team_color(team), rec) if kit != null else null
		if ice == null:
			ice = KitProps.build("oort_shard", _col, Game.team_color(team))
		ice.scale = Vector3.ONE * size
		s.add_child(ice)
		shards.append(s)


## One tail for each of `amount` shards, `wide` radians long, its middle `off`
## radians round from the shard.
func _add_tails(amount: int, wide: float, off: float) -> StrandFx.Strands:
	var lines := []
	for i in amount:
		lines.append([_tail_at(i, amount, off), 0.0, 0.3])
	var out := StrandFx.up(_root, StrandFx.arc(wide), Oort.COLD, lines, 60000.0, {"wisp": 0.25, "strength": 0.75})
	out.custom_aabb = AABB(Vector3(-1.2, -1, -1.2), Vector3(2.4, 2, 2.4))
	return out


static func _tail_at(i: int, amount: int, off: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI / 2.0 - TAU * i / amount - off), Vector3.ZERO)


## Turns `tails` with their shards, `r` out, and hides those of broken ones.
func _tail(tails: StrandFx.Strands, shards: Array, r: float, turn: float, off: float, on: bool) -> void:
	if tails == null:
		return
	tails.visible = on
	if not on:
		return
	tails.transform = Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(Vector3(r, 1.0, r)), Vector3(0, 1.05, 0))
	var n := tails.multimesh.instance_count
	for i in n:
		var whole: bool = shards[i].visible and shards[i].scale.x > 0.7
		tails.multimesh.set_instance_transform(i, _tail_at(i, n, off) if whole else Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))


## Heliopause opening: snow rolls out to the new ring and a curtain of cold
## light hangs there for as long as the shards do.
func _bloom(secs: float) -> void:
	if _root == null:
		return
	if _edge != null:
		_edge.queue_free()
	_edge = Node3D.new()
	_root.add_child(_edge)
	var rec := FxCatalog.recipe("oort:R", "", self)
	var floor_mat := AbilityFx.ground_decal(_edge, Vector3.ZERO, rec, _big_radius, rec.color, rec.ground)
	AbilityFx.mark_zone(floor_mat, team, null)
	floor_mat.set_shader_parameter("edge_color", rec.color.darkened(0.25))
	floor_mat.set_shader_parameter("edge_width", 0.025)
	floor_mat.set_shader_parameter("intensity", 0.45)
	VeilFx.raise(_edge, ["2F9DB4", "B8F1FF", "FFFFFF"], _big_radius * 0.97, 1.5, secs,
		{"spin": -0.9, "climb": 0.4, "cover": 0.5, "thick": 0.42, "glow": 0.5, "flare": 0.05, "grain": Vector2(2.2, 0.7)})
	if AbilityFx.viewer_sees(current_host()):
		Oort.snow(_edge, PuffFx.ring(18, _big_radius * 0.35, 0.8, _big_radius * 1.9, 0.6), 0.9, 0.6)


## A shard breaking where it flies.
func _shatter(shards: Array, i: int) -> void:
	if i < shards.size() and AbilityFx.viewer_sees(current_host()):
		# The shards join the world a frame after the belt does.
		var s: Node3D = shards[i]
		_burst(s.global_position if s.is_inside_tree() else center() + Vector3.UP, 7, 0.45)


## An enemy shot bursting on the belt at `at`.
func _stop(at: Vector3) -> void:
	if AbilityFx.enabled() and AbilityFx.viewer_sees(current_host()):
		_burst(Vector3(at.x, 1.0, at.z), 9, 0.7)


func _burst(at: Vector3, count: int, size: float) -> void:
	var root := AbilityFx.spawn_root(at, 1.1)
	if root == null:
		return
	AbilityFx.flash(root, Vector3.ZERO, _col.lerp(Color.WHITE, 0.4), size, 0.16)
	Oort.chips(root, count, Vector3.ZERO, {"size": 0.2 * size + 0.3, "out": 3.4, "deck": 0.05 - at.y})
	var puffs := PuffFx.ring(7, 0.1, size, 2.2, 0.6)
	Oort.snow(root, puffs, 0.7, 0.6)
