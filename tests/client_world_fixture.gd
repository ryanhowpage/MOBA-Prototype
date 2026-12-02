extends ClientWorld
## An in-tree client for testing puppet transforms without entering a network match.

func _ready() -> void:
	set_process(false)
