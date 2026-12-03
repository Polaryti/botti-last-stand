# Handover

**Updated:** 3 Dec 2026, after the 0.23.2 release.

## Last completed work
- Released **0.23.2** at Mario's request (3 Dec): `dev` merged `main`'s 0.23.1, "Version 0.23.2" `d25c7a7` on `dev`, and merge `06684d8` on `main`. Validate, Android release and iOS build are green, and Release v0.23.2 is published.
- `dev` and `main` are reconciled and have the same tree. The CHANGELOG keeps the released entries exactly, and the 0.23.2 entry covers only changes since 0.23.1.

## Context the next session needs
- Work from 28 Nov to 3 Dec (Thalys, profession finales, tuning) was done in sessions that left no Project notes. Read the commit messages and code before changing those systems; don't assume earlier designs still hold.
- New development notes go in a `## Development — …` section at the top of `CHANGELOG.md`, never under a released heading (DEC-016).

## Immediate next task
None set. Wait for Mario's next request or his feedback on 0.23.2 from phones.

## Files to inspect first
`docs/PROJECT_STATE.md`, then whatever the request touches.

## Pending tests
None outstanding (CI green at `d25c7a7` and `06684d8`).

## Outstanding problems
LL-015 (rework shrine walk on CI) and the flaky network checks.

## Unpublished or uncommitted
Nothing known. Secrets stay in the Claude Project docs, never in Git.

## Warnings
- Do not merge to `main` or bump versions without Mario. The next fix release would be 0.23.3, but Mario names it.
- Before telling Mario something is testable, confirm the Android dev release actually published (LL-016).
- A parse error in a probe hangs Godot (LL-006). Bound scripted edits (LL-002).
