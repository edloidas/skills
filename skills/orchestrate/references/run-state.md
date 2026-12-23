# Run State Schema

The fields of `run.json`. `SKILL.md` → **Run State** owns where the file lives, when it is
rewritten, and when a unit may become `done`.

- **`status`** — `open` or `closed`; `closed` only when every `leftovers` entry is undone or in the
  final report.
- **`goal`** — the goal sentence, as Phase 0 settled it.
- **`settings`** — every setting from the plan, defaults included.
- **`worktrees_before`** — the paths Phase 1's `git worktree list` showed.
- **`leftovers`** — each process, worktree, config or setting the run started or changed and has not
  undone: `kind`, what, where, how to undo it, and `confirmed`. Add from every report's `Left behind:`
  line and from what the host still lists as running for this run; remove when undone. `confirmed` is true only for what you checked against the host, never on
  a report's word: a process the host lists under one of this run's workers, or a worktree on a
  unit's branch that is not in `worktrees_before` and that the unit's own report names too.
- **`units`** — one object per unit, in plan order:
  - `id`
  - `kind` — `issue`, `new-issue`, `task`, `own-pr`, `others-pr`, or `decision`
  - `ref` — the issue or PR number the unit acts on; for a task, its one-line statement
  - `endgame` — `pr` or `merge`
  - `status` — `queued`, `running`, `pr-open`, `done`, `blocked`, or `dropped`
  - `branch`, `pr`
  - `evidence` — what showed the unit `done`
  - for a task: `endgame` and `pr` are `null`, and `status` is never `pr-open`
  - `attempts` — every worker sent on the unit, the first included
  - `outcome` — one line
