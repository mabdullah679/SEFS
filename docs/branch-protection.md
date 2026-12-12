# Branch protection on `main`

Changed 2026-12-12 (owner decision). Ordinary pull requests are gated on the owner's machine, not on GitHub Actions:
`scripts/local-gate.sh` runs `scripts/gate.sh` on the pushed HEAD and posts the commit status `local-gate`
(`gh api repos/mabdullah679/SEFS/statuses/<sha>`). `main` requires only that status. The old required checks were
GitHub Actions jobs that do not run on small pull requests, so no ordinary PR could merge. The workflow stays as a manual
backup (Actions > Run workflow, or a pull request of 50 or more commits) and runs the same `scripts/gate.sh`.

Gate command: `make local-gate` (same as `bash scripts/local-gate.sh`). Checks: gitleaks over tree and history, then unit, mutation, contract, selftests, setup, API and web (`scripts/gate.sh all`).

What changed: `required_status_checks` only. Pull request required, 0 approvals, no force push, no deletions and
`enforce_admins` are unchanged. `strict` is off.

Any machine with `gh` signed in plus the repo's toolchain can run the gate (the Mac, the Windows box, an approved EC2 box).

## Before (API: `GET /repos/mabdullah679/SEFS/branches/main/protection`, url fields removed)

```json
{
  "required_status_checks": {
    "strict": false,
    "contexts": [
      "gitleaks (working tree + full history)",
      "unit + mutation + contract + selftests + map"
    ],
    "checks": [
      {
        "context": "gitleaks (working tree + full history)",
        "app_id": 15368
      },
      {
        "context": "unit + mutation + contract + selftests + map",
        "app_id": 15368
      }
    ]
  },
  "required_pull_request_reviews": {
    "dismiss_stale_reviews": false,
    "require_code_owner_reviews": false,
    "require_last_push_approval": false,
    "required_approving_review_count": 0
  },
  "required_signatures": {
    "enabled": false
  },
  "enforce_admins": {
    "enabled": true
  },
  "required_linear_history": {
    "enabled": false
  },
  "allow_force_pushes": {
    "enabled": false
  },
  "allow_deletions": {
    "enabled": false
  },
  "block_creations": {
    "enabled": false
  },
  "required_conversation_resolution": {
    "enabled": false
  },
  "lock_branch": {
    "enabled": false
  },
  "allow_fork_syncing": {
    "enabled": false
  }
}
```

## After

```json
{
  "required_status_checks": {
    "strict": false,
    "contexts": [
      "local-gate"
    ],
    "checks": [
      {
        "context": "local-gate",
        "app_id": null
      }
    ]
  },
  "required_pull_request_reviews": {
    "dismiss_stale_reviews": false,
    "require_code_owner_reviews": false,
    "require_last_push_approval": false,
    "required_approving_review_count": 0
  },
  "required_signatures": {
    "enabled": false
  },
  "enforce_admins": {
    "enabled": true
  },
  "required_linear_history": {
    "enabled": false
  },
  "allow_force_pushes": {
    "enabled": false
  },
  "allow_deletions": {
    "enabled": false
  },
  "block_creations": {
    "enabled": false
  },
  "required_conversation_resolution": {
    "enabled": false
  },
  "lock_branch": {
    "enabled": false
  },
  "allow_fork_syncing": {
    "enabled": false
  }
}
```

To undo: `gh api -X PATCH repos/mabdullah679/SEFS/branches/main/protection/required_status_checks` with the `before` contexts and strict value.
