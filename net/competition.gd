class_name Competition
extends RefCounted
## Tournament and scrim rules for the dedicated server (net/dedicated_server.gd
## owns one as `comp`). Plain state with no networking, so tests can drive it.
##
##   - Draft format: "standard" (simultaneous hidden bans, then snake picks)
##     or "tournament" (one ban at a time, seen by all, in two phases around
##     the picks; see net/draft.gd).
##   - Team names: shown in the lobby, draft, scoreboard, kill feed and
##     results instead of Blue / Red / Green (Game.team_labels).
##   - Series: best of 1, 3 or 5. Wins are counted per team slot; when a team
##     reaches the wins it needs the series is over, and the next draft starts
##     a fresh one.
##   - Pauses: in a tournament draft match (or with --pauses), each team may
##     pause `pauses_per_team` times a game, for at most `pause_budget`
##     seconds in all in unofficial matches. The pausing team or a referee can resume at any time;
##     in unofficial matches the other team may resume after `pause_min` seconds. Resuming counts down
##     RESUME_COUNTDOWN seconds first. A team out of pause time is resumed.
##   - Results: every finished match is written as JSON to `results_dir`
##     (format, map, team names, draft, winner, series score, every player's
##     stats), for brackets and stats sites to read.
##   - Passwords: `password` keeps strangers out of players' seats and
##     spectator slots; `admin_password` makes whoever joins with it a
##     referee (pause and resume any time, change every lobby setting).
## Server options: --tournament (tournament draft and pauses), --pauses,
## --series=3, --team-names=Name1,Name2[,Name3], --password=X,
## --spectator-delay=SECONDS buffers the spectator feed (0 to 600). A
## referee can change it live. Zero flushes the queue. Referees watch live.
## --official removes the team pause time budget and opponent resume right.
## It defaults on for tournament matches. Teams keep their pause count.
## --fearless / --no-fearless override team-only pick locks (on by default in
## tournament best-of-three and best-of-five series). Held seats remain human.
## Referees can remake before three minutes and the first kill, or at any
## time for a game-breaking bug. A referee may also set a winner.
## --admin-password=Y, --results-dir=PATH (default user://results), --build-check
## (refuse mismatched builds in tournament lobbies; the event server).

const FORMAT_STANDARD := "standard"
## Referee password bundled by the export plugin (DEV server only).
const ADMIN_FILE := "res://server_admin.cfg"
const FORMAT_TOURNAMENT := "tournament"
const FORMATS := [FORMAT_STANDARD, FORMAT_TOURNAMENT]
const SERIES_LENGTHS := [1, 3, 5]
const MAX_NAME_LENGTH := 20
const RESUME_COUNTDOWN := 3.0

var draft_format := FORMAT_STANDARD
## Pauses allowed in standard draft matches too (--pauses).
var pauses_always := false
var team_names: Array = ["", "", ""]
var series_length := 1
var series_wins: Array = [0, 0, 0]
## An awarded head start follows its team on side swaps and survives a reset.
var start_wins: Array = [0, 0, 0]
var _event_args := {}
var series_over := false
var used_voyagers: Array = [[], [], []]
var _launch_official = null
var _official_override = null
var official: bool:
	get:
		return draft_format == FORMAT_TOURNAMENT if _official_override == null else bool(_official_override)
var _launch_fearless = null
var _fearless_override = null
var fearless: bool:
	get:
		return draft_format == FORMAT_TOURNAMENT and (series_length > 1 if _fearless_override == null else bool(_fearless_override))
var games_played := 0
var spectator_delay := 0.0
var pauses_per_team := 3
var pause_budget := 300.0
var pause_min := 30.0
var password := ""
var admin_password := ""
var _admin_salt := ""
var _admin_hash := ""  # of the password baked into this build
var event_match := ""
var first_team := -1
## Two-team tournaments: the team holding First Selection (0 or 1, -1 not
## decided yet). Before each draft it chooses a side or the draft order and
## the other team takes the other (DedicatedServer's First Selection step).
## The loser of each series game holds it for the next one.
var selection_team := -1
var results_dir := "user://results"

## Pause state ----------------------------------------------------------
var paused := false
var paused_team := -1
var paused_by := ""
var pause_reason := ""
## Seconds this pause has lasted.
var pause_elapsed := 0.0
## Seconds until play resumes, or -1 when no resume is counting down.
var resume_left := -1.0
var pauses_used: Array = [0, 0, 0]
var pause_seconds_used: Array = [0.0, 0.0, 0.0]
## --build-check (the event server): tournament lobbies refuse clients whose
## build or game data differs from the server's. Off on DEV and LIVE, where a
## lobby leader can switch to Tournament to try the format.
var require_event_build := false


## Applies one server option. Returns true if it was ours.
func read_arg(key: String, value: String) -> bool:
	match key:
		"tournament":
			draft_format = FORMAT_TOURNAMENT
		"spectator-delay":
			spectator_delay = clampf(value.to_float(), 0.0, 600.0)
		"official", "no-official":
			_official_override = key == "official"
			_launch_official = _official_override
		"fearless", "no-fearless":
			_fearless_override = key == "fearless"
			_launch_fearless = _fearless_override
		"pauses":
			pauses_always = true
		"build-check":
			require_event_build = true
		"series":
			var n := value.to_int()
			series_length = n if n in SERIES_LENGTHS else 1
		"series-wins", "start-wins", "used-voyagers":
			_event_args[key] = value
		"team-names":
			var names := value.split(",")
			for i in mini(names.size(), team_names.size()):
				team_names[i] = clean_name(names[i])
		"password":
			password = value
		"admin-password":
			admin_password = value
		"event-match":
			var pattern := RegEx.create_from_string("^[A-Za-z0-9:_-]{1,40}\\z")
			if pattern.search(value) != null:
				event_match = value
		"first-team":
			if value in ["0", "1"]:
				first_team = value.to_int()
		"results-dir":
			results_dir = value if value != "" else results_dir
		"pause-seconds":
			pause_budget = clampf(value.to_float(), 10.0, 3600.0)
		_:
			return false
	return true


## A team name cleaned up: letters, digits, spaces and - _ . ' & only, at
## most MAX_NAME_LENGTH long; "" if nothing is left.
static func clean_name(raw: String) -> String:
	var out := ""
	for ch in raw.strip_edges():
		var ok := (ch >= "a" and ch <= "z") or (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9") \
			or ch in [" ", "-", "_", ".", "'", "&"]
		if ok:
			out += ch
	while "  " in out:
		out = out.replace("  ", " ")
	return out.strip_edges().left(MAX_NAME_LENGTH).strip_edges()


## Applies the hash of the referee password baked into this build (the DEV
## server's export reads the password from a repository secret), unless
## --admin-password set one.
func load_bundled_admin_password() -> void:
	if admin_password != "" or not FileAccess.file_exists(ADMIN_FILE):
		return
	var cfg := ConfigFile.new()
	if cfg.load(ADMIN_FILE) == OK:
		_admin_salt = str(cfg.get_value("server", "admin_salt", ""))
		_admin_hash = str(cfg.get_value("server", "admin_hash", ""))


static func password_hash(given: String, salt: String) -> String:
	return (salt + given).sha256_text()


func is_admin_password(given: String) -> bool:
	if given == "":
		return false
	if admin_password != "":
		return ReplayShare.key_matches(admin_password, given)
	return ReplayShare.key_matches(_admin_hash, password_hash(given, _admin_salt))


## Who may join: "" for a player or spectator, "admin" for a referee, or
## "wrong" when the server has a password and `given` isn't it.
func check_password(given: String) -> String:
	if is_admin_password(given):
		return "admin"
	if password != "" and given != password:
		return "wrong"
	return ""


## Wins a team needs to take the series.
func wins_needed() -> int:
	return ceili(series_length / 2.0)


## Keep explicit launch options separate from temporary lobby choices.
func reset_overrides() -> void:
	_official_override = _launch_official
	_fearless_override = _launch_fearless


## Applies lobby rules from a referee or the lobby leader: any of
## {draft: String, series: int, team_names: Array, pauses: bool}. Returns
## true if anything changed.
func set_rules(rules: Dictionary) -> bool:
	var changed := false
	var delay = rules.get("spectator_delay")
	if (delay is float or delay is int) and is_finite(float(delay)) and delay >= 0 and delay <= 600 and float(delay) != spectator_delay:
		spectator_delay = float(delay)
		changed = true
	if rules.has("draft") and str(rules.draft) in FORMATS and str(rules.draft) != draft_format:
		draft_format = str(rules.draft)
		changed = true
	if rules.get("series") is int and rules.series in SERIES_LENGTHS and rules.series != series_length:
		series_length = int(rules.series)
		reset_series()
		changed = true
	if rules.get("official") is bool and rules.official != official:
		_official_override = rules.official
		changed = true
	if rules.get("fearless") is bool and rules.fearless != fearless:
		_fearless_override = rules.fearless
		changed = true
	if rules.get("pauses") is bool and rules.pauses != pauses_always:
		pauses_always = bool(rules.pauses)
		changed = true
	if rules.has("team_names") and rules.team_names is Array:
		for i in mini(rules.team_names.size(), team_names.size()):
			var n := clean_name(str(rules.team_names[i]))
			if n != team_names[i]:
				team_names[i] = n
				changed = true
	return changed


## Apply once after all launch options, independent of argument order.
## A head start counts toward the score, never the number of games played.
func restore_event_series(sides: int) -> bool:
	if _event_args.is_empty():
		return true
	if event_match.is_empty() or draft_format != FORMAT_TOURNAMENT or sides not in [2, 3]:
		return false
	var score := [0, 0, 0]
	var initial := [0, 0, 0]
	var locks := [[], [], []]
	for key in ["series-wins", "start-wins"]:
		if not _event_args.has(key):
			continue
		var values: PackedStringArray = _event_args[key].split(",")
		if values.size() != sides:
			return false
		for side in sides:
			if values[side] not in ["0", "1", "2"]:
				return false
			if key == "series-wins":
				score[side] = values[side].to_int()
			else:
				initial[side] = values[side].to_int()
	var played := 0
	for side in sides:
		if initial[side] > score[side] or score[side] >= wins_needed():
			return false
		played += score[side] - initial[side]
	if _event_args.has("used-voyagers"):
		var rows: PackedStringArray = _event_args["used-voyagers"].split(":")
		if not fearless or rows.size() != sides:
			return false
		var safe := RegEx.create_from_string("^[a-z0-9_]{1,40}\\z")
		for side in sides:
			if rows[side].is_empty():
				continue
			var ids := rows[side].split(",")
			if ids.size() > 20:
				return false
			for id in ids:
				if safe.search(id) == null:
					return false
				locks[side].append("res://data/%s.tres" % id)
	start_wins = initial
	series_wins = score
	games_played = played
	used_voyagers = locks
	_event_args.clear()
	return true


func reset_series() -> void:
	selection_team = -1
	used_voyagers = [[], [], []]
	series_wins = start_wins.duplicate()
	series_over = false
	games_played = 0


## A new match is about to be drafted.
func on_draft_start() -> void:
	if series_over:
		var holder := selection_team
		reset_series()
		selection_team = holder


## A new match has started: pause counts start over.
func on_match_start() -> void:
	paused = false
	paused_team = -1
	paused_by = ""
	pause_reason = ""
	pause_elapsed = 0.0
	resume_left = -1.0
	pauses_used = [0, 0, 0]
	pause_seconds_used = [0.0, 0.0, 0.0]


func pauses_allowed() -> bool:
	return official or draft_format == FORMAT_TOURNAMENT or pauses_always


## `who` on `team` (-1 for a referee) asks to pause. Returns "" or why not.
func try_pause(team: int, who: String, admin: bool) -> String:
	if paused:
		return "The match is already paused."
	if not admin:
		if not pauses_allowed():
			return "Pauses are off on this server (tournament draft or --pauses turns them on)."
		if team < 0 or team >= pauses_used.size():
			return "Only players and referees can pause."
		if pauses_used[team] >= pauses_per_team:
			return "Your team has used all %d pauses this game." % pauses_per_team
		if not official and pause_seconds_used[team] >= pause_budget:
			return "Your team has no pause time left."
		pauses_used[team] += 1
	paused = true
	paused_team = team if not admin else -1
	paused_by = who
	pause_reason = ""
	pause_elapsed = 0.0
	resume_left = -1.0
	return ""


## `team` (-1 for a referee) asks to resume. Returns "" or why not.
func try_resume(team: int, admin: bool) -> String:
	if not paused:
		return "The match isn't paused."
	if resume_left >= 0.0:
		return ""
	if not admin:
		if paused_team < 0:
			return "A referee paused the match; only a referee can resume it."
		if official and team != paused_team:
			return "Only the pausing team or a referee can resume an official match."
		if team != paused_team and pause_elapsed < pause_min:
			return "The other team can resume after %d s." % int(pause_min)
	resume_left = RESUME_COUNTDOWN
	return ""


## Advances the pause. Returns "resumed" the moment play should start again,
## "out_of_time" when the pausing team ran out (a resume countdown starts),
## else "".
func tick(delta: float) -> String:
	if not paused:
		return ""
	if resume_left >= 0.0:
		resume_left -= delta
		if resume_left < 0.0:
			paused = false
			paused_team = -1
			paused_by = ""
			pause_reason = ""
			resume_left = -1.0
			return "resumed"
		return ""
	pause_elapsed += delta
	if paused_team >= 0:
		pause_seconds_used[paused_team] += delta
		if not official and pause_seconds_used[paused_team] >= pause_budget:
			resume_left = RESUME_COUNTDOWN
			return "out_of_time"
	return ""


## Counts a finished game toward the series. Returns a line for everyone
## ("Team wins the series 2-1"), or "".
func on_match_won(team: int, picks: Array = []) -> String:
	if draft_format == FORMAT_TOURNAMENT:
		for t in picks.size():
			for champ in picks[t]:
				if champ != null and champ.resource_path not in used_voyagers[t]:
					used_voyagers[t].append(champ.resource_path)
	games_played += 1
	if team < 0 or team >= series_wins.size():
		return ""
	series_wins[team] += 1
	if draft_format == FORMAT_TOURNAMENT and Game.teams().size() == 2 and team in [0, 1]:
		# The loser holds First Selection in the next game.
		selection_team = 1 - team
	if series_length <= 1:
		series_over = draft_format == FORMAT_TOURNAMENT
		return ""
	if series_wins[team] >= wins_needed():
		series_over = true
		return "%s wins the series %s" % [display_name(team), score_text(team)]
	return "Series: %s" % score_text()


## Team order for the running score. Put the winner first in the final notice.
func score_text(winner := -1) -> String:
	var parts: Array = []
	if winner >= 0:
		parts.append(str(series_wins[winner]))
	for t in Game.teams():
		if t == winner:
			continue
		parts.append(str(series_wins[t]))
	return "-".join(parts)


func display_name(team: int) -> String:
	if team >= 0 and team < team_names.size() and team_names[team] != "":
		return team_names[team]
	return Game.side_name(team)


## What every client is told (inside the lobby message, under "comp").
func state() -> Dictionary:
	return {"spectator_delay": spectator_delay, "official": official, "fearless": fearless, "draft": draft_format, "team_names": team_names.duplicate(),
		"series": series_length, "series_wins": series_wins.duplicate(), "series_over": series_over,
		"games": games_played, "pauses_allowed": pauses_allowed(), "pauses_per_team": pauses_per_team,
		"pause_budget": pause_budget, "pause_min": pause_min, "password": password != "",
		"paused": paused, "paused_team": paused_team, "paused_by": paused_by, "pause_reason": pause_reason,
		"pause_elapsed": pause_elapsed, "resume_left": resume_left,
		"pauses_used": pauses_used.duplicate(), "pause_seconds_used": pause_seconds_used.duplicate(),
		"selection_team": selection_team}


## A referee can remake freely before three minutes and the first kill.
## Later remakes require the explicit game-breaking bug reason.
static func remake_allowed(seconds: float, voyager_killed: bool, reason: String) -> bool:
	return reason == "bug" or (seconds < 180.0 and not voyager_killed)


## Save an abandoned match separately from scored results, plus an audit
## entry naming the referee. A failed audit leaves no partial result file.
func write_bug_remake(info: Dictionary, referee: String) -> bool:
	info.winner = null
	info.winner_name = ""
	info.erase("placement")
	info.decided_by = "remake"
	info.remake_reason = "bug"
	info.referee = referee
	var path := write_result(info)
	if path.is_empty():
		return false
	var audit_path := results_dir.path_join("remakes.jsonl")
	var mode := FileAccess.READ_WRITE if FileAccess.file_exists(audit_path) else FileAccess.WRITE
	var audit := FileAccess.open(audit_path, mode)
	if audit == null:
		DirAccess.remove_absolute(path)
		return false
	audit.seek_end()
	audit.store_line(JSON.stringify({"at": info.finished_at, "result": path.get_file(),
		"match_time": info.duration_seconds, "reason": info.remake_reason, "referee": referee}))
	audit.close()
	return true


## Writes one finished match to results_dir as JSON. Returns the file path,
## or "" if it couldn't be written.
func write_result(info: Dictionary) -> String:
	var dir := results_dir
	if DirAccess.make_dir_recursive_absolute(dir) != OK and not DirAccess.dir_exists_absolute(dir):
		push_warning("Competition: can't make %s" % dir)
		return ""
	var stamp := Time.get_datetime_string_from_system(true).replace(":", "-")
	# Multiple event servers can finish the same game number in the same second.
	var unique := "%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var path := "%s/match_%s_%s_g%d.json" % [dir, stamp, unique, games_played]
	if info.get("decided_by") == "remake":
		path = "%s/remake_%s_%s.json" % [dir, stamp, unique]
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_warning("Competition: can't write %s" % path)
		return ""
	f.store_string(JSON.stringify(info, "\t"))
	f.close()
	return path
