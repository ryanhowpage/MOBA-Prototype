class_name PlaytestReports
extends RefCounted
## Saves the playtest notes players send with the in-game feedback key (F3,
## ui/playtest_note.gd). Online the dedicated server saves them
## (DedicatedServer.rpc_playtest_note); in an offline match the player's own
## game does.
##
## Where they go (folder()):
##   - an exported game or server: a "playtest_reports" folder next to the
##     executable. On the live VPS that is /opt/moba/main/playtest_reports.
##   - running from the editor or the project folder: user://playtest_reports.
## Each note is two files named by the server's local date and time and the
## player's name: <stamp>_<name>.txt (the note and its details) and, when the
## game could take one, <stamp>_<name>.jpg (the screen as F3 was pressed).
## Every note is also appended to notes.jsonl, and index.html is rewritten
## to list every note, newest first, with its screenshot, so copying the folder
## and opening index.html shows the whole session. Nothing here touches the
## simulation.

const FOLDER_NAME := "playtest_reports"
const MAX_TEXT := 500
## Seconds between two notes from one player (the HUD and the server both check).
const COOLDOWN := 15.0
## Screenshots bigger than this are dropped (the note is still saved).
const MAX_JPG_BYTES := 400 * 1024
## The folder stops taking notes past this many (a spam guard for the disk).
const MAX_NOTES := 3000
const LOG_NAME := "notes.jsonl"
const INDEX_NAME := "index.html"
## Details shown first, in this order, in the .txt, the log and the index.
const KEY_ORDER := ["Player", "Voyager", "Team", "Map", "Match time", "Phase", "Server build", "Client build", "Client OS", "Received"]

## Tests point this somewhere else; "" means folder() picks.
static var folder_override := ""


## The folder notes are saved in (see the class comment).
static func folder() -> String:
	if folder_override != "":
		return folder_override
	if OS.has_feature("template"):
		return OS.get_executable_path().get_base_dir().path_join(FOLDER_NAME)
	return "user://" + FOLDER_NAME


## The note text as it is saved: trimmed, one paragraph per line, capped.
static func clean_text(raw: String) -> String:
	var t := raw.strip_edges().replace("\r", "")
	return t.left(MAX_TEXT)


## True when `jpg` looks like a JPEG of an acceptable size.
static func valid_jpg(jpg: PackedByteArray) -> bool:
	return jpg.size() >= 4 and jpg.size() <= MAX_JPG_BYTES and jpg[0] == 0xFF and jpg[1] == 0xD8


## A file-name-safe version of a player name.
static func safe_name(n: String) -> String:
	var out := ""
	for ch in n.strip_edges().left(32):
		var c := ch.unicode_at(0)
		var ok := (c >= 48 and c <= 57) or (c >= 65 and c <= 90) or (c >= 97 and c <= 122) or ch == "-" or ch == "_"
		out += ch if ok else "_"
	return out if out != "" else "player"


## "mm:ss" for a match clock in seconds.
static func clock_text(seconds: float) -> String:
	var t := maxi(int(seconds), 0)
	return "%02d:%02d" % [floori(t / 60.0), t % 60]


## Saves one note. `details` is name -> value (KEY_ORDER first); `jpg` may be
## empty. Returns the .txt path, or "" if nothing was saved.
static func save(text: String, details: Dictionary, jpg: PackedByteArray, index_now := true) -> String:
	var dir := folder()
	if not _usable(dir):
		# A game installed somewhere read-only: fall back to the user folder.
		dir = "user://" + FOLDER_NAME
		if not _usable(dir):
			push_warning("PlaytestReports: can't create %s" % dir)
			return ""
	var count := _count(dir)
	if count >= MAX_NOTES:
		push_warning("PlaytestReports: %s is full (%d notes); note dropped" % [dir, MAX_NOTES])
		return ""
	var body := clean_text(text)
	var d := details.duplicate()
	d["Received"] = Time.get_datetime_string_from_system(false, true)
	var now := Time.get_datetime_dict_from_system()
	var stamp := "%04d-%02d-%02d_%02d%02d%02d" % [now.year, now.month, now.day, now.hour, now.minute, now.second]
	var base := "%s_%s" % [stamp, safe_name(str(d.get("Player", "")))]
	var n := 2
	while FileAccess.file_exists(dir.path_join(base + ".txt")):
		base = "%s_%s_%d" % [stamp, safe_name(str(d.get("Player", ""))), n]
		n += 1
	var shot := ""
	if valid_jpg(jpg):
		shot = base + ".jpg"
		var fj := FileAccess.open(dir.path_join(shot), FileAccess.WRITE)
		if fj != null:
			fj.store_buffer(jpg)
			fj.close()
		else:
			shot = ""
	var lines: Array = []
	for k in _ordered_keys(d):
		lines.append("%s: %s" % [k, str(d[k])])
	lines.append("Screenshot: %s" % (shot if shot != "" else "(none)"))
	lines.append("")
	lines.append(body)
	var txt_path := dir.path_join(base + ".txt")
	var ft := FileAccess.open(txt_path, FileAccess.WRITE)
	if ft == null:
		push_warning("PlaytestReports: can't write %s" % txt_path)
		return ""
	ft.store_string("\n".join(lines) + "\n")
	ft.close()
	var rec := {"file": base + ".txt", "screenshot": shot, "note": body, "details": d}
	var log_path := dir.path_join(LOG_NAME)
	var fl := FileAccess.open(log_path, FileAccess.READ_WRITE) if FileAccess.file_exists(log_path) else FileAccess.open(log_path, FileAccess.WRITE)
	if fl != null:
		fl.seek_end()
		fl.store_line(JSON.stringify(rec))
		if fl.get_error() == OK:
			_counts[log_path] = [fl.get_position(), count + 1]
		fl.close()
	if index_now:
		_write_index(dir)
	return txt_path


static func _usable(dir: String) -> bool:
	DirAccess.make_dir_recursive_absolute(dir)
	if not DirAccess.dir_exists_absolute(dir):
		return false
	var probe := dir.path_join(".write_test")
	var f := FileAccess.open(probe, FileAccess.WRITE)
	if f == null:
		return false
	f.close()
	DirAccess.remove_absolute(probe)
	return true


static func _ordered_keys(d: Dictionary) -> Array:
	var keys: Array = []
	for k in KEY_ORDER:
		if d.has(k):
			keys.append(k)
	for k in d:
		if not keys.has(k):
			keys.append(k)
	return keys


# Recount on first use or when another process appends or rotates the log.
static var _counts := {}


static func _count(dir: String) -> int:
	var log_path := dir.path_join(LOG_NAME)
	if not FileAccess.file_exists(log_path):
		return 0
	var f := FileAccess.open(log_path, FileAccess.READ)
	if f == null:
		return MAX_NOTES
	var size := f.get_length()
	var last: Array = _counts.get(log_path, [])
	if not last.is_empty() and last[0] == size:
		return last[1]
	var count := f.get_as_text().count("\n")
	_counts[log_path] = [size, count]
	return count


## Every saved note from notes.jsonl, oldest first.
static func load_all(dir := "") -> Array:
	if dir == "":
		dir = folder()
	var out: Array = []
	var log_path := dir.path_join(LOG_NAME)
	if not FileAccess.file_exists(log_path):
		return out
	for line in FileAccess.get_file_as_string(log_path).split("\n", false):
		var rec = JSON.parse_string(line)
		if rec is Dictionary:
			out.append(rec)
	return out


static func _esc(s: String) -> String:
	return s.xml_escape(true)


static func _write_index(dir: String) -> void:
	var recs := load_all(dir)
	recs.reverse()
	var h := PackedStringArray()
	h.append("<!DOCTYPE html><html><head><meta charset=\"utf-8\"><title>Playtest notes</title><style>")
	h.append("body{background:#0d0f17;color:#dfe3ee;font:15px/1.45 system-ui,sans-serif;margin:24px auto;max-width:1100px}")
	h.append(".n{background:#171b28;border:1px solid #2b3350;border-radius:8px;padding:14px 16px;margin:0 0 16px}")
	h.append(".m{color:#8f98b3;font-size:13px}.t{white-space:pre-wrap;font-size:17px;margin:8px 0}")
	h.append("img{max-width:100%;border-radius:6px;margin-top:6px}h1{font-weight:600}</style></head><body>")
	h.append("<h1>Playtest notes (%d)</h1>" % recs.size())
	for rec in recs:
		var d: Dictionary = rec.get("details", {}) if rec.get("details") is Dictionary else {}
		var meta := PackedStringArray()
		for k in _ordered_keys(d):
			meta.append("<b>%s</b>: %s" % [_esc(str(k)), _esc(str(d[k]))])
		h.append("<div class=\"n\"><div class=\"m\">%s</div><div class=\"t\">%s</div>" % [" &middot; ".join(meta), _esc(str(rec.get("note", "")))])
		var shot := str(rec.get("screenshot", ""))
		if shot != "":
			h.append("<a href=\"%s\"><img loading=\"lazy\" src=\"%s\"></a>" % [_esc(shot), _esc(shot)])
		h.append("</div>")
	h.append("</body></html>")
	var f := FileAccess.open(dir.path_join(INDEX_NAME), FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(h))
		f.close()
