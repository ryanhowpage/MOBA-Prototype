# Relay Design Tools: desktop app spec

One small Windows app that bundles Ryan's design tools as tabs and keeps them in
sync with DEV (`beta/nebula-touched`). Requested by Ryan on 2026-12-03.

## Tabs (pages are already in `tools/design_app/pages/`)

| Tab label | Folder | Notes |
| --- | --- | --- |
| Release Board | `board/` | Drag board. Uses `window.claude.use("db")` when present; in the app that is missing, so it falls back to localStorage (fine). |
| Main, DEV And Roadmap | `roadmap/` | Static status page, updated by hand in docs passes. |
| Item Gold Ledger | `ledger/` | `const ITEMS=[...]` is built from `data/items/*.tres`. |
| Voyager And Item Review | `review/` | Weekly review sheet (Ryan, 2026-12-12; replaces the Item and Voyager Codex tabs). Two tabs: every LIVE Voyager kit and item with editable numbers, verdicts, release timing and notes, changes since last week's LIVE highlighted, bot-sim win rates, played-with and played-against tables, item buyers and buy timing. Data in `<script id="data" type="application/json">`, rebuilt weekly by Claude. Edits use `db` on claude.ai and localStorage in the app. Send To Claude (kind `review`). |
| Item and Voyager Codex | `item-codex/`, `voyager-codex/` | No longer tabs. Still generated, because the Item Rework sheet reads item icons from `item-codex/`. |
| Voyager Changelist | `changelist/` | Every Voyager's changes from the LIVE and DEV patch notes, with buff / nerf / adjustment / rework counts. `changes.json` is rebuilt by `gen/changelist_data.py` on each build (needs full git history for LIVE marks and the git trail; falls back to the committed copy). |
| Build Creator | `build-creator/` | Same pattern. Saves builds in localStorage. |
| New Item Form | `new-item/` | Needs "Send To Claude" (below). |
| New Voyager Form | `new-voyager/` | Needs "Send To Claude". |
| Voyager Rework Sheet | `rework/` | Loads `voyagers.json` next to it with `fetch`. Needs "Send To Claude". |
| Item Rework Sheet | `item-rework/` | Loads `items.json` next to it (built by `gen/item_rework_data.py`). Needs "Send To Claude" (kind `item-rework`). |

Redesigned in one shared look on 2026-12-22 (Ryan picked it): see "The shared look" in
`README.md`. Do not change balance numbers from here.

## App (Go, same stack as `launcher/`)

- New folder `tools/design_app/app/`, module `relaydesign`, Go 1.26,
  `github.com/jchv/go-webview2` (copy the launcher's WebView2-missing handling).
  Build with `GOOS=windows GOARCH=amd64 CGO_ENABLED=0`, `-H windowsgui -s -w`.
  Output `RelayDesignTools.exe`, portable, no installer, no admin rights.
- Window 1400x900, resizable. Left column: tab list + **Sync** button + a line
  "Synced to DEV `<short commit>` at `<local time>`" (or "Offline: showing copy from ...").
  Right: the selected page in an iframe (or navigate the webview; your call).
- Serve pages from a local HTTP server bound to `127.0.0.1` on a **fixed port**
  (47821; if busy, try 47822..47830) so `fetch('voyagers.json')` works and
  localStorage persists between runs (localStorage is per origin, so the port must be stable).
- Page cache: `%LOCALAPPDATA%\RelayDesignTools\pages\`. First run seeds it from
  a copy embedded with `go:embed` (so the app works offline on day one).

## Sync (no GitHub API: Ryan hit the API rate limit today)

- Source: the public repo over raw CDN, branch `design-app-pages` (built by CI, below):
  `https://raw.githubusercontent.com/ryanhowpage/MOBA-Prototype/design-app-pages/manifest.json`
- `manifest.json` = `{"commit": "<DEV sha>", "built_at": "<ISO>", "files": {"ledger/index.html": {"sha256": "...", "size": 123}, ...}}`.
- Sync = GET manifest (send `If-None-Match` with the saved ETag; 304 means nothing to do),
  then download only files whose sha256 differs from the local cache, verify size + sha256,
  write to a temp file and rename into place, delete files no longer listed. Then reload the open tab.
- Run one Sync automatically at start-up, then only on button press. No background polling.
- Any failure leaves the old cache untouched and shows the error in the status line.

## Send To Claude (Ryan, 2026-12-03)

Ryan wants the New Item form, New Voyager form and Rework Sheet outputs to go
straight to Claude for design work.

- Bridge: the app exposes `POST http://127.0.0.1:<port>/api/send-to-claude`
  with JSON `{"kind": "new-item" | "new-voyager" | "rework" | "item-rework", "subject": "...", "body": "<the summary text>"}`.
  Accept only requests whose `Origin` is the app's own origin.
- Each of the three pages gets a **Send To Claude** button next to Copy, enabled when the
  summary text exists. On success show "Sent to Claude. A design thread will pick it up."
  When the page is not running inside the app (no bridge), hide the button.
- Delivery = a relay message file, written the git-free way (the PC sync helper pushes it):
  `<relay-mailbox>/agents/inbox/claude/<UTC yyyyMMdd-HHmmss>-ryan-<kind>.md` in the
  AGENTS.md message format: `from: ryan`, `to: claude`, `type: task`,
  `subject: <Design request: ...>`, `sent-at`, `---`, then the body.
- Find the relay-mailbox folder: setting in `%LOCALAPPDATA%\RelayDesignTools\config.json`
  (`"relay_mailbox": "C:\\..."`); if unset, try `%USERPROFILE%\relay-mailbox`,
  `%USERPROFILE%\Documents\relay-mailbox`, `%USERPROFILE%\Desktop\relay-mailbox`, then ask
  once with a folder picker and save it. If the sync helper is not running, say so in the
  confirmation ("Saved; it goes out when the relay sync helper is running").
- The three pages already have a **Release timing** field (Within The Week / Two Weeks /
  More Than Two Weeks, added 2026-12-03) and it is in the summary text. Put it in the
  message subject too, e.g. `Design request (Two Weeks): New Item`.
- Also keep a copy in `%LOCALAPPDATA%\RelayDesignTools\sent\` for history.

## CI: keep the pages current (`.github/workflows/design-app-pages.yml`)

- Trigger: pushes to `beta/nebula-touched` and `main`, plus `workflow_dispatch`.
- Steps: checkout DEV, run `python3 tools/design_app/gen/build_pages.py out/`, push `out/`
  as the single commit of orphan branch `design-app-pages` (force push is fine; it only holds generated files).
- `build_pages.py`:
  - copies every page folder from `tools/design_app/pages/` to `out/`;
  - regenerates `rework/voyagers.json` with `gen/rework_build_data.py`;
  - regenerates `item-rework/items.json` with `gen/item_rework_data.py` (pass the item-codex page for icons);
  - regenerates the Ledger's `const ITEMS=[...]` from `data/items/*.tres` (fields per item:
    `id`, `n` display name, `t` tier, `c` cost, `s` stats dict, `b` boots flag, `a` has ability, `x` ability text; match the current page's values for today's data before you switch it on);
  - On each DEV or main push, Godot exports game data from both branches. The generator refreshes the Voyager and Item Codex cards from DEV and uses main for the comparison counts and new-on-DEV markers. Authored copy and artwork stay in the page templates. Local builds without snapshot flags use the committed pages. The Build Creator's Voyager kits, base stats, recommended builds and every shop item come from the same DEV export;
  - re-embeds every Voyager portrait, passive and ability icon (Voyager Codex, Build Creator) and item icon
    (Item Codex, Build Creator, and through it the Item Rework sheet) from DEV's `art/` folders on every build,
    shrunk to small WebP with Pillow, so redrawn art reaches the pages; pictures with no DEV file keep the embedded copy;
  - writes `theme/build.js` with the DEV commit and date that the pages show, and `manifest.json` with the DEV commit sha.
- Also build `RelayDesignTools.exe` in the same workflow and upload it as a run artifact.

## iPad / browser version (Ryan, 2026-12-13)

Same pages as an installable home-screen web app (PWA), hosted by GitHub Pages from the
`design-app-pages` branch (repo Settings > Pages > Deploy from branch `design-app-pages`, `/`).
`build_pages.py` adds `web/` (shell, `app.webmanifest`, `sw.js`, icons) and `.nojekyll`; the
web files are in `manifest.json` so the service worker caches them too. Tabs come from
`app/tabs.json`, shared with the Windows app. Sync = fetch the manifest uncached, fetch changed
files uncached, verify size + sha256, then replace the cache in one step. Send To Claude stays
Windows-only: the web shell exposes no bridge, so the button never appears and no token is published.

## Done means

PR to `beta/nebula-touched` with the app, the three button edits, `build_pages.py`, the
workflow, `tools/design_app/README.md` (how to run, where files live) and a Go test for the
manifest diff + sha check. Neon reviews; Claude does the final check and ships the exe to Ryan's PC.
