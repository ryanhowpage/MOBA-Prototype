extends Node
## Headless test: every Voyager has both headshot portraits, the 128 px one
## the game's cards and HUD use (art/portraits/) and the 256 px broadcast one
## the stream draft overlay shows on pick and ban cards
## (art/portraits_broadcast/), each a square image of the right size. Run from
## the project folder:
##   godot --headless --path . res://tests/portraits_smoke.tscn
## A new Voyager fails here until its portraits are drawn with
## tools/champion_portraits (see that script's header for both commands).
## Prints PASS/FAIL lines; exits 1 on any failure.

const SETS := [
	["res://art/portraits/", 128],
	["res://art/portraits_broadcast/", 256],
]

var _failures := 0


func _ready() -> void:
	var all: Array = ChampionSelect.find_champions()
	_check(all.size() >= 2, "found %d Voyagers" % all.size())
	for d: ChampionData in all:
		var id := d.resource_path.get_file().get_basename()
		for s in SETS:
			var path: String = s[0] + id + ".png"
			var size: int = s[1]
			if not ResourceLoader.exists(path):
				_check(false, "%s has a portrait at %s" % [d.display_name, path])
				continue
			var tex: Texture2D = load(path)
			_check(tex != null and tex.get_width() == size and tex.get_height() == size,
				"%s's portrait %s is %d x %d px" % [d.display_name, path, size, size])
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if ok:
		print("PASS ", what)
	else:
		_failures += 1
		print("FAIL ", what)
