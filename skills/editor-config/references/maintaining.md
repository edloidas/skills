# Maintaining the Canonical Configs

Read from `editor-config` when the bundled configs themselves change, not on an ordinary run.

The bundled files in `assets/` are the source of truth. Edit them in place and
commit; the next run in any other repo picks up the new content. Apply targeted edits per
key, never a whole-file rewrite, so the diff carries the key you changed and nothing else.

When adding a brand-new target file:

1. Drop the file into `assets/<editor>/`.
2. Add a row to the **Canonical Set** table in `SKILL.md`.
3. Add a `<source>|<target>` line to that editor's `manifest_<editor>` function in
   `scripts/editor-config.sh`, and name the file in the script's `usage` text.
4. Check the merge: `merge_one` picks it by file name. `extensions.json` unions its two arrays;
   every other file is deep-merged with our values winning.

When adding a brand-new editor:

1. Create `assets/<editor>/` with the relevant files.
2. In `scripts/editor-config.sh`, add the editor to `KNOWN_EDITORS`, add a
   `manifest_<editor>` function, give it a case in `manifest_for`, and list it in `usage`.
3. Add it to the **Canonical Set** table in `SKILL.md` and the `AskUserQuestion` options.
