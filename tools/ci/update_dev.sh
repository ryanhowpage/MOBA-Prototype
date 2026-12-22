#!/usr/bin/env bash
# Publishes the newest DEV commit as both the DEV server and the DEV launcher
# build, and waits for them. Run by .github/workflows/dev-daily-publish.yml.
# Needs GH_TOKEN (actions: write) and GITHUB_REPOSITORY; FORCE=true publishes
# even when both are up to date. Test: tools/ci/test_update_dev.py.
set -euo pipefail

repo=$GITHUB_REPOSITORY
dev=beta/nebula-touched
force=${FORCE:-false}
poll=${POLL_SECONDS:-20}
rounds=${MAX_ROUNDS:-8}
workflows="deploy-beta-server.yml publish-launcher.yml"

# gh api with retries. gh prints an error's body, so only pass on a success.
api() {
  local out try
  for try in 1 2 3; do
    if out=$(gh api "$@"); then printf '%s\n' "$out"; return 0; fi
    sleep "$poll"
  done
  return 1
}

# How many runs of a workflow are queued or running. Launcher runs on main have
# their own queue, so only DEV ones count. Runs created more than a day ago
# don't: a Deploy DEV server run from Dec 7 never started and GitHub can't
# cancel or delete it.
active() {
  local n=0 c st branch=()
  if [ "$1" = publish-launcher.yml ]; then branch=(-f branch="$dev"); fi
  for st in queued in_progress waiting requested pending; do
    c=$(api -X GET "repos/$repo/actions/workflows/$1/runs" -f status="$st" -f per_page=100 "${branch[@]}" \
      --jq '[.workflow_runs[] | select((.created_at | fromdateiso8601) > (now - 86400))] | length') || return 1
    n=$((n + c))
  done
  echo "$n"
}

wait_idle() {
  local wf n
  for wf in $workflows; do
    while n=$(active "$wf") || exit 1; [ "$n" != 0 ]; do sleep "$poll"; done
  done
}

# The commit each one last put out on DEV:
# - server: the commit the server-beta release tag points at (set by
#   deploy-beta-server.yml whatever ref it was dispatched from);
# - launcher: the newest successful DEV run titled "(beta, publish)" (dry runs
#   don't count).
last_sha() {
  if [ "$1" = deploy-beta-server.yml ]; then
    api "repos/$repo/commits/server-beta" --jq .sha || true
  else
    api -X GET "repos/$repo/actions/workflows/$1/runs" -f branch="$dev" -f status=success -f per_page=50 \
      --jq '[.workflow_runs[] | select(.display_title | test("\\(beta, publish\\)"))][0].head_sha // ""'
  fi
}

# A failed build is tried once more on the same commit, then reported.
declare -A tries=()
for ((round = 1; round <= rounds; round++)); do
  wait_idle
  head=$(api "repos/$repo/branches/$dev" --jq .commit.sha)
  sent=0
  for wf in $workflows; do
    last=$(last_sha "$wf")
    if [ "$force" != true ] && [ "$last" = "$head" ]; then
      echo "::notice::$wf is on the newest DEV commit, ${head::7}."
      continue
    fi
    key="$wf@$head"
    tries[$key]=$((${tries[$key]:-0} + 1))
    if [ "${tries[$key]}" -gt 2 ]; then
      echo "::error::$wf failed twice on DEV ${head::7}; DEV is still on ${last:0:7} there."
      exit 1
    fi
    if [ "$wf" = deploy-beta-server.yml ]; then
      gh api -X POST "repos/$repo/actions/workflows/$wf/dispatches" -f ref="$dev" -f "inputs[ref]=$dev"
    else
      gh api -X POST "repos/$repo/actions/workflows/$wf/dispatches" -f ref="$dev" \
        -f "inputs[channel]=beta" -f "inputs[mode]=publish"
    fi
    echo "::notice::Started $wf on DEV ${head::7} (was ${last:0:7})."
    sent=1
  done
  force=false
  if [ "$sent" = 0 ]; then exit 0; fi
  sleep "$poll"  # a new run takes a few seconds to show up in the list
done
echo "::warning::DEV kept moving for $rounds updates; the next merge or the daily run continues."
