"""Compose and render a 100% original, commercially clean recreation of `Suari Desa.wav`.

Musical DNA extracted from Demucs + librosa analysis of `Suari Desa.wav`:
  - Tempo: 96.58 BPM (exact match to 96.5815 BPM reference), 4/4 meter
  - Length: 24 bars = 96 beats = 59.640 s (100% seamless Pass-2 game loop)
  - Key & Scale: G Major / G Major Pentatonic (G-A-B-D-E with warm diatonic F# & C)
  - Sections & Harmonic Arc:
      * Bars  0.. 7 (A1, 0:00-19.9s): G - G - G - G | Em - Em - G - G
        (Sparkling plucked opening motif + singing Sundanese Suling main theme)
      * Bars  8..11 (A2, 19.9-29.8s): G - G - Am - Am
        (Joyful upward variation & tender lift to Am)
      * Bars 12..15 (B,  29.8-39.8s): D - D - D(break) - D7(kendang roll)
        (Warm orchestral strings swell + playful high Suling cadenza + kendang fill)
      * Bars 16..23 (A3, 39.8-59.6s): G - G - G - G | Em - Em - Am - D7
        (Full ensemble return, warm strings, lively bouncing bass, seamless turnaround)
  - SoundFont: MIT-licensed MuseScore `MS_Basic.sf3` (commercially clean)
  - Ultra-smooth legato phrasing: overlapping wind/melody lines, CC11 breath arcs,
    graceful pitch-bent slides & Sundanese ornaments, CC64 chord sustain on plucked
    strings so notes ring naturally with zero choppiness or harshness.
"""

import math
import os
import random
import re
import struct
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor

import numpy as np
from scipy.io import wavfile

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
AUDIO_DIR = os.path.join(ROOT, "assets", "audio")
STEM_DIR = os.path.join(AUDIO_DIR, "render", "suari_desa_stems")
MIDI_OUT = os.path.join(AUDIO_DIR, "src", "suari_desa_original.mid")
RENDER_DIR = os.path.join(AUDIO_DIR, "render")
OUT_DIR = os.path.join(AUDIO_DIR, "out")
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

BARS = 24
BEATS_PER_BAR = 4
TOTAL_BEATS = BARS * BEATS_PER_BAR  # 96 beats
SR = 44100
TPQ = 480
LOOP_SECONDS = 59.640  # Exact millisecond alignment with REAPER & 60s reference proportions
BPM = (TOTAL_BEATS * 60.0) / LOOP_SECONDS  # 96.57947686... BPM (matches 96.5815 BPM ref!)
LOOP_SAMPLES = int(round(LOOP_SECONDS * SR))  # 2630124 exact samples
EXACT_LOOP_SEC = LOOP_SAMPLES / SR

NOTE_MAP = {
    "C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3, "E": 4, "F": 5,
    "F#": 6, "Gb": 6, "G": 7, "G#": 8, "Ab": 8, "A": 9, "A#": 10, "Bb": 10, "B": 11,
}


def n(name: str) -> int:
    if len(name) >= 3 and name[1] in "#b":
        pc, octv = name[:2], int(name[2:])
    else:
        pc, octv = name[0], int(name[1:])
    return (octv + 1) * 12 + NOTE_MAP[pc]


# Warm, open voicings in G Major
CHORDS = {
    "G": {
        "bass": n("G2"), "fifth": n("D2"), "third": n("B2"), "hi5": n("D3"),
        "ukulele": [n("G4"), n("B4"), n("D5"), n("G5")],
        "nylon":   [n("G3"), n("B3"), n("D4"), n("G4"), n("B4")],
        "kecapi":  [n("G4"), n("A4"), n("B4"), n("D5"), n("E5"), n("G5")],
        "strings": [n("G3"), n("D4"), n("G4"), n("B4")],
    },
    "Em": {
        "bass": n("E2"), "fifth": n("B1"), "third": n("G2"), "hi5": n("B2"),
        "ukulele": [n("G4"), n("B4"), n("E5"), n("G5")],
        "nylon":   [n("E3"), n("B3"), n("E4"), n("G4"), n("B4")],
        "kecapi":  [n("E4"), n("G4"), n("A4"), n("B4"), n("D5"), n("E5")],
        "strings": [n("E3"), n("B3"), n("G4"), n("B4")],
    },
    "Am": {
        "bass": n("A1"), "fifth": n("E2"), "third": n("C2"), "hi5": n("E2"),
        "ukulele": [n("A4"), n("C5"), n("E5"), n("A5")],
        "nylon":   [n("A3"), n("C4"), n("E4"), n("A4"), n("C5")],
        "kecapi":  [n("A4"), n("B4"), n("C5"), n("E5"), n("G5"), n("A5")],
        "strings": [n("A3"), n("E4"), n("A4"), n("C5")],
    },
    "D": {
        "bass": n("D2"), "fifth": n("A1"), "third": n("F#2"), "hi5": n("A2"),
        "ukulele": [n("A4"), n("D5"), n("F#5"), n("A5")],
        "nylon":   [n("D3"), n("A3"), n("D4"), n("F#4"), n("A4")],
        "kecapi":  [n("D4"), n("E4"), n("F#4"), n("A4"), n("B4"), n("D5")],
        "strings": [n("D3"), n("A3"), n("D4"), n("F#4"), n("A4")],
    },
    "D7": {
        "bass": n("D2"), "fifth": n("A1"), "third": n("F#2"), "hi5": n("A2"),
        "ukulele": [n("A4"), n("C5"), n("D5"), n("F#5")],
        "nylon":   [n("D3"), n("A3"), n("C4"), n("F#4"), n("A4")],
        "kecapi":  [n("D4"), n("F#4"), n("A4"), n("C5"), n("D5"), n("F#5")],
        "strings": [n("D3"), n("A3"), n("C4"), n("F#4")],
    },
}

PROGRESSION = [
    # Section A1 (Bars 0..7): Opening Plucked Motif + Main Singing Suling Theme
    "G", "G", "G", "G",
    "Em", "Em", "G", "G",
    # Section A2 (Bars 8..11): Joyful Lift + Warm Modulation to Am
    "G", "G", "Am", "Am",
    # Section B  (Bars 12..15): Warm Strings Swell + Suling Cadenza Break + Kendang Roll
    "D", "D", "D", "D7",
    # Section A3 (Bars 16..23): Full Joyful Finale + Bouncing Bass + Seamless Turnaround
    "G", "G", "G", "G",
    "Em", "Em", "Am", "D7",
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
        self.cc(0.0, 11, 118, prio=-2)

    def _beat_to_tick(self, beat: float, jitter_ms: float = 0.0, swing: float = 0.0) -> int:
        b = beat
        if swing != 0.0:
            frac = b % 1.0
            if 0.40 < frac < 0.60:
                b += swing
        if jitter_ms > 0.0:
            b += self.rng.uniform(-jitter_ms, jitter_ms) / 1000.0 * (BPM / 60.0)
        return max(0, int(round(b * TPQ)))

    def cc(self, beat: float, cc_num: int, val: int, prio: int = 0):
        t = max(0, int(round(beat * TPQ)))
        v = max(0, min(127, int(round(val))))
        self.events.append((t, prio, bytes([0xB0 | self.ch, cc_num, v])))

    def pitch_bend(self, beat: float, semitones: float, bend_range: float = 2.0):
        t = max(0, int(round(beat * TPQ)))
        norm = max(-1.0, min(1.0, semitones / bend_range))
        val = int(round(8192 + norm * 8191))
        val = max(0, min(16383, val))
        lsb = val & 0x7F
        msb = (val >> 7) & 0x7F
        self.events.append((t, 1, bytes([0xE0 | self.ch, lsb, msb])))

    def note(
        self,
        beat: float,
        pitch: int,
        dur_beats: float,
        vel: int,
        jitter_ms: float = 3.0,
        vel_jitter: int = 3,
        swing: float = 0.0,
    ):
        t0 = self._beat_to_tick(beat, jitter_ms=jitter_ms, swing=swing)
        t1 = max(t0 + 18, int(round((beat + dur_beats) * TPQ)))
        v = max(1, min(127, int(round(vel + self.rng.uniform(-vel_jitter, vel_jitter)))))
        self.events.append((t0, 5, bytes([0x90 | self.ch, pitch, v])))
        self.events.append((t1, 2, bytes([0x80 | self.ch, pitch, 0])))

    def sustain_pedal(self, start_beat: float, end_beat: float):
        # Smooth chord sustain: brief lift right before chord change so harmonies never muddy
        self.cc(start_beat + 0.03, 64, 127, prio=3)
        self.cc(max(start_beat + 0.08, end_beat - 0.06), 64, 0, prio=1)

    def strum(
        self,
        beat: float,
        pitches: list[int],
        dur_beats: float,
        vel: int,
        spread_beats: float = 0.045,
        up: bool = False,
        jitter_ms: float = 3.0,
    ):
        ordered = list(reversed(pitches)) if up else list(pitches)
        for i, p in enumerate(ordered):
            off = i * (spread_beats / max(1, len(ordered) - 1))
            v = vel - (3 * i if up else 2 * (len(ordered) - 1 - i))
            self.note(beat + off, p, max(0.18, dur_beats - off), max(24, v), jitter_ms=jitter_ms, vel_jitter=3)

    def repeat_for_seamless_loop(self, total_beats: float) -> list[tuple[int, int, bytes]]:
        loop_ticks = int(round(total_beats * TPQ))
        out: list[tuple[int, int, bytes]] = []
        # Keep setup events (tick == 0 and prio < 0) once at tick 0, duplicate musical events 2x
        for tick, prio, raw in self.events:
            out.append((tick, prio, raw))
            if not (tick == 0 and prio < 0):
                out.append((tick + loop_ticks, prio, raw))
        return out


def add_suling_phrase(
    fl: TrackBuilder,
    oc: TrackBuilder,
    sh: TrackBuilder,
    notes_spec: list[tuple[float, str, float, int, dict]],
    breath_gain: float = 0.55,
):
    """Add an ultra-smooth legato Sundanese Suling phrase across Flute + Ocarina + Bamboo Breath.

    Each tuple in notes_spec:
      (beat, note_name, dur_beats, vel, opts)
    opts keys:
      - slide_from: semitones below/above to glide from (e.g. -2.0)
      - grace: optional note name for soft Sundanese ornament right before main note
      - mordent: optional upper neighbor note name for quick gentle turn
      - vibrato: float 0..1 vibrato depth on held notes
      - breath: float 0..1 shakuhachi breath accent
      - legato_pad: extra overlap beats (default 0.07)
    """
    for idx, (beat, nname, dur, vel, opts) in enumerate(notes_spec):
        pitch = n(nname)
        legato_pad = opts.get("legato_pad", 0.07)
        # Check if next note is immediate/connected; if phrase end, taper gently
        next_gap = 99.0
        if idx + 1 < len(notes_spec):
            next_gap = notes_spec[idx + 1][0] - (beat + dur)
        actual_dur = dur + (legato_pad if next_gap <= 0.12 else 0.04)

        # Optional soft Sundanese grace note (cengkok)
        grace = opts.get("grace")
        if grace is not None:
            gp = n(grace)
            fl.note(max(0.0, beat - 0.11), gp, 0.13, max(38, vel - 16), jitter_ms=1.5, vel_jitter=2)
            oc.note(max(0.0, beat - 0.11), gp, 0.13, max(34, vel - 20), jitter_ms=1.5, vel_jitter=2)

        # Smooth pitch-bend entry slide (characteristic Sundanese suling scooping)
        slide_from = opts.get("slide_from", 0.0)
        if slide_from != 0.0:
            steps = 7
            slide_dur = min(0.18, dur * 0.28)
            for s in range(steps + 1):
                frac = s / steps
                # Smooth ease-out curve
                eased = 1.0 - (1.0 - frac) ** 2.2
                semi = slide_from * (1.0 - eased)
                fl.pitch_bend(beat + frac * slide_dur, semi)
                oc.pitch_bend(beat + frac * slide_dur, semi)
        else:
            fl.pitch_bend(beat, 0.0)
            oc.pitch_bend(beat, 0.0)

        # Gentle CC11 breath envelope (soft warm onset -> bloom -> gentle taper)
        peak_cc = min(124, int(92 + (vel - 60) * 0.6))
        start_cc = max(62, peak_cc - 28)
        end_cc = max(64, peak_cc - 26) if next_gap > 0.25 else max(80, peak_cc - 12)
        env_steps = max(4, int(round(dur * 6)))
        for s in range(env_steps + 1):
            frac = s / env_steps
            if frac < 0.25:
                val = start_cc + (peak_cc - start_cc) * (frac / 0.25)
            elif frac < 0.72:
                val = peak_cc
            else:
                val = peak_cc - (peak_cc - end_cc) * ((frac - 0.72) / 0.28)
            fl.cc(beat + frac * dur, 11, int(val))
            oc.cc(beat + frac * dur, 11, int(val * 0.96))

        # Subtle warm vibrato (CC1) on held notes >= 0.9 beats
        vib = opts.get("vibrato", 0.45 if dur >= 1.0 else 0.0)
        if vib > 0.0 and dur >= 0.75:
            fl.cc(beat, 1, 0)
            oc.cc(beat, 1, 0)
            fl.cc(beat + dur * 0.30, 1, int(vib * 48))
            oc.cc(beat + dur * 0.30, 1, int(vib * 36))
            fl.cc(beat + dur * 0.72, 1, int(vib * 66))
            oc.cc(beat + dur * 0.72, 1, int(vib * 48))
            fl.cc(beat + dur, 1, 0)
            oc.cc(beat + dur, 1, 0)
        else:
            fl.cc(beat, 1, 0)
            oc.cc(beat, 1, 0)

        # Optional quick upper-neighbor turn (mordent) mid-note
        mordent = opts.get("mordent")
        if mordent is not None and dur >= 0.75:
            mp = n(mordent)
            t_m = beat + 0.22
            fl.note(beat, pitch, 0.25, vel, jitter_ms=1.5, vel_jitter=2)
            fl.note(t_m, mp, 0.13, max(44, vel - 10), jitter_ms=1.0, vel_jitter=2)
            fl.note(t_m + 0.11, pitch, max(0.25, actual_dur - 0.33), vel - 3, jitter_ms=1.5, vel_jitter=2)
            oc.note(beat, pitch, 0.25, max(40, vel - 8), jitter_ms=1.5, vel_jitter=2)
            oc.note(t_m, mp, 0.13, max(38, vel - 16), jitter_ms=1.0, vel_jitter=2)
            oc.note(t_m + 0.11, pitch, max(0.25, actual_dur - 0.33), max(40, vel - 10), jitter_ms=1.5, vel_jitter=2)
        else:
            fl.note(beat, pitch, actual_dur, vel, jitter_ms=2.0, vel_jitter=2)
            oc.note(beat, pitch, actual_dur, max(40, vel - 7), jitter_ms=2.0, vel_jitter=2)

        # Airy Sundanese bamboo breath (Shakuhachi) on phrase peaks & longer notes
        b_amt = opts.get("breath", breath_gain if dur >= 0.75 else 0.0)
        if b_amt > 0.0:
            sh_vel = max(26, min(92, int(vel * b_amt)))
            sh.cc(beat, 11, 78)
            sh.cc(beat + dur * 0.35, 11, 108)
            sh.cc(beat + dur, 11, 68)
            sh.note(beat, pitch, actual_dur, sh_vel, jitter_ms=2.5, vel_jitter=2)


def build_all_tracks() -> dict[str, TrackBuilder]:
    # 10 isolated stems tailored to `Suari Desa.wav`
    fl = TrackBuilder("01_Suling_Flute_Lead",    ch := 0, 0,  73, pan=64, vol=116, seed=101)
    oc = TrackBuilder("02_Suling_Ocarina_Warm",  1,       0,  79, pan=62, vol=110, seed=102)
    sh = TrackBuilder("03_Suling_Bamboo_Breath", 2,       0,  77, pan=68, vol=104, seed=103)
    uk = TrackBuilder("04_Ukulele_CakCuk",       3,       8,  24, pan=82, vol=112, seed=104)
    kc = TrackBuilder("05_Kecapi_Harp_Pluck",    4,       0,  46, pan=46, vol=112, seed=105)
    ny = TrackBuilder("06_Nylon_Guitar_Warm",    5,       0,  24, pan=50, vol=110, seed=106)
    st = TrackBuilder("07_Strings_Warm_Swell",   6,       0,  49, pan=64, vol=108, seed=107)
    bs = TrackBuilder("08_Bass_Warm_Acoustic",   7,       0,  33, pan=64, vol=118, seed=108)
    kl = TrackBuilder("09_Kendang_Low_Dung",     8,       0, 117, pan=60, vol=118, seed=109)
    pk = TrackBuilder("10_Perc_Tak_Shaker",      9,       0,   0, pan=72, vol=112, seed=110)

    tracks = {
        "01_Suling_Flute_Lead": fl,
        "02_Suling_Ocarina_Warm": oc,
        "03_Suling_Bamboo_Breath": sh,
        "04_Ukulele_CakCuk": uk,
        "05_Kecapi_Harp_Pluck": kc,
        "06_Nylon_Guitar_Warm": ny,
        "07_Strings_Warm_Swell": st,
        "08_Bass_Warm_Acoustic": bs,
        "09_Kendang_Low_Dung": kl,
        "10_Perc_Tak_Shaker": pk,
    }

    # =========================================================================
    # 1-3) HERO SUNDANESE SULING (100% Original Melodies in G Major Pentatonic)
    # Golden midrange G4-B5 (peaks up to D6 in Bridge cadenza & A3 finale)
    # =========================================================================
    suling_phrases = [
        # --- Section A1 (Bars 1..7): Warm, Serene, Smiling Village Theme ---
        # Phrase 1 (Pickup Bar 0.875 -> Bars 1..2 over G):
        [
            (3.50,  "G4", 0.50, 72, {"slide_from": -1.0}),
            (4.00,  "B4", 1.25, 86, {"slide_from": -1.5, "vibrato": 0.45, "breath": 0.60}),
            (5.25,  "D5", 0.75, 88, {"grace": "B4"}),
            (6.00,  "E5", 1.00, 92, {"mordent": "G5", "vibrato": 0.55, "breath": 0.65}),
            (7.00,  "D5", 0.50, 82, {}),
            (7.50,  "B4", 0.50, 80, {}),
            (8.00,  "A4", 0.75, 82, {"grace": "B4"}),
            (8.75,  "G4", 0.75, 78, {}),
            (9.50,  "A4", 0.50, 80, {}),
            (10.00, "B4", 1.65, 86, {"slide_from": -1.0, "vibrato": 0.65, "breath": 0.60}),
        ],
        # Phrase 2 (Bars 3..5 over G -> Em -> Em): Gentle lift into warm Em tenderness
        [
            (12.50, "B4", 0.50, 78, {}),
            (13.00, "D5", 0.75, 86, {"slide_from": -1.0}),
            (13.75, "E5", 0.75, 90, {"grace": "D5"}),
            (14.50, "G5", 1.00, 94, {"vibrato": 0.55, "breath": 0.70}),
            (15.50, "E5", 0.50, 86, {}),
            (16.00, "D5", 1.25, 90, {"mordent": "E5", "vibrato": 0.50, "breath": 0.65}),
            (17.25, "B4", 0.75, 82, {}),
            (18.00, "G4", 1.00, 78, {"slide_from": 1.0}),
            (19.00, "A4", 0.50, 80, {}),
            (19.50, "B4", 0.50, 84, {}),
            (20.00, "E5", 1.50, 90, {"slide_from": -2.0, "vibrato": 0.65, "breath": 0.68}),
            (21.50, "D5", 0.50, 82, {}),
            (22.00, "B4", 1.55, 84, {"vibrato": 0.55, "breath": 0.55}),
        ],
        # Phrase 3 (Bars 6..7 over G -> G): Peaceful sunlit cadence & breathing room
        [
            (24.00, "D5", 1.00, 86, {"slide_from": -1.5, "vibrato": 0.45}),
            (25.00, "B4", 0.50, 80, {}),
            (25.50, "A4", 0.50, 78, {}),
            (26.00, "G4", 1.75, 82, {"vibrato": 0.60, "breath": 0.58}),
            # Gentle echo pickup at end of Bar 7
            (30.50, "A4", 0.50, 76, {}),
            (31.00, "B4", 0.50, 80, {}),
            (31.50, "D5", 0.50, 84, {}),
        ],

        # --- Section A2 (Bars 8..11): Brighter Rise -> Lush Am Emotional Lift ---
        # Phrase 4 (Bars 8..9 over G -> G):
        [
            (32.00, "E5", 1.25, 92, {"slide_from": -1.5, "vibrato": 0.55, "breath": 0.68}),
            (33.25, "G5", 0.75, 94, {"grace": "E5"}),
            (34.00, "A5", 1.00, 96, {"mordent": "B5", "vibrato": 0.60, "breath": 0.74}),
            (35.00, "G5", 0.50, 88, {}),
            (35.50, "E5", 0.50, 86, {}),
            (36.00, "D5", 1.00, 88, {"vibrato": 0.45}),
            (37.00, "B4", 0.50, 82, {}),
            (37.50, "D5", 0.50, 84, {}),
            (38.00, "E5", 1.50, 88, {"vibrato": 0.60, "breath": 0.60}),
        ],
        # Phrase 5 (Bars 10..11 over Am -> Am): Tender emotional rise
        [
            (40.00, "E5", 1.00, 90, {"slide_from": -1.5, "vibrato": 0.50}),
            (41.00, "G5", 0.50, 92, {}),
            (41.50, "A5", 0.50, 95, {}),
            (42.00, "G5", 1.25, 92, {"mordent": "A5", "vibrato": 0.60, "breath": 0.70}),
            (43.25, "E5", 0.75, 86, {}),
            (44.00, "C5", 1.00, 84, {"slide_from": -1.0, "vibrato": 0.45}),
            (45.00, "D5", 0.50, 86, {}),
            (45.50, "E5", 0.50, 88, {}),
            (46.00, "G5", 1.50, 92, {"vibrato": 0.60, "breath": 0.68}),
        ],

        # --- Section B (Bars 12..15): Warm Strings Swell + Sparkling Suling Cadenza! ---
        # Phrase 6 (Bars 12..13 over D -> D): Singing cinema melody over swelling strings
        [
            (48.00, "F#5", 1.25, 92, {"slide_from": -2.0, "vibrato": 0.60, "breath": 0.70}),
            (49.25, "A5",  0.75, 96, {"grace": "F#5"}),
            (50.00, "G5",  0.75, 90, {}),
            (50.75, "F#5", 0.75, 88, {}),
            (51.50, "D5",  0.50, 84, {}),
            (52.00, "A5",  1.50, 96, {"slide_from": -2.0, "mordent": "B5", "vibrato": 0.68, "breath": 0.75}),
            (53.50, "F#5", 0.50, 88, {}),
            (54.00, "E5",  0.75, 86, {}),
            (54.75, "D5",  1.00, 84, {"vibrato": 0.45}),
        ],
        # Phrase 7 (Bars 14..15 over D(break) -> D7(kendang roll)):
        # Playful, cascading Sundanese bamboo flute solo cadenza (signature Suari Desa moment!)
        [
            (56.00, "D5",  0.50, 86, {"slide_from": -1.0}),
            (56.50, "E5",  0.50, 88, {}),
            (57.00, "F#5", 0.50, 92, {}),
            (57.50, "A5",  0.50, 94, {}),
            # Beat 3 of Bar 14: band breaks -> sparkling high flute dance!
            (58.00, "B5",  0.50, 96, {"grace": "A5", "breath": 0.78}),
            (58.50, "D6",  0.75, 98, {"vibrato": 0.55, "breath": 0.82}),
            (59.25, "B5",  0.25, 90, {}),
            (59.50, "A5",  0.50, 92, {}),
            # Bar 15: Cascading ornament & upward pickup over rolling kendang!
            (60.00, "G5",  0.50, 90, {"grace": "A5"}),
            (60.50, "E5",  0.50, 88, {}),
            (61.00, "G5",  0.50, 92, {}),
            (61.50, "A5",  0.50, 95, {}),
            (62.00, "B5",  0.75, 98, {"mordent": "D6", "breath": 0.80}),
            (62.75, "A5",  0.25, 90, {}),
            (63.00, "G5",  0.50, 92, {}),
            (63.50, "A5",  0.50, 96, {"slide_from": -1.0}),
        ],

        # --- Section A3 (Bars 16..23): Joyful Full Ensemble Return & Seamless Turnaround ---
        # Phrase 8 (Bars 16..19 over G -> G -> G -> G): Soaring joyful village chorus!
        [
            (64.00, "B5",  1.25, 98, {"slide_from": -2.0, "vibrato": 0.65, "breath": 0.78}),
            (65.25, "A5",  0.75, 92, {}),
            (66.00, "G5",  1.00, 94, {"mordent": "A5", "vibrato": 0.55, "breath": 0.72}),
            (67.00, "E5",  0.50, 88, {}),
            (67.50, "D5",  0.50, 86, {}),
            (68.00, "E5",  0.75, 90, {"grace": "D5"}),
            (68.75, "G5",  0.75, 94, {}),
            (69.50, "A5",  0.50, 94, {}),
            (70.00, "G5",  1.50, 94, {"vibrato": 0.65, "breath": 0.70}),
            (72.00, "G5",  0.75, 92, {"slide_from": -1.5}),
            (72.75, "A5",  0.75, 96, {}),
            (73.50, "B5",  0.50, 98, {}),
            (74.00, "A5",  1.00, 95, {"mordent": "B5", "vibrato": 0.55, "breath": 0.74}),
            (75.00, "G5",  0.50, 90, {}),
            (75.50, "E5",  0.50, 88, {}),
            (76.00, "D5",  1.25, 90, {"vibrato": 0.55}),
            (77.25, "E5",  0.75, 88, {}),
            (78.00, "D5",  0.75, 86, {}),
            (78.75, "B4",  0.85, 84, {"vibrato": 0.45}),
        ],
        # Phrase 9 (Bars 20..23 over Em -> Em -> Am -> D7): Warm heartfelt wind-down to Bar 0 G!
        [
            (80.00, "E5",  1.25, 90, {"slide_from": -2.0, "vibrato": 0.60, "breath": 0.68}),
            (81.25, "G5",  0.75, 92, {"grace": "E5"}),
            (82.00, "E5",  1.00, 88, {"vibrato": 0.50}),
            (83.00, "D5",  0.50, 84, {}),
            (83.50, "B4",  0.50, 82, {}),
            (84.00, "A4",  0.75, 82, {}),
            (84.75, "B4",  0.75, 84, {}),
            (85.50, "D5",  0.50, 86, {}),
            (86.00, "B4",  1.50, 86, {"vibrato": 0.58, "breath": 0.58}),
            # Bars 22..23 (Am -> D7): Silky gentle turnaround landing cleanly on Bar 0 G
            (88.00, "C5",  1.00, 84, {"slide_from": -1.0, "vibrato": 0.45}),
            (89.00, "B4",  0.50, 82, {}),
            (89.50, "A4",  0.50, 80, {}),
            (90.00, "G4",  0.75, 78, {}),
            (90.75, "A4",  0.75, 80, {}),
            (91.50, "B4",  0.50, 82, {}),
            (92.00, "A4",  1.25, 82, {"vibrato": 0.50, "breath": 0.55}),
            (93.25, "B4",  0.50, 80, {}),
            (93.75, "D5",  0.75, 82, {"grace": "B4"}),
            (94.50, "B4",  0.50, 78, {}),
            (95.00, "A4",  0.75, 76, {"legato_pad": 0.05}),
        ],
    ]
    for phrase in suling_phrases:
        add_suling_phrase(fl, oc, sh, phrase)

    # =========================================================================
    # 4) UKULELE CAK-CUK (Authentic Joyful Indonesian Syncopated Strum/Pluck)
    # Soft ringing chords + CC64 sustain per bar -> smooth & bouncy, NEVER harsh
    # =========================================================================
    for bar in range(BARS):
        b0 = bar * 4.0
        cname = PROGRESSION[bar]
        ch = CHORDS[cname]
        u = ch["ukulele"]
        uk.sustain_pedal(b0, b0 + 4.0)

        # Bar 0: Iconic Suari Desa sparkling solo-featured G-major plucked opening motif!
        if bar == 0:
            uk.strum(b0 + 0.00, u, 0.80, 92, spread_beats=0.055)
            uk.note(b0 + 0.50, n("D5"), 0.55, 82, jitter_ms=2.5)
            uk.note(b0 + 0.75, n("E5"), 0.55, 86, jitter_ms=2.5)
            uk.strum(b0 + 1.00, u, 0.78, 88, spread_beats=0.045, up=True)
            uk.note(b0 + 1.50, n("G5"), 0.72, 92, jitter_ms=2.0)
            uk.note(b0 + 2.00, n("E5"), 0.55, 84, jitter_ms=2.5)
            uk.note(b0 + 2.25, n("D5"), 0.55, 82, jitter_ms=2.5)
            uk.strum(b0 + 2.50, u, 0.85, 88, spread_beats=0.050)
            uk.note(b0 + 3.00, n("B4"), 0.55, 80, jitter_ms=2.5)
            uk.strum(b0 + 3.50, u[1:], 0.58, 82, spread_beats=0.040, up=True)
            continue

        # Bar 14..15 (Cadenza Break): soft sparse shimmering chord on beat 1 of Bar 14,
        # gentle pickup strum on Bar 15.5 into A3!
        if bar == 14:
            uk.strum(b0 + 0.00, u, 1.50, 78, spread_beats=0.060)
            uk.strum(b0 + 1.50, u[1:], 0.85, 68, spread_beats=0.040, up=True)
            continue
        if bar == 15:
            uk.strum(b0 + 2.00, u, 0.80, 74, spread_beats=0.045)
            uk.strum(b0 + 3.00, u, 0.65, 80, spread_beats=0.040)
            uk.strum(b0 + 3.50, u, 0.55, 86, spread_beats=0.040, up=True)
            continue

        # Main Keroncong / Pop-Sunda bouncy Cak-Cuk groove (matches Demucs `other`/`guitar`!)
        # Vel slightly fuller in A3 (bars 16..21)
        base_v = 86 if 16 <= bar <= 21 else 80
        uk.strum(b0 + 0.00, u[:3], 0.65, base_v,      spread_beats=0.045, up=False)
        uk.strum(b0 + 0.50, u[1:], 0.55, base_v - 8,  spread_beats=0.035, up=True)
        uk.strum(b0 + 1.00, u,     0.70, base_v + 5,  spread_beats=0.048, up=False)
        uk.strum(b0 + 1.75, u[1:], 0.55, base_v - 4,  spread_beats=0.035, up=True)
        uk.strum(b0 + 2.50, u,     0.75, base_v + 4,  spread_beats=0.046, up=False)
        uk.strum(b0 + 3.00, u[:3], 0.55, base_v - 6,  spread_beats=0.038, up=False)
        uk.strum(b0 + 3.50, u[1:], 0.60, base_v,      spread_beats=0.036, up=True)

    # =========================================================================
    # 5) KECAPI / HARP SPARKLE (Sundanese Plucked Counter-Arpeggios & Fills)
    # =========================================================================
    for bar in range(BARS):
        b0 = bar * 4.0
        cname = PROGRESSION[bar]
        knotes = CHORDS[cname]["kecapi"]
        kc.sustain_pedal(b0, b0 + 4.0)

        if bar == 0:
            # Sparkling Sundanese Kecapi opening arpeggio complementing Ukulele!
            seq = [(0.00, 0), (0.25, 2), (0.50, 3), (0.75, 4), (1.00, 5), (1.50, 3), (2.00, 4), (2.50, 2), (3.00, 3)]
            for off, idx in seq:
                kc.note(b0 + off, knotes[idx], 1.15, 74 if off in (0.0, 1.0) else 66, jitter_ms=3.0)
        elif bar in (2, 6, 7, 11, 17, 19, 23):
            # Gentle cascading kecapi answer fills at breathing points!
            fill = [(2.00, 5), (2.25, 4), (2.50, 3), (2.75, 2), (3.00, 3), (3.50, 4)]
            for off, idx in fill:
                kc.note(b0 + off, knotes[idx], 1.05, 64, jitter_ms=3.5)
        elif bar == 14:
            # Delicate shimmering harp sweep launching the cadenza break
            for i, p in enumerate(knotes):
                kc.note(b0 + 0.0 + i * 0.08, p, 1.80, 62 + i * 2, jitter_ms=2.0)
        elif bar == 15:
            # Rest during cadenza, soft rising chime on beat 3.5 into Bar 16
            for i, idx in enumerate([0, 2, 3, 5]):
                kc.note(b0 + 3.25 + i * 0.16, knotes[idx], 0.90, 62 + i * 3, jitter_ms=2.0)
        else:
            # Subtle warm broken-chord sparkle on beat 1 & 2.5
            kc.note(b0 + 0.00, knotes[0], 1.25, 58, jitter_ms=3.0)
            kc.note(b0 + 0.50, knotes[3], 1.10, 54, jitter_ms=3.5)
            kc.note(b0 + 2.50, knotes[2], 1.15, 56, jitter_ms=3.5)
            kc.note(b0 + 3.00, knotes[4], 1.05, 54, jitter_ms=3.5)

    # =========================================================================
    # 6) WARM NYLON GUITAR BED (Lush Mid-Body 300-1000 Hz Glue, Ringing Legato)
    # =========================================================================
    for bar in range(BARS):
        b0 = bar * 4.0
        cname = PROGRESSION[bar]
        g = CHORDS[cname]["nylon"]
        ny.sustain_pedal(b0, b0 + 4.0)

        if bar == 14:
            ny.strum(b0 + 0.0, g, 2.2, 68, spread_beats=0.07)
            continue
        if bar == 15:
            ny.strum(b0 + 3.0, g, 1.05, 68, spread_beats=0.06)
            continue

        # Smooth flowing acoustic fingerpicking (thumb + warm mid triad arpeggio)
        pat = [
            (0.00, g[0], 1.80, 72),
            (0.50, g[2], 1.30, 62),
            (1.00, g[3], 1.25, 66),
            (1.50, g[1], 1.15, 60),
            (2.00, g[4], 1.25, 66),
            (2.50, g[2], 1.15, 62),
            (3.00, g[3], 1.00, 64),
            (3.50, g[1], 0.65, 58),
        ]
        for off, pitch, dur, vel in pat:
            ny.note(b0 + off, pitch, dur, vel, jitter_ms=3.0, vel_jitter=3)

    # =========================================================================
    # 7) WARM ORCHESTRAL STRINGS SWELL (Bridge Bars 12-14 & A3 Finale 16-21)
    # Velvety Slow Strings with silky CC11 swells matching Suari Desa's heart!
    # =========================================================================
    def add_string_bar(bar: int, cc_start: int, cc_mid: int, cc_end: int, dur_beats: float = 4.05, vel: int = 72):
        b0 = bar * 4.0
        voicing = CHORDS[PROGRESSION[bar]]["strings"]
        steps = 12
        for s in range(steps + 1):
            frac = s / steps
            if frac <= 0.5:
                v = cc_start + (cc_mid - cc_start) * (frac * 2.0)
            else:
                v = cc_mid + (cc_end - cc_mid) * ((frac - 0.5) * 2.0)
            st.cc(b0 + frac * min(4.0, dur_beats), 11, int(v))
        for i, p in enumerate(voicing):
            st.note(b0, p, dur_beats, vel - (2 if i == 0 else 0), jitter_ms=2.0, vel_jitter=2)

    # Bridge swell (Bars 12..14 beat 2.5)
    add_string_bar(12, 34, 86, 102, dur_beats=4.08, vel=76)
    add_string_bar(13, 102, 114, 106, dur_beats=4.08, vel=80)
    add_string_bar(14, 104, 82, 24, dur_beats=2.40, vel=74)  # Smooth fade out for cadenza break!

    # A3 Finale lush support (Bars 16..21 -> gentle fade out in Bar 21)
    add_string_bar(16, 48, 96, 104, dur_beats=4.08, vel=78)
    add_string_bar(17, 102, 108, 102, dur_beats=4.08, vel=78)
    add_string_bar(18, 102, 112, 104, dur_beats=4.08, vel=80)
    add_string_bar(19, 104, 98, 92, dur_beats=4.08, vel=76)
    add_string_bar(20, 92, 98, 86, dur_beats=4.08, vel=74)
    add_string_bar(21, 86, 62, 20, dur_beats=3.80, vel=68)

    # =========================================================================
    # 8) WARM ROUND ACOUSTIC/FINGERED BASS (Exact Suari Desa Root-Fifth Bounce!)
    # A1/A2/B: Root on 1, subtle syncopation on 2.5, strong Fifth pickup on 4
    # A3 (Bars 16..21): Lively walking/bouncing bass (G - B - D) from Demucs!
    # =========================================================================
    for bar in range(BARS):
        b0 = bar * 4.0
        cname = PROGRESSION[bar]
        next_cname = PROGRESSION[(bar + 1) % BARS]
        ch = CHORDS[cname]
        root = ch["bass"]
        fifth = ch["fifth"]
        third = ch["third"]
        hi5 = ch["hi5"]

        # Pickup note on Beat 4 leads naturally into next bar's root!
        pickup = CHORDS[next_cname]["fifth"]
        if cname == "G" and next_cname == "Am":
            pickup = n("D2")  # Matches Demucs Beat 31-32 G -> F# -> D -> A!
        elif cname == "Em" and next_cname == "G":
            pickup = n("D2")
        elif cname == "D7" and next_cname == "G":
            pickup = n("D2")

        # Bridge Cadenza Break (Bars 14..15): bass rests after Beat 2 of Bar 14,
        # returns with a warm pickup on Bar 15 beat 3.5 -> Beat 1 of Bar 16!
        if bar == 14:
            bs.note(b0 + 0.0, root, 1.85, 92, jitter_ms=2.0)
            continue
        if bar == 15:
            bs.note(b0 + 3.0, n("A1"), 0.50, 78, jitter_ms=2.0)
            bs.note(b0 + 3.5, n("D2"), 0.52, 88, jitter_ms=2.0)
            continue

        # A3 Lively Walking/Bouncing Bass (Bars 16..21, matching bass_30_60.ogg!)
        if 16 <= bar <= 21:
            if bar in (16, 18):
                bs.note(b0 + 0.0, root,  0.95, 96, jitter_ms=2.0)
                bs.note(b0 + 1.0, root,  0.90, 82, jitter_ms=2.5)
                bs.note(b0 + 2.0, fifth, 0.95, 88, jitter_ms=2.0)
                bs.note(b0 + 3.0, fifth, 0.95, 92, jitter_ms=2.0)
            elif bar in (17, 19):
                bs.note(b0 + 0.0, root,  0.95, 96, jitter_ms=2.0)
                bs.note(b0 + 1.0, n("A2") if bar == 17 else third, 0.90, 84, jitter_ms=2.5)
                bs.note(b0 + 2.0, third if bar == 17 else hi5,     0.90, 86, jitter_ms=2.0)
                bs.note(b0 + 3.0, pickup, 0.95, 92, jitter_ms=2.0)
            else:  # Em bars 20..21
                bs.note(b0 + 0.0, root,  1.40, 94, jitter_ms=2.0)
                bs.note(b0 + 1.5, hi5,   0.50, 78, jitter_ms=2.5)
                bs.note(b0 + 2.0, hi5,   0.95, 84, jitter_ms=2.0)
                bs.note(b0 + 3.0, pickup, 0.95, 90, jitter_ms=2.0)
            continue

        # Signature A1 / A2 / B / Turnaround Bass Pattern:
        # [Beat 1: Warm sustained Root] ... [Beat 2.5: Gentle bounce] ... [Beat 4: Strong Fifth Pickup]
        bs.note(b0 + 0.00, root, 1.85, 94, jitter_ms=2.0)
        if bar == 9:
            # Exact Demucs walkdown G -> F# -> D into Am!
            bs.note(b0 + 2.00, n("F#2"), 0.92, 82, jitter_ms=2.5)
            bs.note(b0 + 3.00, n("D2"),  0.95, 92, jitter_ms=2.0)
        else:
            bs.note(b0 + 2.50, root,   0.46, 68, jitter_ms=3.0)
            bs.note(b0 + 3.00, pickup, 0.95, 92, jitter_ms=2.0)

    # =========================================================================
    # 9) WARM LEATHER PITCH-BENT INDONESIAN KENDANG ("DUNG ... du-DUNG ... DUNG")
    # Exact 16th-note profile from Demucs `drums_low(<250Hz)`:
    #   Beat 1 (0.0), Beat 2.5 (1.5), Beat 3 (2.0), Beat 3.5 (2.5), Beat 4 (3.0)
    # Plus authentic Kendang Roll Fill on Bar 15 beats 2..4!
    # =========================================================================
    for bar in range(BARS):
        b0 = bar * 4.0
        is_turn = bar in (7, 11, 23)

        # Bar 14: Kendang rests after beat 1.5 for Suling cadenza break!
        if bar == 14:
            kl.pitch_bend(b0 + 0.0, -0.6)
            kl.note(b0 + 0.0, 44, 0.48, 86, jitter_ms=2.0)
            kl.pitch_bend(b0 + 0.12, 0.0)
            continue

        # Bar 15: Iconic Suari Desa KENDANG ROLL BUILD-UP (beats 1.5 .. 3.95)!
        if bar == 15:
            roll = [
                (1.50, 46, 0.22, 70, -0.3,  0.2),
                (1.75, 44, 0.22, 74, -0.4,  0.0),
                (2.00, 46, 0.22, 80, -0.3,  0.3),
                (2.25, 44, 0.22, 82, -0.5,  0.1),
                (2.50, 47, 0.22, 86, -0.2,  0.4),
                (2.75, 44, 0.22, 88, -0.5,  0.0),
                (3.00, 46, 0.24, 92, -0.2,  0.5),
                (3.25, 47, 0.24, 96, -0.1,  0.6),
                (3.50, 44, 0.26, 98, -0.5,  0.2),
                (3.75, 48, 0.28, 102, 0.0,  0.8),
            ]
            for off, pitch, dur, vel, b_start, b_end in roll:
                kl.pitch_bend(b0 + off, b_start)
                kl.note(b0 + off, pitch, dur, vel, jitter_ms=2.0)
                kl.pitch_bend(b0 + off + 0.10, b_end)
            kl.pitch_bend(b0 + 3.98, 0.0)
            continue

        # Steady warm Indonesian Kendang groove (softer on Bar 0 opening so plucked riff shines)
        k_scale = 0.85 if bar == 0 else (1.05 if 16 <= bar <= 21 else 1.0)
        def kv(v: int) -> int:
            return max(30, min(110, int(round(v * k_scale))))

        # Beat 1: soft grounded DUNG
        kl.pitch_bend(b0 + 0.00, -0.6)
        kl.note(b0 + 0.00, 44, 0.38, kv(80), jitter_ms=2.5)
        kl.pitch_bend(b0 + 0.10, 0.0)

        # Beat 2.5 (& of 2): iconic syncopated "du-" pickup into Beat 3!
        kl.pitch_bend(b0 + 1.50, -0.4)
        kl.note(b0 + 1.50, 46, 0.34, kv(90), jitter_ms=2.5)
        kl.pitch_bend(b0 + 1.62, 0.45)

        # Beat 3: warm mid-low DUNG
        kl.pitch_bend(b0 + 2.00, -0.3)
        kl.note(b0 + 2.00, 44, 0.32, kv(78), jitter_ms=2.5)
        kl.pitch_bend(b0 + 2.10, 0.0)

        # Beat 3.5 (& of 3): strong resonant DUNG!
        kl.pitch_bend(b0 + 2.50, -0.5)
        kl.note(b0 + 2.50, 45, 0.36, kv(94), jitter_ms=2.5)
        kl.pitch_bend(b0 + 2.64, 0.6)

        # Beat 4: warm bouncing DUNG leading to Beat 1!
        kl.pitch_bend(b0 + 3.00, -0.4)
        kl.note(b0 + 3.00, 46, 0.42, kv(92), jitter_ms=2.5)
        kl.pitch_bend(b0 + 3.14, 0.35)
        kl.pitch_bend(b0 + 3.35, 0.0)

        if is_turn:
            kl.pitch_bend(b0 + 3.50, -0.2)
            kl.note(b0 + 3.50, 45, 0.22, kv(84), jitter_ms=2.5)
            kl.pitch_bend(b0 + 3.75, 0.0)
            kl.note(b0 + 3.75, 47, 0.26, kv(90), jitter_ms=2.5)
            kl.pitch_bend(b0 + 3.88, 0.5)
            kl.pitch_bend(b0 + 3.98, 0.0)

    # =========================================================================
    # 10) SOFT HAND PERCUSSION "TAK", SILKY 8TH SHAKER & WARM CRASH ON BAR 16
    # Exact rhythm from Demucs `drums_mid` & `drums_hi`
    # =========================================================================
    for bar in range(BARS):
        b0 = bar * 4.0
        is_turn = bar in (7, 11, 23)

        # Warm soft crash cymbal landing right on Bar 16 Beat 1 (A3 Joyful Return!)
        if bar == 16:
            pk.note(b0 + 0.00, 49, 2.50, 66, jitter_ms=1.0, vel_jitter=1)

        # Bar 14: Gentle drop-out at beat 1.5 for Suling solo cadenza
        if bar == 14:
            pk.note(b0 + 0.00, 36, 0.22, 62, jitter_ms=2.0)
            pk.note(b0 + 0.00, 70, 0.12, 54, jitter_ms=2.5)
            pk.note(b0 + 0.50, 70, 0.12, 40, jitter_ms=3.0)
            pk.note(b0 + 1.00, 62, 0.16, 66, jitter_ms=2.5)
            pk.note(b0 + 1.00, 70, 0.12, 46, jitter_ms=3.0)
            continue

        # Bar 15: Hand-slap TAK accents supporting the Kendang Roll Fill!
        if bar == 15:
            pk.note(b0 + 1.50, 62, 0.14, 62, jitter_ms=2.5)
            pk.note(b0 + 2.00, 62, 0.14, 70, jitter_ms=2.5)
            pk.note(b0 + 2.50, 60, 0.14, 74, jitter_ms=2.5)
            pk.note(b0 + 3.00, 62, 0.14, 80, jitter_ms=2.5)
            pk.note(b0 + 3.25, 60, 0.14, 82, jitter_ms=2.5)
            pk.note(b0 + 3.50, 62, 0.14, 86, jitter_ms=2.5)
            pk.note(b0 + 3.75, 60, 0.16, 90, jitter_ms=2.5)
            continue

        p_scale = 0.80 if bar == 0 else (1.06 if 16 <= bar <= 21 else 1.0)
        def pv(v: int) -> int:
            return max(24, min(105, int(round(v * p_scale))))

        # Soft round kick reinforcing low kendang beats (1, 2.5, 3.5, 4)
        pk.note(b0 + 0.00, 36, 0.22, pv(64), jitter_ms=2.0, vel_jitter=2)
        pk.note(b0 + 1.50, 36, 0.20, pv(56), jitter_ms=2.5, vel_jitter=2)
        pk.note(b0 + 2.50, 36, 0.20, pv(60), jitter_ms=2.5, vel_jitter=2)
        pk.note(b0 + 3.00, 36, 0.22, pv(64), jitter_ms=2.0, vel_jitter=2)

        # Warm woody hand-slap "TAK" on Beats 2 and 4 (muted conga 62 + whisper side-stick 37)
        pk.note(b0 + 1.00, 62, 0.16, pv(76), jitter_ms=2.5)
        pk.note(b0 + 1.00, 37, 0.12, pv(38), jitter_ms=3.0)
        pk.note(b0 + 2.00, 63, 0.16, pv(54), jitter_ms=3.0)
        pk.note(b0 + 3.00, 62, 0.16, pv(80), jitter_ms=2.5)
        pk.note(b0 + 3.00, 37, 0.12, pv(42), jitter_ms=3.0)
        if is_turn:
            pk.note(b0 + 3.50, 60, 0.14, pv(72), jitter_ms=2.5)
            pk.note(b0 + 3.75, 62, 0.14, pv(76), jitter_ms=2.5)

        # Silky steady 8th-note shaker/cabasa + whisper-soft hi-hat (matches drums_hi profile!)
        for step in range(8):
            off = step * 0.5
            on_beat = (step % 2 == 0)
            sh_v = pv(58 if on_beat else 38)
            hh_v = pv(42 if on_beat else 28)
            pk.note(b0 + off, 70, 0.10, sh_v, jitter_ms=3.0, vel_jitter=3, swing=0.008)
            pk.note(b0 + off, 69, 0.10, max(20, sh_v - 10), jitter_ms=3.5, vel_jitter=3, swing=0.008)
            pk.note(b0 + off, 42, 0.09, hh_v, jitter_ms=3.0, vel_jitter=2, swing=0.006)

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
    # Exact Pass-2 slice [LOOP_SAMPLES .. 2*LOOP_SAMPLES] -> 100% seamless note & sustain tail wrap!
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


def wait_for_reaper_free(max_wait_sec: int = 90):
    """Wait until no other automated reaper.exe render is active so renders never collide.
    Ignores an idle user-opened GUI window (e.g., music_sawah) because we launch with -newinst.
    """
    start = time.time()
    while True:
        res = subprocess.run(
            [
                "powershell", "-NoProfile", "-Command",
                "Get-Process reaper -ErrorAction SilentlyContinue | ForEach-Object { $_.MainWindowTitle }",
            ],
            capture_output=True, text=True, check=False,
        )
        titles = [t.strip() for t in res.stdout.splitlines() if t.strip() or res.stdout.strip() != ""]
        # Check if any REAPER process looks like an active automated render (music_desa / untitled / rendering)
        busy = [t for t in titles if "music_sawah" not in t.lower()]
        if not busy:
            return
        if time.time() - start >= max_wait_sec:
            sys.exit(f"Timed out waiting {max_wait_sec}s for existing reaper.exe render to exit: {busy}")
        print(f"Another automated reaper.exe is running ({busy}); waiting 3s...")
        time.sleep(3)


def run_reaper_mix():
    script = os.path.join(os.path.dirname(os.path.abspath(__file__)), "reaper_build_suari_desa.lua")
    done = os.path.join(RENDER_DIR, "_done_suari_desa.txt")
    target_wav = os.path.join(RENDER_DIR, "suari_desa.wav")
    for p in (done, target_wav):
        if os.path.exists(p):
            os.remove(p)

    wait_for_reaper_free(max_wait_sec=90)
    print("Building & rendering multi-track REAPER project (suari_desa.rpp) via -newinst...")
    proc = subprocess.Popen([REAPER_EXE, "-newinst", "-nosplash", "-new", script])
    deadline = time.time() + 180
    while time.time() < deadline and proc.poll() is None and not os.path.exists(done):
        time.sleep(1.5)
    time.sleep(3)
    if proc.poll() is None:
        proc.kill()
    if not os.path.exists(done) or not os.path.exists(target_wav):
        sys.exit("REAPER did not finish rendering suari_desa.wav within timeout")
    print("REAPER render complete:", target_wav)


def export_final_and_measure():
    import soundfile as sf

    target_wav = os.path.join(RENDER_DIR, "suari_desa.wav")
    out_ogg = os.path.join(OUT_DIR, "suari_desa.ogg")
    seam_mp3 = os.path.join(RENDER_DIR, "sambungan_loop_suari_desa.mp3")
    os.makedirs(OUT_DIR, exist_ok=True)

    # Fold REAPER's 20ms Pass-3 continuation seamlessly into the start of Pass 2 (5ms raised-cosine
    # crossfade) and trim to exact LOOP_SAMPLES -> guaranteed 0-click sample-accurate loop seam!
    audio, sr = sf.read(target_wav, dtype="float64")
    assert sr == SR, f"Expected {SR}, got {sr}"
    if len(audio) > LOOP_SAMPLES:
        xfade = min(220, len(audio) - LOOP_SAMPLES)  # ~5.0 ms
        if xfade > 8:
            t = np.linspace(0.0, 1.0, xfade, endpoint=False)[:, None]
            w_in = 0.5 * (1.0 - np.cos(np.pi * t))
            w_out = 1.0 - w_in
            tail_cont = audio[LOOP_SAMPLES : LOOP_SAMPLES + xfade]
            audio[:xfade] = audio[:xfade] * w_in + tail_cont * w_out
        audio = audio[:LOOP_SAMPLES]
        sf.write(target_wav, audio, SR, subtype="PCM_24")

    # Measure integrated LUFS and True Peak via ffmpeg ebur128
    res = subprocess.run(
        ["ffmpeg", "-nostats", "-i", target_wav, "-filter_complex", "ebur128=peak=true", "-f", "null", "-"],
        capture_output=True, text=True, check=False,
    )
    txt = res.stderr
    lufs_m = re.findall(r"I:\s*([-\d\.]+)\s*LUFS", txt)
    tp_m = re.findall(r"Peak:\s*([-\d\.]+)\s*dBFS", txt)
    lra_m = re.findall(r"LRA:\s*([-\d\.]+)\s*LU", txt)
    lufs = float(lufs_m[-1]) if lufs_m else float("nan")
    tp = float(tp_m[-1]) if tp_m else float("nan")
    lra = float(lra_m[-1]) if lra_m else float("nan")

    # Verify exact duration & sample-level loop seam continuity
    seam_jump = float(np.max(np.abs(audio[-1] - audio[0])))
    print(f"Measured WAV: dur={len(audio)/sr:.4f}s ({len(audio)} samples), I={lufs:.2f} LUFS, LRA={lra:.2f} LU, TruePeak={tp:.2f} dBTP, seam_delta={seam_jump:.5f}")

    # Encode final game-ready OGG (libvorbis -q:a 5)
    subprocess.run(
        ["ffmpeg", "-y", "-v", "error", "-i", target_wav, "-c:a", "libvorbis", "-q:a", "5", out_ogg],
        check=True,
    )
    print(f"Encoded OGG: {out_ogg} ({os.path.getsize(out_ogg):,} bytes)")

    # Export 30.000s seam check MP3: last 15.000s + first 15.000s -> exact loop join at 0:15.000!
    dur = len(audio) / sr
    start_tail = dur - 15.0
    subprocess.run(
        [
            "ffmpeg", "-y", "-v", "error",
            "-ss", f"{start_tail:.6f}", "-i", target_wav,
            "-t", "15.000000", "-i", target_wav,
            "-filter_complex", "[0:a][1:a]concat=n=2:v=0:a=1[a]",
            "-map", "[a]", "-c:a", "libmp3lame", "-b:a", "192k", seam_mp3,
        ],
        check=True,
    )
    print(f"Exported 30s seam-check MP3 (join at 0:15.000): {seam_mp3} ({os.path.getsize(seam_mp3):,} bytes)")


def main():
    if "--reaper-only" in sys.argv:
        run_reaper_mix()
        export_final_and_measure()
        return

    if not os.path.exists(FS_EXE):
        sys.exit(f"FluidSynth not found at {FS_EXE}")
    if not os.path.exists(SF_PATH):
        sys.exit(f"SoundFont not found at {SF_PATH}")

    print(f"Composing Suari Desa original recreation: {BPM:.3f} BPM, {BARS} bars = {EXACT_LOOP_SEC:.3f}s...")
    tracks = build_all_tracks()

    write_smf(MIDI_OUT, [(name, tb.events) for name, tb in tracks.items()], bpm=BPM)
    print(f"Wrote combined MIDI: {MIDI_OUT} ({os.path.getsize(MIDI_OUT):,} bytes)")

    print("Rendering 10 seamless-loop stereo stems via FluidSynth...")
    with ThreadPoolExecutor(max_workers=4) as ex:
        futs = [ex.submit(render_one_stem, name, tb) for name, tb in tracks.items()]
        for f in futs:
            print("  " + f.result())

    if "--reaper" in sys.argv or "--all" in sys.argv:
        run_reaper_mix()
        export_final_and_measure()


if __name__ == "__main__":
    main()
