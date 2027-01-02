class_name KitProp
extends Ward
## Something a kit stands on the ground that enemies can break with basic
## attacks: a candle, a post. Each attack by a Voyager takes one hit, whatever
## its damage; abilities, minions and towers ignore it. It pays nothing. Both
## teams see it when they see the spot. The kit extends this, adds it with
## place(), and returns it from its static make_prop(kind) so clients build the
## same one. For things nobody can break, use KitZone.

var kit_id := ""
var kind := ""
## Small extra state for the picture, sent with each snapshot.
var info := {}


## Puts the prop into the match. Set the fields first: kind, and sight_radius
## when it shows its team the fog around it.
func place(owner: Champion, at: Vector3, seconds: float, hits: int) -> KitProp:
	configure_prop(owner.team, owner, seconds, hits)
	kit_id = owner.data.id()
	owner.get_parent().add_child(self)
	global_position = Vector3(at.x, 0.0, at.z)
	return self


func configure_prop(t: int, by, seconds: float, hits: int) -> void:
	team = t
	owner_champ = by
	is_ward = true
	stealthed = false
	max_life = seconds
	life = seconds
	max_hp = maxf(hits, 1.0)
	hp = max_hp
	gold_value = 0
	kill_reveal = 0.0
	attack_damage = 0.0
	attack_range = 0.0
	move_speed = 0.0
	radius = 0.35
	bar_width = 0.7
	bar_height_offset = 1.5


## Its rules. Server and offline only.
func simulate(_delta: float) -> void:
	pass


## Its picture, every frame, everywhere there is one.
func present(_delta: float) -> void:
	pass


## Builds the model under this node.
func build() -> void:
	pass


## It is over: broken by `killer`, or null when time ran out.
func ended(_killer) -> void:
	pass


## Takes it away early.
func finish() -> void:
	if alive and not puppet:
		die(null)


func take_damage(amount: float, source, type: int = DMG_KINETIC) -> float:
	if not Unit.pending_source is String or Unit.pending_source != "attack" or source == null or not is_instance_valid(source) or not source.counts_as_voyager():
		return 0.0
	return super.take_damage(amount, source, type)


func _simulate(delta: float) -> void:
	super._simulate(delta)
	if alive and not puppet:
		simulate(delta)


func _process(delta: float) -> void:
	super._process(delta)
	if Game.presentation and alive:
		present(delta)


func die(killer) -> void:
	if alive and not puppet:
		ended(killer)
	super.die(killer)


func _build_visual() -> void:
	build()
	add_child(ArtDirection.team_ring(team, team_color, 0.36))
