class_name PlayerController
extends Node
## Reads mouse and keyboard and turns them into orders for the player's champion.
##
## Right-click ground: move (hold to keep moving toward the cursor)
## Right-click enemy:  attack it
## A, then left-click: attack the enemy nearest the cursor, or move there
## S: stop   Q/W/E: cast at the cursor   B: recall   C: show attack range
## 4: place a ward at the cursor (uses a charge of your ward-slot item)
## Only enemies your team can see (fog of war) can be clicked.
## P (temporary, at your fountain): buy the next suggested item;
##   Shift+P sells your last item, Ctrl+P undoes the last buy or sell.

const PICK_SLACK := 0.7

var champ = null
var cam: CameraRig = null
var _awaiting_attack_move := false
var _show_range := false


func _unhandled_input(event: InputEvent) -> void:
	if champ == null or not is_instance_valid(champ):
		return
	if Game.game_over:
		if event.is_action_pressed("restart"):
			get_tree().reload_current_scene()
		return

	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_awaiting_attack_move = false
			_right_click()
		elif event.button_index == MOUSE_BUTTON_LEFT and _awaiting_attack_move:
			_awaiting_attack_move = false
			_attack_move()
		return

	if event.is_action_pressed("ability_q"):
		champ.cast("Q", cam.mouse_ground_point())
	elif event.is_action_pressed("ability_w"):
		champ.cast("W", cam.mouse_ground_point())
	elif event.is_action_pressed("ability_e"):
		champ.cast("E", cam.mouse_ground_point())
	elif event.is_action_pressed("place_ward"):
		champ.order_place_ward(cam.mouse_ground_point())
	elif event.is_action_pressed("attack_move"):
		_awaiting_attack_move = true
	elif event.is_action_pressed("stop"):
		champ.stop()
	elif event.is_action_pressed("recall"):
		champ.start_recall()
	elif event.is_action_pressed("toggle_last_hit_helper"):
		Game.last_hit_helper = not Game.last_hit_helper
	elif event.is_action_pressed("test_buy"):
		_test_shop()
	elif event.is_action_pressed("toggle_range"):
		_show_range = not _show_range
		champ.set_range_ring_visible(_show_range)


func _process(_delta: float) -> void:
	if champ == null or not is_instance_valid(champ) or Game.game_over:
		return
	# Holding right mouse on open ground keeps steering toward the cursor.
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and champ.attack_target == null:
		var p := cam.mouse_ground_point()
		if _enemy_at(p) == null:
			champ.order_move(p)


## Temporary shop test hook until the ui agent's shop panel exists.
func _test_shop() -> void:
	if Input.is_key_pressed(KEY_CTRL):
		champ.order_undo()
	elif Input.is_key_pressed(KEY_SHIFT):
		for i in range(Inventory.ITEM_SLOTS - 1, -1, -1):
			if champ.inventory.get_slot(i) != null:
				champ.order_sell(i)
				return
	else:
		var item := Shop.next_purchase(champ)
		if item != null:
			champ.order_buy(item.id)


func _right_click() -> void:
	var p := cam.mouse_ground_point()
	var target = _enemy_at(p)
	if target != null:
		champ.order_attack(target)
	else:
		champ.order_move(p)
		_spawn_click_marker(p, Color(0.5, 1.0, 0.5))


func _attack_move() -> void:
	var p := cam.mouse_ground_point()
	var best = null
	var best_d := 4.0
	for e in Game.visible_enemies_of(champ.team):
		if e.is_ward:
			continue
		var d: float = Game.flat_dist(p, e.global_position)
		if d < best_d:
			best_d = d
			best = e
	if best != null:
		champ.order_attack(best)
	else:
		champ.order_move(p)
	_spawn_click_marker(p, Color(1.0, 0.45, 0.4))


func _enemy_at(p: Vector3):
	var best = null
	var best_d := INF
	for e in Game.visible_enemies_of(champ.team):
		var d: float = Game.flat_dist(p, e.global_position)
		if d <= e.radius + PICK_SLACK and d < best_d:
			best_d = d
			best = e
	return best


func _spawn_click_marker(p: Vector3, c: Color) -> void:
	var mi := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.35
	ring.outer_radius = 0.45
	mi.mesh = ring
	mi.material_override = Unit.make_ground_mat(Color(c, 0.8))
	Game.world.add_child(mi)
	mi.global_position = Vector3(p.x, 0.05, p.z)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3(0.2, 0.2, 0.2), 0.3)
	tw.tween_callback(mi.queue_free)
