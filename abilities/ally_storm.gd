class_name AllyStorm
extends Node3D
## A storm wrapped around a unit, in one reusable script (Gyre's Storm Wall
## and Great Red Spot). It follows `target` for `duration` seconds with
## `radius`:
##   push_every 0   any enemy inside is shoved straight back out past the
##                  edge, so divers can't walk in (Storm Wall).
##   push_every > 0 every push_every seconds each enemy inside is pushed out
##                  to the rim and takes `damage` (Great Red Spot).
## The caster's "from_buffed_allies" passive (Pressure Front) counts the
## target as buffed while the storm lasts (Champion.note_buffed).
## Online clients get a visual_only copy ("storm" effect message) that follows
## the target and draws; the server pushes and hits.

const TICK := 0.1

## Every live storm (tests and bots look here).
static var storms: Array = []

var caster = null
var team := 0
var target = null
var ability: AbilityData = null
var radius := 3.0
var duration := 4.0
var push_every := 0.0
var damage := 0.0
var fx_style := ""
var visual_only := false
var _time := 0.0
var _next_tick := 0.0
var _next_push := 0.0
var _root: Node3D
var _bands: Array = []
var _col := Color(1.0, 0.7, 0.42)
var _accent := Color.WHITE


func _ready() -> void:
	if fx_style == "" and caster != null and is_instance_valid(caster) and ability != null:
		fx_style = FxCatalog.key_for(caster, ability)
	storms.append(self)
	_next_push = push_every if push_every > 0.0 else 0.0
	_follow()
	_build_visual()


func _exit_tree() -> void:
	storms.erase(self)


## The time left, for an online client joining partway.
func time_left() -> float:
	return maxf(0.0, duration - _time)


func _target_ok() -> bool:
	return target != null and is_instance_valid(target) and target.alive


func _follow() -> void:
	if _target_ok():
		global_position = Vector3(target.global_position.x, 0.0, target.global_position.z)


func _process(delta: float) -> void:
	_time += delta
	if not _target_ok() and not visual_only:
		queue_free()
		return
	_follow()
	# Presentation only: a storm on someone the viewer can't see stays hidden.
	visible = _target_ok() and AbilityFx.viewer_sees(target)
	_animate(delta)
	if not visual_only:
		while _time >= _next_tick:
			_next_tick += TICK
			_tick()
	if _time >= duration:
		queue_free()


func _tick() -> void:
	AirlockKit.at_origin(global_position, _tick_from_center)


func _tick_from_center() -> void:
	var src = caster if (caster != null and is_instance_valid(caster)) else null
	if src != null and src.has_method("note_buffed"):
		src.note_buffed(target, TICK * 3.0)
	var c := global_position
	if ability != null and ability.display_name == "Storm Wall":
		LoreBondsB.storm_crossing(self)
	if push_every <= 0.0:
		for e in _enemies_inside(c, 0.5):
			_shove(e, c, radius + e.radius + 0.3, src)
		return
	if _time < _next_push:
		return
	_next_push += push_every
	for e in _enemies_inside(c, 1.0):
		AbilityRunner.hit(src, e, damage, ability)
		if e.alive:
			_shove(e, c, maxf(radius - 0.45, 0.5), src)


## Enemy units inside the storm (`body` of their radius counts).
func _enemies_inside(c: Vector3, body: float) -> Array:
	var out := []
	for e in Game.enemies_of(team):
		if not is_instance_valid(e) or not e.alive or e.is_structure or e.is_ward or not e.targetable:
			continue
		if not AirlockKit.separated(c, e.global_position) and Game.flat_dist(e.global_position, c) <= radius + e.radius * body:
			out.append(e)
	return out


## Pushes `e` straight away from `c` until it stands `to` meters out (if it
## is closer than that).
func _shove(e, c: Vector3, to: float, src) -> void:
	if not e.is_proc_target():
		return
	var away := Vector3(e.global_position.x - c.x, 0.0, e.global_position.z - c.z)
	if away.length() >= to - 0.05:
		return
	if away.length() < 0.05:
		away = Vector3(1, 0, 0)
	e.knock_to(c + away.normalized() * to, 16.0)
	e.mark_cc(src, 0.25, false)
	if ability != null and push_every <= 0.0:
		Game.emit_fx("ability_hit", e, null, {"ability": ability, "source": src})


# ------------------------------------------------------------ visuals

func _animate(delta: float) -> void:
	if _root == null:
		return
	var fade := clampf(minf(_time / 0.25, (duration - _time) / 0.4), 0.0, 1.0)
	_root.scale = Vector3(1.0, fade, 1.0)
	var spin := 3.2 if push_every <= 0.0 else 2.0
	for i in _bands.size():
		var b: Node3D = _bands[i]
		b.rotation.y += delta * spin * (1.0 + 0.35 * i) * (1.0 if i % 2 == 0 else -1.0)


## A wall of spinning cloud bands, a bright eye-wall rim on the ground and
## the team band, so whose storm it is reads at a glance.
func _build_visual() -> void:
	if not AbilityFx.enabled():
		return
	var rec := FxCatalog.recipe(fx_style, "storm")
	_col = rec.color
	_accent = rec.accent
	var tc := Game.team_color(team)
	_root = Node3D.new()
	add_child(_root)
	var rim := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = radius - 0.1
	tm.outer_radius = radius + 0.1
	rim.mesh = tm
	rim.material_override = DarkRelay.glow_mat(_col, 2.4)
	rim.position.y = 0.08
	_root.add_child(rim)
	var band := MeshInstance3D.new()
	var tm2 := TorusMesh.new()
	tm2.inner_radius = radius + 0.12
	tm2.outer_radius = radius + 0.2
	band.mesh = tm2
	band.material_override = DarkRelay.glow_mat(tc, 1.6 if AbilityFx.is_hostile(team) else 1.0)
	band.position.y = 0.05
	_root.add_child(band)
	var layers := 4 if push_every <= 0.0 else 6
	for i in layers:
		var pivot := Node3D.new()
		pivot.position.y = 0.35 + i * 0.42
		_root.add_child(pivot)
		_bands.append(pivot)
		# Each band: a broken ring of cloud streaks that leans into the spin.
		var streaks := 7
		for j in streaks:
			var ang := TAU * (float(j) + 0.5 * (i % 2)) / float(streaks)
			var m := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.12, 0.16, radius * 0.7)
			m.mesh = bm
			var mat := DarkRelay.glow_mat(_col.lerp(_accent, float(i) / float(layers)), 1.2)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color.a = 0.45
			m.material_override = mat
			m.position = Vector3(cos(ang) * radius * 0.96, 0.0, sin(ang) * radius * 0.96)
			m.rotation.y = -ang
			m.rotation.z = 0.25
			pivot.add_child(m)
	var wall := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius * 1.04
	cm.bottom_radius = radius
	cm.height = 0.42 * layers + 0.4
	cm.cap_top = false
	cm.cap_bottom = false
	wall.mesh = cm
	var wm := DarkRelay.glow_mat(_col, 0.5)
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wm.albedo_color.a = 0.12
	wm.cull_mode = BaseMaterial3D.CULL_DISABLED
	wall.material_override = wm
	wall.position.y = cm.height * 0.5
	_root.add_child(wall)
