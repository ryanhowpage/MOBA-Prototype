# Lane self-play

Only the headless lane scene uses the bridge, and only with `--rl-port`. Long runs go on PC2, beside its bot sims, and on PC3, with `run_sweep.py` or `run_training.py`. Do not train on the main PC. No policy is loaded in the matches players see.

## Setup

Use Python 3.12 and the Godot 4.7.1 editor binary on PATH. From the repository root, create and activate a fresh virtual environment outside the checkout. Install CPU Torch first. Install only the Godot RL Python API with --no-deps to skip its optional ONNX and publishing stack.

```sh
python -m pip install torch==2.6.0 --index-url https://download.pytorch.org/whl/cpu
python -m pip install -r tools/rl/requirements.txt
python -m pip install --no-deps godot-rl==0.8.2
godot --headless --editor --import --path .
python tools/rl/smoke_lane.py
```

The smoke uses an untrained policy, two short episodes and a temporary export. It compares a real lane observation against SB3 in NumPy and Godot to within 0.0001. Pass --godot with the editor executable path and --port for a specific local TCP port.

## Training host only

Reserve free Godot slots before launch. Set --free-slots to that allocation and --envs to at most that number (default 4). Each worker owns one Godot instance and one loopback port starting at --port (default 11008). Use separate ranges and run directories for concurrent jobs.

```sh
python tools/rl/train_lane.py --envs 1 --free-slots 1 --steps 2000 --warmup 250 --interval 500 --episode-minutes 0.5
python tools/rl/smoke_lane.py --checkpoint .rl-runs/DATE/TIME/latest.zip
python tools/rl/export_lane_policy.py .rl-runs/DATE/TIME/latest.zip
```

Replace DATE/TIME with the UTC directory printed by the trainer. The exporter defaults to data/bot_lane_policy.json. Both the run tree and this output are ignored by Git. Only load trusted checkpoints. TensorBoard reads the run directory.

For a full run use --steps 100000 --envs 4 --free-slots 4. PPO rounds up to batches of 500 steps per worker. By default the first 10000 combined steps face the rule bot. Snapshots are published after an optimizer update at the first rollout boundary at or after warmup, then every 10000 steps. Each new episode samples the opponent from the eight latest snapshots or uses the rule bot with probability set by `--rule-share` (default 0.3). Active episodes finish with the same opponent. Each worker independently randomizes the learner seat and which Voyager starts on blue at every reset. Both seats observe positions relative to their own side. The default pool includes every ordered lane-roster pairing, including mirrors. To restrict it, pass blue,red pairs such as `--matchups payload,rivet rivet,rivet`. The legacy `--matchup payload,rivet` still randomizes the sides of that pair. Default length is ten game minutes, subject to the lane scene's tower and death limits.

Use `--save-every N` to keep numbered PPO checkpoints at the first vector step reaching each N-timestep boundary. Use `--init POLICY` with a matching schema or an earlier, smaller lane roster. New inputs start with zero weights. An exported actor JSON may also lack the newest actions: they start as rarer copies of last_hit. A PPO ZIP transfers both actor and critic and restores the optimizer when the schema matches exactly. An exported actor JSON initializes the actor only.

`run_training.py` does a whole unattended job: smoke test, training, export, a 10-seed evaluation, a 3-seed evaluation of the starting policy, and a `status.json` it refreshes every 30 minutes in the publish folder. It continues where it stopped when you run the same command again, so a logon task can restart it. A STOP file in the work folder pauses it. It restarts a trainer that crashes or stands still for 10 minutes, gives up after three failures without a new save, and never leaves a trainer behind when it ends. It uses local ports up to 30 above `--port`.

`run_sweep.py` runs several such jobs side by side, each with its own work folder, ports and seed, and ranks the finished ones in `leaderboard.md` in the publish folder. `sweep.json` lists the variants: `reward` overrides values of `lane_reward.json`, `args` sets options of `run_training.py`, such as `gamma` (how far ahead it plans), `lr` and `lr-end` (a learning rate that falls to the end of the run, so the last steps move the policy less), `rollout` and `batch` (more games behind each update), `net` (hidden units per layer, such as `[128, 64]`; the starting policy keeps its play and gets room to learn more) and `focus` (Voyagers the learner plays in at least half of the episodes). `--jobs` sets how many run at once, and a number in `jobs.txt` in the work folder changes that while it runs. Lowering it lets running jobs finish. `--only NAME...` splits one list over two PCs. A STOP file in the work folder pauses everything, one in a variant's folder pauses that variant. Every job stops when the sweep does, and the same command continues them all. The evaluation always scores last hits, so different rewards stay comparable. After switching to a new commit, import the project once (see Setup) before starting.

```sh
python tools/rl/run_sweep.py --godot GODOT --init bot_lane_policy.json --work DIR --publish DIR --jobs 1 --workers 2
```

The network is small and Godot takes most of the time, so training stays on the processor. A graphics card doesn't help.

Every 20 rollouts the trainer revives hidden units that never fired in that time (`lane/actor_units_revived` and `lane/critic_units_revived` in TensorBoard). A steady high count means the run is unhealthy. With a JSON `--init`, add `--critic-warmup 50000`: the export has no critic, so the new one learns before the actor starts to change.

Create an empty STOP file inside the run directory to save and exit on the next vector step. Unfinished rollout samples are discarded. Remove STOP and add --resume .rl-runs/DATE/TIME to the same command with the same worker count and matchup. Steps are additional. Optimizer, policy, global count and snapshot pool persist. Episodes restart with fresh seeds.

## Contract

The GDScript TCP and AIController3D subset comes from [Godot RL Agents](https://github.com/edbeeching/godot_rl_agents_plugin/tree/998c357a0cd09b37f40a36d70c7867fc9f682338) (MIT, license alongside sync.gd). The training subset omits editor registration, globally named classes, inference, demo recording, sensors and C#. The scene drives Sync after six physics ticks or on termination. Reset supplies the seed and rule team and returns both schemas. Terminal observations precede reset.

core/rl_lane_controller.gd uses the ordered Voyager IDs in `data/lane_roster.json` to build the inputs (99 for the first six Voyagers, 243 for all 78; including own and rival Voyager identity, own attack range in 20 m units, own move speed in 10 m/s units, the attack cooldown in seconds, the own tower's health share and, for the four nearest enemy minions, how many own attacks they still take divided by 5 and who is hitting them) and fifteen actions. Distances and offsets use 20 m units. Missing minions have HP fraction -1. Only visible enemy units supply target observations. Rules handle purchases and skill ranks. The last_hit action shares the rule bot's attack forecast, walk-up, wait and miss roll. When the rival is hidden or out of range, Q/W/E may secure a minion with the selected key under the rule bot's farming checks. R never targets minions. `hit_low` and `hit_high` attack the enemy minion in reach with the least or the most health right away, to prepare a last hit or push. `advance` attacks whatever comes in reach on the way, `step_up` walks the same path without attacking. `spell_hit` secures a minion with a farming spell, also while the rival is close, or with one that empowers and refreshes the attack, and does what `last_hit` does while no spell can. `normal` leaves the moment to the normal bot, which decides when to trade, back off or go for a kill; pace and mana are up to the policy. Reward uses own CS, earned gold and cumulative XP differences, kills, deaths, structure damage, damage taken from towers and health lost by the own outer tower (`own_tower`, off by default) with lane_reward.json coefficients. Format 2 uses identity normalization, input-major weights, two ReLU hidden layers (64 and 32 units unless `--net` says otherwise) and a categorical softmax head.

## Try a policy in full matches

`match_test.py` plays 5v5 bot matches in which one team's solo lanes (Middle and Bottom) use an exported policy for the first ten minutes, and compares each of those seats with the same seat when neither team uses it. A draft takes three matches with the same dice: policy on blue, on red, on neither. The policy only plays while the match looks like its training: one against one near the lane, with both outer towers up. The normal bot does everything else, such as shopping, recalls and helping its team. The code is in `tests/lane_policy_pilot.gd`, which is not part of the exported game. `--minutes 10.1` compares only the laning and takes about a quarter of the time.

```sh
python tools/rl/match_test.py --godot GODOT --policy bot_lane_policy.json --out DIR --seeds 200 --jobs 8
```

## Evaluate a format 2 export

Reserve one Godot slot and use its local port. The evaluator uses the existing
headless bridge only. It does not train, start a coordinator or load a policy
in normal matches.

```sh
python tools/rl/eval_lane.py --policy data/bot_lane_policy.json --seeds 10 --seed 1 --port 11008 --out .rl-runs/eval
python -m unittest discover -s tools/rl -p test_eval_lane.py
```

By default each Voyager meets the next one in the roster, and both seats of a
pair play the rule bot: 156 games per seed for 78 Voyagers, two per Voyager. A
roster of eight or fewer plays every ordered pair instead, so scores from before
the full roster (12/28) are not comparable. A mirror pair, such as
`comet,comet`, also plays the same exported actor on both seats. Use `--pairs payload,rivet comet,comet` to
evaluate only those two ordered pairs. Compare Payload blue vs Rivet red
with Rivet blue vs Payload red to follow Payload across sides. Actions are
sampled with independent seeded streams for focal and rival roles. Seeds
repeat across strata, so the report keeps each matchup, side and opponent
separate. Use `--seeds 1 --minutes 0.1` for a short wiring check only.

The output directory receives `eval.json` (actor hash, raw games, terminal
reasons and summaries) and `eval.md` (summary tables and the time and reason each game ended). The default ten-minute table
excludes games stopped early by tower loss or the death limit. Check the
games column for coverage and the terminal table for all games, including
early finishes. CS, earned gold, cumulative XP, kills, deaths and opposing
outer tower HP lost include both sides' means and policy-minus-rival
differences. Tower HP lost includes minion damage. Each 95% Wilson interval
covers the fraction of seeds with a strict advantage in that metric. Fewer
deaths is better and ties are non-leads. These intervals do not estimate
uncertainty in continuous means.

The farming table pools CS and elapsed minutes across seats against the rule bot,
overall and by focal Voyager. The 8.5 CS/min target is 85 last hits in ten
minutes. Only games reaching ten minutes contribute to the mean number of enemy
minions that died by that point. A missing ceiling means no games reached it.
The no-effect table counts failed ability and last_hit choices, including
unavailable actors, missing targets, cooldowns and insufficient mana.
Waiting on a predicted last hit is intentional. A cast that misses after it
was accepted still counts as a cast.

Run the farming smoke with
`godot --headless --path . res://tests/rl_lane_farming_smoke.tscn`.

## The trained lane bot in the game

`data/trained_laner.json` is the policy the game ships, an exported `bot_lane_policy.json`. `core/trained_laner.gd` plays it for every bot alone on its lane in the first ten minutes, in DEV builds only (`TrainedLaner.allowed`). The box Trained Bots in Voyager select, or `trained_laners` in `data/bot_tuning.tres`, turns it off, and `trained_laner_skips` lists the Voyagers the normal bot plays better. Bot sims use the normal bots unless they get `--lane-policy`. To ship a new policy, copy the file over and run `tests/trained_laner_smoke.tscn` with `-- --channel=dev`. A new Voyager plays with the normal bot until a policy trained on it replaces this one.
