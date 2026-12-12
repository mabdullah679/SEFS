#!/usr/bin/env bash
# THE gate for SEFS: the same checks the ci.yml jobs run. Both runners call this file, so they cannot drift.
#   bash scripts/gate.sh offline   # unit + mutation + contract + selftests + map (needs terraform, docker, expect, jq)
#   bash scripts/gate.sh secrets   # gitleaks over the working tree and the full history (needs gitleaks)
#   bash scripts/gate.sh all       # both (default; what scripts/local-gate.sh runs)
# A missing tool FAILS the gate: a check that could not run must never look like one that passed.
set -euo pipefail
cd "$(dirname "$0")/.."
need() { command -v "$1" >/dev/null || { echo "GATE FAILED: '$1' is not installed, so a check could not run."; exit 3; }; }

offline() {
  for t in terraform docker expect jq make; do need "$t"; done
  make test-unit
  make test-mutation
  make test-contract
  bash tests/ci/selftest.sh
  make test-setup
  bash tests/live/selftest.sh
  make test-api
  make test-web
}
secrets() {
  need gitleaks
  gitleaks detect --no-banner --redact --verbose
}
case "${1:-all}" in
  offline) offline ;;
  secrets) secrets ;;
  all) secrets; offline ;;
  *) echo "usage: gate.sh offline|secrets|all"; exit 64 ;;
esac
