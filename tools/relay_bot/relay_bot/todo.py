"""/todo: the server owner's private checklist in Discord.

The checklist itself lives in a private web app that the bot can't reach. A scheduled job copies
data between the two through the mailbox repo, on two branches that hold one small file each:
  todo-list  list.json      written by the job: what is on the checklist
  todo-adds  requests.json  written by the bot: what was added or ticked off in Discord
Each side only ever writes its own branch, always as one commit without history, so the two can't
collide and old items don't pile up in the repo. A request stays in the bot's store until list.json
names it under "applied", so a missed or repeated copy never loses an item or adds it twice.

list.json: {"at": "2026-12-30T17:00:00Z", "applied": ["<request id>", ...],
            "lists": [{"id": "todo", "name": "To-Do", "kind": "todo"}, ...],
            "items": [{"id": "...", "list": "todo", "text": "...", "qty": "", "due": "2026-12-31",
                       "time": "15:30"}, ...]}
requests.json: {"requests": [{"id": "...", "do": "add", "list": "todo", "text": "...", "due": "", "time": "", "at": 0},
                             {"id": "...", "do": "done", "item": "<item id>", "at": 0}]}

Only the owner can use the command, every answer is visible to them alone, and nothing here logs
or reports what an item says.
"""
from __future__ import annotations

import datetime as dt
import json
import pathlib
import re
import shutil
import subprocess
import time
import uuid
from zoneinfo import ZoneInfo

import discord
from discord import app_commands

from .mailbox import Mailbox

ZONE = ZoneInfo("America/New_York")
MORNING = dt.time(8, 5)
MORNING_ENDS = dt.time(11, 0)  # a bot that was down all morning doesn't send a late one
PENDING_KEY = "todo:pending"
STALE_HOURS = 26
REMIND_LATE = dt.timedelta(hours=2)  # a reminder older than this is dropped, not sent late
DAYS = ("monday", "tuesday", "wednesday", "thursday", "friday", "saturday", "sunday")
LIST_FILE = "list.json"


# ---------------------------------------------------------------- the list, without Discord or git

def parse_due(text: str | None, today: dt.date) -> str:
    """"today", "tomorrow", a weekday (the next one) or 2026-12-31, as 2026-12-31. Empty stays empty."""
    word = (text or "").strip().lower()
    if not word:
        return ""
    if word in ("today", "tomorrow"):
        return (today + dt.timedelta(days=word == "tomorrow")).isoformat()
    if word in DAYS:
        return (today + dt.timedelta(days=(DAYS.index(word) - today.weekday()) % 7 or 7)).isoformat()
    try:
        return dt.date.fromisoformat(word).isoformat()
    except ValueError:
        raise ValueError("Use today, tomorrow, a weekday or a date like 2027-01-15.") from None


def parse_time(text: str | None) -> str:
    """"3pm", "3:30 PM" or "15:30", as 15:30. Empty stays empty."""
    word = (text or "").strip().lower().replace(".", "")
    if not word:
        return ""
    m = re.fullmatch(r"(\d{1,2})(?::(\d{2}))?\s*(am|pm)?", word)
    if m and (m[2] or m[3]):
        hour, minute = int(m[1]), int(m[2] or 0)
        if m[3] and 1 <= hour <= 12:
            hour = hour % 12 + (12 if m[3] == "pm" else 0)
        elif m[3]:
            hour = 99
        if hour < 24 and minute < 60:
            return f"{hour:02}:{minute:02}"
    raise ValueError("Use a time like 3pm, 3:30 pm or 15:30.")


def remind_at(item: dict) -> dt.datetime | None:
    """When an item's reminder goes out: its due date and time, Eastern."""
    try:
        return dt.datetime.combine(dt.date.fromisoformat(item["due"]), dt.time.fromisoformat(item["time"]), ZONE)
    except (KeyError, TypeError, ValueError):
        return None


def due_label(due: str, today: dt.date) -> str:
    try:
        day = dt.date.fromisoformat(due)
    except (TypeError, ValueError):
        return ""
    if day == today:
        return "today"
    if day == today + dt.timedelta(days=1):
        return "tomorrow"
    return ("overdue since " if day < today else "") + f"{day:%a, %b} {day.day}"


def tidy(data: dict) -> dict:
    """list.json with every field as the type the rest of this file expects. The job on the other side
    may write null or a bare number, and one odd item must not stop the whole list."""
    def words(row: dict, *keys: str) -> dict:
        return dict(row, **{k: "" if row.get(k) is None else str(row[k]) for k in keys})
    items = [words(i, "id", "list", "text", "qty", "due", "time") for i in data.get("items") or [] if isinstance(i, dict)]
    lists = [words(ls, "id", "name", "kind") for ls in data.get("lists") or [] if isinstance(ls, dict)]
    return dict(data, applied=[str(a) for a in data.get("applied") or []],
                items=[i for i in items if i["id"] and i["text"].strip()],
                lists=[ls for ls in lists if ls["id"] and ls["name"].strip()])


def still_pending(pending: list[dict], data: dict) -> list[dict]:
    applied = set(data.get("applied", []))
    return [r for r in pending if r["id"] not in applied]


def merged(data: dict, pending: list[dict]) -> list[dict]:
    """The open items as Discord should show them: the last copy plus what is still on its way."""
    pending = still_pending(pending, data)
    done = {r["item"] for r in pending if r["do"] == "done"}
    items = list(data.get("items", []))
    items += [dict(r, qty="") for r in pending if r["do"] == "add"]
    return sorted((i for i in items if i["id"] not in done), key=lambda i: i.get("due") or "9")


def line(item: dict, today: dt.date) -> str:
    text = discord.utils.escape_markdown(item["text"])
    qty, due = item.get("qty"), due_label(item.get("due") or "", today)
    return f"- {text}" + (f" ({discord.utils.escape_markdown(qty)})" if qty else "") + (f", {due}" if due else "") \
        + (f" at {when:%I:%M %p}".replace(" at 0", " at ") if (when := remind_at(item)) else "")


def clip(lines: list[str], limit: int = 1900) -> str:
    """As many whole lines as fit in one Discord message."""
    out, used = [], 0
    for n, text in enumerate(lines):
        if used + len(text) + 1 > limit:
            out.append(f"And {len(lines) - n} more in the app.")
            break
        out.append(text)
        used += len(text) + 1
    return "\n".join(out)


def list_text(data: dict, pending: list[dict], today: dt.date, only: str | None = None) -> str:
    items, out = merged(data, pending), []
    for ls in data.get("lists", []):
        mine = [i for i in items if i.get("list") == ls["id"]]
        if (only and ls["id"] != only) or not (mine or only):
            continue
        out += [f"**{discord.utils.escape_markdown(ls['name'])}**"] + ([line(i, today) for i in mine] or ["Nothing on it."])
    known = {ls["id"] for ls in data.get("lists", [])}
    loose = [] if only else [line(i, today) for i in items if i.get("list") not in known]
    if loose:
        out += ["**Waiting To Sync**"] + loose
    return clip(out) if out else "Your checklist is empty."


def morning_text(data: dict, pending: list[dict], today: dt.date) -> str | None:
    """The morning DM, or None when there is nothing to do."""
    todo = {ls["id"] for ls in data.get("lists", []) if ls.get("kind") == "todo"} | {""}
    items = merged(data, pending)
    due = [i for i in items if i.get("due") and i["due"] <= today.isoformat()]
    rest = [i for i in items if i.get("list") in todo and i not in due]
    if not due and not rest:
        return None
    out = ["**Good morning. Here is your checklist.**"]
    if due:
        out += ["Due now:"] + [line(i, today) for i in due]
    if rest:
        out += ["Also open:" if due else "Nothing is due today. Open:"] + [line(i, today) for i in rest[:10]]
        if len(rest) > 10:
            out.append(f"And {len(rest) - 10} more in the app.")
    return clip(out)


def synced_at(data: dict) -> dt.datetime | None:
    try:
        return dt.datetime.fromisoformat(data["at"].replace("Z", "+00:00"))
    except (KeyError, AttributeError, ValueError):
        return None


# ---------------------------------------------------------------- the two branches

class TodoFiles(Mailbox):
    LIST_BRANCH = "todo-list"
    ADDS_BRANCH = "todo-adds"

    def __init__(self, path, remote: str, ssh_key: str | None = None):
        super().__init__(path, remote, ssh_key, branch=self.LIST_BRANCH)

    def _init(self) -> None:
        if not (self.path / ".git").is_dir():
            subprocess.run(["git", "init", "-q", str(self.path)], env=self.env, check=True,
                           capture_output=True, text=True, timeout=60)
        for lock in ("shallow.lock", "index.lock"):  # left over from a git that was killed
            (self.path / ".git" / lock).unlink(missing_ok=True)

    def pull(self) -> dict | None:
        """The newest list.json, or None while the branch doesn't exist yet."""
        self._init()
        if not self._git("ls-remote", self.remote, f"refs/heads/{self.LIST_BRANCH}").stdout.strip():
            return None
        self._git("fetch", "-q", "--depth", "1", self.remote, self.LIST_BRANCH)
        data = json.loads(self._git("show", f"FETCH_HEAD:{LIST_FILE}").stdout)
        if not isinstance(data, dict):
            raise ValueError("list.json must hold an object")
        return tidy(data)

    def push_requests(self, pending: list[dict]) -> None:
        """Replace the requests branch with one commit that holds what is still pending."""
        self._init()
        work = pathlib.Path(self.path) / "adds"
        shutil.rmtree(work, ignore_errors=True)
        work.mkdir()
        try:
            (work / "requests.json").write_text(json.dumps({"requests": pending}, ensure_ascii=False, indent=1) + "\n",
                                                encoding="utf-8")
            blob = self._git("hash-object", "-w", str(work / "requests.json")).stdout.strip()
        finally:
            shutil.rmtree(work, ignore_errors=True)
        tree = subprocess.run(["git", "-C", str(self.path), "mktree"], input=f"100644 blob {blob}\trequests.json\n",
                              env=self.env, check=True, capture_output=True, text=True, timeout=60).stdout.strip()
        commit = self._git("commit-tree", tree, "-m", "Checklist requests from Discord").stdout.strip()
        self._git("push", "-q", "--force", self.remote, f"{commit}:refs/heads/{self.ADDS_BRANCH}")


# ---------------------------------------------------------------- Discord

class Todo:
    """Keeps the last copy of the list and the requests that are on their way."""

    def __init__(self, bot, files: TodoFiles):
        self.bot, self.files, self.store = bot, files, bot.store
        self.data: dict = self.store.get("todo:list", {})

    @property
    def pending(self) -> list[dict]:
        return self.store.get(PENDING_KEY, [])

    def request(self, **what) -> dict:
        r = dict(what, id=uuid.uuid4().hex, at=int(time.time() * 1000))
        self.store.set(PENDING_KEY, self.pending + [r])
        self.store.set("todo:unsent", True)
        return r

    async def sync(self, to_thread) -> None:
        """One pass: take in the newest list, drop what it already holds, send the rest."""
        data = await to_thread(self.files.pull)
        if data is not None and data != self.data:
            self.store.set("todo:list", data)
            self.data = data
        # Read again after the wait above: a command may have added a request meanwhile.
        left = still_pending(self.pending, self.data)
        if len(left) != len(self.pending):
            self.store.set(PENDING_KEY, left)
            self.store.set("todo:unsent", True)
        if self.store.get("todo:unsent"):
            await to_thread(self.files.push_requests, left)
            # Only now: a bot that is stopped during the push sends it again after the restart.
            if self.pending == left:  # else a command added one meanwhile, for the next pass
                self.store.set("todo:unsent", False)

    async def morning(self, now: dt.datetime) -> bool:
        """Send the morning DM once a day. True if one went out."""
        local = now.astimezone(ZONE)
        if not MORNING <= local.time() < MORNING_ENDS or self.store.get("todo:last_dm") == local.date().isoformat():
            return False
        owner_id = self.bot.ping_id()
        if not self.data or owner_id is None:
            return False
        user = self.bot.get_user(owner_id) or await self.bot.fetch_user(owner_id)
        self.store.set("todo:last_dm", local.date().isoformat())  # first, so an error can't send it twice
        text = morning_text(self.data, self.pending, local.date())
        if text is None:
            return False
        when = synced_at(self.data)
        if when and now - when > dt.timedelta(hours=STALE_HOURS):
            text += f"\n-# The app last synced <t:{int(when.timestamp())}:R>, so this may be out of date."
        await user.send(text)
        return True


    async def reminders(self, now: dt.datetime) -> int:
        """DM each item whose time has come, once. Returns how many went out."""
        owner_id = self.bot.ping_id()
        if owner_id is None:
            return 0
        sent, keep, count = set(self.store.get("todo:reminded", [])), [], 0
        for item in merged(self.data, self.pending):
            when = remind_at(item)
            if when is None or when > now:
                continue
            key = f"{item['id']}@{item['due']}T{item['time']}"  # a new time gets a new reminder
            keep.append(key)
            if key in sent or now - when > REMIND_LATE:
                continue
            user = self.bot.get_user(owner_id) or await self.bot.fetch_user(owner_id)
            self.store.set("todo:reminded", sorted(sent | {key}))  # first, so an error can't repeat it
            sent.add(key)
            await user.send(clip([f"**Reminder:** {discord.utils.escape_markdown(item['text'])}"]))
            count += 1
        if sent != set(keep) & sent:
            self.store.set("todo:reminded", sorted(set(keep) & sent))
        return count


def register(bot, tree: app_commands.CommandTree, todo: Todo) -> None:
    async def owner_only(inter: discord.Interaction) -> bool:
        if bot.ping_id() is not None and inter.user.id == bot.ping_id():
            return True
        await inter.response.send_message("This is the server owner's private checklist.", ephemeral=True)
        return False

    def today() -> dt.date:
        return dt.datetime.now(ZONE).date()

    grp = app_commands.Group(name="todo", description="Your private checklist",
                             default_permissions=discord.Permissions(administrator=True), guild_only=True)

    async def pick_list(inter: discord.Interaction, typed: str) -> list[app_commands.Choice[str]]:
        if inter.user.id != bot.ping_id():
            return []
        return [app_commands.Choice(name=ls["name"][:100], value=ls["id"]) for ls in todo.data.get("lists", [])
                if typed.lower() in ls["name"].lower() and len(ls["id"]) <= 100][:25]

    async def pick_item(inter: discord.Interaction, typed: str) -> list[app_commands.Choice[str]]:
        if inter.user.id != bot.ping_id():
            return []
        return [app_commands.Choice(name=i["text"][:100], value=i["id"]) for i in merged(todo.data, todo.pending)
                if typed.lower() in i["text"].lower() and len(i["id"]) <= 100][:25]

    async def pick_due(inter: discord.Interaction, typed: str) -> list[app_commands.Choice[str]]:
        names = ["Today", "Tomorrow"] + [d.title() for d in DAYS]
        return [app_commands.Choice(name=n, value=n.lower()) for n in names if n.lower().startswith(typed.strip().lower())]

    def find_list(value: str | None) -> dict | None:
        lists = todo.data.get("lists", [])
        if value:
            return next((ls for ls in lists if value == ls["id"] or value.strip().lower() == ls["name"].lower()), None)
        return next((ls for ls in lists if ls.get("kind") == "todo"), {"id": "", "name": "your to-do list"})

    @grp.command(name="add", description="Add an item to your checklist")
    @app_commands.describe(item="What to add", to="Which list (your to-do list if empty)",
                           due="Today, tomorrow, a weekday or 2027-01-15",
                           at="Remind me at this time (Eastern), like 3:30 pm")
    @app_commands.autocomplete(to=pick_list, due=pick_due)
    async def add(inter: discord.Interaction, item: app_commands.Range[str, 1, 300], to: str | None = None,
                  due: str | None = None, at: str | None = None):
        if not await owner_only(inter):
            return
        ls = find_list(to)
        if ls is None:
            await inter.response.send_message("There is no list with that name.", ephemeral=True)
            return
        try:
            day, clock = parse_due(due, today()), parse_time(at)
            if clock and not day:  # no date: the next time the clock shows it
                now = dt.datetime.now(ZONE)
                day = (now.date() + dt.timedelta(days=clock <= f"{now:%H:%M}")).isoformat()
        except ValueError as e:
            await inter.response.send_message(str(e), ephemeral=True)
            return
        if not item.strip():
            await inter.response.send_message("Say what to add.", ephemeral=True)
            return
        r = todo.request(do="add", list=ls["id"], text=item.strip(), due=day, time=clock)
        await inter.response.send_message(
            f"Added to {discord.utils.escape_markdown(ls['name'])}. The app shows it after the next sync.\n{line(r, today())}",
            ephemeral=True)

    @grp.command(name="list", description="Show your checklist")
    @app_commands.describe(only="Show one list")
    @app_commands.autocomplete(only=pick_list)
    async def show(inter: discord.Interaction, only: str | None = None):
        if not await owner_only(inter):
            return
        ls = find_list(only) if only else None
        if only and ls is None:
            await inter.response.send_message("There is no list with that name.", ephemeral=True)
            return
        text = list_text(todo.data, todo.pending, today(), ls["id"] if ls else None)
        when = synced_at(todo.data)
        text += f"\n-# Synced with the app <t:{int(when.timestamp())}:R>" if when else "\n-# Not synced with the app yet"
        await inter.response.send_message(text, ephemeral=True)

    @grp.command(name="done", description="Tick off an item")
    @app_commands.describe(item="Which item")
    @app_commands.autocomplete(item=pick_item)
    async def done(inter: discord.Interaction, item: str):
        if not await owner_only(inter):
            return
        items = merged(todo.data, todo.pending)
        hits = [i for i in items if i["id"] == item] or [i for i in items if i["text"].lower() == item.strip().lower()]
        if len(hits) != 1:
            await inter.response.send_message("Pick one of the items that Discord suggests.", ephemeral=True)
            return
        todo.request(do="done", item=hits[0]["id"])
        await inter.response.send_message(f"Ticked off: {discord.utils.escape_markdown(hits[0]['text'])}", ephemeral=True)

    tree.add_command(grp)
