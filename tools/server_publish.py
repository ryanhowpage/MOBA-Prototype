#!/usr/bin/env python3
"""Publish server builds and setup files where the game servers download them.

The servers can't sign in to GitHub, so with a private repository they need
another place to read from. They use the launcher's storage (see
launcher_publish.py for the bucket and its keys), under an address nobody can
guess:

  servers/<code>/<main|beta|event>/MOBA.x86_64          the newest build
  servers/<code>/<main|beta|event>/MOBA.x86_64.sha256   goes up last
  servers/<code>/setup/<main|dev>/<file>                deploy/server/ scripts
  servers/<code>/accounts/<file>                        the account service

Relay Design Tools (tools/design_app) needs the same once the repository is
private, so its pages and exe go to an address of their own:

  design/<another code>/index.html, manifest.json, ...  what the app and the iPad read
  design/<another code>/RelayDesignTools.exe            the download

The files are readable by anyone who has the address, so the code is kept like
a password: never commit it, print it in a log or post it. It is worked out
from the storage's secret key, so there is nothing extra to store. If that key
is ever replaced, first set the Actions secret RELAY_SERVER_CODE to the old
code; otherwise every server keeps checking an address that no longer updates.

Usage (keys as in launcher_publish.py):
  python tools/server_publish.py base                  the address, for setting up a server
  python tools/server_publish.py build --instance beta --file build/linux/MOBA.x86_64
  python tools/server_publish.py setup --ref main
  python tools/server_publish.py accounts --dir dist
  python tools/server_publish.py design-base           the Design Tools address
  python tools/server_publish.py design --dir tools/design_app/app/seed --exe RelayDesignTools.exe
"""

import argparse
import hashlib
import hmac
import json
import os
import re
import sys
import urllib.error
import urllib.request

import launcher_publish as storage

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
INSTANCES = ("main", "beta", "event")
TEXT = "text/plain; charset=utf-8"
PAGE_TYPES = {".html": "text/html; charset=utf-8", ".js": "text/javascript; charset=utf-8",
              ".json": "application/json", ".webmanifest": "application/manifest+json", ".png": "image/png",
              ".css": "text/css; charset=utf-8", ".woff2": "font/woff2", ".svg": "image/svg+xml",
              ".webp": "image/webp", ".jpg": "image/jpeg"}


def server_code(cfg):
    code = os.environ.get("RELAY_SERVER_CODE", "").strip()
    if not code:
        key = cfg.get("secret", "local test")
        code = hmac.new(key.encode("utf-8"), b"relay server files", hashlib.sha256).hexdigest()[:20]
    if not re.fullmatch(r"[a-z0-9]{16,64}", code):
        sys.exit("RELAY_SERVER_CODE must be 16 to 64 lowercase letters or digits.")
    if os.environ.get("GITHUB_ACTIONS"):
        print("::add-mask::" + code, flush=True)  # GitHub hides it in the rest of the log
    return code


def design_prefix(cfg):
    """Design Tools has its own code: whoever has its link can't work out the servers' one."""
    code = hmac.new(server_code(cfg).encode("ascii"), b"relay design tools", hashlib.sha256).hexdigest()[:20]
    if os.environ.get("GITHUB_ACTIONS"):
        print("::add-mask::" + code, flush=True)
    return "design/" + code


def anonymous_get(url):
    """What a server sees: the status and body without any keys."""
    try:
        with urllib.request.urlopen(url, timeout=60) as r:
            return r.status or 200, r.read()
    except urllib.error.HTTPError as e:
        return e.code, b""


def setup_files():
    """Every file a server downloads while it is set up: name -> path."""
    folder = os.path.join(REPO, "deploy", "server")
    files = {n: os.path.join(folder, n) for n in sorted(os.listdir(folder))
             if os.path.isfile(os.path.join(folder, n)) and not n.startswith("test_") and not n.endswith(".md")}
    files["server_capacity.sh"] = os.path.join(REPO, "tools", "loadtest", "server_capacity.sh")
    return files


def cmd_base(args, cfg, prefix):
    print(storage.public_base(cfg) + prefix)


def cmd_build(args, cfg, prefix):
    sha = storage.sha256_file(args.file)
    key = "%s/%s/MOBA.x86_64" % (prefix, args.instance)
    line = ("%s  MOBA.x86_64\n" % sha).encode("ascii")
    # The build first, its checksum last: a server only acts on a new checksum.
    storage.put(cfg, key, args.file, "application/octet-stream", body_sha=sha, no_cache=True)
    storage.put(cfg, key + ".sha256", line, TEXT, no_cache=True)
    status, body = anonymous_get(storage.public_base(cfg) + key + ".sha256")
    if body != line:
        sys.exit("The %s build is uploaded, but a server can't read its checksum (HTTP %d)." % (args.instance, status))
    print("Published the %s server build %s." % (args.instance, sha[:12]))


def cmd_setup(args, cfg, prefix):
    files = setup_files()
    for name, path in files.items():
        with open(path, "rb") as f:
            storage.put(cfg, "%s/setup/%s/%s" % (prefix, args.ref, name), f.read(), TEXT, no_cache=True)
    if not cfg.get("local"):
        # The address is only private while nobody can list the bucket.
        status, _ = anonymous_get(storage.public_base(cfg))
        if status == 200:
            sys.exit("Anyone can list the storage bucket, so the server address isn't private. Turn public listing off.")
    print("Published %d setup files for %s." % (len(files), args.ref))


def cmd_accounts(args, cfg, prefix):
    """The built service in --dir plus deploy/accounts/. The checksum goes up
    last: the account server only installs a binary that matches it."""
    folder = os.path.join(REPO, "deploy", "accounts")
    paths = [os.path.join(folder, n) for n in sorted(os.listdir(folder))]
    paths += [os.path.join(args.dir, n) for n in ("relay-accounts", "secrets.sealed", "relay-accounts.sha256")]
    for path in paths:
        name = os.path.basename(path)
        if name == "secrets.sealed" and not os.path.exists(path):
            continue  # a release may leave it out; the server keeps the one it has
        kind = "application/octet-stream" if name in ("relay-accounts", "secrets.sealed") else TEXT
        storage.put(cfg, "%s/accounts/%s" % (prefix, name), path, kind, no_cache=True)
    print("Published the account service (%d files)." % len(paths))


def cmd_design_base(args, cfg, prefix):
    print(storage.public_base(cfg) + design_prefix(cfg) + "/")


def cmd_design(args, cfg, prefix):
    """Only the pages that changed go up, and manifest.json last: the app and
    the web version check every file against it."""
    base = design_prefix(cfg)
    with open(os.path.join(args.dir, "manifest.json"), "rb") as f:
        manifest = f.read()
    old = (storage.get_json(cfg, base + "/manifest.json") or {}).get("files", {})
    sent = 0
    for name, info in json.loads(manifest)["files"].items():
        if old.get(name, {}).get("sha256") != info["sha256"]:
            kind = PAGE_TYPES.get(os.path.splitext(name)[1], "application/octet-stream")
            storage.put(cfg, "%s/%s" % (base, name), os.path.join(args.dir, *name.split("/")), kind, no_cache=True)
            sent += 1
    storage.put(cfg, base + "/manifest.json", manifest, PAGE_TYPES[".json"], no_cache=True)
    if args.exe:
        storage.put(cfg, base + "/RelayDesignTools.exe", args.exe, "application/octet-stream", no_cache=True)
    print("Published Design Tools: %d changed pages." % sent)


def main(argv=None):
    p = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    p.add_argument("--env-file", default=storage.DEFAULT_ENV_FILE)
    sub = p.add_subparsers(dest="cmd", required=True)
    sub.add_parser("base", help="print the private address servers download from")
    b = sub.add_parser("build", help="publish a server build")
    b.add_argument("--instance", required=True, choices=INSTANCES)
    b.add_argument("--file", required=True)
    s = sub.add_parser("setup", help="publish the setup files in deploy/server/")
    s.add_argument("--ref", required=True, choices=("main", "dev"))
    a = sub.add_parser("accounts", help="publish the account service")
    a.add_argument("--dir", required=True, help="folder with relay-accounts and relay-accounts.sha256")
    sub.add_parser("design-base", help="print the private address of Design Tools")
    d = sub.add_parser("design", help="publish the Design Tools pages")
    d.add_argument("--dir", required=True, help="the generated pages, with manifest.json")
    d.add_argument("--exe", help="also publish this RelayDesignTools.exe")
    args = p.parse_args(argv)
    cfg = storage.load_config(args.env_file)
    prefix = "servers/" + server_code(cfg)
    {"base": cmd_base, "build": cmd_build, "setup": cmd_setup, "accounts": cmd_accounts,
     "design-base": cmd_design_base, "design": cmd_design}[args.cmd](args, cfg, prefix)


if __name__ == "__main__":
    main()
