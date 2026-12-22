class_name ReactorFx
extends RefCounted
## Trigger cues for Reactor page Modules (core/reactor_page_modules_*.gd), in
## the Module's class group color (the same hue as that class's relic and the
## Module's icon, art/reactor/<id>.png). Module code sends one Game.fx
## "reactor" event each time a Module triggers, with info {id, target, r, d}
## (only id is needed); FxDirector.describe packs it as mid, tgt, r and d, so
## online clients draw the same as offline.
##
## Every cue pops the Module's icon over the Voyager's head and plays the
## Module's own effect below it, real 3D that stands up off the deck like the
## abilities' (jets, plates, a cutting wheel, lightning...). Modules that can fire many times a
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

## What Module `id`'s cue is made of: [matter, thing] (visuals/moment_kit.gd).
const STUFF := {
	"afterburner": ["fire", "casing"], "clean_exit": ["light", "drop"], "lone_signal": ["light", "shard"],
	"scavenger": ["metal", "scrap"], "grinder": ["metal", "cog"], "field_welder": ["fire", "rivet"],
	"overload": ["volt", "bolt"], "long_fuse": ["fire", "shard"], "mana_furnace": ["fire", "shard"],
	"kite_jets": ["air", "casing"], "belt_feed": ["metal", "casing"], "sweet_spot": ["light", "arrow"],
	"bulkhead_seal": ["metal", "plate"], "salvage_armor": ["metal", "rivet"], "decoy_beacon": ["light", "lamp"],
	"ablative_entry": ["glass", "tile"], "closing_speed": ["air", "arrow"], "go_signal": ["fire", "star"],
	"escort_link": ["metal", "link"], "bodyguard": ["glass", "tile"], "perimeter": ["light", "spike"],
	"signal_boost": ["light", "arrow"], "power_share": ["volt", "bolt"], "supply_line": ["metal", "nut"],
}
const GOLD := Color(1.0, 0.78, 0.25)

static var _paints := {}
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
	var tgt = ev.get("tgt")
	if not AbilityFx._ok(tgt) or not AbilityFx.viewer_sees(tgt):
		tgt = null
	pop_icon(u, id, color_of(id))
	_cue(id, u, tgt, float(ev.get("r", 0.0)), float(ev.get("d", 0.0)))


## What Module `id` looks like as it goes off for `u` (`tgt` is null when it has
## nobody in sight to act on). A FREQUENT one is two to four draws and gone in
## about half a second.
static func _cue(id: String, u, tgt, r: float, d: float) -> void:
	var p := paint(id)
	var sc := AbilityFx._scale(u)
	var chest := Vector3(0, 1.0 * sc, 0)
	var ts := AbilityFx._scale(tgt) if tgt != null else 1.0
	var tc := Vector3(0, 1.0 * ts, 0)
	match id:
		# ---- Assassin
		"afterburner":
			# Jets kick out of the heels, and the one it hits catches fire.
			var root := AbilityFx.attach_root(u, 1.0)
			if root != null:
				FlameFx.light(root, p.glow, FlameFx.ring(7, 0.55 * sc, 0.6 * sc, 1.25 * sc), 0.6)
				MomentKit.puff(root, p, 0.5 * sc, 0.6, 2.4, 0.7)
			var hit := _at(tgt, 1.1)
			if hit != null:
				FlameFx.light(hit, p.glow, FlameFx.ring(9, 0.6 * ts, 0.75 * ts, 1.7 * ts), 0.75)
				MomentKit.sparks(hit, p, tc, 16, 4.0, 4.4, 0.7)
				MomentKit.flash(hit, p, tc, 0.55 * ts)
		"clean_exit":
			# The takedown's life winds up around the killer.
			_heal(u, p, sc)
			var hit := _at(tgt, 0.8)
			if hit != null:
				MomentKit.circle(hit, p, 8, 1.4 * ts, 0.8 * ts, 0.28 * ts, 0.5, {"enter": 0.05, "leave": 0.42, "to_r": 0.05, "to_y": 0.6, "whirl": 2.6}, 0.0, 0.5 * ts)
				MomentKit.hoops(hit, p.glow, [[0.15, 1.5 * ts, 0.26, 0.0]], 0.45, {"swell": Vector2(1.0, 0.15), "climb": 1.2})
		"lone_signal":
			# Sights close on the one who stands alone.
			var on := _on(tgt, 0.7)
			if on != null:
				_sights(on, p, ts, 0.5)
				MomentKit.circle(on, p, 4, 1.7 * ts, 0.95 * ts, 0.42 * ts, 0.5, {"enter": 0.08, "leave": 0.2, "from_r": 1.0, "to_r": 0.35, "to_y": 0.0, "spin": 2.0, "tumble": 0.0})
		# ---- Fighter
		"scavenger":
			# Scrap off the wreck flies in and locks on to the hull.
			var root := AbilityFx.attach_root(u, 1.3)
			if root != null:
				OrbitFx.hang(root, OrbitFx.scrap(), p.low, p.high, OrbitFx.ring(10, 2.0 * sc, 0.5 * sc, Vector3.ONE * 0.36 * sc, 0.0, 0.5, 0.8), 0.6, {"enter": 0.1, "leave": 0.45, "to_r": 0.2, "to_y": 0.6 * sc, "whirl": 2.4, "spin": 1.0, "glow": 0.6})
				MomentKit.later(root, 0.5, func() -> void:
					MomentKit.sparks(root, p, chest, 18, 3.4, 3.0, 0.55, 0.0, 0.4 * sc)
					MomentKit.hoops(root, p.glow, [[0.8 * sc, 1.0 * sc, 0.26, 0.0]], 0.4, {"swell": Vector2(0.45, 1.0)}))
		"grinder":
			# A cutting wheel bites into the target.
			var on := _on(tgt, 0.7)
			if on != null:
				var side: Vector3 = (u.global_position - tgt.global_position) * Vector3(1, 0, 1)
				side = (side.normalized() if side.length() > 0.01 else Vector3.BACK) * 0.55 * ts
				var wheel := Node3D.new()
				on.add_child(wheel)
				wheel.position = side + Vector3(0, 0.95 * ts, 0)
				# On edge, turning into the hull.
				wheel.basis = Basis(Quaternion(Vector3.UP, side.normalized().cross(Vector3.UP)))
				GearFx.turn(wheel, GearFx.cog(), p.low, Vector3.ZERO, 0.55 * ts, 16.0, 0.5, 0.5, p.high)
				SprayFx.burst(on, MomentKit.spark(), 16, wheel.position, 0.1, 1.6, 2.6, 0.11, 0.45, {"cold": p.glow[0], "hot": p.glow[2], "glow": 2.6, "cool": 0.4, "gravity": 9.0}, side.normalized() * 2.6)
		"field_welder":
			# A torch closes the hull up: a hard blue-white arc, hot drips, a seam.
			var root := AbilityFx.attach_root(u, 1.2)
			if root != null:
				ArcFx.strike(root, p.glow2, [[Vector3(1.0, 0.4, 0.7) * sc, Vector3(0.1, 1.15, 0.5) * sc, 0.7, 0.0], [Vector3(-0.9, 0.6, 0.7) * sc, Vector3(0.05, 1.3, 0.5) * sc, 0.7, 0.1]], 0.6, 0.15)
				MomentKit.flash(root, p, Vector3(0.05, 1.2, 0.5) * sc, 0.24 * sc, 0.5)
				for i in 2:
					MomentKit.sparks(root, p, Vector3(0.05, 1.2, 0.55) * sc, 16, 2.0, 3.0, 0.65, 0.2 * i, 0.08)
				MomentKit.hoops(root, p.glow, [[0.25 * sc, 0.85 * sc, 0.26, 0.05], [0.25 * sc, 0.85 * sc, 0.2, 0.2]], 0.75, {"climb": 1.9 * sc})
		# ---- Mage
		"overload":
			# Lightning out of the sky, and what's left of it runs over the deck.
			var hit := _at(tgt, 1.1)
			if hit != null:
				ArcFx.strike(hit, p.glow, [[Vector3(0.5, 7.0, -0.4), Vector3(0, 0.3, 0), 1.5, 0.0], [Vector3(-0.7, 6.4, 0.2), Vector3(0.1, 0.9 * ts, 0), 1.1, 0.04]], 0.4, 0.15)
				ArcFx.strike(hit, p.glow, ArcFx.crawl(7, 2.1 * ts, 0.6, 0.6, 0.05), 0.55, 0.25)
				MomentKit.flash(hit, p, tc, 0.7 * ts)
				MomentKit.sparks(hit, p, tc, 20, 4.6, 4.8, 0.75)
				MomentKit.pool(hit, p, 1.9 * ts, 0.7, 0.55)
		"long_fuse":
			# A lit fuse runs out to the target and pops.
			if tgt != null:
				StrandFx.cord(u, tgt, 0.3, p.glow, [], 0.26)
				var hit := _at(tgt, 0.8)
				if hit != null:
					FlameFx.light(hit, p.glow, FlameFx.ring(5, 0.35 * ts, 0.55 * ts, 1.1 * ts, 0.12), 0.5, Vector2.ZERO, false)
					MomentKit.sparks(hit, p, tc, 12, 3.2, 3.4, 0.5, 0.12)
		"mana_furnace":
			# The furnace opens under the target: a wall of plasma fire and a core.
			var hit := _at(tgt, 1.2)
			if hit != null:
				FlameFx.light(hit, p.glow, FlameFx.ring(11, 0.95 * ts, 0.8 * ts, 1.9 * ts) + FlameFx.ring(4, 0.25 * ts, 0.8 * ts, 2.4 * ts, 0.05), 0.85)
				MomentKit.flash(hit, p, tc, 0.75 * ts, 0.32)
				MomentKit.fling(hit, p, 8, tc, {"out": 3.6, "up": 4.6, "size": 0.26 * ts})
				MomentKit.hoops(hit, p.glow, [[0.15, 1.9 * ts, 0.34, 0.0]], 0.45, {"swell": Vector2(0.2, 1.0)})
		# ---- Marksman
		"kite_jets":
			# The boots blow it along: jets down at the deck and rolling exhaust.
			var root := _at(u, 0.9)
			if root != null:
				FlameFx.light(root, p.glow, FlameFx.ring(5, 0.35 * sc, 0.5 * sc, 0.95 * sc), 0.42, Vector2.ZERO, false)
				MomentKit.puff(root, p, 0.4 * sc, 0.55, 2.4, 0.6)
				MomentKit.winds(root, p, 0.75 * sc, 0.9 * sc, 0.5)
		"belt_feed":
			# The next rounds are fed in, and spent casings fall out.
			var root := AbilityFx.attach_root(u, 0.8)
			if root != null:
				MomentKit.fling(root, p, 7, chest + Vector3(0.25, 0.1, 0.1) * sc, {"aim": Vector3(0.8, 0, 0.3), "out": 2.0, "up": 3.4, "size": 0.38 * sc, "life": 0.7})
				MomentKit.sparks(root, p, chest + Vector3(0.2, 0, 0.3) * sc, 9, 1.8, 2.2, 0.4)
		"sweet_spot":
			# The sights line up and the shot lands on the mark.
			var on := _on(tgt, 0.6)
			if on != null:
				_sights(on, p, ts, 0.36)
				MomentKit.sparks(on, p, tc, 12, 3.4, 3.0, 0.45, 0.1)
		# ---- Tank
		"bulkhead_seal":
			# Hull plates slam up out of the deck around it and lock, and a ring of
			# them stays on for as long as the seal holds.
			var secs := d if d > 0.0 else 4.0
			var root := AbilityFx.attach_root(u, 1.4)
			if root != null:
				RiseFx.up(root, RiseFx.plate(), p.low, p.high, RiseFx.ring(8, 1.15 * sc, Vector3(0.85, 1.15, 0.9) * sc, 0.12, 0.0, 0.0), 0.85, 0.9, 0.86)
				MomentKit.hoops(root, p.glow, [[1.15 * sc, 1.2 * sc, 0.3, 0.12], [0.2, 1.7 * sc, 0.3, 0.12]], 0.55, {"swell": Vector2(0.75, 1.0)})
				MomentKit.sparks(root, p, Vector3(0, 0.3, 0), 18, 2.4, 4.2, 0.6, 0.1, 1.0 * sc)
				MomentKit.puff(root, p, 1.1 * sc, 0.7, 1.8, 0.8)
			var worn := AbilityFx.attach_root(u, minf(secs, 4.6))
			if worn != null:
				OrbitFx.hang(worn, RiseFx.plate(), p.low, p.high, OrbitFx.ring(5, 1.05 * sc, 0.55 * sc, Vector3(0.46, 0.5, 0.6) * sc, 0.5, 0.0), minf(secs, 4.6) - 0.5, {"enter": 0.25, "leave": 0.3, "spin": 0.9, "tumble": 0.0, "bob": 0.04, "glow": 0.5, "trim": 0.86})
		"salvage_armor":
			# Salvaged plate flies in from all around and bolts on.
			var root := AbilityFx.attach_root(u, 1.3)
			if root != null:
				OrbitFx.hang(root, RiseFx.plate(), p.low, p.high, OrbitFx.ring(8, 1.9 * sc, 0.55 * sc, Vector3(0.5, 0.5, 0.7) * sc, 0.0, 0.3, 0.6), 0.65, {"enter": 0.12, "leave": 0.42, "to_r": 0.32, "to_y": 0.2 * sc, "whirl": 1.4, "spin": 0.6, "tumble": 0.6, "glow": 0.5})
				MomentKit.later(root, 0.55, func() -> void:
					MomentKit.fling(root, p, 7, chest, {"out": 2.4, "up": 3.2, "size": 0.2 * sc, "life": 0.65})
					MomentKit.hoops(root, p.glow, [[0.5 * sc, 1.0 * sc, 0.26, 0.0], [1.3 * sc, 0.8 * sc, 0.22, 0.04]], 0.45, {"swell": Vector2(0.6, 1.0)}))
		"decoy_beacon":
			# A warning lamp comes up over the holder and its call lands on the attacker.
			var root := AbilityFx.attach_root(u, 0.8)
			if root != null:
				MomentKit.hoops(root, p.glow, [[1.9 * sc, 1.3 * sc, 0.26, 0.0], [1.9 * sc, 0.8 * sc, 0.2, 0.08]], 0.5, {"swell": Vector2(0.15, 1.0)})
				MomentKit.flash(root, p, Vector3(0, 1.95 * sc, 0), 0.24 * sc, 0.4)
			var on := _on(tgt, 0.7)
			if on != null:
				MomentKit.hoops(on, p.glow, [[1.7 * ts, 1.3 * ts, 0.26, 0.05], [1.7 * ts, 1.0 * ts, 0.2, 0.13]], 0.45, {"swell": Vector2(1.0, 0.3), "climb": -1.6 * ts})
		# ---- Engage
		"ablative_entry":
			# A heat shield of tiles snaps on around the body, still glowing hot.
			var root := AbilityFx.attach_root(u, 1.3)
			if root != null:
				PaneFx.up(root, PaneFx.hex(), p.glow, PaneFx.dome(1.25 * sc, 0.85 * sc, Vector3(0, 0.05, 0), 0.16, 0.0, 1.35), 0.95, {"glass": 0.12, "unfold": 0.6, "gather": 0.6, "spin": 0.3})
				MomentKit.fling(root, p, 7, chest, {"out": 3.6, "up": 3.4, "size": 0.22 * sc, "life": 0.7, "ring": 0.9 * sc})
				MomentKit.hoops(root, p.glow, [[0.15, 1.7 * sc, 0.3, 0.1]], 0.45, {"swell": Vector2(0.4, 1.0)})
		"closing_speed":
			# The air rips past it as it picks up speed.
			var root := AbilityFx.attach_root(u, 0.8)
			if root != null:
				MomentKit.winds(root, p, 0.95 * sc, 1.5 * sc, 0.55)
				MomentKit.puff(root, p, 0.5 * sc, 0.5, 2.0, 0.55)
		"go_signal":
			# A flare goes up and the call rolls out over the allies it reaches.
			var root := _at(u, 1.6)
			if root != null:
				var flare := Node3D.new()
				root.add_child(flare)
				flare.position = chest
				OrbFx.hang(flare, OrbFx.SUN, p.glow, [[Vector3.ZERO, 0.34 * sc]], 1.2, {"dawn": 0.03, "dusk": 0.5, "reach": 3.0})
				flare.create_tween().tween_property(flare, "position:y", 4.6 * sc, 0.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
				RayFx.light(root, p.glow, [RayFx.column(Vector3.ZERO, 0.8 * sc, 5.0)], 0.7, {"flow": 8.0, "tip": 0.6})
				MomentKit.puff(root, p, 0.4 * sc, 0.6, 1.8, 0.8)
				_call(root, p, r if r > 0.0 else 8.0, 3, 0.85)
		# ---- Warden
		"escort_link":
			# The tow line snaps tight between them.
			if tgt != null:
				StrandFx.cord(u, tgt, 0.55, p.glow, [p.low.darkened(0.3), p.low, p.high], 0.34)
				var on := _on(tgt, 0.7)
				if on != null:
					MomentKit.hoops(on, p.glow, [[0.95 * ts, 0.75 * ts, 0.22, 0.05]], 0.5, {"swell": Vector2(1.5, 1.0)})
			var root := AbilityFx.attach_root(u, 0.7)
			if root != null:
				MomentKit.hoops(root, p.glow, [[0.95 * sc, 0.75 * sc, 0.22, 0.0]], 0.5, {"swell": Vector2(1.5, 1.0)})
		"bodyguard":
			# The hit is drawn off the ally and breaks on a raised shield.
			var way := Vector3(0, 0, 1)
			if tgt != null:
				StrandFx.cord(tgt, u, 0.32, p.glow2, [], 0.36)
				way = ((tgt.global_position - u.global_position) * Vector3(1, 0, 1)).normalized()
				if way == Vector3.ZERO:
					way = Vector3(0, 0, 1)
			var root := _at(u, 0.8)
			if root != null:
				PaneFx.up(root, PaneFx.hex(), p.glow, [[Transform3D(PaneFx.facing(way) * Basis.from_scale(Vector3(1.5, 1.7, 1.0) * sc), way * 0.85 * sc + chest), 0.0]], 0.5, {"glass": 0.3, "tiles": 4.0})
				MomentKit.sparks(root, p, way * 0.9 * sc + chest, 12, 2.6, 2.6, 0.45, 0.06)
		"perimeter":
			# Tripwire: posts of light spring up around the intruder.
			var on := _on(tgt, 1.1)
			if on != null:
				var posts := []
				for i in 6:
					var a := TAU * i / 6.0
					posts.append([Vector3(sin(a), 0, cos(a)) * 1.25 * ts, Vector3.UP * (1.5 - 0.5 * maxf(cos(a), 0.0)) * ts, 0.85, 0.03 * i])
				RayFx.light(on, p.glow, posts, 0.75, {"flow": 4.0, "tip": 0.6})
				MomentKit.hoops(on, p.glow, [[0.35 * ts, 1.25 * ts, 0.2, 0.05], [0.85 * ts, 1.25 * ts, 0.2, 0.1]], 0.65)
				MomentKit.pool(on, p, 1.5 * ts, 0.7, 0.4)
		# ---- Enchanter
		"signal_boost":
			# A broadcast: three waves out from an aerial of light.
			var root := _at(u, 1.1)
			if root != null:
				RayFx.light(root, p.glow, [RayFx.column(Vector3(0, 0.1, 0), 0.5 * sc, 3.2 * sc)], 0.5, {"flow": 6.0, "tip": 0.5})
				_call(root, p, r if r > 0.0 else 8.0, 3, 0.7)
		"power_share":
			# A pulse of its power, with charges carried out on it.
			var root := _at(u, 1.1)
			if root != null:
				var reach := r if r > 0.0 else 8.0
				_call(root, p, reach, 1, 0.7)
				MomentKit.circle(root, p, 8, reach * 0.8, 0.7 * sc, 0.3 * sc, 0.75, {"enter": 0.6, "leave": 0.15, "from_r": 0.08, "from_y": 0.0, "whirl": 0.6, "spin": 0.4, "tumble": 2.0})
		"supply_line":
			# Pay runs down the line to whoever got the takedown.
			if tgt != null:
				StrandFx.cord(u, tgt, 0.7, StrandFx.tint(GOLD), [], 0.34)
				var on := _on(tgt, 1.2)
				if on != null:
					var gold := MomentKit.of("metal", "nut", GOLD, GOLD.lightened(0.4))
					gold.low = GOLD.darkened(0.15)
					MomentKit.circle(on, gold, 8, 0.8 * ts, 0.4 * ts, 0.44 * ts, 0.9, {"enter": 0.15, "leave": 0.4, "to_y": 1.4 * ts, "to_r": 0.3, "whirl": 2.0, "spin": 3.0}, 0.1, 0.3)
					MomentKit.sparks(on, gold, tc, 12, 1.8, 3.4, 0.6, 0.15)
			var root := AbilityFx.attach_root(u, 0.9)
			if root != null:
				MomentKit.hoops(root, p.glow, [[0.2, 1.1 * sc, 0.26, 0.0], [0.2, 0.9 * sc, 0.2, 0.1]], 0.6, {"climb": 1.8 * sc})
		_:
			var root := AbilityFx.attach_root(u, 1.0)
			if root != null:
				MomentKit.burst(root, p, 0.8 * sc, 1.1 * sc, 0.7)
				MomentKit.hoops(root, p.glow, [[0.15, 1.5 * sc, 0.3, 0.0]], 0.5, {"swell": Vector2(0.3, 1.0)})


## Module `id`'s matter and thing in its cue color.
static func paint(id: String) -> MomentKit.Paint:
	if not _paints.has(id):
		var rec := recipe(id)
		var row: Array = STUFF.get(id, MomentKit.PLAIN)
		_paints[id] = MomentKit.of(row[0], row[1], rec.color, rec.accent)
	return _paints[id]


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


## An effect root where `t` stands now, or null (nobody there).
static func _at(t, life: float) -> Node3D:
	return AbilityFx.spawn_root(t.global_position, life) if t != null else null


## An effect root that rides on `t`, or null (nobody there).
static func _on(t, life: float) -> Node3D:
	return AbilityFx.attach_root(t, life) if t != null else null


## Life winding up around a body: two threads, its things climbing with them
## and hoops of light.
static func _heal(u, p: MomentKit.Paint, sc: float) -> void:
	var root := AbilityFx.attach_root(u, 1.2)
	if root == null:
		return
	StrandFx.up(root, StrandFx.helix(1.4, 0.7), p.glow, [[Transform3D(Basis.from_scale(Vector3(0.8, 2.1, 0.8) * sc), Vector3(0, 0.1, 0)), 0.0, 0.24],
		[Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(0.8, 2.1, 0.8) * sc), Vector3(0, 0.1, 0)), 0.05, 0.24]], 0.9, {"spin": 4.0, "beads": 3.0, "bead_speed": 1.6})
	MomentKit.circle(root, p, 7, 0.75 * sc, 0.3 * sc, 0.24 * sc, 0.9, {"enter": 0.12, "leave": 0.6, "to_y": 1.7 * sc, "to_r": 0.7, "spin": 4.0}, 0.0, 0.3)
	MomentKit.pool(root, p, 1.2 * sc, 0.8, 0.4)


## Sights closing on a body: two hoops shut in on it and four bars slide in.
static func _sights(root: Node3D, p: MomentKit.Paint, sc: float, life: float) -> void:
	MomentKit.hoops(root, p.glow, [[0.95 * sc, 1.5 * sc, 0.26, 0.0], [0.95 * sc, 0.95 * sc, 0.2, 0.05]], life, {"swell": Vector2(1.0, 0.5)})
	var bars := []
	for i in 4:
		var a := TAU * i / 4.0
		var way := Vector3(sin(a), 0, cos(a))
		bars.append([way * 1.7 * sc + Vector3(0, 0.95 * sc, 0), way * -1.0 * sc, 0.2, 0.04])
	RayFx.light(root, p.glow, bars, life, {"flow": 6.0, "tip": 0.7})


## A call going out to `r` meters: `count` hoops that ride out over the deck at
## knee height, the outermost stopping at its reach.
static func _call(root: Node3D, p: MomentKit.Paint, r: float, count: int, life: float) -> void:
	var rows := []
	for i in count:
		rows.append([0.3 + 0.16 * i, r * (1.0 - 0.16 * i), 0.36 - 0.05 * i, 0.09 * i])
	MomentKit.hoops(root, p.glow, rows, life, {"swell": Vector2(0.05, 1.0), "beads": 9.0, "bead_speed": 0.6})
