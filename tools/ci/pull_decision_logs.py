#!/usr/bin/env python3
"""Pull a server's new anonymous decision logs (.dlog) into one zip.

The server's replay share (net/replay_share.gd) lists /dlogs and serves
/dlogs/<name> only with the referee password in an X-Relay-Key header
(read here from the RELAY_KEY environment variable, never an argument).

Writes into --out:
  dlogs-<UTC yyyyMMdd-HHmmss>.zip   the logs not pulled before (stored, not
                                    recompressed: .dlog chunks are zstd)
  pulled.txt                        every log name pulled so far, one a line
  README.md                         what the folder is
and deletes dlogs-*.zip older than --keep-days (pulled.txt keeps their names).

Used by .github/workflows/pull-decision-logs.yml. Standard library only.
"""

import argparse
import datetime as dt
import http.client
import json
import os
import re
import ssl
import sys
import time
import zipfile

NAME = re.compile(r"^replay_[A-Za-z0-9_\-]+\.dlog$")
ZIP_NAME = re.compile(r"^dlogs-(\d{8})-(\d{6})\.zip$")
README = """# DEV server decision logs (fight-v1 training)

Anonymous bot-training decision logs (.dlog, core/decision_log.gd) from the DEV
server's --decision-log, pulled by MOBA-Prototype's "Pull DEV decision logs"
workflow over authenticated HTTPS on manual dispatch. Gameplay numbers only:
no names or chat.

- `dlogs-<UTC time>.zip`: the logs new since the previous pull. Unzip all of
  them into one folder (for example logs/fight-v1-server/) for training.
- `pulled.txt`: every log name pulled so far.
- Zips older than 14 days are removed from the tree (git history keeps them).
"""


def get(host, port, path, key, timeout=30):
    conn = http.client.HTTPSConnection(host, port, timeout=timeout)
    try:
        conn.request("GET", path, headers={"X-Relay-Key": key})
        r = conn.getresponse()
        return r.status, r.read()
    finally:
        conn.close()


def list_logs(host, port, key, wait):
    """The server's finished logs, waiting up to `wait` s for the share."""
    deadline = time.time() + wait
    while True:
        try:
            status, body = get(host, port, "/dlogs", key)
            if status == 200:
                rows = json.loads(body.decode("utf-8"))
                return [r for r in rows if NAME.match(str(r.get("name", "")))]
            why = f"HTTP {status}"
        except ssl.SSLError:
            raise  # TLS failures require operator attention.
        except (OSError, http.client.HTTPException, ValueError) as e:
            why = type(e).__name__
        if time.time() >= deadline:
            return why
        print(f"Share not answering /dlogs yet ({why}); retrying in 60 s")
        time.sleep(60)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--host", required=True)
    ap.add_argument("--port", type=int, required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--keep-days", type=int, default=14)
    ap.add_argument("--wait", type=int, default=120, help="seconds to wait for the share")
    a = ap.parse_args()
    key = os.environ.get("RELAY_KEY", "")
    if not key:
        sys.exit("RELAY_KEY is not set")

    os.makedirs(a.out, exist_ok=True)
    with open(os.path.join(a.out, "README.md"), "w", encoding="utf-8") as f:
        f.write(README)
    pulled_path = os.path.join(a.out, "pulled.txt")
    pulled = set()
    if os.path.exists(pulled_path):
        with open(pulled_path, encoding="utf-8") as f:
            pulled = {line.strip() for line in f if line.strip()}

    now = dt.datetime.now(dt.timezone.utc)
    for name in os.listdir(a.out):
        m = ZIP_NAME.match(name)
        if m:
            made = dt.datetime.strptime(m.group(1) + m.group(2), "%Y%m%d%H%M%S").replace(tzinfo=dt.timezone.utc)
            if now - made > dt.timedelta(days=a.keep_days):
                os.remove(os.path.join(a.out, name))
                print(f"Removed old {name}")

    rows = list_logs(a.host, a.port, key, a.wait)
    if isinstance(rows, str):
        # The box may be mid-install or the build may predate /dlogs: not an error.
        print(f"::warning::DEV server share did not list decision logs ({rows}); nothing pulled")
        return 0
    new = [r for r in rows if r["name"] not in pulled]
    print(f"Server lists {len(rows)} decision log(s), {len(new)} new")
    if not rows:
        # Replays but no logs means the box runs without --decision-log.
        try:
            status, body = get(a.host, a.port, "/replays", key)
            replays = len(json.loads(body.decode("utf-8"))) if status == 200 else -1
        except (OSError, http.client.HTTPException, ValueError):
            replays = -1
        print(f"Server lists {replays} replay(s)")
        if replays > 0:
            print("::warning::The DEV server has replays but no decision logs: is --decision-log in its EXTRA_ARGS?")
    if not new:
        return 0

    zip_path = os.path.join(a.out, now.strftime("dlogs-%Y%m%d-%H%M%S.zip"))
    got = []
    total = 0
    with zipfile.ZipFile(zip_path, "w", compression=zipfile.ZIP_STORED) as z:
        for r in sorted(new, key=lambda r: r["name"]):
            try:
                status, body = get(a.host, a.port, "/dlogs/" + r["name"], key, timeout=120)
            except (OSError, http.client.HTTPException) as e:
                print(f"::warning::{r['name']}: {type(e).__name__}")
                continue
            if status != 200 or len(body) != int(r.get("bytes", -1)):
                print(f"::warning::{r['name']}: HTTP {status}, {len(body)} of {r.get('bytes')} bytes; skipped")
                continue
            z.writestr(r["name"], body)
            got.append(r["name"])
            total += len(body)
    if not got:
        os.remove(zip_path)
        print("::warning::No decision log downloaded")
        return 0
    with open(pulled_path, "a", encoding="utf-8") as f:
        for n in got:
            f.write(n + "\n")
    print(f"::notice::Pulled {len(got)} decision log(s), {total / 1e6:.1f} MB, into {os.path.basename(zip_path)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
