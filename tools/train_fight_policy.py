"""Train a small imitation policy from complete decision logs.

Install numpy and zstandard, then run --fixture-check to verify the pipeline.
Production example: python tools/train_fight_policy.py /path/to/logs --out data
For legacy sim logs pass their paired bot_sim_batch --out file with --sim-json.
"""
import argparse
import ast
from datetime import datetime, timezone
import hashlib
import json
from pathlib import Path
import re
import subprocess
import sys

from bot_sim_batch import decision_log_stem
from decision_log_dump import chunk_rows, records

try:
    import numpy as np
    import zstandard
except ImportError as error:
    sys.exit(f"{error}. Install with: python -m pip install numpy zstandard")

ROOT = Path(__file__).resolve().parents[1]
CLASSES = ["fight", "farm", "push", "hold", "retreat", "recall", "objective"]
SEED = 674
DECOMPRESS = zstandard.ZstdDecompressor().decompress


def feature_names():
    source = (ROOT / "core/decision_log.gd").read_text(encoding="utf8")
    return ast.literal_eval(re.search(r"const FEATURE_NAMES := (\[.*?\])", source, re.S)[1])


def replay_result(path):
    if not path.exists():
        return None
    leaver = False
    with path.open("rb") as stream:
        values = records(stream)
        if next(values, None) != "RRREPLAY" or next(values, None) != 2:
            raise ValueError(f"{path}: unsupported replay")
        next(values)  # replay header
        for chunk in values:
            for _, method, args in chunk_rows(chunk, DECOMPRESS, path):
                if method == "_roster":
                    for row in args[0].get("diff", []):
                        # The server clears the seated player's name on bot takeover.
                        leaver |= any(field == 14 and not value for field, value in zip(row[1::2], row[2::2]))
                elif method == "_match_over":
                    return dict(winner=args[0], seconds=args[3], leaver=leaver)
    return None


def load_match(path, names, args, sim_results):
    parts = []
    result = None
    with path.open("rb") as stream:
        values = records(stream)
        if next(values, None) != "RRDLOG" or next(values, None) != 1:
            raise ValueError(f"{path}: unsupported decision log format")
        header = next(values, {})
        if header.get("format") != 1 or header.get("feature_names") != names:
            raise ValueError(f"{path}: incompatible format or feature_names; cannot mix schemas")
        for chunk in values:
            if result is not None:
                raise ValueError(f"{path}: data after result footer")
            if "result" in chunk:
                result = chunk["result"]
                continue
            vectors, labels, bots, teams, inferred = [], [], [], [], []
            for row in chunk_rows(chunk, DECOMPRESS, path):
                _, team, _, bot, _, vector, label = row[:7]
                if (len(vector) != len(names) or len(row) != 7 + int(bot)
                        or label not in range(7) or bot and row[7] not in range(7)):
                    raise ValueError(f"{path}: invalid decision row")
                if (args.bots_only and not bot) or (args.humans_only and bot):
                    continue
                vectors.append(vector)
                teams.append(team)
                labels.append(label)
                bots.append(bot)
                inferred.append(row[7] if bot else -1)
            if labels:
                parts.append((np.asarray(vectors, dtype=np.float32), np.asarray(labels, dtype=np.int8),
                              np.asarray(bots, dtype=bool), np.asarray(teams, dtype=np.int8),
                              np.asarray(inferred, dtype=np.int8)))
    if result is None:
        result = sim_results.get(path.stem) or replay_result(path.with_suffix(".rrep"))
    if result is None:
        print(f"Skipping {path}: no verified match result", file=sys.stderr)
        return None
    if result["seconds"] < 600 or result["leaver"] or not parts:
        return None
    x, labels, bot, teams, inferred = (np.concatenate(items) for items in zip(*parts))
    if not np.isfinite(x).all():
        raise ValueError(f"{path}: non-finite feature")
    weights = np.where(bot, 1, 3) * np.where(teams == result["winner"], 2, 1)
    return x, labels, weights.astype(np.float32), bot, inferred


def forward(x, params):
    activations = [x]
    for i in (0, 2):
        activations.append(np.maximum(0, activations[-1] @ params[i] + params[i + 1]))
    logits = activations[-1] @ params[4] + params[5]
    probs = np.exp(logits - logits.max(axis=1, keepdims=True))
    return activations, probs / probs.sum(axis=1, keepdims=True)


def optimize(train, test, epochs, rng):
    x, y, weight = train[:3]
    tx, ty, tw = test[:3]
    params = []
    for fan_in, fan_out in zip((x.shape[1], 64, 32), (64, 32, 7)):
        params.extend([(rng.standard_normal((fan_in, fan_out)) * (2 / fan_in)**0.5).astype("f"),
                       np.zeros(fan_out, dtype="f")])
    first = [np.zeros_like(p) for p in params]
    second = [np.zeros_like(p) for p in params]
    step, best_loss, stale = 0, np.inf, 0
    best = None
    for _ in range(epochs):
        order = rng.permutation(len(y))
        for offset in range(0, len(y), 256):
            batch = order[offset:offset + 256]
            acts, grad = forward(x[batch], params)
            grad[np.arange(len(batch)), y[batch]] -= 1
            grad *= (weight[batch] / weight[batch].sum())[:, None]
            grads = [None] * 6
            for layer in (2, 1, 0):
                grads[2*layer] = acts[layer].T @ grad
                grads[2*layer+1] = grad.sum(axis=0)
                if layer:
                    grad = (grad @ params[2*layer].T) * (acts[layer] > 0)
            step += 1
            for i, g in enumerate(grads):
                first[i] = .9 * first[i] + .1 * g
                second[i] = .999 * second[i] + .001 * g*g
                params[i] -= .001 * (first[i] / (1-.9**step)) / (np.sqrt(second[i] / (1-.999**step)) + 1e-8)
        _, p = forward(tx, params)
        loss = np.average(-np.log(np.maximum(p[np.arange(len(ty)), ty], 1e-30)), weights=tw)
        if loss < best_loss:
            best_loss, stale, best = loss, 0, [v.copy() for v in params]
        else:
            stale += 1
            if stale >= 5:
                break
    return best


def report(test, pred, split):
    _, y, _, bots, inferred = test
    matrix = np.zeros((7, 7), dtype=int)
    np.add.at(matrix, (y, pred), 1)
    def ratio(a, b):
        return f"{a/b:.3f}" if b else "n/a"
    lines = ["# Fight policy training report", "", f"{split[0]} training matches, {split[1]} test matches.",
             "", "| Class | Precision | Recall |", "|---|---:|---:|"]
    for i, name in enumerate(CLASSES):
        lines.append(f"| {name} | {ratio(matrix[i,i], matrix[:,i].sum())} | {ratio(matrix[i,i], matrix[i].sum())} |")
    lines += ["", "Confusion matrix (actual rows, predicted columns)", "",
              "| Actual | " + " | ".join(CLASSES) + " |", "|" + "---|" * 8]
    for name, row in zip(CLASSES, matrix):
        lines.append("| " + " | ".join([name, *map(str, row)]) + " |")
    for name, mask in (("Human", ~bots), ("Bot", bots)):
        lines.append(f"\n{name} accuracy: {ratio((pred[mask] == y[mask]).sum(), mask.sum())} ({mask.sum()} test rows).")
    lines.append(f"\nBot label agreement with inferred choice: {ratio((inferred[bots] == y[bots]).sum(), bots.sum())} ({bots.sum()} test rows).")
    return "\n".join(lines) + "\n"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("logs", type=Path, nargs="*")
    parser.add_argument("--sim-json", type=Path, help="paired legacy batch results")
    parser.add_argument("--out", type=Path)
    parser.add_argument("--fixture-check", action="store_true")
    parser.add_argument("--min-matches", type=int, default=30)
    parser.add_argument("--epochs", type=int, default=60)
    group = parser.add_mutually_exclusive_group()
    group.add_argument("--bots-only", action="store_true")
    group.add_argument("--humans-only", action="store_true")
    args = parser.parse_args()
    if args.fixture_check:
        args.logs = [ROOT / "tests/fixtures/fight_policy"]
        args.min_matches, args.epochs = 2, 2
    if not args.logs or args.min_matches < 2 or args.epochs < 1:
        parser.error("supply logs, --min-matches >= 2 and --epochs >= 1")
    out = args.out or (ROOT / "test-logs/fight-policy" if args.fixture_check else ROOT / "data")
    names = feature_names()
    sim_results = {}
    if args.sim_json:
        for game in json.loads(args.sim_json.read_text())["sims"]:
            if "error" not in game:
                stem = decision_log_stem(game["roster_seed"], game["swapped"], game.get("rotate"))
                sim_results[stem] = dict(winner=game["winner"], seconds=game["game_minutes"]*60, leaver=False)
    paths = sorted({p.resolve() for arg in args.logs for p in (arg.glob("*.dlog") if arg.is_dir() else [arg])})
    games, seen = [], set()
    for path in paths:
        with path.open("rb") as stream:
            digest = hashlib.file_digest(stream, "sha256").digest()
        if digest in seen:
            continue
        seen.add(digest)
        game = load_match(path, names, args, sim_results)
        if game is not None:
            games.append(game)
    if len(games) < args.min_matches:
        raise ValueError(f"only {len(games)} eligible matches; need {args.min_matches}")
    rng = np.random.default_rng(SEED)
    order = rng.permutation(len(games))
    ntest = max(1, round(len(order)*.2))
    def combine(ids):
        return [np.concatenate(values) for values in zip(*(games[i] for i in ids))]
    train, test = combine(order[ntest:]), combine(order[:ntest])
    mean, std = train[0].mean(axis=0, dtype=np.float64), train[0].std(axis=0, dtype=np.float64)
    std[std < 1e-6] = 1
    for dataset in (train, test):
        dataset[0] = ((dataset[0]-mean)/std).astype("f")
    best = optimize(train, test, args.epochs, rng)
    pred = forward(test[0], best)[1].argmax(axis=1)
    bots = sum(int(g[3].sum()) for g in games)
    model = dict(format=1, feature_names=names, mean=mean.tolist(), std=std.tolist(),
                 layers=[dict(w=best[i].tolist(), b=best[i+1].tolist()) for i in (0, 2, 4)],
                 classes=CLASSES, trained_at=datetime.now(timezone.utc).isoformat(),
                 rows=dict(bot=bots, human=sum(len(g[1]) for g in games)-bots), matches=len(games),
                 test_accuracy=float((pred == test[1]).mean()),
                 git_commit=subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip())
    if args.fixture_check:
        if [len(layer["b"]) for layer in model["layers"]] != [64, 32, 7]:
            raise ValueError("fixture produced incorrect model dimensions")
        if not np.isclose(forward(test[0][:1], best)[1].sum(), 1):
            raise ValueError("fixture probabilities did not sum to one")
    payload = json.dumps(model, allow_nan=False)
    out.mkdir(parents=True, exist_ok=True)
    (out/"train_report.md").write_text(report(test, pred, (len(games)-ntest, ntest)), encoding="utf8")
    (out/"bot_fight_policy.json").write_text(payload, encoding="utf8")
    print(f"Wrote {out} from {len(games)} matches")


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, KeyError) as error:
        sys.exit(str(error))
