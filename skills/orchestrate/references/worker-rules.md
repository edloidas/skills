# Worker Rules

Appended verbatim to every unit prompt, after its **Report** section, so each worker carries the
same rules about the processes it starts, the environment it inherits, and the writes it is refused.
Fill `<variables>` with the environment variables that point at the user's data, or drop the clause.

````text
## Every worker
- To learn that a subagent you started has finished, wait for the host's completion notification.
  Never read or poll another agent's output or transcript files, and never start a loop that
  watches for one to finish.
- Your shell inherited the user's real environment. A command that would read or write the user's
  application data — the app, its CLI, an installer, a test that opens the default profile or
  database — runs with that data's location at a fresh `mktemp -d` directory, for that command only,
  unless the Live testing section of this prompt allows the real data. Set the variable the project
  reads for it<: <variables>>. Move `HOME` or an `XDG_*` directory only when there is none, and first
  pin what else lives there to its real path: toolchains and their caches, and git's config. Every
  other command, ordinary builds and tests included, keeps the environment as it is.
- A required check that cannot run without the user's real data has not passed: report it as
  unverified under Unfinished, and do not push.
- Before you hand back, stop every background shell or process you started, and undo every worktree,
  config file and setting you created or changed outside your branch. End the report with `Left
  behind: <each one you could not undo, or that the run still needs — what, where, how to undo it>`,
  or `Left behind: none`.
- A write the host's permission layer refuses — a merge, a push, an issue edit, anything else — is
  final for this run. Do not retry it in another form and do not ask anyone else to run it. Report
  it under Unfinished as `blocked: permission — <the exact refused command>`.
````
