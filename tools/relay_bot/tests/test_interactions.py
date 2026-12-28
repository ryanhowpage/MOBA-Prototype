import unittest
from types import SimpleNamespace
from unittest.mock import AsyncMock, Mock

from relay_bot import matches as mx
from relay_bot.match_board import MatchBoard


class ButtonTests(unittest.IsolatedAsyncioTestCase):
    async def test_over_acknowledged_before_lock(self):
        board = MatchBoard(Mock())
        board.lock = AsyncMock()
        board.refresh = AsyncMock()
        board.close_match = AsyncMock()
        st = mx.new_state()
        st["matches"] = [dict(n=1, message=42, team1=[[1, "P1"]], team2=[])]
        board.state = lambda: st
        inter = SimpleNamespace(message=SimpleNamespace(id=42), user=SimpleNamespace(id=1),
                                response=AsyncMock())

        async def enter():
            inter.response.defer.assert_awaited_once()

        board.lock.__aenter__.side_effect = enter
        await board.on_over(inter)
        self.assertFalse(st["matches"])
        board.close_match.assert_awaited_once()
        board.refresh.assert_awaited_once_with(st)

    async def test_role_acknowledged_before_change(self):
        role = SimpleNamespace(name="Playtester")
        inter = SimpleNamespace(guild=SimpleNamespace(roles=[role]), response=AsyncMock(),
                                followup=AsyncMock(), user=SimpleNamespace(roles=[]))

        async def add(*args, **kwargs):
            inter.response.defer.assert_awaited_once()

        inter.user.add_roles = add
        await MatchBoard(Mock()).on_role(inter)
        inter.followup.send.assert_awaited_once()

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
