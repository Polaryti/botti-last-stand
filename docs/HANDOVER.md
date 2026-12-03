# Handover

**Updated:** 3 Dec 2026.

## Last completed work

- Every enabled profession has its own Armory emblem, including Tidecaller and Ascendant paths without Class Upgrades.
- Rat King’s Fetch now uses the same food and ammo rules as direct collection. Cancelled list touches stop without a fling, and the updater skips invalid byte counts.
- Mario confirmed the phone checks for the level-10 button and Rain of Arrows fixes on the previous Android dev build (`4f9516a`).

## Immediate next task

On the latest Android dev build, check the three emblems for Tidecaller and the three for Ascendant in the Armory. In a Rat King match, verify that delivered Honey grants speed while injured and stays on the ground if you reach full health before delivery.

## Files to inspect first

`scripts/main.gd` for the profession rows and `scripts/world.gd`, `scripts/ally.gd` and `scripts/profession_capstone.gd` for supply delivery.

## Pending tests and open problems

Device feedback on this pass is pending. See GitHub Actions for the render matrix and dev APK. LL-015 and intermittent network checks remain open. Read the failure log before rerunning a known flake.
