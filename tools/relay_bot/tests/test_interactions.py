import unittest
from types import SimpleNamespace
from unittest.mock import AsyncMock, Mock

from relay_bot import matches as mx
from relay_bot.match_board import MatchBoard


class ButtonTests(unittest.IsolatedAsyncioTestCase):
    async def test_defer_before_build(self):
        for action, players in [("on_join", 0), ("on_leave", 1), ("on_ready", 10)]:
            board = MatchBoard(Mock())
            st = mx.new_state()
            for uid in range(1, players + 1):
                mx.join(st, uid, str(uid))
            board.state = lambda: st
            inter = SimpleNamespace(user=SimpleNamespace(id=1, display_name="P1"),
                                    response=AsyncMock(), edit_original_response=AsyncMock())

            async def build():
                inter.response.defer.assert_awaited_once()
                return "DEV"

            board.build_line = build
            await getattr(board, action)(inter)
            inter.edit_original_response.assert_awaited_once()
