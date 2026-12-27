class_name LineHazard
extends Node3D
## A line drawn on the ground from `a` to `b`, `width` wide, that lasts
## `duration` seconds and does something to whoever stands on it. One
## reusable class for every lingering line, so a later Voyager can make a new
## one by setting fields instead of writing a new node:
##   enemy_slow_pct   enemies on it are slowed, for slow_linger s after they
##                    step off (Comet's frozen Long Burn path, Magnetar's Field
##                    Line, Meridian's Prime Meridian).
##   ally_damage_cut  allied Voyagers on it take that much less damage (Draw Route).
##   ally_haste       allied Voyagers on it move that much faster. A caster
##                    whose passive effect is "route_haste" (Meridian's Mapped)
##                    adds its passive's move_speed_pct to all of its lines.
##   cross_shield     the first time each allied Voyager touches it, it gets
##                    this shield for shield_duration s, and with cross_cleanse
##                    is cleansed first (Prime Meridian).
##   burst_damage     once, burst_delay s after it is drawn, every enemy on it
##                    is hit for this much (its ability's hit, Prime Meridian).
## Every line of a caster whose passive tolls (Meridian's Mapped with
## toll_damage) also tolls enemy Voyagers on it (RouteToll).
## `look` picks how it is drawn: "frost", "field", "route" or "meridian" (any
## other value gets the plain ribbon). Colors come from the ability's recipe
## in visuals/fx_catalog.gd. Online, the server runs the logic and clients
## build it with visual_only (drawn, no effect) from a "line" effect
## (DedicatedServer._collect_effects / ClientWorld._on_effects).

const TICK := 0.2

## Every live line (server and offline), for bots and tests.
static var live: Array = []

var caster = null
var team := 0
var ability: AbilityData = null
var a := Vector3.ZERO
var b := Vector3.ZERO
var width := 1.2
var duration := 3.0
var look := ""
var fx_style := ""
var visual_only := false

var enemy_slow_pct := 0.0
var slow_linger := 0.6
var ally_damage_cut := 0.0
var ally_haste := 0.0
var cross_shield := 0.0
var cross_cleanse := false
var shield_duration := 2.5
var burst_damage := 0.0
var burst_delay := 0.5
var _burst_done := false
## A Voyager's own effects (FxKit.dress) draw this line, its burst too.
var _own_look := false
var _lit_partner: WeakRef
var _lit_ribbon: MeshInstance3D
var _lit_next_update := 0.0

var _time := 0.0
var _next_tick := 0.0
## Units that already got this line's once-only effect (cross_shield) or
## were already marked for crowd control credit.
var _touched := {}
var _root: Node3D
var _fade_mats: Array = []
var _scroll: Array = []
var _col := Color.WHITE
var _accent := Color.WHITE


func _ready() -> void:
	if fx_style == "" and caster != null and is_instance_valid(caster) and ability != null:
		fx_style = FxCatalog.key_for(caster, ability)
	a.y = 0.0
	b.y = 0.0
	global_position = (a + b) * 0.5
	if not visual_only:
		live.append(self)
	_build_visual()
	if look == "route" and AbilityFx.enabled():
		add_to_group(&"bond_route_visuals")


func _exit_tree() -> void:
	live.erase(self)


func _process(delta: float) -> void:
	_time += delta
	if not visual_only:
		while _time >= _next_tick:
			_next_tick += TICK
			_tick()
	if _lit_partner != null and _time >= _lit_next_update:
		_update_lit_route()
	_animate(delta)
	if _time >= duration:
		queue_free()


## Seconds left, for an online client joining partway.
func time_left() -> float:
	return maxf(0.0, duration - _time)


func length() -> float:
	return Game.flat_dist(a, b)


## Ground distance from `p` to the line (0 on it).
func seg_dist(p: Vector3) -> float:
	var ab := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var ap := Vector3(p.x - a.x, 0.0, p.z - a.z)
	var t := clampf(ap.dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return (ap - ab * t).length()


## True if unit `u` stands on the line.
func touches(u) -> bool:
	var r: float = u.radius if "radius" in u else 0.4
	return seg_dist(u.global_position) <= width * 0.5 + r * 0.6


## The live lines of `team` that `u` stands on.
static func lines_under(u, of_team: int) -> Array:
	var out := []
	for l in live:
		if is_instance_valid(l) and l.team == of_team and l.touches(u):
			out.append(l)
	return out


# ------------------------------------------------------------ logic

func _tick() -> void:
	var previous = AirlockKit.effect_origin
	AirlockKit.effect_origin = global_position
	_tick_at_origin()
	AirlockKit.effect_origin = previous


func _tick_at_origin() -> void:
	var src = caster if (caster != null and is_instance_valid(caster)) else null
	var haste := ally_haste
	if src != null and src.get("data") != null and src.data.passive != null and src.data.passive.effect == "route_haste":
		haste = maxf(haste, src.data.passive.move_speed_pct)
	for u in Game.units:
		if not is_instance_valid(u) or not u.alive or u.is_structure or u.is_ward:
			continue
		if not touches(u):
			continue
		if u.team == team:
			if not u.is_champion:
				continue
			if ally_damage_cut > 0.0:
				u.apply_damage_cut(ally_damage_cut, TICK + 0.2)
			var speed_bonus := haste + LoreBondsA.route_bonus(self, u)
			if speed_bonus > 0.0:
				u.apply_haste(speed_bonus, 0.0, TICK + 0.3)
			if cross_shield > 0.0 and not _touched.has(u):
				_touched[u] = true
				if cross_cleanse:
					u.cleanse(0.0)
				var amt: float = AbilityRunner.ally_amount(src, u, cross_shield) if src != null else cross_shield
				u.grant_shield(amt, shield_duration, src)
				if src != null:
					Relics.on_support(src, u, "shield")
				Game.emit_fx("shielded", u, null, {"ability": ability, "source": src})
		elif u.targetable:
			if burst_damage > 0.0 and not _burst_done and _time >= burst_delay and src != null:
				AbilityRunner.hit(src, u, burst_damage, ability)
			if enemy_slow_pct > 0.0 and u.is_proc_target():
				u.apply_slow(enemy_slow_pct, slow_linger + TICK)
				if not _touched.has(u):
					_touched[u] = true
					if src != null:
						u.mark_cc(src, slow_linger, false)
			if src != null and u.is_champion:
				RouteToll.try_toll(src, u)
	if burst_damage > 0.0 and not _burst_done and _time >= burst_delay:
		_burst_done = true
		if AbilityFx.enabled() and _root != null:
			_burst_flash()


# ------------------------------------------------------------ visuals

func light_route(partner) -> void:
	if _root == null or _lit_partner != null:
		return
	_lit_partner = weakref(partner)
	_lit_ribbon = _quad(Vector2(width, length()), Vector3(0, 0.055, 0), BondFx.color_of("relay"), 0.4, 2.0)
	_update_lit_route()


func _update_lit_route() -> void:
	_lit_next_update = _time + TICK
	var partner = _lit_partner.get_ref()
	_lit_ribbon.visible = false
	if not is_instance_valid(partner) or not partner.alive:
		return
	var reach: float = preload("res://data/synergies/lit_route.tres").params.range_m
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u.is_champion and u.team == team and touches(u) and Game.flat_dist(u.global_position, partner.global_position) <= reach:
			_lit_ribbon.visible = true
			return


func _build_visual() -> void:
	if not AbilityFx.enabled():
		return
	var rec := FxCatalog.recipe(fx_style, "line", self)
	_col = rec.color
	_accent = rec.accent
	var tc := Game.team_color(team)
	var hostile := AbilityFx.is_hostile(team)
	var len := maxf(length(), 0.2)
	var dir := Vector3(b.x - a.x, 0.0, b.z - a.z)
	if dir.length() < 0.01:
		dir = Vector3(1, 0, 0)
	dir = dir.normalized()
	_root = Node3D.new()
	add_child(_root)
	# Local +Z runs along the line, +X across it.
	_root.rotation.y = atan2(dir.x, dir.z)
	# A Voyager's own effects draw the line; the rails still show its width.
	var kit := FxKit.for_rec(rec)
	var own := kit != null and kit.dress(self, _root, rec)
	_own_look = own
	# The ribbon on the ground, in the ability's color.
	var ribbon: MeshInstance3D = null if own else _quad(Vector2(width, len), Vector3(0, 0.04, 0), _col, 0.32 if look != "route" else 0.18, 1.4)
	# Team rails along both edges: thin for allies, thick for enemies.
	var rail_w := 0.14 if hostile else 0.06
	for s in [-1.0, 1.0]:
		_quad(Vector2(rail_w, len), Vector3(s * width * 0.5, 0.05, 0), tc, 0.85, 2.0)
	if own:
		return
	match look:
		"frost":
			# Long Burn's frozen path: jagged ice crystals along the trail.
			var n := maxi(3, int(len * 1.6))
			for i in n:
				var z := -len * 0.5 + len * (float(i) + 0.5) / float(n)
				var x := (fmod(float(i) * 0.618, 1.0) - 0.5) * width * 0.7
				var h := 0.25 + fmod(float(i) * 0.37, 1.0) * 0.45
				var shard := _box(Vector3(0.12, h, 0.12), Vector3(x, h * 0.5, z), _ice_mat())
				shard.rotation = Vector3(0.3 * sin(i), float(i), 0.25 * cos(i * 1.7))
		"field":
			# Field Line: magnetic ticks across the line that pulse toward its end.
			var n := maxi(3, int(len * 1.25))
			for i in n:
				var z := -len * 0.5 + len * (float(i) + 0.5) / float(n)
				var tick := _quad(Vector2(width * 0.9, 0.08), Vector3(0, 0.06, z), _accent, 0.8, 2.6)
				_scroll.append([tick, z, len])
		"route":
			# Draw Route: a dashed survey line with chevrons pointing along it.
			var n := maxi(2, int(len / 0.9))
			for i in n:
				var z := -len * 0.5 + len * (float(i) + 0.5) / float(n)
				_quad(Vector2(0.1, 0.45), Vector3(0, 0.06, z), _accent, 0.9, 2.4)
				for s in [-1.0, 1.0]:
					var arm := _quad(Vector2(0.06, 0.32), Vector3(s * 0.14, 0.06, z + 0.12), _col, 0.9, 2.2)
					arm.rotation.y = s * 0.7
		"meridian":
			# Prime Meridian: a tall curtain of light with latitude ticks.
			var curtain := MeshInstance3D.new()
			var qm := QuadMesh.new()
			qm.size = Vector2(len, 1.6)
			curtain.mesh = qm
			var cm := DarkRelay.glow_mat(_col, 1.2)
			cm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			cm.albedo_color.a = 0.22
			cm.cull_mode = BaseMaterial3D.CULL_DISABLED
			curtain.material_override = cm
			curtain.rotation.y = PI / 2.0
			curtain.position.y = 0.8
			_root.add_child(curtain)
			_fade_mats.append([cm, 0.22])
			var n := maxi(4, int(len / 2.0))
			for i in n:
				var z := -len * 0.5 + len * (float(i) + 0.5) / float(n)
				_quad(Vector2(width * 1.4, 0.06), Vector3(0, 0.07, z), _accent, 0.9, 2.6)
	ribbon.set_meta("ribbon", true)


## Prime Meridian's burst: the line flares bright for a moment.
func _burst_flash() -> void:
	if _own_look:
		return
	var len := maxf(length(), 0.2)
	var flash := _quad(Vector2(width * 1.8, len), Vector3(0, 0.09, 0), _accent, 0.95, 4.0)
	var tw := flash.create_tween()
	var m: StandardMaterial3D = flash.material_override
	tw.tween_property(m, "albedo_color:a", 0.0, 0.35)
	for pair in _fade_mats:
		if pair[0] == m:
			_fade_mats.erase(pair)
			break


func _ice_mat() -> StandardMaterial3D:
	var m := DarkRelay.glow_mat(_col.lerp(Color.WHITE, 0.35), 1.6)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color.a = 0.75
	_fade_mats.append([m, 0.75])
	return m


func _quad(size: Vector2, pos: Vector3, col: Color, alpha: float, energy: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	mi.mesh = pm
	var m := DarkRelay.glow_mat(col, energy)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color.a = alpha
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.position = pos
	_root.add_child(mi)
	_fade_mats.append([m, alpha])
	return mi


func _box(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	_root.add_child(mi)
	return mi


func _animate(_delta: float) -> void:
	if _root == null:
		return
	# Grows in over the first 0.15 s, fades over the last 0.5 s.
	var fade := clampf((duration - _time) / 0.5, 0.0, 1.0) * clampf(_time / 0.15, 0.0, 1.0)
	for pair in _fade_mats:
		pair[0].albedo_color.a = pair[1] * fade
	for s in _scroll:
		var node: MeshInstance3D = s[0]
		var span: float = s[2]
		var z: float = fposmod(s[1] + span * 0.5 + _time * 2.5, span) - span * 0.5
		node.position.z = z
