# UI Style

_UI wording and style rules. Moved out of the top-level README on 2026-12-12; see [the docs index](../README.md)._

## UI style

Use Inter for body text and Chakra Petch for headings and large numbers. The main menu highlights Play. Quit uses the same button frame as the other menu actions so it stays legible over the live scene. The shop underlines the selected class tab and dims prices the player cannot afford.

**Settings > Video > Menu Background** offers **Live 3D Scene** and **Fight Clips**. The menu buttons and selection controls appear first. The 3D backdrop and selection pedestal fade in when ready. Opening the Voyager browser, Patch Notes or Items pauses rendering of the covered menu scene. The live scene opens with the last Voyager you played and cycles through featured Voyagers. Choose Fight Clips to reduce graphics load.

In offline select, online draft and The Spire, the selected Voyager idles on a pedestal lit in its class color. A ring pulses when the pick changes. Selection, HUD and scoreboard use headshots, the broadcast draft uses its own portrait set, and loading cards use the larger splash artwork.

On the HUD, the stats grid sits left of the level badge. A cyan ring means an ability is ready. A clockwise sweep tracks cooldown, a mana ring signals insufficient mana and a gold notch above the slot marks an available rank.

The minimap places live markers over a painting of each map. Unseen terrain remains shaded even where the underlying art shows through. Scoreboard portraits have team-colored borders. A gray portrait with a countdown shows when a dead Voyager will return. The post-match rows and MVP card also show portraits. Match, spectator and post-game scoreboards show utility spell icons. Hover for a name. A dim icon with a countdown shows a spell recharging.

In **Patch Notes**, press Up or Down to move between days. Each card lists the patch, date and change count. The selected banner shows counts by section and portraits of affected Voyagers. Individual notes use portraits and item icons to identify what changed.

**Buttons use Title Case.** Every word on every button label starts with a capital letter, short words included: Quit To Desktop, Open The Replays Folder, Add To Build. That covers buttons, checkboxes and dropdown entries, whether set in code, scenes or data (talent and stat choices, build names). In-match announcements use Title Case, including the kill feed, objective callouts, smart pings, system chat and pause, respawn and surrender banners. Ordinary body text, tooltips and status lines stay in sentence case, except on the main menu, where everything is Title Case: captions, tooltips, text box hints, status and error lines, key art captions and the version line. Test: `godot --headless --path . res://tests/button_title_case_smoke.tscn` scans the UI code for button labels and opens the menus, Voyager select, the HUD, shop and Esc menu to read every button on screen.
