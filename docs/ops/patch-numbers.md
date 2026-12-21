# Patch numbers

Patches are numbered with numbers only: 0.01, 0.02, 0.03 and onward, one step
per LIVE patch (Ryan, 2026-12-15). No letters, commit hashes or branch names in
the player-facing label.

| Where | Shows | Example |
|---|---|---|
| Main client menu + Patch Notes screen | `Patch <patch> · Protocol <n>` | `Patch 0.15 · Protocol 119` |
| DEV client menu + Patch Notes screen | `Patch <next patch>.<DEV build> · Protocol <n>` | `Patch 0.16.4 · Protocol 119` |
| Launcher (main channel) | the patch | `0.15` |
| Launcher (DEV channel) | next patch + DEV build | `0.16.4` |
| In-game LIVE patch notes | each day card is titled with its patch | `Patch 0.15 · December 14, 2026` |
| Server status, decision logs, bug reports | numbers plus the commit, for debugging | `Patch 0.16.4 · bc8b872 · protocol 119` |

## Where the number lives

- `project.godot` `application/config/version`. On DEV it is the NEXT patch
  (the one DEV becomes when it is promoted); on main it is the patch LIVE is on.
  CI refuses to publish if it is not a number like `0.16`.
- DEV builds: the launcher workflow (`publish-launcher.yml`) asks the bucket
  which build DEV serves (`tools/launcher_publish.py next-build`) and publishes
  the next one: `0.16.1`, `0.16.2`, ... The count restarts at 1 when the patch
  changes. The number is baked into the client as `RELAY_BUILD_NUMBER`.
- LIVE patch notes: every entry in `data/patch_notes.json` has a `"patch"`
  field. `tests/patch_notes_smoke.gd` fails if one is missing or out of order.

History (renumbered 2026-12-15): each LIVE patch-notes day became one patch,
0.01 (Nov 28) to 0.15 (Dec 14, promoted Dec 15, PR 889).

## On every DEV -> main promotion (weekly)

1. Before merging: write the LIVE notes in `data/patch_notes.json` with
   `"patch"` set to DEV's `config/version` (the patch being shipped) on every
   new entry.
2. Merge DEV into main. Main now reports that patch.
3. Right after, on DEV, bump `config/version` by 0.01 (e.g. `0.16` -> `0.17`)
   so DEV builds count toward the next patch.

A hotfix straight to main keeps the same patch number.
