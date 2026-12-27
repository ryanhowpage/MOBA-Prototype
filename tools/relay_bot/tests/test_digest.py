import asyncio
from pathlib import Path
import tempfile
import time
import unittest
from unittest.mock import AsyncMock, Mock

import discord

from relay_bot.bot import RelayKeeper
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
            bot.send_text = AsyncMock(side_effect=[["routed"], ConnectionError(), ["digest"]])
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

            async def send_text(_ch, _text):
                bot._last_sent = sent
                raise error
            bot.send_text = send_text
            self.assertEqual((await RelayKeeper.send_once(bot, None, "text"))[0], "failed")
