#!/usr/bin/env python3
"""Publish a game build (or the launcher itself) to the launcher's update bucket.

The bucket is S3-compatible object storage (Vultr Object Storage), separate
from the game servers, so downloads never touch a live match. Layout:

  channels/<main|beta>/manifest.json           what the launcher installs
  channels/<main|beta>/history/<version>.json  every published manifest (rollback)
  objects/<ab>/<sha256>                        each file, stored once by hash
  launcher/latest.json                         newest launcher, for self-update
  spectator/latest.json                        newest Spectator app, the same way
  replays/latest.json                          newest Replays app, the same way
  channels/archive*/index.json                 which build plays which replays (tools/replay_archive.py)

Only files whose hash is new get uploaded; the manifest goes up last, so a
launcher never sees a build whose files are missing. Everything is uploaded
public-read (game files are not secret); only publishing needs keys.

Keys come from environment variables or an env file (default
~/.moba-secrets/launcher-storage.env), never from the command line:

  RELAY_S3_ENDPOINT=ewr1.vultrobjects.com
  RELAY_S3_BUCKET=relay-updates
  RELAY_S3_ACCESS_KEY=...
  RELAY_S3_SECRET_KEY=...
  RELAY_S3_REGION=us-east-1        (optional; Vultr accepts any)

For a test without the bucket, set RELAY_S3_ENDPOINT=file:///C:/some/folder
(no keys needed): the files are written there, and a launcher whose address
is file:///C:/some/folder/<bucket>/ installs from it.

Usage:
  python tools/launcher_publish.py build --channel beta --dir builds/BETA-nebula-touched/MOBA-BETA-windows/MOBA-BETA \
      --exe MOBA-BETA.exe --notes data/patch_notes_beta.json
  python tools/launcher_publish.py build --channel main ... --live-approved   # only on Ryan's go-ahead
  python tools/launcher_publish.py launcher --file launcher/build/RelayLauncher.exe --version 1.1.0  # match Version in launcher/app.go
  python tools/launcher_publish.py rollback --channel beta --version beta-20261130-1910
  python tools/launcher_publish.py status
  python tools/launcher_publish.py prune              # what old builds take up; deletes nothing
  python tools/launcher_publish.py prune --delete     # deletes their files

A build's --notes also makes the launcher's news page (tools/launcher_news.py).

Standard library only, so it runs on any Python 3.8+ with nothing to install.
"""

import argparse
import contextlib
import datetime
import fnmatch
import hashlib
import hmac
import json
import os
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from xml.etree import ElementTree

import launcher_news

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# Ryan's PC keeps the keys in .moba-secrets (in the home folder or the
# checkout); cloud threads have them in the project's .secrets folder.
DEFAULT_ENV_FILE = next((p for p in (
    os.path.join(os.path.expanduser("~"), ".moba-secrets", "launcher-storage.env"),
    os.path.join(REPO, ".moba-secrets", "launcher-storage.env"),
    "/mnt/project-files/.secrets/launcher-storage.env") if os.path.isfile(p)),
    os.path.join(os.path.expanduser("~"), ".moba-secrets", "launcher-storage.env"))
CHANNELS = ("main", "beta", "vtest")
# Never shipped through the launcher: split zips, helper scripts, install records.
DEFAULT_EXCLUDES = ["*.zip", "*.zip.part*", "join-parts.bat", ".relay-install.json",
                    ".staging/*", "*.log", "Thumbs.db", ".DS_Store", "desktop.ini"]
FORBIDDEN_EXE_TEXT = "5v5-3v3v3"


# ---------------------------------------------------------------- config

def load_config(env_file):
    values = {}
    if env_file and os.path.isfile(env_file):
        with open(env_file, encoding="utf-8") as f:
            for line in f:
                line = line.strip()
                if not line or line.startswith("#") or "=" not in line:
                    continue
                k, v = line.split("=", 1)
                values[k.strip()] = v.strip().strip('"').strip("'")
    for k in ("RELAY_S3_ENDPOINT", "RELAY_S3_BUCKET", "RELAY_S3_ACCESS_KEY",
              "RELAY_S3_SECRET_KEY", "RELAY_S3_REGION", "RELAY_BETA_CODE"):
        if os.environ.get(k):
            values[k] = os.environ[k]
    local = values.get("RELAY_S3_ENDPOINT", "").lower().startswith("file://")
    required = ("RELAY_S3_ENDPOINT", "RELAY_S3_BUCKET") if local else (
        "RELAY_S3_ENDPOINT", "RELAY_S3_BUCKET", "RELAY_S3_ACCESS_KEY", "RELAY_S3_SECRET_KEY")
    missing = [k for k in required if not values.get(k)]
    if missing:
        sys.exit("Missing settings: %s (set them in %s or the environment)." % (", ".join(missing), env_file))
    endpoint = values["RELAY_S3_ENDPOINT"]
    if local:
        folder = urllib.parse.unquote(urllib.parse.urlparse(endpoint).path)
        if len(folder) > 2 and folder[0] == "/" and folder[2] == ":":
            folder = folder[1:]  # file:///C:/x
        return {"endpoint": endpoint.rstrip("/"), "bucket": values["RELAY_S3_BUCKET"],
                "local": os.path.join(folder, values["RELAY_S3_BUCKET"]),
                "beta_code": values.get("RELAY_BETA_CODE", "").lower()}
    if "://" not in endpoint:
        endpoint = "https://" + endpoint
    return {
        "endpoint": endpoint.rstrip("/"),
        "bucket": values["RELAY_S3_BUCKET"],
        "access": values["RELAY_S3_ACCESS_KEY"],
        "secret": values["RELAY_S3_SECRET_KEY"],
        "region": values.get("RELAY_S3_REGION") or "us-east-1",
        "beta_code": values.get("RELAY_BETA_CODE", "").lower(),
    }


def channel_path(cfg, channel):
    """BETA (DEV) and vtest (Voyager Test: DEV plus unreleased Voyagers) are
    private: they live at channels/beta-<RELAY_BETA_CODE>/ and
    channels/vtest-<RELAY_BETA_CODE>/."""
    if channel not in ("beta", "vtest"):
        return channel
    code = cfg.get("beta_code", "")
    if not re.fullmatch(r"[a-z0-9-]{6,40}", code or ""):
        sys.exit("BETA is private: set RELAY_BETA_CODE (6-40 lowercase letters, digits or dashes) in the env file.")
    return channel + "-" + code


def public_base(cfg):
    """The address the launcher downloads from (path-style, ends in /)."""
    return "%s/%s/" % (cfg["endpoint"], cfg["bucket"])


# ---------------------------------------------------------------- S3 (SigV4)

def _sign(key, msg):
    return hmac.new(key, msg.encode("utf-8"), hashlib.sha256).digest()


def s3_request(cfg, method, key, body=None, body_sha=None, headers=None, query=None):
    """One signed request. body is bytes or a path to a file. Returns (status, bytes)."""
    if cfg.get("local"):
        return local_request(cfg, method, key, body)
    parsed = urllib.parse.urlparse(cfg["endpoint"])
    host = parsed.netloc
    path = "/%s/%s" % (cfg["bucket"], urllib.parse.quote(key, safe="/-_.~"))
    search = urllib.parse.urlencode(sorted((query or {}).items()), safe="-_.~", quote_via=urllib.parse.quote)
    now = datetime.datetime.now(datetime.timezone.utc)
    amz_date = now.strftime("%Y%m%dT%H%M%SZ")
    day = now.strftime("%Y%m%d")
    data = None
    length = 0
    if isinstance(body, (bytes, bytearray)):
        data = bytes(body)
        length = len(data)
        body_sha = hashlib.sha256(data).hexdigest()
    elif isinstance(body, str):
        length = os.path.getsize(body)
        data = open(body, "rb")
        body_sha = body_sha or sha256_file(body)
    else:
        body_sha = hashlib.sha256(b"").hexdigest()
    h = {"host": host, "x-amz-date": amz_date, "x-amz-content-sha256": body_sha}
    for k, v in (headers or {}).items():
        h[k.lower()] = v
    signed = sorted(h)
    canonical = "\n".join([
        method, path, search,
        "".join("%s:%s\n" % (k, str(h[k]).strip()) for k in signed),
        ";".join(signed), body_sha])
    scope = "%s/%s/s3/aws4_request" % (day, cfg["region"])
    to_sign = "\n".join(["AWS4-HMAC-SHA256", amz_date, scope,
                         hashlib.sha256(canonical.encode("utf-8")).hexdigest()])
    k = _sign(("AWS4" + cfg["secret"]).encode("utf-8"), day)
    k = _sign(k, cfg["region"])
    k = _sign(k, "s3")
    k = _sign(k, "aws4_request")
    sig = hmac.new(k, to_sign.encode("utf-8"), hashlib.sha256).hexdigest()
    h["authorization"] = "AWS4-HMAC-SHA256 Credential=%s/%s, SignedHeaders=%s, Signature=%s" % (
        cfg["access"], scope, ";".join(signed), sig)
    if data is not None:
        h["content-length"] = str(length)
    del h["host"]
    url = cfg["endpoint"] + path + ("?" + search if search else "")
    req = urllib.request.Request(url, data=data, method=method, headers=h)
    try:
        with urllib.request.urlopen(req, timeout=600) as r:
            return r.status, r.read()
    except urllib.error.HTTPError as e:
        return e.code, e.read()
    finally:
        if hasattr(data, "close"):
            data.close()


def local_request(cfg, method, key, body):
    """The same calls against a folder on disk (file:/// endpoint)."""
    target = os.path.join(cfg["local"], *key.split("/"))
    if method == "PUT":
        os.makedirs(os.path.dirname(target), exist_ok=True)
        if isinstance(body, str):
            import shutil
            shutil.copyfile(body, target)
        else:
            with open(target, "wb") as f:
                f.write(body or b"")
        return 200, b""
    if not os.path.isfile(target):
        return 404, b""
    if method == "HEAD":
        return 200, b""
    if method == "DELETE":
        os.remove(target)
        return 204, b""
    with open(target, "rb") as f:
        return 200, f.read()


def put(cfg, key, body, content_type, body_sha=None, no_cache=False):
    headers = {"content-type": content_type, "x-amz-acl": "public-read"}
    if no_cache:
        headers["cache-control"] = "no-cache, max-age=0"
    status, out = s3_request(cfg, "PUT", key, body, body_sha, headers)
    if status not in (200, 201):
        sys.exit("Upload of %s failed: HTTP %d %s" % (key, status, out[:300].decode("utf-8", "replace")))


def exists(cfg, key):
    status, _ = s3_request(cfg, "HEAD", key)
    if status not in (200, 404):
        sys.exit("Could not look up a file in the storage (HTTP %s)." % status)
    return status == 200


def get_json(cfg, key):
    status, out = s3_request(cfg, "GET", key)
    if status == 404:
        return None
    if status != 200:
        sys.exit("Could not read %s (HTTP %s)." % (key, status))
    return json.loads(out.decode("utf-8"))


# ---------------------------------------------------------------- build files

def sha256_file(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def object_key(sha):
    return "objects/%s/%s" % (sha[:2], sha)


def scan_build(root, excludes):
    files = []
    for dirpath, dirnames, filenames in os.walk(root):
        dirnames.sort()
        for name in sorted(filenames):
            full = os.path.join(dirpath, name)
            rel = os.path.relpath(full, root).replace(os.sep, "/")
            if any(fnmatch.fnmatch(rel, p) or fnmatch.fnmatch(name, p) for p in excludes):
                continue
            files.append({"path": rel, "size": os.path.getsize(full), "sha256": sha256_file(full), "_full": full})
    return files


def read_notes(path, count=3):
    """Top entries of a patch notes JSON ({"entries": [...]}) for the launcher."""
    if not path:
        return []
    with open(path, encoding="utf-8") as f:
        data = json.load(f)
    entries = data.get("entries", data) if isinstance(data, dict) else data
    # Every entry of the newest patch, so its whole list can be read, and
    # never fewer than count.
    patch = entries[0].get("patch") if entries else None
    while patch and count < len(entries) and entries[count].get("patch") == patch:
        count += 1
    out = []
    for e in entries[:count]:
        note = {"title": e.get("title", ""), "date": e.get("date", ""), "notes": e.get("notes", [])}
        if e.get("patch"):
            note["patch"] = e["patch"]
        out.append(note)
    return out


def read_news(path):
    """The launcher's news page for this build and the pictures to upload.
    A build must never fail to publish over its news: on any problem the
    launcher falls back to the plain notes and its built-in art."""
    if not path:
        return None, []
    repo = os.path.dirname(os.path.dirname(os.path.abspath(path)))
    try:
        news, pictures = launcher_news.build_news(path, repo)
        files = {}
        for vid, full in pictures.items():
            files[vid] = {"path": "splash/%s.jpg" % vid, "size": os.path.getsize(full),
                          "sha256": sha256_file(full), "_full": full, "_type": "image/jpeg"}
        for item in (news["voyagers"] + news["hero"]) if news else []:
            item["image"] = files[item["image"]]["sha256"]
        return news, list(files.values())
    except Exception as e:  # noqa: BLE001
        print("warning: no launcher news for this build (%s: %s)" % (type(e).__name__, e))
        return None, []


def upload_objects(cfg, files):
    sent = skipped = 0
    seen = set()
    for f in files:
        if f["sha256"] in seen:
            continue
        seen.add(f["sha256"])
        key = object_key(f["sha256"])
        if exists(cfg, key):
            skipped += 1
            continue
        print("  uploading %s (%.1f MB)" % (f.get("path", key), f["size"] / 1048576.0))
        put(cfg, key, f["_full"], f.get("_type", "application/octet-stream"), body_sha=f["sha256"])
        sent += 1
    return sent, skipped


# Exists while prune deletes. A prune that died no longer counts after PRUNE_LIMIT.
PRUNING = "channels/pruning.json"
PRUNE_LIMIT = datetime.timedelta(minutes=15)


@contextlib.contextmanager
def publishing(cfg, channel, files):
    """Keeps prune away from files a publish or rollback counts on. Each side
    announces itself before it looks for the other, so one always sees the
    other: prune keeps every hash in a channel folder, and this waits for a
    prune that is already deleting. A publish that dies leaves its note, which
    only keeps its files until the channel's next publish."""
    note = "channels/%s/publishing.json" % channel_path(cfg, channel)
    put(cfg, note, json.dumps({"files": sorted({f["sha256"] for f in files})}).encode("utf-8"), "application/json", no_cache=True)
    told = False
    while pruning(cfg):
        if not told:
            print("Waiting for the clean-up of old builds to finish...")
            told = True
        time.sleep(5)
    yield
    remove_note(cfg, note)


def pruning(cfg):
    busy = get_json(cfg, PRUNING)
    if not busy:
        return False
    since = datetime.datetime.strptime(busy["since"], "%Y-%m-%dT%H:%M:%SZ").replace(tzinfo=datetime.timezone.utc)
    return datetime.datetime.now(datetime.timezone.utc) - since < PRUNE_LIMIT


def remove_note(cfg, key):
    status, _ = s3_request(cfg, "DELETE", key)
    if status not in (200, 204, 404):
        print("warning: a note in the storage could not be removed (HTTP %s)" % status)


# ---------------------------------------------------------------- commands

def build_features(repo, channel):
    """What this build can do that older ones can't. The Spectator app opens
    only builds that list "spectator". Main (LIVE) doesn't until Ryan opens it
    to casters: then drop the channel check."""
    return ["spectator"] if channel != "main" and os.path.isfile(os.path.join(repo, "core", "spectator_app.gd")) else []


def cmd_build(args, cfg):
    if args.channel == "main" and not args.live_approved:
        sys.exit("The Main channel is LIVE and frozen. Publish to it only on Ryan's go-ahead, with --live-approved.")
    exe = args.exe.replace("\\", "/")
    if FORBIDDEN_EXE_TEXT in exe:
        sys.exit("Exe names must not include %r." % FORBIDDEN_EXE_TEXT)
    root = os.path.abspath(args.dir)
    if not os.path.isdir(root):
        sys.exit("No build folder at %s" % root)
    files = scan_build(root, DEFAULT_EXCLUDES + (args.exclude or []))
    if not any(f["path"] == exe for f in files):
        sys.exit("%s is not in %s" % (exe, root))
    for f in files:
        if FORBIDDEN_EXE_TEXT in f["path"] and f["path"].lower().endswith(".exe"):
            sys.exit("Exe names must not include %r: %s" % (FORBIDDEN_EXE_TEXT, f["path"]))
    now = datetime.datetime.now(datetime.timezone.utc)
    version = args.version or "%s-%s" % (args.channel, now.strftime("%Y%m%d-%H%M"))
    manifest = {
        "format": 1,
        "channel": args.channel,
        "version": version,
        "published": now.strftime("%Y-%m-%dT%H:%M:%SZ"),
        "exe": exe,
        "args": [],
        "features": build_features(REPO, args.channel),
        "notes": read_notes(args.notes),
        "files": [{k: f[k] for k in ("path", "size", "sha256")} for f in files],
    }
    try:
        import replay_archive  # here, because it imports this file
        manifest.update(replay_archive.stamp(REPO))
    except (Exception, SystemExit) as e:  # noqa: BLE001
        print("warning: this build's protocol is unknown (%s)" % e)
    news, pictures = read_news(args.notes)
    if news:
        manifest["news"] = news
    total = sum(f["size"] for f in files)
    print("%s build %s: %d files, %.1f MB" % (args.channel, version, len(files), total / 1048576.0))
    if args.dry_run:
        print(json.dumps(manifest, indent=2)[:4000])
        return
    with publishing(cfg, args.channel, files):
        sent, skipped = upload_objects(cfg, files)
        try:
            upload_objects(cfg, pictures)
        except (Exception, SystemExit) as e:  # noqa: BLE001
            print("warning: the launcher news pictures did not upload, so this build has no news page (%s)" % e)
            manifest.pop("news", None)
        body = json.dumps(manifest, indent=1).encode("utf-8")
        cp = channel_path(cfg, args.channel)
        put(cfg, "channels/%s/history/%s.json" % (cp, version), body, "application/json")
        put(cfg, "channels/%s/manifest.json" % cp, body, "application/json", no_cache=True)
        try:
            import replay_archive
            replay_archive.add(cfg, manifest)
        except (Exception, SystemExit) as e:  # noqa: BLE001
            print("warning: this build is not in the replay archive (%s)" % e)
    print("Published %s: %d new files uploaded, %d already there." % (version, sent, skipped))
    print("Launcher address: %s" % public_base(cfg))


def cmd_launcher(args, cfg):
    if not re.fullmatch(r"[0-9]+(?:\.[0-9]+)+", args.version or ""):
        sys.exit("--version must be a dotted number, for example 1.1.0.")
    folder = args.app
    path = os.path.abspath(args.file)
    if FORBIDDEN_EXE_TEXT in os.path.basename(path):
        sys.exit("Exe names must not include %r." % FORBIDDEN_EXE_TEXT)
    f = {"path": os.path.basename(path), "size": os.path.getsize(path), "sha256": sha256_file(path), "_full": path}
    if args.dry_run:
        print(f)
        return
    have = get_json(cfg, folder + "/latest.json")
    if have:
        current = have["version"]
        if current == args.version:
            if not args.skip_if_same and have.get("sha256") != f["sha256"]:
                sys.exit("A different %s file is already published as %s. Choose a new version."
                         % (folder, current))
            # Older publishers wrote latest before the stable link. It may
            # still serve the previous version, even when HEAD succeeds.
            key = "%s/%s" % (folder, have.get("file") or f["path"])
            digest = have["sha256"]
            status, body = s3_request(cfg, "GET", key)
            if status not in (200, 404):
                sys.exit("Could not check %s (HTTP %s)." % (key, status))
            if status == 404 or hashlib.sha256(body).hexdigest() != digest:
                source = path
                if digest != f["sha256"]:
                    # A rebuild with --skip-if-same may have different bytes.
                    status, source = s3_request(cfg, "GET", object_key(digest))
                    if status != 200 or hashlib.sha256(source).hexdigest() != digest:
                        sys.exit("Cannot restore %s from the published object." % key)
                put(cfg, key, source, "application/octet-stream", body_sha=digest, no_cache=True)
                print("Restored %s for %s." % (key, current))
                return
            print("%s %s is already published; nothing to do." % (folder.title(), args.version))
            return
        try:
            older = tuple(map(int, (args.version or "").split("."))) < tuple(map(int, current.split(".")))
        except ValueError:
            sys.exit("Cannot compare %s versions %r and %r." % (folder, args.version, current))
        if older and not args.rollback:
            sys.exit("Refusing to downgrade %s from %s to %s without --rollback." % (folder, current, args.version))
        if older:
            print("Rolling back %s from %s to %s." % (folder, current, args.version))
    upload_objects(cfg, [f])
    now = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    latest = {"version": args.version, "published": now, "size": f["size"], "sha256": f["sha256"],
              "file": f["path"]}
    # Also keep a stable download link for new players.
    put(cfg, "%s/%s" % (folder, f["path"]), path, "application/octet-stream", body_sha=f["sha256"], no_cache=True)
    put(cfg, folder + "/latest.json", json.dumps(latest, indent=1).encode("utf-8"), "application/json", no_cache=True)
    print("Published %s %s. Download link: %s%s/%s" % (folder, f["sha256"][:12], public_base(cfg), folder, f["path"]))


def cmd_rollback(args, cfg):
    if args.channel == "main" and not args.live_approved:
        sys.exit("The Main channel is LIVE and frozen. Roll it back only on Ryan's go-ahead, with --live-approved.")
    cp = channel_path(cfg, args.channel)
    old = get_json(cfg, "channels/%s/history/%s.json" % (cp, args.version))
    if old is None:
        sys.exit("No published %s build called %r. The newest ones: %s" % (
            args.channel, args.version, ", ".join(newest_versions(cfg, cp)) or "none"))
    if old["channel"] != args.channel:
        sys.exit("%s is a %s build, so %s can't serve it." % (args.version, old["channel"], args.channel))
    with publishing(cfg, args.channel, old["files"]):
        gone = [f["path"] for f in old["files"] if not exists(cfg, object_key(f["sha256"]))]
        if gone:
            sys.exit("%s can't be served again: the storage no longer has %s (old builds are pruned)." % (
                args.version, ", ".join(gone)))
        put(cfg, "channels/%s/manifest.json" % cp, json.dumps(old, indent=1).encode("utf-8"),
            "application/json", no_cache=True)
    print("%s now serves %s." % (args.channel, args.version))


def next_build_number(served, patch):
    """The next DEV build number toward patch: 1 more than the build the
    channel serves when that build is "<patch>.<n>", else 1 (a new patch)."""
    m = re.fullmatch(re.escape(patch) + r"\.(\d+)", served or "")
    return int(m.group(1)) + 1 if m else 1


def cmd_next_build(args, cfg):
    cp = channel_path(cfg, args.channel)
    m = get_json(cfg, "channels/%s/manifest.json" % cp)
    number = next_build_number((m or {}).get("version", ""), args.patch)
    # After a rollback the next numbers are taken; using one again would
    # replace that build's record.
    while exists(cfg, "channels/%s/history/%s.%d.json" % (cp, args.patch, number)):
        number += 1
    print(number)


def cmd_status(args, cfg):
    for ch in CHANNELS:
        if ch in ("beta", "vtest") and not cfg.get("beta_code"):
            print("%-5s (no RELAY_BETA_CODE set)" % ch)
            continue
        m = get_json(cfg, "channels/%s/manifest.json" % channel_path(cfg, ch))
        if m is None:
            print("%-5s not published" % ch)
        else:
            size = sum(f["size"] for f in m["files"]) / 1048576.0
            print("%-5s %s (%s, %d files, %.1f MB)" % (ch, m["version"], m["published"], len(m["files"]), size))
    latest = get_json(cfg, "launcher/latest.json")
    print("launcher %s" % (latest["version"] if latest else "not published"))
    print("Launcher address: %s" % public_base(cfg))


# ---------------------------------------------------------------- old builds

# LIVE keeps every build. These keep the newest KEEP_BUILDS and what they serve now.
PRUNED_CHANNELS = ("beta", "vtest")
KEEP_BUILDS = 20
# Deleting more than this share of the stored build files needs --allow-large.
MAX_SHARE = 0.5
# Anything uploaded this recently may belong to a publish that is still running.
QUIET = datetime.timedelta(hours=1)
CHANNEL_NAMES = {"main": "LIVE", "beta": "DEV", "vtest": "Voyager Test"}


def list_keys(cfg, prefix):
    """Every key in a folder (prefix ends in "/"): {key: (size, when it was uploaded)}."""
    found = {}
    if cfg.get("local"):
        for folder, _, names in os.walk(os.path.join(cfg["local"], *prefix.strip("/").split("/"))):
            for name in names:
                full = os.path.join(folder, name)
                when = datetime.datetime.fromtimestamp(os.path.getmtime(full), datetime.timezone.utc)
                found[os.path.relpath(full, cfg["local"]).replace(os.sep, "/")] = (os.path.getsize(full), when)
        return found
    query = {"list-type": "2", "prefix": prefix}
    while True:
        status, out = s3_request(cfg, "GET", "", query=query)
        if status != 200:
            sys.exit("Could not list the storage (HTTP %s)." % status)
        page = ElementTree.fromstring(out)
        ns = page.tag[:page.tag.find("}") + 1]
        for item in page.iter(ns + "Contents"):
            when = datetime.datetime.strptime(item.findtext(ns + "LastModified")[:19], "%Y-%m-%dT%H:%M:%S")
            found[item.findtext(ns + "Key")] = (
                int(item.findtext(ns + "Size")), when.replace(tzinfo=datetime.timezone.utc))
        if page.findtext(ns + "IsTruncated") != "true":
            return found
        query["continuation-token"] = page.findtext(ns + "NextContinuationToken")
        if not query["continuation-token"]:
            sys.exit("The storage's file list is cut short.")


def newest_versions(cfg, cp, count=10):
    """The versions a channel published last, newest first."""
    folder = "channels/%s/history/" % cp
    keys = list_keys(cfg, folder)
    return [k[len(folder):-len(".json")] for k in sorted(keys, key=lambda k: keys[k][1], reverse=True)[:count]]


def read_pointer(cfg, key, name, optional=False):
    """A file that points at build files, and every hash in it, whatever field
    it is in. name stands for the key in messages: keys hold the tester code."""
    status, out = s3_request(cfg, "GET", key)
    if status == 404 and optional:
        return "", set()
    if status != 200:
        sys.exit("Stopped, nothing deleted: could not read %s (HTTP %s)." % (name, status))
    text = out.decode("utf-8", "replace")
    return text, set(re.findall(r"[0-9a-f]{64}", text))


def read_build(cfg, key, name):
    """A build's manifest, checked, with every hash in it."""
    text, hashes = read_pointer(cfg, key, name)
    try:
        m = json.loads(text)
        datetime.datetime.strptime(m["published"], "%Y-%m-%dT%H:%M:%SZ")
        if not m["files"] or not all(f["sha256"] in hashes for f in m["files"]):
            raise ValueError("no usable file list")
    except (KeyError, TypeError, ValueError) as e:
        sys.exit("Stopped, nothing deleted: %s is not a readable build record (%s)." % (name, e))
    return m, hashes


def plan_prune(cfg, stored, records):
    """Works out what can go. stored and records are the lists of objects/ and
    channels/. Returns the files to delete ({hash: (build, path)}) and a
    summary line for each channel.

    A file goes only if an old build lists it and nothing else does. Files no
    build lists stay: they may be old launchers, or a LIVE build whose record
    a later push of the same patch replaced."""
    folders = {channel_path(cfg, ch): ch for ch in CHANNELS}
    builds = {ch: [] for ch in CHANNELS}
    serving = {}
    keep = set()
    for key in sorted(records):
        folder, _, rest = key[len("channels/"):].partition("/")
        ch = folders.get(folder)
        if ch and rest == "manifest.json":
            serving[ch], hashes = read_build(cfg, key, "what %s serves now" % CHANNEL_NAMES[ch])
            keep |= hashes
        elif ch and rest.startswith("history/"):
            builds[ch].append(read_build(cfg, key, "%s build %s" % (CHANNEL_NAMES[ch], rest[len("history/"):])))
        else:
            keep |= read_pointer(cfg, key, "a file in a channel folder this tool doesn't know")[1]
    for app in ("launcher", "spectator", "replays"):
        keep |= read_pointer(cfg, app + "/latest.json", "the newest %s" % app, optional=True)[1]
    old, summary = [], []
    for ch in CHANNELS:
        if ch not in serving and (builds[ch] or ch == "main"):
            sys.exit("Stopped, nothing deleted: %s has no current build." % CHANNEL_NAMES[ch])
        builds[ch].sort(key=lambda b: b[0]["published"], reverse=True)
        kept = 0
        for i, (m, hashes) in enumerate(builds[ch]):
            if ch not in PRUNED_CHANNELS or i < KEEP_BUILDS or m["version"] == serving[ch]["version"]:
                kept += 1
                keep |= hashes
            else:
                old.append(m)
                keep |= hashes - {f["sha256"] for f in m["files"]}  # its news pictures
        summary.append("%s: %d builds, keeping %d" % (CHANNEL_NAMES[ch], len(builds[ch]), kept))
    going = {}
    for m in old:
        for f in m["files"]:
            if f["sha256"] not in keep and object_key(f["sha256"]) in stored:
                going.setdefault(f["sha256"], (m["version"], f["path"]))
    return going, summary


def just_published(cfg, channel):
    """The keys the build a channel serves now put up."""
    import replay_archive  # here, because it imports this file
    cp = channel_path(cfg, channel)
    m, hashes = read_build(cfg, "channels/%s/manifest.json" % cp, "what %s serves now" % CHANNEL_NAMES[channel])
    return {object_key(h) for h in hashes} | {
        "channels/%s/manifest.json" % cp, "channels/%s/history/%s.json" % (cp, m["version"]),
        replay_archive.index_key(cfg, channel)}


def cmd_prune(args, cfg):
    """Deletes the files of old DEV and Voyager Test builds. Their records stay
    (they are tiny); rollback refuses a build whose files are gone. Prints no
    hashes and no channel addresses: DEV is private and Actions logs are not."""
    if not args.delete:
        prune(args, cfg)
        return
    if pruning(cfg):
        sys.exit("Stopped, nothing deleted: another clean-up is running.")
    since = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    put(cfg, PRUNING, json.dumps({"since": since}).encode("utf-8"), "application/json", no_cache=True)
    try:
        prune(args, cfg)
    finally:
        remove_note(cfg, PRUNING)


def list_store(cfg):
    records = list_keys(cfg, "channels/")
    records.pop(PRUNING, None)
    return list_keys(cfg, "objects/"), records


def prune(args, cfg):
    # Publishes that start from here on wait, but only PRUNE_LIMIT.
    deadline = time.monotonic() + PRUNE_LIMIT.total_seconds() - 120
    stored, records = list_store(cfg)
    going, summary = plan_prune(cfg, stored, records)
    size = {h: stored[object_key(h)][0] for h in going}
    total = sum(s for s, _ in stored.values())
    for line in summary:
        print(line)
    for h, (version, path) in going.items():
        print("  %s %s (%.1f MB)" % (version, path, size[h] / 1e6))
    print("%s %d of %d stored build files, %.2f of %.2f GB." % (
        "To delete:" if args.delete else "Would delete", len(going), len(stored),
        sum(size.values()) / 1e9, total / 1e9))

    stops = []
    since = datetime.datetime.now(datetime.timezone.utc) - QUIET
    recent = {k for k, (_, when) in {**stored, **records}.items() if when > since}
    if args.after_publish:
        recent -= just_published(cfg, args.after_publish)
    if recent:
        stops.append("%d files are less than an hour old, so a publish may be running. Try again later." % len(recent))
    if not args.allow_large and (len(going) > MAX_SHARE * len(stored) or sum(size.values()) > MAX_SHARE * total):
        stops.append("That is more than %d%% of what is stored. If it is right, add --allow-large." % (MAX_SHARE * 100))
    if not args.delete:
        for stop in stops:
            print("With --delete this would stop: " + stop)
        print("Dry run: nothing was deleted.")
        return
    if stops:
        sys.exit("Stopped, nothing deleted: " + " ".join(stops))
    if list_store(cfg) != (stored, records):
        sys.exit("Stopped, nothing deleted: something was published just now. Try again later.")
    for done, h in enumerate(going):
        if time.monotonic() > deadline:
            sys.exit("Deleting took too long and stopped after %d of %d files. Run it again to go on." % (done, len(going)))
        status, _ = s3_request(cfg, "DELETE", object_key(h))
        if status not in (200, 204, 404):
            sys.exit("Deleting stopped after %d files (HTTP %s). Run it again to go on." % (done, status))
    print("Deleted %d files." % len(going))


def cmd_remove(args, cfg):
    """Deletes single records under channels/, like those left at the old DEV
    address after the tester code changed. Never what a channel uses now."""
    current = tuple("channels/%s/" % channel_path(cfg, ch) for ch in CHANNELS)
    for key in args.keys:
        if not key.startswith("channels/") or key.startswith(current) or ".." in key.split("/"):
            sys.exit("Only records under an old channels/ address can be removed: %s" % key)
    for key in args.keys:
        status, _ = s3_request(cfg, "DELETE", key)
        if status not in (200, 204, 404):
            sys.exit("Could not remove %s (HTTP %s)." % (key, status))
        print("Removed %s" % key)


def main(argv=None):
    p = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    p.add_argument("--env-file", default=DEFAULT_ENV_FILE)
    sub = p.add_subparsers(dest="cmd", required=True)
    b = sub.add_parser("build", help="publish a game build to a channel")
    b.add_argument("--channel", required=True, choices=CHANNELS)
    b.add_argument("--dir", required=True, help="the exported build folder")
    b.add_argument("--exe", required=True, help="the exe to launch, relative to --dir")
    b.add_argument("--version")
    b.add_argument("--notes", help="patch notes JSON; its newest entries and news page show in the launcher")
    b.add_argument("--exclude", action="append", help="extra glob to leave out (repeatable)")
    b.add_argument("--live-approved", action="store_true")
    b.add_argument("--dry-run", action="store_true")
    l = sub.add_parser("launcher", help="publish a new launcher exe (players self-update)")
    l.add_argument("--file", required=True)
    l.add_argument("--app", choices=("launcher", "spectator", "replays"), default="launcher", help="which app the exe is")
    l.add_argument("--version", required=True, help="app version, for example 1.1.0")
    l.add_argument("--dry-run", action="store_true")
    l.add_argument("--rollback", action="store_true", help="allow an older app version")
    l.add_argument("--skip-if-same", action="store_true",
                   help="do nothing when latest.json already has this --version")
    r = sub.add_parser("rollback", help="serve an earlier published build again")
    r.add_argument("--channel", required=True, choices=CHANNELS)
    r.add_argument("--version", required=True)
    r.add_argument("--live-approved", action="store_true")
    sub.add_parser("status", help="show what each channel serves")
    n = sub.add_parser("next-build", help="print the next build number toward a patch (DEV builds are <patch>.<n>)")
    n.add_argument("--channel", required=True, choices=CHANNELS)
    n.add_argument("--patch", required=True, help='the patch number, like "0.16"')
    d = sub.add_parser("prune", help="show what old DEV and Voyager Test builds take up, or delete their files")
    d.add_argument("--delete", action="store_true", help="really delete (without it nothing is)")
    d.add_argument("--allow-large", action="store_true", help="allow deleting more than half of what is stored")
    d.add_argument("--after-publish", choices=CHANNELS,
                   help="this channel's newest build has just gone up, so its new files don't mean a publish is running")
    x = sub.add_parser("remove", help="delete records under an old channels/ address")
    x.add_argument("keys", nargs="+")
    args = p.parse_args(argv)
    if getattr(args, "dry_run", False) and args.cmd == "build":
        cfg = None
        try:
            cfg = load_config(args.env_file)
        except SystemExit:
            pass
        return cmd_build(args, cfg)
    cfg = load_config(args.env_file)
    {"build": cmd_build, "launcher": cmd_launcher, "rollback": cmd_rollback, "status": cmd_status,
     "next-build": cmd_next_build, "prune": cmd_prune, "remove": cmd_remove}[args.cmd](args, cfg)


if __name__ == "__main__":
    main()
