extends "res://visuals/fx_kits/wiretap.gd"
## Late Show (Wiretap): color bars and snow off an old set. The pulse is a
## picture that rolls by, stands where it was cast and rolls by again, and Busy
## Signal is a patch of static. Presentation only.

const TUBE := preload("res://visuals/fx_kits/skins/wiretap_late_show.gdshader")


func _init() -> void:
	super()
	ink = ["34343C", "C4C4C8", "FFFFFF"]


## A picture `size` tall: color bars, or snow.
static func picture(parent: Node3D, at: Vector3, size: float, life: float, snow := false, rolls := 0.8) -> Screen:
	var s := screen(parent, null, at, size, life)
	s.mat.shader = TUBE
	s.mat.set_shader_parameter("mode", 1 if snow else 0)
	s.mat.set_shader_parameter("life", life)
	s.mat.set_shader_parameter("rolls", rolls)
	return s


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	super(root, rec, sc)
	match rec.ground:
		"call_back":
			picture(root, Vector3(0, 3.75, 0) * sc, 0.75 * sc, 0.45, false, 2.2)
		"busy_cells":
			picture(root, Vector3(0, 3.75, 0) * sc, 0.75 * sc, 0.5, true)


func head(node: Node3D, rec: Dictionary, w: float) -> void:
	super(node, rec, w)
	if rec.shape != "noise_wall":
		picture(node, Vector3(0, 0.1, w * 0.7), w * 1.5, 60.0, false, 1.8)


func echo_mark(zone: KitZone) -> Node3D:
	var root := super(zone)
	var reel := root.get_node_or_null(^"Screen")
	if reel != null:
		root.remove_child(reel)
		reel.queue_free()
	picture(root, Vector3(0, 1.05, 0), 0.85, zone.left)
	return root


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	super(what, ev, u, target, root, rec)
	if what == "q_repeat":
		picture(root, Vector3(0, 1.5, 0), 1.1, 0.4, false, 2.6)
