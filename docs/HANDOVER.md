# Handover

**Updated:** 3 Dec 2026.

## Last completed work

- Combat interruption messages go only to the player who stopped the attack. Pelagros’s shared warning and damage ring end when the offering is broken. Poison, bleed and fire retain their owner after another player hits. Co-op guests get the Scorch and White Fire damage boosts.
- Large groups use a local spacing index. Attack rings use indexed geometry. Auto lowers directional shadow cost immediately and frozen enemies play their death animation.
- The previous Android build fixed all 45 Armory emblems and Rat King’s Fetch. Mario confirmed the level-10 buttons and Rain of Arrows on the preceding build.

## Immediate next task

On Android with two phones, interrupt Pelagros first as the guest and then as host. Only the player who stops the offering should see the result. Check a late four-player Mist Bastion run and record phone frame times when possible. The Armory and Fetch device checks from the preceding pass also remain open.

## Files to inspect first

`scripts/feast_mind.gd` and `scripts/net.gd` for interruption routing, `scripts/zombie.gd` for effect ownership and freezing, and `scripts/world.gd` and `scripts/mist_seal.gd` for the CPU and render changes. See LL-027 and LL-028.

## Pending tests and open problems

Device frame rates and Epic relay behaviour remain unmeasured on this revision. See GitHub Actions for the render matrix and dev APK. LL-015 and intermittent network checks remain open. Read the failure log before rerunning a known flake.
