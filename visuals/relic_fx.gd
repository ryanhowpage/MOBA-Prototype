class_name RelicFx
extends RefCounted
## Visual cues for Relay gate relics (core/relics.gd), in each relic's own
## color. Every relic effect sends one Game.fx "relic" event with info
## {relic, cue, target, r}; FxDirector.describe packs it as rid (relic id),
## rk (cue), tgt and r, so online clients draw the same as offline.
## Cues: "won" / "upgraded" (a relic gained or a tier up), "pierce"
## (Railcharge), "slow" (Singularity Lens), "opener" and "reset" (Phase
## Drive), "pull" (Gravity Anchor), "field" (Bastion Field, r = radius),
## "surge" (Momentum Core at full stacks), "plating" (Hull Plating's
## shield), "prism" (Resonance Prism's shield on an ally).

static var _colors := {}


## The relic's color, found by id (RelicData.color).
static func color_of(rid: String) -> Color:
	if not _colors.has(rid):
		var r: RelicData = Relics.by_id(rid)
		_colors[rid] = r.color if r != null else Color(0.75, 0.6, 1.0)
	return _colors[rid]


## A recipe dictionary for AbilityFx's particle helpers, in the relic's color.
static func recipe(rid: String) -> Dictionary:
	var rec := FxCatalog.fallback("relic:" + rid)
	var c := color_of(rid)
	rec["color"] = c
	rec["accent"] = c.lightened(0.45)
	return rec


static func play(ev: Dictionary) -> void:
	var u = ev.get("unit")
	if not AbilityFx._ok(u) or not AbilityFx.viewer_sees(u):
		return
	var rid := str(ev.get("rid", ""))
	var rec := recipe(rid)
	var col: Color = rec.color
	var sc := AbilityFx._scale(u)
	var chest := Vector3(0, 1.0 * sc, 0)
	match str(ev.get("rk", "")):
		"won", "upgraded":
			# A tall column of the relic's color with a sigil and a wide ring.
			var root := AbilityFx.attach_root(u, 2.0)
			if root == null:
				return
			AbilityFx.pillar(root, Vector3.ZERO, col, 5.0 * sc, 1.0 * sc, 1.2)
			AbilityFx.ground_flash(root, rec, 2.4 * sc, rec.accent)
			AbilityFx.spiral(root, rec, sc * 1.5)
			AbilityFx.flash(root, Vector3(0, 1.8 * sc, 0), rec.accent, 2.6 * sc, 0.6)
			AbilityFx.shock_ring(root, Vector3.ZERO, col, 3.5 * sc, 0.9, 0.12)
		"pierce":
			# Railcharge: a thick bolt through to the second target, a hit flare on it.
			var tgt = ev.get("tgt")
			var root := AbilityFx.spawn_root(u.global_position, 1.0)
			if root == null:
				return
			if AbilityFx._ok(tgt):
				var a: Vector3 = tgt.global_position + chest
				var b: Vector3 = u.global_position + chest
				AbilityFx.beam(a - (b - a).normalized() * 1.2, b + (b - a).normalized() * 1.5, col, 0.5, 0.35)
				AbilityFx.beam(a, b, Color.WHITE, 0.25, 0.12)
			AbilityFx.flash(root, chest, rec.accent, 2.0 * sc, 0.35)
			AbilityFx.burst(root, chest, rec, 1.0 * sc)
			AbilityFx.nova(root, chest, rec.accent, 1.5 * sc, 0.45, 0.0)
			AbilityFx.shock_ring(root, Vector3.ZERO, rec.accent, 2.4 * sc, 0.6, 0.2)
			AbilityFx.pillar(root, Vector3.ZERO, col, 2.5 * sc, 0.5 * sc, 0.4)
		"slow":
			# Singularity Lens: a ring collapsing onto the slowed enemy and a dark shell.
			var root := AbilityFx.attach_root(u, 1.2)
			if root == null:
				return
			AbilityFx.ground_flash(root, rec, 1.8 * sc, rec.accent)
			AbilityFx.collapse_ring(root, Vector3.ZERO, rec.accent, 2.6 * sc, 0.6, 0.22)
			AbilityFx.nova(root, chest, rec.accent, 1.6 * sc, 0.7, 1.0)
			AbilityFx.burst(root, chest, rec, 0.7 * sc)
		"opener":
			# Phase Drive's out-of-combat strike: a sharp flash and a cut of light.
			var root := AbilityFx.spawn_root(u.global_position + chest, 0.9)
			if root == null:
				return
			AbilityFx.flash(root, Vector3.ZERO, Color.WHITE, 1.4 * sc, 0.2)
			AbilityFx.flash(root, Vector3.ZERO, col, 1.9 * sc, 0.35)
			AbilityFx.burst(root, Vector3.ZERO, rec, 0.9 * sc)
			AbilityFx.beam(u.global_position + chest + Vector3(-1.2, 0.9, -0.6) * sc, u.global_position + chest + Vector3(1.2, -0.9, 0.6) * sc, Color.WHITE, 0.35, 0.25)
			AbilityFx.nova(root, Vector3.ZERO, col, 2.0 * sc, 0.5, 0.0)
			var feet := AbilityFx.spawn_root(u.global_position, 1.0)
			if feet != null:
				AbilityFx.shock_ring(feet, Vector3.ZERO, Color.WHITE, 2.8 * sc, 0.6, 0.2)
				AbilityFx.ground_flash(feet, rec, 2.0 * sc, col)
		"reset":
			# Phase Drive's cooldown cut: a quick column and a spinning ring.
			var root := AbilityFx.attach_root(u, 1.4)
			if root == null:
				return
			AbilityFx.pillar(root, Vector3.ZERO, col, 3.5 * sc, 0.7 * sc, 0.7)
			AbilityFx.shock_ring(root, Vector3.ZERO, rec.accent, 2.6 * sc, 0.7, 0.2)
			AbilityFx.nova(root, Vector3(0, 1.0 * sc, 0), col, 1.5 * sc, 0.5, 0.0)
			AbilityFx.spiral(root, rec, sc * 1.2)
			AbilityFx.ground_flash(root, rec, 1.8 * sc, rec.accent)
			AbilityFx.flash(root, Vector3(0, 1.6 * sc, 0), rec.accent, 1.8 * sc, 0.4)
		"pull":
			# Gravity Anchor: a ring the size of the pull collapsing onto the holder.
			var r := float(ev.get("r", 6.0))
			var root := AbilityFx.spawn_root(u.global_position, 1.2)
			if root == null:
				return
			AbilityFx.ground_flash(root, rec, r, col)
			AbilityFx.collapse_ring(root, Vector3.ZERO, rec.accent, r, 0.6, 0.1)
			AbilityFx.collapse_ring(root, Vector3.ZERO, col, r * 0.7, 0.5, 0.14)
			AbilityFx.nova(root, chest, col, 1.8 * sc, 0.6, 1.0)
			AbilityFx.flash(root, chest, rec.accent, 2.0 * sc, 0.4)
			AbilityFx.burst(root, chest, rec, 1.0 * sc)
		"field":
			# Bastion Field: a dome over the radius, and a ring on every ally it
			# protects for as long as the resists last.
			var r := float(ev.get("r", 6.0))
			var d := float(ev.get("d", 4.0))
			var root := AbilityFx.spawn_root(u.global_position, 1.2)
			if root == null:
				return
			AbilityFx.ground_flash(root, rec, r, col)
			AbilityFx.shock_ring(root, Vector3.ZERO, col, r, 0.8, 0.06)
			AbilityFx.nova(root, Vector3.ZERO, col, r, 0.8, 1.0)
			AbilityFx.flash(root, chest, rec.accent, 1.8 * sc, 0.4)
			for a in Game.units:
				if is_instance_valid(a) and a.alive and a.get("is_champion") == true and a.team == u.team \
						and Game.flat_dist(a.global_position, u.global_position) <= r + a.radius:
					held_aura(a, rec, maxf(d, 1.0), false)
		"surge":
			# Momentum Core full: a burst, then a glow that stays while the KIN lasts.
			var root := AbilityFx.attach_root(u, 1.0)
			if root == null:
				return
			AbilityFx.burst(root, chest, rec, 1.1 * sc)
			AbilityFx.flash(root, chest, col, 2.0 * sc, 0.4)
			AbilityFx.shock_ring(root, Vector3.ZERO, rec.accent, 2.6 * sc, 0.6, 0.2)
			AbilityFx.nova(root, chest, col, 1.8 * sc, 0.5, 0.0)
			AbilityFx.pillar(root, Vector3.ZERO, col, 3.0 * sc, 0.6 * sc, 0.5)
			var d := float(ev.get("d", 3.0))
			if d > 0.0:
				held_aura(u, rec, d, true)
		"plating", "prism":
			var root := AbilityFx.attach_root(u, 1.0)
			if root == null:
				return
			AbilityFx.nova(root, chest, col, 1.6 * sc, 0.6, 1.0)
			AbilityFx.flash(root, chest, col, 1.8 * sc, 0.35)
			AbilityFx.shock_ring(root, Vector3.ZERO, rec.accent, 1.6 * sc, 0.5, 0.12)
			AbilityFx.burst(root, chest, rec, 0.8 * sc)


## A ring and glow on unit `u` in the relic's color that holds for `secs`,
## then fades (Bastion Field's resists, Momentum Core while full). One per
## unit and relic: a new one replaces the old.
static func held_aura(u, rec: Dictionary, secs: float, sparks: bool) -> void:
	if not AbilityFx._ok(u) or not AbilityFx.enabled():
		return
	var nm := "RelicAura_" + str(rec.get("color", Color.WHITE).to_html())
	var old = u.get_node_or_null(nm)
	if old != null:
		old.name = nm + "_old"
		old.queue_free()
	var root := AbilityFx.attach_root(u, secs)
	if root == null:
		return
	root.name = nm
	var sc := AbilityFx._scale(u)
	var col: Color = rec.color
	var ring := AbilityFx._still_ring(root, Vector3.ZERO, rec.accent, 1.25 * sc, 0.2)
	var inner := AbilityFx._still_ring(root, Vector3.ZERO, col, 0.9 * sc, 0.12)
	var glow := AbilityFx.sprite(Color(col, 0.6), 2.4 * sc, "dot", Vector3(0, 1.0 * sc, 0))
	root.add_child(glow)
	var rise := {"tex": "spark", "col": col, "pos": Vector3(0, 0.15, 0), "amount": 14 if sparks else 8,
		"life": 0.9, "speed": 1.6, "dir": Vector3.UP, "spread": 8.0, "size": 0.1 * sc,
		"ring": [0.9 * sc, 1.1 * sc], "gravity": Vector3.ZERO}
	AbilityFx.particles(root, rise)
	# A slow pulse, then a fade over the last half second.
	var tw := ring.create_tween().set_loops(int(ceil(secs / 0.8)))
	tw.tween_property(ring, "scale", Vector3(1.4 * sc, 1, 1.4 * sc), 0.4)
	tw.tween_property(ring, "scale", Vector3(1.25 * sc, 1, 1.25 * sc), 0.4)
	# Hold, then fade every part together over the last half second.
	var fade := root.create_tween().set_parallel(true)
	var delay := maxf(0.0, secs - 0.5)
	for n in [ring, inner]:
		var m: ShaderMaterial = n.material_override
		fade.tween_method(func(v: float) -> void: m.set_shader_parameter("alpha", v), 1.0, 0.0, 0.5).set_delay(delay)
	fade.tween_property(glow, "transparency", 1.0, 0.5).set_delay(delay)
