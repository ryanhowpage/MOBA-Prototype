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
##     seconds in all. The pausing team or a referee can resume at any time;
##     the other team after `pause_min` seconds. Resuming counts down
##     RESUME_COUNTDOWN seconds first. A team out of pause time is resumed.
##   - Results: every finished match is written as JSON to `results_dir`
##     (format, map, team names, draft, winner, series score, every player's
##     stats), for brackets and stats sites to read.
##   - Passwords: `password` keeps strangers out of players' seats and
##     spectator slots; `admin_password` makes whoever joins with it a
##     referee (pause and resume any time, change every lobby setting).
## Server options: --tournament (tournament draft and pauses), --pauses,
## --series=3, --team-names=Name1,Name2[,Name3], --password=X,
## --fearless / --no-fearless override team-only pick locks (on by default in
## tournament best-of-three and best-of-five series). Held seats remain human.
## Referees can remake before three minutes and the first kill, or set a winner.
## --admin-password=Y, --results-dir=PATH (default user://results).

const FORMAT_STANDARD := "standard"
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
var series_over := false
var used_voyagers: Array = [[], [], []]
var _fearless_override = null
var fearless: bool:
	get:
		return draft_format == FORMAT_TOURNAMENT and (series_length > 1 if _fearless_override == null else bool(_fearless_override))
var games_played := 0
var pauses_per_team := 3
var pause_budget := 300.0
var pause_min := 30.0
var password := ""
var admin_password := ""
var results_dir := "user://results"

## Pause state ----------------------------------------------------------
var paused := false
var paused_team := -1
var paused_by := ""
## Seconds this pause has lasted.
var pause_elapsed := 0.0
## Seconds until play resumes, or -1 when no resume is counting down.
var resume_left := -1.0
var pauses_used: Array = [0, 0, 0]
var pause_seconds_used: Array = [0.0, 0.0, 0.0]


## Applies one server option. Returns true if it was ours.
func read_arg(key: String, value: String) -> bool:
	match key:
		"tournament":
			draft_format = FORMAT_TOURNAMENT
		"fearless", "no-fearless":
			_fearless_override = key == "fearless"
		"pauses":
			pauses_always = true
		"series":
			var n := value.to_int()
			series_length = n if n in SERIES_LENGTHS else 1
		"team-names":
			var names := value.split(",")
			for i in mini(names.size(), team_names.size()):
				team_names[i] = clean_name(names[i])
		"password":
			password = value
		"admin-password":
			admin_password = value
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


## Who may join: "" for a player or spectator, "admin" for a referee, or
## "wrong" when the server has a password and `given` isn't it.
func check_password(given: String) -> String:
	if admin_password != "" and given == admin_password:
		return "admin"
	if password != "" and given != password:
		return "wrong"
	return ""


## Wins a team needs to take the series.
func wins_needed() -> int:
	return ceili(series_length / 2.0)


## Applies lobby rules from a referee or the lobby leader: any of
## {draft: String, series: int, team_names: Array, pauses: bool}. Returns
## true if anything changed.
func set_rules(rules: Dictionary) -> bool:
	var changed := false
	if rules.has("draft") and str(rules.draft) in FORMATS and str(rules.draft) != draft_format:
		draft_format = str(rules.draft)
		changed = true
	if rules.has("series") and int(rules.series) in SERIES_LENGTHS and int(rules.series) != series_length:
		series_length = int(rules.series)
		reset_series()
		changed = true
	if rules.get("fearless") is bool and rules.fearless != _fearless_override:
		_fearless_override = rules.fearless
		changed = true
	if rules.has("pauses") and bool(rules.pauses) != pauses_always:
		pauses_always = bool(rules.pauses)
		changed = true
	if rules.has("team_names") and rules.team_names is Array:
		for i in mini(rules.team_names.size(), team_names.size()):
			var n := clean_name(str(rules.team_names[i]))
			if n != team_names[i]:
				team_names[i] = n
				changed = true
	return changed


func reset_series() -> void:
	used_voyagers = [[], [], []]
	series_wins = [0, 0, 0]
	series_over = false
	games_played = 0


## A new match is about to be drafted.
func on_draft_start() -> void:
	if series_over:
		reset_series()


## A new match has started: pause counts start over.
func on_match_start() -> void:
	paused = false
	paused_team = -1
	paused_by = ""
	pause_elapsed = 0.0
	resume_left = -1.0
	pauses_used = [0, 0, 0]
	pause_seconds_used = [0.0, 0.0, 0.0]


func pauses_allowed() -> bool:
	return draft_format == FORMAT_TOURNAMENT or pauses_always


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
		if pause_seconds_used[team] >= pause_budget:
			return "Your team has no pause time left."
		pauses_used[team] += 1
	paused = true
	paused_team = team if not admin else -1
	paused_by = who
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
			resume_left = -1.0
			return "resumed"
		return ""
	pause_elapsed += delta
	if paused_team >= 0:
		pause_seconds_used[paused_team] += delta
		if pause_seconds_used[paused_team] >= pause_budget:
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
	if series_length <= 1:
		series_over = draft_format == FORMAT_TOURNAMENT
		return ""
	if series_wins[team] >= wins_needed():
		series_over = true
		return "%s wins the series %s" % [display_name(team), score_text()]
	return "Series: %s" % score_text()


## "2-1" (or "1-0-1" with three teams), in team order.
func score_text() -> String:
	var parts: Array = []
	for t in Game.teams():
		parts.append(str(series_wins[t]))
	return "-".join(parts)


func display_name(team: int) -> String:
	if team >= 0 and team < team_names.size() and team_names[team] != "":
		return team_names[team]
	return Game.TEAM_NAMES[team] if team >= 0 and team < Game.TEAM_NAMES.size() else "Neutral"


## What every client is told (inside the lobby message, under "comp").
func state() -> Dictionary:
	return {"fearless": fearless, "draft": draft_format, "team_names": team_names.duplicate(),
		"series": series_length, "series_wins": series_wins.duplicate(), "series_over": series_over,
		"games": games_played, "pauses_allowed": pauses_allowed(), "pauses_per_team": pauses_per_team,
		"pause_budget": pause_budget, "pause_min": pause_min, "password": password != "",
		"paused": paused, "paused_team": paused_team, "paused_by": paused_by,
		"pause_elapsed": pause_elapsed, "resume_left": resume_left,
		"pauses_used": pauses_used.duplicate(), "pause_seconds_used": pause_seconds_used.duplicate()}


## Writes one finished match to results_dir as JSON. Returns the file path,
## or "" if it couldn't be written.
func write_result(info: Dictionary) -> String:
	var dir := results_dir
	if DirAccess.make_dir_recursive_absolute(dir) != OK and not DirAccess.dir_exists_absolute(dir):
		push_warning("Competition: can't make %s" % dir)
		return ""
	var stamp := Time.get_datetime_string_from_system(true).replace(":", "-")
	var path := "%s/match_%s_g%d.json" % [dir, stamp, games_played]
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_warning("Competition: can't write %s" % path)
		return ""
	f.store_string(JSON.stringify(info, "\t"))
	f.close()
	return path
