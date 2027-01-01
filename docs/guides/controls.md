# Controls

_Every key and mouse input, the F3 playtest notes and the feedback form._

## Controls

The in-match Controls list shows punctuation keys by their printed symbols. Look for the mark on the key when checking a binding.

| Input | Action |
| --- | --- |
| Right-click ground | Move (hold to keep steering) |
| Right-click enemy | Attack it |
| A, then left-click | Attack-move: attacks the enemy under the cursor (or the nearest one within 4 m of the click); on open ground, walks there and attacks enemies that come into range on the way |
| S | Stop |
| Q / W / E / R | Cast using the mode selected for each key (R is your ultimate) |
| Hold the grave accent key (left of 1 on US keyboards) | Target Voyagers only with right-clicks, attack-moves and hover outlines |
| Arrow keys or middle-mouse drag | Pan the camera. A locked camera returns when you release the controls. |
| Ctrl + Q / W / E / R | Spend a skill point on that ability (or click its gold +) |
| Ctrl + 1 / Ctrl + 2 | Take the left or right talent when one is open |
| Ctrl + 1-4 | Buy a stat with a leftover skill point |
| B | Recall (8 s, canceled by moving, casting, taking damage or being stunned; enemies who can see you see it charge) |
| 1 to 6 | Use the item in that slot: drink a consumable, or fire an item's active at the cursor |
| Drag an item | Move it to another item slot (swaps with what's there; the number key follows the item) |
| 7 (hold, let go) | Preview a ward's sight at the cursor, then place it (uses a charge of your ward-slot item) |
| D / F | Use your first / second utility spell at the cursor (Revive works while dead) |
| C | Toggle the dashed ring with tick marks that shows your attack range |
| H | Last-hit helper on/off (off by default). Reset Everything turns it off in Practice. Leaving restores your usual setting. |
| Space (hold) | Center camera on your Voyager |
| Y | Lock / unlock camera (unlocked: pan at screen edges) |
| Mouse wheel | Zoom |
| Left-click / drag on the minimap | Move the camera there (locked: it goes back to your Voyager when you let go; unlocked: it stays) |
| Right-click on the minimap | Move your Voyager there (hold and drag to steer) |
| Alt + 1-4 (hold) or hold left-click on an ally portrait | Look at that ally (portraits sit above the minimap or on a screen edge: Settings > Gameplay > Camera > Portrait Position; let go to look back) |
| Backspace (hold) | Look at the newest alert: a team ping or an ally in trouble (Jump To Alert, off by default) |
| Settings (F10) > Camera | Switch each camera extra on or off: Ally Camera Keys, Ally Portraits, Jump To Alert (off), Smooth Camera Return (off: the camera glides back after a teleport, respawn or look elsewhere), Off-Screen Ally Arrows (edge arrows to allies under 35% health taking damage) and Teleport Landing Preview (the camera shows where your base teleport or Relay Transit lands). Screen Impact is on the Video page under Visual Effects (a light camera kick and a split-second hold of the bodies when your ultimate hits an enemy Voyager; off also stops the small shakes of big strikes nearby). Test: `godot --headless --path . res://tests/camera_controls_smoke.tscn` |
| Enter / Shift + Enter | Open Team / All chat |
| V (tap) or Alt + left-click | Ping Look Here on the ground or minimap, or Focus on a visible enemy |
| Alt + left-click a HUD slot or objective timer | Tell your team the current ability, utility spell, item or objective status |
| Ctrl + left-drag on the minimap | Draw a line for your team. It fades after 4 seconds. |
| V (hold) or Alt + left-click and drag | Ping wheel: move toward Need help, On my way, Objective, Danger or Enemy missing and let go (right-click or Esc cancels) |
| R | Play again after the match ends |
| P | Open / close the shop (Esc also closes it) |
| Tab (hold) | Scoreboard |
| G / T (5v5) | Interact (ruins, salvage and your team's stored relay cells) / teleport from your fountain to a Signal Cell beacon your team planted |
| Left-click the strip on the left (5v5) | [Team Ordnance](../design/maps-and-modes.md#5v5-mode-map-and-team-systems): Recon Satellite, Supply Pod, Rail Strike, Siege Walker (after your team captures the enemy Jammer); no keys by default, bind Ordnance 1 to 4 in Settings > Controls |
| F9 | Pause the match (online, where the lobby's rules allow it) |
| Ctrl + F / Ctrl + Shift + F | Vote yes / no on a surrender |
| 8 (5v5) | Use your relic's active (Gravity Anchor) |
| F1 | Back to Voyager select (restarts the match) |
| F10 | Settings: Video (windowed or fullscreen, UI Scale with Auto by default), Audio (volume per bus, mute), Gameplay, and Controls (every binding listed; Edit Key Bindings remaps every key above) |
| F11 or Alt+Enter | Switch between windowed and fullscreen (saved for next time) |
| F2 | Show or hide the controls reminder (top right). It's open in your first match, then remembers your choice (`user://hud.cfg`) |
| Shift + F2 | Show or hide the FPS and ping counter, a small faint line in the bottom corner the minimap isn't in (also under Settings > Video). Ping shows only in online matches |
| (mouse) | During a match the cursor stays inside the game window, windowed or fullscreen, so edge panning and clicks near the edge never land on another window. Alt+Tab (or the game losing focus) frees it; coming back confines it again; leaving the match frees it |
| F3 | Playtest note: type a line about what just happened and press Enter; it's sent with a screenshot (see [Playtest notes](#playtest-notes-f3)) |

**Shop:** type in the search box to find items by name or stat ("NRG", "kinetic", "lifesteal"; several words must all match). Use the class and stat tabs to narrow the results. **Clear Filters** returns both tabs to All, clears the search and turns off Can Afford. Enter, Esc or a click anywhere else hands the keys back to the game. Left-click an item for its stats and its **build path**: what it builds into on top, the item, and its recipe tree down to base components, with each part's cost and the parts you own framed green; click any part to see its details (the build path stays on the item you're building, with a Back button), right-click to buy it. Right-clicking a part of the item you're building, in the tree or the item list, buys it without leaving that item. Clicking an item you own offers Sell. Right-click an item (or press Buy) to buy. Test: `godot --headless --path . res://tests/shop_search_smoke.tscn` (add `-- /tmp/shots` without `--headless` for screenshots). Buying, selling and undo work inside your fountain or anywhere while you're dead and waiting to respawn; you can browse anywhere. (Tests: `godot --headless --path . res://tests/shop_while_dead_smoke.tscn` offline; online, start `res://tests/shop_dead_server.tscn -- --port=7777 --quick-draft` and run `res://tests/shop_dead_client.tscn -- --port=7777`.) Prices show what you'd pay now, after components you own. At the top, "Recommended for <Voyager>" shows that Voyager's build paths (buttons 1 to 3): starter, boots, three core items in buy order, flex picks for the last slots and a relic, with the reason for each pick in its tooltip. Left-click a pick for details, right-click to buy. "Suggested next" points at the next item you don't own on the path shown; it's only a suggestion.

**Shop filters and layout.** Choose a class tab under the search bar, then select a stat on the left to narrow the list. Select All to search across classes. Turn on **Can Afford** to show purchases within your budget, and use the sort menu to order each section by price or name. Drag the shop's left edge to change its width or its bottom edge to change its height. The shop remembers its size. Double-click either edge to restore the default size.

**Item bar** (bottom center): your six item slots plus the ward slot, each showing the item's icon. Hover a slot for its name and stats. Left-click opens it in the shop, where you can sell it; while the shop is open, hover a sellable slot to see its Sell button and refund. Click the button or right-click the slot to sell. The Undo button names the transaction it will reverse. Each slot shows its number key (1 to 6, and 7 for the ward slot); press it to use that item. Drag an item onto another slot to swap them, online too. Salvager's Kit shows its quest progress as a gold strip. The ward slot shows its charges, with a green strip filling toward the next one. A consumable shows how many are in its stack, its cooldown, and a strip that drains while it restores.

**HUD:** the bottom panel shows your level (the purple ring is XP; a gold +N badge means unspent skill points), your passive (P, with its cooldown or attack counter), Q/W/E/R with cooldowns and rank pips underneath (a gold + means you can learn a rank now) (blue means not enough mana, gold means an empowered attack such as Charged Slug is primed; hover for numbers), your utility spells on D and F with their cooldowns, health with any shield in white, mana, gold, CS, K/D/A and stats. The minimap (bottom right) shows the lane, structures, minions, Voyagers, wards you can see and the camera's view. The top bar shows the clock, each team's kills and towers left. Kills and fallen towers appear on the right. Hold Tab for the scoreboard. When the match ends, the post-game screen takes over (see [Post-game stats and MVP](../design/post-game-stats.md#post-game-stats-and-mvp)).

Voyager health bars have a mark every 250 health and a longer one every 1000 (past 4000 health, only the longer ones). Your own Voyager has a white ring inside its team ring and a slightly larger bar with a white frame that only you see. Minions show a bar only once they are hurt or shielded, and it fades behind a Voyager. In a crowd only the bars stack (`visuals/plate_stack.gd`): yours never moves, the others rise just clear of each other, copies included, and a name hides while a bar or another name would cover it. Test: `godot --headless --path . res://tests/fight_clarity_smoke.tscn`.
Every Voyager has a thin mana bar under its health bar (Voyagers without mana have none); online, other Voyagers' mana arrives as a share of their maximum in each snapshot.
The last-hit helper (H) turns a minion's health bar **white** when your next auto-attack will kill it. It's off by default; use it only for practice.

**N** opens the full Death Recap while you are dead: everyone who hurt you, with which abilities, and for how much.

Enemy cooldowns don't show over their heads. In 1v1 single player you can turn on **Show enemy cooldowns** on Voyager select (off by default) to practice cooldown trading: an enemy's ability and spell cooldowns then appear under its health bar once you've seen them used. Test: `godot --headless --path . res://tests/enemy_cooldowns_smoke.tscn`.

### Casting and minimap controls

Choose a mode for each ability under **Settings > Controls > Casting**. Abilities that need no target still cast immediately.

| Mode | How to cast |
| --- | --- |
| Quick Cast | Press the key. |
| Quick Cast With Indicator | Hold to preview the shape, then release to cast. |
| Normal Cast | Press to preview, then left-click to cast. Press the same key again to cancel. |

Right-click or press Esc to cancel either preview. Aim over the minimap to send a skillshot in that direction or place a ground effect within reach. A left-click on the minimap confirms Normal Cast or a pending attack-move. Turn on **Attack-Move On Key Press** under **Settings > Controls** to skip the confirmation click for attack-move.

Under **Settings > Gameplay**, open **Minimap** to change its size, move it to either bottom corner or switch between portraits and letter markers. Open **Camera** to adjust Edge Pan Speed. Rebind panning under **Settings > Controls > Edit Key Bindings > Camera**.

### Cursor cues

The steel arrow changes to a red blade over an attackable target, a green shield arrow over an ally and a cyan arrow with a gold spark over interactive controls. A cyan reticle means you are aiming an ability, ward, teleport or calldown. Red brackets mean attack-move is waiting for a click.

Under **Settings > Video**, adjust **Cursor Size** or turn off **Custom Cursor** to use the system pointer. Hover **Settings** on the main menu to see its current shortcut.

### Match chat

Press **Enter** for Team or **Shift + Enter** for All. All reaches every player, including all three teams on The Delta. With chat open, press **Tab** to switch channels, **Enter** to send or **Esc** to cancel. Quick chat buttons send preset lines. Rebind Team Chat and All Chat under **Settings > Controls > Edit Key Bindings**.

Click a name in chat to toggle mute, or use `/mute Name`, `/unmute Name` or `/mute all`. Mutes last until you close the game. You can still chat while dead and on the results screen. Spectators and replays do not receive match chat.

### Reading pings and ability previews

You can identify a team ping by its badge. Look Here uses an eye, Danger an exclamation mark, On My Way arrows, Enemy Missing a question mark, Need Help a plus sign and Objective a crosshair. Danger is orange, On My Way teal and Look Here cyan on the wheel, map and minimap.

Hover an ability icon to see its range and shape in the ability's color. The dashed boundary shows reach. Chevrons show the direction of travel, and the preview follows the way your Voyager faces.

For **base teleport**, press T in the fountain and click a lit beacon on the map or minimap. If your team has no beacon, T tells you. The [Relay Transit utility spell](../design/utility-spells.md) has different targets. Aim near an allied tower, ward or lane minion. For a moving minion, the marker stays where the minion stood when you started casting.

## Practice Range

Open **Play > Practice Range**. Change the defaults in **Settings > Controls > Edit Key Bindings > Practice Range**. Close Settings or the Voyager picker before using practice shortcuts. Opening the Shop hides the Practice Tool until you close the Shop.

| Input | Action |
| --- | --- |
| F4 | Show or hide the [Practice Tool](../design/maps-and-modes.md#practice-range) |
| Shift + F4 | Show or hide the damage meter |
| F5 | Refill health and mana |
| F6 | Teleport to the cursor |
| F7 | Place the selected dummy at the cursor |
| Alt + click a dummy | Edit that dummy |
| F8 | Spawn a minion wave |

## Playtest notes (F3)

During a match (or on the post-game screen), **F3** takes a screenshot and opens a small box in the lower middle of the screen. Type one line (up to 500 characters) and press **Enter** to send it; **Esc**, or F3 again on an empty box, cancels. The match keeps running and the mouse still plays; only the keyboard goes to the box, so typing never casts, buys or restarts anything. One note every 15 seconds. F3 can be remapped in Key bindings ("Playtest note").

- **Online**, the note goes to the server, which adds the player's name, Voyager, team, map, match clock, its own build and the client's build, saves it, prints one line to its log and answers "Playtest note sent. Thanks!" in the kill feed. On the live VPS notes land in `/opt/moba/main/playtest_reports` (see [deploy/server/README.md](../../deploy/server/README.md#reading-playtest-notes)).
- **Offline**, the game saves the note itself and the feed says where: a `playtest_reports` folder next to the game's exe, or the user data folder (`%APPDATA%\Godot\app_userdata\Ryan's Relay\playtest_reports` on Windows) if that isn't writable or the game runs from the editor.

Each note is `<date>_<time>_<player>.txt` (details, then the note) plus `<same name>.jpg` (the screenshot, at most 1024 px wide). `notes.jsonl` has every note one per line, and `index.html` lists them all, newest first, with their screenshots: copy the folder and open `index.html`. Code: `ui/playtest_note.gd` (the box), `core/playtest_reports.gd` (saving), `DedicatedServer.rpc_playtest_note` (protocol 30). Tests: `godot --headless --path . res://tests/playtest_note_smoke.tscn` offline, and `tests/server_smoke.tscn` against a local server checks the server saves one.

## Feedback and bug reports

The main menu's **Feedback** button opens a form: Bug or Feedback, a message (up to 1,500 characters), an optional name, and an "Attach system info and recent log" box (on by default: game version, OS, CPU, graphics card, screen and window size, and the last 50 lines of the game's log, with the player's home folder replaced by `~`). "See what's attached" shows exactly what will be sent. Send posts it to a Discord channel through a webhook, as an embed with the log attached as `log.txt`. Mentions are switched off, so `@everyone` in a report can't ping anyone. One report every 30 seconds; a failed send keeps the text.

**Set up (once):**

1. In Discord, open the channel for reports: **Edit Channel > Integrations > Webhooks > New Webhook > Copy Webhook URL**.
2. Copy `feedback.example.cfg` to `feedback.cfg` in the project folder and paste the URL into `webhook_url`. `feedback.cfg` is in `.gitignore`, so the URL never goes to GitHub.
3. Export as usual. Both export presets bundle `feedback.cfg`, so players' copies can send reports.

Without a `feedback.cfg` the form still opens but says reports aren't set up and Send stays off. A `user://feedback.cfg` overrides the project one, and the `RELAY_FEEDBACK_WEBHOOK` environment variable overrides both. Anyone who digs the URL out of the game files could post to that channel; if that happens, delete the webhook in Discord, make a new one and re-export. Test: `godot --headless --path . res://tests/feedback_smoke.tscn` (uses a fake webhook on 127.0.0.1).
