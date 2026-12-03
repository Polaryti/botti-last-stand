# Lessons learned

Each entry: system · problem · root cause · failed approach · solution · **rule** · files · status. "Confirmed" means fixed and covered by a test or a render. Entries come from the Nov 2026 sessions recorded in the Claude Project docs. Later sessions (from 28 Nov) left no notes, so their mistakes are not recorded here.

**LL-001 · Enemy visuals · hit flash wipes materials.** Bears stopped walking (0.22), and striking the Kraken crashed every frame (0.22.1). Cause: the hit flash set `material_override` and then restored it to `null`, or swapped a ShaderMaterial for the flash material. Fix: parts keep `own_material`, and meshes with meta `no_flash` stay out of `Zombie._parts`. **Rule:** any mesh with its own shader or material must survive a flash and a freeze; test a hit on it. `zombie.gd` `_parts`. Confirmed.

**LL-002 · Tooling · unbounded text edits.** Python `s.index(text)` matched the same text in an earlier function and wiped about 400 lines of `path_scenes.gd` (restored from git). **Rule:** bound every scripted edit to the target function and assert the match count and slice length. Confirmed.

**LL-003 · GDScript · lambdas capture locals by value.** A button variable assigned after the lambda was created stayed `null` inside it (atlas Random button). **Rule:** share state through a Dictionary or Array, or assign before creating the lambda. `main.gd` `_show_atlas`. Confirmed.

**LL-004 · GDScript · a runtime error ends the function silently.** The checks after the error never run, and the suite can still look green. **Rule:** read for `SCRIPT ERROR` and watch check counts, not only PASS. Confirmed.

**LL-005 · GDScript · typed arrays holding freed objects.** `has`/`erase` on a typed list with freed entries raised engine ERRORs, and one freed pickup stopped the whole pickup scan. Fix: remove freed entries by index first, guarded by `is_instance_valid`. **Rule:** never call typed-array methods on lists that can hold freed nodes. `World._scan_pickups_for`. Confirmed.

**LL-006 · GDScript · inference from a Variant.** `var x := callable.call()` is a parse error, and a parse error makes headless Godot **hang**, not exit. **Rule:** type the variable explicitly. Run probes with `timeout` and write output to a file. Confirmed.

**LL-007 · Tests · physics off in tests.** With `set_physics_process(false)`, timers never decay: a respawned player's `guard_left` blocked all damage, and a test failed far from its cause. 150 physics frames at `--fixed-fps 240` was too short for a walk. **Rule:** reset timers explicitly, size walks by distance and stop when the goal is reached. `tests/dev_features.gd`. Confirmed.

**LL-008 · Network tests · races.** Counts read on the wrong side of a `sync()`, or a host clearing up before the client looked, failed intermittently. Fix: `_looked(what)` handshakes, and meeting points only count upwards. **Rule:** every cross-phone check reads after a barrier that both sides passed. `tests/net_test.gd`. Confirmed.

**LL-009 · Water depth · measured from the ground.** Bridges slowed players like deep water: `IsleSea.depth_at` used the ravine floor 7 m below the sea. Fix: measure from the feet (`maxf(ground, at.y - 0.1)`), as `MistTide.depth_at` does. **Rule:** depth is from the body, never from terrain under a deck. Confirmed.

**LL-010 · Maps · invisible walls.** The temple steps had a 1 m lip because the ramps were tilted the wrong way, and a flipped tilt still left 0.14 m. Fix: build each ramp from two endpoints with the outer end buried. Earlier: deep-water barriers on any low ground (Bastion), and steep tide flats (`PathGrid.block_steep`). **Rule:** every step, ramp, bridge and doorway gets a walking test; a probe that "looks right" is not proof. `fonta_builder.gd`. Confirmed.

**LL-011 · Art · floating elements in 2D paintings.** Fontanova's loading view and the boot splash drew a temple or trees at fixed heights over a curved outline. Mario reported it twice: the second time it was the *first* loading screen (the splash), which wasn't checked. Fix: read the ground from the outline polygon (`PlaceVista` `ground_at`), and redraw the splash island as a flat crag (`tools/make_launcher.py`). **Rule:** "loading screen" means both the splash and `PlaceVista`; check both, zoomed in. Confirmed.

**LL-012 · Enemy animation · weapon held inside out.** Cult staffs and spears pointed behind the fist and enemies punched. Cause: `CultGear.TURNS` turned held pieces about Z, plus the default `mob_attack` punch. A first fix (an Overhead blow) didn't fix the grip, and Mario was testing an older build anyway (LL-016). Fix: no turn in the hand, and `"blow": "Thrust"` / `Sweep`. **Rule:** measure a held item's direction in body space across the poses, compare with how the player holds the same weapon (`WeaponDefs.hand_rotation`), and render the strike from the front. Confirmed.

**LL-013 · Combat · silent caps.** `MistSeal.LIMIT` 16 silently dropped telegraphs (a god's 3 lances = 21, rain for four players = 24). Raised to 40. **Rule:** when raising counts, check every global cap they feed. Confirmed.

**LL-014 · AI · targets out of reach.** Bots ignored a floating god: she was beyond `SEE_ZOMBIES`, line of sight to her centre 6.6 m up was blocked, and nearer mutants won. Fix: `BotPlayer._god_in_sight` (48 m, three sight heights). Enemies backing away walked into walls: `MesenllaMind._back_way` / `_backed`. **Rule:** test AI against the extreme geometry (height, walls, corners). Confirmed.

**LL-015 · CI · rework shrine-walk flake (UNRESOLVED).** "physical mob (normal_a) … reaches goal" fails at the first two Mists rotundas with identical coordinates on some CI runs, and once locally under load. It passes on rerun, alone, after regressions and under load (8+ local runs). The reported "blocker" was only the stand-in player at the goal. Confirmed: not save state (each run has its own profile), not seeded randomness (`seed(81731)`). Hypothesis: runner-dependent timing or physics. 31e4bd9 makes the failure print the walker's speed, hop point, velocity and overlapping bodies. **Rule:** when it fails, read that line before rerunning, and record the finding here. `tests/rework.gd` `_mists`. Open.

**LL-016 · CI and release · cancelled or failed Validate hides builds.** When Validate is cancelled or fails, `android-dev.yml` / `android.yml` report failure and publish nothing, so Mario keeps the older build. Main's first 0.23.0 Validate failed (LL-015). Fix: rerun the failed jobs, then rerun Android and iOS. **Rule:** after a push, confirm the build was actually *published* before telling Mario it is testable. Rerun only flakes whose logs you have read. Confirmed (procedure).

**LL-017 · Performance · rebuilding heavy maps.** Returning to the title took 2.8 s because the menu world rebuilt all of Fontanova. Fix: `FontaFlora._memo` caches meshes, and `MapBuilder.walkless` skips walkers and the path grid in the menu. **Rule:** profile screen transitions after adding a map. Confirmed.

**LL-018 · Net · reliable traffic over Epic.** `EOSGMultiplayerPeer` sends UNRELIABLE_ORDERED as reliable, so poses queued and one player lagged by 30 s (0.21.3). Fix: "unreliable" plus sequence numbers (`Net.next_seq`/`fresh`) and chunked snapshots. **Rule:** high-rate RPCs are unreliable with a sequence number, and `ANIMS` and RPC enums are append-only. Confirmed on LAN; Epic is tested on phones only.

**LL-019 · Net · `Net.pvp()` needs an active session.** It returns false in a lobby or in tests. Read `Net.rules` instead. `Net.playable_maps`. Confirmed.

**LL-020 · Misreading requests.** "Delay" read as a cooldown (Artificer), "3-second delay" as an arm time (traps), and "Sons of the Forest" (no enemy has that name) as the Children of the Woods. **Rule:** when a name or number doesn't match the game, ask, or state the reading in the reply. Process.

**LL-021 · Changelog filing and branch drift.** Dev bullets were filed under the already-released `0.23.0` heading, and main's 0.23.1 entry and version change never came back to `dev`. Fix (0.23.2): merge `main` into `dev`, take the released entries from `main` verbatim, and write the new entry from `git diff <last release base>..dev -- CHANGELOG.md` and the commits. Drop features added and removed within the cycle (level-5 styles and weapon trials). **Rule:** DEC-016. Keep dev notes in a "Development" section, merge `main` back into `dev` after every release, and check that released entries stay identical (`git diff origin/main -- CHANGELOG.md` shows no removed lines). Confirmed.

**LL-022 · Environment · shell state and container replacement.** The shell's `cd` resets between calls, and files can vanish when the container is replaced. **Rule:** use absolute paths, keep nothing important outside the repo or the Project docs, and push often. Process.

**LL-023 · UI tests · changing a text control changes how tests read it.** After moving descriptions from `Label` to `RichTextLabel`, the class-card fit and Codex tests queried the old type and missed the descriptions. **Rule:** assert what players see with `get_parsed_text()` on formatted descriptions, check the installed font size and card fit, and keep the raw description available for DEC-011. `tests/dev_features.gd`, `tests/rework.gd`, `tests/test_game.gd`. Confirmed.

**LL-024 · Ability controls · a finale intercepted an equipped upgrade.** The HUD announced the upgrade, but the input handler ran the finale on the same press. Rain of Arrows could also keep aiming after the HUD released its touches. **Rule:** verify the displayed action, press, release and cooldown through the input entry point with the upgrade both equipped and switched off. Cancel held aims when clearing controls and release a held shot at the last displayed target. A fresh projection on release can miss the circle when the camera moves between frames. `tests/test_game.gd` `test_ability_buttons`. Confirmed.

**LL-025 · Armory and supply delivery · shared behaviour belongs to the owner of the rule.** Profession emblems were created by the upgrade list, so an empty list hid the emblem. Fetch duplicated collection and silently skipped Honey and Royal Jelly effects. **Rule:** put profession identity in a row that exists regardless of upgrades, use the normal supply checks and effects for delivery, and release pickup reservations when a courier leaves the pool. Checked through the Armory and Rat King input tests.

**LL-026 · Headless renderer · background preview loads.** Overlapping threaded GLB loading with title controls produced wrong and uninitialized RID errors in a headless LAN client. Skip background preview warming when the display server is headless. Keep the graphical render job for actual previews.

**LL-027 · Co-op credit · distinguish attack announcements from personal results.** Pelagros’s offering result used the same broadcast as its shared warning. Send the result to the peer who supplied the threshold hit or broke the rite, and remove the shared warning when the ring fizzles. Ordinary support interruptions also use a private recipient and first-person wording. Verify both sides over LAN. Poison, bleed and fire retain their effect owner across direct hits. A direct hit changes the last hitter, so that field must not stand in for the effect owner.

**LL-028 · Combat rendering and CPU cost.** Clear frozen material and state when entering death on either peer, or manual animation never advances. Reapply directional shadows at the same time as the rest of the active graphics grade. Measure crowd lookups at the normal staggered decision rate with index rebuild included. Test a cell boundary and keep the direct scan for small crowds. Index attack rings without changing the triangle layout or damage checks.
