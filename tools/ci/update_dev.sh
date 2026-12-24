#!/usr/bin/env bash
# Publishes the newest DEV commit as the DEV server and then the DEV launcher
# build. The launcher waits for the server, so a server that fails to build never
# leaves players on a client that can't join. The launcher builds the very commit
# the server was built from (the server-beta tag), also when DEV has moved since. Run by .github/workflows/dev-daily-publish.yml.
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
# their own queue, so they don't count. Runs created more than a day ago
# don't: a Deploy DEV server run from Dec 7 never started and GitHub can't
# cancel or delete it.
active() {
  local n=0 c st
  for st in queued in_progress waiting requested pending; do
    c=$(api -X GET "repos/$repo/actions/workflows/$1/runs" -f status="$st" -f per_page=100 \
      --jq '[.workflow_runs[] | select(.head_branch != "main") | select((.created_at | fromdateiso8601) > (now - 86400))] | length') || return 1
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
    api -X GET "repos/$repo/actions/workflows/$1/runs" -f status=success -f per_page=50 \
      --jq '[.workflow_runs[] | select(.display_title | test("\\(beta, publish\\)"))][0].head_sha // ""'
  fi
}

newest_run() {
  api -X GET "$1" -f per_page=20 --jq '[.workflow_runs[] | select(.head_branch != "main") | .id][0] // 0'
}

# Starts a build of a commit and waits for that very run. Succeeds only if
# the run did.
build() {
  local wf=$1 head=$2 ref=$dev list="repos/$repo/actions/workflows/$1/runs" before id="" run try
  if [ "$wf" = publish-launcher.yml ]; then
    ref=server-beta
    # The server build has just recreated the tag; wait until GitHub shows it.
    for ((try = 1; ; try++)); do
      if [ "$(gh api "repos/$repo/commits/$ref" --jq .sha 2>/dev/null)" = "$head" ]; then break; fi
      if [ "$try" = 15 ]; then echo "::warning::The $ref tag is not on ${head::7}."; return 1; fi
      sleep "$poll"
    done
  fi
  before=$(newest_run "$list") || return 1
  if [ "$wf" = deploy-beta-server.yml ]; then
    gh api -X POST "repos/$repo/actions/workflows/$wf/dispatches" -f ref="$ref" -f "inputs[ref]=$head" || return 1
  else
    gh api -X POST "repos/$repo/actions/workflows/$wf/dispatches" -f ref="$ref" \
      -f "inputs[channel]=beta" -f "inputs[mode]=publish" || return 1
  fi
  for ((try = 0; try < 15; try++)); do  # a new run takes a few seconds to show up
    sleep "$poll"
    id=$(newest_run "$list") || return 1
    if [ "$id" != "$before" ]; then break; fi
  done
  if [ "$id" = "$before" ]; then echo "::warning::GitHub never started $wf."; return 1; fi
  echo "::notice::Started $wf on DEV ${head::7}: run $id."
  while true; do
    run=$(api "repos/$repo/actions/runs/$id" --jq '[.status, .conclusion // "none", .head_sha] | join(" ")') || return 1
    case $run in
      "completed success "*)
        # The server's input names the commit; the launcher builds what its run is on.
        if [ "$wf" = deploy-beta-server.yml ] || [ "${run##* }" = "$head" ]; then return 0; fi
        echo "::warning::$wf run $id built ${run##* }, not $head."
        return 1 ;;
      "completed "*) echo "::warning::$wf run $id ended with: $run"; return 1 ;;
    esac
    sleep "$poll"
  done
}

declare -A out=()  # what this run has put out, by workflow
for ((round = 1; round <= rounds; round++)); do
  wait_idle
  head=$(api "repos/$repo/branches/$dev" --jq .commit.sha)
  sent=0
  for wf in $workflows; do
    last=${out[$wf]:-$(last_sha "$wf")}
    if [ "$force" != true ] && [ "$last" = "$head" ]; then
      echo "::notice::$wf is on the newest DEV commit, ${head::7}."
      continue
    fi
    # A failed build is tried once more, then reported.
    if ! build "$wf" "$head" && ! build "$wf" "$head"; then
      echo "::error::$wf failed twice on DEV ${head::7}; it is still on ${last:0:7}."
      exit 1
    fi
    out[$wf]=$head
    sent=1
  done
  force=false
  if [ "$sent" = 0 ]; then exit 0; fi
done
echo "::warning::DEV kept moving for $rounds updates; the next merge or the daily run continues."
