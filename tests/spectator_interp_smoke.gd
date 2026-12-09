extends Node
## Checks how online clients draw other units when snapshots arrive unevenly
## (net/client_world.gd: _sync_clock, _interp_delay_ticks, _sample_at). A
## unit walks at a steady 3 m/s on a 60 tick/s server; snapshots reach a
## spectator drawing at 144 fps with a little jitter and, sometimes, a stall
## that holds every packet behind it (ordered channel). Counts drawn frames
## whose speed is far off 3 m/s (a freeze or a lurch).
##   godot --headless --path . res://tests/spectator_interp_smoke.tscn
## Checks:
##   - a clean connection draws every frame at the right speed;
##   - occasional 40-80 ms stalls never show (they did before 12/9: a burst
##     of late snapshots dragged the clock back and every unit froze);
##   - heavy 60-150 ms stalls show on under 2% of frames;
##   - players keep the shorter delay (they aim at what they see).

var _failures := 0


func _ready() -> void:
	Game.spectating = true
	_check(_run(0.0, 0.0, 0.0, 1) == 0.0, "a clean connection draws every frame at walking speed")
	for s in [1, 2, 3]:
		var bad := _run(0.003, 0.04, 0.08, s)
		_check(bad == 0.0, "occasional short stalls don't show (seed %d: %.2f%% of frames off)" % [s, bad * 100.0])
	for s in [1, 2]:
		var bad := _run(0.02, 0.06, 0.15, s)
		_check(bad < 0.02, "heavy stalls show on under 2%% of frames (seed %d: %.2f%%)" % [s, bad * 100.0])
	var cw = load("res://net/client_world.gd").new()
	_check(absf(cw._interp_delay_ticks(1.0 / 60.0) - 0.12 * 60.0) < 0.01, "a spectator draws 120 ms behind on a clean line")
	Game.spectating = false
	var cw2 = load("res://net/client_world.gd").new()
	_check(absf(cw2._interp_delay_ticks(1.0 / 60.0) - 0.06 * 60.0) < 0.01, "a player draws 60 ms behind on a clean line")
	cw.free()
	cw2.free()
	print("%s: spectator_interp_smoke" % ("PASS" if _failures == 0 else "FAIL"))
	get_tree().quit(1 if _failures > 0 else 0)


## Fraction of drawn frames (after a 2 s settle) more than 50% off speed.
func _run(stall_chance: float, stall_lo: float, stall_hi: float, seed_v: int) -> float:
	var cw = load("res://net/client_world.gd").new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var arrivals := []
	var hold_until := 0.0
	for tick in range(1, 60 * 40):
		var sent := tick / 60.0
		var arrive := sent + 0.03 + rng.randf() * 0.01
		if rng.randf() < stall_chance:
			hold_until = sent + 0.03 + rng.randf_range(stall_lo, stall_hi)
		arrivals.append([maxf(arrive, hold_until), tick])
	var ai := 0
	var t := 0.0
	var dt := 1.0 / 144.0
	var prev = null
	var bad := 0
	var frames := 0
	while ai < arrivals.size():
		t += dt
		while ai < arrivals.size() and arrivals[ai][0] <= t:
			var tick: int = arrivals[ai][1]
			cw._sync_clock(tick)
			cw._push_sample(1, tick, Vector3(tick * 0.05, 0, 0))
			ai += 1
		if cw._clock >= 0.0:
			cw._clock += dt * cw._rate
		var at = cw._sample_at(1, cw._clock - cw._interp_delay_ticks(dt))
		if at != null and prev != null and t > 2.0:
			frames += 1
			if absf((at.x - prev.x) / dt - 3.0) > 1.5:
				bad += 1
		prev = at
	cw.free()
	return float(bad) / maxf(1.0, frames)


func _check(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_failures += 1
