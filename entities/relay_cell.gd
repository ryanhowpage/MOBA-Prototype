class_name RelayCell
extends Node3D
## A relay cell dropped by a major jungle camp (5v5). Anyone picks it up with
## G (short channel, damage cancels) and carries it: carriers are 10% slower,
## show on the enemy minimap and can't recall or base-teleport. If the carrier
## dies it drops where they fell. It fades 60 s after it first dropped.
##   Power Cell: G at an empty ruin recaptures it free at its current flip
##     tier; G at an allied tower or held ruin overloads it; G in your own
##     fountain cashes it in for team pool gold.
##   Signal Cell: G anywhere plants a beacon (entities/signal_beacon.gd).
## The rules live in core/team_systems.gd; numbers in data/team_rules.tres.

const COL_POWER := Color(1.0, 0.72, 0.25)
const COL_SIGNAL := Color(0.35, 0.95, 0.85)

var kind := "power"
var rules: TeamRules
var time_left := 60.0
## The champion carrying it, or null while it lies on the ground.
var carrier = null
var _orb: Node3D
var _label: Label3D
var _t := 0.0


func _ready() -> void:
	time_left = rules.cell_lifetime
	var col := color()
	_orb = Node3D.new()
	add_child(_orb)
	if Game.presentation:
		_orb.add_child(SharedGear.relay_cell(kind, col))
		PropLook.motes(_orb, col, {"sphere": 0.35, "amount": 8, "speed": 0.4, "life": 1.4})
	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 36
	_label.pixel_size = 0.01
	_label.outline_size = 8
	_label.modulate = col
	add_child(_label)


func color() -> Color:
	return COL_POWER if kind == "power" else COL_SIGNAL


func display_name() -> String:
	return "Power Cell" if kind == "power" else "Signal Cell"


func _process(delta: float) -> void:
	_t += delta
	if carrier != null:
		if not is_instance_valid(carrier) or not carrier.alive:
			drop()
		else:
			global_position = Vector3(carrier.global_position.x, 0.0, carrier.global_position.z)
	_orb.position.y = (3.4 if carrier != null else 0.9) + 0.15 * sin(_t * 3.0)
	_orb.rotation.y = _t * 1.5
	_label.position.y = _orb.position.y + 0.8
	_label.text = "%s  %ds%s" % [display_name().to_upper(), int(ceil(time_left)), "" if carrier != null else "  [G]"]
	if Game.game_over:
		return
	time_left -= delta
	if time_left <= 0.0:
		consume()


## Drops it on the ground where its carrier is (or was).
func drop() -> void:
	if carrier != null and is_instance_valid(carrier):
		carrier.carried_cell = null
	carrier = null


## Picks it up for `champ`.
func carry(champ) -> void:
	carrier = champ
	champ.carried_cell = self


## Used up (or faded): frees it and clears its carrier.
func consume() -> void:
	drop()
	if Game.team_systems != null:
		Game.team_systems.cells.erase(self)
	queue_free()
