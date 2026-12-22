extends SceneTree
func _initialize():
	print("DedicatedServer: chat [team] Zorblax: hello")
	push_error("Cannot write " + OS.get_environment("USERPROFILE") + "\\x.txt for " + OS.get_environment("USERNAME") + " at 192.168.1.4:7777")
	boom()
func boom():
	OS.crash("test crash")
