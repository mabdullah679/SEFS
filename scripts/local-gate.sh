#!/usr/bin/env bash
# LOCAL GATE: run the repo's gate (scripts/gate.sh) on this exact pushed commit, then record the result on GitHub as the
# commit status `local-gate`. Branch protection on main requires only that status, so a pull request merges only if this
# ran green on its tip. Runs on any machine with `gh` signed in plus the repo's toolchain (Mac, the Windows box, an EC2 box).
#   bash scripts/local-gate.sh            # full gate, posts pending then success/failure
#   bash scripts/local-gate.sh --no-status # run the gate, post nothing (a probe)
# GitHub Actions (.github/workflows) is the manual backup and runs the SAME scripts/gate.sh, so the two cannot drift.
# Owner rule: GitHub CI runs only for pull requests of 50+ commits or by hand; every other PR is gated here.
set -euo pipefail
cd "$(dirname "$0")/.."

REPO="${LOCAL_GATE_REPO:-$(git remote get-url origin | sed -E 's#^.*github\.com[:/]##; s#\.git$##')}"
GATE="${LOCAL_GATE_CMD:-bash scripts/gate.sh all}"
POST="${LOCAL_GATE_POST_CMD:-gh}"
NOSTATUS=0; [ "${1:-}" = "--no-status" ] && NOSTATUS=1

[ -z "$(git status --porcelain)" ] || { echo "LOCAL GATE NOT RUN: uncommitted changes. Commit first."; exit 2; }
BRANCH="$(git rev-parse --abbrev-ref HEAD)"
[ "$BRANCH" != "HEAD" ] || { echo "LOCAL GATE NOT RUN: detached HEAD, check out the pull request branch."; exit 2; }
SHA="$(git rev-parse HEAD)"
if [ "$NOSTATUS" = 0 ]; then
  git fetch -q origin "$BRANCH" 2>/dev/null || true
  if [ "$(git rev-parse "origin/${BRANCH}" 2>/dev/null || true)" != "$SHA" ]; then
    echo "LOCAL GATE NOT RUN: ${BRANCH} is not pushed at this commit, so a status could not attach to the pull request. Push first."
    exit 2
  fi
fi

post() { [ "$NOSTATUS" = 1 ] || "$POST" api "repos/${REPO}/statuses/${SHA}" -f state="$1" -f context=local-gate -f description="$2" >/dev/null; }
post pending "scripts/local-gate.sh is running on this commit"
if bash -c "$GATE"; then
  post success "scripts/gate.sh passed on this exact commit (local gate)"
  echo "LOCAL GATE PASSED: local-gate = success on ${SHA:0:7}"
else
  rc=$?
  post failure "scripts/gate.sh FAILED on this commit (local gate)"
  echo "LOCAL GATE FAILED: local-gate = failure on ${SHA:0:7}"
  exit "$rc"
fi
