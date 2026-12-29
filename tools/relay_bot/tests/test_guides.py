"""Unit tests for the Voyager guide board (no Discord connection). Run from tools/relay_bot:
    python -m unittest discover -s tests
"""
import json
import pathlib
import subprocess
import sys
import tempfile
import types
import unittest
from unittest.mock import AsyncMock, MagicMock

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1]))

import discord  # noqa: E402
from discord.ui.view import ViewStore  # noqa: E402

from relay_bot import guides as gd  # noqa: E402

KEYS = ("Passive", "Q", "W", "E", "R")


def voyager(vid, cls="Mage"):
    return {"id": vid, "name": vid.title(), "class": cls, "color": "#94D961",
            "abilities": [{"key": k, "name": f"{k} name", "text": "Does a thing.", "clip": f"{vid}-{k[0].lower()}.webp"}
                          for k in KEYS]}


def ids(view):
    return [i.custom_id for i in view.walk_children() if getattr(i, "custom_id", None)]


class GuideTests(unittest.IsolatedAsyncioTestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.dir = pathlib.Path(tmp.name) / "guides"
        self.dir.mkdir()
        self.guides = gd.Guides(self.dir)
        self.write([voyager("bloom", "Enchanter"), voyager("coupler", "Engage / Tank")])

    def write(self, voyagers):
        for v in voyagers:
            for a in v["abilities"]:
                (self.dir / a["clip"]).write_bytes(b"x")
        (self.dir / "banner.png").write_bytes(b"x")
        (self.dir / "index.json").write_text(json.dumps({"banner": "banner.png", "voyagers": voyagers}))

    def upload(self):
        # Discord closes uploads after sending. Release mock handles before
        # TemporaryDirectory cleanup on Windows too.
        async def close_files(*args, **kwargs):
            for field in ("attachments", "files"):
                for item in kwargs.get(field, []):
                    if isinstance(item, discord.File):
                        item.close()
            if "file" in kwargs:
                kwargs["file"].close()
            return MagicMock(id=9)
        return AsyncMock(side_effect=close_files)

    def interaction(self, **kw):
        inter = MagicMock(client=types.SimpleNamespace(guides=self.guides), **kw)
        inter.response.edit_message = AsyncMock()
        inter.response.defer = AsyncMock()
        inter.followup.send = self.upload()
        inter.edit_original_response = self.upload()
        return inter

    async def test_files_come_from_the_guides_branch(self):
        git = lambda *a: subprocess.run(["git", "-C", str(self.dir), "-c", "user.name=t", "-c", "user.email=t@t", *a],
                                        check=True, capture_output=True)
        git("init", "-q", "-b", "guides")
        git("add", "-A")
        git("commit", "-qm", "a")
        files = gd.GuideFiles(self.dir.parent / "copy", self.dir.as_uri())
        files.pull()
        self.assertTrue(files.current())
        self.assertEqual(len(gd.Guides(files.path).check()["voyagers"]), 2)
        self.write([voyager("quasar")])
        git("rm", "-q", "--cached", "bloom-q.webp")
        git("add", "index.json", "quasar-q.webp")
        git("commit", "-q", "--amend", "-m", "b")  # rewritten history works too
        self.assertFalse(files.current())
        for lock in ("shallow.lock", "index.lock"):  # left by a git that was killed
            (files.path / ".git" / lock).touch()
        files.pull()
        self.assertTrue(files.current())
        self.assertTrue((files.path / "quasar-q.webp").is_file())
        self.assertFalse((files.path / "bloom-q.webp").exists())

    async def test_a_failed_first_download_can_be_tried_again(self):
        files = gd.GuideFiles(self.dir.parent / "copy", (self.dir.parent / "none").as_uri())
        for _ in range(2):
            with self.assertRaises(subprocess.CalledProcessError):
                files.pull()

    async def test_board_lists_only_menus_with_voyagers(self):
        self.assertEqual(ids(gd.BoardView(self.guides.load())), ["guide:menu:0", "guide:menu:3"])

    async def test_full_roster_fits_in_one_message(self):
        classes = [c for _, pair in gd.MENUS for c in pair]
        data = {"banner": "b.png", "voyagers": [voyager(f"v{i}", classes[i % 8]) for i in range(96)]}
        view = gd.BoardView(data)
        self.assertEqual(len(ids(view)), 4)
        self.assertLessEqual(view.total_children_count, 40)
        view.to_components()

    async def test_too_many_or_unknown_classes_are_refused(self):
        with self.assertRaises(ValueError):
            gd.menu_groups([voyager(f"v{i}") for i in range(26)])
        with self.assertRaises(ValueError):
            gd.menu_groups([voyager("x", "Chef")])

    async def test_missing_clip_or_outside_path_is_refused(self):
        (self.dir / "bloom-w.webp").unlink()
        with self.assertRaises(ValueError):
            self.guides.check()
        (self.dir.parent / "secret.txt").write_text("x")
        with self.assertRaises(ValueError):
            self.guides.path("../secret.txt")

    async def test_picking_a_voyager_answers_privately_and_clears_the_menu(self):
        inter = self.interaction(data={"values": ["bloom"]})
        await gd.VoyagerMenu(3, "x", [voyager("bloom")]).callback(inter)
        inter.response.edit_message.assert_awaited_once()
        kw = inter.followup.send.await_args.kwargs
        self.assertTrue(kw["ephemeral"])
        self.assertEqual(kw["file"].filename, "bloom-q.webp")
        self.assertEqual(ids(kw["view"]), [f"guide:show:bloom:{k}" for k in KEYS])

    async def test_a_failed_redraw_still_opens_the_guide(self):
        inter = self.interaction(data={"values": ["bloom"]})
        inter.response.edit_message.side_effect = discord.HTTPException(MagicMock(status=400, reason="x"), "x")
        inter.response.is_done = lambda: False
        await gd.VoyagerMenu(3, "x", [voyager("bloom")]).callback(inter)
        inter.response.defer.assert_awaited_once()
        self.assertTrue(inter.followup.send.await_args.kwargs["ephemeral"])

    async def test_buttons_swap_the_clip_in_place(self):
        inter = self.interaction()
        await gd.AbilityButton("bloom", "R").callback(inter)
        kw = inter.edit_original_response.await_args.kwargs
        self.assertEqual([f.filename for f in kw["attachments"]], ["bloom-r.webp"])
        on = [b.key for b in kw["view"].walk_children()
              if isinstance(b, gd.AbilityButton) and b.item.style is discord.ButtonStyle.primary]
        self.assertEqual(on, ["R"])

    async def test_a_removed_voyager_says_so(self):
        inter = self.interaction()
        await gd.AbilityButton("gone", "Q").callback(inter)
        inter.edit_original_response.assert_not_awaited()
        self.assertTrue(inter.followup.send.await_args.kwargs["ephemeral"])

    async def test_one_missing_clip_does_not_stop_other_guides(self):
        (self.dir / "coupler-w.webp").unlink()
        inter = self.interaction()
        await gd.AbilityButton("bloom", "W").callback(inter)
        inter.edit_original_response.assert_awaited_once()
        inter = self.interaction()
        await gd.AbilityButton("coupler", "W").callback(inter)
        inter.edit_original_response.assert_not_awaited()
        self.assertEqual(inter.followup.send.await_args.args, (gd.MISSING,))

    async def test_a_bad_color_is_refused_when_posting(self):
        self.write([voyager("bloom", "Enchanter") | {"color": "green"}])
        with self.assertRaises(ValueError):
            self.guides.check()

    async def test_handlers_survive_views_being_stored_and_replaced(self):
        store = ViewStore(MagicMock())
        store.add_dynamic_items(gd.VoyagerMenu, gd.AbilityButton)
        for v in (gd.BoardView(self.guides.load()), gd.GuideView(*self.guides.find("bloom"))):
            store.add_view(v, 1)
            store.add_view(v, 1)
            store.remove_view(v)
        self.assertEqual({c.__name__ for c in store._dynamic_items.values()}, {"VoyagerMenu", "AbilityButton"})

    async def test_board_is_posted_once_then_updated(self):
        saved = {}
        bot = types.SimpleNamespace(guides=self.guides, store=types.SimpleNamespace(get=saved.get, set=saved.__setitem__))
        old = MagicMock(edit=self.upload())
        ch = MagicMock(id=5, send=self.upload())
        ch.get_partial_message.return_value = old
        self.assertIn("posted", await gd.post_board(bot, ch))
        self.assertIn("updated", await gd.post_board(bot, ch))
        ch.send.assert_awaited_once()
        old.edit.assert_awaited_once()


if __name__ == "__main__":
    unittest.main()
