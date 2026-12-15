"""Refresh bot-only draft weights for review, never install them.

python tools/draft_refresh.py --since 2026-12-13 --inputs runs ../relay-mailbox/agents/data --out review

Times are UTC. Prefer game metadata over batch metadata. A known game commit
dates its balance revision even if the run was copied or played later. Legacy
undated runs use a YYYYMMDD filename prefix, then file modification time.
For old append-only logs without metadata, supply only post-patch runs.
"""
import argparse
from collections import Counter
from datetime import datetime, timezone
from functools import lru_cache
import json
from pathlib import Path
from tempfile import TemporaryDirectory
import re
import subprocess

import bot_sim_draft as draft

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "data"
WEIGHTS = "bot_draft_weights.json"
COMMITS = ("commit", "dev_sha", "base_commit", "git_commit", "sha", "commit_short")
DATES = ("finished_at", "ended_at", "timestamp", "date", "generated_at_utc",
         "built_utc", "created_at", "generated_at", "started_at", "time_utc")


def timestamp(value):
    if isinstance(value, (int, float)):
        return value
    dt = datetime.fromisoformat(value.replace("Z", "+00:00"))
    return (dt if dt.tzinfo else dt.replace(tzinfo=timezone.utc)).timestamp()


@lru_cache(None)
def revision(ref):
    """Canonicalize short SHAs so exports of the same game compare equal."""
    if ref and re.fullmatch(r"[a-fA-F0-9]{4,64}|HEAD(?:~[0-9]+)?", ref):
        result = subprocess.run(["git", "show", "-s", "--format=%H %ct", ref + "^{commit}"],
                                cwd=ROOT, capture_output=True, text=True)
        if result.returncode == 0:
            sha, seconds = result.stdout.strip().split()
            return sha, int(seconds)
    return ref, None


def cutoff(value):
    try:
        return timestamp(value)
    except ValueError:
        seconds = revision(value)[1]
        if seconds is None:
            raise ValueError(f"Unknown commit or ISO date: {value}")
        return seconds


def documents(path, counts):
    with path.open(encoding="utf-8-sig") as f:
        if path.suffix == ".jsonl":
            for line in f:
                if line.strip():
                    try:
                        yield json.loads(line)
                    except json.JSONDecodeError:
                        counts["malformed"] += 1
        else:
            yield json.load(f)


def records(value, parent=None):
    """Only descend through game containers, never through metric summaries."""
    if isinstance(value, list):
        for row in value:
            yield from records(row, parent)
    elif isinstance(value, dict):
        if value.get("error") or value.get("returncode", 0) != 0:
            return
        meta = dict(parent or {})
        for keys, name in ((COMMITS, "commit"), (DATES, "date"),
                           (("roster_seed", "seed", "sim_seed"), "seed"),
                           (("swapped", "swap_sides", "side"), "side")):
            for key in keys:
                if value.get(key) is not None:
                    meta[name] = value[key]
                    break
        if "draft_teams" in value:
            # bot_sim_draft runs named teams in side order. Its inner sim
            # always says swapped=false. Use the outer draft-relative result.
            sim = value.get("sim")
            if isinstance(sim, dict):
                if sim.get("error") or sim.get("winner", -1) not in (0, 1):
                    return
                meta.setdefault("seed", sim.get("roster_seed", -1))
            winner = value.get("draft_winner")
            if winner is None and isinstance(sim, dict):
                winner = 1 - sim["winner"] if meta.get("side") else sim["winner"]
            yield meta, value["draft_teams"], winner
        elif "winner" in value and ("rosters" in value or "roster" in value):
            yield meta, value.get("rosters", value.get("roster")), value["winner"]
        else:
            for key in ("game", "sim", "sims", "games", "results", "trials", "rows", "matches"):
                if isinstance(value.get(key), (list, dict)):
                    yield from records(value[key], meta)


def collect(inputs, since, pool):
    counts = Counter()
    state = draft.new_state(pool)
    seen = set()
    known = set(pool)
    paths = set()
    for source in inputs:
        if not source.exists():
            raise ValueError(f"Missing input: {source}")
        paths.update(source.rglob("*.json*") if source.is_dir() else [source])
    for path in sorted(paths):
        if path.suffix not in (".json", ".jsonl") or not path.is_file():
            continue
        fallback = path.stat().st_mtime
        prefix = re.match(r"\d{4}-?\d{2}-?\d{2}", path.name)
        if prefix:
            try:
                fallback = timestamp(prefix.group())
            except ValueError:
                pass
        try:
            for doc in documents(path, counts):
                if path.name == "ab.json" and isinstance(doc, dict) and "trials" in doc and "games" not in doc:
                    counts["legacy AB summaries without game rows"] += 1
                for meta, teams, winner in records(doc):
                    if (type(winner) is not int or winner not in (0, 1)
                            or not isinstance(teams, list) or len(teams) != 2
                            or not all(isinstance(t, list) and len(t) == 5 for t in teams)
                            or not all(isinstance(v, str) and v in known for t in teams for v in t)):
                        counts["invalid or undecided"] += 1
                        continue
                    commit, when = revision(str(meta.get("commit", "")))
                    try:
                        played = timestamp(meta.get("date", fallback))
                    except (TypeError, ValueError, AttributeError):
                        counts["malformed"] += 1
                        continue
                    if (when is not None and when < since) or (
                            ("date" in meta or when is None) and played < since):
                        counts["stale"] += 1
                        continue
                    side = meta.get("side", False)
                    if side in (False, True, "0", "1"):
                        side = int(side)
                    key = (tuple(tuple(sorted(t)) for t in teams), str(meta.get("seed", -1)),
                           str(side), commit)
                    if key in seen:
                        counts["duplicate"] += 1
                        continue
                    if when is None and "date" not in meta:
                        counts["used with filename date" if prefix else "used with file modification time"] += 1
                    seen.add(key)
                    draft.add_result(state, teams, winner)
        except (UnicodeDecodeError, json.JSONDecodeError):
            counts["malformed"] += 1
    state["batches"] = int(bool(seen))
    draft.update(state)
    return state, counts


def report(state, policy, old, minimum, counts, since):
    lines = ["# Bot draft refresh", "", f"Games used: {policy['games']} (since {since}, inclusive).",
             f"Minimum games per Voyager: {minimum}.", "",
             "Undated legacy games use the filename date or file modification time.",
             "Check source dates before approving a refresh.", ""]
    lines.extend(f"- {key}: {counts[key]}" for key in sorted(counts))
    totals = state["totals"]
    changes, held = [], []
    for name in state["pool"]:
        games = totals["solo"].get(name, (0, 0))[1]
        before, after = old.get(name, 0), policy["strength"].get(name, 0)
        if games < minimum:
            held.append(f"- {name} ({games} games, kept {before:+.4f})")
        elif before != after:
            changes.append((name, games, before, after))
    lines += ["", "## Largest strength moves", "", "| Voyager | Games | Old | New | Change |",
              "|---|---:|---:|---:|---:|"]
    for v, n, a, b in sorted(changes, key=lambda r: (-abs(r[3] - r[2]), r[0]))[:15]:
        lines.append(f"| {v} | {n} | {a:+.4f} | {b:+.4f} | {b-a:+.4f} |")
    for label, field, sample, join in (("Synergies", "synergy", "duo", " + "),
                                      ("Counters", "counter", "vs", " vs ")):
        lines += ["", "## " + label, "", "| Pair | Score | Games |", "|---|---:|---:|"]
        ranked = sorted(policy[field].items(), key=lambda r: (-r[1], r[0]))
        for pair, score in ranked[:15]:
            if score > 0:
                lines.append(f"| {pair.replace('|', join)} | {score:+.4f} | {totals[sample][pair][1]} |")
    lines += ["", "## Too few games", "", *(held or ["None."])]
    return "\n".join(lines) + "\n"


def refresh(inputs, out, since, minimum=20):
    if minimum < 1:
        raise ValueError("--min-games must be positive")
    for target in (out / WEIGHTS, out / "draft_report.md"):
        if target.resolve().is_relative_to(DATA.resolve()) or target.is_symlink():
            raise ValueError("Choose a separate output directory outside project data/")
    old = json.loads((DATA / WEIGHTS).read_text(encoding="utf-8"))["strength"]
    state, counts = collect(inputs, cutoff(since), draft.voyagers(ROOT))
    for name in state["pool"]:
        if state["totals"]["solo"].get(name, (0, 0))[1] < minimum:
            state["strength"][name] = old.get(name, 0.0)
    out.mkdir(parents=True, exist_ok=True)
    # Replace output files instead of following links to an installed policy.
    with TemporaryDirectory(dir=out) as tmp:
        staging = Path(tmp)
        draft.export_weights(state, staging / WEIGHTS)
        policy = json.loads((staging / WEIGHTS).read_text(encoding="utf-8"))
        doc = report(state, policy, old, minimum, counts, since)
        (staging / "draft_report.md").write_text(doc, encoding="utf-8")
        for name in (WEIGHTS, "draft_report.md"):
            (staging / name).replace(out / name)
    return policy


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--since", required=True)
    parser.add_argument("--inputs", type=Path, nargs="+", required=True)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--min-games", type=int, default=20)
    args = parser.parse_args()
    try:
        policy = refresh(args.inputs, args.out, args.since, args.min_games)
    except (ValueError, OSError) as exc:
        parser.error(str(exc))
    print(f"Used {policy['games']} games. Review {args.out / 'draft_report.md'} before shipping.")


if __name__ == "__main__":
    main()
