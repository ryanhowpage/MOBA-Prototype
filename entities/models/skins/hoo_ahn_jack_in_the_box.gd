extends "res://entities/models/hoo_ahn.gd"
## Jack-In-The-Box, a Dock skin for Hoo-Ahn: a tin toy box on candy-cane legs.
## Everything moves as it always does. Two more things follow along: the
## barrel's coiled spring stretches as the tubes run out, and the crank on the
## box's side turns twice while it opens.

const SPRING_AT := Vector3(0, 0, 0.93)
## How long the spring is drawn: from there to the ruffled collar, run out.
const SPRING := 1.53
const CRANK_AT := Vector3(0.575, 0.12, -0.12)

var _spring: Node3D
var _crank: Node3D


func _build() -> void:
	super()
	_spring = pivot(SPRING_AT, _cradle)
	_crank = pivot(CRANK_AT, _hull)


func _pose(delta: float) -> void:
	super(delta)
	_follow()


func _death_pose(d: float) -> void:
	super(d)
	_follow()


func _follow() -> void:
	_spring.scale.z = maxf(0.05, 1.0 - (2.0 * RUN - _tube_a.position.z - _tube_b.position.z) / SPRING)
	_crank.rotation.x = 2.0 * TAU * ease01(_open)
