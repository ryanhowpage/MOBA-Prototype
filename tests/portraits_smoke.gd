extends Node
## Headless test: every Voyager has both headshot portraits, the 128 px one
## the game's cards and HUD use (art/portraits/) and the 256 px broadcast one
## the stream draft overlay shows on pick and ban cards
## (art/portraits_broadcast/), each a square image of the right size, and its
## 1024 x 576 splash art for the loading screen (art/splash/<id>.jpg). Run
## from the project folder:
##   godot --headless --path . res://tests/portraits_smoke.tscn
## Splash art, skins included, must be imported lossy: lossless is about 6
## times bigger in every download.
## A new Voyager fails here until its portraits and splash are drawn with
## tools/champion_portraits (`-- all` draws every set; see its header). The
## same goes for the motion map that makes each splash picture move
## (art/splash/motion/, tools/champion_portraits/motion.gd), skins included.
## Prints PASS/FAIL lines; exits 1 on any failure.

const SETS := [
	["res://art/portraits/", ".png", Vector2i(128, 128)],
	["res://art/portraits_broadcast/", ".png", Vector2i(256, 256)],
	["res://art/splash/", ".jpg", Vector2i(1024, 576)],
]

var _failures := 0


func _ready() -> void:
	var all: Array = ChampionSelect.find_champions()
	_check(all.size() >= 2, "found %d Voyagers" % all.size())
	for d: ChampionData in all:
		var id := d.resource_path.get_file().get_basename()
		for s in SETS:
			var path: String = s[0] + id + s[1]
			var size: Vector2i = s[2]
			if not ResourceLoader.exists(path):
				_check(false, "%s has a portrait at %s" % [d.display_name, path])
				continue
			var tex: Texture2D = load(path)
			_check(tex != null and tex.get_width() == size.x and tex.get_height() == size.y,
				"%s's portrait %s is %d x %d px" % [d.display_name, path, size.x, size.y])
		var splash := AbilityIcons.splash(d)
		_check(splash != null and splash.get_width() == 1024,
			"%s's loading card shows its splash art" % d.display_name)
	var no_mipmaps := PackedStringArray()
	for f in DirAccess.get_files_at("res://art/portraits/"):
		var imp := ConfigFile.new()
		if f.ends_with(".import") and (imp.load("res://art/portraits/" + f) != OK or not imp.get_value("params", "mipmaps/generate", false)):
			no_mipmaps.append(f)
	_check(no_mipmaps.is_empty(), "small portraits are imported with mipmaps/generate=true, so icons stay smooth: %s" % no_mipmaps)
	var no_map := PackedStringArray()
	for d: ChampionData in all:
		if SplashMotion.map_of(d) == "":
			no_map.append(d.display_name)
	for skin: String in VoyagerSkins.catalog():
		var d: ChampionData = load("res://data/%s.tres" % VoyagerSkins.catalog()[skin]["voyager"])
		if SplashMotion.map_of(d, skin) != SplashMotion.DIR + skin + ".jpg":
			no_map.append(skin)
	_check(no_map.is_empty(), "every splash picture has a motion map (tools/champion_portraits/motion.tscn): %s" % no_map)
	for dir in ["res://art/splash/", "res://art/splash/skins/", SplashMotion.DIR]:
		var lossless := PackedStringArray()
		for f in DirAccess.get_files_at(dir):
			var imp := ConfigFile.new()
			if f.ends_with(".import") and (imp.load(dir + f) != OK or imp.get_value("params", "compress/mode", 0) != 1):
				lossless.append(f)
		_check(lossless.is_empty(), "%s: no picture is imported lossless (needs compress/mode=1): %s" % [dir, lossless])
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if ok:
		print("PASS ", what)
	else:
		_failures += 1
		print("FAIL ", what)
