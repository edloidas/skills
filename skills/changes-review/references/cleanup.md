# Cleaning Up After the Seats

Read this once every seat has returned, before deleting anything. The workspace is shared: the user or
another agent may have edited it during the run, so a change is not yours because it is new.

1. Take the snapshot commands from Phase 3 again and compare the two results.
2. Delete a path only when all three hold: git does not track it, a seat named it as its own, and
   neither it nor a directory above it is in the first snapshot. An ignored path a seat named counts.
   List a directory first: a file in it that no seat accounts for may be the user's, so it stays.

   ```bash
   git clean -fdx -- ':(literal)<path>'
   ```

   The host may ask before running it. In an unattended run, a refusal means the path stays and is
   listed as left in place; do not delete it another way.
3. Check that the path is gone before you call it removed. A single `-f` skips a nested git repository
   and still exits 0: list that one as left in place, and do not add a second `-f`.
4. Leave every other change alone and report it, tracked files included, whoever named it.

Print one line: `Cleanup: removed <paths>, left in place <paths, and the seat that named each or
"unclaimed">`, or `Cleanup: nothing left behind`.

A file added inside an ignored directory that already existed is not seen.
