# Handover

**Updated:** 3 Dec 2026.

## Last completed work

- `9abdd4a61a8e75cd3282a11e48b610d5ae9b484c` on `dev` gives conflicting level-10 finales a second control when a Class Upgrade supplies the main ability. Both actions keep their own cooldown. It also fixes held Rain of Arrows cancellation and ground use of Throw Wheel. The follow-up pins Rain of Arrows to its last displayed circle, including on a quick tap.
- The previous presentation pass (`d2dbbd8`) shares class descriptions, effect colours and HUD status definitions. Production is v0.23.2 from `06684d8`.

## Immediate next task

On the Android dev build, try Elementalist with Frost Nova and Mechanic with Field Turret. Check that the two buttons fit on a narrow phone and that both work in solo and LAN. Hold Rain of Arrows, open the Skill Tree to cancel it, then aim again and release. Earlier small-screen, map-message and status-colour checks are still pending.

## Files to inspect first

`scripts/player.gd`, `scripts/profession_capstone.gd`, `scripts/hud.gd` and `tests/test_game.gd` (`test_ability_buttons`). See DEC-021 and LL-024 for button routing.

## Pending tests and open problems

Device feedback remains open. See `docs/PROJECT_STATE.md` for local checks and GitHub Actions for the render matrix and dev APK. LL-015 and intermittent network checks remain open. Read the failure log before rerunning a known flake.
