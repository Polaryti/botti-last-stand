# Roadmap

Mario sets priorities request by request. There is no long-term plan beyond what is listed here (his long-term feature list was put on hold on 5 Nov). Items marked **(needs Mario)** must not start without his say.

## Now: repository hygiene (needs Mario's go-ahead on version numbers)
1. Bring `main`'s f73010a into `dev` (merge `main` → `dev`). Acceptance: `dev` contains the 0.23.1 CHANGELOG entry, and the one-off `release-correction` job is removed or stays inert.
2. Fix the `dev` CHANGELOG: move the bullets now under `## 0.23.0` that came after 0.23.0 (and after 0.23.1) into a `## Development — …` section. Acceptance: the 0.23.0 and 0.23.1 entries match the released notes word for word; the Changelog screen and `tests` pass.
3. Set the `dev` version consistently (e.g. `0.23.1`, or the next number) **(needs Mario)**.

## Next release (needs Mario)
- Contents on `dev` since 0.23.1: level-10 profession mastery and capstones, level-5 styles, weapon trials, co-op support credit, difficulty healing, encounter tuning (Thalys, Vael, Fontanova), scenery and coastal graphics, Honey for injured players only, direct weapon pickup.
- Acceptance: all suites, all network modes and renders green; a CHANGELOG entry per DEC-016; README updated; Validate, Android, iOS and Leaderboard green on `main`; Release published with APK, `.sha256` and `.ipa`.

## Pending features (no date)
- More Archipelago islands and gods (the uncharted islands on the sea chart), each with an Ascendant profession earned by slaying its god.
- More maps; skins in the Store (cosmetics section exists: White Stag).
- Re-enable or retire the Harpooner, the Ferryman and Last Light **(needs Mario)**.

## Waiting on Mario (feedback)
- Playtest of the Dec work (professions, Thalys tuning) on phones.
- Whether Al'quimelea's difficulty and the bots' god priority feel right (DEC-019).
- Pixel 8 Wi-Fi binding (old, may no longer matter).

## Done milestones
0.20 hops in the Mists · 0.21.x names, leaderboard, prizes, Fort fixes · 0.22.0 Beyond the Mists (Bandit, Cartographer, Mesenlla, Bastion, atlas) · 0.22.1 The Sunken Crown (Port Vael, Tidecaller, Kraken) · 0.23.0 Archipelagos of the Forgotten Gods (Fontanova, cult, Al'quimelea, Ascendant, Random place) · 0.23.1 Thalys (Pelagros, Adorer of Pelagros). Details: `CHANGELOG.md`.
