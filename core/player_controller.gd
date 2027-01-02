class_name PlayerController
extends Node
## Reads mouse and keyboard and turns them into orders for the player's champion.
##
## Right-click ground: move (hold to keep moving toward the cursor)
## Right-click enemy:  attack it
## Right-click minimap: move there (hold and drag to steer); left-click or
##                      drag on it moves the camera (core/camera_rig.gd)
## A, then left-click: attack the enemy nearest the cursor, or move there
##        (left-click the minimap: attack-move there). Settings > Controls >
##        Attack-Move On Key Press makes A act at the cursor at once.
## ` (hold): Voyagers only: right-clicks and attack-moves skip minions,
##        monsters and structures.
## S: stop   B: recall   C: show attack range
## Q/W/E/R: cast at the cursor (or at the minimap spot under it), in the key's
##        Settings > Controls > Casting mode: Quick casts on press; Quick
##        With Indicator shows the shape while held and casts on release;
##        Normal shows it and casts on a left-click (right-click, Esc or the
##        key again cancels). core/cast_aim.gd keeps the aim.
## Ctrl + Q/W/E/R: spend a skill point on that ability
## Ctrl + 1 / Ctrl + 2: take the left or right talent when one is open
## Ctrl + 1-4: with a leftover skill point (nothing else to learn), buy a stat
## 1-6: use the item in that slot, aiming actives at the cursor
## D / F: use your first / second utility spell, aimed at the cursor (Revive
##        works while you're dead)
## 7 (hold): preview the ward's sight at the cursor, cut by walls and
##        blocks; let go to place it (uses a charge of your ward-slot item).
##        Right-click while holding cancels.
## 8: use your relic's active (Relay Gate relics)
## Ordnance 1 to 4 (5v5; no default keys): start a team buff, paid from the
##        team pool first
## V (hold) or Alt + left-click (hold and drag): ping wheel at the cursor,
##        on the ground or the minimap; let go on a slice to ping it, or tap
##        for a quick "Look here" ping. Right-click or Esc cancels. A ping
##        started with the cursor on a visible enemy follows that enemy.
## Alt + left-click on a HUD ability, spell, item or objective timer: tell
##        your team about it ("Jump Drive ready in 40s", core/smart_pings.gd)
## Ctrl + left-drag on the minimap: draw for your team (ui/minimap.gd)
## Only enemies your team can see (fog of war) can be clicked.
## These are the default keys: every one can be remapped in Settings > Key
## bindings (core/keybinds.gd), so input is checked with Keybinds.pressed.
## (P, the shop window, is handled by the HUD.)

## Ward preview (place_ward held): the sight shape drawn at the cursor.
var _ward_preview: WardPreview = null

var champ = null
var cam: CameraRig = null
## Set by main.gd; asked whether the mouse is over a HUD panel.
var hud: Hud = null
var _awaiting_attack_move := false
## How far from an attack-move click an enemy can stand and still be taken
## when no enemy is under the cursor.
const ATTACK_MOVE_REACH := 4.0
## 5v5: T pressed, waiting for a left-click (map or minimap) to pick where to teleport.
var teleport_picking := false
var _show_range := false
## Ping wheel: open while V or Alt + left mouse is held (see _ping_input).
## "" when closed, else "key" or "mouse" (what has to be let go).
var _ping_hold := ""
var _ping_screen := Vector2.ZERO
var _ping_world := Vector3.ZERO
var _ping_time := 0.0
## The enemy under the cursor when the ping started (it follows them), or null.
var _ping_target = null
## Where the mouse is (screen), from the newest mouse event.
var _mouse_pos = null
## Outlines the unit under the cursor; made on the first frame.
var _hover: HoverOutline = null
## The ability being aimed before it casts (core/cast_aim.gd), made on first use.
var _cast_aim: CastAim = null
## The wheel only shows once the press is held this long or the mouse moves
## this far, so a tap is a quick ping without a flash of the wheel.
const PING_WHEEL_DELAY := 0.15
const PING_WHEEL_MOVE := 14.0


## Pings come before the GUI sees the event, so Alt + left-click works on
## the minimap too.
func _input(event: InputEvent) -> void:
	if Audio.settings_open():
		if _ping_hold != "":
			_cancel_ping()
		_drop_ward_preview()
		_cancel_aim()
		return
	if champ == null or not is_instance_valid(champ) or Game.game_over:
		if _ping_hold != "":
			_cancel_ping()
		return
	if event is InputEventMouse:
		_mouse_pos = event.position
	if _aim_input(event) or _attack_move_click(event):
		get_viewport().set_input_as_handled()
		return
	# Letting go of a hold-to-charge ability's key (Reel In) fires it. Checked
	# here, before the HUD can eat the key-up; a lost key-up just lets the
	# charge fill and fire by itself.
	if (event is InputEventKey or event is InputEventMouseButton) and not event.pressed and champ.is_charging() \
			and event.is_action_released("ability_" + champ.charging_key.to_lower()):
		champ.release_charge(cam.mouse_ground_point() if cam != null else null)
	# Typing in a text box (the shop search) is not a ping.
	var focus := get_viewport().gui_get_focus_owner()
	if event is InputEventKey and (focus is LineEdit or focus is TextEdit):
		return
	if (aimed_calldown >= 0 or (hud != null and hud._buffs != null and hud._buffs.choosing_lane)) and (event.is_action_pressed("main_menu") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT)):
		cancel_calldown()
		get_viewport().set_input_as_handled()
		return
	if _ping_input(event):
		get_viewport().set_input_as_handled()


## The cast aim, made on first use.
func aim() -> CastAim:
	if _cast_aim == null:
		_cast_aim = CastAim.new()
		_cast_aim.name = "CastAim"
		add_child(_cast_aim)
	return _cast_aim


## Ends an aimed cast (core/cast_aim.gd). Checked in _input, before the HUD
## or the minimap can take the click or key-up: letting go of a Quick With
## Indicator key casts; a Normal aim casts on a left-click (the ground, or
## the minimap spot under it; a click on another HUD panel is left to the
## panel); a right-click cancels and still moves, Esc cancels. True when it
## used the event.
func _aim_input(event: InputEvent) -> bool:
	if _cast_aim == null or not _cast_aim.is_aiming():
		return false
	var k := _cast_aim.key
	if _cast_aim.mode == Display.CAST_INDICATOR and (event is InputEventKey or event is InputEventMouseButton) \
			and not event.pressed and event.is_action_released("ability_" + k.to_lower()):
		_cast_aim.confirm(cast_point(k))
		return true
	if event.is_action_pressed("main_menu"):
		_cast_aim.cancel()
		return true
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		_cast_aim.cancel()
		return false
	if _cast_aim.mode == Display.CAST_NORMAL and event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT and not event.alt_pressed \
			and not teleport_picking and aimed_calldown < 0 and _ping_hold == "":
		var m := _mouse()
		if hud != null and hud.minimap_point(m) == null and hud.mouse_over_ui():
			return false
		_cast_aim.confirm(cast_point(k))
		return true
	return false


## A left-click while an attack-move is waiting: on the minimap it
## attack-moves to that spot (instead of moving the camera); on the ground
## it picks the target as before. Taken in _input so the minimap never sees
## it. A click on another HUD panel is left to the panel.
func _attack_move_click(event: InputEvent) -> bool:
	if not _awaiting_attack_move or not (event is InputEventMouseButton) or not event.pressed \
			or event.button_index != MOUSE_BUTTON_LEFT or event.alt_pressed or teleport_picking or aimed_calldown >= 0:
		return false
	if hud != null and hud.minimap_point(_mouse()) == null and hud.mouse_over_ui():
		return false
	_awaiting_attack_move = false
	_attack_move()
	return true


## Handles ping wheel input. Returns true when it used the event.
func _ping_input(event: InputEvent) -> bool:
	if _ping_hold != "":
		if event is InputEventMouseMotion:
			_ping_motion()
			return false
		if (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT) \
				or event.is_action_pressed("ui_cancel"):
			_cancel_ping()
			return true
		if _ping_hold == "key" and event.is_action_released("ping"):
			_finish_ping()
			return true
		if _ping_hold == "mouse" and event is InputEventMouseButton and not event.pressed \
				and event.button_index == MOUSE_BUTTON_LEFT:
			_finish_ping()
			return true
		return Keybinds.pressed(event, "ping")
	if Keybinds.pressed(event, "ping"):
		return _start_ping("key")
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
			and event.alt_pressed and not teleport_picking:
		if hud != null:
			var box := hud.announce_under(_mouse())
			if not box.is_empty():
				announce(box.kind, box.index, box.label)
				return true
		return _start_ping("mouse")
	return false


## Starts a ping at the mouse: on the minimap if it is over it, else on the
## ground under it. Over another HUD panel there is nothing to ping.
func _start_ping(how: String) -> bool:
	var m := _mouse()
	var on_map = hud.minimap_point(m) if hud != null else null
	if on_map == null and hud != null and hud.mouse_over_ui():
		return false
	_cancel_aim()
	_ping_hold = how
	_ping_screen = m
	_ping_world = on_map if on_map != null else _ground_at(m)
	_ping_target = null
	if on_map == null and cam != null:
		_ping_target = _enemy_at(_ping_world, cam.mouse_ray_lean())
	_ping_time = Time.get_ticks_msec() / 1000.0
	_awaiting_attack_move = false
	return true


func _ping_motion() -> void:
	if hud == null:
		return
	var m := _mouse()
	if not hud.ping_wheel_open() and m.distance_to(_ping_screen) >= PING_WHEEL_MOVE:
		hud.open_ping_wheel(_ping_screen)
	if hud.ping_wheel_open():
		hud.ping_wheel_mouse(m)


func _finish_ping() -> void:
	var type := PingWheel.choice(_ping_screen, _mouse())
	var target = _ping_target
	_cancel_ping()
	ping(type, _ping_world, target)


func _drop_ward_preview() -> void:
	if _ward_preview != null:
		_ward_preview.queue_free()
		_ward_preview = null


func _cancel_ping() -> void:
	_ping_hold = ""
	_ping_target = null
	if hud != null:
		hud.close_ping_wheel()


func _mouse() -> Vector2:
	return _mouse_pos if _mouse_pos != null else get_viewport().get_mouse_position()


## Where ability `key` aims: the ground under the cursor, or for a global
## ability (Lagrange's Co-Orbit and Transfer Orbit) the ally whose portrait or
## edge arrow is under the cursor, or the minimap spot under it.
func cast_point(key: String) -> Vector3:
	var a: AbilityData = champ.abilities.get(key) if champ != null else null
	if OrbitKit.is_global(a) and hud != null:
		var u = hud.ally_under(_mouse())
		if u != null and is_instance_valid(u):
			return u.global_position
	# The cursor over the minimap aims at that spot on the map (a skillshot
	# flies that way, a ground area lands as far toward it as it reaches).
	if hud != null:
		var on_map = hud.minimap_point(_mouse())
		if on_map is Vector3:
			return on_map
	return cam.mouse_ground_point()


## The ground point under screen point `m`.
func _ground_at(m: Vector2) -> Vector3:
	var origin := cam.steady_ray(m)
	var dir := cam.project_ray_normal(m)
	if absf(dir.y) < 0.0001:
		return cam.mouse_ground_point()
	return origin + dir * (-origin.y / dir.y)


## Places ping `type` at `p` for your team, or says why not.
## `target`: an enemy the ping follows (null for a ground ping).
func ping(type: int, p: Vector3, target = null) -> void:
	var why := Pings.ensure().request(champ, type, p, "", target)
	if why != "":
		if hud != null:
			hud.notice(why, Color(1.0, 0.8, 0.6))
		Game.emit_fx("order_failed", champ)


## Alt + left-click on a HUD box: announces it to your team (SmartPings).
func announce(kind: int, index: int, label := "") -> void:
	var why := Pings.ensure().announce(champ, kind, index, label)
	if why != "" and hud != null:
		hud.notice(why, Color(1.0, 0.8, 0.6))


func _unhandled_input(event: InputEvent) -> void:
	if champ == null or not is_instance_valid(champ):
		return
	if Game.game_over:
		if Keybinds.pressed(event, "restart"):
			var world := get_tree().current_scene
			if world != null and world.has_method("play_again"):
				world.play_again()
			else:
				get_tree().reload_current_scene()
		return
	# Esc cancels a pending pick (ward preview, base teleport, attack-move)
	# before it can open Settings.
	if event.is_action_pressed("main_menu") and (_ward_preview != null or teleport_picking or _awaiting_attack_move):
		_drop_ward_preview()
		teleport_picking = false
		_awaiting_attack_move = false
		get_viewport().set_input_as_handled()
		return

	# Left and right click move, attack and pick; the wheel zooms. Other mouse
	# buttons (middle, back, forward) can be bound to actions below.
	# Letting go of the ward key places the ward the preview showed.
	if event.is_action_released("place_ward") and _ward_preview != null:
		_drop_ward_preview()
		champ.order_place_ward(cam.mouse_ground_point())
		return
	# A click inside the shop or another HUD panel never reaches the world,
	# even when the button it hit was rebuilt (and left the tree) mid-click.
	if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT] \
			and hud != null and hud.mouse_over_ui():
		get_viewport().set_input_as_handled()
		return
	if aimed_calldown >= 0 and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_try_ground_calldown(cam.mouse_ground_point())
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		if event.button_index == MOUSE_BUTTON_RIGHT and _ward_preview != null:
			_drop_ward_preview()
			return
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_awaiting_attack_move = false
			teleport_picking = false
			_right_click()
		elif event.button_index == MOUSE_BUTTON_LEFT and teleport_picking:
			_pick_teleport(cam.mouse_ground_point())
		elif event.button_index == MOUSE_BUTTON_LEFT and _awaiting_attack_move:
			_awaiting_attack_move = false
			_attack_move()
		return

	var key := ""
	var level_key := ""
	for k in ["Q", "W", "E", "R"]:
		if Keybinds.pressed(event, "level_ability_" + k.to_lower()):
			level_key = k
		elif Keybinds.pressed(event, "ability_" + k.to_lower()):
			key = k
	if level_key != "":
		if not champ.order_level_ability(level_key) and hud != null \
				and champ.ability_points() == 0 and champ.pending_talent_tier() != null:
			hud.notice("That point is saved for your talent")
	elif key != "":
		_awaiting_attack_move = false  # a cast replaces a pending attack-move
		_ability_key(key)
	elif _pick_key(event) >= 0:
		_pick(_pick_key(event))
	elif _slot_key(event) >= 0:
		_awaiting_attack_move = false
		_cancel_aim()
		use_slot(_slot_key(event))
	elif Keybinds.pressed(event, "place_ward"):
		_awaiting_attack_move = false
		_cancel_aim()
		var wi = champ.inventory.ward_item() if champ.inventory != null else null
		if wi == null or champ.inventory.ward_charges <= 0 or Game.world == null:
			champ.order_place_ward(cam.mouse_ground_point())
		elif _ward_preview == null:
			_ward_preview = WardPreview.new()
			_ward_preview.setup(champ, wi, cam)
			Game.world.add_child(_ward_preview)
	elif Keybinds.pressed(event, "spell_1"):
		_awaiting_attack_move = false
		_cancel_aim()
		_use_spell(0)
	elif Keybinds.pressed(event, "spell_2"):
		_awaiting_attack_move = false
		_cancel_aim()
		_use_spell(1)
	elif Keybinds.pressed(event, "attack_move"):
		_cancel_aim()
		if Display.attack_move_on_press:
			_awaiting_attack_move = false
			_attack_move()
		else:
			_awaiting_attack_move = true
	elif Keybinds.pressed(event, "stop"):
		_awaiting_attack_move = false
		_cancel_aim()
		champ.stop()
	elif Keybinds.pressed(event, "recall"):
		_awaiting_attack_move = false
		_cancel_aim()
		champ.start_recall()
	elif Keybinds.pressed(event, "base_teleport"):
		_awaiting_attack_move = false
		_cancel_aim()
		# 5v5: T, then left-click near a destination on the map or minimap.
		# Online the server sends why it can't start (NetChampion.teleport_why).
		if Game.team_systems != null or champ.has_method("order_base_teleport"):
			var why: String = Game.team_systems.why_cannot_teleport(champ) if Game.team_systems != null else champ.teleport_why
			if why != "":
				teleport_picking = false
				if hud != null:
					hud.notice(why)
			else:
				cancel_calldown()
				teleport_picking = not teleport_picking
				if teleport_picking and hud != null:
					hud.notice("Teleport: left-click a lit destination (map or minimap)")
					hud.listen_minimap_clicks(_pick_teleport)
		elif hud != null:
			hud.notice("Base Teleport is unavailable on this map")
	elif Keybinds.pressed(event, "interact"):
		# What a kit put on the ground, then salvage, stored relay cells and ruins (core/team_systems.gd).
		if not champ.has_method("order_interact") and KitZone.use_near(champ):
			pass
		elif Game.team_systems != null:
			var why: String = Game.team_systems.interact(champ)
			if hud != null and why != "":
				hud.notice(why)
		elif Game.holdout != null:
			var why: String = Game.holdout.interact(champ)
			if hud != null and why != "":
				hud.notice(why)
		elif champ.has_method("order_interact"):
			champ.order_interact()  # online: the server answers with a notice
	elif Keybinds.pressed(event, "relic_active"):
		# Online the server fires it (NetChampion.order_relic_active).
		var why_relic: String = champ.order_relic_active() if champ.has_method("order_relic_active") \
				else Relics.use_active(champ)
		if hud != null and why_relic != "":
			hud.notice(why_relic)
	elif _team_buff_key(event) >= 0:
		start_team_buff(_team_buff_key(event))
	elif Keybinds.pressed(event, "toggle_last_hit_helper"):
		Game.last_hit_helper = not Game.last_hit_helper
	elif Keybinds.pressed(event, "death_recap"):
		if hud != null:
			hud.toggle_death_recap()
	elif Keybinds.pressed(event, "toggle_range"):
		_show_range = not _show_range
		champ.set_range_ring_visible(_show_range)


## Ability key `key` (Q..R) went down: cast now (Quick Cast, or nothing to
## aim) or start aiming it (core/cast_aim.gd). In Normal Cast the same key
## again cancels the aim.
func _ability_key(key: String) -> void:
	var a := aim()
	if a.is_aiming() and a.key == key:
		if a.mode == Display.CAST_NORMAL:
			a.cancel()
		return
	var mode := Display.cast_mode(key)
	if mode != Display.CAST_QUICK and CastAim.wants_aim(champ, key):
		a.start(champ, key, mode)
		a.aim_at(cast_point(key))
		return
	a.cancel()
	champ.cast(key, cast_point(key))


func _cancel_aim() -> void:
	if _cast_aim != null:
		_cast_aim.cancel()


## True while the Voyagers-only key is held: clicks skip everything else.
static func champions_only() -> bool:
	return InputMap.has_action("target_champions_only") and Input.is_action_pressed("target_champions_only")


## Ctrl + 1-4 (0-3) that `event` presses, or -1.
func _pick_key(event: InputEvent) -> int:
	for i in 4:
		if Keybinds.pressed(event, "talent_%d" % (i + 1)):
			return i
	return -1


## Ctrl + number: takes that talent when one is open, otherwise buys that
## stat with a leftover skill point.
func _pick(i: int) -> void:
	var picker: TalentPicker = hud._talents if hud != null else null
	if champ.pending_talent_tier() != null:
		if picker != null:
			picker.pick(i)
		else:
			champ.order_pick_talent(i)
	else:
		champ.order_stat_point(i)


## Item slot (0-5) whose key `event` presses, or -1. Keybinds.pressed
## skips a slot when another action owns the exact combo, so Ctrl + 1-4
## still pick talents and stat points.
func _slot_key(event: InputEvent) -> int:
	for i in Inventory.ITEM_SLOTS:
		if Keybinds.pressed(event, "item_slot_%d" % (i + 1)):
			return i
	return -1


## Number keys 1-6: use the item in that slot. A consumable is drunk; an
## item with an active fires it at the cursor. Says why in the
## HUD when nothing happens.
func use_slot(slot: int) -> void:
	if champ == null or champ.inventory == null:
		return
	var it: ItemData = champ.inventory.get_slot(slot)
	var why := ""
	if it == null:
		return
	if it.is_consumable():
		why = champ.inventory.why_cannot_use(it)
		if why == "" and (it.effect == "null_ward" or it.effect == "sweep"):
			champ.order_place_null_buoy(cam.mouse_ground_point(), it.id)
			return
		if why == "":
			champ.order_use_consumable(it.id)
			return
	elif it.active != null:
		var index: int = champ.inventory.active_items().find(it)
		if index >= 0 and champ.use_active(index, cam.mouse_ground_point()):
			return
		why = "not ready" if index >= 0 and not champ.can_use_active(index) \
				else champ.why_active_fails(index, cam.mouse_ground_point())
	else:
		why = "nothing to use"
	if hud != null and why != "":
		hud.notice("%s: %s" % [it.display_name, why])
	Game.emit_fx("order_failed", champ)


func _process(_delta: float) -> void:
	var picking_lane := hud != null and hud._buffs != null and hud._buffs.choosing_lane
	if aimed_calldown >= 0 or picking_lane:
		if not is_instance_valid(champ) or not champ.alive or Game.game_over:
			cancel_calldown()
		else:
			var index := 3 if picking_lane else aimed_calldown
			if champ is NetChampion:
				var rows: Array = champ.team_buffs.get("rows", [])
				if index >= rows.size() or rows[index].state != "Ready":
					cancel_calldown()
			elif Game.team_systems == null or Game.team_systems.why_cannot_buff(champ, Game.team_systems.buffs[index]) != "":
				cancel_calldown()
	if is_instance_valid(calldown_range) and is_instance_valid(champ):
		calldown_range.global_position = champ.global_position + Vector3.UP * 0.08
	if is_instance_valid(calldown_ring) and cam != null:
		calldown_ring.global_position = cam.mouse_ground_point() + Vector3.UP * 0.1
	if _ward_preview != null and (Game.game_over or Audio.settings_open()):
		_drop_ward_preview()
	if _ping_hold != "" and (Game.game_over or Audio.settings_open()):
		_cancel_ping()
	if hud != null:
		hud.set_teleport_preview(teleport_picking)
		# A held ping key opens the wheel after a moment even without moving.
		if _ping_hold != "" and not hud.ping_wheel_open() \
				and Time.get_ticks_msec() / 1000.0 - _ping_time >= PING_WHEEL_DELAY:
			hud.open_ping_wheel(_ping_screen)
			hud.ping_wheel_mouse(_mouse())
	_update_hover()
	if _cast_aim != null and _cast_aim.is_aiming():
		_cast_aim.aim_at(cast_point(_cast_aim.key))
	if champ == null or not is_instance_valid(champ) or Game.game_over:
		return
	if Audio.settings_open():
		return
	if champ.is_charging() and champ.abilities[champ.charging_key].kind in ["ram", "kit"] and cam != null \
			and Input.is_action_pressed("ability_" + champ.charging_key.to_lower()):
		champ.update_charge_aim(cam.mouse_ground_point())
	# Channeling a beam (Quasar's ultimate): the beam follows the cursor.
	if champ.get("beam_channel_left") != null and champ.beam_channel_left > 0.0:
		if hud == null or not hud.mouse_over_ui():
			champ.order_move(cam.mouse_ground_point())
		return
	# Holding right mouse on open ground keeps steering toward the cursor.
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and champ.attack_target == null:
		if hud != null and (hud.mouse_over_ui() or hud.minimap_busy()):
			return
		var p := cam.mouse_ground_point()
		if _enemy_at(p, cam.mouse_ray_lean()) == null:
			champ.order_move(p)


## White outline on the unit under the cursor (visuals/hover_outline.gd).
## None while the mouse is over the HUD or the minimap, or the ping wheel is up.
func _update_hover() -> void:
	if _hover == null:
		_hover = HoverOutline.new()
		add_child(_hover)
	_hover.viewer = champ if champ != null and is_instance_valid(champ) else null
	if cam == null or _ping_hold != "" or (hud != null and (hud.mouse_over_ui() or hud.minimap_busy() \
			or hud.minimap_point(_mouse()) != null)):
		_hover.update(null)
	else:
		_hover.update(cam.mouse_ground_point(), cam.mouse_ray_lean(), champions_only())


## Uses utility spell `index` at the cursor; says why on the HUD if it can't.
func _use_spell(index: int) -> void:
	if champ.use_spell(index, cam.mouse_ground_point()):
		return
	var why: String = champ.last_spell_error
	if hud != null and why != "":
		hud.notice(why)


func _team_buff_key(event: InputEvent) -> int:
	for i in 4:
		if Keybinds.pressed(event, "team_buff_%d" % (i + 1)):
			return i
	return -1


var aimed_calldown := -1
var calldown_ring: MeshInstance3D
var calldown_range: MeshInstance3D


func cancel_calldown() -> void:
	if hud != null and hud._minimap != null:
		hud._minimap.calldown_click = Callable()
	aimed_calldown = -1
	if is_instance_valid(calldown_ring):
		calldown_ring.queue_free()
	calldown_ring = null
	if is_instance_valid(calldown_range):
		calldown_range.queue_free()
	calldown_range = null
	if hud != null and hud._buffs != null:
		hud._buffs.choosing_lane = false


## 5v5: start the team buff in HUD slot `index` (Ordnance 1 = 0). Also used by
## the HUD's buff buttons.
func start_team_buff(index: int) -> void:
	_cancel_aim()
	if Game.team_systems == null and not champ is NetChampion:
		return
	cancel_calldown()
	var ts = Game.team_systems
	var state: Dictionary = ts.calldown_state(champ) if ts != null else champ.team_buffs
	var lane_index := index - 4 if index >= 4 else -1
	if lane_index >= 0:
		index = 3
	if state.is_empty() or index < 0 or index >= state.rows.size():
		return
	if Game.game_over or not champ.alive:
		return
	var row: Dictionary = state.rows[index]
	if row.why != "":
		if hud != null:
			hud.notice(row.why)
		return
	if teleport_picking:
		teleport_picking = false
		if hud != null:
			hud.listen_minimap_clicks(Callable())
	if index == 3 and lane_index < 0:
		if hud != null and hud._buffs != null:
			hud._buffs.choosing_lane = true
	elif index in [1, 2]:
		aimed_calldown = index
		calldown_ring = MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = row.radius - 0.08
		ring.outer_radius = row.radius
		calldown_ring.mesh = ring
		calldown_ring.material_override = Unit.make_ground_mat(row.color)
		Game.world.add_child(calldown_ring)
		if row.range > 0.0:
			calldown_range = AbilityFx._still_ring(Game.world, champ.global_position, row.color, row.range)
	else:
		_place_calldown(index, Vector3.INF, lane_index)
	if hud != null and hud._minimap != null and (aimed_calldown >= 0 or (hud._buffs != null and hud._buffs.choosing_lane)):
		hud._minimap.calldown_click = _minimap_calldown


func _minimap_calldown(point: Vector3, cancel: bool) -> void:
	if cancel:
		cancel_calldown()
	elif aimed_calldown >= 0:
		_try_ground_calldown(point)
	else:
		var lane := Game.lanes.find(Game.nearest_lane(point))
		if lane >= 0:
			start_team_buff(4 + lane)


func _try_ground_calldown(point: Vector3) -> void:
	if _place_calldown(aimed_calldown, point):
		cancel_calldown()


func _place_calldown(index: int, point: Vector3, lane_index := -1) -> bool:
	if Game.team_systems == null:
		champ.order_team_buff(index, point, lane_index)
		return false # An authoritative Used row confirms an online placement.
	else:
		var why: String = Game.team_systems.activate_buff(champ, Game.team_systems.buffs[index], point, lane_index)
		if not why.is_empty() and hud != null:
			hud.notice(why)
		return why.is_empty()


func _pick_teleport(p: Vector3) -> void:
	if not teleport_picking:
		return
	teleport_picking = false
	if Game.team_systems == null and champ.has_method("order_base_teleport"):
		champ.order_base_teleport(p)  # online: the server answers with a notice
		return
	if Game.team_systems == null:
		return
	var why: String = Game.team_systems.start_teleport(champ, p)
	if hud != null:
		hud.notice(why)


func _right_click() -> void:
	var p := cam.mouse_ground_point()
	var target = _enemy_at(p, cam.mouse_ray_lean())
	if target != null:
		champ.order_attack(target)
	else:
		champ.order_move(p)
		_spawn_click_marker(p, Color(0.5, 1.0, 0.5))


## Hud.minimap_move: a right-click on the minimap (`fresh`) or a drag while it's
## held. Goes through order_move, so online it's sent to the server.
func minimap_move(p: Vector3, fresh: bool) -> void:
	if champ == null or not is_instance_valid(champ) or Game.game_over:
		return
	if fresh:
		_awaiting_attack_move = false
		teleport_picking = false
		_spawn_click_marker(p, Color(0.5, 1.0, 0.5))
	champ.order_move(p)


func _attack_move() -> void:
	var on_map = hud.minimap_point(_mouse()) if hud != null else null
	if on_map is Vector3:
		champ.order_attack_move(on_map)
		_spawn_click_marker(on_map, Color(1.0, 0.45, 0.4))
		return
	var p := cam.mouse_ground_point()
	var target = attack_move_target(p, cam.mouse_ray_lean())
	if target != null:
		champ.order_attack(target)
	else:
		champ.order_attack_move(p)
	_spawn_click_marker(p, Color(1.0, 0.45, 0.4))


## The enemy an attack-move click goes for: the one under the cursor first
## (the unit the hover outline shows, the same as a right-click would hit),
## else the enemy nearest the click within ATTACK_MOVE_REACH. Wards and
## Shelter Domes are only taken when clicked on directly. Null: no target,
## so the click attack-moves to the ground point instead.
func attack_move_target(p: Vector3, lean := Vector3.ZERO):
	var direct = _enemy_at(p, lean)
	if direct != null:
		return direct
	var best = null
	var best_d := ATTACK_MOVE_REACH
	var only_champs := champions_only()
	for e in Game.visible_enemies_of(champ.team):
		if e.is_ward or e is ShelterDome:
			continue
		if only_champs and not (e.is_champion or e is Decoy):
			continue
		var d: float = Game.flat_dist(p, e.global_position)
		if d < best_d:
			best_d = d
			best = e
	return best


## The enemy under the cursor (ground point `p`, ray tilt `lean`), by the
## same rule as the hover outline, or null.
func _enemy_at(p: Vector3, lean := Vector3.ZERO):
	var best = null
	var best_score := INF
	var only_champs := champions_only()
	for e in Game.visible_enemies_of(champ.team):
		if only_champs and not (e.is_champion or e is Decoy):
			continue
		var d := HoverOutline.pick_distance(e, p, lean)
		if not HoverOutline.within_pick_radius(e, d):
			continue
		var score := HoverOutline.pick_score(e, d)
		if score < best_score:
			best_score = score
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
