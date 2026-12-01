#!/usr/bin/env bash
# prune-merged-branches.sh: remove local branches and worktrees whose work is already on the
# default branch, across the jmpa-io clones under ~/go/src/github.com/jmpa-io.
# A branch goes only if it is checked out nowhere else AND (a merged PR has exactly this tip as its head
# OR its tip is an ancestor of origin/<default> and at least 14 days old). A worktree goes only if it is clean and its
# branch qualifies. Anything else is reported and left alone.
# Usage: prune-merged-branches.sh [--apply]   (default is a dry run)
set -euo pipefail
apply=false
[[ ${1:-} == --apply ]] && apply=true
root=${JMPA_SRC:-$HOME/go/src/github.com/jmpa-io}

for c in "$root"/*/; do
  c=${c%/}
  [[ -e $c/.git ]] || continue
  repo=$(basename "$c")
  def=$(git -C "$c" symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null | sed 's#^origin/##') || true
  [[ -n $def ]] || continue
  git -C "$c" fetch -q --prune origin 2>/dev/null || {
    echo "SKIP    $repo (fetch failed)"
    continue
  }
  $apply && git -C "$c" worktree prune

  landed() { # branch tip -> is the work already on the default branch?
    local b=$1 tip
    tip=$(git -C "$c" rev-parse "$b")
    # An ancestor of the default branch only counts once the tip is 14+ days old: a brand-new branch
    # with no commits yet is also an ancestor, and must not be mistaken for finished work.
    if git -C "$c" merge-base --is-ancestor "$tip" "origin/$def" 2>/dev/null; then
      (($(date +%s) - $(git -C "$c" log -1 --format=%ct "$tip") > 14 * 86400)) && return 0
    fi
    gh pr list -R "jmpa-io/$repo" --head "$b" --state merged --json headRefOid -q '.[].headRefOid' 2>/dev/null | grep -qx "$tip"
  }

  # Worktrees other than the main one: remove only when clean and landed.
  git -C "$c" worktree list --porcelain | awk '/^worktree /{p=$2} /^branch /{b=$2} /^$/{if(p!=""&&b!="")print p"\t"b; p="";b=""}' |
    while IFS=$'\t' read -r wt ref; do
      [[ $wt == "$c" ]] && continue
      b=${ref#refs/heads/}
      if [[ -n $(git -C "$wt" status --porcelain 2>/dev/null) ]]; then
        echo "KEEP    $repo worktree $wt ($b): uncommitted changes"
        continue
      fi
      if landed "$b"; then
        if $apply; then
          git -C "$c" worktree remove "$wt" && git -C "$c" branch -D "$b" >/dev/null && echo "REMOVED $repo worktree $wt ($b)"
        else echo "WOULD   $repo worktree $wt ($b)"; fi
      else echo "KEEP    $repo worktree $wt ($b): not on $def"; fi
    done

  # Plain local branches (not checked out in any worktree).
  checked=$(git -C "$c" worktree list --porcelain | sed -n 's#^branch refs/heads/##p')
  for b in $(git -C "$c" for-each-ref --format='%(refname:short)' refs/heads); do
    [[ $b == "$def" ]] && continue
    grep -qxF -- "$b" <<<"$checked" && continue
    if landed "$b"; then
      if $apply; then git -C "$c" branch -D "$b" >/dev/null && echo "REMOVED $repo branch $b"; else echo "WOULD   $repo branch $b"; fi
    else echo "KEEP    $repo branch $b: not on $def"; fi
  done
done
