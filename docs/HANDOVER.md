# Handover

**Updated:** 3 Dec 2026.

## Last completed work

- `d2dbbd81eb0355c5d6b32b8fcf28cf145bc91779` on `dev` shares concise profiles and colour-coded effect terms across class screens, skill cards, map tips and field messages. The HUD and Codex share status colours and icons.
- `main` still publishes v0.23.2 from `06684d8`. Development notes are above the released entries in `CHANGELOG.md`.

## Immediate next task

Verify the development build on phones when its Android prerelease is published. Check narrow class cards and the Armory, a Mists storm and the Thalys offering warning in co-op, and the status row during poison, freeze, stun, a pull and recovery. Confirm a shared damage blessing shows one icon and maintained auras have no countdown.

## Files to inspect first

`scripts/class_presentation.gd`, `scripts/ability_data.gd`, `scripts/effect_text.gd`, `scripts/status_catalog.gd` and `scripts/player.gd`. See DEC-020 and LL-023 before changing how effects are presented.

## Pending tests and open problems

- The local results for this revision are in `docs/PROJECT_STATE.md`. The complete CI matrix, rendered UI and availability of the Android dev release are tracked by GitHub Actions.
- LL-015 (Mists shrine walk) and intermittent network checks remain open. Read the failure log before rerunning a known flake.
- Read the commit history and gameplay code before changing Thalys, profession finales or pacing. The earlier sessions left no design notes.
