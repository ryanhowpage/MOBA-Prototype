class_name ShelterDome
extends Unit
## The attackable shell. Generic attacks, skillshots, and snapshot health use Unit.
static var active: Array = []
var ability: AbilityData
var maker: Champion
var remaining := 0.0
var shelter_radius := 5.0

static func inflate(caster: Champion, a: AbilityData, point: Vector3) -> void:
	var world = Game.world
	var shell_hp := (a.dome_hp + a.dome_hp_ratio * caster.bonus_health()) * a.dome_hp_mult
	var side := caster.team
	world.get_tree().create_timer(a.delay, false).timeout.connect(func():
		if not is_instance_valid(world) or world != Game.world or Game.game_over:
			return
		var shell := ShelterDome.new()
		shell.configure(side, a.radius, shell_hp, a.duration)
		shell.ability = a
		shell.maker = caster if is_instance_valid(caster) else null
		world.add_child(shell)
		shell.global_position = point)


func configure(side: int, size: float, health: float, life: float) -> void:
	team = side
	radius = size
	shelter_radius = size
	max_hp = health
	hp = health
	armor = 0.0
	energy_resist = 0.0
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
	super._exit_tree()


func _build_visual() -> void:
	var look := VisionDome.new()
	look.team = team
	look.radius = shelter_radius
	look.duration = INF
	look.fx_style = "bivouac:R"
	look.visual_only = true
	add_child(look)


func _simulate(delta: float) -> void:
	remaining -= delta
	if remaining <= 0.0 and alive:
		alive = false
		_finish(false)


static func protection(u: Unit) -> float:
	if u is ShelterDome:
		return 0.0
	var cut := 0.0
	for shell in active:
		if is_instance_valid(shell) and shell.alive and shell.team == u.team and Game.flat_dist(shell.global_position, u.global_position) <= shell.shelter_radius:
			cut = maxf(cut, shell.ability.dome_dr)
	return cut


func _on_death(_killer) -> void:
	_finish(true)


func _finish(popped: bool) -> void:
	active.erase(self)
	if popped:
		for e in Game.enemies_of(team):
			if e.is_structure or e.is_ward or e.move_speed <= 0.0:
				continue
			var away: Vector3 = e.global_position - global_position
			away.y = 0.0
			var dist := away.length()
			if dist > shelter_radius:
				continue
			var dir := away / dist if dist > 0.001 else Vector3.RIGHT
			e.knock_to(global_position + dir * shelter_radius, (shelter_radius - dist) / ability.dome_push_time)
			e.apply_stun(ability.dome_push_time)
			e.mark_cc(maker, ability.dome_push_time, true)
	Game.emit_fx("shelter_end", self, global_position, {"fx_key": "r_pop" if popped else "r_deflate"})
	queue_free()
