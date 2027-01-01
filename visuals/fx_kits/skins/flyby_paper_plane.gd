extends "res://visuals/fx_kits/flyby.gd"
## Paper Plane: Flyby's own effects in paper white and pencil yellow. The skin's
## tones paint what a cast draws at once; this paints what comes a moment
## later too, the pencil lines behind a dash and the last two stages.

const PENCIL := ["C48A24", "FFDC7A", "FFF8E0"]


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	if what != "fling" or not AbilityFx._ok(u) or not AbilityFx.viewer_sees(u):
		super.moment(what, ev, u, target, root, rec)
		return
	FlybyFx._take_off(u, Vector3(float(ev.get("px", 0.0)), 0.0, float(ev.get("pz", 1.0))), false)
	AbilityFx.dash_trail(u, rec)
	var secs := maxf(float(ev.get("dur", 3.0)), 0.8)
	var on := PilotFx.held(u, secs)
	if on == null:
		return
	var paint := SkinKit.painting
	for i in 3:
		var wait := 0.24 * i
		var light := func() -> void:
			if AbilityFx._ok(u) and AbilityFx.viewer_sees(u):
				var was := SkinKit.painting
				SkinKit.painting = paint
				FlybyFx._stage(on, u, i, secs - wait)
				SkinKit.painting = was
		if i == 0:
			light.call()
		else:
			# The tween belongs to `on`, so it ends with it.
			on.create_tween().tween_callback(light).set_delay(wait)


func _slip(f: AbilityFx.Follow, heavy: bool) -> void:
	var wide := 1.0 if heavy else 0.8
	RayFx.light(f, PENCIL, [[Vector3(0, 0, 0.35), Vector3(0, 0, -2.6), wide * 1.5, 0.0]], 0.9, {"flow": 14.0, "foot": 0.08, "tip": 0.75, "taper": 0.7})
	StrandFx.up(f, StrandFx.arc(2.2), PENCIL, [[Transform3D(Basis.from_scale(Vector3(0.75, 1, 1.0)), Vector3(0, 0.1, -0.25)), 0.0, 0.3]], 0.9)
	PathFx.dash(f.target, 0.55, func(root: Node3D, way: Vector3, n: int) -> void:
		var line := PilotFx.aimed(root, way)
		var far := way.length() * 0.62
		var spans := []
		for s in [-1.0, 1.0]:
			spans.append(PilotFx.span(Vector3(0.5 * s, 1.3, -far), Vector3(0.5 * s, 1.3, far), 0.0, 0.17))
			spans.append(PilotFx.span(Vector3(0.18 * s, 0.4, -far), Vector3(0.18 * s, 0.4, far), 0.03, 0.12))
		StrandFx.up(line, StrandFx.line(), PENCIL, spans, 0.6, {"taper": 0.0})
		PuffFx.burst(line, Color("CFC4A8"), Color("FFFBF0"), [[Vector3(0, 0.12, 0), Vector3(0.7 if n % 2 == 0 else -0.7, 0.4, -1.0), 0.6, 0.0]], 0.5, 0.4), 0.7)
