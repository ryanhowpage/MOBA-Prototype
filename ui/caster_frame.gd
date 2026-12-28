class_name CasterFrame
extends BroadcastCanvas
## The frame and name round the caster's camera during a match, which OBS lays
## over the bottom left corner (core/obs_looks.gd). ui/broadcast_graphics.gd
## shows it while OBS has a camera there.


func _draw() -> void:
	for cam: Dictionary in ObsLink.cameras(get_tree(), ObsLink.MATCH):
		ObsLooks.draw_frame(self, cam.box, cam.name)
