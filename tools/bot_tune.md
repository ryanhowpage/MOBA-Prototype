# Nightly bot tuner

Run from the project root with a Godot executable on PATH.

```sh
python tools/bot_tune.py --out runs/night-1 --hours 8
python tools/bot_tune.py --resume runs/night-1 --out runs/night-2 --hours 8
```

Each round tries four mutations of the training leader. Each candidate plays six training seeds on both sides. Validation runs every round on six fresh paired seeds against the current baseline. Set `--candidates`, `--train-seeds` and `--validate-every` to change those counts. Training needs at least three seeds. The default game cap is 28 minutes. A capped game contributes the weighted kill difference minus the weighted difference in structures lost. It counts toward paired scores and is excluded from win rates.

To continue on another PC, copy the previous output directory after the tuner exits. Use a fresh destination for `--out`. The checkpoint restores the last completed round, its leader, the mutation RNG and any promoted settings. Finished games from an interrupted round are reused when their candidate, seed and side match. `--rounds N` runs up to N additional rounds. Reopening the same output directory also continues its checkpoint.

Resume requires matching tuning resource and search-space fingerprints, effective baseline, game cap and training seed count. Runs created before checkpoint support need a fresh start for cross-directory resume. Validated settings are written to `best.tres-patch.txt` for review.
