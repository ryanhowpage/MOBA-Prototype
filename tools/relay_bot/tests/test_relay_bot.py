"""Unit tests for Relay Keeper (no Discord connection). Run from tools/relay_bot:
    python -m unittest discover -s tests
"""
from contextlib import ExitStack
import pathlib
import subprocess
import sys
import tempfile
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1]))

from relay_bot import formatting as fm  # noqa: E402
from relay_bot.mailbox import Mailbox, routed_purpose, scan_ops, scan_outbox  # noqa: E402
from relay_bot.store import Store  # noqa: E402


class FormatTests(unittest.TestCase):
    def test_groups_live_beta_other(self):
        out = fm.format_items(["BETA: Cooldowns tick while dead\nLIVE: Server updated", "- note without tag"])
        self.assertEqual(out, "\n".join([fm.LIVE_HEADER, "- Server updated", fm.DEV_HEADER,
                                         "- Cooldowns tick while dead", fm.OTHER_HEADER, "- note without tag"]))

    def test_splits_mixed_line_and_emoji_markers(self):
        out = fm.format_items(["\U0001F9EA BETA: one \U0001F680 LIVE: two"])
        self.assertIn("- one", out)
        self.assertIn("- two", out)
        self.assertLess(out.index(fm.LIVE_HEADER), out.index(fm.DEV_HEADER))

    def test_merges_files(self):
        out = fm.format_items(["DEV: c", "BETA: d"])
        self.assertEqual(out, "\n".join([fm.DEV_HEADER, "- c", "- d"]))
        out = fm.format_items(["BETA: a", "BETA: b"])
        self.assertEqual(out.count(fm.DEV_HEADER), 1)

    def test_no_mass_pings(self):
        out = fm.format_items(["BETA: hi @everyone and <@123> and @here"])
        self.assertNotIn("@everyone", out)
        self.assertNotIn("<@123>", out)
        self.assertNotIn("@here", out)

    def test_report_text(self):
        embed = {"title": "Bug report", "description": "Shop froze\nafter buying @everyone",
                 "fields": [{"name": "From", "value": "Willard"}, {"name": "CPU", "value": "x"},
                            {"name": "Game version", "value": "0.1 (commit abc)"}]}
        t = fm.report_text([embed])
        self.assertTrue(t.startswith("[in-game Bug report] Shop froze / after buying"))
        self.assertIn("From: Willard; Game version: 0.1 (commit abc)", t)
        self.assertNotIn("CPU", t)
        self.assertNotIn("@everyone", t)

    def test_split_post(self):
        text = "\n".join(f"- line {i} " + "x" * 50 for i in range(100))
        chunks = fm.split_post(text, 500)
        self.assertTrue(all(len(c) <= 500 for c in chunks))
        self.assertEqual("\n".join(chunks), text)
        self.assertTrue(all(len(c) <= 100 for c in fm.split_post("y" * 450, 100)))

    def test_new_entries_and_announcement(self):
        notes = [{"date": "2026-12-01", "title": "New", "notes": ["Bug fix: a"]},
                 {"date": "2026-11-30", "title": "Old", "notes": ["b"]}]
        seen = fm.note_keys([notes[1]])
        fresh = fm.new_entries(notes, seen)
        self.assertEqual([e["title"] for e in fresh], ["New"])
        text = fm.build_announcement("beta", {"version": "beta-20261201-1200"}, fresh, "https://x/launcher.exe")
        self.assertIn("DEV build beta-20261201-1200", text)
        self.assertIn("- Bug fix: a", text)
        self.assertNotIn("Old", text)


class OutboxTests(unittest.TestCase):
    def test_scan(self):
        with tempfile.TemporaryDirectory() as d:
            ob = pathlib.Path(d)
            for n in ["20261130-1-a.txt", "20261130-2-status.txt", "20261130-3-x.pdf", "20261130-3-x.pdf.caption",
                      "20261130-4-y.png", ".keep"]:
                (ob / n).write_text("t")
            b = scan_outbox(ob)
            self.assertEqual([p.name for p in b.items], ["20261130-1-a.txt"])
            self.assertEqual([p.name for p in b.statuses], ["20261130-2-status.txt"])
            self.assertEqual([(f.name, c.name if c else None) for f, c in b.attachments],
                             [("20261130-3-x.pdf", "20261130-3-x.pdf.caption"), ("20261130-4-y.png", None)])

    def test_channel_sidecars_bypass_digest_and_status_grouping(self):
        with tempfile.TemporaryDirectory() as d:
            outbox = pathlib.Path(d)
            for name, purpose in [("release.txt", "beta_builds"), ("notice-status.txt", "updates"),
                                  ("bad.txt", "feedback")]:
                post = outbox / name
                post.write_text("DEV: Download")
                post.with_suffix(".txt.channel").write_text(purpose + "\n")
            batch = scan_outbox(outbox)
            self.assertEqual(batch.items, [])
            self.assertEqual(batch.statuses, [])
            self.assertEqual([p.name for p, _ in batch.routed], ["bad.txt", "notice-status.txt", "release.txt"])
            with self.assertRaises(ValueError):
                routed_purpose(batch.routed[0][1])
            self.assertEqual([routed_purpose(s) for _, s in batch.routed[1:]], ["updates", "beta_builds"])

    def test_routed_delivery_without_updates_channel(self):
        import asyncio
        from types import SimpleNamespace
        from unittest.mock import AsyncMock
        from relay_bot.bot import RelayKeeper
        with tempfile.TemporaryDirectory() as d:
            mailbox = Mailbox(d, "")
            mailbox.outbox.mkdir()
            body = "DEV: Download the release"
            for name, purpose in [("release", "beta_builds"), ("bad", "unknown")]:
                mailbox.write(f"outbox/{name}.txt", body)
                mailbox.write(f"outbox/{name}.txt.channel", purpose)
            mailbox.write("outbox/digest.txt", "DEV: Regular update")
            target = object()
            bot = SimpleNamespace(mailbox=mailbox, store={}, channel_for={"beta_builds": target}.get,
                                  send_text=AsyncMock(return_value=[SimpleNamespace(jump_url="link")]))
            self.assertEqual(asyncio.run(RelayKeeper.process_outbox(bot)), 2)
            bot.send_text.assert_awaited_once_with(target, body, ping=False)
            self.assertEqual([p.name for p in mailbox.outbox.iterdir()], ["digest.txt"])
            self.assertTrue((mailbox.path / "sent/release.txt.channel").exists())
            self.assertTrue((mailbox.path / "failed/bad.txt.channel").exists())
            self.assertIn("channel sidecar", (mailbox.path / "failed/bad.txt.result").read_text())

    def test_scheduled_attachment_waits(self):
        import datetime as dt
        with tempfile.TemporaryDirectory() as d:
            ob = pathlib.Path(d)
            for n in ["20261205-220000-trailer.mp4", "20261205-220000-trailer.mp4.caption", "20261201-120000-a.png"]:
                (ob / n).write_text("t")
            utc = dt.timezone.utc
            before = scan_outbox(ob, dt.datetime(2026, 12, 5, 21, 59, tzinfo=utc))
            self.assertEqual([f.name for f, _ in before.attachments], ["20261201-120000-a.png"])
            after = scan_outbox(ob, dt.datetime(2026, 12, 5, 22, 0, tzinfo=utc))
            self.assertEqual([(f.name, c.name if c else None) for f, c in after.attachments],
                             [("20261201-120000-a.png", None),
                              ("20261205-220000-trailer.mp4", "20261205-220000-trailer.mp4.caption")])

    def test_scan_ops(self):
        with tempfile.TemporaryDirectory() as d:
            ops = pathlib.Path(d)
            (ops / "1-a.json").write_text('{"op": "create_channel", "name": "website"}')
            (ops / "2-b.json").write_text("not json")
            (ops / "3-c.txt").write_text("ignored")
            got = scan_ops(ops)
            self.assertEqual([p.name for p, _ in got], ["1-a.json", "2-b.json"])
            self.assertEqual(got[0][1]["name"], "website")
            self.assertIsInstance(got[1][1], Exception)

    def test_service_is_installed_only_at_setup(self):
        deploy = pathlib.Path(__file__).resolve().parents[3] / "deploy/relay-bot"
        setup = (deploy / "cloud-init.sh").read_text()
        unit = setup.split("<<'UNIT'\n", 1)[1].split("\nUNIT\n", 1)[0]
        self.assertEqual(unit, (deploy / "relay-bot.service").read_text().strip())
        rule = setup.split("<<'SUDO'\n", 1)[1].split("\nSUDO\n", 1)[0]
        self.assertEqual(rule, "relaybot ALL=(root) NOPASSWD: /usr/bin/systemctl restart relay-bot")
        release = (deploy / "install-release.sh").read_text()
        self.assertNotIn("relay-bot.service", release)
        self.assertNotIn("daemon-reload", release)
        check = next(line for line in release.splitlines() if "Logged in as" in line)
        pipeline = check.split("|", 1)[1].split("; then", 1)[0]
        subprocess.run(["bash", "-o", "pipefail", "-c", "(echo 'Logged in as'; seq 100000) |" + pipeline],
                       check=True, capture_output=True)

    def test_git_round_trip(self):
        """Pull, move a file to sent/, push: against a local bare repo standing in for GitHub."""
        with tempfile.TemporaryDirectory() as d:
            d = pathlib.Path(d)
            run = lambda *a, cwd=None: subprocess.run(a, cwd=cwd, check=True, capture_output=True)  # noqa: E731
            run("git", "init", "-q", "--bare", "-b", "main", str(d / "remote.git"))
            run("git", "clone", "-q", str(d / "remote.git"), str(d / "thread"))
            (d / "thread" / "outbox").mkdir()
            (d / "thread" / "outbox" / "1-a.txt").write_text("BETA: hello")
            run("git", "-c", "user.name=t", "-c", "user.email=t@t", "-C", str(d / "thread"), "add", "-A")
            run("git", "-c", "user.name=t", "-c", "user.email=t@t", "-C", str(d / "thread"), "commit", "-qm", "x")
            run("git", "-C", str(d / "thread"), "push", "-q", "origin", "HEAD:main")
            mb = Mailbox(d / "bot" / "mailbox", str(d / "remote.git"))
            mb.pull()
            b = scan_outbox(mb.outbox)
            self.assertEqual(len(b.items), 1)
            mb.move(b.items[0], "sent", "https://discord.com/x")
            mb.heartbeat({"version": "test"})
            # Retry a locally committed move on an otherwise quiet poll.
            mb._git("add", "-A")
            mb._git("commit", "-qm", "posted")
            self.assertTrue(mb.push("retry"))
            self.assertFalse(mb.push("nothing"))
            run("git", "-C", str(d / "thread"), "pull", "-q", "origin", "main")
            self.assertTrue((d / "thread" / "sent" / "1-a.txt").exists())
            self.assertFalse((d / "thread" / "outbox" / "1-a.txt").exists())
            self.assertTrue((d / "thread" / "status" / "heartbeat.json").exists())

    def test_conflicts_and_restarts_never_repeat_a_post(self):
        """The bot's moves survive edits by a thread to the same files, and a stop before the commit."""
        with tempfile.TemporaryDirectory() as d:
            d = pathlib.Path(d)
            t = d / "thread"
            who = ("-c", "user.name=t", "-c", "user.email=t@t")
            git = lambda *a: subprocess.run(["git", *who, "-C", str(t), *a], check=True, capture_output=True)  # noqa: E731
            subprocess.run(["git", "init", "-q", "--bare", "-b", "main", str(d / "remote.git")], check=True)
            subprocess.run(["git", "clone", "-q", str(d / "remote.git"), str(t)], check=True, capture_output=True)

            def thread(files):
                git("pull", "-q", "--rebase", "origin", "main") if (t / "sent").exists() else None
                for rel, text in files.items():
                    (t / rel).parent.mkdir(exist_ok=True)
                    (t / rel).write_text(text) if text is not None else (t / rel).unlink()
                git("add", "-A")
                git("commit", "-qm", "thread")
                git("push", "-q", "origin", "HEAD:main")

            thread({"sent/0.txt": "x", "outbox/1-a.txt": "first", "outbox/2-b.txt": "b", "outbox/3-c.txt": "c",
                    "ops/5.json": "a", "feedback/day.md": "old\n"})
            mb = Mailbox(d / "bot" / "mailbox", f"file://{d / 'remote.git'}")
            mb.pull()
            # Posted and committed, but the push never got through. Meanwhile a thread changes the same files.
            mb.move(mb.outbox / "1-a.txt", "sent", "https://discord.com/1")
            mb.move(mb.outbox / "2-b.txt", "sent", "https://discord.com/2")
            (mb.path / "ops/5.json").unlink()
            mb.write("feedback/day.md", "bot\n", True)
            mb._commit("posted")
            thread({"outbox/1-a.txt": "edited", "outbox/2-b.txt": None, "outbox/4-d.txt": "new", "ops/5.json": "b",
                    "sent/2-b.txt": "thread", "feedback/day.md": "old\nthread\n"})
            # A restart between a post and its commit leaves the move uncommitted.
            mb.move(mb.outbox / "3-c.txt", "sent", "https://discord.com/3")
            with self.assertLogs("relay_bot.mailbox", level="WARNING"):
                mb.pull()
            self.assertEqual(sorted(p.name for p in mb.outbox.iterdir()), ["4-d.txt"])
            self.assertTrue((mb.path / "sent/1-a.txt.result").exists())
            self.assertFalse((mb.path / "ops/5.json").exists())
            self.assertEqual((mb.path / "sent/2-b.txt").read_text(), "b")
            self.assertIn("bot", (mb.path / "feedback/day.md").read_text())
            self.assertTrue(mb.push("later"))
            self.assertFalse(mb.push("nothing"))
            git("pull", "-q", "--rebase", "origin", "main")
            self.assertEqual(sorted(p.name for p in (t / "outbox").iterdir()), ["4-d.txt"])
            self.assertTrue((t / "sent/3-c.txt.result").exists())
            # Stopped in the middle of a rebase.
            mb.write("status/x.json", "bot")
            mb._commit("status")
            thread({"status/x.json": "thread"})
            mb._git("fetch", "origin", "main")
            self.assertNotEqual(mb._git("rebase", "origin/main", check=False).returncode, 0)
            with self.assertNoLogs("relay_bot.mailbox", level="ERROR"):
                mb.pull()
            self.assertEqual((mb.path / "status/x.json").read_text(), "bot")
            self.assertTrue(mb.push("last"))

    def test_only_the_bots_folders_are_copied(self):
        with tempfile.TemporaryDirectory() as d:
            d = pathlib.Path(d)
            remote, thread, copy = f"file://{d / 'remote.git'}", d / "thread", d / "bot" / "mailbox"

            def git(*a):
                return subprocess.run(["git", "-c", "user.name=t", "-c", "user.email=t@t", *a],
                                      check=True, capture_output=True, text=True).stdout

            def commit(**files):
                for name, text in files.items():
                    f = thread / name.replace("__", "/")
                    f.parent.mkdir(parents=True, exist_ok=True)
                    f.write_text(text)
                git("-C", str(thread), "add", "-A")
                git("-C", str(thread), "commit", "-qm", "x")
                git("-C", str(thread), "push", "-q", "origin", "HEAD:main")

            git("init", "-q", "--bare", "-b", "main", str(d / "remote.git"))
            git("-C", str(d / "remote.git"), "config", "uploadpack.allowFilter", "true")
            git("-C", str(d / "remote.git"), "config", "uploadpack.allowAnySHA1InWant", "true")
            git("clone", "-q", remote, str(thread))
            commit(outbox__one="LIVE: one", config__avatar="png", agents__movie="m" * 9000)
            git("clone", "-q", "--depth", "50", remote, str(copy))  # a full copy, as the bot used to make

            mb = Mailbox(copy, remote)
            (mb.outbox / "unsent").write_text("x")
            mb.pull()
            self.assertTrue((copy / "agents").exists())  # not swapped while something waits to be pushed
            (mb.outbox / "unsent").unlink()
            mb.push("nothing waits any more")
            git("-C", str(thread), "pull", "-q", "origin", "main")
            mb.pull()
            self.assertFalse((copy / "agents").exists())
            self.assertFalse(copy.with_name("mailbox.new").exists())
            self.assertTrue((copy / "config" / "avatar").exists())

            # Another thread pushes first, moving a movie; the bot's own push still goes through.
            mb.move(mb.outbox / "one", "sent", "link")
            mb.heartbeat({"version": "test"})
            (thread / "agents" / "movie").rename(thread / "agents" / "moved")
            commit(agents__new="n" * 9000, outbox__two="LIVE: two")
            self.assertTrue(mb.push("posted"))
            mb.pull()
            self.assertEqual([p.name for p in mb.outbox.iterdir()], ["two"])
            missing = git("-C", str(copy), "rev-list", "--objects", "--missing=print", "HEAD").count("\n?")
            self.assertGreaterEqual(missing, 2)  # neither movie was ever downloaded
            git("-C", str(thread), "pull", "-q", "origin", "main")
            self.assertTrue((thread / "sent" / "one").exists())
            self.assertFalse((thread / "outbox" / "one").exists())
            self.assertTrue((thread / "agents" / "moved").exists())
            self.assertTrue((thread / "agents" / "new").exists())


class BuildPostTests(unittest.TestCase):
    def test_dev_builds_post_once_per_digest_interval(self):
        import asyncio
        import time
        from types import SimpleNamespace
        from unittest.mock import AsyncMock, Mock
        from relay_bot.bot import RelayKeeper

        class FakeStore(dict):
            set = dict.__setitem__

        # The menu keeps one entry per day, which grows and can be retitled.
        store = FakeStore({"build:beta": "0.18.1", "build:main": "0.17", "notes_seen:beta": ["2026-12-22|Morning"]})
        builds = {"main": {"version": "0.17"}, "launcher": None}
        bot = SimpleNamespace(store=store, current_builds=AsyncMock(return_value=builds), channel_for=lambda p: p,
                              post_replacing=AsyncMock(), cfg=SimpleNamespace(download_url="https://x"),
                              ok=Mock(), report=AsyncMock())

        def look(version, title, *lines):
            builds["beta"] = {"version": version, "notes": [{"date": "2026-12-22", "title": title, "notes": lines}]}
            asyncio.run(RelayKeeper.builds_loop.coro(bot))
            bot.report.assert_not_awaited()
            return bot.post_replacing.await_count

        def text():
            return bot.post_replacing.await_args.args[2]

        self.assertEqual(look("0.18.1", "Morning", "old"), 0)  # announced by the version before this one
        self.assertEqual(look("0.18.2", "Morning", "first", "old"), 1)
        self.assertIn("- first", text())
        self.assertNotIn("- old", text())
        self.assertEqual(look("0.18.3", "Morning", "second", "first", "old"), 1)
        self.assertEqual(look("0.18.4", "Evening", "third", "second", "first", "old"), 1)
        builds["main"] = {"version": "0.18"}
        self.assertEqual(look("0.18.4", "Evening", "third", "second", "first", "old"), 2)  # LIVE never waits
        store["build:beta:posted"] = time.time() - 25 * 3600
        self.assertEqual(look("0.18.4", "Evening", "third", "second", "first", "old"), 3)
        self.assertIn("0.18.4", text())
        self.assertIn("- third\n- second", text())
        self.assertNotIn("- first", text())


class TesterTests(unittest.TestCase):
    def test_dev_tester_role_sees_dev(self):
        from types import SimpleNamespace as NS
        from relay_bot.bot import is_tester

        def member(*roles):
            return NS(roles=[NS(name=r) for r in roles], guild_permissions=NS(manage_guild=False))

        for role in ("DEV Tester", "Tester", "Beta Tester"):
            self.assertTrue(is_tester(member("@everyone", role)), role)
        self.assertFalse(is_tester(member("@everyone", "Playtester")))
        self.assertFalse(is_tester(NS()))  # a user outside the server


class StoreTests(unittest.TestCase):
    def test_round_trip(self):
        with tempfile.TemporaryDirectory() as d, ExitStack() as cleanup:
            s = Store(pathlib.Path(d) / "s.db")
            cleanup.callback(s._db.close)
            s.set("channel:updates", 42)
            s.set("channel:builds", 7)
            reopened = Store(pathlib.Path(d) / "s.db")
            cleanup.callback(reopened._db.close)
            self.assertEqual(reopened.get("channel:updates"), 42)
            self.assertEqual(s.items("channel:"), {"updates": 42, "builds": 7})
            self.assertIsNone(s.get("missing"))


class LayoutTests(unittest.TestCase):
    def test_find_by_name_or_id(self):
        from types import SimpleNamespace as NS
        from relay_bot import layout
        items = [NS(id=11, name="General"), NS(id=22, name="patch-notes")]
        self.assertEqual(layout._find(items, "general").id, 11)
        self.assertEqual(layout._find(items, "#patch-notes").id, 22)
        self.assertEqual(layout._find(items, "22").name, "patch-notes")
        self.assertIsNone(layout._find(items, "nope"))


class ImportTests(unittest.TestCase):
    def test_bot_imports_and_registers_commands(self):
        import os
        os.environ.setdefault("DISCORD_BOT_TOKEN", "x")
        with tempfile.TemporaryDirectory() as d, ExitStack() as cleanup:
            os.environ["RELAY_BOT_DATA"] = d
            from relay_bot import bot as botmod, config
            b = botmod.RelayKeeper(config.load())
            cleanup.callback(b.store._db.close)
            names = {c.name for c in b.tree.get_commands()}
            self.assertEqual(names, {"download", "patchnotes", "status", "bot", "todo"})


class RetiredMatchBoardTests(unittest.IsolatedAsyncioTestCase):
    """The 5v5 sign-up board is gone (2026-12-27); a server that ran it still has its saved state."""

    async def test_leftover_state_and_old_op(self):
        import json
        import os
        from types import SimpleNamespace as NS
        from unittest.mock import AsyncMock, Mock, PropertyMock, patch
        from relay_bot import bot as botmod, config, layout
        with tempfile.TemporaryDirectory() as d, ExitStack() as cleanup, \
                patch.dict(os.environ, {"DISCORD_BOT_TOKEN": "x", "RELAY_BOT_DATA": d}):
            root = pathlib.Path(d)
            old = Store(root / "relay-bot.sqlite3")
            for key, value in {"channel:matches": 5, "channel:bot_log": 6, "match:board": 99, "match:build": "dev",
                               "match:state": {"lobby": {"n": 1, "players": [[1, "A"]], "wait": [], "ready": [],
                                                         "deadline": 1}, "matches": [], "next": 2}}.items():
                old.set(key, value)
            old._db.close()
            b = botmod.RelayKeeper(config.load())
            cleanup.callback(b.store._db.close)
            info = b.health_info()
            self.assertNotIn("matches", info["channels"])
            self.assertNotIn("matches", info["loops"])

            # An old request fails with a clear reason, and the requests after it still run.
            (root / "mailbox/ops").mkdir(parents=True)
            (root / "mailbox/ops/1-board.json").write_text(json.dumps({"op": "match_board", "channel": "x"}))
            (root / "mailbox/ops/2-digest.json").write_text(json.dumps({"op": "digest", "hours": 12}))
            with patch.object(botmod.RelayKeeper, "guild", new_callable=PropertyMock, return_value=Mock()):
                self.assertEqual(await b.process_ops(), 2)
            self.assertIn("unknown op 'match_board'",
                          (root / "mailbox/failed/1-board.json.result").read_text(encoding="utf-8"))
            self.assertTrue((root / "mailbox/sent/2-digest.json").exists())

            # The retired purpose no longer protects its channel; the bot's own channels stay protected.
            guild = NS(channels=[NS(id=5, name="old-signups", delete=AsyncMock()),
                                 NS(id=6, name="bot-log", delete=AsyncMock())])
            await layout.run_step(b, guild, {"do": "delete_channel", "channel": "old-signups"})
            guild.channels[0].delete.assert_awaited_once()
            with self.assertRaisesRegex(ValueError, "one of the bot's channels"):
                await layout.run_step(b, guild, {"do": "delete_channel", "channel": "bot-log"})
            guild.channels[1].delete.assert_not_awaited()


if __name__ == "__main__":
    unittest.main()


class HoldTests(unittest.TestCase):
    """Go-live holds (relay_bot/holds.py): the Main post waits for 12 AM ET Monday 12-07."""

    def setUp(self):
        import datetime as dt
        from relay_bot import holds
        self.dt, self.holds = dt, holds
        self.tmp = tempfile.TemporaryDirectory()
        self.store = Store(pathlib.Path(self.tmp.name) / "s.db")

    def tearDown(self):
        self.store._db.close()
        self.tmp.cleanup()

    def t(self, s):
        return self.holds.parse_time(s)

    def test_default_main_hold_is_midnight_eastern_monday(self):
        until = self.t(self.holds.DEFAULT_HOLDS["main"])
        eastern = until.astimezone(self.dt.timezone(self.dt.timedelta(hours=-5)))
        self.assertEqual((eastern.year, eastern.month, eastern.day, eastern.hour, eastern.minute), (2026, 12, 7, 0, 0))
        self.assertEqual(eastern.weekday(), 0)  # Monday

    def test_main_held_before_and_released_after(self):
        h = self.holds
        self.assertIsNotNone(h.hold_until(self.store, "main", self.t("2026-12-06T09:00:00Z")))  # Sunday after the merge
        self.assertIsNotNone(h.hold_until(self.store, "main", self.t("2026-12-07T04:59:59Z")))
        self.assertIsNone(h.hold_until(self.store, "main", self.t("2026-12-07T05:00:00Z")))
        self.assertIsNone(h.hold_until(self.store, "beta", self.t("2026-12-06T09:00:00Z")))
        self.assertIsNone(h.hold_until(self.store, "launcher", self.t("2026-12-06T09:00:00Z")))

    def test_hold_op_moves_and_lifts(self):
        h = self.holds
        self.assertEqual(h.set_hold(self.store, {"op": "hold", "item": "main", "until": "2026-12-08T00:00:00-05:00"}),
                         "main held until 2026-12-08T05:00:00Z")
        self.assertIsNotNone(h.hold_until(self.store, "main", self.t("2026-12-07T06:00:00Z")))
        self.assertEqual(h.set_hold(self.store, {"op": "hold", "item": "main", "until": ""}), "main hold lifted")
        self.assertIsNone(h.hold_until(self.store, "main", self.t("2026-12-06T09:00:00Z")))
        with self.assertRaises(ValueError):
            h.set_hold(self.store, {"op": "hold", "item": "website", "until": "2026-12-08T00:00:00Z"})

    def test_live_lines_detected(self):
        h = self.holds
        self.assertTrue(h.has_live_line("BETA: a\nLIVE: Sunday update is live"))
        self.assertTrue(h.has_live_line("\U0001F680 LIVE: server updated"))
        self.assertFalse(h.has_live_line("BETA: Cooldowns tick while dead\nLive matches stay up"))


class AwayTests(unittest.TestCase):
    """Away mode (relay_bot/holds.py): status checklists post right away while Ryan is out."""

    def setUp(self):
        from relay_bot import holds
        self.holds = holds
        self.tmp = tempfile.TemporaryDirectory()
        self.store = Store(pathlib.Path(self.tmp.name) / "s.db")
        self.now = holds.parse_time("2026-12-01T22:40:00Z")

    def tearDown(self):
        self.store._db.close()
        self.tmp.cleanup()

    def test_off_by_default(self):
        self.assertIsNone(self.holds.away_until(self.store, self.now))

    def test_hours_turn_on_and_expire(self):
        h = self.holds
        self.assertEqual(h.set_away(self.store, {"op": "away", "hours": 4}, self.now),
                         "away mode on until 2026-12-02T02:40:00Z")
        self.assertIsNotNone(h.away_until(self.store, h.parse_time("2026-12-02T02:39:00Z")))
        self.assertIsNone(h.away_until(self.store, h.parse_time("2026-12-02T02:40:00Z")))

    def test_until_capped_and_off(self):
        h = self.holds
        self.assertEqual(h.set_away(self.store, {"op": "away", "until": "2026-12-09T00:00:00Z"}, self.now),
                         "away mode on until 2026-12-02T22:40:00Z")  # 24 h cap
        self.assertEqual(h.set_away(self.store, {"op": "away", "until": ""}, self.now), "away mode off")
        self.assertIsNone(h.away_until(self.store, self.now))
        h.set_away(self.store, {"op": "away"}, self.now)
        self.assertIsNotNone(h.away_until(self.store, self.now))
