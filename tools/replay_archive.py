#!/usr/bin/env python3
"""The replay archive: which published build plays which replays.

A replay (.rrep) opens only in a build with the network protocol it was
recorded with. The Relay Replays app (launcher/replays) reads the protocol from
the replay, looks it up in the lists this tool keeps, and downloads that build.

  channels/archive/index.json                every LIVE build
  channels/archive-beta-<code>/index.json    DEV, the newest build of each protocol
  channels/archive-vtest-<code>/index.json   Voyager Test, the same way

The lists hold no game files, only their hashes. launcher_publish.py prune keeps
every file whose hash is in a file under channels/, so a listed build stays
downloadable and one dropped from its list can be deleted. That is why nothing
here starts a list afresh except `rebuild`, which reads every published build.

launcher_publish.py adds each new build by itself. By hand:
  python tools/replay_archive.py status
  python tools/replay_archive.py keep --channel beta --version 0.18.90   # never replaced by a newer one
  python tools/replay_archive.py rebuild --channel beta                  # needs the repo's full history

Standard library only, like launcher_publish.py.
"""

import argparse
import concurrent.futures
import json
import os
import re
import struct
import subprocess
import sys

import launcher_publish as store

SERVER = "net/dedicated_server.gd"
PROTOCOL = re.compile(r"^const PROTOCOL_VERSION := (\d+)", re.M)


def index_key(cfg, channel):
    path = store.channel_path(cfg, channel)
    return "channels/archive%s/index.json" % ("" if channel == "main" else "-" + path)


def source_protocol(repo):
    """The protocol of the code in repo, or None."""
    try:
        with open(os.path.join(repo, *SERVER.split("/")), encoding="utf-8") as f:
            found = PROTOCOL.search(f.read())
    except OSError:
        return None
    return int(found.group(1)) if found else None


def git(repo, *args):
    done = subprocess.run(["git", "-C", repo, *args], capture_output=True, text=True, encoding="utf-8")
    return done.stdout if done.returncode == 0 else ""


def stamp(repo):
    """What a manifest says about its code: {"protocol", "commit"}."""
    commit = os.environ.get("RELAY_BUILD_COMMIT", "").strip() or git(repo, "rev-parse", "--short=7", "HEAD").strip()
    protocol = source_protocol(repo)
    return {"protocol": protocol, "commit": commit} if protocol and commit else {}


def entry(manifest):
    return {k: manifest[k] for k in ("channel", "version", "commit", "protocol", "published", "exe", "args", "files")}


def merge(builds, new, channel):
    """builds with new added, newest first. DEV and Voyager Test keep the newest
    build of each protocol, and those marked "keep"."""
    marked = {b["version"] for b in builds if b.get("keep")}
    # A LIVE patch published twice keeps both: replays may name either commit.
    same = (lambda b: (b["version"], b["commit"])) if channel == "main" else (lambda b: b["version"])
    out = {same(b): b for b in builds}
    out.update({same(b): b for b in new})
    rows = sorted(out.values(), key=lambda b: b["published"], reverse=True)
    if channel == "main":
        return rows
    seen, kept = set(), []
    for b in rows:
        if b["version"] in marked:
            b["keep"] = True
        if b["protocol"] not in seen or b.get("keep"):
            kept.append(b)
        seen.add(b["protocol"])
    return kept


def write(cfg, channel, builds):
    body = json.dumps({"format": 1, "builds": builds}, indent=1).encode("utf-8")
    store.put(cfg, index_key(cfg, channel), body, "application/json", no_cache=True)


def add(cfg, manifest):
    """Adds a build that was just published. Never makes a new list: an empty
    one would let prune delete every older build."""
    channel = manifest["channel"]
    if not manifest.get("protocol"):
        print("warning: this build's protocol is unknown, so it is not in the replay archive.")
        return
    index = store.get_json(cfg, index_key(cfg, channel))
    if index is None:
        print("warning: there is no replay archive for this channel yet; run replay_archive.py rebuild.")
        return
    write(cfg, channel, merge(index["builds"], [entry(manifest)], channel))
    print("Replay archive: added %s (protocol %d)." % (manifest["version"], manifest["protocol"]))


# ------------------------------------------------------ builds from before this tool

class Pruned(Exception):
    """A build's files are gone from the storage: only its record is left."""


def read_part(cfg, sha, first, last):
    status, out = store.s3_request(cfg, "GET", store.object_key(sha), headers={"range": "bytes=%d-%d" % (first, last)})
    if status == 404:
        raise Pruned()
    if status not in (200, 206):
        sys.exit("Could not read a stored build (HTTP %s)." % status)
    return out if status == 206 else out[first:last + 1]


def baked_commit(cfg, source):
    """Read build_info.cfg from a standalone PCK or one embedded in the exe."""
    size, sha = source["size"], source["sha256"]
    start, stop = 0, size
    if not source.get("path", "").lower().endswith(".pck"):
        if size < 12:
            return ""
        length, magic = struct.unpack("<Q4s", read_part(cfg, sha, size - 12, size - 1))
        if magic != b"GDPC":
            return ""
        stop -= 12
        start = stop - length
    if start < 0 or stop - start < 40:
        return ""
    head = read_part(cfg, sha, start, start + 39)
    if head[:4] != b"GDPC":
        return ""
    pack_format, _, _, _, flags, base, listing = struct.unpack("<IIIIIQQ", head[4:40])
    if pack_format < 3 or not 40 <= listing < stop - start:
        return ""
    names = read_part(cfg, sha, start + listing, stop - 1)
    at = names.find(b"build_info.cfg")
    if at < 0:
        return ""
    if names[at - 6:at] == b"res://":
        at -= 6
    end = at + struct.unpack("<I", names[at - 4:at])[0]
    offset, count = struct.unpack("<QQ", names[end:end + 16])
    first = start + offset + (base if flags & 2 else 0)
    text = read_part(cfg, sha, first, first + count - 1).decode("utf-8", "replace")
    found = re.search(r'^commit="([^"]*)"', text, re.M)
    return found.group(1) if found else ""


def identify(cfg, repo, manifest):
    """manifest with its commit and protocol, or None when they can't be found
    or the clean-up has deleted the build."""
    files = {f["path"]: f for f in manifest["files"]}
    if manifest["exe"] not in files:
        return None
    # The exe is often shared by many releases. A missing code or asset
    # pack makes this particular build unplayable even if its exe survives.
    for sha in dict.fromkeys(f["sha256"] for f in manifest["files"]):
        if not store.exists(cfg, store.object_key(sha)):
            return None
    if manifest.get("protocol") and manifest.get("commit"):
        return manifest
    pack = os.path.splitext(manifest["exe"])[0] + ".pck"
    try:
        commit = manifest.get("commit") or baked_commit(cfg, files.get(pack, files[manifest["exe"]]))
    except Pruned:
        return None
    found = PROTOCOL.search(git(repo, "show", "%s:%s" % (commit.split("-")[0], SERVER))) if commit else None
    return {**manifest, "commit": commit, "protocol": int(found.group(1))} if found else None


def cmd_rebuild(args, cfg):
    folder = "channels/%s/history/" % store.channel_path(cfg, args.channel)
    keys = sorted(store.list_keys(cfg, folder))
    old = store.get_json(cfg, index_key(cfg, args.channel)) or {"builds": []}
    with concurrent.futures.ThreadPoolExecutor(8) as pool:
        manifests = list(pool.map(lambda k: store.get_json(cfg, k), keys))
        known = list(pool.map(lambda m: identify(cfg, args.repo, m), manifests))
    for m, k in zip(manifests, known):
        if k is None:
            print("  left out %s: its files are deleted, or its commit or protocol can't be found" % m["version"])
    builds = merge(old["builds"], [entry(k) for k in known if k], args.channel)
    show(args.channel, builds)
    if args.dry_run:
        print("Dry run: nothing was written.")
        return
    write(cfg, args.channel, builds)


def cmd_keep(args, cfg):
    index = store.get_json(cfg, index_key(cfg, args.channel))
    if index is None:
        sys.exit("There is no replay archive for this channel; run rebuild first.")
    build = next((b for b in index["builds"] if b["version"] == args.version), None)
    if build is None:
        manifest = store.get_json(cfg, "channels/%s/history/%s.json" % (store.channel_path(cfg, args.channel), args.version))
        manifest = identify(cfg, args.repo, manifest) if manifest else None
        if manifest is None:
            sys.exit("No published build called %s with a known protocol." % args.version)
        build = entry(manifest)
    build["keep"] = True
    write(cfg, args.channel, merge(index["builds"] + [build], [], args.channel))
    print("%s stays in the replay archive (protocol %d)." % (args.version, build["protocol"]))


def show(channel, builds):
    files = {f["sha256"]: f["size"] for b in builds for f in b["files"]}
    protocols = sorted({b["protocol"] for b in builds})
    print("%-5s %d builds, %d files, %.2f GB, protocols %s" % (channel, len(builds), len(files),
          sum(files.values()) / 1e9, "%d to %d" % (protocols[0], protocols[-1]) if protocols else "none"))


def cmd_status(args, cfg):
    for channel in store.CHANNELS:
        index = store.get_json(cfg, index_key(cfg, channel))
        if index is None:
            print("%-5s no archive yet" % channel)
        else:
            show(channel, index["builds"])


def main(argv=None):
    p = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    p.add_argument("--env-file", default=store.DEFAULT_ENV_FILE)
    p.add_argument("--repo", default=store.REPO, help="the game repo, for the protocol of old commits")
    sub = p.add_subparsers(dest="cmd", required=True)
    sub.add_parser("status", help="show what each list holds")
    r = sub.add_parser("rebuild", help="read every published build again; adds to the list, never empties it")
    r.add_argument("--channel", required=True, choices=store.CHANNELS)
    r.add_argument("--dry-run", action="store_true")
    k = sub.add_parser("keep", help="keep one build even when a newer one plays the same replays")
    k.add_argument("--channel", required=True, choices=store.CHANNELS)
    k.add_argument("--version", required=True)
    args = p.parse_args(argv)
    {"status": cmd_status, "rebuild": cmd_rebuild, "keep": cmd_keep}[args.cmd](args, store.load_config(args.env_file))


if __name__ == "__main__":
    main()
