# Runs the test suite on Ryan's second PC (the "relay-tests" runner; see
# docs/ops/tests-on-pc.md). Everything after the script name goes to
# run_tests.py. The tests get half the processor at low priority, because the
# Astra lanes work on the same PC; RELAY_TEST_THREADS in .env changes how much.
$ErrorActionPreference = 'Stop'
if (-not $env:RELAY_GODOT) { throw 'RELAY_GODOT is not set in the runner''s .env file.' }
$me = [System.Diagnostics.Process]::GetCurrentProcess()
$me.PriorityClass = 'BelowNormal'
$threads = [int][Math]::Max(1, [Environment]::ProcessorCount / 2)
if ($env:RELAY_TEST_THREADS) { $threads = [int]$env:RELAY_TEST_THREADS }
$me.ProcessorAffinity = [IntPtr]([long][Math]::Pow(2, $threads) - 1)

# Windows PowerShell turns a program's error output into errors; let the exit codes decide.
$ErrorActionPreference = 'Continue'
& $env:RELAY_GODOT --headless --path . --import *> import.log
if ($LASTEXITCODE -ne 0) { Get-Content import.log -Tail 40; exit 1 }
python tools/ci/run_tests.py --godot $env:RELAY_GODOT --jobs $threads --logs test-logs --results test-logs/results.json @args
exit $LASTEXITCODE
