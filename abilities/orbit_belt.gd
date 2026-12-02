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
## The server (and offline play) runs the logic. An online client builds a
## visual_only copy whose state follows the owner's passive events
## ("belt_break", "belt_lend", "belt_grow"; apply_event()). Its drawn shots
## stop at drawn shards the same way, without breaking them: only the
## server's event does that.

## Shots wider than this (fronts like Ion Storm) roll through the belt.
const MAX_SHOT_WIDTH := 2.5

## Every live belt, for blocks().
static var belts: Array = []

var owner_unit = null
var host = null
var team := 0
var count := 3
var radius := 1.5
var regrow_time := 8.0
var visual_only := false
var fx_style := ""
## Match time each normal shard regrows at (0 = whole).
var _regrow_at: Array = []
var _lend_until := 0.0
var _big_until := 0.0
var _big_count := 8
var _big_radius := 3.0
var _big_left := 0
var _spin := 0.0
var _was_up := true
var _root: Node3D
var _shards: Array = []
var _big_shards: Array = []
var _ring: MeshInstance3D
var _col := Color(0.66, 0.85, 1.0)
var _accent := Color.WHITE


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
		_root.queue_free()
		_root = null


## Sets up a belt for `champ` from its passive (PassiveData with effect
## "orbit_belt") and adds it as the champion's child.
static func attach(champ, p: PassiveData) -> OrbitBelt:
	var b := OrbitBelt.new()
	b.owner_unit = champ
	b.host = champ
	b.team = champ.team
	b.count = maxi(1, p.count)
	b.radius = p.belt_radius
	b.regrow_time = p.regrow_time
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


## Heliopause: `shards` shards on a ring `r` out for `secs` seconds.
func grow(shards: int, r: float, secs: float) -> void:
	_big_count = maxi(1, shards)
	_big_left = _big_count
	_big_radius = r
	_big_until = Game.match_time + secs
	_rebuild_big()
	if not visual_only:
		_event("belt_grow", current_host(), {"dur": secs, "n": _big_left, "r": r})


## Owner died or respawned: every shard whole, nothing lent or grown.
func reset() -> void:
	_regrow_at.fill(0.0)
	_lend_until = 0.0
	_big_until = 0.0
	host = owner_unit


## Breaks one shard (the big ring's while it lasts).
func break_one(at: Vector3) -> void:
	if is_big():
		_big_left = maxi(0, _big_left - 1)
	else:
		var rt := regrow_time
		if not visual_only and owner_unit != null and is_instance_valid(owner_unit) and owner_unit.has_method("passive_value"):
			# Talents can shorten it (passive_mods "regrow_time").
			rt = maxf(1.0, owner_unit.passive_value("regrow_time"))
		for i in _regrow_at.size():
			if _regrow_at[i] <= Game.match_time:
				_regrow_at[i] = Game.match_time + rt
				break
	_spark(at)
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
		_big_left = clampi(n, 0, _big_count)
		return
	var whole := alive_count()
	for i in _regrow_at.size():
		if whole > n and _regrow_at[i] <= Game.match_time:
			_regrow_at[i] = Game.match_time + regrow_time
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
		var r: float = b.active_radius() + half_w
		if Game.flat_dist(from, c) <= r:
			continue
		if _seg_dist(c, from, to) > r:
			continue
		if not visual:
			b.break_one(to)
		return true
	return false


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
	for i in _big_shards.size():
		var s: Node3D = _big_shards[i]
		s.visible = big and i < _big_left
		if not s.visible:
			continue
		var ang := -_spin + TAU * float(i) / float(_big_shards.size())
		s.position = Vector3(cos(ang) * _big_radius, 1.0 + sin(_spin * 2.0 + i) * 0.15, sin(ang) * _big_radius)
		s.rotation.y = -ang
	if _ring != null:
		_ring.visible = big
		if big:
			_ring.scale = Vector3.ONE * _big_radius


func _build_visual() -> void:
	if not AbilityFx.enabled():
		return
	var rec := FxCatalog.recipe(fx_style)
	_col = rec.color
	_accent = rec.accent
	_root = Node3D.new()
	_root.name = "OrbitBeltShards"
	var world = Game.world
	if world != null and is_instance_valid(world) and world.is_inside_tree():
		# Deferred: the world may be busy adding Oort right now.
		world.add_child.call_deferred(_root)
	else:
		add_child(_root)
	for i in count:
		_shards.append(_make_shard(1.0))
	_rebuild_big()
	_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.97
	tm.outer_radius = 1.03
	_ring.mesh = tm
	var rm := DarkRelay.glow_mat(Game.team_color(team).lerp(_col, 0.5), 1.4)
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.albedo_color.a = 0.5
	_ring.material_override = rm
	_ring.position.y = 0.08
	_ring.visible = false
	_root.add_child(_ring)


func _rebuild_big() -> void:
	if _root == null:
		return
	while _big_shards.size() < _big_count:
		_big_shards.append(_make_shard(0.8))


## One drifting ice shard: a long crystal with a bright core and a small
## team-colored chip, so allies and enemies read whose belt it is.
func _make_shard(size: float) -> Node3D:
	var s := Node3D.new()
	_root.add_child(s)
	var ice := DarkRelay.glow_mat(_col, 1.6)
	ice.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ice.albedo_color.a = 0.8
	var body := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(0.22, 0.42, 0.16) * size
	body.mesh = pm
	body.material_override = ice
	s.add_child(body)
	var tip := MeshInstance3D.new()
	var pm2 := PrismMesh.new()
	pm2.size = Vector3(0.2, 0.3, 0.14) * size
	tip.mesh = pm2
	tip.material_override = ice
	tip.rotation.z = PI
	tip.position.y = -0.34 * size
	s.add_child(tip)
	var chip := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.06, 0.06, 0.06) * size
	chip.mesh = bm
	chip.material_override = DarkRelay.glow_mat(Game.team_color(team), 3.0)
	chip.position = Vector3(0, -0.12 * size, 0.08 * size)
	s.add_child(chip)
	return s


func _spark(at: Vector3) -> void:
	if not AbilityFx.enabled():
		return
	var root := AbilityFx.spawn_root(Vector3(at.x, 1.0, at.z), 0.6)
	if root != null:
		AbilityFx.flash(root, Vector3.ZERO, _col.lerp(Color.WHITE, 0.4), 0.9)
