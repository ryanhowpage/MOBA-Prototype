# Draft Tool

Open **Collection > Draft Tool** to practice outside a match. The tool saves your plans and lists on this PC in `user://draft_tool.json`. It does not change a live lobby. **Captain Draft** is the one tab that goes online.

## Plan picks and bans

Choose **Pick/Ban Planner** and select 5v5, 4v4, 3v3 or 3v3v3. Follow the tournament pick and ban order. Check the class mix, Kinetic and Energy damage and active bonds for each team before locking in the next pick. Save a named plan with notes to revisit it later.

## Build a tier list

Drag portraits into rows in **Tier Lists**. You can rename rows or add more. Order matters within a row because the Draft AI reads it when ranking candidates. A share code includes every row, including rows you add. **Sim Strength** is a read-only list derived from bot simulations.

## Practice against the Draft AI

Open **Mock Draft**, choose a tier list and select **Follow Tier List**, **Balanced** or **Counter-Pick**. Enable the timer to practice under time pressure or show the AI's three leading choices and its reasons.

To watch both teams draft, set **You** to **Watch AI Vs AI**. Give each side its own tier list and style. Use **Speed** and **Pause** to follow the picks. Changing a list or style during a turn affects the current pick.

When the draft finishes, the result shows which lineup the bot simulations favor. To try the matchup, choose a Voyager under **Play As** and select **Play This Draft**. The default is the first pick on your side. Your Voyager starts with the [Recommended Reactor page](../design/reactor-pages.md) for its class. Bots fill the other seats. Picking a Red Voyager puts the Red lineup on your side.

Both planner and practice support a single game, best of three or best of five. With team fearless enabled, a team cannot reuse a Voyager it has already played in the series, even when you edit the games out of order. The opposing team can still choose that Voyager if it has not played it yet.

## Draft against a friend

**Captain Draft** is a live draft between two players. Both need to be signed in with Discord. Pick the format (5v5, 4v4 or 3v3), a single game, Bo3 or Bo5, Fearless and the timer, then select **Create Draft**. You get a six-character code. The first person to join with it is the other captain, and anyone after that watches. **Invite A Friend** sends the code to a friend who is online.

- **First Selection:** a coin flip in game 1, then the loser of the last game. That captain chooses a side or the draft order, and the other captain chooses the rest.
- **Timers:** Tournament gives 30 seconds a ban, 65 seconds a pick and 60 extra seconds a game for picks. Fast gives 20 and 30. When time runs out, a ban is skipped and a pick locks the Voyager you are looking at, or a random one.
- **What the other captain sees:** only what you lock in. **My Saved Plans** opens one of your plans beside your picks, for you alone.
- **Every Voyager** can be drafted, whether or not you have unlocked it.
- **Save As Plan** keeps a draft in the planner.
- **Lost connection:** the timer waits up to two minutes a game for a missing captain. If both leave, it waits for both. The code brings either captain back for 24 hours, also from **Your Drafts**, and finished drafts stay there for 30 days.

### Settle a drafted game

- **Load Into Custom Match** opens the online lobby with the drafted Voyagers in their seats. Captains land on their own side, friends can take the other seats, and bots play the rest. Click a Voyager to move to that seat. There is no second draft: once everyone is ready, you get 30 seconds for spells, a Reactor page and the Jammer spot, then the match starts.
- **Watch Bots Play It** opens the same lobby with bots in every seat. Press **Watch Bots** when everyone is there. It takes as long as a real match, about 30 minutes.
- **Say Who Won** skips the match. The other captain has to agree.

After a match the winner is filled in by itself when both captains were there, playing or watching. With only one of them there, the other one has to agree. **Back To The Draft** in the lobby returns to the series.

The draft sets the map, the team size and the rules, so the lobby has no settings until a captain or the lobby leader presses **Remove Draft**. The online server plays one match at a time: if someone else is using it, the draft screen says so and you can try again later.

The [account service](../../tools/accounts/README.md#captain-drafts) runs the draft, so neither game can change the order or the clock.
