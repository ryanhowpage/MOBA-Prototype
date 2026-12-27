# Relay Design Tools

Download the [latest DEV build of RelayDesignTools.exe](https://github.com/ryanhowpage/MOBA-Prototype/releases/download/design-tools-latest/RelayDesignTools.exe) and launch it on Windows x64. The app uses Microsoft Edge WebView2 and offers the Microsoft download page if the runtime is missing.

**When the repository is private**, that link and the GitHub Pages address below stop working. CI then publishes the app and the pages once a day (or when *Relay Design Tools* is run by hand) to a private address in the launcher's storage, which `python tools/server_publish.py design-base` prints. Download `RelayDesignTools.exe` from there once, and on the iPad open `index.html` there and add it to the Home Screen again.

The sidebar opens the tools, including the weekly Voyager And Item Review sheet (it replaced the two codex pages). The app starts with embedded pages, checks DEV on launch, and checks again when you press **Sync**. A successful update reloads the selected page. If the network or validation fails, the status line identifies the available copy. The app normally uses port 47821, with fallback through 47830. Board and form drafts belong to the browser origin, including the port.

When the app finds a local relay mailbox, **Send To Claude** delivers the current form summary or rework order to the local relay. The subject includes the release timing from that summary. The relay sync helper delivers queued requests when running.

## iPad and other browsers (home-screen web app)

The same pages are served over HTTPS by GitHub Pages from the `design-app-pages` branch:
<https://ryanhowpage.github.io/MOBA-Prototype/>. On an iPad, open that link in **Safari**, tap
**Share**, then **Add to Home Screen**. The icon opens full-screen with the same sidebar tabs.

- Every generated file is cached by a service worker (`web/sw.js`), so the tools open offline.
- **Sync** (and every launch) fetches `manifest.json`, downloads only files whose sha256 changed,
  verifies size and sha256, then swaps them in together. A failure keeps the old copy and says so.
- On narrow screens (iPad portrait, split view) the tab list becomes a drawer behind the ☰ button;
  on wide screens ☰ hides the list to give the page the full width.
- **Send To Claude is not offered on the web version.** The pages only show it inside the Windows
  app (`bridge.js` needs the app's local bridge), so no relay-mailbox credential is ever published.
- Drafts and board positions live in the web app's own storage on that device; they do not move
  between the iPad and the Windows app.
- Files: `web/index.html` (shell; its tab list is filled from `app/tabs.json`, the same file the
  Windows app embeds), `web/app.webmanifest`, `web/sw.js`, `web/icons/` (Astronaut icon).
  `gen/build_pages.py` copies them into the output and adds `.nojekyll`.

## Local files

Under `%LOCALAPPDATA%\RelayDesignTools`, `pages\current.json` selects the active page directory, `webview\` holds browser storage, and `sent\` holds submitted messages. To point to a custom mailbox, put `{"relay_mailbox":"D:\\Projects\\relay-mailbox"}` in `config.json`. The app also looks in your profile, Documents and Desktop.

## Developer build

From the repository root, use Python 3 and Go 1.26 on Windows. The generator takes a fresh output directory. For a rebuild, move the previous generated seed aside first.

```powershell
python tools/design_app/gen/build_pages.py tools/design_app/app/seed
cd tools/design_app/app
$env:CGO_ENABLED = '0'
$env:GOARCH = 'amd64'
go test ./...
go build -trimpath -ldflags '-H windowsgui -s -w' -o RelayDesignTools.exe .
```

## The shared look

Every page and both app frames use one look, the same as the launcher's.

- `pages/theme/theme.css` holds the colors, type, buttons, fields, panels and tables, and `pages/theme/fonts/` the two fonts, so nothing loads from the internet. Each page links it first and adds only what it alone needs. Cyan marks things you can press; amber marks changes.
- `pages/theme/forms.css` and `choices.js` are for the two request forms (a dropdown shown as picture buttons), and `rework.css` and `rework.js` for the two rework sheets.
- `gen/build_pages.py` also writes `theme/build.js`, the DEV commit and date that the pages name. Keep commits and times out of the other files, or every push makes each Sync download them again.
- `app/shell.html` (Windows) and `web/index.html` (iPad) repeat the colors, so the frame shows before any page loads. `app/tabs.json` gives each tab its name, heading and icon for both.
- `gen/build_pages.py` writes the pictures the pages load to `art/`: `splash/<id>.jpg`, `portraits/<id>.webp` and `items/<id>.webp`, plus the ability icons in `rework/icons.json`. New art shows up on the next build. A page keeps working when a picture is missing.

Every push to DEV or main rebuilds the pages in CI (`design-app-pages.yml`) and publishes them to the `design-app-pages` branch:

| Page | Where its content comes from |
| --- | --- |
| Item Gold Ledger, both Rework Sheets, Build Creator, all portraits and icons | Rebuilt from DEV on every push (the Build Creator also marks what differs from LIVE) |
| Voyager Changelist | Rebuilt from the patch notes and git history on every push |
| New Voyager Form | Class counts are rebuilt; the text is written by hand |
| Voyager And Item Review | Rebuilt by Claude every Monday from LIVE and the newest bot sims. Run `node tools/design_app/test_review_filters.cjs` after each rebuild |
| Release Board, Main, DEV And Roadmap, New Item Form | Written by hand; update them in docs passes |

A local build without `--codex-data` keeps the committed snapshot of the Build Creator, and the Voyager Rework Sheet shows no in-game ability text. The desktop client fetches the manifest and changed files from the raw CDN.
