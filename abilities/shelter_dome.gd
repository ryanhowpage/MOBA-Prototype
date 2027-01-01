class_name ShelterDome
extends Unit
## The attackable shell. Generic attacks, skillshots, and snapshot health use Unit.
signal popped
signal deflated

static var active: Array = []
var ability: AbilityData
var maker: Champion
var remaining := 0.0
var shelter_radius := 5.0
var canvas: BivouacFx.DomeFx

static func inflate(caster: Champion, a: AbilityData, point: Vector3) -> void:
	var world = Game.world
	var shell_hp := (a.dome_hp + a.dome_hp_ratio * caster.bonus_health()) * a.dome_hp_mult
	var side := caster.team
	# Weak refs: a captured node freed before the timer fires logs an error.
	var world_ref: WeakRef = weakref(world)
	var caster_ref: WeakRef = weakref(caster)
	Game.match_timer(a.delay).timeout.connect(func():
		var w = world_ref.get_ref()
		if w == null or w != Game.world or Game.game_over:
			return
		# Remove Bots can run while the dome is still inflating.
		var maker_ref = caster_ref.get_ref()
		if w is PracticeRange and (maker_ref == null or not maker_ref.is_inside_tree()):
			return
		var shell := ShelterDome.new()
		shell.configure(side, a.radius, shell_hp, a.duration)
		shell.ability = a
		shell.maker = maker_ref
		shell.position = w.to_local(point)
		w.add_child(shell))


func configure(side: int, size: float, health: float, life: float) -> void:
	team = side
	radius = size
	shelter_radius = size
	max_hp = health
	hp = health
	armor = 0.0
	energy_resist = 0.0
	# Stay in damaging ability hit lists while rejecting control and displacement.
	cc_immune_time = INF
	move_speed = 0.0
	sight_radius = 0.0
	remaining = life
	unit_name = "Inflate"


func _ready() -> void:
	super._ready()
	if not puppet:
		active.append(self)


func _exit_tree() -> void:
	active.erase(self)
	if is_instance_valid(canvas) and not canvas.finished:
		canvas.entity = null
		# Gone and effect packets can arrive in either order. Retain the binding
		# briefly for a pop cue, then discard a shell that just left vision.
		var look := canvas
		if puppet and look.is_inside_tree():
			var look_ref: WeakRef = weakref(look)
			look.get_tree().create_timer(0.35).timeout.connect(func():
				var canvas_now = look_ref.get_ref()
				if canvas_now != null and not canvas_now.finished:
					canvas_now.queue_free())
		else:
			look.queue_free()
	super._exit_tree()


func _build_visual() -> void:
	# Puppet position is assigned immediately after it enters the world.
	call_deferred("_dress")


func _dress() -> void:
	if is_inside_tree() and alive:
		canvas = BivouacFx.dress_dome(self, shelter_radius)
		if canvas != null:
			canvas.set_meta("shelter_id", get_meta("net_id", 0))
			canvas.set_meta("shelter_team", team)
			canvas.visible = is_visible_in_tree()
			visibility_changed.connect(_sync_visibility)


func _sync_visibility() -> void:
	if is_instance_valid(canvas) and not canvas.finished:
		canvas.visible = is_visible_in_tree()


func _build_bar() -> void:
	# The dressed canvas has its own damage bar.
	pass


func _simulate(delta: float) -> void:
	remaining -= delta
	if remaining <= 0.0 and alive:
		alive = false
		_finish(false)


static func protection(u: Unit) -> float:
	if not u.is_champion:
		return 0.0
	var cut := 0.0
	for shell in active:
		if is_instance_valid(shell) and shell.alive and shell.team == u.team and not AirlockKit.separated(shell.global_position, u.global_position) and Game.flat_dist(shell.global_position, u.global_position) <= shell.shelter_radius:
			cut = maxf(cut, shell.ability.dome_dr)
	return cut


func die(_killer) -> void:
	if not alive:
		return
	alive = false
	targetable = false
	_finish(true)


func _finish(broken: bool) -> void:
	active.erase(self)
	if broken:
		popped.emit()
		for e in Game.enemies_of(team):
			if e.is_structure or e.is_ward or e.move_speed <= 0.0 or e.in_stasis() or e.cc_immune_time > 0.0:
				continue
			var away: Vector3 = e.global_position - global_position
			away.y = 0.0
			var dist := away.length()
			if dist > shelter_radius:
				continue
			var dir := away / dist if dist > 0.001 else Vector3.RIGHT
			if dist < shelter_radius - 0.001:
				e.knock_to(global_position + dir * shelter_radius, (shelter_radius - dist) / ability.dome_push_time, 0.0)
			else:
				e.apply_stun(ability.dome_push_time)
			e.mark_cc(maker, ability.dome_push_time, true)
	else:
		deflated.emit()
	Game.emit_fx("shelter_end", self, global_position, {"fx_key": "r_pop" if broken else "r_deflate"})
	queue_free()
