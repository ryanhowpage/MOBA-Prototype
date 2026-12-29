class_name BondFx
extends RefCounted
## Draws a lore bond firing (core/synergies.gd): one look and one sting per
## bond template, so every player can tell what happened from across the map.
## Presentation only. Synergies emits Game.fx("bond", unit, pos, info) with
## info {bond, template, partner, target}; FxDirector calls play() offline
## and the server's event stream calls it online, so both look the same.
##   unit:    the partner whose action fired the bond (the caster)
##   partner: the other bonded Voyager (null for rival/squad)
##   target:  the enemy involved, if any (setup, crew, rival)
## The "<Bond name>!" callout text is drawn by the UI (ui/bond_callout.gd).

const COLORS := {
	"setup": Color("ffb547"), "callout": Color("5aa2ff"), "rescue": Color("ff6b62"),
	"relay": Color("4fd6d0"), "crew": Color("c58cff"), "echo": Color("ffd54f"),
	"rival": Color("ff8a3d"), "squad": Color("5fe08a"),
}
const LIFE := 0.9


static func color_of(template: String) -> Color:
	return COLORS.get(template, Color("ffd54f"))


static func play(info: Dictionary) -> void:
	var t: String = str(info.get("template", ""))
	var u = info.get("unit")
	var p = info.get("partner")
	var tgt = info.get("target")
	var col := color_of(t)
	# Fog: draw only on units the viewer can see, so a beam or pulse never
	# points at someone hidden (an unseen bond still plays its callout through
	# the UI, which handles fog on its own).
	var team := Game.viewer_team()
	if not _seen(u, team):
		u = null
	if not _seen(p, team):
		p = null
	if not _seen(tgt, team):
		tgt = null
	var anchor = u if _ok(u) else (p if _ok(p) else (tgt if _ok(tgt) else null))
	if anchor == null:
		return
	match t:
		"setup":
			_burst(tgt if _ok(tgt) else anchor, col, 1.0)
		"callout":
			if _ok(u) and _ok(p):
				AbilityFx.beam(_chest(u), _chest(p), col, 0.45, 0.08)
			_glow(p if _ok(p) else anchor, col)
		"rescue":
			var hurt = p if _ok(p) else anchor
			_pulse(hurt, col, 3)
			if _ok(u) and _ok(p):
				AbilityFx.beam(_chest(p), _chest(u), col, 0.6, 0.12)
		"relay":
			_ring(anchor, col, 2.6, 0.7)
		"crew":
			if _ok(tgt):
				if _ok(u):
					AbilityFx.beam(_chest(u), _chest(tgt), col, 0.3, 0.06)
				if _ok(p):
					AbilityFx.beam(_chest(p), _chest(tgt), col, 0.3, 0.06)
				_burst(tgt, col, 0.8)
			else:
				_burst(anchor, col, 0.8)
		"echo":
			var reach := 6.0
			if _ok(u) and _ok(p):
				reach = clampf(Game.flat_dist(u.global_position, p.global_position), 3.0, 16.0)
			_ring(anchor, col, reach, 0.6)
			if _ok(p):
				_glow(p, col)
		"rival":
			_burst(tgt if _ok(tgt) else anchor, col, 1.4)
			_ring(tgt if _ok(tgt) else anchor, col, 3.5, 0.5)
		"squad":
			_glow(anchor, col)
		_:
			_burst(anchor, col, 0.8)
	Audio.play_at("bonds/" + t, anchor.global_position, 0.0 if _mine(u, p) else -4.0)


static func _seen(x, team: int) -> bool:
	return _ok(x) and (team < 0 or Game.can_see(team, x))


static func _ok(x) -> bool:
	return x != null and is_instance_valid(x) and x.is_inside_tree()


static func _mine(u, p) -> bool:
	var me = Game.player
	return me != null and (u == me or p == me)


static func _chest(x) -> Vector3:
	return x.global_position + Vector3(0, 1.0 * _scale(x), 0)


static func _scale(x) -> float:
	return clampf(float(x.get("radius") if x.get("radius") != null else 0.55) / 0.55, 0.6, 2.5)


static func _burst(x, col: Color, size: float) -> void:
	var sc := _scale(x)
	var root := AbilityFx.spawn_root(_chest(x), LIFE)
	if root == null:
		return
	AbilityFx.flash(root, Vector3.ZERO, col, 1.6 * sc * size, 0.25)
	AbilityFx.shock_ring(root, Vector3(0, -1.0 * sc, 0), col, 1.6 * sc * size, 0.35, 0.12)


static func _glow(x, col: Color) -> void:
	var sc := _scale(x)
	var root := AbilityFx.spawn_root(_chest(x), LIFE)
	if root == null:
		return
	AbilityFx.flash(root, Vector3.ZERO, col.lightened(0.2), 1.2 * sc, 0.45)


static func _ring(x, col: Color, radius: float, life: float) -> void:
	var root := AbilityFx.spawn_root(x.global_position + Vector3(0, 0.1, 0), life + 0.1)
	if root == null:
		return
	AbilityFx.shock_ring(root, Vector3.ZERO, col, radius, life, 0.16)


static func _pulse(x, col: Color, times: int) -> void:
	for i in times:
		if i == 0:
			_ring(x, col, 1.4 * _scale(x), 0.4)
		else:
			var target: WeakRef = weakref(x)
			Game.get_tree().create_timer(0.25 * i, false).timeout.connect(func():
				var unit = target.get_ref()
				if _seen(unit, Game.viewer_team()):
					_ring(unit, col, 1.4 * _scale(unit), 0.4))
