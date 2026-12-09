@tool
extends RefCounted
## The export plugin stamps the same source revision for all platforms.
## Hash gameplay data from the running installation, once per process.
const STAMP := "res://build_info.cfg"
static var _identity: PackedStringArray


static func revision() -> String:
	# GitHub Actions names the commit it checked out; use it when git can't
	# be asked from inside Godot (seen on the Windows runner).
	var ci := OS.get_environment("GITHUB_SHA").strip_edges().to_lower()
	var out: Array = []
	var dir := ProjectSettings.globalize_path("res://")
	if OS.execute("git", ["-C", dir, "rev-parse", "--verify", "HEAD"], out) != 0 or out.is_empty():
		return ci if ci.length() == 40 and ci.is_valid_hex_number() else ""
	var sha := str(out[0]).strip_edges().to_lower()
	return sha if sha.length() == 40 and sha.is_valid_hex_number() else ""


static func _collect(dir: String, extensions: PackedStringArray, paths: PackedStringArray) -> bool:
	var entries := DirAccess.open(dir)
	if entries == null:
		return false
	for file in entries.get_files():
		if file.get_extension() in extensions:
			paths.append(dir.path_join(file))
	for folder in entries.get_directories():
		if not _collect(dir.path_join(folder), extensions, paths):
			return false
	return true


static func collect_data(dir: String, paths: PackedStringArray) -> bool:
	return _collect(dir, PackedStringArray(["gd", "tres", "json"]), paths)


static func data_digest(root := "res://data") -> String:
	var paths := PackedStringArray()
	if not collect_data(root, paths):
		return ""
	return _digest_files(paths, root + "/")


## Stamped before Godot compiles scripts and packs scenes. Two local builds
## of the same revision can still contain different gameplay code.
static func source_digest() -> String:
	var paths := PackedStringArray(["res://project.godot", "res://main.tscn", "res://menu.tscn", "res://practice.tscn"])
	for dir in ["abilities", "core", "data", "entities", "items", "map", "net", "ui", "visuals"]:
		if not _collect("res://" + dir, PackedStringArray(["gd", "tscn"]), paths):
			return ""
	return _digest_files(paths, "res://")


static func _digest_files(paths: PackedStringArray, prefix: String) -> String:
	if paths.is_empty():
		return ""
	paths.sort()
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	for path in paths:
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null:
			return ""
		# Git can check out text files with CRLF on Windows.
		var content := file.get_as_text().replace("\r\n", "\n")
		hash.update((path.trim_prefix(prefix) + "\n" + content.sha256_text() + "\n").to_utf8_buffer())
	return hash.finish().hex_encode()


static func identity() -> PackedStringArray:
	if _identity.is_empty():
		var source := ""
		if FileAccess.file_exists(STAMP):
			var stamp := ConfigFile.new()
			if stamp.load(STAMP) == OK:
				source = str(stamp.get_value("build", "source_sha256", ""))
		elif not OS.has_feature("template"):
			source = source_digest()
		var engine: Dictionary = Engine.get_version_info()
		var build := ""
		# The game code's own digest, not the commit: the DEV server redeploys
		# on every commit, docs and deploy-only ones too, but the launcher
		# skips those, so a commit id here made published clients and the
		# server disagree whenever the last commit touched nothing in the game.
		if source.length() == 64:
			build = ("%s/%s/%s" % [source, engine.string, engine.hash]).sha256_text()
		_identity = PackedStringArray([build, data_digest()])
	return _identity


static func matches(expected: PackedStringArray, build: String, data: String) -> bool:
	return expected.size() == 2 and expected[0].length() == 64 and expected[1].length() == 64 \
			and build == expected[0] and data == expected[1]
