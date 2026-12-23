# Gelmar: design and build state

**Status:** built on `dev` (23 Dec 2026, DEC-050), never played by a person. The second map of Times of Conquest (DEC-044), **Defend the Fort**, with no final boss.

## The pitch
*Gel* and *mar*, ice and sea. The Navy has carried a splinter of Astravale's star to its winter harbour, a star-shaped fort on a rock in a frozen sea. Others came to conquer that sea before, and every one of their armies is still under the ice. The splinter's warmth is waking them, in the order they came.

## You decide where they come from
Three gates, and a field of ice before each, shut off from the others by ridges of broken ice. On the wall over each gate stands one of the Navy's great guns. Stand by a loaded one and fire: the ice before that gate cracks for `CRACK` seconds and breaks. Whatever walks on it goes under, whoever was on the way turns to another gate, and nobody passes until it freezes again (`OPEN`). Each gun reloads (`RELOAD`), and the three share their powder (`POWDER` between shots). Break it early to mend a gate in peace, or late, with a warband on it.

## Four armies
Each its own siege of 150 s, its captain near the end of it. Dawn at 10:00.

| Army | From | What it does | Captain |
|---|---|---|---|
| The Bronze Legion | 0:00 | Marches in squares behind tall shields, slow, to one gate | The Legate: while he stands, those near him take half |
| The Horse Lords | 2:30 | Riders who gallop up the ramp past their gate and back out over the ice, shooting; they ride in once it is down | The Khan |
| The Longships | 5:00 | Ships hauled over the ice to the wall between gates; ropes up it. Stand by a rope to cut it | The Jarl |
| The Winter King | 7:30 | Mammoths against the gates, giants that throw ice, borers that come up inside | The Winter King, who brings the blizzard |

## Where things are
Layout `scripts/gelmar_land.gd`; land and buildings `scripts/map/map_gelmar.gd`; the ice `scripts/gelmar_ice.gd` with `sea_ice.gdshader`; the siege `scripts/gelmar_siege.gd` (a `LandRule`), its numbers the constants at the top; enemies `gelmar_mind.gd`, `gelmar_gear.gd` (clothes on the shared bodies), `gelmar_models.gd` (mammoth, giant, borer, the Winter King, on `BigRig`).

When an army comes, the one before keeps only the `STAY` nearest a player: otherwise the last of it fills the crowd and the new one never shows. Captains stay until they fall. Alhora and Gelmar share `LandRule` (`scripts/land_rule.gd`) and `LandMind`.

The ridges part the fields to `RIDGE_FAR`; past them is open ice, by which whoever changes gate goes round. A rider whose field is open water waits there, riding a long loop. A ship that loses its ropes slides back on to the ice and goes down through a hole of its own.

Checks: `tests/two_lands_checks.gd`, LAN mode `gelmar`. After moving anything: `tools/bake_light.py gelmar`.

## Balance (simulated players only, 23 Dec)
One player, Normal and Easy: 2 of 14 hold it to the dawn, most fall between 7:00 and 9:50 in the third or fourth army, with the splinter often half whole. The Fort and Mist Bastion end alike with the same players. Since the Horse Lords ride up on to the rock (the same day) they were made to shoot at the gate every other time and hit for less: before that, half of these players fell to them by 5:00. With it, 5 of 8 fall after 7:00, none reached the dawn.

## Not done
Unmeasured on a phone: the ice breaking, ships and mammoths together, the blizzard.
