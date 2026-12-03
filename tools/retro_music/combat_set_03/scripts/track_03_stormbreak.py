"""Battle music set 3, track 3: Stormbreak (ordinary fights in the lightning section).

E-flat minor, 144 BPM, 32 bars of 4/4 (exactly 53.33 s). Every note is authored here.

Identity
- Bed: measured sixteenth-note tremolo (``tr``) in violin II and viola on held chord tones.
- Strike (violin I): a low note on the beat, an octave leap to an accented off-beat note,
  then one slurred stroke falling back down the octave in sixteenths (Eb5 ^Eb6 Db6 Bb5 Gb5 F5 | Eb5).
- Stab: a sharp two-note Bb-Eb (the second on the "and" of 4, anticipating the next downbeat),
  doubled at the octave by violin II and viola with pluck and bass; it answers every four-bar phrase.
- Drums: tom accents on the "and" of 2 and 4 over kick; noise snare only on the section seams;
  crackle ticks as static.

Form: A 1-8 (bed + bass pulse + strike), A' 9-16 (full drums, violin II counter-line, Phrygian
F-flat flash), B 17-24 (Cb-Bbm-Gb-F7, long falling lines, kick + crackle only), A'' 25-32 (full
return; the lead's answer phrase an octave up with violin II at the old octave; off-beat stab
into bar 1).
"""
from __future__ import annotations

import dragon_scores as ds

SLUG, TITLE = "03_stormbreak", "Stormbreak"


def shift(text, semitones=12):
    """Transpose every token of a bar (flags kept)."""
    out = []
    for token in text.split():
        fields = token.split(":")
        fields[1] = ds.name(ds.pitch_of(fields[1]) + semitones)
        out.append(":".join(fields))
    return " ".join(out)


def strike(low, run, land, land_gate=1.4, accent=94, tail=""):
    """The strike: low note on beat 1, octave leap to an accented off-beat note on the "and",
    then a slurred falling sixteenth run landing on beat 3 (one bow stroke from the accent on)."""
    high = ds.name(ds.pitch_of(low) + 12)
    notes = [f"0:{low}:.45", f".5:{high}:.5:v{accent}"]
    notes += [f"{1 + .25 * i}:{p}:.25:v{v}" for i, (p, v) in enumerate(zip(run.split(), [86, 83, 80, 78]))]
    notes.append(f"2:{land}:{land_gate}:v82")
    return " ".join(notes + ([tail] if tail else []))


def soften(text, delta):
    """Lower every explicit velocity flag of a bar (a doubling voice under the lead)."""
    out = []
    for token in text.split():
        fields = [f"v{int(f[1:]) + delta}" if f.startswith("v") else f for f in token.split(":")]
        out.append(":".join(fields))
    return " ".join(out)


def stab(low, high, velocities=(84, 92)):
    """The answering stab: beat 4 and its off-beat, the second note tying into the next downbeat."""
    return f"3:{low}:.2:v{velocities[0]} 3.5:{high}:.35:v{velocities[1]}"


def parts_with(s, seg, T, part, plan):
    """Explicit per-bar events (beat, gate, chord-tone index or pitch name, velocity)."""
    for bar, events in enumerate(plan):
        for beat, gate, tone, vel in events:
            at = bar * 4 + beat
            pitch = tone if isinstance(tone, str) else ds.chord_at(seg, T, at)[3][tone]
            ds.v01.add(s, part, 0, at, gate, pitch, vel)


def compose():
    s = ds.new_score(SLUG, TITLE, 144, 32,
                     "E-flat minor (Ebm-Cb-Gb-Bb7 core); one Phrygian F-flat flash (bar 15), A dim7 before cadences, "
                     "B section on Cb-Bbm-Gb-F7",
                     "Lightning-section combat: a shimmering measured-tremolo bed, an octave-leap strike that "
                     "crashes down in sixteenths, a Bb-Eb stab answer and syncopated tom accents.",
                     "loop_theme",
                     {"set": "battle music set 3", "for": "ordinary fights, lightning section (Tempest Gods' Perch)",
                      "tonic": "Eb", "element": "lightning",
                      "motif": "strike: Eb5 on the beat, octave leap to an accented off-beat Eb6, slurred sixteenth "
                               "fall Db6-Bb5-Gb5-F5 back to Eb5; answered by a Bb-Eb stab doubled at the octave",
                      "relation_to_zekarion": "Same element, different cue: E-flat minor at 144 (not F# minor at 156), "
                                              "tom accents on the and of 2 and 4 instead of 3+3+2 eighth stabs, a measured-"
                                              "tremolo bed under the whole A material, an octave leap and slurred "
                                              "falling run instead of a dotted zigzag.",
                      "relation_to_thorns": "Same ensemble; tremolo bed and octave-leap strike replace Thorns' circling "
                                            "C-G-Eb-D cell; 28 BPM faster, E-flat not C."})
    p = s["patches"]
    p["violin_1"].update(attack_seconds=.03, release_seconds=.13, bow_noise=.0044, vibrato_cents=8,
                         vibrato_hz=5.6, lowpass_hz=3500, pan=-.10)
    p["violin_2"].update(attack_seconds=.035, tremolo_division=4, tremolo_depth=.62, pan=.28)
    p["viola"].update(attack_seconds=.04, tremolo_division=4, tremolo_depth=.62, pan=-.30)
    p["drums"].update(lowpass_hz=1700, wet=.08)
    p["thread_pluck"].update(lowpass_hz=1250, pan=.34)
    p["bowed_veil"].update(lowpass_hz=1500)
    s["mix"] = ds.mix_plan(violin_1=1.0, violin_2=.3, viola=.3, drums=1.0, bowed_veil=-1.5)

    # (label, bass root, pad note, pluck chord tones, triad label for the audio harmony check)
    T = {"Ebm": ("Ebm", "Eb2", "Eb3", ["Eb3", "Bb3", "Gb3", "Eb4"], "Ebm"),
         "Cb": ("Cb", "Cb2", "Eb3", ["Cb3", "Gb3", "Eb3", "Cb4"], "Cb"),
         "Gb": ("Gb", "Gb1", "Db3", ["Gb3", "Db4", "Bb3", "Gb4"], "Gb"),
         "Bb7": ("Bb7", "Bb1", "D3", ["Bb2", "F3", "Ab3", "D4"], "Bb"),
         "Abm": ("Abm", "Ab1", "Cb3", ["Ab2", "Eb3", "Cb4", "Ab3"], "Abm"),
         "Fb": ("Fb (Phrygian bII)", "Fb1", "Cb3", ["Fb3", "Cb4", "Ab3", "Fb4"], "Fb"),
         "Adim7": ("A dim7 (passing vii°7/V)", "A1", "C3", ["A2", "Eb3", "C4", "Gb3"], "Adim"),
         "Bbm": ("Bbm", "Bb1", "Db3", ["Bb2", "F3", "Db4", "Bb3"], "Bbm"),
         "F7": ("F7 (V/v)", "F1", "C3", ["F2", "C3", "A3", "Eb4"], "F")}
    seg = ds.progression(s, T, [
        "Ebm", "Cb", "Gb", "Bb7", "Ebm", "Cb", "Abm Adim7@2", "Bb7",        # A
        "Ebm", "Cb", "Gb", "Bb7", "Ebm", "Gb", "Fb Adim7@2", "Bb7",         # A'
        "Cb", "Bbm", "Gb", "F7", "Bbm", "Gb", "Abm", "Adim7 Bb7@2",         # B
        "Ebm", "Cb", "Gb", "Bb7", "Ebm", "Cb", "Abm Adim7@2", "Bb7"])       # A''

    # ------------------------------------------------------------------ violin I (lead)
    phrase_1 = [  # high call: strike / falling answer / strike / falling answer (+stab)
        strike("Eb5", "Db6 Bb5 Gb5 F5", "Eb5", tail="3.5:Bb5:.45:v80"),
        "0:Cb6:1.4:v86 1.5:Bb5:.45:v82 2:Gb5:.9:v80",
        strike("Db5", "Cb6 Bb5 Gb5 F5", "Db5", accent=92, tail="3.5:F5:.45:v80"),
        "0:Ab5:1.4:v86 1.5:F5:.45:v82 2:D5:.9:v82"]
    phrase_2 = [  # low answer (Gb4-Gb5); returns an octave up in bars 29-32
        strike("Gb4", "F5 Eb5 Db5 Bb4", "Gb4", tail="3.5:Bb4:.45:v80"),
        "0:Cb5:1.4:v82 1.5:Eb5:.45:v80 2:Gb5:.9:v86",
        "0:Ab4:.45 .5:Eb5:.5:v92 1:Db5:.25:v86 1.25:Cb5:.25:v83 1.5:Bb4:.25:v80 1.75:Ab4:.25:v78 "
        "2:A4:.45:v82 2.5:Gb5:.5:v92 3:Eb5:.25:v86 3.25:C5:.25:v83 3.5:A4:.25:v80 3.75:C5:.25:v82",
        "0:F5:.9:v88 1:D5:.45:v82 1.5:Bb4:.45:v80 2:D5:.9:v82"]
    phrase_1b = [  # A': rising answer, then the octave-drop answer
        phrase_1[0],
        "0:Cb6:1.4:v84 1.5:Db6:.45:v86 2:Eb6:.9:v90",
        phrase_1[2],
        "0:Ab5:.9:v86 1:F5:.45:v82 1.5:D6:.45:v92 2:D5:.9:v84"]
    phrase_3 = [  # A' second half: strike from Bb, then the Phrygian F-flat flash landing on Eb
        strike("Bb4", "Gb5 F5 Eb5 Db5", "Bb4", .9, tail="3:Eb5:.45:v82 3.5:Gb5:.45:v84"),
        "0:Bb5:.9:v86 1:Db6:.45:v88 1.5:Bb5:.45:v82 2:Gb5:1.9:v80",
        "0:Ab5:.45:v84 .5:Fb6:.5:v98 1:Eb6:.25:v88 1.25:Cb6:.25:v84 1.5:Ab5:.25:v80 1.75:Fb5:.25:v80 "
        "2:Eb5:1.4:v84 3.5:A5:.45:v86",
        "0:Bb5:.9:v90 1:D6:.45:v88 1.5:F5:.45:v82 2:D5:.9:v84"]
    phrase_b = [  # B: long slurred falling lines, an augmented octave leap at each phrase head
        "0:Eb5:1:v72 1:Eb6:3:v78", "0:Db6:2.5:v76 2.5:Cb6:.5:v70 3:Bb5:.9:v72",
        "0:Ab5:1.5:v74 1.5:Gb5:2.5:v70", "0:F5:1:v72 1:A5:1:v74 2:Eb6:1.9:v78",
        "0:Db6:3:v76 3:Cb6:1:v72", "0:Bb5:2:v74 2:Ab5:1:v70 3:Gb5:.9:v70",
        "0:Eb5:1:v76 1:Eb6:2:v82 3:Db6:1:v82",
        "0:C6:.45:v86 .5:A5:.45:v84 1:Gb5:.45:v84 1.5:Eb5:.45:v84 2:F5:.45:v86 2.5:Ab5:.45:v88"]
    phrase_final = [  # A'': the call again, then the low answer an octave up; lead joins the last stab
        phrase_1[0], phrase_1[1], phrase_1[2], phrase_1b[3],
        shift(phrase_2[0]), shift(phrase_2[1]), shift(phrase_2[2]),
        shift(phrase_2[3]) + " " + stab("Bb5", "Eb6", (90, 98))]
    ds.line(s, "violin_1", phrase_1 + phrase_2 + phrase_1b + phrase_3 + phrase_b + phrase_final, 80)

    # ------------------------------------------------------------------ violin II
    vn2_stab, va_stab = stab("Bb4", "Eb5"), stab("Bb3", "Eb4")
    ds.line(s, "violin_2", [
        # A: measured tremolo bed
        "0:Bb4:4:tr", "0:Cb5:4:tr", "0:Bb4:4:tr", "0:Ab4:2.9:tr " + vn2_stab,
        "0:Eb4:4:tr", "0:Gb4:4:tr", "0:Eb4:1.9:tr 2:Gb4:1.9:tr", "0:F4:2.9:tr " + vn2_stab,
        # A': counter-line, moving where the lead holds
        "0:Bb4:1.4 1.5:Gb4:.45 2:Bb4:.45 2.5:Cb5:.45 3:Bb4:.45 3.5:Gb4:.45",
        "0:Eb5:1.4 1.5:Db5:.45 2:Cb5:.9 3:Bb4:.45 3.5:Ab4:.45",
        "0:Gb4:1.4 1.5:Bb4:.45 2:Gb4:.45 2.5:F4:.45 3:Gb4:.45 3.5:Ab4:.45",
        "0:D5:.9 1:Ab4:.45 1.5:F4:.45 2:Ab4:.9 " + vn2_stab,
        "0:Gb4:1.4 1.5:Eb4:.45 2:Gb4:.9 3:Bb4:.45 3.5:Db5:.45",
        "0:Db5:1.4 1.5:Bb4:.45 2:Db5:.9 3:Eb5:.45 3.5:Db5:.45",
        "0:Cb5:1.9 2:C5:.9 3:Gb4:.45 3.5:C5:.45",
        "0:F5:.9 1:D5:.45 1.5:Ab4:.45 2:F4:.9 " + stab("Bb4", "Eb5", (86, 94)),
        # B: soft sustained inner voice, tremolo returns for the last two bars
        "0:Cb5:4:v48", "0:Bb4:4:v48", "0:Db5:4:v50", "0:C5:4:v52", "0:Db5:4:v52", "0:Bb4:3.9:v50",
        "0:Cb5:4:tr:v62", "0:C5:2:tr:v68 2:D5:.9:tr:v72 " + stab("Bb4", "Eb5", (86, 96)),
        # A'': tremolo bed again, then the lead's answer phrase at its original octave
        "0:Bb4:4:tr:v64", "0:Cb5:4:tr:v64", "0:Bb4:4:tr:v66", "0:Ab4:2.9:tr:v66 " + stab("Bb4", "Eb5", (88, 96)),
        # (doubling an octave under the lead, kept below it)
        soften(phrase_2[0], -26), soften(phrase_2[1], -26), soften(phrase_2[2], -26),
        soften(phrase_2[3], -26) + " " + stab("Bb4", "Eb5", (88, 98)),
    ], 64)

    # ------------------------------------------------------------------ viola (tremolo throughout A sections)
    a_high = ["0:Gb4:4:tr", "0:Eb4:4:tr", "0:Db4:4:tr", "0:D4:2.9:tr " + va_stab]
    a_low = ["0:Bb3:4:tr", "0:Cb4:4:tr", "0:Cb4:1.9:tr 2:C4:1.9:tr", "0:D4:2.9:tr " + va_stab]
    ds.line(s, "viola", a_high + a_low + [
        "0:Bb3:4:tr", "0:Cb4:4:tr", "0:Db4:4:tr", "0:D4:2.9:tr " + va_stab,
        "0:Bb3:4:tr", "0:Db4:4:tr", "0:Cb4:1.9:tr 2:C4:1.9:tr", "0:D4:2.9:tr " + stab("Bb3", "Eb4", (86, 94)),
        "0:Eb4:4:v46", "0:Db4:4:v46", "0:Bb3:4:v48", "0:A3:4:v50", "0:Bb3:4:v50", "0:Db4:3.9:v48",
        "0:Eb4:4:tr:v58", "0:Eb4:2:tr:v64 2:F4:.9:tr:v68 " + stab("Bb3", "Eb4", (86, 96)),
        "0:Gb4:4:tr:v62", "0:Eb4:4:tr:v62", "0:Db4:4:tr:v64", "0:D4:2.9:tr:v64 " + stab("Bb3", "Eb4", (88, 96)),
        "0:Bb3:4:tr:v60", "0:Cb4:4:tr:v60", "0:Cb4:1.9:tr:v62 2:C4:1.9:tr:v62",
        "0:D4:2.9:tr:v64 " + stab("Bb3", "Eb4", (88, 98)),
    ], 60)

    # ------------------------------------------------------------------ pad, bass, pluck
    ds.pad(s, seg, T, 54)
    pulse = [(0, .45, 0, 84), (.5, .4, 0, 60), (1, .4, 0, 68), (1.5, .4, 12, 76),
             (2, .45, 0, 80), (2.5, .4, 0, 60), (3, .4, 0, 68), (3.5, .4, 12, 78)]
    pulse_stab = pulse[:6] + [(3, .2, 0, 80), (3.5, .4, 5, 90)]       # Bb1 -> Eb2 with the stab
    breath = [(0, 1.9, 0, 70), (2, .9, 0, 60), (3, .4, 12, 56), (3.5, .4, 7, 54)]
    ds.groove(s, "hollow_bass", seg, T, ds.seq((pulse, 3), (pulse_stab, 1), (pulse, 3), (pulse_stab, 1),
                                               (pulse, 3), (pulse_stab, 1), (pulse, 3), (pulse_stab, 1),
                                               (breath, 7), (pulse_stab, 1),
                                               (pulse, 3), (pulse_stab, 1), (pulse, 3), (pulse_stab, 1)))
    sparse = [(0, .25, 0, 50), (1.5, .2, 1, 42), (2.75, .2, 3, 40)]
    sparse_stab = [(0, .25, 0, 50), (1.5, .2, 1, 42), (3, .2, "Bb3", 56), (3.5, .3, "Eb4", 62)]
    spark = [(0, .2, 0, 58), (.75, .2, 2, 44), (1.5, .2, 1, 54), (2, .2, 0, 50), (2.75, .2, 3, 44), (3.5, .2, 2, 54)]
    spark_stab = spark[:5] + [(3, .2, "Bb3", 60), (3.5, .3, "Eb4", 66)]
    drift = [(0, .3, 0, 44), (1, .3, 1, 38), (2, .3, 2, 40), (3, .3, 3, 38)]
    parts_with(s, seg, T, "thread_pluck", ds.seq((sparse, 3), (sparse_stab, 1), (sparse, 3), (sparse_stab, 1),
                                                 (spark, 3), (spark_stab, 1), (spark, 3), (spark_stab, 1),
                                                 (drift, 7), (spark_stab, 1),
                                                 (spark, 3), (spark_stab, 1), (spark, 3), (spark_stab, 1)))

    # ------------------------------------------------------------------ drums
    tick_a = [(.75, 42, 24), (1.25, 42, 30), (2.25, 42, 22), (3.75, 42, 28)]
    tick_b = [(.25, 42, 26), (1.75, 42, 22), (2.75, 42, 30), (3.25, 42, 24)]
    a_kit = [(0, 36, 74), (2, 36, 60)]
    a_stab = a_kit + [(3, 41, 50), (3.5, 41, 64), (3.5, 36, 66)]
    a_seam = a_stab + [(3.5, 38, 56)]
    hit = [(0, 36, 86), (1, 36, 58), (1.5, 41, 74), (2, 36, 80), (3, 36, 60), (3.5, 41, 78)]
    drive = [(i * .5, 36, 82 if i % 2 == 0 else 64) for i in range(8)] + [(1.5, 41, 74), (3.5, 41, 80)]
    hit_stab = [(0, 36, 86), (1, 36, 58), (1.5, 41, 74), (2, 36, 80), (3, 41, 62), (3.5, 41, 82), (3.5, 36, 76)]
    hit_seam = [(0, 36, 86), (1.5, 41, 74), (2, 36, 80), (2.5, 41, 58), (2.75, 41, 64), (3, 41, 70),
                (3.25, 41, 74), (3.5, 41, 82), (3.5, 36, 80), (3.5, 38, 64)]
    still = [(0, 36, 68), (2.5, 36, 52)]
    gather = [(0, 36, 70), (1, 36, 56), (2, 36, 66), (2.5, 36, 60), (3, 41, 60), (3.25, 41, 66),
              (3.5, 41, 74), (3.5, 36, 76), (3.5, 38, 60)]
    ticks = [tick_a, tick_b]

    def with_ticks(patterns, first_bar, density=None):
        out = []
        for k, pattern in enumerate(patterns):
            tick = ticks[(first_bar + k) % 2]
            out.append(pattern + (tick if density is None else tick[:density]))
        return out
    plan = (with_ticks([a_kit, a_kit, a_kit, a_stab, a_kit, a_kit, a_kit, a_seam], 0)
            + with_ticks([hit, hit, drive, hit_stab, hit, hit, drive, hit_seam], 8)
            + with_ticks([still] * 7, 16, 3) + with_ticks([gather], 23, 2)
            + with_ticks([hit, hit, hit, hit_stab, hit, drive, drive, hit_seam], 24))
    ds.groove(s, "drums", seg, T, plan)

    # ------------------------------------------------------------------ dynamic terraces (B quieter, A'' biggest)
    ds.terrace(s, [(1, 8, {"hollow_bass": -4, "bowed_veil": -2}),
                   (9, 16, {"violin_1": 2, "viola": 2, "hollow_bass": 2, "drums": 2}),
                   (17, 22, {"violin_1": -2, "hollow_bass": -8, "thread_pluck": -6, "bowed_veil": -4, "drums": -6}),
                   (25, 32, {"violin_1": 6, "hollow_bass": 6, "drums": 6,
                             "thread_pluck": 4, "bowed_veil": 2}),
                   (29, 32, {"violin_1": 4})])
    s["sections"] = ["1-8: A - tremolo bed and bass pulse; the strike (Eb5 ^Eb6, falling run) and the Bb-Eb stab answer",
                     "9-16: A' - full drums with off-beat tom accents; violin II counter-line; Phrygian F-flat flash",
                     "17-24: B - Cb-Bbm-Gb-F7, long falling lines over kick and crackle; tremolo gathers for the return",
                     "25-32: A'' - full return; the answer phrase an octave up over violin II; off-beat stab into bar 1"]
    return ds.finish(s)
