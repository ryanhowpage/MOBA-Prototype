# Relay Design Tools

Download the latest DEV build of RelayDesignTools.exe from the link in the newest *Relay Design Tools* workflow run (it lives in the update bucket under the DEV tester code, so the link is private) and launch it on Windows x64. The app uses Microsoft Edge WebView2 and offers the Microsoft download page if the runtime is missing.

The sidebar opens the ten tools. The app starts with embedded pages, checks DEV on launch, and checks again when you press **Sync**. A successful update reloads the selected page. If the network or validation fails, the status line identifies the available copy. The app normally uses port 47821, with fallback through 47830. Board and form drafts belong to the browser origin, including the port.

When the app finds a local relay mailbox, **Send To Claude** delivers the current form summary or rework order to the local relay. The subject includes the release timing from that summary. The relay sync helper delivers queued requests when running.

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
# A local build has no update address and shows only its built-in pages; add
# -X main.cdn=https://<endpoint>/<bucket>/design/<DEV code>/pages/ to sync.
```

CI regenerates the ledger and both rework datasets from DEV and uploads the generated pages and manifest (last) to the update bucket at design/<DEV code>/pages/. Codex and Build Creator pages use the committed snapshots. The desktop client fetches the manifest and changed files from there (the repository is private).
