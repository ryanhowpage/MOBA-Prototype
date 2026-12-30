"""Unit tests for /todo (relay_bot/todo.py), with no Discord connection. Run from tools/relay_bot:
    python -m unittest discover -s tests
"""
import datetime as dt
import json
import pathlib
import subprocess
import sys
import tempfile
import types
import unittest
from unittest.mock import AsyncMock, MagicMock

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1]))

from discord import app_commands  # noqa: E402

from relay_bot import bot as botmod  # noqa: E402
from relay_bot import todo as td  # noqa: E402
from relay_bot.store import Store  # noqa: E402

WED = dt.date(2026, 12, 30)
DATA = {"at": "2026-12-30T12:00:00Z", "applied": [],
        "lists": [{"id": "todo", "name": "To-Do", "kind": "todo"}, {"id": "g", "name": "Groceries", "kind": "instacart"}],
        "items": [{"id": "1", "list": "todo", "text": "Renew *car*", "due": "2026-12-29"},
                  {"id": "2", "list": "todo", "text": "Water plants", "due": ""},
                  {"id": "3", "list": "g", "text": "Milk", "qty": "2", "due": ""}]}
OWNER = 7


def run_now(fn, *a):
    async def go():
        return fn(*a)
    return go()


class TextTests(unittest.TestCase):
    def test_due_words(self):
        self.assertEqual(td.parse_due("Tomorrow", WED), "2026-12-31")
        self.assertEqual(td.parse_due("friday", WED), "2027-01-01")
        self.assertEqual(td.parse_due("wednesday", WED), "2027-01-06")
        self.assertEqual(td.parse_due(None, WED), "")
        self.assertRaises(ValueError, td.parse_due, "someday", WED)

    def test_times(self):
        for said, want in (("3pm", "15:00"), ("3:30 PM", "15:30"), ("12am", "00:00"), ("12:05 p.m.", "12:05"), ("9:15", "09:15"), ("", "")):
            self.assertEqual(td.parse_time(said), want)
        for bad in ("3", "25:00", "13pm", "0pm", "noon"):
            self.assertRaises(ValueError, td.parse_time, bad)
        self.assertEqual(td.line({"text": "a", "due": "2026-12-30", "time": "09:05"}, WED), "- a, today at 9:05 AM")

    def test_list_shows_pending_changes(self):
        pending = [{"id": "9", "do": "add", "list": "todo", "text": "Call mom", "due": "2026-12-30"},
                   {"id": "8", "do": "done", "item": "1"}]
        text = td.list_text(DATA, pending, WED)
        self.assertIn("Call mom, today", text)
        self.assertNotIn("Renew", text)
        self.assertIn("Milk (2)", text)
        self.assertNotIn("Milk", td.list_text(DATA, [], WED, "todo"))
        self.assertIn(r"\*car\*", td.list_text(DATA, [], WED))
        self.assertIn("Waiting To Sync", td.list_text({}, pending, WED))

    def test_long_lists_fit_one_message(self):
        items = [{"id": str(n), "list": "todo", "text": "x" * 200, "due": ""} for n in range(60)]
        for text in (td.list_text(dict(DATA, items=items), [], WED), td.morning_text(dict(DATA, items=items), [], WED)):
            self.assertLess(len(text), 1990)
            self.assertIn("more in the app", text)

    def test_morning(self):
        text = td.morning_text(DATA, [], WED)
        self.assertIn("overdue since Tue, Dec 29", text)
        self.assertNotIn("Milk", text)
        self.assertIsNone(td.morning_text(dict(DATA, items=[]), [], WED))


class SyncTests(unittest.IsolatedAsyncioTestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.dir = pathlib.Path(tmp.name)
        self.remote = self.dir / "remote.git"
        subprocess.run(["git", "init", "-q", "--bare", str(self.remote)], check=True)
        self.store = Store(self.dir / "s.sqlite3")
        self.addCleanup(self.store._db.close)
        self.user = types.SimpleNamespace(send=AsyncMock())
        self.bot = types.SimpleNamespace(store=self.store, ping_id=lambda: OWNER, get_user=lambda _id: self.user)
        self.todo = td.Todo(self.bot, td.TodoFiles(self.dir / "todo", str(self.remote)))

    def publish(self, data):
        work = self.dir / "job"
        if not work.exists():
            subprocess.run(["git", "init", "-q", str(work)], check=True)
        (work / "list.json").write_text(json.dumps(data), encoding="utf-8")
        git = ["git", "-C", str(work), "-c", "user.name=t", "-c", "user.email=t@t"]
        subprocess.run(git + ["add", "-A"], check=True)
        subprocess.run(git + ["commit", "-q", "--allow-empty", "-m", "x"], check=True)
        subprocess.run(git + ["push", "-q", "-f", str(self.remote), "HEAD:refs/heads/todo-list"], check=True)

    def requests(self):
        out = subprocess.run(["git", "-C", str(self.remote), "show", "todo-adds:requests.json"], check=True,
                             capture_output=True, text=True).stdout
        return json.loads(out)["requests"]

    async def test_a_request_goes_out_and_clears_once_applied(self):
        await self.todo.sync(run_now)  # no list branch yet: nothing to do, no error
        r = self.todo.request(do="add", list="todo", text="Café ☕", due="")
        await self.todo.sync(run_now)
        self.assertEqual([x["text"] for x in self.requests()], ["Café ☕"])
        self.publish(DATA)
        await self.todo.sync(run_now)
        self.assertEqual(len(self.todo.pending), 1)  # not applied yet
        self.publish(dict(DATA, applied=[r["id"]]))
        await self.todo.sync(run_now)
        self.assertEqual((self.todo.pending, self.requests()), ([], []))
        count = subprocess.run(["git", "-C", str(self.remote), "rev-list", "--count", "todo-adds"], check=True,
                               capture_output=True, text=True).stdout.strip()
        self.assertEqual(count, "1")  # no history of old requests

    async def test_a_request_made_during_the_copy_is_kept(self):
        async def slow(fn, *a):
            out = fn(*a)
            if fn == self.todo.files.push_requests:
                self.todo.request(do="add", list="todo", text="late", due="")
            return out
        self.todo.request(do="add", list="todo", text="first", due="")
        await self.todo.sync(slow)
        self.assertEqual([r["text"] for r in self.todo.pending], ["first", "late"])
        await self.todo.sync(run_now)
        self.assertEqual([r["text"] for r in self.requests()], ["first", "late"])

    async def test_a_failed_push_is_tried_again(self):
        self.todo.request(do="add", list="todo", text="x", due="")
        good, self.todo.files.push_requests = self.todo.files.push_requests, MagicMock(side_effect=OSError("down"))
        with self.assertRaises(OSError):
            await self.todo.sync(run_now)
        self.todo.files.push_requests = good
        await self.todo.sync(run_now)
        self.assertEqual(len(self.requests()), 1)

    async def test_a_bot_stopped_during_the_push_sends_it_after_the_restart(self):
        class Stopped(BaseException):
            pass
        self.todo.request(do="add", list="todo", text="x", due="")
        self.todo.files.push_requests = MagicMock(side_effect=Stopped)
        with self.assertRaises(Stopped):
            await self.todo.sync(run_now)
        self.todo = td.Todo(self.bot, td.TodoFiles(self.dir / "todo", str(self.remote)))
        await self.todo.sync(run_now)
        self.assertEqual(len(self.requests()), 1)

    async def test_reminders_go_out_while_github_is_down(self):
        now = dt.datetime.now(td.ZONE)
        self.todo.data = dict(DATA, items=[{"id": "a", "list": "todo", "text": "Oven off", "due": now.date().isoformat(),
                                            "time": f"{now:%H:%M}"}])
        self.todo.files.pull = MagicMock(side_effect=OSError("down"))
        bot = types.SimpleNamespace(todo=self.todo, health={}, ok=MagicMock(), report=AsyncMock())
        await botmod.RelayKeeper.todo_loop.coro(bot)
        self.assertIn("Oven off", self.user.send.await_args.args[0])
        bot.report.assert_awaited_once()
        bot.ok.assert_not_called()

    async def test_odd_values_in_the_list_file(self):
        self.publish(dict(DATA, applied=None, items=[{"id": 3, "list": "todo", "text": "Milk", "qty": 2, "due": None,
                                                      "time": None}, {"list": "todo"}, "x"]))
        await self.todo.sync(run_now)
        self.assertIn("- Milk (2)", td.list_text(self.todo.data, [], WED))
        self.assertEqual(len(self.todo.data["items"]), 1)

    async def test_a_failed_owner_lookup_is_tried_again(self):
        self.todo.data = dict(DATA, items=[{"id": "a", "list": "todo", "text": "x", "due": "2026-12-30", "time": "15:30"}])
        self.bot.get_user = lambda _id: None
        self.bot.fetch_user = AsyncMock(side_effect=[OSError("down"), self.user])
        now = dt.datetime(2026, 12, 30, 20, 31, tzinfo=dt.timezone.utc)
        with self.assertRaises(OSError):
            await self.todo.reminders(now)
        self.assertEqual(await self.todo.reminders(now), 1)

    async def test_one_morning_dm_a_day(self):
        self.todo.data = DATA
        at = lambda h, m=0, day=30: dt.datetime(2026, 12, day, h, m, tzinfo=dt.timezone.utc)
        self.assertFalse(await self.todo.morning(at(13, 4)))  # 8:04 AM ET
        self.assertTrue(await self.todo.morning(at(13, 5)))
        self.assertFalse(await self.todo.morning(at(13, 6)))
        self.assertFalse(await self.todo.morning(at(17, 0, 31)))  # noon is too late
        self.assertEqual(self.user.send.await_count, 1)

    async def test_reminders_go_out_once_at_their_time(self):
        at = lambda h, m=0: dt.datetime(2026, 12, 30, h, m, tzinfo=dt.timezone.utc)
        r = self.todo.request(do="add", list="todo", text="Oven off", due="2026-12-30", time="15:30")
        self.assertEqual(await self.todo.reminders(at(20, 29)), 0)
        self.assertEqual(await self.todo.reminders(at(20, 30)), 1)
        # The app takes the item over under the same id: still only one reminder.
        self.todo.data = dict(DATA, applied=[r["id"]], items=[{"id": r["id"], "list": "todo", "text": "Oven off",
                                                               "due": "2026-12-30", "time": "15:30"}])
        self.assertEqual(await self.todo.reminders(at(20, 31)), 0)
        self.todo.data["items"][0]["time"] = "16:00"
        self.assertEqual(await self.todo.reminders(at(21, 1)), 1)
        self.todo.data["items"][0]["time"] = "09:00"
        self.assertEqual(await self.todo.reminders(at(21, 2)), 0)  # seven hours late: dropped
        self.assertEqual(self.user.send.await_count, 2)

    async def test_only_the_owner(self):
        tree = types.SimpleNamespace(add_command=lambda g: setattr(self, "grp", g))
        td.register(self.bot, tree, self.todo)
        self.todo.data = DATA
        call = {c.name: c.callback for c in self.grp.commands}
        def inter(uid):
            return types.SimpleNamespace(user=types.SimpleNamespace(id=uid), response=types.SimpleNamespace(send_message=AsyncMock()))
        other = inter(1)
        await call["list"](other)
        await call["add"](other, "sneaky")
        await call["done"](other, "2")
        self.assertEqual(self.todo.pending, [])
        for c in other.response.send_message.await_args_list:
            self.assertNotIn("Water", c.args[0])
            self.assertTrue(c.kwargs["ephemeral"])
        show = next(c for c in self.grp.commands if c.name == "done")
        self.assertEqual(await show._params["item"].autocomplete(other, ""), [])
        me = inter(OWNER)
        await call["add"](me, "Call mom", "groceries", "tomorrow")
        await call["done"](me, "2")
        await call["add"](me, "x", "nope")
        self.assertEqual([(r["do"], r.get("list")) for r in self.todo.pending], [("add", "g"), ("done", None)])
        self.assertTrue(all(c.kwargs["ephemeral"] for c in me.response.send_message.await_args_list))
        self.assertIsInstance(self.grp, app_commands.Group)


if __name__ == "__main__":
    unittest.main()
