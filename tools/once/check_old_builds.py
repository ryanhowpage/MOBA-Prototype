#!/usr/bin/env python3
"""One-time check before old DEV and Voyager Test builds are deleted.

Works out on its own what must stay (every LIVE build, what each channel serves,
the newest 20 DEV and Voyager Test builds, every build in the replay archive
lists) and stops if the clean-up would touch any of it. Prints no hashes and no
channel addresses."""
import collections
import json
import os
import sys
from concurrent.futures import ThreadPoolExecutor

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import launcher_publish as store

cfg = store.load_config(sys.argv[1])
stored, records = store.list_store(cfg)
going, summary = store.plan_prune(cfg, stored, records)
with ThreadPoolExecutor(8) as pool:
    data = dict(zip(records, pool.map(lambda k: store.get_json(cfg, k), records)))

NAMES = {"main": "LIVE", "beta": "DEV", "vtest": "Voyager Test"}
bad = []


def files(build):
    return {f["sha256"]: f["size"] for f in build["files"]}


def check(what, builds):
    need = {}
    for b in builds:
        need.update(files(b))
    lost = [h for h in need if h in going]
    gone = [h for h in need if store.object_key(h) not in stored]
    print("  %-34s %3d builds %4d files %7.2f GB, would be deleted: %d, already missing: %d" % (
        what, len(builds), len(need), sum(need.values()) / 1e9, len(lost), len(gone)))
    if lost:
        bad.append(what)
    return need


kept_versions = {}
for ch, name in NAMES.items():
    path = store.channel_path(cfg, ch)
    history = sorted((v for k, v in data.items() if k.startswith("channels/%s/history/" % path)),
                     key=lambda m: m["published"], reverse=True)
    print(name)
    must = history if ch == "main" else history[:20]
    if must:
        check("every build" if ch == "main" else "the newest 20", must)
    serving = data.get("channels/%s/manifest.json" % path)
    if serving:
        check("what it serves now", [serving])
    index = data.get("channels/archive%s/index.json" % ("" if ch == "main" else "-" + path))
    if not index or not index["builds"]:
        bad.append(name + " has no replay archive list")
        continue
    check("the replay archive list", index["builds"])
    kept_versions[ch] = {b["version"] for b in must} | {b["version"] for b in index["builds"]}
    protocols = sorted({b["protocol"] for b in index["builds"]})
    print("  replay protocols %d to %d, not in the list: %s" % (
        protocols[0], protocols[-1], sorted(set(range(protocols[0], protocols[-1])) - set(protocols)) or "none"))
    if ch == "main":
        missing = [m["version"] for m in history if m["version"] not in {b["version"] for b in index["builds"]}]
        print("  LIVE builds not in the list:", missing or "none")
    else:
        print("  marked keep:", [b["version"] for b in index["builds"] if b.get("keep")] or "none")
        old = [m for m in history if m["version"] not in kept_versions[ch]]
        print("  builds that go: %d, %s to %s" % (len(old), old[-1]["published"][:10], old[0]["published"][:10]) if old else "  no builds go")

size = sum(stored[store.object_key(h)][0] for h in going)
total = sum(s for s, _ in stored.values())
kinds = collections.Counter(os.path.splitext(p)[1] for _, p in going.values())
print("Would delete %d of %d files, %.2f of %.2f GB; %.2f GB stays. Kinds: %s" % (
    len(going), len(stored), size / 1e9, total / 1e9, (total - size) / 1e9, dict(kinds)))
for line in summary:
    print(line)
if bad:
    sys.exit("STOP: " + "; ".join(bad))
print("OK: nothing that must stay would go.")
