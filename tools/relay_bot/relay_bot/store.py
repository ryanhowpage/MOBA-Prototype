"""Small key/value store (SQLite) for state the bot must keep across restarts:
channel choices, last-seen build versions, announced patch notes, feedback cursor."""
from __future__ import annotations

import json
import pathlib
import sqlite3
import threading


class Store:
    def __init__(self, path: str | pathlib.Path):
        pathlib.Path(path).parent.mkdir(parents=True, exist_ok=True)
        self._db = sqlite3.connect(str(path), check_same_thread=False)
        self._lock = threading.Lock()
        with self._lock:
            self._db.execute("CREATE TABLE IF NOT EXISTS kv (k TEXT PRIMARY KEY, v TEXT NOT NULL)")
            self._db.commit()

    def get(self, key: str, default=None):
        with self._lock:
            row = self._db.execute("SELECT v FROM kv WHERE k = ?", (key,)).fetchone()
        return json.loads(row[0]) if row else default

    def set(self, key: str, value) -> None:
        with self._lock:
            self._db.execute("INSERT INTO kv (k, v) VALUES (?, ?) ON CONFLICT(k) DO UPDATE SET v = excluded.v",
                             (key, json.dumps(value)))
            self._db.commit()

    def items(self, prefix: str) -> dict:
        with self._lock:
            rows = self._db.execute("SELECT k, v FROM kv WHERE k LIKE ?", (prefix + "%",)).fetchall()
        return {k[len(prefix):]: json.loads(v) for k, v in rows}
