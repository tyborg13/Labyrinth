"""Battle music set 3, track 4: The Lightless Mile (shadow section, Umbra-heavy late fights).

G minor, 92 BPM, 24 bars of 4/4 (62.61 s loop). Every note is hand-authored in the
dragon_scores token grammar ``beat:pitch:duration[:vNN][:tr]`` (one string per bar).

Identity
- Cello-register lead (the cello_patch lane, as in Tharokh): a slow theme of two
  upward sevenths that each sink back by step -- G2-F3 | Eb3-D4 | C4-Bb3-A3 | F#3-C4 --
  answered by falling sixths over the descent (Bb3-D3 | G3-Bb2 | Eb3-Ab3 | F#3-D3).
- Signature: the viola only ever plays one thing, a creeping chromatic descent
  G4-F#4-F4-E4-Eb4 . D4 over four bars, doubled two octaves down by the bass
  (Gm, Gm/F#, Gm7/F, Em7b5, Eb, Neapolitan Ab/C, D7). It closes every 8-bar phrase.
- lantern_mallet tolls a low G3 on the downbeat of bars 1, 5, 9, 13, 17 and 21.
- hollow_bass: a G drone pulsing in eighths on G2, the accents dropping to G1
  (bars 1-3 hold the G under Eb and Cm); from bar 9 the pulse follows the roots.
- Violin I appears only in bars 17-24, high and thin (D6/Eb6), a light far away;
  it ends on the Eb6 b9 of the final D7(b9), which pulls back into bar 1's G minor.
- Crackle ticks (42) drip in bars 1-8 only; the kit (kick 1, tom 3-and, snare 4 every
  second bar) takes over from bar 9.

Gate budget (<= 6 simultaneous melodic gates): A uses cello, viola, bass, pad, bell;
B adds violin II (no pluck); A' drops the pad and adds violin I and the plucked bass
doubling, with violin I entering a beat after the toll in bars 17 and 21 and violin II
waiting out the bell in bar 21.
"""
from __future__ import annotations

import dragon_scores as ds

v01 = ds.v01
SLUG = "04_the_lightless_mile"


def compose():
    s = ds.new_score(
        SLUG, "The Lightless Mile", 92, 24,
        "G minor; G drone, chromatic lament bass (Gm/F#), Neapolitan A-flat sixth, D7(b9) turnaround",
        "Shadow-section combat: a lone cello theme over a pulsing G drone, a creeping chromatic viola "
        "descent, a distant tolling bell; weighty sparse drums; a thin high violin far away.",
        "loop_theme",
        {"section": "Noctyrax's Eclipse (shadow) ordinary fights; Umbra-heavy late fights", "tonic": "G",
         "element": "shadow",
         "motif": "cello: G2-F3 | Eb3-D4 (two rising sevenths) sinking by step C4-Bb3-A3, tritone F#3-C4",
         "signature": "viola chromatic descent G4-F#4-F4-E4-Eb4-D4 over 4 bars, bass doubling two octaves down",
         "relation_to_thorns": "Same ensemble and renderer; G minor at 92 BPM, melody in the cello register, "
                               "rising-seventh motif instead of Thorns' 1-5-b3-2 cell; no shared contour with "
                               "Noctyrax, Tharokh or Ashen Pursuit."})
    s["lead_instrument"] = "cello"
    p = s["patches"]
    p["cello"] = ds.cello_patch(pan=-.04, wet=.28, lowpass_hz=2300, vibrato_cents=5.5, vibrato_hz=4.3)
    p["viola"].update(pan=-.30, lowpass_hz=2600, attack_seconds=.12, release_seconds=.30, vibrato_cents=5,
                      vibrato_hz=4.5, tremolo_division=6, tremolo_depth=.5)
    p["violin_2"].update(pan=.26, lowpass_hz=2900, attack_seconds=.07, release_seconds=.24)
    p["violin_1"].update(pan=-.20, wet=.40, vibrato_cents=4.5, vibrato_hz=5.3, bow_noise=.0024,
                         lowpass_hz=4400, attack_seconds=.22, release_seconds=.45)
    p["lantern_mallet"] = ds.bell_patch(gain=.125, pan=.16, wet=.46, lowpass_hz=1500)
    p["drums"].update(lowpass_hz=4000, wet=.14)   # open enough for the crackle "drips" (3-5 kHz) to read
    p["thread_pluck"].update(lowpass_hz=900, pan=.18, wet=.20)
    p["bowed_veil"].update(lowpass_hz=1400, wet=.34)
    p["hollow_bass"].update(wet=.03)
    # Cello lead 2.5 LU over the viola (Tharokh convention); violin I just above violin II.
    s["mix"] = ds.mix_plan(cello=["violin_1", -.5], viola=1.5, violin_2=.5, violin_1=["violin_2", 1.3],
                           hollow_bass=.5, drums=1.5, bowed_veil=.5, thread_pluck=-.5,
                           lantern_mallet=["thread_pluck", 3.0])

    # (label, bass pulse note, unused pad slot, [plucked bass doubling], triad label for the chroma check)
    T = {"Gm": ("Gm", "G2", None, ["G3"], "Gm"),
         "Eb/G": ("Eb/G (over the G drone)", "G2", None, ["G3"], "Eb"),
         "Cm/G": ("Cm/G (over the G drone)", "G2", None, ["G3"], "Cm"),
         "Eb": ("Ebmaj7", "Eb2", None, ["Eb3"], "Eb"),
         "Cm": ("Cm", "C2", None, ["C3"], "Cm"),
         "Cm/Bb": ("Cm7/Bb", "Bb1", None, ["Bb2"], "Cm"),
         "Adim7": ("A dim7", "A1", None, ["A2"], "Adim"),
         "D7": ("D7", "D2", None, ["D3"], "D"),
         "D7b9": ("D7(b9)", "D2", None, ["D3"], "D"),
         # the descent: bass doubles the viola two octaves down
         "Gm'": ("Gm", "G2", None, ["G3"], "Gm"),
         "Gm/F#": ("Gm/F# (chromatic bass)", "F#2", None, ["F#3"], "Gm"),
         "Gm/F": ("Gm7/F", "F2", None, ["F3"], "Gm"),
         "Em7b5": ("Em7b5 (Gm6/E)", "E2", None, ["E3"], "Edim"),
         "Ab/C": ("Ab/C (Neapolitan sixth)", "C2", None, ["C3"], "Ab")}
    descent = ["Gm' Gm/F#@2", "Gm/F Em7b5@2", "Eb Ab/C@2"]
    seg = ds.progression(s, T, ["Gm", "Eb/G", "Cm/G", "D7", *descent, "D7",
                                "Gm", "Eb", "Cm Cm/Bb@2", "Adim7 D7@2", *descent, "D7",
                                "Gm", "Eb", "Cm", "D7", *descent, "D7b9"])

    # ------------------------------------------------------------- cello lead
    call = ["0:G2:1.5 1.5:F3:2.5", "0:Eb3:2.5 2.5:D4:1.4"]
    sink = ["0:C4:2 2:Bb3:1 3:A3:1", "0:F#3:3 3:C4:.9"]
    answer = ["0:Bb3:2.5 2.5:D3:1.4", "0:G3:2.5 2.5:Bb2:1.4", "0:Eb3:2 2:Ab3:2"]
    ds.line(s, "cello", call + sink + answer + ["0:F#3:3 3:D3:.9"]
            # B: the call, then the cello holds G3-F#3 under violin II's answer
            + call + ["0:G3:4", "0:F#3:3 3:C4:.9"] + answer + ["0:F#3:3 3:D3:.9"]
            # A': the full theme again; the last bar drops to the leading tone F#2 before bar 1's G2
            + call + sink + answer + ["0:F#3:2 2:D3:1 3:F#2:1"], 80)

    # ------------------------------------------------------------- viola: the creeping descent only
    creep = ["0:G4:2:v58 2:F#4:2:v60", "0:F4:2:v62 2:E4:2:v64", "0:Eb4:4:v68", "0:D4:3.9:v62"]
    tremolo = [" ".join(t + ":tr" for t in bar.split()) for bar in creep]
    ds.line(s, "viola", ["", "", "", "", *creep, "", "", "", "", *tremolo, "", "", "", "", *creep[:3], "0:D4:4:v62"], 60)

    # ------------------------------------------------------------- violin II: answers in the octave above
    ds.line(s, "violin_2", [""] * 10 + [
        "0:C5:2 2:Bb4:1 3:A4:1", "0:F#4:3 3:C5:1", "0:Bb4:2", "",
        "0:G4:2 2:C5:2", "0:A4:2.5 2.5:F#4:1.4",
        # A': doubles the cello theme an octave up, then holds above the descent
        "0:G3:1.5 1.5:F4:2.5", "0:Eb4:2.5 2.5:D5:1.4", "0:C5:2 2:Bb4:1 3:A4:1", "0:F#4:3 3:C5:.9",
        "2:D5:4", "2:Bb4:2", "0:G4:2 2:C5:2", "0:A4:2 2:C5:2",
    ], 70)

    # ------------------------------------------------------------- violin I: a light far away (A' only)
    ds.line(s, "violin_1", [""] * 16 + [
        "1:D6:5", "2:Bb5:2", "0:Eb6:3 3:D6:1", "0:C6:2 2:A5:1.9",
        "1:Bb5:3", "0:D6:6", "2:Eb6:4.5", "",
    ], 62)

    # ------------------------------------------------------------- bell: a low G every fourth bar
    ds.line(s, "lantern_mallet", ["0:G3:2:v60", "", "", "", "0:G3:2:v58", "", "", "",
                                  "0:G3:2:v64", "", "", "", "0:G3:2:v62", "", "", "",
                                  "0:G3:2:v66", "", "", "", "0:G3:2:v64", "", "", ""], 62)

    # ------------------------------------------------------------- pad (A and B only; A' is all strings)
    for beat, dur, pitch, vel in [(0, 3.9, "D4", 54), (4, 3.9, "Bb3", 52), (8, 3.9, "Eb4", 54), (12, 3.9, "A3", 54),
                                  (16, 7.9, "G3", 56), (24, 1.9, "G3", 56), (26, 1.9, "C4", 58), (28, 3.9, "C4", 56),
                                  (32, 3.9, "D4", 58), (36, 3.9, "Bb3", 58), (40, 3.9, "Eb4", 60), (44, 3.9, "C4", 60),
                                  (48, 7.9, "G3", 60), (56, 1.9, "G3", 60), (58, 1.9, "C4", 62), (60, 3.9, "C4", 58)]:
        v01.add(s, "bowed_veil", 0, beat, dur, pitch, vel)

    # ------------------------------------------------------------- bass: pulsing eighth-note drone
    def pulse(vels):
        return [(i * .5, .45 if v >= 70 else .42, 0, v) for i, v in enumerate(vels)]
    drone = pulse([78, 54, 60, 54, 72, 54, 60, 58])                  # accents on 1 and 3
    creep_b = pulse([76, 54, 58, 54, 72, 54, 58, 56])
    press = pulse([88, 56, 62, 56, 62, 82, 60, 64])                  # accents on 1 and 3-and, with kick/tom
    press_creep = pulse([86, 56, 60, 56, 80, 64, 60, 62])
    last = pulse([84, 56, 58, 54, 70, 52, 54, 52])
    ds.groove(s, "hollow_bass", seg, T, ds.seq((drone, 4), (creep_b, 4), (press, 4), (press_creep, 4),
                                               (press, 4), (press_creep, 3), (last, 1)))
    for n in s["notes"]:   # the drone's depth: accented pulses on a G root drop to G1
        if n["instrument"] == "hollow_bass" and n["pitch"] == v01.pitch("G2") and n["velocity"] >= 70:
            n["pitch"] = v01.pitch("G1")

    # ------------------------------------------------------------- A': the bass pulse doubled by plucks
    def doubled(vels):
        return [(i * .5, .3, 0, v) for i, v in enumerate(vels)]
    ds.groove(s, "thread_pluck", seg, T, ds.seq(([], 16), (doubled([62, 44, 48, 44, 50, 58, 46, 50]), 4),
                                                (doubled([60, 44, 46, 44, 58, 48, 46, 48]), 3),
                                                (doubled([58, 42, 44, 40, 46, 38, 38, 36]), 1)))

    # ------------------------------------------------------------- drums: dripping water, then weight
    # A only: drips on the "e" of a beat, 1-3 beats apart (irregular, but whole-beat spacing keeps the
    # bass eighths as the felt pulse); the kit takes over from bar 9.
    drips = [[(1.25, 42, 80), (3.25, 42, 64)], [(2.25, 42, 83)],
             [(.25, 42, 70), (3.25, 42, 61)], [(1.25, 42, 66), (2.25, 42, 80)]]
    pickup = [(2.25, 42, 74), (3.5, 41, 42), (3.75, 41, 50)]
    plan = drips + drips[:3] + [pickup]
    for bar in range(8, 16):                                   # B: kick on 1, tom on 3-and, snare on 4 every 2nd bar
        hits = [(0, 36, 92), (2.5, 41, 60)]
        if bar % 2:
            hits.append((3, 38, 50))
        if bar == 15:
            hits += [(3.25, 41, 50), (3.5, 41, 56), (3.75, 41, 62)]
        plan.append(hits)
    for bar in range(16, 24):                                  # A': adds a soft pickup kick on 4-and
        hits = [(0, 36, 96), (2.5, 41, 62)]
        if bar % 2:
            hits.append((3, 38, 54))
        if bar == 19:
            hits += [(3.25, 41, 52), (3.5, 41, 58), (3.75, 41, 64)]
        elif bar < 23:
            hits.append((3.5, 36, 60))
        plan.append(hits)
    plan[23] = [(0, 36, 90), (2.5, 41, 54), (3, 38, 44)]   # thin last bar: clean loop seam
    ds.groove(s, "drums", seg, T, plan)

    # ------------------------------------------------------------- dynamic terraces
    ds.terrace(s, [(1, 8, {"cello": -6, "hollow_bass": -6, "bowed_veil": -2}),
                   (9, 16, {"viola": 4}),
                   (17, 24, {"cello": 4, "viola": 6, "violin_2": 2, "hollow_bass": 3})])
    s["sections"] = ["1-8: alone - G drone pulse, tolling bell, the cello's rising sevenths; the viola's chromatic "
                     "descent creeps in under the answer (Gm-Eb/G-Cm/G-D7 | Gm-Gm/F#-Gm7/F-Em7b5-Eb-Ab/C-D7)",
                     "9-16: hunted - heavy kick on 1, tom on 3-and, snare on 4 every second bar; violin II answers "
                     "the cello an octave above (Cm-Cm/Bb-Adim7-D7); the descent returns in tremolo",
                     "17-24: the light far away - violin I high and thin over the cello theme doubled by violin II, "
                     "bass pulse doubled by plucks, the descent once more to a D7(b9) that pulls back to bar 1"]
    return ds.finish(s)
