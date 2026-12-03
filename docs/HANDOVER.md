# Handover

**Updated:** 3 Dec 2026, by the session that set up this memory (no game code changed).

## Last completed work
- Last commit on `dev`: `0cb343d` (3 Dec, scenery budget), CI green. Released: v0.23.1 (Thalys) from `main` @ `f73010a`.
- This session: created `CLAUDE.md` and the `docs/` memory files from the Nov Project notes, this conversation and the repo.

## Context the next session needs
- Work from 28 Nov to 3 Dec (Thalys, profession mastery and capstones, tuning) was done in sessions that left no Project notes. Read the commit messages and code before changing those systems; don't assume earlier designs still hold.
- `dev` and `main` have diverged: `dev` lacks f73010a, and `dev` still says version 0.23.0 with dev bullets under the released 0.23.0 heading (PROJECT_STATE, LL-021).

## Immediate next task
Ask Mario before starting. Proposal: reconcile `dev` with `main` (merge f73010a, fix the CHANGELOG sections, set the dev version: ROADMAP "Now"), then continue with whatever he asks.

## Files to inspect first
`docs/PROJECT_STATE.md`, `CHANGELOG.md` (top 40 lines on `dev` and on `main`), `project.godot`, `export_presets.cfg`, `.github/workflows/validate.yml` (main's `release-correction` job), `scripts/net.gd` (`PROTOCOL`).

## Pending tests
None outstanding for committed work (CI green at `0cb343d`). After any reconcile: `features` (Changelog screen) and `pytest`.

## Outstanding problems
LL-015 (rework shrine walk on CI), the flaky network checks, and LL-021.

## Unpublished or uncommitted
Nothing known. Secrets stay in the Claude Project docs, never in Git.

## Warnings
- Do not merge to `main` or bump versions without Mario.
- Before telling Mario something is testable, confirm the Android dev release actually published (LL-016).
- A parse error in a probe hangs Godot (LL-006). Bound scripted edits (LL-002).
