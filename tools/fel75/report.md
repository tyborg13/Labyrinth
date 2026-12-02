# Melee strike census

The headless census exercises combat through Continue, the real hand and board clicks, and the normal enemy phase. The native census uses the root framebuffer at 1920×1080 and 100% UI scale with cel look set to `all`. The MovieWriter clock is 60 fps.

## Proof for the director

Run from the retained worktree on a Mac with a window server. Use a fresh output directory.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-75 && tools/fel75/native.sh /private/tmp/labyrinth_codex/fel75-native
```

The launcher writes `manifest.json`, `runner.json`, and `census.avi`. The AVI keeps the complete window recording, including the diagnostic replays identified in the manifest. Each strike has a full `<strike-id>-contact.png`, an 11-frame `strip.png`, and the original-scale crops used to measure the strip. Each crop is 480×360, centred between the current body rectangles at contact. The strip uses 2× nearest-neighbour cells in order from −6 through +14 in two-frame steps. The contact sheet groups are `hero.png`, `enemies.png`, `bespoke.png` and `crowd-floors.png`. Each strip is 10560×720. Output `report.md` and `review.json` reside in the same directory as the four sheets.

An optional strike ID as the last launcher argument limits capture to one case. The launcher uses `tools/visual_probe_runner.py` and the [image proof contract](proof_contract.json).

## Measurements

- The contact frame is the first presented frame of the selected attack at or beyond its production feedback boundary. A strip index is local to its strike. The manifest also stores the engine draw counter on native runs.
- Shared trails use the full fight and three diagnostic replays of that fight. A trail-muted render isolates the trail's contribution in the full scene. Floor-only and floor-with-trail renders isolate its footprint against the production floor, elemental surfaces and Umbra lighting. The main fight keeps its original render layers and HUD. Diagnostic replays change canvas visibility for their own outputs.
- Pairing requires matching effect and trail phases and board scale. The report can register an integer camera/crop displacement within four pixels and seek a matching phase within four samples. Unmatched frames stay listed and out of the measurement. Per-channel differences smaller than 8 code values do not count as changed pixels.
- Length and width are the full projected extents along and across the contact mask's principal axis, in original screen pixels. Mean and peak use linear sRGB relative luminance at the same pixel locations in the composed frame and floor pass. The report includes the signed luminance difference. First and last visible frames in the manifest and report come from measured pixels. Headless submission observations alone do not establish visibility.
- Candidate layering results pair the isolated trail footprint with foreground pixel differences in the tracked body and HUD bounds. Contact geometry uses gold for bodies, green for health bars, violet for intent chips, coral for number bounds and blue for tile diamonds. The raw frames remain available for confirming which object covers the trail where bounds overlap, and for reviewing hit flash, edge clipping and facing. Enter confirmed observations and flags in output `review.json` and rerun the report builder.
- Bespoke saw, fingers and bite receive a floor comparison and their normal full fight footage. Veilbound also gets the shared painter comparisons when the contact submits that trail. Where the effect is inseparable from other render commands or the painted body, review uses binary crop-sized masks in `<strike-id>/review-masks/frame-+000.png` and other offsets from that strike. Use the same filename as the corresponding captured crop. Mark only the effect pixels and include every visible frame to establish the full span. Supply a blank contact mask when the effect is absent at contact. Floor luminance is measured when a registered replay frame is available.

```sh
cd /Users/borgerding/workspace/Labyrinth.worktrees/fel-75 && python3 -B tools/fel75/sheet.py /private/tmp/labyrinth_codex/fel75-native
```

The report flags no measured trail where a shared trail is expected, measured trail in reduced motion, low luminance contrast, possible body occlusion, paint near the crop boundary, visible timing outside the presented strike, and a contact mask almost entirely on the opposite side for a sword or thrust. Overlap, sprite or tile clipping, and facing calls can be confirmed from the evidence without changing any attacks.

## Chosen defaults

The shared seed is 83. Fixture coordinates, existing gear and selected cards and intents are in [cases.gd](cases.gd). The floor cases use the existing fire, ice, storm and shadow palettes. The lit take plays Beacon through the hand, and the deep take resumes with the deep Umbra stage. The tall-unit witness places a Warden in the foreground of the Storm Cantor. The crowd recipe opens the production Details control before the swing. Any chips hidden by normal playback are reported as such.

The probe banks eight pre-input frames, monitors up to 1,200 frames for a completed case, and follows at least 30 frames after contact. Enemy cases can use up to eight ordinary Pass inputs with a 12-frame minimum interval. The Continue deadline is 60 seconds, the teardown wait is eight seconds, the headless runner timeout is 600 seconds, and the native batch timeout is 3,600 seconds. The headless run supplies the absent post-draw signal boundary so the production Pass and feedback coroutines can resume.

The diagnostic flags use a mean linear luminance delta below 0.03, at least 90% loss within a body region for a possible occlusion, and less than 10% of contact pixels in the target half-plane for a facing check. These are report heuristics.

## Census coverage and status

Native measurements and visual flags are pending. The headless manifest recorded 34 of 34 contacts. Its indices are local to this dry run.

| Strike | Group | Floor | Contact frame | Native measurements |
| --- | --- | --- | ---: | --- |
| sword-front | hero | vyraketh | 43 | Pending native capture |
| sword-rear | hero | iskaldra | 42 | Pending native capture |
| heavy | hero | vyraketh | 48 | Pending native capture |
| thrust-front | hero | zekarion | 34 | Pending native capture |
| thrust-rear | hero | noctyrax | 33 | Pending native capture |
| stab | hero | iskaldra | 39 | Pending native capture |
| lash | hero | zekarion | 41 | Pending native capture |
| bow-bash | hero | noctyrax | 54 | Pending native capture |
| repeater-bash | hero | vyraketh | 55 | Pending native capture |
| fire | hero | vyraketh | 42 | Pending native capture |
| ice | hero | iskaldra | 41 | Pending native capture |
| lightning | hero | zekarion | 32 | Pending native capture |
| air | hero | zekarion | 41 | Pending native capture |
| earth | hero | noctyrax | 42 | Pending native capture |
| illusion-echo | hero | noctyrax | 69 | Pending native capture |
| crawler-rake | enemies | noctyrax | 50 | Pending native capture |
| dragon-rake | enemies | iskaldra | 61 | Pending native capture |
| guardian-rake | enemies | noctyrax | 50 | Pending native capture |
| wing-rake | enemies | noctyrax | 50 | Pending native capture |
| harrier-streak | enemies | noctyrax | 50 | Pending native capture |
| lancer-streak | enemies | iskaldra | 68 | Pending native capture |
| cantor-streak | enemies | zekarion | 58 | Pending native capture |
| reaver-sweep | enemies | vyraketh | 62 | Pending native capture |
| warden-sweep | enemies | noctyrax | 105 | Pending native capture |
| hound-sweep | enemies | vyraketh | 50 | Pending native capture |
| gaoler-punch | enemies | noctyrax | 55 | Pending native capture |
| synthetic-arc | enemies | zekarion | 51 | Pending native capture |
| surgeon-saw | bespoke | noctyrax | 52 | Pending native capture |
| veilbound-fingers | bespoke | noctyrax | 96 | Pending native capture |
| vyraketh-bite | bespoke | vyraketh | 57 | Pending native capture |
| crowd-sweep | crowd-floors | vyraketh | 34 | Pending native capture |
| lit-sweep | crowd-floors | iskaldra | 41 | Pending native capture |
| deep-umbra-sweep | crowd-floors | noctyrax | 41 | Pending native capture |
| reduced-sweep | crowd-floors | zekarion | 21 | Pending native capture |

Thunderclap is the existing lightning card that uses the self-centred melee presentation. The bow and repeater bashes use Blade Dance with War Dancer Sash. Headless observation verifies the Cantor's target-anchor route but does not establish pixel overlap with the foreground Warden.
