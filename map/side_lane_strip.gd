class_name SideLaneStrip
extends Node3D
## Last team standing on The Delta: lane plating for the long side lane
## (Game.side_lane). It replaces the strips of the two lanes that led to the
## fallen base with one that runs on through it, lit in the colors of the two
## teams left. Goes back to the first strips when a replay rewinds past the
## knockout. Visual only: TriangleMap adds it where there is something to see.

## The map's own lane strips, by lane index.
var strips: Array = []
var _strip: MeshInstance3D = null


func _ready() -> void:
	Game.lanes_changed.connect(_refresh)


func _refresh() -> void:
	if is_instance_valid(_strip):
		_strip.queue_free()
	_strip = null
	var side := Game.side_lane()
	for i in strips.size():
		strips[i].visible = side == null or Game.lanes[i] != side
	if side != null:
		var index := Game.lanes.find(side)
		_strip = TriangleMap._lane_strip(self, side, index, BaseWalls.strip_points(side, Game.map_info["layout"], index))
