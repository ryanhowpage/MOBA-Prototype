# UI Style

_UI wording and style rules. Moved out of the top-level README on 2026-12-12; see [the docs index](../README.md)._

## UI style

Use Inter for body text and Chakra Petch for headings and large numbers. The main menu highlights Play. The shop underlines the selected class tab and dims prices the player cannot afford.

On the HUD, the stats grid sits left of the level badge. A cyan ring means an ability is ready. A clockwise sweep tracks cooldown, a mana ring signals insufficient mana and a gold notch above the slot marks an available rank.

**Buttons use Title Case.** Every word on every button label starts with a capital letter, short words included: Quit To Desktop, Open The Replays Folder, Add To Build. That covers buttons, checkboxes and dropdown entries, whether set in code, scenes or data (talent and stat choices, build names). Body text, tooltips and status lines stay in sentence case, except on the main menu, where everything is Title Case: captions, tooltips, text box hints, status and error lines, key art captions and the version line. Test: `godot --headless --path . res://tests/button_title_case_smoke.tscn` scans the UI code for button labels and opens the menus, Voyager select, the HUD, shop and Esc menu to read every button on screen.
