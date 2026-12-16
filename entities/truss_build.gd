class_name TrussBuild
extends Unit
## Something Truss builds that enemies can attack (abilities/truss_kit.gd):
##   "turret"  Arc Turret: builds for build_time seconds, pulses once around
##             itself, then zaps an enemy within bolt_range every
##             bolt_interval seconds. No time limit; the oldest is replaced
##             past max_builds.
##   "pylon"   Keystone: stands `life` seconds with a field_radius field
##             (TrussKit.tick_field) and ends early if destroyed.
## Both have 0 resists, take minion_damage_share from minions, and can't be
## controlled or moved. Enemy Voyagers, monsters, minions and towers attack
## them; online they ride snapshots as kind "truss" (protocol 90).

static var active: Array = []

var role := "turret"
var maker = null
var ability: AbilityData = null
var life := INF
var max_life := INF
var built := false
var _build_left := 0.0
var _fire_left := 0.0
var _field_left := 0.0
var _look: Node3D = null
var _spin: Node3D = null


func configure(side: int, kind: String, health: float, seconds := INF) -> void:
	team = side
	role = kind
	max_hp = maxf(1.0, health)
	hp = max_hp
	armor = 0.0
	energy_resist = 0.0
	attack_damage = 0.0
	attack_range = 0.0
	move_speed = 0.0
	cc_immune_time = INF
	gold_value = 0
	xp_value = 0
	radius = 0.55 if kind == "turret" else 0.8
	sight_radius = 4.0 if kind == "turret" else 6.0
	life = seconds
	max_life = seconds
	unit_name = "Arc Turret" if kind == "turret" else "Keystone"
	bar_width = 0.9 if kind == "turret" else 1.3
	bar_height_offset = 1.6 if kind == "turret" else 3.2


func _ready() -> void:
	super._ready()
	if not puppet:
		active.append(self)
		if role == "turret" and ability != null:
			_build_left = ability.build_time
		else:
			built = true


func _exit_tree() -> void:
	active.erase(self)
	super._exit_tree()


func _simulate(delta: float) -> void:
	if not alive:
		return
	# Structures skip Unit._tick_status, so timed damage cuts (Yard and
	# Builder) run out here.
	if damage_cut_time > 0.0:
		damage_cut_time = maxf(0.0, damage_cut_time - delta)
		if damage_cut_time <= 0.0:
			damage_cut = 0.0
	life -= delta
	if life <= 0.0:
		_end(null)
		return
	if role == "pylon":
		_field_left -= delta
		if _field_left <= 0.0:
			_field_left = 0.25
			TrussKit.tick_field(self)
		return
	if not built:
		_build_left -= delta
		if _build_left <= 0.0:
			built = true
			TrussKit.turret_pulse(self)
		return
	_fire_left -= delta * (ability.field_fire_mult if TrussKit.in_field(maker, global_position) and ability != null else 1.0)
	if _fire_left <= 0.0:
		var t = TrussKit.bolt_target(self)
		if t != null:
			_fire_left = ability.bolt_interval if ability != null else 1.0
			TrussKit.fire_bolt(self, t)
		else:
			_fire_left = 0.0


## Minions deal part of their damage; inside the maker's Keystone field a
## turret takes none.
func take_damage(amount: float, source, kind: int = DMG_KINETIC) -> float:
	if not alive:
		return 0.0
	if role == "turret" and TrussKit.in_field(maker, global_position):
		return 0.0
	if source is Minion and ability != null:
		amount *= ability.minion_damage_share
	return super.take_damage(amount, source, kind)


## Ability procs (on-hit items, synergies) skip constructs like Shelter Domes.
func is_proc_target(include_wards_and_structures := false) -> bool:
	return false


func die(killer) -> void:
	_end(killer)


func _end(killer) -> void:
	if not alive:
		return
	active.erase(self)
	Game.emit_fx("truss_build_end", self, global_position, {"role": role, "broken": killer != null, "source": maker})
	super.die(killer)


## Builds that `who` owns, oldest first, of `kind` ("" = all).
static func of(who, kind := "") -> Array:
	var out := []
	for b in active:
		if is_instance_valid(b) and b.alive and b.maker == who and (kind == "" or b.role == kind):
			out.append(b)
	return out


# ------------------------------------------------------------ visuals

func _build_visual() -> void:
	call_deferred("_dress")


func _dress() -> void:
	if not is_inside_tree():
		return
	_look = TrussFx.dress_build(self, role)


func _process(delta: float) -> void:
	super._process(delta)
	if _look != null and is_instance_valid(_look):
		TrussFx.animate_build(_look, role, delta, built or puppet)
