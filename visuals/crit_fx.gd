class_name CritFx
extends RefCounted
## Draws a critical hit (core/crits.gd): a big floating number with "!",
## gold for attack crits and cyan for spell crits, a flash and spark ring on
## the target, and a crit sound. Presentation only; FxDirector calls pop()
## for the "crit" event, offline from Game.fx and online from the server's
## event stream, so both look the same. With combat text's damage numbers on
## (visuals/combat_text.gd) the number is left to it; off, crits are still
## numbered here.

const LIFE := 0.9
## Font size of a crit dealt or taken by your own champion, and of anyone else's.
const SIZE_MINE := 72
const SIZE_OTHER := 52


static func pop(ev: Dictionary) -> void:
	var u = ev.get("unit")
	if u == null or not is_instance_valid(u) or not u.is_inside_tree():
		return
	var me = Game.player
	var team := Game.viewer_team()
	if team >= 0 and not Game.can_see(team, u):
		return
	var spell := int(ev.get("ck", Crits.ATTACK)) == Crits.SPELL
	var col: Color = DarkRelay.CRIT_SPELL if spell else DarkRelay.CRIT_ATTACK
	var src = ev.get("src")
	var mine: bool = me != null and (src == me or u == me)
	var sc: float = clampf(u.radius / 0.55, 0.6, 2.5)
	var root := AbilityFx.spawn_root(u.global_position + Vector3(0, 1.0 * sc, 0), LIFE + 0.1)
	if root == null:
		return
	root.add_to_group("crit_fx")
	AbilityFx.flash(root, Vector3.ZERO, col, 1.5 * sc, 0.22)
	AbilityFx.shock_ring(root, Vector3(0, -1.0 * sc, 0), col, (1.8 if spell else 1.4) * sc, 0.35, 0.14)
	# With damage numbers on, your own crits are numbered by CombatText (in
	# their damage type's color) and other players' crits keep just the flash
	# and sound, so teamfights stay readable. Off, every crit is numbered.
	if not Display.damage_numbers:
		_number(root, int(round(float(ev.get("amt", 0.0)))), col, mine, sc)
	Audio.play_at("crit_spell" if spell else "crit_attack", u.global_position, 0.0 if mine else -6.0)


static func _number(root: Node3D, amount: int, col: Color, mine: bool, sc: float) -> void:
	var l := Label3D.new()
	l.name = "CritNumber"
	l.text = "%d!" % amount
	l.font_size = SIZE_MINE if mine else SIZE_OTHER
	l.outline_size = 14
	# Design system: numbers you glance at are in the display face.
	l.font = DarkRelay.display_font(true)
	l.modulate = col.lightened(0.15)
	l.outline_modulate = Color(DarkRelay.VOID, 0.9)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = false
	l.pixel_size = 0.006
	l.render_priority = 10
	l.position = Vector3(randf_range(-0.3, 0.3), 1.2 * sc, 0)
	l.scale = Vector3.ONE * 0.4
	root.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector3.ONE * 1.25, 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "scale", Vector3.ONE, 0.08)
	tw.set_parallel()
	tw.tween_property(l, "position:y", l.position.y + 1.4, LIFE - 0.17).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, LIFE - 0.17).set_delay(0.3)
	tw.tween_property(l, "outline_modulate:a", 0.0, LIFE - 0.17).set_delay(0.3)
