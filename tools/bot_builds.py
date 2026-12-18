"""Build bot-only paths and learn from side-swapped 5v5 games. Run from repo root.

python tools/bot_builds.py candidates --out scratch
Review scratch/bot_build_candidates.json before copying it to data/.
python tools/bot_builds.py learn --godot godot --jobs 2 --hours 1 --out scratch/run
Only the sim reads provisional weights. Never publish from the training loop.
"""
import argparse
from collections import defaultdict
from concurrent.futures import ThreadPoolExecutor, as_completed
from copy import copy
import hashlib
import json
from itertools import zip_longest
import math
from pathlib import Path
import re
import time

from bot_sim_batch import run_one, wilson

DATA = Path(__file__).resolve().parents[1] / "data"
CATALOG = "bot_build_candidates.json"
WEIGHTS = "bot_build_weights.json"


def write(path, text):
    if path.resolve().is_relative_to(DATA):
        raise ValueError("Choose an output directory outside data/")
    temp = path.with_suffix(path.suffix + ".tmp")
    temp.write_text(text, encoding="utf8")
    temp.replace(path)


def fields(path):
    # Only the final resource, not stats from its active ability.
    src = path.read_text(encoding="utf8").split("[resource]")[-1]
    return {k: v.strip('"') for k, v in re.findall(r"^(\w+) = (.+)$", src, re.M)}


def scaling(voyager):
    src = (DATA / f"{voyager}.tres").read_text(encoding="utf8")
    stats = set()
    for key, value in re.findall(r"^(\w+_ratio) = ([\d.]+)$", src, re.M):
        if not float(value) or key.startswith(("target_", "structure_")):
            continue
        if key.endswith(("ad_ratio", "kin_ratio")):
            stats.add("attack_damage")
        elif key.endswith("ap_ratio"):
            stats.add("ability_power")
        elif key.endswith("hp_ratio"):
            stats.update(("max_hp", "max_hp_pct"))
        elif key.endswith("resist_ratio"):
            stats.update(("armor", "energy_resist"))
    return stats


def candidates():
    folder = DATA / "items"
    paths = json.loads((folder / "champion_builds.tres").read_text(encoding="utf8").split("builds = ")[1])
    rules = (folder / "shop_rules.tres").read_text(encoding="utf8")
    twins = {}
    for kind in ("energy", "kinetic"):
        twins.update(json.loads(re.search(kind + r"_swaps = (\{.*?\})", rules, re.S)[1]))
    limit = int(re.search(r"max_active_items = (\d+)", rules)[1])
    items = {}
    for file in sorted(folder.glob("*.tres")):
        it = fields(file)
        if "id" in it and it.get("purchasable") != "false" and it.get("tier") in ("completed", "starter"):
            items[it["id"]] = it

    def fits(ids, item):
        if item not in items or item in ids or twins.get(item) in ids:
            return False
        group = items[item].get("unique_group")
        if group and any(items[i].get("unique_group") == group for i in ids):
            return False
        return "active" not in items[item] or sum("active" in items[i] for i in ids) < limit

    # Keep the four generated swaps and add a focused passive build for each role.
    passive_paths = {
        "kite": "recon_sidearm fleet_greaves hairtrigger_carbine overclock_rail deadeye_scope hullbreaker_lance armor_breaker",
        "ion": "apprentice_tome focus_greaves zenith_orb nova_lattice blazing_codex wellspring_orb pulsar_focus",
        "sharkbite": "leech_coil overcharge_greaves leech_core thermite_codex chrono_charm blazing_codex last_stand_aegis",
        "hush": "leech_coil overcharge_greaves nightfall_shard void_siphon blazing_codex chrono_charm umbral_lens",
    }
    result = {}
    for voyager, builds in sorted(paths.items()):
        options = result[voyager] = []

        def add(ids, recommended):
            if not ids or any(c["items"] == ids for c in options):
                return False
            ident = hashlib.sha256("|".join([voyager, *ids]).encode()).hexdigest()[:16]
            options.append(dict(id=ident, items=ids, recommended=recommended))
            return True

        for build in builds:
            # ChampionBuilds.path_items order. Keep the earliest legal flex
            # picks so a given recommended candidate always has the same ID.
            start = build.get("start", [])
            picks = list(start) if start and isinstance(start[0], list) else [start]
            ids = []
            for pick in picks + [build.get("boots")] + build.get("core", []) + build.get("flex", []):
                if not pick or not fits(ids, pick[0]):
                    continue
                if sum(items[i]["tier"] != "starter" for i in ids) == 6:
                    break
                ids.append(pick[0])
            add(ids, True)
        stats = scaling(voyager)
        pool = [k for k, it in items.items() if it["tier"] == "completed"
                and it.get("unique_group") != "boots" and any(float(it.get(s, 0)) > 0 for s in stats)]
        swaps = [(c["items"], pos, k) for c in options for pos, old in enumerate(c["items"])
                 if items[old]["tier"] == "completed" and items[old].get("unique_group") != "boots"
                 for k in pool if k not in c["items"] and fits(c["items"][:pos] + c["items"][pos+1:], k)]
        # Stable spread across paths, positions and items without a global RNG.
        swaps.sort(key=lambda x: hashlib.sha256(str((voyager, x)).encode()).digest())
        count = 0
        for ids, pos, k in swaps:
            count += add(ids[:pos] + [k] + ids[pos+1:], False)
            if count == 4:
                break
        if voyager in passive_paths:
            add(passive_paths[voyager].split(), False)
    return result


def policy(catalog, rows):
    """Ten games of even prior, plus at most five win-rate points for
    damage per gold. Convert to softmax logits at inverse temperature 8.
    """
    stats = defaultdict(lambda: [0, 0, 0.0])
    for row in rows:
        game, side = row["game"], row["side"]
        if game["winner"] < 0:
            continue
        for bot in game["inventories"][side]:
            s = stats[bot["build_id"]]
            s[0] += 1
            s[1] += game["winner"] == side
            damage, gold = bot["damage_to_voyagers"], bot["gold"]
            if gold > 0:
                s[2] += damage / (damage + gold) - 0.5

    def score(ident):
        games, wins, efficiency = stats[ident]
        return round(8 * (wins - 0.5 * games + 0.05 * efficiency) / (games + 10), 8)

    scores = {v: {c["id"]: score(c["id"]) for c in options} for v, options in catalog.items()}
    return {"floor": 0.15, "scores": scores, "games": len(rows)}, stats


def report(catalog, weights, stats):
    lines = ["# Bot item builds", "", f"{weights['games']} games in complete side-swapped pairs. "
             "Only decisive games count toward win rates. Intervals are 95% Wilson. "
             "Recommended is the first suggested path. Both columns count learning-team picks only. "
             "Changes compare ordered purchases before automatic counter swaps.", "",
             "| Voyager | Top sampled build | Games | Win rate (CI) | Recommended | Games | Win rate (CI) | Changes |",
             "|---|---|---:|---|---|---:|---|---|"]

    def result(c):
        n, w, _ = stats[c["id"]]
        lo, hi = wilson(w, n)
        rate = f"{w/n:.1%} ({lo:.1%}–{hi:.1%})" if n else "—"
        return f'{c["id"]} | {n} | {rate}'

    for v, options in catalog.items():
        base = options[0]
        sampled = [c for c in options if stats[c["id"]][0]]
        best = max(sampled, key=lambda c: weights["scores"][v][c["id"]], default=base)
        old, new = base["items"], best["items"]
        changes = [f"{i+1}. {a} → {b}" for i, (a, b) in enumerate(zip_longest(old, new, fillvalue="—")) if a != b]
        lines.append(f"| {v} | {result(best)} | {result(base)} | {', '.join(changes) or '—'} |")
    return "\n".join(lines) + "\n"


def read_log(path):
    cache = {}
    if path.exists():
        with path.open("rb+") as f:
            while line := f.readline():
                if not line.endswith(b"\n"):
                    f.truncate(f.tell() - len(line))
                    break
                row = json.loads(line)
                cache[row["seed"], row["side"]] = row
    return cache


def learn(args, catalog):
    deadline = time.monotonic() + args.hours * 3600
    log = args.out / "games.jsonl"
    checkpoint = args.out / "checkpoint.json"
    settings = dict(batch=args.batch, first=args.first, minutes=args.minutes,
                    catalog=hashlib.sha256(json.dumps(catalog, sort_keys=True).encode()).hexdigest())
    if args.resume:
        if json.loads(checkpoint.read_text())["settings"] != settings:
            raise ValueError("Candidate set or experiment settings changed")
    elif checkpoint.exists() or log.exists() or (args.out / WEIGHTS).exists():
        raise ValueError("Use --resume or a new directory")
    cache = read_log(log)
    completed = []
    batch = 0
    weights_path = args.out / WEIGHTS

    def simulate(key):
        seed, side = key
        run = copy(args)
        run.timeout = min(args.timeout, deadline - time.monotonic())
        if run.timeout <= 0:
            return None
        flags = [f"--tune-team={side}:learned_builds=true", f"--tune-team={1-side}:learned_builds=false",
                 f"--build-weights={weights_path.resolve()}", f"--sim-seed={seed}"]
        game = run_one(run, seed, bool(side), flags)
        if game.get("error") == "timeout" and time.monotonic() >= deadline:
            return None
        if "error" in game:
            raise RuntimeError(f"seed {seed} side {side}: {game['error']}")
        bots = game["inventories"][side]
        if len(bots) != 5 or any(b.get("build_id") not in weights["scores"].get(b["voyager"], {}) for b in bots):
            raise ValueError(f"Missing or invalid build choices in seed {seed}, side {side}")
        return dict(seed=seed, side=side, game=game)

    while True:
        start = args.first + batch * args.batch
        keys = [(seed, side) for seed in range(start, start + args.batch) for side in (0, 1)]
        missing = [key for key in keys if key not in cache]
        if missing:
            # Never incorporate half a pair or change policy partway through
            # a batch. A restart replays the log and only runs missing sides.
            weights, stats = policy(catalog, completed)
            write(checkpoint, json.dumps(dict(settings=settings, batches=batch, next_seed=start)))
            write(weights_path, json.dumps(weights, indent=2) + "\n")
            write(args.out / "builds_report.md", report(catalog, weights, stats))
            if time.monotonic() >= deadline or (args.batches and batch >= args.batches):
                return
            with ThreadPoolExecutor(max_workers=args.jobs) as pool, log.open("a", encoding="utf8") as f:
                futures = [pool.submit(simulate, key) for key in missing]
                errors = []
                for future in as_completed(futures):
                    try:
                        row = future.result()
                    except Exception as exc:
                        errors.append(str(exc))
                        continue
                    if row is not None:
                        f.write(json.dumps(row) + "\n")
                        f.flush()
                        cache[row["seed"], row["side"]] = row
                if errors:
                    raise RuntimeError("Resume to retry failed simulations: " + "; ".join(errors[:3]))
            if any(k not in cache for k in keys):
                return
        completed.extend(cache[k] for k in keys)
        batch += 1


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)
    gen = sub.add_parser("candidates")
    gen.add_argument("--out", type=Path, default=Path("."))
    train = sub.add_parser("learn")
    train.add_argument("--out", type=Path, required=True)
    train.add_argument("--godot", default="godot")
    train.add_argument("--jobs", type=int, default=1)
    train.add_argument("--hours", type=float, required=True)
    train.add_argument("--batch", type=int, default=8, help="seed pairs per update")
    train.add_argument("--batches", type=int, default=0, help="optional total batch cap")
    train.add_argument("--first", type=int, default=1)
    train.add_argument("--minutes", type=float, default=55)
    train.add_argument("--timeout", type=float, default=3000)
    train.add_argument("--resume", action="store_true")
    train.set_defaults(feature=None)
    args = parser.parse_args()
    if args.out.resolve().is_relative_to(DATA):
        parser.error("Choose a directory outside data/")
    args.out.mkdir(parents=True, exist_ok=True)
    if args.command == "candidates":
        write(args.out / CATALOG, json.dumps(candidates(), indent=2) + "\n")
    else:
        if any(not math.isfinite(v) or v <= 0 for v in (args.jobs, args.hours, args.batch, args.minutes, args.timeout)):
            parser.error("Jobs, hours, batch, minutes and timeout must be positive")
        if args.first < 0 or args.batches < 0:
            parser.error("First seed and batch cap must be nonnegative")
        learn(args, json.loads((DATA / CATALOG).read_text(encoding="utf8")))


if __name__ == "__main__":
    main()
