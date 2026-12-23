# Write Checks

One row per kind of write the plan needs, run at the end of Phase 1. Each check reads or rehearses;
none performs the write. Skip a kind no unit needs.

| Write | Check | Missing when |
| ----- | ----- | ------------ |
| Push | `git push --dry-run --no-verify origin HEAD:refs/heads/<a name no branch has>` — on an existing branch it can fail as non-fast-forward, which says nothing about access | It exits non-zero |
| Label, assignee, review request, edit of someone else's issue | `gh repo view --json viewerPermission --jq .viewerPermission` | `READ` or empty |
| Issue creation, a PR from a fork | The same command | Empty: `READ` is enough on a repository that accepts them |
| Merge | The same permission, and `gh api repos/<owner>/<repo>/rules/branches/<base> --jq '.[].type'` | Not `WRITE`, `MAINTAIN` or `ADMIN`, or a rule such as `pull_request` or `merge_queue` asks for an approval or a step the run cannot supply |
| Push that touches `.github/workflows/`, project board update | The scopes `gh auth status` prints: `workflow`, `project` | The scope is absent. A token that prints no scopes is unproven |
| Live environment | The read that shows which identity and environment the credentials reach | It fails, or names an environment the plan does not allow |
| Every one of them | The host's own permission rules or mode, where they can be read, against the exact command a worker will run (`gh pr merge`, `git push --force-with-lease`, `gh issue edit`) | A rule denies it, or it would prompt a worker nobody is watching |

The last row is separate from the rest: an account allowed to merge still loses the merge when the
host refuses the command.

Each write ends as one of three on the plan's `Writes:` line:

- **checked** — its check passed.
- **missing** — with what grants it: the permission rule to add, the scope to refresh
  (`gh auth refresh -s <scope>`), or the person who can. The plan gate asks for it.
- **unproven** — no check could settle it. Classic branch protection and an unreadable host policy
  are the usual two. Say why; a refusal later is handled as Phase 4 says.
