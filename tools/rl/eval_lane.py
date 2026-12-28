"""Paired exported-actor evaluation using the headless P3-B lane bridge."""
import argparse
import hashlib
import itertools
import json
import math
from pathlib import Path
from statistics import fmean

import numpy as np

from lane_env import ROOT, LaneBridge, exit_with, probabilities

ROSTER = tuple(json.loads(Path(__file__).with_name("lane_roster.json").read_text(encoding="utf8")))
PAIRS = tuple(f"{blue},{red}" for blue, red in itertools.product(ROSTER, repeat=2))
# Every pair would take days with a full roster. A ring still gives each Voyager both
# roles and both sides, against the next one and the one before it.
EVAL_PAIRS = PAIRS if len(ROSTER) <= 8 else tuple(f"{v},{ROSTER[(i + 1) % len(ROSTER)]}" for i, v in enumerate(ROSTER))
TARGET = 8.5
FARM_ACTIONS = ("last_hit", "Q", "W", "E", "R", "spell_hit")
METRICS = {
    "cs_per_min": "CS/min",
    "cs": "CS", "gold": "Gold", "xp": "XP", "kills": "Kills",
    "deaths": "Deaths", "tower_damage": "Enemy outer tower HP removed",
}


def load_actor(raw):
    actor = json.loads(raw)
    if actor.get("format") != 2 or len(actor["layers"]) != 3:
        raise ValueError("Expected a format 2 exported lane actor")
    n = len(actor["obs_names"])
    for key in ("mean", "std"):
        actor[key] = np.asarray(actor[key], dtype=float)
        if actor[key].shape != (n,) or not np.isfinite(actor[key]).all():
            raise ValueError(f"Invalid normalization {key}")
    if np.any(actor["std"] <= 0):
        raise ValueError("Nonpositive normalization scale")
    for index, layer in enumerate(actor["layers"]):
        width = len(layer["b"]) if index < 2 else len(actor["actions"])
        for key, shape in (("w", (n, width)), ("b", (width,))):
            layer[key] = np.asarray(layer[key], dtype=float)
            if not width or layer[key].shape != shape or not np.isfinite(layer[key]).all():
                raise ValueError(f"Invalid actor layer {key}, expected {shape}")
        n = width
    return actor


def play(bridge, actor, seed, seat, opponent, minutes):
    reply = bridge.begin(seed, 1 - seat if opponent == "rule" else -1)
    if any(reply[k] != actor[k] for k in ("obs_names", "actions")):
        raise ValueError("Exported policy schema does not match the lane scene")
    obs = reply["obs"]
    # Keep the focal random stream fixed across sides and opponents.
    rngs = [np.random.default_rng([seed, role]) for role in range(2)]
    counts = [0] * len(actor["actions"])
    for _ in range(math.ceil(minutes * 300) + 2):
        orders = [[0], [0]]
        for role in range(2 if opponent == "self" else 1):
            team = seat ^ role
            p = probabilities(actor, obs[team]["obs"])
            choice = int(rngs[role].choice(len(p), p=p))
            orders[team][0] = choice
            if role == 0:
                counts[choice] += 1
        obs, _, done, _, info = bridge.step(orders, order_ij=True)
        if all(done):
            result = info[seat]
            if result["seed"] != seed or result["reason"] not in ("time", "tower", "deaths"):
                raise RuntimeError("Unexpected terminal response")
            return dict(seed=seed, side=("blue", "red")[seat], opponent=opponent,
                        seconds=result["seconds"], reason=result["reason"],
                        policy=result["teams"][seat], rival=result["teams"][1 - seat],
                        action_counts=dict(zip(actor["actions"], counts)))
    raise RuntimeError("Missing terminal response")


def wilson(wins, n):
    z = 1.959963984540054
    p = wins / n
    center = (wins + z*z/2) / (n + z*z)
    radius = z * math.sqrt(n*p*(1-p) + z*z/4) / (n + z*z)
    return [max(0., center - radius), min(1., center + radius)]


def no_effect(rows):
    return {a: sum(g["policy"].get("no_effect", {}).get(a, 0) for g in rows)
            for a in FARM_ACTIONS}


def farming(rows):
    minutes = sum(g["seconds"] for g in rows) / 60
    full = [g for g in rows if g["seconds"] + 1e-6 >= 600]
    ceiling = fmean(g["policy"]["enemy_minions_10m"] for g in full) if full else None
    return dict(games=len(rows), minutes=minutes, target=TARGET,
                policy=sum(g["policy"]["cs"] for g in rows) / minutes,
                rival=sum(g["rival"]["cs"] for g in rows) / minutes,
                full_games=len(full), enemy_minions_10m=ceiling,
                target_share=TARGET * 10 / ceiling if ceiling else None,
                no_effect=no_effect(rows))


def rule_farming(games):
    rows = [g for g in games if g["opponent"] == "rule"]
    by_voyager = {}
    for g in rows:
        by_voyager.setdefault(g[g["side"]], []).append(g)
    return {name: farming(group) for name, group in [("Overall", rows), *sorted(by_voyager.items())]
            if group}


def summarize(rows):
    # One matchup, opponent and seat per stratum, one observation per seed.
    result = {}
    if not rows:
        return result
    for key in METRICS:
        if key == "cs_per_min":
            # Compare leads within each paired game but pool time for both rates.
            rates = farming(rows)
            own = [g["policy"]["cs"] * 60 / g["seconds"] for g in rows]
            other = [g["rival"]["cs"] * 60 / g["seconds"] for g in rows]
            policy, rival = rates["policy"], rates["rival"]
        else:
            own = [g["policy"][key] for g in rows]
            other = [g["rival"][key] for g in rows]
            policy, rival = fmean(own), fmean(other)
        diffs = [a - b for a, b in zip(own, other)]
        wins = sum(d < 0 if key == "deaths" else d > 0 for d in diffs)
        result[key] = dict(games=len(rows), policy=policy, rival=rival,
                           diff=policy - rival, leads=wins, ties=diffs.count(0),
                           lead_rate=wins / len(rows), wilson95=wilson(wins, len(rows)))
    return result


def evaluate(args):
    raw = args.policy.read_bytes()
    actor = load_actor(raw)
    games, groups = [], []
    for matchup in args.pairs:
        blue, red = matchup.split(",")
        bridge = LaneBridge(args.godot, args.port, matchup, args.minutes)
        try:
            opponents = ("rule", "self") if blue == red else ("rule",)
            for opponent, seat in itertools.product(opponents, range(2)):
                rows = []
                for seed in range(args.seed, args.seed + args.seeds):
                    row = play(bridge, actor, seed, seat, opponent, args.minutes)
                    row.update(blue=blue, red=red)
                    rows.append(row)
                games.extend(rows)
                reached = [g for g in rows if g["seconds"] + 1e-6 >= args.minutes * 60]
                groups.append(dict(blue=blue, red=red, side=rows[0]["side"], opponent=opponent,
                                   games=len(rows), reached=len(reached),
                                   horizon=summarize(reached), terminal=summarize(rows),
                                   no_effect=no_effect(rows),
                                   action_counts={a: sum(g["action_counts"][a] for g in rows)
                                                  for a in actor["actions"]}))
        finally:
            bridge.close()
    return dict(policy_sha256=hashlib.sha256(raw).hexdigest(), minutes=args.minutes,
                first_seed=args.seed, seeds=args.seeds, actions=list(actor["actions"]),
                groups=groups, games=games, rule_farming=rule_farming(games))


def markdown(report):
    lines = ["# Lane policy evaluation", "", f"Actor SHA-256 `{report['policy_sha256']}`", "",
             f"Seeds {report['first_seed']} through {report['first_seed'] + report['seeds'] - 1}. "
             "Each row uses one game per seed on the indicated side.",
             "Means and differences use policy minus rival. The 95% Wilson interval is for "
             "the strict lead rate (fewer deaths, more of everything else). Ties count as non-leads.",
             "Gold is earned, XP is cumulative. Tower damage includes minions.", ""]
    lines.extend([f"## Farming vs the rule bot (target {TARGET:g} CS/min)", "",
                  "Rates divide total CS by total minutes across both seats, including early endings. "
                  "The ceiling counts enemy minions that died in the first 10 minutes, only in games "
                  "that reached 10 minutes. Target share is 85 CS divided by that mean.", "",
                  "| Focal Voyager | Games | Policy CS/min | Rule CS/min | Policy minus target | 10-min games | Mean ceiling | Target share |",
                  "|---|---:|---:|---:|---:|---:|---:|---:|"])
    for name, row in report["rule_farming"].items():
        ceiling = f"{row['enemy_minions_10m']:.2f}" if row["full_games"] else "n/a"
        share = f"{row['target_share']:.1%}" if row["target_share"] is not None else "n/a"
        lines.append(f"| {name} | {row['games']} | {row['policy']:.2f} | {row['rival']:.2f} | "
                     f"{row['policy'] - TARGET:+.2f} | {row['full_games']} | {ceiling} | {share} |")
    lines.append("")
    for key, title in (("horizon", f"At {report['minutes']:g} minutes, completed games only"),
                       ("terminal", "At episode end, including early towers and deaths")):
        lines.extend([f"## {title}", "",
                      "| Blue / red | Policy side | Opponent | Metric | Games / scheduled | Policy | Rival | Diff | Leads | Rate [95% CI] |",
                      "|---|---|---|---|---:|---:|---:|---:|---:|---:|"])
        for group in report["groups"]:
            prefix = f"| {group['blue']} / {group['red']} | {group['side']} | {group['opponent']} |"
            if not group[key]:
                lines.append(f"{prefix} No finishers | 0 / {group['games']} | — | — | — | — | — |")
            for metric, r in group[key].items():
                lo, hi = r["wilson95"]
                lines.append(f"{prefix} {METRICS[metric]} | {r['games']} / {group['games']} | "
                             f"{r['policy']:.2f} | {r['rival']:.2f} | {r['diff']:+.2f} | "
                             f"{r['leads']}/{r['games']} | {r['lead_rate']:.1%} [{lo:.1%}, {hi:.1%}] |")
        lines.append("")
    actions = report.get("actions") or []
    if actions and any("action_counts" in group for group in report["groups"]):
        lines.extend(["## Policy action counts", "",
                      "| Blue / red | Policy side | Opponent | Steps | " + " | ".join(actions) + " |",
                      "|---|---|---|---:|" + "---:|" * len(actions)])
        for group in report["groups"]:
            counts = group.get("action_counts", {})
            total = sum(counts.get(a, 0) for a in actions)
            cells = [f"{counts.get(a, 0)} ({counts.get(a, 0) / total:.1%})" if total else "0 (0.0%)"
                     for a in actions]
            lines.append(f"| {group['blue']} / {group['red']} | {group['side']} | {group['opponent']} | "
                         f"{total} | " + " | ".join(cells) + " |")
        lines.append("")
    lines.extend(["## Policy choices with no effect", "",
                  "Counts include unavailable casts and missing targets. Waiting for a pending last hit counts as useful.", "",
                  "| Blue / red | Policy side | Opponent | " + " | ".join(FARM_ACTIONS) + " |",
                  "|---|---|---|" + "---:|" * len(FARM_ACTIONS)])
    for group in report["groups"]:
        cells = " | ".join(str(group["no_effect"][a]) for a in FARM_ACTIONS)
        lines.append(f"| {group['blue']} / {group['red']} | {group['side']} | {group['opponent']} | {cells} |")
    lines.append("")
    lines.extend(["## Game endings", "",
                  "| Blue / red | Policy side | Opponent | Seed | Seconds | Reason |",
                  "|---|---|---|---:|---:|---|"])
    for game in report["games"]:
        lines.append(f"| {game['blue']} / {game['red']} | {game['side']} | {game['opponent']} | "
                     f"{game['seed']} | {game['seconds']:.2f} | {game['reason']} |")
    return "\n".join(lines)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--policy", type=Path, default=ROOT / "data/bot_lane_policy.json")
    parser.add_argument("--out", type=Path, default=ROOT / ".rl-runs/eval")
    parser.add_argument("--godot", default="godot")
    parser.add_argument("--port", type=int, default=11008)
    parser.add_argument("--seed", type=int, default=1)
    parser.add_argument("--seeds", type=int, default=10)
    parser.add_argument("--minutes", type=float, default=10, help="Shorten only for smoke tests")
    parser.add_argument("--pairs", choices=PAIRS, nargs="+", default=EVAL_PAIRS, metavar="BLUE,RED",
                        help="Evaluate only these ordered roster pairs (default: each Voyager against the next one in the roster)")
    parser.add_argument("--parent-port", type=int, help="Stop when the job listening on this local port ends")
    args = parser.parse_args()
    args.pairs = list(dict.fromkeys(args.pairs))
    if not 0 < args.minutes <= 10 or args.seeds < 1 or args.seed < 0 or args.seed + args.seeds > 2**31:
        parser.error("Use 0 < minutes <= 10 and at least one nonnegative 31-bit seed")
    if args.parent_port:
        exit_with(args.parent_port)
    report = evaluate(args)
    data = json.dumps(report, indent=2, allow_nan=False)
    table = markdown(report)
    args.out.mkdir(parents=True, exist_ok=True)
    (args.out / "eval.md").write_text(table, encoding="utf8")
    # Last and in one step: run_training.py takes this file as proof that the part is finished.
    temp = args.out / "eval.json.tmp"
    temp.write_text(data + "\n", encoding="utf8")
    temp.replace(args.out / "eval.json")
    print(f"{len(report['games'])} games written to {args.out}")


if __name__ == "__main__":
    main()
