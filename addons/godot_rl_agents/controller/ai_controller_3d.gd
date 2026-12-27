extends Node3D

var done := false
var reward := 0.0


func get_done():
	return done


func set_done_false():
	done = false


func zero_reward():
	reward = 0.0
