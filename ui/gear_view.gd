class_name GearView
extends SubViewportContainer
## A small still picture of the ward in one of its looks (Cosmetics), drawn
## from the real model. Presentation only.

const TINT := Color(0.3, 0.55, 1.0)


static func make(look: String) -> GearView:
	var view := GearView.new()
	view._show(look)
	return view


func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _redraw(port: SubViewport) -> void:
	port.render_target_update_mode = SubViewport.UPDATE_ONCE if is_visible_in_tree() else SubViewport.UPDATE_DISABLED


func _show(look: String) -> void:
	var port := SubViewport.new()
	port.own_world_3d = true
	port.transparent_bg = true
	port.msaa_3d = Viewport.MSAA_4X
	add_child(port)
	# The container resets its child viewport mode on visibility changes.
	ready.connect(_redraw.bind(port), CONNECT_DEFERRED)
	visibility_changed.connect(_redraw.bind(port), CONNECT_DEFERRED)
	port.size_changed.connect(_redraw.bind(port), CONNECT_DEFERRED)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.63, 0.85)
	env.ambient_light_energy = 0.8
	var we := WorldEnvironment.new()
	we.environment = env
	port.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 35, 0)
	port.add_child(sun)
	var ward := SharedGear.vision_ward(TINT, look)
	ward.rotation_degrees.y = 25.0
	port.add_child(ward)
	var cam := Camera3D.new()
	cam.fov = 30.0
	port.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.4, 2.5), Vector3(0, 0.66, 0))
