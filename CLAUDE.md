# CLAUDE.md — operating instructions for Botti's Last Stand

First-person medieval night-survival shooter for phones (Android, iOS), made for Mario and his friends. Free, no ads, no paid servers. Owner and only decision-maker: **Mario** (Europe/Madrid). Repo: `Polaryti/botti-last-stand`.

## Persistent memory (read at session start)
1. This file.
2. `docs/HANDOVER.md`: where the last session stopped and what comes next.
3. `docs/PROJECT_STATE.md`, then only what the task needs: `docs/ARCHITECTURE.md`, `docs/DECISIONS.md`, `docs/LESSONS_LEARNED.md`, `docs/ROADMAP.md`.
4. Older guides: `docs/BUILDING.md` (builds, signing, releases), `docs/EDITING_MAPS.md`, `docs/LEADERBOARD.md`, `docs/BALANCE_REVIEW.md`, `docs/MOBILE_REVIEW.md`.

The repository is the source of truth. Never assume code from a conversation was committed: check `git log` and the files.

## Hard constraints
- **Godot 4.8 stable**, Compatibility renderer (`opengl3`), Jolt physics. GDScript only. CI pins `GODOT_VERSION: "4.8"`.
- **Branches:** all work goes to `dev`. Merge to `main` or release **only when Mario says so**. `main` releases publish GitHub Releases (APK, `.sha256`, iOS `.ipa`), which the in-game updater offers.
- **Versions:** fixes and small changes raise only x.y.**N**. Mario names the version when he asks for a release.
- **Secrets never enter Git**: the signing key, Epic keys, redeem-code plain text and the leaderboard admin key. Only code hashes are in `Game.CODES` / `Game.DOUBLOON_CODES`. They live in the Claude Project docs `claude/botti-signing-key.md`, `claude/botti-epic-keys.md` and `claude/botti-leaderboard-admin.md`. Never print their values.
- Never disable TLS or unset `HTTPS_PROXY`, and never route around proxy refusals. Deleting branches or tags, and editing repo secrets, is refused (HTTP 403): leave those to Mario. Use `gh api` REST (GraphQL is refused).
- Don't spawn subagents unless asked. Keep Mario's email private.

## Quality bar (Mario's standing rules)
- Very high quality, no vague or lazy fixes. Ask questions when a choice is genuinely Mario's.
- The visual and animation baseline is the Bear, the Wyverns and the birds (`BirdRig`). Follow the checklist in `docs/DECISIONS.md` DEC-012.
- **In-game texts must match in-game values**: `tests/text_audit.gd` (run by the features suite) ties every number in a text to its constant. A new number needs a new fact there.
- **Every text a player reads has its Valencian** (DEC-043). Write it in English in the code, whole and with holes (`"Level %d"`), then `python3 tools/lang.py update` and fill in `assets/lang/valencian.po`: standard Valencian after the AVL (*este, seua, -ix, per a, xicotet*, decimal comma). Text drawn by hand goes through `Lingo.say`. CI fails on a missing one.
- Changelog bullets stay short. A release entry describes the final version against the previous release only (DEC-016).
- Hold commits until the affected tests pass. Push to `dev` with the attribution trailer the session gives you.

## Working procedure
- **Tests:** `python3 tools/run_checks.py --godot <godot> <suite>`. Suites: `features` (`ONLY=lands|speed|bars|fingers|pressure` in `tests/dev_features.tscn` runs one part), `fit` (texts that do not fit, both languages, three screen shapes), `rework`, `creatures`, `regressions`, `board`, `monkey` (random play and menus; `--case <seed>`, LL-155), `gameplay --group core|recent|legacy|classes|world`, `network --mode <mode>` (one network mode at a time: modes share LAN ports). Also `python3 -m pytest -q tests` and `python3 tools/check_production_build.py`. A run fails on any `^ERROR:` line.
- **Traps:** after changing a map's land or buildings, `tests/crawl.tscn` finds places a player cannot leave (LL-102), and `MAP=<map> godot --headless --path . --fixed-fps 60 res://tests/arrive.tscn` finds what holds enemies on their way in (LL-138).
- **Maps:** after moving, adding or removing anything on a map or its land, run `python3 tools/bake_light.py --godot <godot> <map>` (its baked shadows, DEC-034) and commit `assets/light/`.
- **Nobody comes, or nobody can:** `MAP=<map> LIST=1 godot --headless --path . res://tests/perches.tscn` lists what is out of every blow's reach (DEC-074). `ONLY=pressure` runs these checks.
- **A new map is not finished without** (DEC-068, DEC-072): its opening card (`MapBrief.ALL`) and its ending sound (`World.ENDINGS`), an upgrade of its own for the Magitechian, won there (`Magitech.FEATS`, and one for each side where there are sides), and its painted picture (a view in `tests/place_shots.gd`, a sky in `tools/place_pictures.py`, then `python3 tools/place_pictures.py --godot <godot> <map>`). The checks fail without either.
- **Faults:** after building on a map, `python3 tools/map_faults.py --godot <godot> <map>` finds faces that flicker through one another and things that float (LL-116; `--all` lists them).
- **Sculpted beasts** (DEC-070): `python3 tools/sculpt_beasts.py --godot <godot> [ids]`, then `python3 tools/beast_icons.py --godot <godot>`.
- **Icons:** a new icon drawn as SVG goes through `python3 tools/house_icons.py` (DEC-058).
- **Balance:** `python3 tools/balance.py run --godot <godot> --out <x.jsonl> --seeds 3 --only <class:path>`, then `show <x.jsonl> [<before.jsonl>]` (DEC-059, LL-135). About four nights a minute. Buffs before nerfs. For the Magitechian, whose power is in what is built, also `tests/dps.tscn` (his best builds beside other classes, LL-141).
- **Sounds:** after adding or changing one in `assets/sounds/`, `python3 tools/pack_sounds.py` (LL-127).
- **Probes:** temporary scenes in `tests/zz_*.gd/.tscn`, deleted afterwards. Run with `timeout`, `--fixed-fps 240`, `XDG_DATA_HOME=<tmp>`. A parse error makes Godot hang, so read the output to a file. New `class_name` scripts or icons need `godot --headless --path . --import`.
- **Drawing:** what is redrawn every frame uses `Ink`, and shared shader parameters only `SharedLook` (LL-108). No 3D MSAA on Android until a phone has tried it on Godot 4.8 (LL-110, DEC-049: it ate the phone's memory).
- **Renders:** `xvfb-run` + `--rendering-driver opengl3` + `LIBGL_ALWAYS_SOFTWARE=1`. Look at every image, from the player's camera, before showing it.
- **CI:** read `gh api repos/Polaryti/botti-last-stand/actions/runs?branch=dev`. The Android release waits for Validate. Rerun a known flake with `POST .../runs/<id>/rerun-failed-jobs` only after reading its log (`docs/LESSONS_LEARNED.md` LL-015, LL-016).
- **Release** (only on Mario's word): on `dev`, a "Version X" commit raising `project.godot` `config/version`, `export_presets.cfg` (Android `version/name` and `version/code`, iOS `short_version` and `version`, code +1), the README headline and the CHANGELOG `## Development` section turned into `## X — <series name> (<date>)` (DEC-016). Wait for Validate on `dev`, then `git merge --no-ff dev` into `main` as "Release X" and push. Confirm Android release, iOS build, Validate and Leaderboard, and that the Release has the APK, `.sha256` and `.ipa`; then record `main`'s SHA in `docs/PROJECT_STATE.md`.
- Trust `gh api repos/Polaryti/botti-last-stand/branches/<b>` over local `origin/*` refs (LL-056).
- Read `docs/LESSONS_LEARNED.md` before touching a system it lists.

## Session closure (mandatory)
1. Update `docs/HANDOVER.md`: what was done, next task, open problems, warnings.
2. Update `docs/PROJECT_STATE.md` (last verified commit and date) and add LL/DEC entries for new mistakes and decisions. Add knowledge, not transcripts: edit existing entries rather than duplicating them.
3. Commit the docs to `dev` with the work, or as `docs: …`, and confirm CI.
