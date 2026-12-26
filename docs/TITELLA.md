# Titella and the Puppeteer: design and build state

**Status:** built 26 Dec 2026 (DEC-067). Mario asked for it that day: "a map for multi-player where one player is randomly the 'bad', the boss. The boss will have ally mobs and special movements and things. Be original, be ambitious!" Seen in tests, bots' matches and software renders; never on a phone nor by a person.

*Titella* is Valencian for a puppet. A mode of its own, **The Puppeteer** (`Net.Rules.PUPPETS`), on a map of its own, for two to four, bots included (one may be the Puppeteer). Only from a room (Play Together): alone, host one and add bots.

**Words** (DEC-068): the game says Lives, Double, Spotlight; the code keeps footlight, understudy, limelight.

## A match
1. **Prologue (9 s).** All walk on stage as friends, at level 4 with points to spend. A light goes from one to another and stops: that one is the Puppeteer. Nobody is it twice running while there is anybody else (`PuppetNight.last_boss`).
2. **The play (8:00).** The heroes cut three **knots** (Workshop, Wardrobe, Foyer). Each cut lowers the cross over the house, and the other knots draw tight again (full health). Meanwhile they share their **lives** (3, 5 or 7; the footlights on the stage show them for one, two or three heroes): one goes with every death. With none left, whoever falls stays down.
3. **Finale.** With the third knot the cross falls on the walls. The Puppeteer has no threads, 55% of their health and at least 90 s to last. Now they can be beaten.

**The heroes win** by beating the Puppeteer after the cross is down. **The Puppeteer wins** when every hero is out, or when the clock ends.

## The Puppeteer (`Puppeteer`, on `Player.strings`)
Not a class: it takes them out of theirs (`Player.leave_class`). Health 420, and 150 more for each hero. Beaten while a knot holds, they are hauled away for 11 s and a footlight burns again.

| Button | What | Thread | Again after |
|---|---|---|---|
| ATTACK | A needle that only strikes heroes | – | 0.58 s |
| JUMP | On the ground, up. In the air, hang. Hanging, let go | – | – |
| Fly | To where they look, up to 26 m, and hang there | – | 2 charges, 4 s each |
| Troupe | The next on the bill (harlequins, nutcrackers, ballerinas), where they look | 38 | 3 s |
| Tangle | Threads come down on whoever they look at; out of the ring in 0.9 s, or hang for 5 s (2.5 s alone) | 26 | 11 s |
| Swap | Change places with the puppet they look at | 12 | 7 s |
| Scene | In turn: Blackout (11 s), Sandbags (9 of them), Encore (10 s: the troupe mended by 40% and 40% faster) | – | 38 s |

Thread comes back at 8.5 a second on the ground, 4.6 hanging, faster with each act, and 25 at once when a hero falls. The troupe never goes for its master (`Target.puppeteer`, `World.nearest_player`) and cannot hurt them.

## What the heroes have
- **Doubles** (`understudy` in the code): where somebody died, a lay figure gets up in their class's colours. It lasts 22 s; broken before that, the footlight burns again (or whoever is out comes back).
- **Spotlights** (`limelight`), one in each gallery (the button beside the minimap): for 7 s everybody sees the Puppeteer, every blow does 35% more and they cannot swap. 35 s until that lamp again.
- **Golden scissors**, after 75 s and then every 80: 50% more damage for 25 s, and a hit cuts the Puppeteer's thread (on the floor for 2.4 s, at most every 6).
- **Cut them loose:** beside a tangled friend.

## The house
`TitellaLand` has the layout; its heights are one every 2 m, so what is flat ends on an even number. North: the stage (1.4 m up), with catwalks, painted flats, and the wings (Workshop west, Wardrobe east). Then the pit, the stalls climbing to the back, two galleries with a ramp at each end, and the foyer. All of it is walked by the ground's height except the 1.1 m edge of each gallery, a floor laid over the slope and shut to enemies.

## Where things are
- `scripts/puppet_night.gd` `PuppetNight` (a `LandRule`): phases, knots, lights, scenes, HUD, chart, bots' errands. The host decides; `say` for what happens once, `state` four times a second.
- `scripts/puppeteer.gd`: the powers, their hands in view, and `think`, a bot's head for them. What it does to the world goes through `_ask` (in its own name: on the host it may be a bot).
- `scripts/puppet_stage.gd`: the cross, every thread (one MultiMesh, `thread.gdshader`), the follow-spot (`limelight.gdshader`), footlights, scissors, needles, sandbags, curtain.
- `scripts/puppet_mind.gd`, `scripts/puppet_models.gd`: the troupe, the knots and the mask (`Avatar.wear_mask`).
- `scripts/titella_land.gd`, `scripts/map/map_titella.gd`, `maps/titella.tscn`.
- `Net.sided()` is Teams and this; `Net.comes_back_in`, `comes_back_at` ask the land; `LandRule` has `fell`, `is_out`, `won_by_me`.
- Sounds `tools/make_titella_audio.py`; music `TEMPOS["titella"]` in `tools/make_music.py` (a waltz: a music box, and the whole pit).
- Checks: `tests/titella_checks.gd` (in `ONLY=lands`), LAN mode `titella`, `tests/monkey.tscn -- net=puppets`, `fit`.

## Balance
Measured with a bot for the Puppeteer and two bots against it, knots and lights set for three heroes: matches of 7:40 to 8:25, one won by the heroes and two by the clock. Three heroes should win more often. A person as the Puppeteer should do better than the bot. Numbers to turn: `KNOT_HP`, `KNOT_EACH`, `FOOTLIGHTS`, `PLAY_TIME` in `PuppetNight`; `HP*`, `THREAD_*`, `COSTS`, `WAITS` in `Puppeteer`.

## Left to do
- Everything a person must judge: whether flying is easy with a thumb, whether the five buttons are too many, whether eight minutes are too long.
- The leaderboard counts it as Teams (the server knows no other name), and its map as the Village.
