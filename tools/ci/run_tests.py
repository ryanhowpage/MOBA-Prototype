#!/usr/bin/env python3
"""Runs the headless Godot test suite: offline smoke tests and online
(server + client) tests. Used by .github/workflows/tests.yml on every pull
request, and runnable by hand from the project folder:

    python3 tools/ci/run_tests.py --godot ~/godot/godot              # everything
    python3 tools/ci/run_tests.py --godot godot --only audio_smoke   # one test
    python3 tools/ci/run_tests.py --list --shard 2/6                 # what shard 2 runs

Offline tests: every tests/*_smoke.tscn (except the ones that need a server,
listed in ONLINE below) plus EXTRA_OFFLINE. Each runs alone and passes when
Godot exits 0.

Online tests: ONLINE lists each test as steps. "server" steps start in the
background and must print the ServerMain "maps warmed up" line before the
next step starts; "bg" steps start in the background; "par" steps start in
the background and must exit 0 by the end; "wait" steps wait for a line in
the server's output; "run" steps are waited for and must exit 0. Every background process is stopped at the end.
{port} and {tmp} in arguments are replaced with a free port and a scratch
folder for that test.

Every test gets its own user:// folder (XDG_DATA_HOME), so tests running side
by side never share settings, replays or saves. A test that fails is run once
more (load flakes); a test that passes on the retry counts as passed and is
reported as flaky. Logs go to --logs (one file per attempt).

Sharding: --shard K/N splits the tests into N groups of about equal run time,
using tools/ci/test_times.json (seconds per test; unknown tests count 30 s).
Refresh that file with --write-times after a full run.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import signal
import subprocess
import sys
import tempfile
import threading
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TIMES_FILE = Path(__file__).with_name("test_times.json")
# A server opens its port before warming up its maps (net/server_main.gd),
# so a test client starts once the warm-up line is out, as before.
LISTEN_RE = re.compile(r"ServerMain: maps warmed up")

SERVER = "res://net/server.tscn"
FIRST_PICK = "res://tests/first_pick_server.tscn"
QUICK_END = "res://tests/quick_end_server.tscn"


def t(name: str) -> str:
	return "res://tests/%s.tscn" % name


def srv(scene: str, *args: str) -> dict:
	return {"kind": "server", "scene": scene, "args": ["--port={port}", "--quick-draft", *args]}


def run(scene: str, *args: str) -> dict:
	return {"kind": "run", "scene": scene, "args": ["--port={port}", *args]}


def wait(pattern: str) -> dict:
	"""Waits until the first server's output matches `pattern` (a regex)."""
	return {"kind": "wait", "pattern": pattern}


def par(scene: str, *args: str) -> dict:
	"""Starts in the background like bg, but must exit 0 by the end."""
	return {"kind": "par", "scene": scene, "args": ["--port={port}", *args]}


def py(script: str, *args: str) -> dict:
	"""Runs a Python script (path from the repo root) and waits for exit 0, like run."""
	return {"kind": "run", "python": script, "scene": script, "args": list(args)}


def bg(scene: str, *args: str) -> dict:
	return {"kind": "bg", "scene": scene, "args": ["--port={port}", *args]}


# Online tests, from the "Start a server first, then run" notes at the top of
# each test script. Name -> steps.
ONLINE: dict[str, list[dict]] = {
	"account_required_online": [srv(t("account_server"), "--accounts=required", "--accounts-test-keys", "--accounts-url=http://127.0.0.1:1"), run(t("account_online_client"))],
	"account_dev_join": [srv(t("account_server"), "--accounts=required", "--accounts-require-dev", "--test-dev-ticket", "--accounts-test-keys", "--accounts-url=http://127.0.0.1:1"), run(t("account_online_client"))],
	"account_dev_reject": [srv(t("account_server"), "--accounts=required", "--accounts-require-dev", "--accounts-test-keys", "--accounts-url=http://127.0.0.1:1"), run(t("account_online_client"), "--expect-dev-reject")],
	"account_dev_spectator_reject": [srv(t("account_server"), "--accounts=required", "--accounts-require-dev", "--accounts-test-keys", "--accounts-url=http://127.0.0.1:1"), run(t("account_online_client"), "--spectator", "--expect-dev-reject")],
	"account_spectator_online": [srv(t("account_server"), "--accounts=required", "--accounts-test-keys", "--accounts-url=http://127.0.0.1:1"), run(t("account_online_client"), "--spectator")],
	"caster_online": [srv(t("account_server"), "--accounts=required", "--accounts-test-keys", "--accounts-url=http://127.0.0.1:1", "--test-caster-ticket",
			"--password=pw", "--event-match=cup:1", "--spectator-delay=30", "--quick-draft", "--team-size=1"),
		run(t("caster_online_smoke"), "--spectator")],
	"caster_no_password_online": [srv(t("account_server"), "--accounts=required", "--accounts-test-keys", "--accounts-url=http://127.0.0.1:1", "--test-caster-ticket",
			"--password=pw", "--event-match=cup:1", "--quick-draft", "--team-size=1"),
		run(t("caster_online_smoke"), "--spectator", "--no-password")],
	"caster_wrong_password": [srv(t("account_server"), "--accounts=required", "--accounts-test-keys", "--accounts-url=http://127.0.0.1:1", "--test-caster-ticket",
			"--password=pw"),
		run(t("account_online_client"), "--spectator", "--expect-wrong-password")],
	"casters_only_online": [srv(t("account_server"), "--accounts=required", "--accounts-test-keys", "--accounts-url=http://127.0.0.1:1",
			"--password=pw", "--event-match=cup:1"),
		run(t("account_online_client"), "--spectator", "--expect-casters-only")],
	"account_optional_online": [srv(t("account_server"), "--accounts=optional", "--accounts-test-keys", "--accounts-url=http://127.0.0.1:1"), run(t("account_online_client"))],
	"account_optional_guest": [srv(t("account_server"), "--accounts=optional", "--accounts-test-keys", "--accounts-url=http://127.0.0.1:1"), run(t("account_online_client"), "--guest")],
	"account_required_guest": [srv(t("account_server"), "--accounts=required", "--accounts-test-keys", "--accounts-url=http://127.0.0.1:1"), run(t("account_online_client"), "--guest", "--expect-reject")],
	"ranked_online": [
		srv(t("ranked_server"), "--accounts=required", "--accounts-test-keys", "--accounts-url=http://127.0.0.1:{port}",
			"--ranked-match=smoke", "--team-size=1", "--map=prime", "--end-after=12", "--status-file={tmp}/status.json", "--record", "--replay-dir={tmp}/replays"),
		run(t("ranked_online_client"), "--as=a_charlie", "--stranger"),
		par(t("ranked_online_client"), "--as=a_alpha"),
		run(t("ranked_online_client"), "--as=a_bravo", "--drop"),
		wait(r"RankedSmoke: result id [0-9a-f-]{36}\s+RankedSmoke: chat from a_alpha all true: typed line\s+RankedSmoke: report smoke winner 0 bravo away true alpha away false"),
		wait(r"RankedSmoke: replay in the report: true"),
		wait(r"DedicatedServer: ranked match over, exiting"),
	],
	"ranked_draft_leaver_online": [
		srv(t("ranked_server"), "--accounts=required", "--accounts-test-keys", "--accounts-url=http://127.0.0.1:{port}",
			"--ranked-match=smoke", "--team-size=1", "--map=prime"),
		par(t("ranked_online_client"), "--as=a_alpha", "--expect-called-off"),
		run(t("ranked_online_client"), "--as=a_bravo", "--quit-draft"),
		wait(r'RankedSmoke: cancel draft \["a_bravo"\]'),
	],
	"unranked_online": [
		srv(t("ranked_server"), "--accounts=required", "--accounts-test-keys", "--accounts-url=http://127.0.0.1:{port}",
			"--unranked-queue", "--team-size=1", "--map=spire", "--end-after=10", "--status-file={tmp}/status.json"),
		run(t("unranked_online_client"), "--as=a_charlie", "--walk-in"),
		wait(r"RankedSmoke: holds the server"),
		run(t("unranked_online_client"), "--as=a_charlie", "--late"),
		wait(r"DedicatedServer: unranked match casual from the queue"),
		run(t("unranked_online_client"), "--as=a_charlie", "--stranger"),
		par(t("unranked_online_client"), "--as=a_alpha"),
		run(t("unranked_online_client"), "--as=a_bravo", "--quit-draft"),
		wait(r"RankedSmoke: report casual winner 0 bravo away true alpha away false"),
		wait(r"DedicatedServer: unranked match over, exiting"),
	],
	"loaded_draft_online": [
		srv(t("loaded_draft_server"), "--accounts=required", "--accounts-test-keys", "--accounts-url=http://127.0.0.1:{port}",
			"--team-size=2", "--map=spire", "--end-after=8", "--status-file={tmp}/status.json"),
		run(t("loaded_draft_online"), "--as=a_charlie"),
		par(t("loaded_draft_online"), "--as=a_alpha"),
		wait(r"LoadedDraftSmoke: a_alpha has K7RQ4M, bots false, playing false"),
		run(t("loaded_draft_online"), "--as=a_charlie", "--busy"),
		run(t("loaded_draft_online"), "--as=a_bravo"),
		wait(r"LoadedDraftSmoke: result K7RQ4M game 1 by a_alpha with a_alpha,a_bravo winner 0 prime"),
	],
	"watch_loaded_draft_online": [
		srv(t("loaded_draft_server"), "--accounts=required", "--accounts-test-keys", "--accounts-url=http://127.0.0.1:{port}",
			"--team-size=2", "--map=spire", "--end-after=8", "--status-file={tmp}/status.json"),
		run(t("loaded_draft_online"), "--as=a_alpha", "--watch"),
		wait(r"LoadedDraftSmoke: result K7RQ4M game 1 by a_alpha with a_alpha winner 0 prime"),
	],
	"server_smoke": [srv(SERVER), run(t("server_smoke"))],
	"client_smoke": [srv(SERVER), run(t("client_smoke"), "--champion=res://data/beepis.tres")],
	"combat_text_online_smoke": [srv(FIRST_PICK), run(t("combat_text_online_smoke"))],
	"delta_online_smoke": [srv(SERVER, "--map=delta"), run(t("delta_online_smoke"))],
	"map_choice_smoke": [srv(SERVER, "--map=spire", "--team-size=5"),
		run(t("map_choice_smoke"), "--expect-map=spire", "--expect-size=5")],
	"team_buff_online_smoke": [srv(SERVER, "--map=prime"), run(t("team_buff_online_smoke"))],
	"calldown_unlocked_online_smoke": [srv(SERVER, "--map=prime", "--unlock-calldowns"),
		run(t("team_buff_online_smoke"), "--expect-unlocked")],
	"leave_match_online": [srv(SERVER), run(t("leave_match_smoke"))],
	"minimap_online": [srv(SERVER), run(t("minimap_smoke"))],
	"ping_online": [srv(SERVER, "--team-size=2"), run(t("ping_smoke"))],
	"chat_online": [srv(SERVER, "--team-size=2"), run(t("chat_smoke"))],
	"side_lane_online_smoke": [srv(QUICK_END, "--map=delta", "--knockout-after=8", "--end-after=150"), run(t("side_lane_online_smoke"))],
	"restart_smoke": [srv(QUICK_END, "--end-after=12"), run(t("restart_smoke"))],
	"spectator_delay_online": [
		srv(SERVER, "--admin-password=ref"),
		bg(t("client_smoke"), "--stay=45"),
		par(t("spectator_smoke"), "--delay-observer"),
		run(t("spectator_smoke"), "--delay-referee"),
	],
	"spectator_smoke": [
		srv(SERVER), par(t("spectator_smoke")),
		wait(r"moves to the spectators"), bg(t("client_smoke"), "--stay=40"),
	],
	"watch_bots_smoke": [srv(SERVER), run(t("watch_bots_smoke"))],
	"broadcast_windows_smoke": [srv(SERVER, "--map=prime"), run(t("broadcast_windows_smoke"), "--spectator")],
	"instant_replay_smoke": [srv(SERVER, "--map=prime"), run(t("instant_replay_smoke"), "--spectator")],
	"cast_series_smoke": [srv(QUICK_END, "--map=prime", "--team-size=2", "--series=3", "--end-after=25"), run(t("cast_series_smoke"), "--spectator")],
	# client_smoke only plays the match being recorded (its own checks stop
	# when the quick-end server ends the match), so it runs in the background
	# and the test waits for the server to save the replay.
	"replay_smoke": [
		srv(QUICK_END, "--end-after=25", "--record", "--replay-dir={tmp}/replays"),
		bg(t("client_smoke"), "--stay=30"),
		wait(r"DedicatedServer: replay saved"),
		{"kind": "run", "scene": t("replay_smoke"), "args": ["--replay-dir={tmp}/replays"]},
	],
	"match_intro_online": [srv(SERVER, "--map=prime", "--team-size=2"), run(t("match_intro_online"))],
	"match_ending_online": [
		srv(QUICK_END, "--map=prime", "--team-size=2", "--end-after=15", "--by-surrender", "--record", "--replay-dir={tmp}/replays"),
		run(t("match_ending_online"), "--replay-dir={tmp}/replays"),
	],
	"replay_share_smoke": [
		srv(QUICK_END, "--end-after=20", "--record", "--replay-dir={tmp}/share", "--replay-share",
			"--decision-log", "--admin-password=ref"),
		bg(t("client_smoke"), "--stay=25"),
		wait(r"DedicatedServer: replay saved"),
		run(t("replay_share_smoke"), "--into={tmp}/got"),
	],
	"spectator_home_smoke": [
		srv(QUICK_END, "--end-after=20", "--record", "--replay-dir={tmp}/share", "--replay-share"),
		bg(t("client_smoke"), "--stay=25"),
		wait(r"DedicatedServer: replay saved"),
		run(t("spectator_home_smoke"), "--spectator"),
	],
	"cup_page_smoke": [
		srv(SERVER, "--map=prime", "--team-size=1", "--password=pw"),
		run(t("cup_page_smoke"), "--spectator"),
	],
	"tournament_online_smoke": [
		srv(SERVER, "--map=prime", "--team-size=1", "--tournament", "--build-check", "--series=3", "--password=pw",
			"--pause-seconds=10", "--admin-password=ref", "--results-dir={tmp}/results", "--replay-dir={tmp}/replays"),
		par(t("tournament_online_smoke"), "--results-dir={tmp}/results", "--check-orders={tmp}/replays"),
		wait(r"tournament start refused for empty seats"),
		run(t("tournament_online_smoke"), "--partner"),
	],
	# A Delta event game: the server's result file goes through the event
	# service into the public standings (no hand edits).
	"event_feed_online": [
		srv(QUICK_END, "--map=delta", "--team-size=1", "--end-after=8", "--event-match=ci:S1R1A",
			"--team-names=Nova Nine,Iron Comets,Green Static", "--results-dir={tmp}/results"),
		bg(t("client_smoke"), "--stay=30"),
		wait(r"DedicatedServer: result written to"),
		py("deploy/events/test_server_result_feed.py", "--results={tmp}/results",
			"--names=Nova Nine,Iron Comets,Green Static"),
	],
	"lagrange_online": [srv(FIRST_PICK, "--map=prime"), run(t("lagrange_online_client"))],
	"lagrange_mooring_online": [srv(FIRST_PICK, "--map=prime"), run(t("lagrange_online_client"), "--only=E")],
	"jammer_pick_online": [srv(SERVER, "--map=prime", "--team-size=5"), run(t("jammer_pick_online_client"))],
	"passive_hud_online": [srv(FIRST_PICK, "--map=prime"),
		run(t("passive_hud_online_client"), "--champion=res://data/beepis.tres")],
	"roadmap_online": [srv(FIRST_PICK, "--map=prime"), run(t("roadmap_online_client"))],
	"relay_prime_online": [srv(FIRST_PICK, "--map=prime", "--team-size=5"), run(t("relay_prime_online_client"))],
	"spire_beacon_online": [srv(SERVER, "--map=spire", "--team-size=1"), run(t("spire_beacon_online_client"))],
	"reactor_watch": [srv(t("reactor_watch_server")), bg(t("client_smoke"), "--stay=40"),
		run(t("reactor_watch_client"))],
	"stat_points_online": [srv(t("stat_points_server")), run(t("stat_points_client"))],
	"shop_dead_online": [srv(t("shop_dead_server")), run(t("shop_dead_client"))],
	"death_recap_online": [srv(t("death_recap_server")), run(t("death_recap_client"))],
	"forge_core_online": [srv(t("forge_core_server")), run(t("forge_core_client"))],
	"charge_online": [srv(t("charge_online_server"), "--map=prime"), run(t("charge_online_client"))],
	"charge_shear_online": [srv(t("charge_online_server"), "--map=prime"),
		run(t("charge_online_client"), "--voyager=shear")],
	"charge_null_online": [srv(t("charge_online_server"), "--map=prime"),
		run(t("charge_online_client"), "--voyager=null")],
	"ult_impact_online": [srv(t("ult_impact_online_server"), "--map=prime"), run(t("ult_impact_online_client"))],
	"drone_druid_online": [srv(t("charge_online_server"), "--map=prime"), run(t("drone_druid_online_client"))],
	"payload_online": [srv(t("charge_online_server"), "--map=prime"), run(t("payload_online_client"))],
	"recaptured_tower_online": [srv(t("recaptured_tower_online_server"), "--map=prime", "--team-size=5"),
		run(t("recaptured_tower_online_client"))],
	"relay_cell_online": [srv(t("relay_cell_online_server"), "--map=prime", "--team-size=5"),
		run(t("relay_cell_online_client"))],
	"signal_beacon_online": [srv(t("signal_beacon_online_server"), "--map=prime", "--team-size=5"),
		run(t("signal_beacon_online_client"))],
	"bivouac_online": [srv(t("bivouac_online_server"), "--map=prime"), run(t("bivouac_online_client"))],
	"hush_online": [srv(t("hush_online_server"), "--map=prime"), run(t("hush_online_client"))],
	"roche_online": [srv(t("roche_online_server"), "--map=prime"), run(t("roche_online_client"))],
	"strafe_online": [srv(t("strafe_online_server"), "--map=prime"), run(t("strafe_online_client"))],
	"gun_shots_online": [srv(t("gun_shots_online_server"), "--map=prime"),
		run(t("gun_shots_online_client"), "--voyager=strafe")],
	"truss_online": [srv(t("truss_online_server"), "--map=prime"), run(t("truss_online_client"))],
	"vela_online": [srv(t("vela_online_server"), "--map=prime"), run(t("vela_online_client"))],
	"capcom_rework_online": [run(t("capcom_rework_online"))],
	"loading_progress_online": [run(t("loading_progress_online"))],
	"lore_bonds_online": [run(t("lore_bonds_online"))],
	"reactor_page_online": [srv(SERVER), run(t("reactor_page_online"))],
	"top_plays_online": [
		srv(t("top_plays_online_server"), "--map=prime", "--team-size=5", "--record", "--replay-dir={tmp}/replays"),
		run(t("top_plays_online_client")),
	],
	"top_plays_ending_online": [
		srv(t("top_plays_online_server"), "--map=prime", "--team-size=5", "--record", "--replay-dir={tmp}/replays"),
		run(t("top_plays_online_client"), "--ending"),
	],
	"top_plays_none_online": [
		srv(t("top_plays_online_server"), "--map=prime", "--team-size=1", "--record", "--replay-dir={tmp}/replays", "--no-kills"),
		run(t("top_plays_online_client"), "--expect-none"),
	],
	"surrender_online": [srv(t("surrender_online_server"), "--team-size=2", "--surrender-after=15"), run(t("surrender_online_client"))],
}

# *_smoke scenes that only make sense against a server (run through ONLINE).
SERVER_ONLY = {
	"server_smoke", "client_smoke", "combat_text_online_smoke", "delta_online_smoke",
	"map_choice_smoke", "team_buff_online_smoke", "restart_smoke", "spectator_smoke",
	"replay_smoke", "replay_share_smoke", "tournament_online_smoke", "watch_bots_smoke",
	"spectator_home_smoke", "caster_online_smoke", "broadcast_windows_smoke",
	"instant_replay_smoke", "cast_series_smoke", "cup_page_smoke",
}

# Headless checks without the _smoke suffix that exit 1 on failure.
EXTRA_OFFLINE = ["snapshot_sight_caps", "core_movement_regression", "lore_bonds_sweep"]

# Tests that need longer than --timeout (seconds per attempt).
# Any test also gets at least 2.5x its time in test_times.json, so a slow
# runner doesn't time out the long ones (champion_smoke, bot_roster_smoke...).
TIMEOUTS: dict[str, float] = {
	"jungle_bot_smoke": 420,
	"lore_bonds_online": 420,  # hosts a server and two clients in one process
	"lore_bonds_sweep": 420,  # all 65 bonds
	"sculpted_body_smoke": 900,  # every pose of all 78 sculpted Voyager meshes
	"skin_recall_smoke": 900,  # the recall and death of every skin that acts them out, in every form
	"terrain_smoke": 900,
	"tournament_online_smoke": 420,
	"voyager_sfx_smoke": 900,  # casts every ability of every Voyager, offline and online
}

# Offline tests that only wait on game time. With a fixed simulation step
# (frames per game second) they run as fast as the machine allows, and CI load
# changes their runtime without changing attack and movement timing. Not for
# tests that join a server or measure real time.
FIXED_FPS: dict[str, int] = {
	"trained_laner_smoke": 30,
	"ult_impact_smoke": 30,
	"jungle_bot_smoke": 15,
	**dict.fromkeys(("ability_fx_smoke", "bot_roster_smoke", "champion_smoke", "delta_tutorial_smoke", "item_fx_smoke",
		"light_voyagers_smoke", "line_hazard_smoke", "meridian_mirage_rework_smoke", "minion_spread_smoke",
		"molten_breach_smoke", "practice_range_smoke", "practice_tool_ui_smoke", "prop_look_smoke", "reactor_fx_smoke",
		"relay_prime_bounds_smoke", "shop_exploits_smoke", "spire_beacon_smoke", "spire_bounds_smoke",
		"spire_rules_smoke", "team_systems_smoke", "utility_spells_smoke"), 60),
}

# Tests that are known broken or too slow for every pull request, with why.
# Take a test out of this list once it passes again.
SKIP: dict[str, str] = {}


def all_tests() -> dict[str, list[dict]]:
	tests: dict[str, list[dict]] = {}
	for path in sorted((ROOT / "tests").glob("*_smoke.tscn")):
		name = path.stem
		if name not in SERVER_ONLY:
			tests[name] = [{"kind": "run", "scene": t(name), "args": []}]
	# These scenes start their own server and need a unique port.
	for name in ("status_file_smoke", "referee_replay_smoke"):
		if name in tests:
			tests[name] = [run(t(name))]
	for name in EXTRA_OFFLINE:
		if (ROOT / "tests" / (name + ".tscn")).exists():
			tests[name] = [{"kind": "run", "scene": t(name), "args": []}]
	if "playtest_note_smoke" in tests:
		tests["playtest_note_smoke"].append({"kind": "run", "scene": t("playtest_note_smoke"), "args": ["--channel=dev"]})
	if "trained_laner_smoke" in tests:
		tests["trained_laner_smoke"][0]["args"] = ["--channel=dev"]
	tests.update(ONLINE)
	for name in SKIP:
		tests.pop(name, None)
	return tests


def print_skips() -> None:
	for name, why in sorted(SKIP.items()):
		if os.environ.get("GITHUB_ACTIONS") == "true":
			print("::notice title=Skipped %s::%s" % (name, why))
		else:
			print("SKIP %-40s %s" % (name, why))


def load_times() -> dict[str, float]:
	try:
		return json.loads(TIMES_FILE.read_text())
	except (OSError, ValueError):
		return {}


def shard(names: list[str], k: int, n: int, times: dict[str, float]) -> list[str]:
	"""Longest-first greedy split into n groups of about equal time."""
	groups = [[] for _ in range(n)]
	load = [0.0] * n
	for name in sorted(names, key=lambda x: (-times.get(x, 30.0), x)):
		i = load.index(min(load))
		groups[i].append(name)
		load[i] += times.get(name, 30.0)
	return groups[k - 1]


class PortPool:
	def __init__(self, start: int):
		self._next = start
		self._lock = threading.Lock()

	def take(self) -> int:
		with self._lock:
			p = self._next
			self._next += 1
			return p


WINDOWS = os.name == "nt"

if WINDOWS:
	import ctypes

	# Child processes inherit the error mode, so a crashing headless Godot
	# exits with an error code instead of opening a crash or error dialog
	# on the desktop. SEM_FAILCRITICALERRORS | SEM_NOGPFAULTERRORBOX |
	# SEM_NOOPENFILEERRORBOX.
	ctypes.windll.kernel32.SetErrorMode(0x8003)


def _windows_step(cmd: list[str], **kwargs) -> subprocess.Popen:
	"""Gate startup until this step belongs to its own kill-on-close job."""
	import ctypes as ct
	from ctypes import wintypes as wt

	class BasicLimits(ct.Structure):
		_fields_ = [("process_time", ct.c_int64), ("job_time", ct.c_int64),
			("flags", wt.DWORD), ("min_ws", ct.c_size_t), ("max_ws", ct.c_size_t),
			("active", wt.DWORD), ("affinity", ct.c_size_t), ("priority", wt.DWORD), ("schedule", wt.DWORD)]

	class ExtendedLimits(ct.Structure):
		_fields_ = [("basic", BasicLimits), ("io_counters", ct.c_uint64 * 6),
			("memory_limits_and_peaks", ct.c_size_t * 4)]

	api = ct.WinDLL("kernel32", use_last_error=True)
	api.CreateJobObjectW.argtypes = [wt.LPVOID, wt.LPCWSTR]
	api.CreateJobObjectW.restype = wt.HANDLE
	api.SetInformationJobObject.argtypes = [wt.HANDLE, ct.c_int, wt.LPVOID, wt.DWORD]
	api.AssignProcessToJobObject.argtypes = [wt.HANDLE, wt.HANDLE]
	api.CloseHandle.argtypes = [wt.HANDLE]
	job = api.CreateJobObjectW(None, None)
	if not job:
		raise ct.WinError(ct.get_last_error())
	proc = None
	try:
		limits = ExtendedLimits()
		limits.basic.flags = 0x2000  # JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE
		if not api.SetInformationJobObject(job, 9, ct.byref(limits), ct.sizeof(limits)):
			raise ct.WinError(ct.get_last_error())
		# A fast child could spawn its own server before Popen returns. Only
		# this tiny gate runs outside the job, and EOF aborts it on failure.
		gate = ("import subprocess, sys; "
			"sys.exit(subprocess.call(sys.argv[1:], stdin=subprocess.DEVNULL) "
			"if sys.stdin.buffer.read(1) else 1)")
		proc = subprocess.Popen([sys.executable, "-I", "-c", gate, *cmd],
			stdin=subprocess.PIPE, creationflags=subprocess.CREATE_NEW_PROCESS_GROUP, **kwargs)
		if not api.AssignProcessToJobObject(job, int(proc._handle)):
			raise ct.WinError(ct.get_last_error())
		proc.stdin.write(b"1")
		proc.stdin.close()
		proc._close_job = lambda: api.CloseHandle(job)
		return proc
	except BaseException:
		api.CloseHandle(job)
		if proc is not None:
			proc.stdin.close()
			proc.wait()
		raise


def _stop(proc: subprocess.Popen) -> None:
	"""Stop the whole step, even if its original process already exited."""
	if WINDOWS:
		close = getattr(proc, "_close_job", None)
		if close is not None:
			proc._close_job = None
			close()
		elif proc.poll() is None:
			proc.terminate()
		proc.wait()
		return
	for sig in (signal.SIGTERM, signal.SIGKILL):
		try:
			os.killpg(proc.pid, sig)
		except (ProcessLookupError, PermissionError):
			break
		try:
			proc.wait(5)
		except subprocess.TimeoutExpired:
			continue
		# The leader is gone; give the rest of the group a moment, then
		# make sure nothing in it survives.
		time.sleep(0.2)


def run_test(name: str, steps: list[dict], godot: str, port: int, log_path: Path,
		timeout: float) -> tuple[bool, float, str]:
	"""Runs one attempt. Returns (passed, seconds, short reason)."""
	t0 = time.monotonic()
	deadline = t0 + timeout
	tmp = Path(tempfile.mkdtemp(prefix="moba-%s-" % name))
	env = dict(os.environ, XDG_DATA_HOME=str(tmp / "userdata"), XDG_CONFIG_HOME=str(tmp / "config"))
	if WINDOWS:
		env["APPDATA"] = str(tmp / "appdata")  # where user:// lives on Windows
	background: list[subprocess.Popen] = []
	checked: list[tuple[subprocess.Popen, str]] = []  # "par" steps
	started: list[subprocess.Popen] = []
	reason = ""
	ok = True
	with open(log_path, "w", encoding="utf-8") as log:
		def start(step: dict, idx: int) -> tuple[subprocess.Popen, Path]:
			args = [a.replace("{port}", str(port)).replace("{tmp}", str(tmp)) for a in step["args"]]
			if "python" in step:
				cmd = [sys.executable, str(ROOT / step["python"]), *args]
			else:
				cmd = [godot, "--headless", "--path", str(ROOT)]
				if name in FIXED_FPS:
					cmd += ["--fixed-fps", str(FIXED_FPS[name])]
				cmd.append(step["scene"])
				if args:
					cmd += ["--", *args]
			out = tmp / ("step%d.log" % idx)
			log.write("$ %s\n" % " ".join(cmd))
			log.flush()
			with open(out, "w", encoding="utf-8") as f:
				if WINDOWS:
					p = _windows_step(cmd, cwd=ROOT, env=env, stdout=f, stderr=subprocess.STDOUT)
				else:
					p = subprocess.Popen(cmd, cwd=ROOT, env=env, stdout=f, stderr=subprocess.STDOUT,
						start_new_session=True)
			started.append(p)
			return p, out

		outs: list[tuple[str, Path]] = []
		try:
			for idx, step in enumerate(steps):
				if step["kind"] == "wait":
					server_out = outs[0][1]
					while not re.search(step["pattern"], server_out.read_text(encoding="utf-8", errors="replace")):
						if background and background[0].poll() is not None:
							if re.search(step["pattern"], server_out.read_text(encoding="utf-8", errors="replace")):
								break
							ok, reason = False, "server exited with %s before %r" % (
								background[0].returncode, step["pattern"])
							break
						if time.monotonic() > deadline:
							ok, reason = False, "timed out waiting for %r" % step["pattern"]
							break
						time.sleep(0.5)
					if not ok:
						break
					continue
				proc, out = start(step, idx)
				outs.append((step["scene"], out))
				if step["kind"] in ("server", "bg"):
					background.append(proc)
				elif step["kind"] == "par":
					checked.append((proc, step["scene"]))
				if step["kind"] == "server":
					while not LISTEN_RE.search(out.read_text(encoding="utf-8", errors="replace")):
						if proc.poll() is not None:
							if LISTEN_RE.search(out.read_text(encoding="utf-8", errors="replace")):
								break
							ok, reason = False, "server exited with %s before listening" % proc.returncode
							break
						if time.monotonic() > deadline:
							ok, reason = False, "server never started listening"
							break
						time.sleep(0.2)
					if not ok:
						break
				elif step["kind"] == "run":
					try:
						code = proc.wait(max(1.0, deadline - time.monotonic()))
					except subprocess.TimeoutExpired:
						_stop(proc)
						ok, reason = False, "timed out after %d s (%s)" % (timeout, step["scene"])
						break
					if code != 0:
						ok, reason = False, "exit code %d (%s)" % (code, step["scene"])
						break
			for proc, scene in checked if ok else []:
				try:
					code = proc.wait(max(1.0, deadline - time.monotonic()))
				except subprocess.TimeoutExpired:
					ok, reason = False, "timed out after %d s (%s)" % (timeout, scene)
					break
				if code != 0:
					ok, reason = False, "exit code %d (%s)" % (code, scene)
					break
		finally:
			for p in started:
				_stop(p)
			for scene, out in outs:
				log.write("\n===== %s =====\n" % scene)
				log.write(out.read_text(encoding="utf-8", errors="replace"))
			shutil.rmtree(tmp, ignore_errors=True)
		elapsed = time.monotonic() - t0
		log.write("\n===== %s in %.1f s%s =====\n" % ("PASS" if ok else "FAIL", elapsed,
			"" if ok else ": " + reason))
	return ok, elapsed, reason


def fail_lines(log_path: Path, limit: int = 15) -> str:
	text = log_path.read_text(encoding="utf-8", errors="replace").splitlines()
	hits = [l for l in text if l.startswith("FAIL") or "SCRIPT ERROR" in l or "ERROR:" in l]
	return "\n".join((hits or text)[-limit:])


def main() -> int:
	ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
	ap.add_argument("--godot", default=os.environ.get("GODOT", "godot"))
	ap.add_argument("--shard", default="1/1", help="K/N: run the K-th of N groups")
	ap.add_argument("--jobs", type=int, default=max(1, (os.cpu_count() or 2) - 1))
	ap.add_argument("--only", nargs="*", help="run just these tests")
	ap.add_argument("--timeout", type=float, default=300, help="seconds per attempt")
	ap.add_argument("--retries", type=int, default=1)
	ap.add_argument("--logs", default="test-logs")
	ap.add_argument("--port-base", type=int, default=9100)
	ap.add_argument("--list", action="store_true", help="print the tests and exit")
	ap.add_argument("--write-times", action="store_true", help="save run times to test_times.json")
	ap.add_argument("--results", help="write a JSON summary here")
	a = ap.parse_args()

	tests = all_tests()
	names = sorted(tests)
	if a.only:
		missing = [n for n in a.only if n not in tests]
		if missing:
			print("Unknown test(s): %s" % ", ".join(missing))
			return 2
		names = a.only
	k, n = (int(x) for x in a.shard.split("/"))
	times = load_times()
	names = shard(names, k, n, times) if n > 1 else names
	if a.list:
		for name in names:
			print("%-40s %6.0f s" % (name, times.get(name, 30.0)))
		print("%d tests, about %.0f s" % (len(names), sum(times.get(x, 30.0) for x in names)))
		return 0

	logs = Path(a.logs)
	logs.mkdir(parents=True, exist_ok=True)
	ports = PortPool(a.port_base + (k - 1) * 1000)
	results: dict[str, dict] = {}
	print_lock = threading.Lock()

	def go(name: str) -> None:
		attempts = []
		for attempt in range(1 + a.retries):
			log_path = logs / ("%s%s.log" % (name, "" if attempt == 0 else ".retry%d" % attempt))
			ok, secs, why = run_test(name, tests[name], a.godot, ports.take(), log_path,
				max(TIMEOUTS.get(name, a.timeout), 2.5 * times.get(name, 0.0)))
			attempts.append({"ok": ok, "seconds": round(secs, 1), "reason": why, "log": str(log_path)})
			with print_lock:
				print("%s %-40s %6.1f s%s" % ("PASS" if ok else ("FAIL" if attempt == a.retries else "RETRY"),
					name, secs, "" if ok else "  " + why), flush=True)
			if ok:
				break
		results[name] = {"ok": attempts[-1]["ok"], "flaky": len(attempts) > 1 and attempts[-1]["ok"],
			"attempts": attempts}

	t0 = time.monotonic()
	if k == 1:
		print_skips()
	print("Running %d tests, %d at a time (shard %s)" % (len(names), a.jobs, a.shard), flush=True)
	# Longest first, so a slow test doesn't start last.
	order = sorted(names, key=lambda x: -times.get(x, 30.0))
	with ThreadPoolExecutor(a.jobs) as pool:
		list(pool.map(go, order))
	wall = time.monotonic() - t0

	failed = sorted(x for x in results if not results[x]["ok"])
	flaky = sorted(x for x in results if results[x]["flaky"])
	gh = os.environ.get("GITHUB_ACTIONS") == "true"
	for name in failed:
		log_path = Path(results[name]["attempts"][-1]["log"])
		detail = fail_lines(log_path)
		if gh:
			print("::error title=%s failed::%s" % (name, detail.replace("%", "%25").replace("\n", "%0A")))
		else:
			print("\n--- %s ---\n%s" % (name, detail))
	for name in flaky:
		if gh:
			print("::warning title=%s is flaky::Failed once, passed on the retry (%s)"
				% (name, results[name]["attempts"][0]["reason"]))
	print("\n%d passed, %d failed, %d flaky (passed on retry) in %.0f s"
		% (len(results) - len(failed), len(failed), len(flaky), wall))

	summary = os.environ.get("GITHUB_STEP_SUMMARY")
	if summary:
		with open(summary, "a", encoding="utf-8") as f:
			f.write("### Tests, shard %s: %d passed, %d failed, %d flaky (%.0f s)\n\n"
				% (a.shard, len(results) - len(failed), len(failed), len(flaky), wall))
			for name in failed:
				f.write("- ❌ **%s**: %s\n" % (name, results[name]["attempts"][-1]["reason"]))
			for name in flaky:
				f.write("- ⚠️ %s passed on the retry (%s)\n" % (name, results[name]["attempts"][0]["reason"]))
	if a.results:
		Path(a.results).write_text(json.dumps(results, indent=1, sort_keys=True))
	if a.write_times:
		merged = dict(times)
		for name, r in results.items():
			merged[name] = r["attempts"][0]["seconds"]
		TIMES_FILE.write_text(json.dumps(dict(sorted(merged.items())), indent=1) + "\n")
	return 1 if failed else 0


if __name__ == "__main__":
	sys.exit(main())
