# Controls

_Every key and mouse input, the F3 playtest notes and the feedback form. Moved out of the top-level README on 2026-12-12; see [the docs index](../README.md)._

## Controls

| Input | Action |
| --- | --- |
| Right-click ground | Move (hold to keep steering) |
| Right-click enemy | Attack it |
| A, then left-click | Attack-move: attacks the enemy under the cursor (or the nearest one within 4 m of the click); on open ground, walks there and attacks enemies that come into range on the way |
| S | Stop |
| Q / W / E / R | Cast at the cursor (R is your ultimate) |
| Ctrl + Q / W / E / R | Spend a skill point on that ability (or click its gold +) |
| Ctrl + 1 / Ctrl + 2 | Take the left or right talent when one is open |
| Ctrl + 1-4 | Buy a stat with a leftover skill point |
| B | Recall (8 s, canceled by moving, casting, taking damage or being stunned; enemies who can see you see it charge) |
| 1 to 6 | Use the item in that slot: drink a consumable, or fire an item's active at the cursor |
| Drag an item | Move it to another item slot (swaps with what's there; the number key follows the item) |
| 7 (hold, let go) | Preview a ward's sight at the cursor, then place it (uses a charge of your ward-slot item) |
| D / F | Use your first / second utility spell at the cursor (Revive works while dead) |
| C | Toggle the dashed ring with tick marks that shows your attack range |
| H | Last-hit helper on/off (off by default) |
| Space (hold) | Center camera on your Voyager |
| Y | Lock / unlock camera (unlocked: pan at screen edges) |
| Mouse wheel | Zoom |
| Left-click / drag on the minimap | Move the camera there (locked: it goes back to your Voyager when you let go; unlocked: it stays) |
| Right-click on the minimap | Move your Voyager there (hold and drag to steer) |
| Alt + 1-4 (hold) or hold left-click on an ally portrait | Look at that ally (portraits sit above the minimap or on a screen edge: Settings > Camera > Portrait Position; let go to look back) |
| Backspace (hold) | Look at the newest alert: a team ping or an ally in trouble (Jump To Alert, off by default) |
| Settings (F10) > Camera | Switch each camera extra on or off: Ally Camera Keys, Ally Portraits, Jump To Alert (off), Smooth Camera Return (off: the camera glides back after a teleport, respawn or look elsewhere), Off-Screen Ally Arrows (edge arrows to allies under 35% health taking damage) and Teleport Landing Preview (the camera shows where your base teleport or Relay Transit lands). Test: `godot --headless --path . res://tests/camera_controls_smoke.tscn` |
| V (tap) or Alt + left-click | Quick ping "Look here" at the cursor, on the ground or the minimap |
| V (hold) or Alt + left-click and drag | Ping wheel: move toward Need help, On my way, Objective, Danger or Enemy missing and let go (right-click or Esc cancels) |
| R | Play again after the match ends |
| P | Open / close the shop (Esc also closes it) |
| Tab (hold) | Scoreboard |
| G / T (5v5) | Interact (ruins, salvage and relay cells) / base teleport from your fountain |
| F5 to F8 (5v5) | Team buffs: Overcharge, Shield Lattice, Relay Sweep, Reinforced Wave |
| 8 (5v5) | Use your relic's active (Gravity Anchor) |
| F1 | Back to Voyager select (restarts the match) |
| F10 | Settings: Video (windowed or fullscreen, UI Scale with Auto by default), Audio (volume per bus, mute), Gameplay, and Controls (every binding listed; Edit Key Bindings remaps every key above) |
| F11 or Alt+Enter | Switch between windowed and fullscreen (saved for next time) |
| F2 | Show or hide the controls reminder (top right). It's open in your first match, then remembers your choice (`user://hud.cfg`) |
| (mouse) | During a match the cursor stays inside the game window, windowed or fullscreen, so edge panning and clicks near the edge never land on another window. Alt+Tab (or the game losing focus) frees it; coming back confines it again; leaving the match frees it |
| F3 | Playtest note: type a line about what just happened and press Enter; it's sent with a screenshot (see [Playtest notes](#playtest-notes-f3)) |

**Shop:** type in the search box to find items by name or stat ("NRG", "kinetic", "lifesteal"; several words must all match). Use the class and stat tabs to narrow the results. **Clear Filters** returns both tabs to All, clears the search and turns off Can Afford. Enter, Esc or a click anywhere else hands the keys back to the game. Left-click an item for its stats and its **build path**: what it builds into on top, the item, and its recipe tree down to base components, with each part's cost and the parts you own framed green; click any part to see its details (the build path stays on the item you're building, with a Back button), right-click to buy it. Right-clicking a part of the item you're building, in the tree or the item list, buys it without leaving that item. Clicking an item you own offers Sell. Right-click an item (or press Buy) to buy. Test: `godot --headless --path . res://tests/shop_search_smoke.tscn` (add `-- /tmp/shots` without `--headless` for screenshots). Buying, selling and undo work inside your fountain or anywhere while you're dead and waiting to respawn; you can browse anywhere. (Tests: `godot --headless --path . res://tests/shop_while_dead_smoke.tscn` offline; online, start `res://tests/shop_dead_server.tscn -- --port=7777 --quick-draft` and run `res://tests/shop_dead_client.tscn -- --port=7777`.) Prices show what you'd pay now, after components you own. At the top, "Recommended for <Voyager>" shows that Voyager's build paths (buttons 1 to 3): starter, boots, three core items in buy order, flex picks for the last slots and a relic, with the reason for each pick in its tooltip. Left-click a pick for details, right-click to buy. "Suggested next" points at the next item you don't own on the path shown; it's only a suggestion.

**Shop filters and layout.** Choose a class tab under the search bar, then select a stat on the left to narrow the list. Select All to search across classes. Turn on **Can Afford** to show purchases within your budget, and use the sort menu to order each section by price or name. Drag the shop's left edge to change its width or its bottom edge to change its height. The shop remembers its size. Double-click either edge to restore the default size.

**Item bar** (bottom center): your six item slots plus the ward slot, each showing the item's icon. Hover a slot for its name and stats. Left-click opens it in the shop, where you can sell it; while the shop is open, hover a sellable slot to see its Sell button and refund. Click the button or right-click the slot to sell. The Undo button names the transaction it will reverse. Each slot shows its number key (1 to 6, and 7 for the ward slot); press it to use that item. Drag an item onto another slot to swap them, online too. Salvager's Kit shows its quest progress as a gold strip. The ward slot shows its charges, with a green strip filling toward the next one. A consumable shows how many are in its stack, its cooldown, and a strip that drains while it restores.

**HUD:** the bottom panel shows your level (the purple ring is XP; a gold +N badge means unspent skill points), your passive (P, with its cooldown or attack counter), Q/W/E/R with cooldowns and rank pips underneath (a gold + means you can learn a rank now) (blue means not enough mana, gold means an empowered attack such as Charged Slug is primed; hover for numbers), your utility spells on D and F with their cooldowns, health with any shield in white, mana, gold, CS, K/D/A and stats. The minimap (bottom right) shows the lane, structures, minions, Voyagers, wards you can see and the camera's view. The top bar shows the clock, each team's kills and towers left. Kills and fallen towers appear on the right. Hold Tab for the scoreboard. When the match ends, the post-game screen takes over (see [Post-game stats and MVP](../design/post-game-stats.md#post-game-stats-and-mvp)).

Every Voyager has a thin mana bar under its health bar (Voyagers without mana have none); online, other Voyagers' mana arrives as a share of their maximum in each snapshot.
The last-hit helper (H) turns a minion's health bar **white** when your next auto-attack will kill it. It's off by default; use it only for practice.
Enemy cooldowns don't show over their heads. In 1v1 single player you can turn on **Show enemy cooldowns** on Voyager select (off by default) to practice cooldown trading: an enemy's ability and spell cooldowns then appear under its health bar once you've seen them used. Test: `godot --headless --path . res://tests/enemy_cooldowns_smoke.tscn`.

### Reading pings and ability previews

You can identify a team ping by its badge. Look Here uses an eye, Danger an exclamation mark, On My Way arrows, Enemy Missing a question mark, Need Help a plus sign and Objective a crosshair. Danger is orange, On My Way teal and Look Here cyan on the wheel, map and minimap.

Hover an ability icon to see its range and shape in the ability's color. The dashed boundary shows reach. Chevrons show the direction of travel, and the preview follows the way your Voyager faces.

## Playtest notes (F3)

During a match (or on the post-game screen), **F3** takes a screenshot and opens a small box in the lower middle of the screen. Type one line (up to 500 characters) and press **Enter** to send it; **Esc**, or F3 again on an empty box, cancels. The match keeps running and the mouse still plays; only the keyboard goes to the box, so typing never casts, buys or restarts anything. One note every 15 seconds. F3 can be remapped in Key bindings ("Playtest note").

- **Online**, the note goes to the server, which adds the player's name, Voyager, team, map, match clock, its own build and the client's build, saves it, prints one line to its log and answers "Playtest note sent. Thanks!" in the kill feed. On the live VPS notes land in `/opt/moba/main/playtest_reports` (see [deploy/server/README.md](../../deploy/server/README.md#reading-playtest-notes)).
- **Offline**, the game saves the note itself and the feed says where: a `playtest_reports` folder next to the game's exe, or the user data folder (`%APPDATA%\Godot\app_userdata\Ryan's Relay\playtest_reports` on Windows) if that isn't writable or the game runs from the editor.

Each note is `<date>_<time>_<player>.txt` (details, then the note) plus `<same name>.jpg` (the screenshot, at most 1024 px wide). `notes.jsonl` has every note one per line, and `index.html` lists them all, newest first, with their screenshots: copy the folder and open `index.html`. Code: `ui/playtest_note.gd` (the box), `core/playtest_reports.gd` (saving), `DedicatedServer.rpc_playtest_note` (protocol 30). Tests: `godot --headless --path . res://tests/playtest_note_smoke.tscn` offline, and `tests/server_smoke.tscn` against a local server checks the server saves one.

## Feedback and bug reports

The main menu's **Feedback / Report bug** button opens a form: Bug or Feedback, a message (up to 1,500 characters), an optional name, and an "Attach system info and recent log" box (on by default: game version, OS, CPU, graphics card, screen and window size, and the last 50 lines of the game's log, with the player's home folder replaced by `~`). "See what's attached" shows exactly what will be sent. Send posts it to a Discord channel through a webhook, as an embed with the log attached as `log.txt`. Mentions are switched off, so `@everyone` in a report can't ping anyone. One report every 30 seconds; a failed send keeps the text.

**Set up (once):**

1. In Discord, open the channel for reports: **Edit Channel > Integrations > Webhooks > New Webhook > Copy Webhook URL**.
2. Copy `feedback.example.cfg` to `feedback.cfg` in the project folder and paste the URL into `webhook_url`. `feedback.cfg` is in `.gitignore`, so the URL never goes to GitHub.
3. Export as usual. Both export presets bundle `feedback.cfg`, so players' copies can send reports.

Without a `feedback.cfg` the form still opens but says reports aren't set up and Send stays off. A `user://feedback.cfg` overrides the project one, and the `RELAY_FEEDBACK_WEBHOOK` environment variable overrides both. Anyone who digs the URL out of the game files could post to that channel; if that happens, delete the webhook in Discord, make a new one and re-export. Test: `godot --headless --path . res://tests/feedback_smoke.tscn` (uses a fake webhook on 127.0.0.1).
