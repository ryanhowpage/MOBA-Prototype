extends SceneTree
func _initialize():
	for i in 6:
		push_error("tick %d" % i)
		OS.delay_msec(1500)
	quit()
