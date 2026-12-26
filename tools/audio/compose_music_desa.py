"""Compose and render v4 of `music_desa` — exact counting, groove, & smooth legato recreation.

Built from Demucs 6-stem + librosa forensic breakdown of `Game Desa ceria.wav`:
  - Exact tempo & meter: 124.0 BPM, 4/4, 64 bars (8 x 8-bar sections, 123.871 s seamless loop)
  - Exact relaxed Indonesian village chord structure (C - Am - C - C - C - Am - G - G,
    F - F - Em - Am - Dm - Dm - G - G7, etc. — zero cluttered per-beat changes!)
  - Exact bass pattern verified from isolated bass.wav: Root (beat 1) -> Fifth (& of 2)
    -> Fifth/Root (beat 3) -> Pickup (& of 4)
  - Exact light breezy keroncong-kendang groove verified from isolated drums.wav:
    steady 8th shaker, soft kick on 1 & 3, crisp kendang tak on 2, & of 2, 4, warm dung bounce
  - Clean alternating Pluck-only vs Suling-only sections (zero melodic clutter!)
  - Ultra-smooth legato phrasing: Nylon lead with overlapping ringing durations + CC64 sustain
    per chord, fully legato Sundanese Suling trio, warm low-passed REAPER mix at -16 LUFS
  - 100% original melodies + MIT-licensed MuseScore `MS_Basic.sf3` (commercially clean!)
"""

import math
import os
import random
import struct
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor

import numpy as np
from scipy.io import wavfile

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
AUDIO_DIR = os.path.join(ROOT, "assets", "audio")
STEM_DIR = os.path.join(AUDIO_DIR, "render", "music_desa_stems")
MIDI_OUT = os.path.join(AUDIO_DIR, "src", "music_desa_original.mid")
RENDER_DIR = os.path.join(AUDIO_DIR, "render")
REAPER_EXE = r"C:\Program Files\REAPER (x64)\reaper.exe"

LOCAL_TOOLS = os.path.join(os.environ.get("LOCALAPPDATA", ""), "JuraganDesaAudio")
FS_EXE = os.path.join(
    LOCAL_TOOLS,
    "fluidsynth",
    "fluidsynth-v2.6.4-win10-x64-cpp11",
    "bin",
    "fluidsynth.exe",
)
SF_PATH = os.path.join(LOCAL_TOOLS, "sf", "MS_Basic.sf3")

# Verified from Demucs drums/bass linear regression: ~124.0 BPM, 64 bars = 256 beats = 123.871s
BPM = 124.0
BARS = 64
BEATS_PER_BAR = 4
TOTAL_BEATS = BARS * BEATS_PER_BAR
SR = 44100
TPQ = 480
LOOP_SECONDS = (TOTAL_BEATS * 60.0) / BPM       # 123.8709677... s
LOOP_SAMPLES = int(round(LOOP_SECONDS * SR))    # 5462710

NOTE_MAP = {"C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3, "E": 4, "F": 5,
            "F#": 6, "Gb": 6, "G": 7, "G#": 8, "Ab": 8, "A": 9, "A#": 10, "Bb": 10, "B": 11}


def n(name: str) -> int:
    if len(name) >= 3 and name[1] in "#b":
        pc, octv = name[:2], int(name[2:])
    else:
        pc, octv = name[0], int(name[1:])
    return (octv + 1) * 12 + NOTE_MAP[pc]


CHORDS = {
    "C":   {"bass": n("C2"), "fifth": n("G2"), "oct": n("C3"), "cak": [n("C4"), n("E4"), n("G4"), n("C5")], "gtr": [n("C3"), n("G3"), n("C4"), n("E4"), n("G4")]},
    "G":   {"bass": n("G2"), "fifth": n("D3"), "oct": n("G3"), "cak": [n("B3"), n("D4"), n("G4"), n("B4")], "gtr": [n("G3"), n("B3"), n("D4"), n("G4")]},
    "G7":  {"bass": n("G2"), "fifth": n("D3"), "oct": n("F3"), "cak": [n("B3"), n("D4"), n("F4"), n("G4")], "gtr": [n("G3"), n("B3"), n("D4"), n("F4"), n("G4")]},
    "Am":  {"bass": n("A1"), "fifth": n("E2"), "oct": n("A2"), "cak": [n("C4"), n("E4"), n("A4"), n("C5")], "gtr": [n("A3"), n("C4"), n("E4"), n("A4")]},
    "Em":  {"bass": n("E2"), "fifth": n("B2"), "oct": n("E3"), "cak": [n("B3"), n("E4"), n("G4"), n("B4")], "gtr": [n("E3"), n("B3"), n("E4"), n("G4")]},
    "F":   {"bass": n("F2"), "fifth": n("C3"), "oct": n("F3"), "cak": [n("C4"), n("F4"), n("A4"), n("C5")], "gtr": [n("F3"), n("A3"), n("C4"), n("F4")]},
    "Dm":  {"bass": n("D2"), "fifth": n("A2"), "oct": n("D3"), "cak": [n("A3"), n("D4"), n("F4"), n("A4")], "gtr": [n("D3"), n("A3"), n("D4"), n("F4")]},
}

# EXACT 64-bar (8 x 8) harmonic roadmap extracted from Demucs isolated bass.wav!
PROGRESSION = [
    # Section 1 (Bars 0..7): A1 Pluck Theme
    "C", "Am", "C", "C", "C", "Am", "G", "G",
    # Section 2 (Bars 8..15): A2 Warm F Lift (Pluck)
    "F", "F", "Em", "Am", "Dm", "Dm", "G", "G7",
    # Section 3 (Bars 16..23): B1 Airy Sundanese Suling Solo (clean breathing space!)
    "C", "Am", "C", "C", "C", "Am", "Dm", "G",
    # Section 4 (Bars 24..31): B2 Pluck Answer Solo (Suling rests!)
    "F", "F", "Em", "Am", "Dm", "G", "C", "C",
    # Section 5 (Bars 32..39): C1 Sunny Village Dance Lift (Pluck)
    "F", "F", "C", "C", "Dm", "Dm", "G", "G",
    # Section 6 (Bars 40..47): C2 Soaring Suling Solo (Bars 41..44) -> Pluck Turnaround
    "C", "C", "F", "F", "Dm", "G", "C", "G",
    # Section 7 (Bars 48..55): D1 Shimmering Keroncong Cak/Nylon Groove (4 bars C, 2 Am, Dm, G!)
    "C", "C", "C", "C", "Am", "Am", "Dm", "G",
    # Section 8 (Bars 56..63): D2 Joyful Final Lift -> Seamless Loop into Bar 0 C!
    "F", "F", "Em", "Am", "Dm", "Dm", "G", "G7",
]
assert len(PROGRESSION) == BARS


def _vlq(val: int) -> bytes:
    out = [val & 0x7F]
    val >>= 7
    while val:
        out.append((val & 0x7F) | 0x80)
        val >>= 7
    return bytes(reversed(out))


def write_smf(path: str, tracks: list[tuple[str, list[tuple[int, int, bytes]]]], bpm: float = BPM):
    tempo = int(round(60_000_000 / bpm))
    meta_events = [
        (0, 0, bytes([0xFF, 0x51, 0x03, (tempo >> 16) & 0xFF, (tempo >> 8) & 0xFF, tempo & 0xFF])),
        (0, 1, bytes([0xFF, 0x58, 0x04, 4, 2, 24, 8])),
    ]
    all_tracks = [("Tempo", meta_events)] + tracks
    chunks = [b"MThd" + struct.pack(">IHHH", 6, 1, len(all_tracks), TPQ)]
    for name, events in all_tracks:
        name_bytes = name.encode("ascii", "ignore")
        ev_list = [(0, -10, bytes([0xFF, 0x03]) + _vlq(len(name_bytes)) + name_bytes)] + list(events)
        ev_list.sort(key=lambda e: (e[0], e[1]))
        buf = bytearray()
        last_tick = 0
        for tick, _prio, raw in ev_list:
            t = max(0, int(tick))
            dt = max(0, t - last_tick)
            last_tick = t
            buf += _vlq(dt) + raw
        buf += _vlq(0) + b"\xFF\x2F\x00"
        chunks.append(b"MTrk" + struct.pack(">I", len(buf)) + bytes(buf))
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(b"".join(chunks))


class TrackBuilder:
    def __init__(self, name: str, channel: int, bank: int, program: int, pan: int = 64, vol: int = 112, seed: int = 1):
        self.name = name
        self.ch = channel
        self.bank = bank
        self.program = program
        self.rng = random.Random(seed)
        self.events: list[tuple[int, int, bytes]] = []
        if channel != 9:
            self.cc(0.0, 0, bank, prio=-5)
            self.cc(0.0, 32, 0, prio=-4)
        self.events.append((0, -3, bytes([0xC0 | channel, program])))
        self.cc(0.0, 7, vol, prio=-2)
        self.cc(0.0, 10, pan, prio=-2)
        self.cc(0.0, 11, 120, prio=-2)
        self.cc(0.0, 1, 0, prio=-2)
        self.cc(0.0, 64, 0, prio=-2)
        # GM2 smooth voice defaults: long warm release (CC72) & gentle filter warmth (CC74)
        if channel != 9:
            self.cc(0.0, 72, 92, prio=-2)
            self.cc(0.0, 74, 54, prio=-2)
            if program in (73, 77, 79):
                self.cc(0.0, 73, 72, prio=-2)  # silky soft breathy onset on suling
        self.cc(0.0, 91, 0, prio=-2)
        self.cc(0.0, 93, 0, prio=-2)
        self.pitch_bend(0.0, 0.0)

    def _beat_to_tick(self, beat: float, jitter_ms: float = 0.0, swing_16th: float = 0.0) -> int:
        b = beat
        if swing_16th > 0:
            frac_8 = b % 0.5
            if abs(frac_8 - 0.25) < 0.03:
                b += swing_16th
        sec_per_beat = 60.0 / BPM
        if jitter_ms > 0:
            b += (self.rng.uniform(-jitter_ms, jitter_ms) / 1000.0) / sec_per_beat
        return max(0, int(round(b * TPQ)))

    def cc(self, beat: float, ctrl: int, val: int, prio: int = 0):
        t = max(0, int(round(beat * TPQ)))
        v = max(0, min(127, int(round(val))))
        self.events.append((t, prio, bytes([0xB0 | self.ch, ctrl, v])))

    def pitch_bend(self, beat: float, semitones: float, bend_range: float = 2.0):
        t = max(0, int(round(beat * TPQ)))
        val = int(round(8192 + (semitones / bend_range) * 8191))
        val = max(0, min(16383, val))
        self.events.append((t, 0, bytes([0xE0 | self.ch, val & 0x7F, (val >> 7) & 0x7F])))

    def note(self, beat: float, pitch: int, dur: float, vel: int, jitter_ms: float = 4.0,
             vel_jitter: int = 4, swing: float = 0.006):
        t0 = self._beat_to_tick(beat, jitter_ms=jitter_ms, swing_16th=swing)
        t1 = max(t0 + 24, t0 + int(round(dur * TPQ)))
        v = max(10, min(127, int(round(vel + self.rng.randint(-vel_jitter, vel_jitter)))))
        self.events.append((t0, 2, bytes([0x90 | self.ch, pitch, v])))
        self.events.append((t1, 1, bytes([0x80 | self.ch, pitch, 0])))

    def slide_note(self, beat: float, pitch: int, dur: float, vel: int, from_semi: float = -2.0,
                   slide_beats: float = 0.14, jitter_ms: float = 4.0):
        self.pitch_bend(max(0.0, beat - 0.02), from_semi)
        self.note(beat, pitch, dur, vel, jitter_ms=jitter_ms)
        for k in range(1, 7):
            frac = k / 6.0
            eased = 1.0 - (1.0 - frac) ** 2
            self.pitch_bend(beat + slide_beats * frac, from_semi * (1.0 - eased))
        self.pitch_bend(beat + dur + 0.03, 0.0)

    def gentle_tremolo(self, beat: float, pitch: int, dur: float, vel: int, step_beats: float = 0.333):
        """Ultra-smooth overlapping warm string shimmer (never pokey or choppy!)."""
        t_cur = beat
        idx = 0
        while t_cur < beat + dur - 0.05:
            ring = min(0.75, (beat + dur) - t_cur + 0.38)
            v = int(vel * (0.84 if idx % 2 == 0 else 0.70))
            self.note(t_cur, pitch, ring, v, jitter_ms=3.5, vel_jitter=3, swing=0.0)
            t_cur += step_beats
            idx += 1

    def strum(self, beat: float, pitches: list[int], dur: float, vel: int, down: bool = True,
              spread_ms: float = 18.0, jitter_ms: float = 4.0):
        order = list(pitches) if down else list(reversed(pitches))
        sec_per_beat = 60.0 / BPM
        step_beats = (spread_ms / 1000.0) / sec_per_beat / max(1, len(order) - 1)
        for i, p in enumerate(order):
            v_scale = 1.0 - 0.04 * i if down else 0.90 + 0.02 * i
            self.note(beat + i * step_beats, p, max(0.20, dur - i * step_beats * 0.2),
                      int(vel * v_scale), jitter_ms=jitter_ms, vel_jitter=4, swing=0.008)

    def add_chord_sustain_pedal(self):
        """Hold gentle sustain pedal CC64 per chord region so acoustic strings ring smoothly!"""
        for bar in range(BARS):
            if bar == 0 or PROGRESSION[bar] != PROGRESSION[bar - 1]:
                b_start = bar * 4.0
                self.cc(max(0.0, b_start - 0.03), 64, 0, prio=-1)
                self.cc(b_start + 0.04, 64, 127, prio=3)
            # Release cleanly at bar 63 end so loop wraps cleanly
            if bar == BARS - 1:
                self.cc(BARS * 4.0 - 0.04, 64, 0, prio=3)

    def repeat_for_seamless_loop(self, total_beats: float) -> list[tuple[int, int, bytes]]:
        shift_ticks = int(round(total_beats * TPQ))
        out = list(self.events)
        for tick, prio, raw in self.events:
            if tick == 0 and prio < 0:
                continue
            out.append((tick + shift_ticks, prio, raw))
        return out


def add_smooth_pluck(tb: TrackBuilder, bar_start: int, notes: list[tuple], base_vel: int = 92,
                     jitter_ms: float = 4.0, transpose: int = 0, ring_extend: float = 0.48,
                     allow_slide: bool = False):
    """Smooth ringing acoustic lead — NEVER abruptly cut off!"""
    b0 = bar_start * BEATS_PER_BAR
    for i, item in enumerate(notes):
        off, pitch, dur = item[0], item[1], item[2]
        vmul = item[3] if len(item) > 3 else 1.0
        orn = item[4] if len(item) > 4 else None
        p = (n(pitch) if isinstance(pitch, str) else pitch) + transpose
        # Keep velocity in the warm velvety sample layer (never triggers harsh bright hits!)
        v = min(84, int(round(base_vel * 0.86 * vmul)))
        t_start = b0 + off

        if i + 1 < len(notes):
            next_off = notes[i + 1][0]
            next_p = (n(notes[i + 1][1]) if isinstance(notes[i + 1][1], str) else notes[i + 1][1]) + transpose
            gap = next_off - off
            if next_p == p:
                smooth_dur = max(dur, gap - 0.03)
            else:
                smooth_dur = max(dur + ring_extend, min(gap + 0.42, dur + 0.72))
        else:
            smooth_dur = dur + 0.65

        if orn == "trem":
            tb.gentle_tremolo(t_start, p, max(dur, 0.75), v, step_beats=0.25)
        elif orn == "slide" and allow_slide:
            tb.slide_note(t_start, p, smooth_dur, v, from_semi=-2.0, slide_beats=0.14, jitter_ms=jitter_ms)
        elif isinstance(orn, tuple) and orn[0] == "turn":
            g1 = n(orn[1]) + transpose
            g2 = n(orn[2]) + transpose
            tb.note(max(0.0, t_start - 0.16), g1, 0.24, int(v * 0.72), jitter_ms=2.5, swing=0.0)
            tb.note(max(0.0, t_start - 0.08), g2, 0.24, int(v * 0.80), jitter_ms=2.5, swing=0.0)
            tb.note(t_start, p, smooth_dur, v, jitter_ms=jitter_ms)
        elif isinstance(orn, str) and orn != "slide":
            gp = n(orn) + transpose
            tb.note(max(0.0, t_start - 0.08), gp, 0.24, int(v * 0.74), jitter_ms=2.5, swing=0.0)
            tb.note(t_start, p, smooth_dur, v, jitter_ms=jitter_ms)
        else:
            tb.note(t_start, p, smooth_dur, v, jitter_ms=jitter_ms)


def add_legato_suling(fl: TrackBuilder, oca: TrackBuilder, sh: TrackBuilder, bar_start: int,
                      notes: list[tuple], base_vel: int = 92):
    """Spacious, breathy, 100% legato Sundanese Suling (like isolated vocals_30_54.ogg!)."""
    b0 = bar_start * BEATS_PER_BAR
    for i, item in enumerate(notes):
        off, pitch, dur = item[0], item[1], item[2]
        vmul = item[3] if len(item) > 3 else 1.0
        vib = item[4] if len(item) > 4 else False
        graces = item[5] if len(item) > 5 else None
        p = n(pitch)
        v = int(round(base_vel * vmul))
        t_start = b0 + off

        leg_dur = dur
        if i + 1 < len(notes):
            next_off = notes[i + 1][0]
            next_graces = notes[i + 1][5] if len(notes[i + 1]) > 5 else None
            next_eff = next_off - (0.09 * len(next_graces) if next_graces else 0.0)
            gap = next_eff - (off + dur)
            if -0.05 <= gap <= 0.35:
                leg_dur = max(dur, (next_eff - off) + 0.05)
        else:
            leg_dur = dur + 0.28

        for tb, scale, vib_max in ((fl, 0.90, 62), (oca, 0.86, 48), (sh, 0.68, 55)):
            tb.cc(max(0.0, t_start - 0.03), 1, 0)
            if graces:
                step = 0.09
                for gi, gname in enumerate(graces):
                    gt = max(0.0, t_start - step * (len(graces) - gi))
                    tb.note(gt, n(gname), step + 0.04, int(v * scale * 0.76), jitter_ms=2.0, swing=0.0)
            if leg_dur >= 0.60:
                tb.cc(max(0.0, t_start - 0.02), 11, 70)
                tb.cc(t_start + min(0.24, leg_dur * 0.28), 11, 118)
                tb.cc(t_start + leg_dur * 0.80, 11, 108)
                tb.cc(t_start + leg_dur * 0.96, 11, 64)
            else:
                tb.cc(max(0.0, t_start - 0.02), 11, 106)
            if vib and leg_dur >= 0.70:
                tb.cc(t_start + 0.26, 1, int(vib_max * 0.50))
                tb.cc(t_start + leg_dur * 0.64, 1, vib_max)
                tb.cc(t_start + leg_dur * 0.92, 1, 14)
            if vib and leg_dur >= 1.00 and not graces:
                tb.pitch_bend(max(0.0, t_start - 0.02), -1.0)
                tb.pitch_bend(t_start + 0.08, -0.3)
                tb.pitch_bend(t_start + 0.16, 0.0)
            tb.note(t_start, p, leg_dur, int(v * scale), jitter_ms=3.5, swing=0.005)


def build_all_tracks() -> dict[str, TrackBuilder]:
    tracks = {
        "01_Lead_Nylon_Main":       TrackBuilder("Lead_Nylon_Main",       0,  0,  24, pan=64, vol=116, seed=601),
        "02_Lead_Warm_Hollow":      TrackBuilder("Lead_Warm_Hollow",      1,  0,  26, pan=64, vol=110, seed=602),
        "03_Rhythm_Ukulele_CakCuk": TrackBuilder("Rhythm_Ukulele_CakCuk", 2,  8,  24, pan=64, vol=108, seed=603),
        "04_Mallet_Marimba_Warm":   TrackBuilder("Mallet_Marimba_Warm",   3,  0,  12, pan=64, vol=100, seed=604),
        "05_Suling_Flute_Core":     TrackBuilder("Suling_Flute_Core",     4,  0,  73, pan=64, vol=110, seed=605),
        "06_Suling_Ocarina_Body":   TrackBuilder("Suling_Ocarina_Body",   5,  0,  79, pan=64, vol=106, seed=606),
        "07_Suling_Bamboo_Breath":  TrackBuilder("Suling_Bamboo_Breath",  6,  0,  77, pan=64, vol=100, seed=607),
        "08_Bass_Warm_124":         TrackBuilder("Bass_Warm_124",         7,  0,  33, pan=64, vol=118, seed=608),
        "09_Kendang_Low_Bounce":    TrackBuilder("Kendang_Low_Bounce",    8,  0, 117, pan=64, vol=110, seed=609),
        "10_Drums_Kendang_Shaker":  TrackBuilder("Drums_Kendang_Shaker",  9,  0,  40, pan=64, vol=112, seed=610),
    }

    nyl = tracks["01_Lead_Nylon_Main"]
    hlg = tracks["02_Lead_Warm_Hollow"]
    cuk = tracks["03_Rhythm_Ukulele_CakCuk"]
    mar = tracks["04_Mallet_Marimba_Warm"]
    sfl = tracks["05_Suling_Flute_Core"]
    soc = tracks["06_Suling_Ocarina_Body"]
    ssh = tracks["07_Suling_Bamboo_Breath"]
    bas = tracks["08_Bass_Warm_124"]
    klo = tracks["09_Kendang_Low_Bounce"]
    drm = tracks["10_Drums_Kendang_Shaker"]

    nyl.add_chord_sustain_pedal()

    # =========================================================================
    # SECTION 1 (Bars 0..7): A1 PLUCK THEME — C | Am | C | C | C | Am | G | G
    # Spacious, sunny, breezy 124 BPM Indonesian village bounce!
    # =========================================================================
    sec1_a1 = [
        # Bar 0 (C) — breezy upbeat smile
        (0.0, "E5", 0.50, 0.96, ("turn", "C5", "D5")), (0.5, "G5", 0.50, 0.96),
        (1.0, "A5", 0.95, 1.02, "slide"), (2.0, "G5", 0.50, 0.94), (2.5, "E5", 0.50, 0.92), (3.0, "D5", 0.85, 0.92),
        # Bar 1 (Am) — warm dip + breathing rest on beat 4
        (4.0, "E5", 0.50, 0.96, "D5"), (4.5, "C5", 0.50, 0.92), (5.0, "A4", 1.00, 0.94),
        (6.5, "C5", 0.50, 0.92), (7.0, "D5", 0.75, 0.94),
        # Bar 2 (C) — cheerful bounce
        (8.0, "E5", 0.95, 0.98, "slide"), (9.0, "G5", 0.50, 0.98), (9.5, "E5", 0.50, 0.92),
        (10.0, "D5", 0.50, 0.90), (10.5, "C5", 1.20, 0.94),
        # Bar 3 (C) — warm playful pickup
        (12.5, "G4", 0.45, 0.88), (13.0, "A4", 0.45, 0.90), (13.5, "C5", 0.50, 0.94),
        (14.0, "D5", 0.50, 0.94), (14.5, "E5", 0.50, 0.96), (15.0, "G5", 0.85, 1.00),
        # Bar 4 (C) — bright high answer
        (16.0, "A5", 0.95, 1.02, "slide"), (17.0, "G5", 0.50, 0.96), (17.5, "E5", 0.50, 0.94),
        (18.0, "G5", 0.50, 0.96), (18.5, "E5", 0.50, 0.92), (19.0, "D5", 0.85, 0.92),
        # Bar 5 (Am)
        (20.0, "C5", 0.50, 0.94), (20.5, "D5", 0.50, 0.94), (21.0, "E5", 0.95, 0.98, "slide"),
        (22.0, "D5", 0.50, 0.92), (22.5, "C5", 0.50, 0.90), (23.0, "A4", 0.85, 0.90),
        # Bar 6 (G) — wide relaxed cadence
        (24.0, "B4", 0.50, 0.92), (24.5, "D5", 0.50, 0.96), (25.0, "G5", 1.40, 1.02, "slide"),
        (26.5, "E5", 0.50, 0.94), (27.0, "D5", 0.85, 0.92),
        # Bar 7 (G) — gentle shimmer lift into Section 2 F!
        (28.0, "D5", 0.95, 0.94, "trem"), (29.5, "B4", 0.45, 0.90), (30.0, "D5", 0.50, 0.94), (30.5, "E5", 0.50, 0.96), (31.0, "G5", 0.85, 0.98),
    ]
    add_smooth_pluck(nyl, 0, sec1_a1, base_vel=92)
    add_smooth_pluck(hlg, 0, sec1_a1, base_vel=80, allow_slide=True)

    # =========================================================================
    # SECTION 2 (Bars 8..15): A2 WARM F LIFT — F | F | Em | Am | Dm | Dm | G | G7
    # Exact emotional warmth of 0:18-0:33 in Game Desa ceria.wav!
    # =========================================================================
    sec2_a2 = [
        # Bar 8 (F) — sunny high F lift!
        (0.0, "A5", 0.95, 1.02, "slide"), (1.0, "G5", 0.50, 0.96), (1.5, "F5", 0.50, 0.94),
        (2.0, "E5", 0.50, 0.94), (2.5, "F5", 0.50, 0.96), (3.0, "A5", 0.85, 1.00),
        # Bar 9 (F) — warm settling
        (4.0, "G5", 0.50, 0.96), (4.5, "F5", 0.50, 0.94), (5.0, "E5", 0.95, 0.96),
        (6.0, "C5", 0.50, 0.92), (6.5, "A4", 1.15, 0.90),
        # Bar 10 (Em)
        (8.0, "B4", 0.50, 0.92), (8.5, "D5", 0.50, 0.94), (9.0, "E5", 0.95, 0.98, "slide"),
        (10.0, "G5", 0.50, 0.98), (10.5, "E5", 0.50, 0.92), (11.0, "D5", 0.85, 0.92),
        # Bar 11 (Am)
        (12.0, "C5", 0.50, 0.94), (12.5, "E5", 0.50, 0.96), (13.0, "A5", 0.95, 1.00, "slide"),
        (14.0, "G5", 0.50, 0.94), (14.5, "E5", 0.50, 0.92), (15.0, "C5", 0.85, 0.92),
        # Bar 12 (Dm) — cozy warm lower-mid phrasing!
        (16.0, "D5", 0.95, 0.96, "C5"), (17.0, "C5", 0.50, 0.92), (17.5, "A4", 0.50, 0.90),
        (18.0, "F4", 0.50, 0.88), (18.5, "A4", 0.50, 0.92), (19.0, "D5", 0.85, 0.96),
        # Bar 13 (Dm)
        (20.0, "F5", 0.50, 0.96), (20.5, "E5", 0.50, 0.94), (21.0, "D5", 0.95, 0.96, "slide"),
        (22.0, "C5", 0.50, 0.92), (22.5, "A4", 1.15, 0.90),
        # Bar 14 (G)
        (24.0, "G4", 0.50, 0.92), (24.5, "B4", 0.50, 0.94), (25.0, "D5", 0.95, 0.98),
        (26.0, "E5", 0.50, 0.96), (26.5, "G5", 0.50, 1.00), (27.0, "D5", 0.85, 0.94),
        # Bar 15 (G7) — gentle breathy pause before Suling enters!
        (28.0, "D5", 0.95, 0.94, "trem"), (29.5, "E5", 0.50, 0.92), (30.0, "D5", 0.85, 0.90),
    ]
    add_smooth_pluck(nyl, 8, sec2_a2, base_vel=92)
    add_smooth_pluck(hlg, 8, sec2_a2, base_vel=80, allow_slide=True)

    # =========================================================================
    # SECTION 3 (Bars 16..23): B1 AIRY SULING SOLO — C | Am | C | C | C | Am | Dm | G
    # PURE SULING ON TOP (NO competing lead guitar — just like other_30_54.ogg!)
    # =========================================================================
    suling_b1 = [
        # Pickup at end of Bar 15 (off = -0.5 relative to Bar 16 -> start Bar 15 beat 3.5)
        # Bar 16..17 (C -> Am): lyrical airy 2-bar village flute phrase, then breath!
        (0.0, "G5", 1.50, 0.98, True, ["D5", "E5"]),
        (2.0, "A5", 0.50, 0.98, False), (2.5, "G5", 0.50, 0.94, False), (3.0, "E5", 0.90, 0.92, False),
        (4.0, "D5", 0.50, 0.92, False), (4.5, "C5", 1.90, 0.94, True, ["D5", "C5"]),
        # Bar 18..19 (C -> C): playful breezy answer phrase, then open breath!
        (8.0, "E5", 0.50, 0.94, False), (8.5, "G5", 0.50, 0.98, False),
        (9.0, "A5", 1.40, 1.02, True, ["G5", "A5"]), (10.5, "G5", 0.50, 0.94, False),
        (11.0, "E5", 0.95, 0.92, False), (12.0, "G5", 1.80, 0.96, True, ["E5"]),
        # Bar 20..21 (C -> Am): warm soaring Indonesian pentatonic rise!
        (16.0, "E5", 0.50, 0.94, False), (16.5, "G5", 0.50, 0.98, False),
        (17.0, "C6", 1.45, 1.02, True, ["A5"]), (18.5, "A5", 0.50, 0.96, False), (19.0, "G5", 0.90, 0.94, False),
        (20.0, "E5", 0.50, 0.94, False), (20.5, "C5", 1.85, 0.94, True, ["D5", "C5"]),
        # Bar 22..23 (Dm -> G): sweet gentle cadence handing off to Section 4 Pluck!
        (24.0, "D5", 0.50, 0.92, False), (24.5, "F5", 0.50, 0.96, False),
        (25.0, "A5", 1.35, 1.00, True, ["G5"]), (26.5, "G5", 0.50, 0.94, False), (27.0, "F5", 0.85, 0.92, False),
        (28.0, "E5", 0.50, 0.94, False), (28.5, "D5", 2.40, 0.96, True, ["E5", "D5"]),
    ]
    add_legato_suling(sfl, soc, ssh, 16, suling_b1, base_vel=94)

    # =========================================================================
    # SECTION 4 (Bars 24..31): B2 PLUCK SOLO ANSWER — F | F | Em | Am | Dm | G | C | C
    # Suling rests completely; smiling warm Nylon+Hollow lead shines (just like other_30_54 0:17!)
    # =========================================================================
    sec4_b2 = [
        # Bar 24 (F)
        (0.0, "F5", 0.50, 0.96, "E5"), (0.5, "A5", 0.50, 1.00), (1.0, "G5", 0.50, 0.96), (1.5, "F5", 0.50, 0.94),
        (2.0, "E5", 0.50, 0.94), (2.5, "C5", 0.50, 0.92), (3.0, "A4", 0.85, 0.92),
        # Bar 25 (F)
        (4.0, "C5", 0.50, 0.94), (4.5, "F5", 0.50, 0.98), (5.0, "A5", 0.95, 1.02, "slide"),
        (6.0, "G5", 0.50, 0.96), (6.5, "F5", 0.50, 0.92), (7.0, "E5", 0.85, 0.92),
        # Bar 26 (Em)
        (8.0, "E5", 0.50, 0.96, "D5"), (8.5, "G5", 0.50, 0.98), (9.0, "B5", 0.95, 1.02, "slide"),
        (10.0, "G5", 0.50, 0.96), (10.5, "E5", 0.50, 0.92), (11.0, "D5", 0.85, 0.92),
        # Bar 27 (Am)
        (12.0, "C5", 0.50, 0.94), (12.5, "D5", 0.50, 0.94), (13.0, "E5", 0.95, 0.98),
        (14.0, "D5", 0.50, 0.92), (14.5, "C5", 0.50, 0.90), (15.0, "A4", 0.85, 0.90),
        # Bar 28 (Dm)
        (16.0, "D5", 0.50, 0.96), (16.5, "E5", 0.50, 0.96), (17.0, "F5", 0.95, 1.00, "slide"),
        (18.0, "E5", 0.50, 0.94), (18.5, "D5", 0.50, 0.92), (19.0, "C5", 0.85, 0.92),
        # Bar 29 (G)
        (20.0, "B4", 0.50, 0.92), (20.5, "D5", 0.50, 0.96), (21.0, "G5", 0.95, 1.02, "slide"),
        (22.0, "E5", 0.50, 0.94), (22.5, "D5", 0.50, 0.94), (23.0, "B4", 0.85, 0.92),
        # Bar 30..31 (C -> C): joyful resolution + warm bounce into Section 5!
        (24.0, "C5", 1.45, 0.98, "slide"), (25.5, "D5", 0.50, 0.94), (26.0, "E5", 0.50, 0.96), (26.5, "G5", 1.25, 1.00),
        (28.5, "E5", 0.50, 0.94), (29.0, "D5", 0.50, 0.92), (29.5, "C5", 0.50, 0.92), (30.0, "E5", 0.50, 0.96), (30.5, "G5", 0.95, 0.98),
    ]
    add_smooth_pluck(nyl, 24, sec4_b2, base_vel=94)
    add_smooth_pluck(hlg, 24, sec4_b2, base_vel=82, allow_slide=True)

    # =========================================================================
    # SECTION 5 (Bars 32..39): C1 PLAYFUL VILLAGE LIFT — F | F | C | C | Dm | Dm | G | G
    # =========================================================================
    sec5_c1 = [
        # Bar 32..33 (F -> F): sunny dancing motif
        (0.0, "A5", 0.50, 1.00, "G5"), (0.5, "G5", 0.50, 0.94), (1.0, "F5", 0.50, 0.96), (1.5, "C5", 0.50, 0.92),
        (2.0, "F5", 0.50, 0.96), (2.5, "A5", 0.50, 1.00), (3.0, "G5", 0.85, 0.96),
        (4.0, "F5", 0.50, 0.96), (4.5, "E5", 0.50, 0.94), (5.0, "C5", 0.95, 0.94),
        (6.5, "A4", 0.50, 0.90), (7.0, "C5", 0.85, 0.94),
        # Bar 34..35 (C -> C): playful village skip
        (8.0, "E5", 0.50, 0.98, ("turn", "C5", "D5")), (8.5, "G5", 0.50, 1.00), (9.0, "E5", 0.50, 0.94), (9.5, "C5", 0.50, 0.92),
        (10.0, "D5", 0.50, 0.94), (10.5, "E5", 0.50, 0.98), (11.0, "G5", 0.85, 1.00),
        (12.0, "E5", 0.95, 0.96), (13.0, "D5", 0.50, 0.92), (13.5, "C5", 0.50, 0.92), (14.0, "G4", 1.35, 0.90),
        # Bar 36..37 (Dm -> Dm): warm syncopated village dance
        (16.0, "D5", 0.50, 0.96), (16.5, "F5", 0.50, 0.98), (17.0, "A5", 0.95, 1.02, "slide"),
        (18.0, "G5", 0.50, 0.96), (18.5, "F5", 0.50, 0.94), (19.0, "D5", 0.85, 0.94),
        (20.0, "A4", 0.50, 0.92), (20.5, "D5", 0.50, 0.96), (21.0, "F5", 0.95, 0.98),
        (22.0, "E5", 0.50, 0.94), (22.5, "D5", 0.50, 0.92), (23.0, "C5", 0.85, 0.92),
        # Bar 38..39 (G -> G): warm buildup into Section 6 Suling Centerpiece!
        (24.0, "B4", 0.50, 0.94), (24.5, "D5", 0.50, 0.96), (25.0, "G5", 1.35, 1.02, "slide"),
        (26.5, "E5", 0.50, 0.94), (27.0, "D5", 0.85, 0.94),
        (28.0, "D5", 0.95, 0.94, "trem"), (29.5, "E5", 0.50, 0.94), (30.0, "G5", 0.85, 0.98),
    ]
    add_smooth_pluck(nyl, 32, sec5_c1, base_vel=94)
    add_smooth_pluck(hlg, 32, sec5_c1, base_vel=82, allow_slide=True)

    # =========================================================================
    # SECTION 6 (Bars 40..47): C2 SOARING SULING CENTERPIECE — C | C | F | F | Dm | G | C | G
    # Bar 40 pluck lead-in -> Bars 41..44 PURE SULING SOLO -> Bars 45..47 Pluck turnaround!
    # =========================================================================
    add_smooth_pluck(nyl, 40, [
        (0.0, "C5", 0.50, 0.94), (0.5, "E5", 0.50, 0.96), (1.0, "G5", 1.35, 1.00, "slide"), (2.5, "E5", 0.50, 0.92), (3.0, "C5", 0.85, 0.92),
    ], base_vel=90)

    # Bars 41..44 (C -> F -> F -> Dm): Emotional soaring Sundanese Suling Solo!
    suling_c2 = [
        (4.0, "G5", 0.50, 0.96, False, ["D5", "E5"]), (4.5, "A5", 0.50, 1.00, False),
        (5.0, "C6", 1.75, 1.04, True, ["A5"]), (7.0, "A5", 0.50, 0.96, False), (7.5, "G5", 0.50, 0.94, False),
        (8.0, "A5", 1.45, 1.02, True, ["G5", "A5"]), (9.5, "G5", 0.50, 0.96, False),
        (10.0, "F5", 0.90, 0.94, False), (11.0, "E5", 0.90, 0.92, False),
        (12.0, "F5", 0.50, 0.96, False), (12.5, "G5", 0.50, 0.98, False),
        (13.0, "A5", 1.55, 1.02, True, ["G5"]), (14.75, "G5", 0.50, 0.96, False), (15.25, "F5", 0.70, 0.94, False),
        (16.0, "E5", 0.50, 0.94, False), (16.5, "D5", 2.25, 0.96, True, ["E5", "D5"]),
    ]
    add_legato_suling(sfl, soc, ssh, 40, suling_c2, base_vel=96)

    # Bars 45..47 (G -> C -> G): Warm Pluck turnaround into Shimmering Tremolo D1!
    add_smooth_pluck(nyl, 45, [
        (0.0, "D5", 0.50, 0.94), (0.5, "E5", 0.50, 0.96), (1.0, "G5", 0.95, 1.00, "slide"), (2.0, "E5", 0.50, 0.94), (2.5, "D5", 0.50, 0.92), (3.0, "B4", 0.85, 0.92),
        (4.0, "C5", 0.50, 0.96), (4.5, "E5", 0.50, 0.98), (5.0, "G5", 1.35, 1.02, "slide"), (6.5, "E5", 0.50, 0.94), (7.0, "C5", 0.85, 0.92),
        (8.0, "D5", 0.95, 0.96, "trem"), (9.5, "E5", 0.50, 0.96), (10.0, "G5", 0.95, 1.00, "trem"), (11.25, "E5", 0.65, 0.94),
    ], base_vel=92)
    add_smooth_pluck(hlg, 45, [
        (0.0, "D5", 0.50, 0.88), (0.5, "E5", 0.50, 0.90), (1.0, "G5", 0.95, 0.94, "slide"),
        (4.0, "C5", 0.50, 0.90), (4.5, "E5", 0.50, 0.92), (5.0, "G5", 1.35, 0.96, "slide"),
    ], base_vel=80, allow_slide=True)

    # =========================================================================
    # SECTION 7 (Bars 48..55): D1 SHIMMERING KERONCONG TREMOLO / STRUM GROOVE!
    # EXACT ref_part2 (0:25-0:40): 4 bars of C -> 2 bars of Am -> Dm -> G!
    # =========================================================================
    sec7_d1 = [
        # Bars 48..51 (C | C | C | C): warm shimmering keroncong tremolo pulses climbing gently!
        (0.0, "G5", 1.00, 0.96, "trem"), (1.5, "E5", 0.50, 0.94), (2.0, "G5", 1.00, 0.98, "trem"), (3.5, "E5", 0.50, 0.92),
        (4.0, "A5", 1.00, 1.00, "trem"), (5.5, "G5", 0.50, 0.96), (6.0, "E5", 1.00, 0.96, "trem"), (7.5, "D5", 0.50, 0.92),
        (8.0, "E5", 1.00, 0.98, "trem"), (9.5, "G5", 0.50, 0.98), (10.0, "A5", 1.00, 1.02, "trem"), (11.5, "G5", 0.50, 0.96),
        (12.0, "C6", 1.00, 1.04, "trem"), (13.5, "A5", 0.50, 0.96), (14.0, "G5", 1.00, 0.98, "trem"), (15.5, "E5", 0.50, 0.94),
        # Bars 52..53 (Am | Am): warm acoustic melody descent
        (16.0, "A5", 0.95, 1.00, "trem"), (17.5, "G5", 0.50, 0.96), (18.0, "E5", 0.95, 0.96), (19.5, "C5", 0.50, 0.92),
        (20.0, "E5", 0.50, 0.96), (20.5, "G5", 0.50, 0.98), (21.0, "A5", 0.95, 1.00, "slide"), (22.0, "G5", 0.50, 0.94), (22.5, "E5", 0.50, 0.92), (23.0, "C5", 0.85, 0.92),
        # Bars 54..55 (Dm | G): smiling bridge into Final Lift D2!
        (24.0, "D5", 0.50, 0.96), (24.5, "F5", 0.50, 0.98), (25.0, "A5", 0.95, 1.02, "slide"), (26.0, "G5", 0.50, 0.96), (26.5, "F5", 0.50, 0.94), (27.0, "D5", 0.85, 0.94),
        (28.0, "G5", 1.00, 1.00, "trem"), (29.5, "E5", 0.50, 0.96), (30.0, "D5", 0.50, 0.94), (30.5, "E5", 0.50, 0.96), (31.0, "G5", 0.85, 1.00),
    ]
    add_smooth_pluck(nyl, 48, sec7_d1, base_vel=94)
    add_smooth_pluck(hlg, 48, [(o, p, d, vm * 0.92, "slide" if orn == "slide" else None) for (o, p, d, vm, *rest) in sec7_d1 for orn in [rest[0] if rest else None] if o % 2.0 == 0.0], base_vel=82, allow_slide=True)

    # =========================================================================
    # SECTION 8 (Bars 56..63): D2 JOYFUL FINAL LIFT — F | F | Em | Am | Dm | Dm | G | G7
    # Resolves seamlessly straight back into Bar 0 C!
    # =========================================================================
    sec8_d2 = list(sec2_a2[:-3]) + [
        # Bar 63 (G7): buoyant melodic pickup leading directly into Bar 0's C/E5!
        (28.0, "D5", 0.95, 0.96, "trem"), (29.5, "E5", 0.50, 0.96), (30.0, "G5", 0.50, 1.00), (30.5, "E5", 0.50, 0.96), (31.0, "D5", 0.85, 0.94),
    ]
    add_smooth_pluck(nyl, 56, sec8_d2, base_vel=94)
    add_smooth_pluck(hlg, 56, sec8_d2, base_vel=82, allow_slide=True)

    # Sweet gentle Suling harmony halo on the final 4 bars (Bars 60..63) to welcome Bar 0 back!
    add_legato_suling(sfl, soc, ssh, 60, [
        (0.0, "F5", 1.45, 0.86, True, ["E5"]), (2.0, "A5", 1.45, 0.90, True, ["G5"]),
        (4.0, "F5", 1.35, 0.86, True), (6.0, "E5", 1.45, 0.86, True),
        (8.0, "G5", 1.55, 0.92, True, ["D5", "E5"]), (10.0, "E5", 1.45, 0.88, True),
        (12.0, "D5", 2.40, 0.90, True, ["E5", "D5"]),
    ], base_vel=82)

    # =========================================================================
    # 3) STEADY SMOOTH OFFBEAT UKULELE *CAK-CUK* CHOPS (Verified from other_30_54!)
    # Clean, breezy, hypnotic offbeat '&' chops at 124 BPM (0.5, 1.5, 2.5, 3.5)!
    # =========================================================================
    for bar in range(BARS):
        b0 = bar * 4.0
        cname = PROGRESSION[bar]
        vo = CHORDS[cname]["cak"]
        # Ultra-smooth ringing offbeat cak-cuk (soft velocity, wide gentle strum roll!)
        for off, vel, dn in ((0.5, 58, True), (1.5, 54, False), (2.5, 58, True), (3.5, 56, False)):
            cuk.strum(b0 + off, vo, 0.58, vel, down=dn, spread_ms=26.0)

        # Warm Nylon lower chord bed softly gluing ALL sections together!
        gvo = CHORDS[cname]["gtr"][:4]
        bed_vel = 56 if ((16 <= bar < 24) or (41 <= bar <= 44)) else 46
        nyl.strum(b0 + 0.0, gvo, 1.95, bed_vel, down=True, spread_ms=30.0)
        nyl.strum(b0 + 2.0, gvo, 1.95, bed_vel - 2, down=True, spread_ms=28.0)

    # =========================================================================
    # 4) WARM SUBTLE MARIMBA ACCENTS (Cozy wooden body glue)
    # =========================================================================
    for bar in range(BARS):
        b0 = bar * 4.0
        gvo = CHORDS[PROGRESSION[bar]]["gtr"]
        mar.note(b0 + 0.0, gvo[1], 0.65, 62)
        mar.note(b0 + 2.0, gvo[2], 0.65, 58)

    # =========================================================================
    # 8) EXACT BASS GROOVE AT 124 BPM (Verified note-for-note from bass_0_24.ogg!)
    # Pattern: Beat 1 = Root (1.45b), & of 2 = Fifth (0.45b), Beat 3 = Fifth/Root (1.45b), & of 4 = Pickup!
    # =========================================================================
    for bar in range(BARS):
        b0 = bar * 4.0
        cname = PROGRESSION[bar]
        next_cname = PROGRESSION[(bar + 1) % BARS]
        rt = CHORDS[cname]["bass"]
        f5 = CHORDS[cname]["fifth"]
        octv = CHORDS[cname]["oct"]
        next_rt = CHORDS[next_cname]["bass"]

        # Smooth passing pickup on & of 4 into next bar's root
        if next_cname == cname:
            pickup = f5 if (bar % 2 == 0) else octv
        else:
            diff = next_rt - rt
            if abs(diff) <= 3:
                pickup = rt + (1 if diff > 0 else -1)
            else:
                pickup = f5

        bas.note(b0 + 0.0, rt,     1.45, 98, jitter_ms=2.0)
        bas.note(b0 + 1.5, f5,     0.46, 84, jitter_ms=2.5)
        bas.note(b0 + 2.0, f5 if (bar % 2 == 0) else rt, 1.45, 92, jitter_ms=2.0)
        bas.note(b0 + 3.5, pickup, 0.46, 86, jitter_ms=2.5)

    # =========================================================================
    # 9) & 10) EXACT LIGHT BREEZY KENDANG + SHAKER GROOVE AT 124 BPM
    # Verified directly from isolated drums_0_24.ogg!
    # =========================================================================
    for bar in range(BARS):
        b0 = bar * 4.0
        is_turn4 = (bar % 4 == 3)
        is_turn8 = (bar % 8 == 7)

        # Warm gentle leather Kendang Low bounce (0.0, 2.5, 3.5) — light & groovy, NEVER heavy boom!
        klo.pitch_bend(b0 + 0.0, -0.5)
        klo.note(b0 + 0.0, 46, 0.34, 82, jitter_ms=2.5, swing=0.0)
        klo.pitch_bend(b0 + 0.08, 0.0)
        klo.pitch_bend(b0 + 2.5, -0.3)
        klo.note(b0 + 2.5, 48, 0.30, 80, jitter_ms=3.0, swing=0.0)
        klo.pitch_bend(b0 + 2.60, 0.5)
        klo.pitch_bend(b0 + 2.80, 0.0)
        if bar % 2 == 1:
            klo.note(b0 + 3.5, 46, 0.28, 76, jitter_ms=3.0, swing=0.0)
        if is_turn8:
            klo.note(b0 + 3.0, 48, 0.22, 82, jitter_ms=2.5, swing=0.0)
            klo.note(b0 + 3.5, 46, 0.24, 86, jitter_ms=2.5, swing=0.0)
            klo.pitch_bend(b0 + 3.75, -0.2)
            klo.note(b0 + 3.75, 49, 0.26, 92, jitter_ms=2.5, swing=0.0)
            klo.pitch_bend(b0 + 3.92, 0.6)

        # Soft round Kick on beat 1 & beat 3
        drm.note(b0 + 0.0, 36, 0.25, 68, jitter_ms=2.0, vel_jitter=3, swing=0.0)
        drm.note(b0 + 2.0, 36, 0.25, 62, jitter_ms=2.5, vel_jitter=3, swing=0.0)

        # Soft velvety Kendang TAK slaps (NO sharp clicks!) + warm conga bounce
        drm.note(b0 + 1.0,  62, 0.16, 68, jitter_ms=2.5)
        drm.note(b0 + 1.0,  37, 0.12, 34, jitter_ms=3.0)
        drm.note(b0 + 1.5,  62, 0.14, 54, jitter_ms=3.0)
        drm.note(b0 + 2.5,  64, 0.20, 66, jitter_ms=3.0)
        drm.note(b0 + 3.0,  62, 0.16, 70, jitter_ms=2.5)
        drm.note(b0 + 3.0,  37, 0.12, 36, jitter_ms=3.0)
        if is_turn4:
            drm.note(b0 + 3.5,  60, 0.16, 62, jitter_ms=3.0)
            drm.note(b0 + 3.75, 61, 0.16, 64, jitter_ms=3.0)

        # Silky breezy 8th-note Shaker + ultra-soft brush Hi-Hat
        for step in range(8):
            off = step * 0.5
            acc = (step % 2 == 0)
            drm.note(b0 + off, 70, 0.12, 50 if acc else 38, jitter_ms=3.5, vel_jitter=4, swing=0.006)
            drm.note(b0 + off, 42, 0.11, 40 if acc else 30, jitter_ms=3.0, vel_jitter=4, swing=0.005)

    return tracks


def render_one_stem(name: str, tb: TrackBuilder) -> str:
    os.makedirs(STEM_DIR, exist_ok=True)
    mid_path = os.path.join(STEM_DIR, f"{name}.mid")
    raw_wav = os.path.join(STEM_DIR, f"{name}_2pass.wav")
    out_wav = os.path.join(STEM_DIR, f"{name}.wav")

    ev_2pass = tb.repeat_for_seamless_loop(TOTAL_BEATS)
    write_smf(mid_path, [(name, ev_2pass)], bpm=BPM)

    cmd = [
        FS_EXE, "-ni", "-T", "wav", "-F", raw_wav,
        "-r", str(SR), "-g", "0.75",
        "-R", "0", "-C", "0",
        SF_PATH, mid_path,
    ]
    subprocess.run(cmd, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    sr, data = wavfile.read(raw_wav)
    assert sr == SR, f"Expected {SR}, got {sr}"
    if len(data) < 2 * LOOP_SAMPLES:
        pad = np.zeros((2 * LOOP_SAMPLES - len(data), data.shape[1]), dtype=data.dtype)
        data = np.vstack([data, pad])
    loop_seg = data[LOOP_SAMPLES : 2 * LOOP_SAMPLES]
    wavfile.write(out_wav, SR, loop_seg)
    os.remove(raw_wav)
    os.remove(mid_path)
    peak = np.max(np.abs(loop_seg.astype(np.float64) / 32768.0))
    rms = np.sqrt(np.mean((loop_seg.astype(np.float64) / 32768.0) ** 2))
    return (
        f"{name:28s} {len(loop_seg)/SR:7.3f}s  "
        f"peak={20*math.log10(max(peak, 1e-6)):+5.1f}  rms={20*math.log10(max(rms, 1e-6)):+5.1f} dBFS"
    )


def wait_for_reaper_free(timeout_s: int = 90):
    """Avoid colliding with a parallel REAPER session (e.g. suari_desa)."""
    deadline = time.time() + timeout_s
    while time.time() < deadline:
        res = subprocess.run(["tasklist", "/FI", "IMAGENAME eq reaper.exe"], capture_output=True, text=True)
        if "reaper.exe" not in res.stdout.lower():
            return
        time.sleep(2.5)


def run_reaper_mix():
    wait_for_reaper_free()
    script = os.path.join(os.path.dirname(os.path.abspath(__file__)), "reaper_build_music_desa.lua")
    done = os.path.join(RENDER_DIR, "_done_music_desa.txt")
    target_wav = os.path.join(RENDER_DIR, "music_desa.wav")
    for p in (done, target_wav):
        if os.path.exists(p):
            os.remove(p)
    print("Building & rendering multi-track REAPER project (music_desa.rpp)...")
    proc = subprocess.Popen([REAPER_EXE, "-newinst", "-nosplash", "-new", script])
    deadline = time.time() + 180
    while time.time() < deadline and proc.poll() is None and not os.path.exists(done):
        time.sleep(1.5)
    time.sleep(3)
    if proc.poll() is None:
        proc.kill()
    if not os.path.exists(done) or not os.path.exists(target_wav):
        sys.exit("REAPER did not finish rendering music_desa.wav within timeout")
    # Apply 5ms Pass-3 continuation wrap-crossfade -> mathematically 0-click exact LOOP_SAMPLES loop!
    sr, d = wavfile.read(target_wav)
    if len(d) >= LOOP_SAMPLES + 220:
        xf = 220  # 5ms raised-cosine fold
        body = d[:LOOP_SAMPLES].astype(np.float64)
        tail = d[LOOP_SAMPLES : LOOP_SAMPLES + xf].astype(np.float64)
        fade = 0.5 * (1.0 - np.cos(np.pi * np.arange(xf) / xf))[:, None]
        body[:xf] = body[:xf] * fade + tail * (1.0 - fade)
        wavfile.write(target_wav, sr, np.clip(body, -2147483648, 2147483647).astype(d.dtype))
    print("REAPER render complete (0-click wrapped):", target_wav)


def main():
    if not os.path.exists(FS_EXE):
        sys.exit(f"FluidSynth not found at {FS_EXE}")
    if not os.path.exists(SF_PATH):
        sys.exit(f"SoundFont not found at {SF_PATH}")

    print(f"Composing v4 (124 BPM, 64 bars = {LOOP_SECONDS:.3f}s) matching Demucs breakdown...")
    tracks = build_all_tracks()

    write_smf(MIDI_OUT, [(name, tb.events) for name, tb in tracks.items()], bpm=BPM)
    print(f"Wrote combined MIDI: {MIDI_OUT} ({os.path.getsize(MIDI_OUT):,} bytes)")

    print("Rendering 10 seamless-loop stereo stems via FluidSynth...")
    with ThreadPoolExecutor(max_workers=4) as ex:
        futs = [ex.submit(render_one_stem, name, tb) for name, tb in tracks.items()]
        for f in futs:
            print("  " + f.result())

    if "--reaper" in sys.argv:
        run_reaper_mix()


if __name__ == "__main__":
    main()
