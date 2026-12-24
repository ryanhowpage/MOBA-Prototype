class_name RelayCell
extends Node3D
## The Power Cell or Signal Cell a cleared major camp gives, shown rising from
## the camp and fading as its team stores it. Looks only: the cell itself is a
## number in TeamPool.cells (core/team_cells.gd).

const RISE_SECONDS := 1.6
const RISE_HEIGHT := 2.6

var kind := "power"
var _t := 0.0
var _orb: Node3D


## Shows a cell of `kind` leaving `pos` (the "cell_stored" event).
static func show_stored(world: Node, stored_kind: String, pos: Vector3) -> void:
	var c := RelayCell.new()
	c.kind = stored_kind
	world.add_child(c)
	c.global_position = Vector3(pos.x, 0.0, pos.z)


func _ready() -> void:
	_orb = Node3D.new()
	_orb.position.y = 0.9
	add_child(_orb)
	if Game.presentation:
		var col := TeamCells.color(kind)
		_orb.add_child(SharedGear.relay_cell(kind, col))
		PropLook.motes(_orb, col, {"sphere": 0.35, "amount": 8, "speed": 0.4, "life": 1.4})


func _process(delta: float) -> void:
	_t += delta
	var k := minf(_t / RISE_SECONDS, 1.0)
	_orb.position.y = 0.9 + RISE_HEIGHT * k * k
	_orb.rotation.y = _t * 3.0
	_orb.scale = Vector3.ONE * maxf(0.01, 1.0 - smoothstep(0.7, 1.0, k))
	if k >= 1.0:
		queue_free()
