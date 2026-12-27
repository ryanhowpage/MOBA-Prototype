# Tests On The Second PC

GitHub's test machines are free only while the repository is public. Once it is
private, the pull request tests (`tests.yml`) and *Branch checks* can run on
Ryan's second PC, where GitHub charges nothing.

**Never connect that PC while the repository is public.** Anyone could open a
pull request that runs their code on it
([GitHub's warning](https://docs.github.com/en/actions/how-tos/manage-runners/self-hosted-runners/add-runners)).
Nothing in the workflows can prevent that, because a pull request can change
them. The only protection is that the PC isn't connected.

The workflows pick the PC when the repository is private and the Actions
variable `TESTS_ON_PC` is `true`.

## Set it up

1. Make the repository private.
2. On GitHub: **Settings > Actions > Runners > New self-hosted runner > Windows**.
   The page shows a download command and a `config.cmd` line with a token that
   works for one hour.
3. On the PC, run them in `C:\Users\Guest-123\Rekay Bots\actions-runner`, with
   `--labels relay-tests --name second-pc --work _work --unattended` added to the
   `config.cmd` line.
4. In that folder, add these to the file `.env`, and put the folder that holds
   `node.exe` on the first line of `.path`, followed by `;`:

   ```
   RELAY_GODOT=<full path of Godot_v4.7.1-stable_win64_console.exe>
   ```

5. Start it with `run.cmd`. It takes jobs only while that window is open.
6. On GitHub: **Settings > Secrets and variables > Actions > Variables**, add
   `TESTS_ON_PC` with the value `true`.

## Good to know

- One pull request is tested at a time; the others wait. A newer push to a pull
  request replaces its older run, also one that is still waiting.
- `tools/ci/pc_tests.ps1` keeps the tests to half the processor at low priority,
  because the Astra lanes work on the same PC. `RELAY_TEST_THREADS=12` in `.env`
  gives them 12 of its 16 threads, but that saved only two minutes. Tests are silent.
- On half the processor the whole suite takes about 24 minutes (measured Dec 22).
- The check of the stream standings page is skipped there: the test only looks for
  Chrome under its Linux names.
- **PC off or busy?** Set `TESTS_ON_PC` to `false`: new runs go back to GitHub's
  machines, which then cost money.

## Before making the repository public again

1. Stop the runner on the PC, then run `config.cmd remove` in its folder with the
   code from **Settings > Actions > Runners > second-pc > Remove**.
2. Check that the **Runners** list on GitHub is empty.
3. Set `TESTS_ON_PC` to `false`. Only then change the visibility.
