import asyncio
from pathlib import Path
import tempfile
import time
import unittest
from unittest.mock import AsyncMock, Mock

import discord

from relay_bot.bot import RelayKeeper, utcnow
from relay_bot.store import Store
from relay_bot.layout import run_step
from relay_bot.mailbox import Mailbox


class DigestTests(unittest.IsolatedAsyncioTestCase):
    async def test_bad_file_and_retry(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            folder = root / "queue"
            folder.mkdir()
            (folder / "a.txt").write_bytes(bytes([255]))
            (folder / "b.txt").write_text("DEV: good")
            (folder / "c.txt").write_text("LIVE: routed")
            (folder / "c.txt.channel").write_text("updates")
            bot = Mock()
            bot._mail_lock = asyncio.Lock()
            bot._last_heartbeat = time.time()
            bot.mailbox.path, bot.mailbox.outbox = root, folder
            bot.mailbox.move = lambda *args: Mailbox.move(bot.mailbox, *args)
            saved = {}
            bot.store.get, bot.store.set = saved.get, saved.__setitem__
            bot.report = AsyncMock()
            bot.process_ops = AsyncMock(return_value=0)
            bot.process_outbox = lambda: RelayKeeper.process_outbox(bot)
            bot.send_once = lambda *args: RelayKeeper.send_once(bot, *args)
            bot.send_text = AsyncMock(side_effect=[[Mock(jump_url="routed")], ConnectionError(), [Mock(jump_url="digest")]])
            await RelayKeeper.mailbox_loop.coro(bot)
            self.assertTrue((root / "failed/a.txt").exists())
            self.assertTrue((root / "sent/c.txt").exists())
            self.assertNotIn("updates:last_post", saved)
            bot.mailbox.push.assert_called_once()
            await RelayKeeper.mailbox_loop.coro(bot)
            self.assertTrue((root / "sent/b.txt").exists())
            self.assertIn("updates:last_post", saved)
            self.assertEqual(bot.send_text.await_count, 3)

    async def test_no_repeat_posts(self):
        """Discord took the first half of a long digest, or refused it: don't send it again."""
        for sent, error in (([1], ConnectionError()), ([], discord.HTTPException(Mock(status=400), "refused"))):
            bot = Mock()

            async def send_text(_ch, _text, **kwargs):
                kwargs["sent"].extend(sent)
                raise error
            bot.send_text = send_text
            self.assertEqual((await RelayKeeper.send_once(bot, None, "text"))[0], "failed")

    async def test_overlapping_sends_and_cleanup_retry(self):
        bot = Mock(store=Store(":memory:"))
        bot.send_text = RelayKeeper.send_text.__get__(bot)
        bot.store.set("lastpost:a", [[7, 8]])
        entered, resume = asyncio.Event(), asyncio.Event()

        async def send(text, **kwargs):
            if text == "a":
                entered.set()
                await resume.wait()
            return Mock(channel=Mock(id=7), id=ord(text), jump_url=text)

        channel = Mock(send=send)
        first = asyncio.create_task(RelayKeeper.post_replacing(bot, "a", channel, "a"))
        await entered.wait()
        await RelayKeeper.post_replacing(bot, "b", channel, "b")
        resume.set()
        self.assertEqual(await first, ["a"])
        self.assertEqual(bot.store.get("lastpost:a"), [[7, ord("a")]])
        self.assertEqual(bot.store.get("lastpost:b"), [[7, ord("b")]])
        delete = AsyncMock(side_effect=[ConnectionError(), None])
        bot.get_channel.return_value.get_partial_message.return_value.delete = delete
        with self.assertLogs("relay_bot", level="WARNING"):
            await RelayKeeper.cleanup_loop.coro(bot)
        self.assertEqual(bot.store.get("cleanup:7:8"), [7, 8])
        await RelayKeeper.cleanup_loop.coro(bot)
        self.assertEqual(bot.store.items("cleanup:"), {})
        self.assertEqual(delete.await_count, 2)

    async def test_feedback_pages_are_independent(self):
        bot = Mock(store=Store(":memory:"), _mail_lock=asyncio.Lock(), report=AsyncMock())
        bot.store.set("feedback:last_id", "1")
        channel = Mock(spec=discord.TextChannel, id=2)
        thread = Mock(id=3)
        channel.threads = [thread]
        bot.channel_for.return_value = channel

        def history(ids):
            async def page(after, limit, oldest_first):
                for mid in [i for i in ids if i > after.id][:limit]:
                    yield Mock(id=mid, webhook_id=None, author=Mock(bot=mid < 502),
                               content="text", attachments=[], created_at=utcnow(), jump_url=str(mid))
            return page

        channel.history = history(range(2, 503))
        thread.history = history([900])
        bot.mailbox.push_pending.side_effect = [RuntimeError("offline"), True]
        await RelayKeeper.feedback_loop.coro(bot)
        self.assertEqual(bot.store.get("feedback:source:2"), "501")
        self.assertEqual(bot.store.get("feedback:source:3"), "900")
        bot.report.assert_awaited_once()
        bot.report.reset_mock()
        await RelayKeeper.feedback_loop.coro(bot)
        bot.report.assert_not_awaited()
        self.assertEqual(bot.store.get("feedback:source:2"), "502")
        self.assertIn("[link](502)", bot.mailbox.write.call_args.args[1])
        self.assertNotIn("[link](900)", bot.mailbox.write.call_args.args[1])

    async def test_role_edit_keeps_unspecified_fields(self):
        role = Mock(edit=AsyncMock())
        role.name = "Team"
        await run_step(None, Mock(roles=[role]), dict(do="ensure_role", name="Team", hoist=False))
        role.edit.assert_awaited_once_with(reason="Relay Keeper layout", hoist=False)
