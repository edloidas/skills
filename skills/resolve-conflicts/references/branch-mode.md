# Branch Mode

Rebases the checked-out branch, `<head>`, onto the base the user named. Stop, saying which, when the
tree is dirty or `HEAD` is detached. Print `Recovery point: <sha>` from `git rev-parse HEAD`.

1. Resolve the base as the user wrote it to `<onto>`, first match wins:

   | The user wrote | `<onto>` |
   |----------------|----------|
   | `<r>/<b>`, `<r>` being a configured remote | `git fetch <r> <b>`, then `<r>/<b>` |
   | A name `git ls-remote --exit-code --heads origin refs/heads/<name>` finds | `git fetch origin <name>`, then `origin/<name>` |
   | Any other name, or any name in a repo with no `origin` | The local ref, when `git rev-parse --verify --quiet "<name>^{commit}"` finds it. If not, stop: `Base <name> not found.` |

   `ls-remote` exits 2 for "not there"; any other failure means the remote was not read, so stop with
   its error. Print `Base: <onto>`, with `(local only)` for a local ref. When a local `<name>` has
   commits `origin/<name>` lacks (`git log --oneline origin/<name>..refs/heads/<name>`), add `local
   <name> has <N> unpushed commits, not included`. A bare name equal to `<head>` stops: a branch is
   not rebased onto itself.
2. Take the lease. `<remote>` is `git config branch.<head>.remote`, or `origin` when that is empty or
   `.`. With no such remote, skip this step: there is no `$before`, and Step 5 offers no push.

   ```bash
   git ls-remote --exit-code --heads <remote> refs/heads/<head>
   # only on exit 0; exit 2 means never pushed, so no $before; anything else stops
   git fetch <remote> <head>
   before=$(git rev-parse --verify --quiet "refs/remotes/<remote>/<head>")
   git log --oneline "$before" --not HEAD "<onto>"
   ```

   A commit in that list exists only on the remote, and a push after the rebase would drop it: show
   the list and stop.
3. Run `git rebase <onto>`, and from there follow PR mode: conflicts go to the Resolution Pipeline, a
   clean rebase goes to Step 5. When `<head>` was never pushed, the push offered is
   `git push -u <remote> <head>`, which needs no lease. When `git config branch.<head>.merge` names a
   branch other than `<head>`, offer no push: say which branch it tracks and leave the choice to the user. A rejected push re-runs this mode.
