class_name SalvageDrop
extends Node3D
## The salvage the last Salvage drone leaves behind. Either team can pick it
## up with a short channel (G) that damage cancels; it fades after a while if
## nobody does. Picking it up pays the team (core/team_systems.gd).

## Salvage gold: its lights, marker and label.
const GOLD := Color(1, 0.85, 0.3)

var rules: TeamRules
var time_left := 45.0
## Called with the champion who finished the pickup.
var on_picked: Callable
## Called if it fades away unclaimed.
var on_expired: Callable
var _taken := false
var _spin: Node3D


## Lit Hull look (visuals/prop_look.gd): a painted salvage crate (Kestrel
## ochre, like the drones) with trim corner bands and gold light strips, a
## glint of sparks off it, and a gold NpcCue marker showing where to stand.
func _ready() -> void:
	time_left = rules.drop_lifetime
	_spin = Node3D.new()
	add_child(_spin)
	var crate := Node3D.new()
	crate.position.y = 0.9
	crate.rotation = Vector3(0.6, 0.0, 0.6)
	_spin.add_child(crate)
	var look: Array = PropLook.SALVAGE
	PropLook.part(crate, PropLook.box(Vector3(0.9, 0.9, 0.9)), PropLook.body(look[0], look[3]))
	var trim := PropLook.trim(look[1], look[3])
	var gold := PropLook.light(GOLD)
	for y in [-0.36, 0.36]:
		PropLook.part(crate, PropLook.box(Vector3(0.96, 0.12, 0.96)), trim, Vector3(0, y, 0))
	for x in [-1.0, 1.0]:
		PropLook.part(crate, PropLook.box(Vector3(0.04, 0.4, 0.5)), gold, Vector3(x * 0.465, 0, 0), Vector3.ZERO, false)
		PropLook.part(crate, PropLook.box(Vector3(0.5, 0.4, 0.04)), gold, Vector3(0, 0, x * 0.465), Vector3.ZERO, false)
	PropLook.soften(crate, look[2])
	if Game.presentation:
		PropLook.motes(crate, GOLD, {"sphere": 0.6, "amount": 8, "speed": 0.6, "life": 1.0, "size": 0.12, "tex": "spark"})
		NpcCue.marker(self, rules.drop_pickup_range, Color(GOLD, 0.6), 6, 0.04, 0.15)
	var l := Label3D.new()
	l.text = "SALVAGE  [G]"
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = 40
	l.pixel_size = 0.01
	l.outline_size = 8
	l.modulate = GOLD
	l.position.y = 2.2
	add_child(l)


func _process(delta: float) -> void:
	visible = Game.viewer_sees_landing(-1, global_position)
	if _spin != null:
		_spin.rotation.y += delta * 1.5
	if Game.game_over or _taken:
		return
	time_left -= delta
	if time_left <= 0.0:
		_taken = true
		if on_expired.is_valid():
			on_expired.call()
		queue_free()


func why_cannot_pick_up(champ) -> String:
	if _taken:
		return "Already taken"
	if Game.flat_dist(champ.global_position, global_position) > rules.drop_pickup_range + champ.radius:
		return "Too far from the salvage"
	return ""


func start_pickup(champ) -> bool:
	if why_cannot_pick_up(champ) != "":
		return false
	return champ.start_channel(rules.drop_channel, "Salvaging", _finish.bind(champ))


func _finish(champ) -> void:
	if _taken or not is_instance_valid(champ) or not champ.alive:
		return
	if Game.flat_dist(champ.global_position, global_position) > rules.drop_pickup_range + champ.radius:
		return
	_taken = true
	if on_picked.is_valid():
		on_picked.call(champ)
	queue_free()
