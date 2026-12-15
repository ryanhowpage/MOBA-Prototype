class_name LaunchpadZone
extends AreaEffect

static var active: Array[LaunchpadZone] = []
var mode := "pad"
var dir := Vector3.FORWARD
var destination := Vector3.ZERO
var used := {}
var next_burn := 1.0
var slow_members: Array = []
var lights: Label3D

func _ready() -> void:
	active.append(self)
	show_all = mode == "countdown"
	if mode == "trench":
		if Game.presentation:
			var look := ConeEffect.new()
			look.visual_only = true
			look.team = team
			look.dir = dir
			look.length = radius
			look.angle = ability.cone_angle if ability != null else 60.0
			look.fx_style = fx_style
			add_child(look)
			look.set_process(false)
		return
	super._ready()
	if mode == "countdown" and Game.presentation:
		lights = Label3D.new()
		lights.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lights.position.y = 3.0
		lights.text = "3"
		add_child(lights)

func _exit_tree() -> void:
	active.erase(self)
	for u in slow_members:
		if is_instance_valid(u):
			u.proximity_slows.erase(self)

func time_left() -> float:
	return maxf(0.0, delay - _time)

func _process(delta: float) -> void:
	if is_queued_for_deletion():
		return
	_time += delta
	if is_instance_valid(lights):
		lights.text = str(clampi(ceili(3 * time_left() / delay), 1, 3))
	if visual_only:
		if _time >= delay:
			queue_free()
		return
	if not is_instance_valid(caster):
		queue_free()
		return
	if mode == "countdown" and (AbilityRunner.windup_broken(caster) or caster.is_rooted() or caster.is_grounded() or caster.is_taunted() or caster.is_slowed()):
		caster.launchpad.cancel_countdown()
		return
	if mode == "trench":
		while next_burn <= minf(_time, delay):
			for u in Game.enemies_of(team):
				if u.is_proc_target() and ConeEffect.covers(global_position, dir, radius, ability.cone_angle, u.global_position, u.radius):
					u.take_damage(ability.trail_dps, caster, Unit.DMG_KINETIC)
			next_burn += 1.0
	if _time >= delay:
		if mode == "countdown":
			caster.launchpad.lift_group(caster, ability, destination)
		elif mode == "impact":
			LaunchpadKit.impact(caster, ability, global_position, "touchdown")
		queue_free()
		return
	if mode == "pad":
		tick_pad()

func tick_pad() -> void:
	var inside: Array = []
	for u in Game.units:
		if not is_instance_valid(u) or not u.alive or not u.targetable or Game.flat_dist(global_position, u.global_position) > radius:
			continue
		if u.team != team:
			if u.is_proc_target():
				u.proximity_slows[self] = ability.slow_pct
				inside.append(u)
		elif u != caster and LaunchpadKit.eligible(u, team) and not used.has(u.get_instance_id()):
			var toward: Vector3 = launch_offset(u)
			LaunchpadKit.launch(caster, u, u.global_position + toward, ability)
			if not u.pad_flight.is_empty():
				used[u.get_instance_id()] = true
	for u in slow_members:
		if is_instance_valid(u) and not inside.has(u):
			u.proximity_slows.erase(self)
	slow_members = inside

func launch_offset(u) -> Vector3:
	var point = u.move_target
	var bot_ref: WeakRef = u.get_meta("route_bot") if u.has_meta("route_bot") else null
	var bot = bot_ref.get_ref() if bot_ref != null else null
	if is_instance_valid(bot) and is_instance_valid(bot.enemy) and bot.enemy.alive:
		point = bot.enemy.global_position
	if point is Vector3:
		var offset: Vector3 = point - u.global_position
		offset.y = 0.0
		if offset.length_squared() > 0.0001:
			return offset.limit_length(ability.launch_distance)
	return dir * ability.launch_distance
