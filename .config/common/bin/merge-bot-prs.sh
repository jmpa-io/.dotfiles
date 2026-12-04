#!/usr/bin/env bash
# merge-bot-prs.sh: squash-merge open dependabot/renovate PRs across jmpa-io.
# Merges only when: update is patch/minor, mergeable, and CI is green
# (or the repo has no CI checks at all). Majors and anything else are left alone.
# Usage: merge-bot-prs.sh [--apply]   (default is a dry run)
set -euo pipefail
org=jmpa-io
apply=false
[[ ${1:-} == --apply ]] && apply=true

# Prints "major", "minor" or "patch"/"unknown" for a PR (title + body JSON on stdin).
kind() {
  jq -r '
    . as $p
    | ($p.body // "") as $b
    | if ($b | test("\\|\\s*major\\s*\\|"; "i")) or ($p.title | test("major"; "i")) then "major"
      elif ($p.title | test("from [v]?([0-9]+)[.0-9a-z-]* to [v]?([0-9]+)")) then
        ($p.title | capture("from [v]?(?<a>[0-9]+)[^ ]* to [v]?(?<b>[0-9]+)")) as $m
        | if $m.a != $m.b then "major" else "minor" end
      elif ($b | test("\\|\\s*(minor|patch|digest|pin|pinDigest)\\s*\\|"; "i")) then "minor"
      else "unknown" end'
}

gh repo list "$org" --limit 500 --no-archived --json name -q '.[].name' | while read -r repo; do
  gh pr list -R "$org/$repo" --state open --limit 100 \
    --json number,title,body,author,mergeable,statusCheckRollup,isDraft |
    jq -c '.[] | select(.author.login | test("^(dependabot|renovate|app/dependabot|app/renovate)")) | select(.isDraft | not)' |
    while read -r pr; do
      n=$(jq -r .number <<<"$pr")
      t=$(jq -r .title <<<"$pr")
      k=$(kind <<<"$pr")
      checks=$(jq -r '[.statusCheckRollup[]? | (.conclusion // .state)] | if length==0 then "none" elif all(. == "SUCCESS" or . == "NEUTRAL" or . == "SKIPPED") then "green" elif any(. == "PENDING" or . == "IN_PROGRESS" or . == "QUEUED" or . == "") then "pending" else "red" end' <<<"$pr")
      mrg=$(jq -r .mergeable <<<"$pr")
      if [[ $k != major && $k != unknown && $mrg != CONFLICTING && ($checks == green || $checks == none) ]]; then
        if $apply; then
          if gh pr merge "$n" -R "$org/$repo" --squash --delete-branch >/dev/null 2>&1; then
            echo "MERGED  $repo#$n [$k/$checks] $t"
          else echo "FAILED  $repo#$n [$k/$checks] $t"; fi
        else echo "WOULD   $repo#$n [$k/$checks] $t"; fi
      else echo "SKIP    $repo#$n [$k/$checks/$mrg] $t"; fi
    done
done
