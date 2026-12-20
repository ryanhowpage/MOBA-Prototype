class_name ReactorFx
extends RefCounted
## Trigger cues for Reactor page Modules (core/reactor_page_modules_*.gd), in
## the Module's class group color (the same hue as that class's relic and the
## Module's icon, art/reactor/<id>.png). Module code sends one Game.fx
## "reactor" event each time a Module triggers, with info {id, target, r, d}
## (only id is needed); FxDirector.describe packs it as mid, tgt, r and d, so
## online clients draw the same as offline.
##
## Every cue pops the Module's icon over the Voyager's head and plays a
## Module-specific effect below it. Modules that can fire many times a
## second (stacking hits, redirects, auras) are held to one cue per
## REPEAT_GAP per Voyager, so a long fight never turns into a light show.

## Class group -> cue color. Matches GROUP_COLOR in tools/ability_icons/reactor.py.
const GROUP_COLOR := {
	"Assassin": Color("7575ff"), "Fighter": Color("ff531f"), "Mage": Color("cb53ff"),
	"Marksman": Color("ffba1f"), "Tank": Color("c9d6ea"), "Engage": Color("6442ff"),
	"Warden": Color("30baff"), "Enchanter": Color("53ffa9"),
}
## Modules that trigger often: one cue per REPEAT_GAP seconds per Voyager.
const FREQUENT := ["grinder", "belt_feed", "bodyguard", "power_share", "signal_boost",
	"closing_speed", "kite_jets", "sweet_spot", "lone_signal", "long_fuse", "decoy_beacon", "escort_link"]
const REPEAT_GAP := 1.2
## How long the floating icon stays, and how high over the head it sits.
const ICON_LIFE := 0.9
const ICON_HEIGHT := 2.7

static var _icons := {}
static var _last := {}


## The cue color of Module `id` (white for unknown ids).
static func color_of(id: String) -> Color:
	var o: ReactorPageOption = ReactorPage.rules().find(id) if ReactorPage.rules() != null else null
	if o == null:
		return Color(0.85, 0.9, 1.0)
	return GROUP_COLOR.get(o.group, Color(0.85, 0.9, 1.0))


## A recipe dictionary for AbilityFx's particle helpers, in the Module's color.
static func recipe(id: String) -> Dictionary:
	var rec := FxCatalog.fallback("reactor:" + id)
	var c := color_of(id)
	rec["color"] = c
	rec["accent"] = c.lightened(0.45)
	return rec


## The Module's icon texture (null if it isn't drawn).
static func icon(id: String) -> Texture2D:
	if not _icons.has(id):
		var path := "res://art/reactor/%s.png" % id
		_icons[id] = load(path) if ResourceLoader.exists(path) else null
	return _icons[id]


## True if this cue should be skipped as a repeat (same Voyager and Module
## inside REPEAT_GAP). Records the time otherwise.
static func _throttled(u, id: String) -> bool:
	if not id in FREQUENT:
		return false
	var key := "%d:%s" % [u.get_instance_id(), id]
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last.get(key, -100.0)) < REPEAT_GAP:
		return true
	if _last.size() >= 256:
		_last.clear()
	_last[key] = now
	return false


static func play(ev: Dictionary) -> void:
	if not AbilityFx.enabled():
		return
	var u = ev.get("unit")
	if not AbilityFx._ok(u) or not AbilityFx.viewer_sees(u):
		return
	var id := str(ev.get("mid", ""))
	if id == "" or _throttled(u, id):
		return
	var rec := recipe(id)
	var col: Color = rec.color
	var sc := AbilityFx._scale(u)
	var chest := Vector3(0, 1.0 * sc, 0)
	var tgt = ev.get("tgt")
	var tgt_ok := AbilityFx._ok(tgt) and AbilityFx.viewer_sees(tgt)
	var r := float(ev.get("r", 0.0))
	var d := float(ev.get("d", 0.0))
	pop_icon(u, id, col)
	match id:
		# ---- Assassin
		"afterburner":
			# A cut of light through the target and a burn ring at the dash's end.
			var root := AbilityFx.attach_root(u, 0.9)
			if root == null:
				return
			AbilityFx.flash(root, chest, col, 1.8 * sc, 0.3)
			AbilityFx.shock_ring(root, Vector3.ZERO, rec.accent, 2.2 * sc, 0.5, 0.18)
			AbilityFx.burst(root, chest, rec, 0.8 * sc)
			if tgt_ok:
				_strike(tgt, col, rec)
		"clean_exit":
			# The heal: a column and a rising shell, a collapse on the victim.
			var root := AbilityFx.attach_root(u, 1.2)
			if root == null:
				return
			AbilityFx.pillar(root, Vector3.ZERO, col, 3.4 * sc, 0.6 * sc, 0.7)
			AbilityFx.nova(root, chest, rec.accent, 1.5 * sc, 0.6, 1.0)
			AbilityFx.spiral(root, rec, sc)
			if tgt_ok:
				_mark(tgt, col, 0.5)
		"lone_signal":
			# A crosshair ring closing on the lone target.
			if tgt_ok:
				_mark(tgt, col, 0.45)
		# ---- Fighter
		"scavenger":
			# A stack gained: sparks spiral in, a short column.
			var root := AbilityFx.attach_root(u, 1.0)
			if root == null:
				return
			AbilityFx.spiral(root, rec, sc * 1.2)
			AbilityFx.pillar(root, Vector3.ZERO, col, 2.8 * sc, 0.5 * sc, 0.6)
			AbilityFx.flash(root, Vector3(0, 1.7 * sc, 0), rec.accent, 1.6 * sc, 0.4)
		"grinder":
			# A grinding ring on the target that tightens.
			if tgt_ok:
				var root := AbilityFx.attach_root(tgt, 0.6)
				if root != null:
					var tsc := AbilityFx._scale(tgt)
					AbilityFx.collapse_ring(root, Vector3.ZERO, col, 1.6 * tsc, 0.35, 0.16)
					AbilityFx.burst(root, Vector3(0, 1.0 * tsc, 0), rec, 0.5 * tsc)
		"field_welder":
			# A welding flare at the chest and a soft heal shell.
			var root := AbilityFx.attach_root(u, 1.2)
			if root == null:
				return
			AbilityFx.flash(root, chest, Color.WHITE, 1.0 * sc, 0.2)
			AbilityFx.flash(root, chest, col, 1.6 * sc, 0.5)
			AbilityFx.nova(root, chest, rec.accent, 1.3 * sc, 0.8, 0.0)
			AbilityFx.burst(root, chest, rec, 0.7 * sc)
		# ---- Mage
		"overload":
			# A strike of light down onto the target and a ring blowing out.
			if tgt_ok:
				var root := AbilityFx.spawn_root(tgt.global_position, 1.0)
				if root != null:
					var tsc := AbilityFx._scale(tgt)
					AbilityFx.pillar(root, Vector3.ZERO, col, 6.0 * tsc, 0.7 * tsc, 0.5)
					AbilityFx.flash(root, Vector3(0, 1.0 * tsc, 0), rec.accent, 2.4 * tsc, 0.35)
					AbilityFx.shock_ring(root, Vector3.ZERO, col, 2.8 * tsc, 0.5, 0.18)
					AbilityFx.burst(root, Vector3(0, 1.0 * tsc, 0), rec, 1.0 * tsc)
		"long_fuse":
			# A thin fuse line from caster to target, a pop at the far end.
			if tgt_ok:
				AbilityFx.beam(u.global_position + chest, tgt.global_position + Vector3(0, 1.0, 0), col, 0.35, 0.05)
				_strike(tgt, col, rec)
		"mana_furnace":
			# The charged hit: a burst of furnace fire on the target.
			if tgt_ok:
				var root := AbilityFx.spawn_root(tgt.global_position, 0.9)
				if root != null:
					var tsc := AbilityFx._scale(tgt)
					AbilityFx.nova(root, Vector3(0, 1.0 * tsc, 0), col, 1.8 * tsc, 0.45, 0.0)
					AbilityFx.flash(root, Vector3(0, 1.0 * tsc, 0), rec.accent, 2.2 * tsc, 0.35)
					AbilityFx.burst(root, Vector3(0, 1.0 * tsc, 0), rec, 1.0 * tsc)
					AbilityFx.pillar(root, Vector3.ZERO, col, 3.0 * tsc, 0.6 * tsc, 0.4)
		# ---- Marksman
		"kite_jets":
			# A jet puff at the feet.
			var root := AbilityFx.spawn_root(u.global_position, 0.8)
			if root == null:
				return
			AbilityFx.shock_ring(root, Vector3.ZERO, col, 1.8 * sc, 0.4, 0.14)
			AbilityFx.burst(root, Vector3(0, 0.3, 0), rec, 0.6 * sc)
		"belt_feed":
			# A belt link clicking in: a quick small ring.
			var root := AbilityFx.attach_root(u, 0.6)
			if root == null:
				return
			AbilityFx.shock_ring(root, Vector3.ZERO, rec.accent, 1.3 * sc, 0.3, 0.12)
			AbilityFx.flash(root, chest, col, 1.0 * sc, 0.2)
		"sweet_spot":
			# The edge-of-range hit: a range-edge ring flash on the target.
			if tgt_ok:
				_mark(tgt, col, 0.35)
				_strike(tgt, col, rec)
		# ---- Tank
		"bulkhead_seal":
			# Hatches slam shut: a hex shell, a column, and a held ring while it lasts.
			var root := AbilityFx.attach_root(u, 1.4)
			if root == null:
				return
			AbilityFx.nova(root, chest, col, 1.9 * sc, 0.6, 1.0)
			AbilityFx.pillar(root, Vector3.ZERO, col, 3.6 * sc, 0.8 * sc, 0.6)
			AbilityFx.shock_ring(root, Vector3.ZERO, rec.accent, 2.6 * sc, 0.6, 0.2)
			RelicFx.held_aura(u, rec, d if d > 0.0 else 4.0, false)
		"salvage_armor":
			# Scrap plates spiral in and lock on.
			var root := AbilityFx.attach_root(u, 1.1)
			if root == null:
				return
			AbilityFx.spiral(root, rec, sc * 1.3)
			AbilityFx.nova(root, chest, col, 1.6 * sc, 0.6, 1.0)
			AbilityFx.ground_flash(root, rec, 1.8 * sc, rec.accent)
		"decoy_beacon":
			# A ring on the attacker it marked, a pulse on the holder.
			var root := AbilityFx.attach_root(u, 0.8)
			if root != null:
				AbilityFx.shock_ring(root, Vector3.ZERO, col, 2.0 * sc, 0.5, 0.12)
			if tgt_ok:
				_mark(tgt, col, 0.45)
		# ---- Engage
		"ablative_entry":
			# The shield snapping on after the dash.
			var root := AbilityFx.attach_root(u, 1.0)
			if root == null:
				return
			AbilityFx.nova(root, chest, col, 1.7 * sc, 0.6, 1.0)
			AbilityFx.flash(root, chest, rec.accent, 1.8 * sc, 0.35)
			AbilityFx.shock_ring(root, Vector3.ZERO, rec.accent, 2.0 * sc, 0.45, 0.14)
		"closing_speed":
			# Speed lines at the feet as it turns on.
			var root := AbilityFx.attach_root(u, 0.8)
			if root == null:
				return
			AbilityFx.shock_ring(root, Vector3.ZERO, col, 1.6 * sc, 0.35, 0.1)
			AbilityFx.burst(root, Vector3(0, 0.4, 0), rec, 0.6 * sc)
		"go_signal":
			# A flare straight up and a wide ring over the allies it reaches.
			var root := AbilityFx.spawn_root(u.global_position, 1.4)
			if root == null:
				return
			AbilityFx.pillar(root, Vector3.ZERO, col, 7.0 * sc, 0.5 * sc, 0.8)
			AbilityFx.flash(root, Vector3(0, 6.5 * sc, 0), rec.accent, 2.6 * sc, 0.6)
			AbilityFx.shock_ring(root, Vector3.ZERO, col, r if r > 0.0 else 8.0, 0.9, 0.06)
			AbilityFx.ground_flash(root, rec, 2.0 * sc, rec.accent)
		# ---- Warden
		"escort_link":
			# The tether to the escorted ally.
			if tgt_ok:
				AbilityFx.beam(u.global_position + chest, tgt.global_position + Vector3(0, 1.0, 0), col, 0.5, 0.06)
				_ring_on(tgt, col, 0.5)
			_ring_on(u, col, 0.5)
		"bodyguard":
			# The redirected hit: a beam from the ally to the holder.
			if tgt_ok:
				AbilityFx.beam(tgt.global_position + Vector3(0, 1.0, 0), u.global_position + chest, rec.accent, 0.3, 0.07)
			var root := AbilityFx.attach_root(u, 0.6)
			if root != null:
				AbilityFx.nova(root, chest, col, 1.3 * sc, 0.35, 1.0)
		"perimeter":
			# The intruder lit up as it crosses the perimeter.
			if tgt_ok:
				_mark(tgt, col, 0.5)
				var root := AbilityFx.attach_root(tgt, 0.8)
				if root != null:
					AbilityFx.pillar(root, Vector3.ZERO, col, 3.0, 0.4, 0.5)
		# ---- Enchanter
		"signal_boost", "power_share":
			# A broadcast ring out to the aura's reach.
			var root := AbilityFx.spawn_root(u.global_position, 1.0)
			if root == null:
				return
			AbilityFx.shock_ring(root, Vector3.ZERO, col, r if r > 0.0 else 8.0, 0.8, 0.05)
			AbilityFx.flash(root, chest, rec.accent, 1.2 * sc, 0.3)
		"supply_line":
			# Gold passed down a line to the ally who got the takedown.
			if tgt_ok:
				AbilityFx.beam(u.global_position + chest, tgt.global_position + Vector3(0, 1.0, 0), Color(1.0, 0.82, 0.35), 0.6, 0.07)
				var root := AbilityFx.attach_root(tgt, 1.0)
				if root != null:
					AbilityFx.spiral(root, rec, AbilityFx._scale(tgt))
			var mine := AbilityFx.attach_root(u, 1.0)
			if mine != null:
				AbilityFx.flash(mine, chest, Color(1.0, 0.82, 0.35), 1.4 * sc, 0.4)
				AbilityFx.burst(mine, chest, rec, 0.6 * sc)
		_:
			var root := AbilityFx.attach_root(u, 0.8)
			if root != null:
				AbilityFx.flash(root, chest, col, 1.6 * sc, 0.35)
				AbilityFx.shock_ring(root, Vector3.ZERO, rec.accent, 1.8 * sc, 0.4, 0.14)


## The Module's icon popping up over `u`'s head, rising a little as it fades.
static func pop_icon(u, id: String, col: Color) -> void:
	var tex := icon(id)
	if tex == null or not AbilityFx.enabled():
		return
	var sc := AbilityFx._scale(u)
	var old = u.get_node_or_null("ReactorIcon")
	if old != null:
		old.name = "ReactorIcon_old"
		old.queue_free()
	var s := Sprite3D.new()
	s.name = "ReactorIcon"
	s.texture = tex
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.no_depth_test = true
	s.shaded = false
	s.render_priority = 10
	s.pixel_size = 0.0042 * sc
	s.position = Vector3(0, ICON_HEIGHT * sc, 0)
	s.modulate = Color(1, 1, 1, 0.0)
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	u.add_child(s)
	var tw := s.create_tween()
	tw.tween_property(s, "modulate", Color(1, 1, 1, 1), 0.08)
	tw.parallel().tween_property(s, "scale", Vector3.ONE * 1.15, 0.08).from(Vector3.ONE * 0.6)
	tw.tween_property(s, "scale", Vector3.ONE, 0.1)
	tw.tween_interval(ICON_LIFE - 0.45)
	tw.tween_property(s, "modulate", Color(col, 0.0), 0.27)
	tw.parallel().tween_property(s, "position:y", s.position.y + 0.35 * sc, 0.27)
	tw.tween_callback(s.queue_free)


## A ring collapsing onto `t` (a mark, a reveal, a focus).
static func _mark(t, col: Color, life: float) -> void:
	var root := AbilityFx.attach_root(t, life + 0.3)
	if root == null:
		return
	var tsc := AbilityFx._scale(t)
	AbilityFx.collapse_ring(root, Vector3.ZERO, col, 2.2 * tsc, life, 0.16)
	AbilityFx.collapse_ring(root, Vector3.ZERO, col.lightened(0.4), 1.4 * tsc, life * 0.8, 0.1)


## A short hit flare on `t`.
static func _strike(t, col: Color, rec: Dictionary) -> void:
	var root := AbilityFx.spawn_root(t.global_position, 0.7)
	if root == null:
		return
	var tsc := AbilityFx._scale(t)
	AbilityFx.flash(root, Vector3(0, 1.0 * tsc, 0), col, 1.8 * tsc, 0.3)
	AbilityFx.burst(root, Vector3(0, 1.0 * tsc, 0), rec, 0.7 * tsc)


## A small ring under `t`.
static func _ring_on(t, col: Color, life: float) -> void:
	var root := AbilityFx.attach_root(t, life + 0.2)
	if root == null:
		return
	AbilityFx.shock_ring(root, Vector3.ZERO, col, 1.5 * AbilityFx._scale(t), life, 0.1)
