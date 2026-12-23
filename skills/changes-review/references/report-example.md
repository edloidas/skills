# A Filled-In Report

The report shape from `SKILL.md`, filled in for a `standard` run.

```
## Changes review: 1 finding (0 critical, 1 moderate, 0 minor) · 1 unproven

Scope: 4 files, 96 lines, base master · mode: standard
Reviewers: cold (<model A>) · cold-2 (skipped) · intent (<model B>) · external (codex)
Lenses: none matched
Verification: mechanism, reachability, spec — 2 refuted, 1 unproven, 1 re-rated up

### `Retry-After` in HTTP-date form is read as a zero-second delay

Moderate severity, reachable by anonymous client. High confidence — corroborated by 2
reviewers, demonstrated by execution.

`parseRetryAfter` runs `Number(header)` and falls back to `0` on `NaN`. RFC 9110 allows
delay-seconds *or* an HTTP-date, and the gateway sends the date form while shedding load, so the
backoff collapses into a tight retry loop against a service already failing.

> the client must wait at least as long as the server asks before retrying

Concretely:

- `Retry-After: Wed, 21 Oct 2026 07:28:00 GMT` currently retries immediately. It should wait
  until that instant.

Look at `src/http/retry.ts:41`.

### Unproven
- The retry timer keeps running after the client is closed, `src/http/client.ts:88`. No test or script
  in the repo starts a client; closing one mid-backoff and watching for a late request would settle it.
```
