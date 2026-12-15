"""Run with python -m unittest discover -s tools -p test_draft_refresh.py."""
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

import draft_refresh as refresh
import learned_ab

FIXTURE = refresh.ROOT / "tests/fixtures/draft_refresh.json"
TEAMS = [["parsec", "hush", "orrery", "kite", "ion"],
         ["mirage", "beepis", "glass", "sable", "comet"]]
SINCE = "2026-12-13"


def fixture():
    for i in range(24):
        teams = [t.copy() for t in TEAMS]
        if i >= 16:
            teams[0][1], teams[1][1] = teams[1][1], teams[0][1]
        yield dict(rosters=teams, winner=int(i >= 16), roster_seed=i, date=SINCE)
    yield dict(rosters=[t[::-1] for t in TEAMS], winner=0, seed=0, date=SINCE)
    yield dict(rosters=TEAMS, winner=1, seed=26, date="2026-12-12T23:59:59Z")
    yield dict(rosters=TEAMS, winner=-1, seed=27)
    yield dict(rosters=TEAMS, winner=0, seed=28, error="timeout")
    yield dict(rosters=[t[:3] for t in TEAMS], winner=1, seed=29)
    yield dict(rosters=TEAMS + [TEAMS[0]], winner=1, seed=30)


class RefreshTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.out = self.root / "review"

    def test_reference_policy_and_report(self):
        src = self.root / "batch.json"
        games = list(fixture())
        src.write_text(json.dumps(dict(sims=games)), encoding="utf-8")
        # Use an empty prior to keep the Godot fixture independent of live weights.
        baseline = self.root / "prior"
        baseline.mkdir()
        (baseline / refresh.WEIGHTS).write_text('{"strength":{}}')
        with patch.object(refresh, "DATA", baseline):
            policy = refresh.refresh([src], self.out, SINCE)
            self.assertEqual(policy["games"], 24)
            self.assertEqual(policy, json.loads(FIXTURE.read_text()))
            self.assertAlmostEqual(policy["strength"]["parsec"], 0.1429)
            before = [p.read_bytes() for p in sorted(self.out.iterdir())]
            src.write_text(json.dumps(dict(sims=games[::-1])), encoding="utf-8")
            refresh.refresh([src], self.out, SINCE)
            self.assertEqual(before, [p.read_bytes() for p in sorted(self.out.iterdir())])
        report = (self.out / "draft_report.md").read_text(encoding="utf-8")
        for text in ("duplicate: 1", "stale: 1", "Games used: 24", "parsec", "| 24 |"):
            self.assertIn(text, report)

    def test_mixed_inputs_and_side_commit_dedupe(self):
        game = dict(rosters=TEAMS, winner=0)
        common = dict(game=game, seed=1, side=0, commit="current", date=SINCE)
        (self.root / "games.jsonl").write_text("\n".join(map(json.dumps, [
            common, dict(common, side=1), dict(common, commit="other"),
            dict(draft_teams=TEAMS, swapped=True, draft_winner=1, sim=game, date=SINCE),
        ])) + '\n{"incomplete":')
        (self.root / "ab.json").write_text(json.dumps(dict(
            games=learned_ab.draft_games([common, dict(common, seed=2)]), date=SINCE, commit="current")))
        (self.root / "relay.json").write_text(json.dumps(dict(
            results=[dict(game, roster_seed=1), dict(game, roster_seed=3)], commit="current", date=SINCE)))
        (self.root / "20261212-old.json").write_text(json.dumps(dict(games=[game])))
        policy = refresh.refresh([self.root], self.out, SINCE)
        self.assertEqual(policy["games"], 6)
        prior = json.loads((refresh.DATA / refresh.WEIGHTS).read_text())
        self.assertEqual(policy["strength"].get("parsec", 0), prior["strength"].get("parsec", 0))
        policy = refresh.refresh([self.root], self.out, SINCE, minimum=6)
        self.assertAlmostEqual(policy["strength"]["parsec"], 0.2)
        self.assertEqual(policy["batches"], 1)

    def test_commit_boundary_and_aliases(self):
        src = self.root / "batch.json"
        src.write_text(json.dumps([dict(rosters=TEAMS, winner=0, commit=c)
                                   for c in ("older", "current", "short", "newer")]))
        commits = {"older": ("a", 1), "current": ("b", 2), "short": ("b", 2), "newer": ("c", 3)}
        with patch.object(refresh, "revision", side_effect=commits.get):
            self.assertEqual(refresh.refresh([src], self.out, "current")["games"], 2)

    def test_dates_and_summary_only_ab(self):
        game = dict(rosters=TEAMS, winner=0)
        (self.root / "ab.json").write_text(json.dumps(dict(trials=[dict(games=42)])))
        (self.root / "20261212-batch.json").write_text(json.dumps(dict(
            games=[game, dict(game, finished_at="2026-12-12T20:00:00-04:00")])))
        (self.root / "batch.json").write_text(json.dumps(dict(
            generated_at_utc=SINCE, games=[dict(game, seed=3, date="2026-12-11")])))
        policy = refresh.refresh([self.root], self.out, SINCE)
        self.assertEqual(policy["games"], 1)
        report = (self.out / "draft_report.md").read_text(encoding="utf-8")
        self.assertIn("stale: 2", report)
        self.assertIn("legacy AB summaries without game rows: 1", report)

    def test_rejects_project_data(self):
        with self.assertRaises(ValueError):
            refresh.refresh([self.root], refresh.DATA / "forbidden", SINCE)


if __name__ == "__main__":
    unittest.main()
