extends Node
## Headless test of moving splash art (ui/splash_motion.gd). Run from the
## project folder:
##   godot --headless --path . res://tests/splash_motion_smoke.tscn
## The still shows first and its motion fades in, the clock never jumps after
## a hitch, a loading player's card is gray, a change of Voyager changes the
## motion, and the setting puts the still back.
## Prints PASS/FAIL lines; exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for f in n:
		await get_tree().process_frame


func _wait(art: CanvasItem) -> SplashMotion:
	var m := art.get_node_or_null("SplashMotion") as SplashMotion
	for f in 600:
		if m == null or m.moving():
			break
		await get_tree().process_frame
	return m


func _run() -> void:
	var saved := Display.splash_motion
	Display.splash_motion = true
	var zerus: ChampionData = load("res://data/zerus.tres")
	var cinder: ChampionData = load("res://data/cinder.tres")
	var art := TextureRect.new()
	add_child(art)
	art.texture = AbilityIcons.splash(zerus)
	_check(SplashMotion.on(art, zerus) == null, "a headless game leaves the picture alone")
	SplashMotion.when_headless = true
	var still := ShaderMaterial.new()
	art.material = still
	var m := SplashMotion.on(art, zerus)
	_check(m != null and art.material == still, "the still shows until the map is read")
	m = await _wait(art)
	_check(m.moving(), "then it moves")
	_check(SplashMotion.on(art, zerus) == m, "asking twice for one picture changes nothing")
	m._process(0.0)
	var clock := m._clock
	m._process(3.0)
	_check(m._clock - clock <= SplashMotion.MOST_STEP + 0.0001, "a 3 s hitch doesn't make it jump")
	m.mute(true, still)
	_check(m.moving() and m._material.get_shader_parameter("muted") == 1.0, "a loading player's picture is gray and still moves")
	art.hide()
	clock = m._clock
	m._process(0.02)
	_check(m._clock == clock, "a hidden picture costs nothing")
	art.show()
	Display.splash_motion = false
	Display.splash_motion_changed.emit(false)
	_check(art.material == still, "turned off, the still is back as it was")
	m.mute(false, null)
	_check(art.material == null, "and its card still changes when the player has loaded")
	Display.splash_motion = true
	Display.splash_motion_changed.emit(true)
	m = await _wait(art)
	_check(m.moving(), "turned on again, it moves")
	var next := SplashMotion.on(art, cinder)
	_check(next != null and next != m and art.material == null, "another Voyager gets its own map")
	next = await _wait(art)
	_check(next.moving() and next._path.ends_with("/cinder.jpg"), "and moves by it")
	SplashMotion.on(art, null)
	await _frames(2)
	_check(art.material == null and art.get_node_or_null("SplashMotion") == null, "no Voyager, no motion")
	var gone := TextureRect.new()
	add_child(gone)
	SplashMotion.on(gone, load("res://data/vesper.tres"))._process(0.01)
	gone.free()
	_check(SplashMotion._maps.has(SplashMotion.DIR + "vesper.jpg"), "a screen closed early leaves no read behind")
	SplashMotion.when_headless = false
	Display.splash_motion = saved
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)
