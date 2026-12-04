# ach-01b: Steam achievement icons (director design, 2026-12-03)

The owner approved the 29 achievements (inbox achievements-list, 2026-12-03). Steam needs one 256x256 unlocked icon and
one locked icon per achievement. Icons follow the game's own look: the existing icons and portraits are pixel art
(64-grid icons, 128-grid portraits), so every achievement icon is a **128x128 pixel-art master shown at 2x (nearest) as
256x256**. Same pixel density everywhere in an icon. Dragon portraits are already 128-grid and are reused as-is.

## Frame (one, shared)
Square plaque: dark weathered stone border about 8 grid pixels wide with chipped corners, one thin warm ember-gold
inner hairline, and an inner field of deep near-black with a faint cold violet glow toward the centre (the Umbra). The
subject sits in the inner field (about 108x108 grid pixels). No text, no numerals, no laurels or stars that read as a
rank.

## Locked variant
The unlocked icon desaturated fully and its value multiplied by 0.55, by the export script. No separate art.

## Subjects (purpose-built; each must read by silhouette at 64 px)
| API name | Name | Subject |
|---|---|---|
| ACH_SLAY_THAROKH | Worldspine | Tharokh portrait (existing 128) |
| ACH_SLAY_VYRAKETH | Cinder Crown | Vyraketh portrait (existing) |
| ACH_SLAY_VAELORYX | Hollow Gale | Vaeloryx portrait (existing) |
| ACH_SLAY_ISKALDRA | Rime Tyrant | Iskaldra portrait (existing) |
| ACH_SLAY_ZEKARION | Raging Tempest | Zekarion portrait (existing) |
| ACH_ESCAPE | Escape the Umbra | The hero, small and dark, stepping out through a stone archway into pale dawn light; darkness behind |
| ACH_DEPTH_5 | Deeper | Worn stone stairs turning down into shadow |
| ACH_DEPTH_10 | Deeper Still | A round stone shaft seen from above, rings falling away into black, one ember falling |
| ACH_DEPTH_15 | Near the Heart | A black crystal core with violet veins, hovering in a cavern niche (not heart-shaped) |
| ACH_DEPTH_20 | Lightless | A snuffed iron lantern hanging on a chain, a thin curl of smoke, almost all black |
| ACH_FEAT_FLAWLESS | Flawless | A flawless cut gem, bright and clear, set in a ring of dark dragon scales |
| ACH_FEAT_UNSCATHED | Unscathed | A round iron-rimmed shield without a single scratch, faintly gleaming |
| ACH_FEAT_OVERKILL | Overkill | A heavy warhammer head smashing down into an oversized starburst impact |
| ACH_FEAT_CHAIN | Chain Reaction | Three bursts in a diagonal row, each sparking the next along a linking arc |
| ACH_FEAT_SEEKER | Seeker | An old brass key with a faintly glowing bow |
| ACH_FEAT_BARGAINER | Bargainer | A balance scale weighing a red ember crystal against a heart |
| ACH_FEAT_HOARD | Ember Hoard | A small iron-bound chest overflowing with glowing ember crystals |
| ACH_FEAT_LAST_LIGHT | Last Light | Two cupped hands sheltering one small bright flame |
| ACH_FEAT_SWIFT | Swift | A winged hourglass, sand mid-fall |
| ACH_FEAT_ASCETIC | Ascetic | An empty wooden bowl beside a single carved bead on bare stone |
| ACH_ALL_DECKS | Every Element | Five small element sigils (fire, ice, lightning, air, earth) in a ring around a plain stone |
| ACH_LEVEL_10 | Tempered | A sword blade glowing orange from the forge, held upright |
| ACH_MASTERY | Mastery | A small branching tree of carved stone nodes, the topmost node lit gold |
| ACH_RECOVER | What Was Lost | A fallen satchel spilling glowing embers across the floor, a hand reaching for them |
| ACH_HEIRLOOM | Heirloom | An old sword wrapped in cloth, resting on a stone ledge with a faint glow |
| ACH_GRAFT | Grafted | A curved needle drawing a glowing thread between two metal plates |
| ACH_DESCENTS_10 | Ten Descents | A small slate with ten scratched tally marks (two groups of five) |
| ACH_DESCENTS_50 | Fifty Descents | A tall stone pillar covered in tally groups spiralling up, a worn chisel at its foot |
| ACH_DAILY | Daily Descent | A stone sundial at dawn, the gnomon's shadow on one carved mark |

API names: exactly the `api_name` values in `staged/ach-01a/achievements.json` (the export script reads them).

## Pipeline
1. Style lock image run: the frame + four subjects (Escape, Overkill, Every Element, Daily Descent). Judge them composed
   in the frame at 256 and at 64.
2. Remaining subjects in batches from the locked prompt.
3. ach-01b Codex unit: key out the green, regrid to 128 (nearest, `tools/pixel_density.py` clean-up), compose into the
   frame, write `steam/assets/achievements/<API>.png` and `<API>_locked.png` (256x256), provenance with prompt, refs
   and sha256, the collection added to `tests/test_icon_identity_policy.py`, and a review sheet at 256 and 64.
4. Steamworks entry (director, built-in browser) after a release-build check of ach-01a; the owner publishes.
