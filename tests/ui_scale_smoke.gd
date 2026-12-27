extends Node
## Headless layout checks in logical pixels, including live changes of scale.
var failures := 0


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", message, " at ", get_viewport().get_visible_rect().size)


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var notes := PatchNotesScreen.new()
	add_child(notes)
	var entries := []
	for group in ["New", "Items", "Systems"]:
		entries.append({"group": group, "title": group})
	for d in ChampionSelect.find_champions().slice(0, 20):
		entries.append({"group": "Voyagers", "heading": d.display_name, "title": d.display_name})
	notes._show_hero({"entries": entries, "date": "2026-12-27", "section": "main"})
	for resolution in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(3440, 1440)]:
		for percent in [90, 100, 150, 200]:
			print("Checking ", resolution, " at ", percent, "%")
			get_window().size = resolution
			get_window().content_scale_factor = percent / 100.0
			for frame in 5:
				await get_tree().process_frame
			var hero := notes._splash.get_parent() as Control
			var faces := notes._hero_faces
			var more := faces.get_child(-1) as Label
			_check(more != null and more.text == "+%d" % (20 - notes._face_cap(20))
					and notes._hero_kicker.global_position.y >= hero.global_position.y
					and faces.get_global_rect().end.x <= hero.get_global_rect().end.x
					and notes._hero_sub.get_global_rect().end.x <= hero.get_global_rect().end.x,
					"E89 banner summary and face count fit")
	print("UI scale failures: ", failures)
	get_tree().quit(int(failures > 0))
