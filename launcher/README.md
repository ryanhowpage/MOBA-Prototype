# The Relay Launcher

`RelayLauncher.exe` is a small (about 7 MB) Windows app that installs, updates
and starts the game. The list on the left picks **Main** or **DEV Build** (the `beta` channel in files and commands) and shows what each one needs; both are installed
side by side next to the launcher (`games\main`, `games\beta`), so switching
never re-downloads anything. Players get the launcher once (it fits on
Discord) and it keeps itself and the game up to date from then on.

The launcher checks for game updates when it opens, when you switch versions,
when the game closes, and every five minutes while idle. It checks again when
you press the main button. If **Play** finds a new build, it shows **Update**
and the download size. Press **Update** to install the latest build, then
**Play** to start it. If the server does not respond within eight seconds,
you can still play the installed game.

How installation works:

1. Reads the channel's manifest from the update server: the build's version,
   patch notes, and every file with its size and SHA-256 hash.
2. Compares it with what is installed and downloads only the files that changed
   (3 at a time, continuing one that is cut off, and keeping finished ones if
   an update was interrupted). A download below 1 MB a second for 15 seconds
   continues on a new connection, up to 3 times a file, because one connection
   can get stuck while the player's line is fine.
3. Checks every downloaded file's size and hash before using it.
4. Refuses to swap files while that version of the game is running.
5. Moves the new files into place, removes files the old build had and the new
   one doesn't (never settings, replays or anything else it didn't install),
   then offers **Play**.

If the server can't be reached, **Play Installed** still starts what's there.
**Verify Game Files** re-hashes every installed file of the picked version and
re-downloads any that are missing or damaged (it never starts the game).

**Voyager Test** (`vtest` in files and commands) is DEV plus Voyagers that
aren't released yet, for playing them against bots in practice. It appears in
the list with DEV once a tester has access, installs to
`games\vtest`, and is published to `channels/vtest-<code>/` by
`.github/workflows/voyager-test.yml` (which branches go in is
`.github/voyager-test.cfg`). Its online protocol is ahead of the DEV server's,
so it is offline only.

**DEV is private.** The list shows only Main until someone signs in with
Discord and has the **DEV Tester** role on The Relay's Discord server; the account
service (`tools/accounts`) then hands the launcher the channel code. The code can
also be typed under **Enter Tester Code**. The DEV game server checks the role too, so
a code alone installs DEV but can't join it. DEV is published to `channels/beta-<code>/`, the bucket can't be listed, and every
file is stored under its hash, so without the code there's no way to find it.
The code is `RELAY_BETA_CODE` in the storage env file (and in
`.moba-secrets\beta-tester-code.txt` on Ryan's PC). To change it, publish the
DEV with a new code, then delete the old records with
`python tools/launcher_publish.py remove channels/beta-<old>/manifest.json ...`.
On start it also checks `launcher/latest.json` and replaces itself when a newer
launcher has been published.

## The Relay Spectator

`RelaySpectator.exe` is this same code built with `-X main.flavor=spectator`
(`flavor.go`), for casters. It keeps its own copy of the game, sign-in and
settings next to itself, starts the game with `-- --spectator`, which opens on
live matches and replays (`core/spectator_app.gd`, `ui/spectator_home.gd`), and
updates itself from `spectator/latest.json`. It opens only builds whose manifest
lists the `spectator` feature (`build_features` in `tools/launcher_publish.py`);
Main does not until Ryan opens LIVE to casters. Publishing it is on
hold until Ryan opens the new app to casters: `publish-launcher-app.yml` says how.
After that, raise `SpectatorVersion` in `flavor.go` to publish a new one;
`Version` is the launcher's and stays as it is.

The Spectator is also the stream app: built with `-tags studio` it carries
`stream/` (see its README) and its window shows that package's page
(`studio_windows.go`), with the launcher's part bound in. It has two modes.
**Cast** runs the stream of a match you spectate. **Play** runs the stream of
your own matches and of work on the game, as the Relay Stream app did. Play
shows only on a PC where Relay Stream was used, or when the app was started once
with `-play`; everybody else sees only Cast.

To try a build before it is published, run `./build.sh test`: the copy
is called "Test Copy" and never replaces itself with the published app. Put
it next to the installed `RelaySpectator.exe` to use the same games.

## The Relay Replays

`RelayReplays.exe` (`replays/`) opens replays of past versions. A replay plays
only in a build with the network protocol it was recorded with, so the app reads
the protocol and commit from the `.rrep` file, finds the matching build in the
replay archive, downloads it once into `replay versions\builds\` next to itself,
and starts it with the replay. It lists the replays in the game's own folders and
in any folder a replay was opened from. LIVE replays need nothing else; DEV ones
need the tester code.

Old builds have no switch for opening a replay. The app writes an `override.cfg`
next to the build's exe, which makes Godot load one more script
(`replays/opener.gd`); it waits for the menu and calls `ReplayPlayer.play`. So
`ReplayPlayer.play(tree, path)` and the node name `ReplayPlayer` must stay. Each
old build runs with its own data folder (`replay versions\data\`), with a copy of
the player's screen, sound and key settings, so it can't change the real ones.

The archive is a list per channel, `channels/archive*/index.json`, kept by
`tools/replay_archive.py`: every LIVE build, and for DEV and Voyager Test the
newest build of each protocol. Publishing adds each build to it, and `prune` never
deletes a listed build. `replay_archive.py keep` pins a build for an event. Raise
`Version` in `replays/app.go` to publish a new app.

## The update server

The files live in **object storage at Vultr** (the same host as the game
server), not on the game server. Downloads go straight from the storage
service, so they never take bandwidth or CPU from a live match.

```
channels/main/manifest.json            Main (LIVE) build
channels/beta-<code>/manifest.json     DEV build (private: needs the tester code)
channels/vtest-<code>/manifest.json    Voyager Test build (same code)
channels/<channel>/history/<v>.json    every published build, for rollback
channels/archive*/index.json           which build plays which replays
objects/<ab>/<sha256>                  each file, stored once by its hash
launcher/latest.json                   newest launcher (self-update)
launcher/RelayLauncher.exe             stable download link for new players
```

Everything in the bucket is public-read (the game files aren't secret). Only
publishing needs the keys. GitHub Actions has them as repository secrets, and a
copy on Ryan's PC covers publishing by hand.

### Setup (done 2026-11-30)

Standard Object Storage `relay-updates` in New York (`ewr1.vultrobjects.com`,
$18/month, 1 TB storage and 1 TB transfer included), bucket `relay-updates`.
The launcher's address is `https://ewr1.vultrobjects.com/relay-updates/`. The
keys are in the project's `.secrets/launcher-storage.env` (cloud threads); copy
that file to `C:\Users\ryanh\.moba-secrets\` to publish from the PC. The
workflows read them from the repository secrets `RELAY_S3_ENDPOINT`,
`RELAY_S3_BUCKET`, `RELAY_S3_ACCESS_KEY` and `RELAY_S3_SECRET_KEY`, plus
`RELAY_BETA_CODE` for the DEV address.

### Setting it up again from scratch

1. In the Vultr dashboard: **Products → Cloud Storage → Object Storage → Add
   Object Storage**. Pick the location closest to Chicago, the Standard tier,
   label it `relay-updates`, and add it ($18 a month; the $6 Archival tier is for rarely read files).
2. Open it. On **Overview**, note the **Hostname** (like
   `ewr1.vultrobjects.com`) and the **Access Key** and **Secret Key**.
3. On the **Buckets** tab, **Create Bucket** named `relay-updates` (or any
   lowercase name).
4. On your PC, create `C:\Users\ryanh\.moba-secrets\launcher-storage.env` in
   Notepad with these four lines, filled in:

   ```
   RELAY_S3_ENDPOINT=<Hostname>
   RELAY_S3_BUCKET=relay-updates
   RELAY_S3_ACCESS_KEY=<Access Key>
   RELAY_S3_SECRET_KEY=<Secret Key>
   ```

5. Tell the project the Hostname and bucket name (they're not secret). Never
   paste the keys into chat. The Builds thread then bakes the address into the
   launcher and publishes the first DEV build.

## Publishing

GitHub Actions does the normal publishing:

| What | Workflow | When |
| --- | --- | --- |
| Main (LIVE) | `publish-launcher.yml` | Every push to `main` that changes the game (docs, `deploy/`, `launcher/`, tests, tools and workflows don't count, except the files that publish the build), while `main_auto_publish=true` in `.github/launcher-publish.cfg`. By hand: channel `main` with `PUBLISH MAIN` typed to confirm |
| DEV BUILD | `dev-daily-publish.yml` | After every merge to `beta/nebula-touched` that changes the game, together with the DEV server; merges close together share one update. A daily check at 6 AM ET (11:00 UTC) catches anything missed. By hand: run it with force on, or run `publish-launcher.yml` with channel `beta` and mode `publish` |
| Voyager Test | `voyager-test.yml` | When `.github/voyager-test.cfg` changes, or by hand |
| The launcher itself | `publish-launcher-app.yml` | When `const Version` in `launcher/app.go` changes on DEV or `main` |

### Going back to an earlier build

Run `publish-launcher.yml` with mode `rollback`, the channel (`beta`, `main` or
`vtest`) and the build's version. With the version left empty the run fails and
lists the newest ones. `main` has to be run from the `main` branch with
`PUBLISH MAIN` typed to confirm. A rollback waits for a publish that is running.

The next publish to that channel replaces it, so revert the bad change too (for
`main`, or set `main_auto_publish=false`). It changes only what the launcher
installs: the DEV server stays on its build, so an older DEV may not be able to
join it.

### Old builds

Files of old builds can be deleted from the storage: every LIVE build is kept,
and of DEV and Voyager Test the newest 20 and the one served now. A file goes
only if one of the older builds lists it and nothing that is kept does. Files
that no build lists are left alone. A deleted build can't be rolled back to.

```
python tools\launcher_publish.py prune                         # shows what would go; deletes nothing
python tools\launcher_publish.py prune --delete                # deletes it
python tools\launcher_publish.py prune --delete --allow-large  # also when it is more than half of what is stored
```

It stops without deleting anything if a build's record can't be read or if
anything was uploaded in the last hour, since a publish may be running. A publish
or rollback that starts while it deletes waits for it. Each DEV
publish runs the first command and logs the result; with `prune_delete=true` in
`.github/launcher-publish.cfg` it deletes.

### What an update downloads

The launcher downloads every file that changed, whole. `publish-launcher.yml`
therefore splits the exported game (`tools/split_build.py`):

| File | Holds | Changes |
| --- | --- | --- |
| `MOBA-BETA.exe` | The engine | With a new Godot version or icon |
| `MOBA-BETA.pck` | Code, scenes, data, baked shaders | Every update |
| `packs/models.pck`, `pictures.pck`, `sounds.pck`, `music.pck` | The media in `art/` and `audio/` | When one of their files does |

A pack nobody touched is the same byte for byte, so it is neither uploaded nor
downloaded again. The game loads the packs before anything else
(`core/packs.gd`). If one is missing or doesn't belong to the `.pck`, it says so
and points to **Verify Game Files**. The publish fails if a file is in no pack or in two.

Main, DEV and Voyager Test all work this way; the servers and exports made by
hand stay one file. To go back to one big exe, set `RELAY_SPLIT_PACKS` to `"0"`
in `publish-launcher.yml`: the launcher removes the packs with the next update.
Rolling back to an older one-exe build works too.

### Publishing by hand (fallback)

Use this when Actions can't publish. `tools/launcher_publish.py` needs Python
3.8+ and nothing else. It reads the keys from the env file above, which it finds
in `.moba-secrets` (git-ignored) in the home folder or in this checkout.

```
# a new DEV build (from the exported folder)
python tools\launcher_publish.py build --channel beta --dir builds\BETA-nebula-touched\MOBA-BETA-windows\MOBA-BETA --exe MOBA-BETA.exe --notes data\patch_notes_beta.json

# Main is LIVE: only on Ryan's go-ahead
python tools\launcher_publish.py build --channel main --dir <folder> --exe <exe> --notes data\patch_notes.json --live-approved

python tools\launcher_publish.py launcher --file launcher\build\RelayLauncher.exe --version 1.1.0   # use Version from launcher/app.go
python tools\launcher_publish.py rollback --channel beta --version beta-20261130-1910
python tools\launcher_publish.py status
```

Uploads skip files the bucket already has, and the manifest goes up last, so
players never see a half-uploaded build. Split zips, `join-parts.bat` and logs
are left out. Exe names may not include `5v5-3v3v3`.

To test without the bucket, set `RELAY_S3_ENDPOINT=file:///C:/some/folder` (no
keys): files are written there, and a launcher with a `launcher.cfg` line
`base_url=file:///C:/some/folder/relay-updates/` installs from it.

## Building the launcher

```
cd launcher
./build.sh            # Go 1.26+ and windres; writes the three Windows apps to build/
go test ./...         # updater tests (install, incremental update, damaged
                      # downloads, unsafe paths, no update while running)
```

The address of the bucket is baked in from `config.json` (`base_url`, ending
in `/`, like `https://ewr1.vultrobjects.com/relay-updates/`). A `launcher.cfg`
next to the exe (`base_url=...`) overrides it for testing.

The window is an HTML page (`ui.html`) shown through Microsoft Edge WebView2,
which comes with Windows 10 and 11. On a PC without it the launcher offers
Microsoft's installer. The page is laid out at 1120x680 and zoomed to the
window, which follows the Windows display scale and shrinks on small screens.
`page.go` writes these files into the page: from `shared/`, Latin subsets of the
game's fonts (made with `pyftsubset` from `art/fonts/`) and `page.js`, the
news, account and crash question code that the Spectator's page loads too; from
`assets/`, the logo and the art shown when a build has no pictures of its own.

To try a launcher before it is released, run `RelayLauncher.exe -preview`: it
skips updating itself to the published one.

### Crash reports

When a game the launcher started ends with an error, the window asks whether to
send a report (`crash.go`). If the launcher was closed while the game ran, it
looks for the engine's crash text in the game's log the next time it opens.
Nothing is sent unless the player presses **Send Report**, and **Show The Full
Report** shows everything that would go.

A report holds the build, the exit code, the Windows version, the graphics card,
the memory size, the error and crash lines of the game's log, and the player's
own note. The rest of the log is never sent, because a game that hosts a match
logs chat and player names there. Names, sign-in tokens, addresses and folder
paths are taken out of what is left. `crash_test.go` holds a log with all of
these in it: add to it when the game starts logging something new.

Reports go to the account service without a sign-in (`POST /v1/crashes`) and
show at `accounts.relaymoba.com/admin/crashes`. **Don't Ask Again** saves
`no_crash_reports` in `games/launcher-prefs.json`; delete it there to be asked
again.

### The news page

The headline, "What's New", the art and the "New Voyagers" row come from the
picked build's manifest (`news`). `tools/launcher_news.py` makes it from the
patch notes and `art/splash/` each time `launcher_publish.py build` runs with
`--notes`, so nothing is written by hand. To choose the headline, add
`"headline": "..."` to the newest patch notes entry. Builds published without
a news page (older ones) show their patch notes and
the built-in art instead.

## Windows SmartScreen

The exe isn't code-signed, so the first time someone runs it Windows may show
"Windows protected your PC". They click **More info → Run anyway**. Some
antivirus tools are also wary of new unsigned exes. A code-signing certificate
(roughly $100 to $400 a year, or Azure Trusted Signing at about $10 a month)
removes the warning once the certificate builds reputation; until then the
warning is harmless.
