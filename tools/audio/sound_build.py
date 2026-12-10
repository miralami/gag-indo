"""Build the game's missing sound beds in REAPER from the Commons recordings in assets/audio/src.

    python tools/audio/sound_build.py            # build projects, render, encode, report
    python tools/audio/sound_build.py --encode   # only re-encode renders (after editing an .rpp
                                                 # in REAPER and rendering it by hand)

Steps: write tools/audio/recipe.lua from RECIPE below, run REAPER with reaper_build.lua (one .rpp
per sound in assets/audio/reaper/, WAV renders in assets/audio/render/), then encode each WAV to
OGG in assets/audio/out/ and print loudness and peak. Upload with tools/icon_upload.py-style
uploader: tools/audio/sound_upload.py.

Levels are rough on purpose (the designer asked for "good enough"): every slot is aimed at a
loudness target and ReaLimit on the master catches peaks. Looping beds use a tail-over-head
crossfade (item A fades in over item B, which is the material right after the loop end), so the
loop point does not click.
"""

import json
import os
import subprocess
import sys
import time

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
AUDIO = os.path.join(ROOT, "assets", "audio")
SRC = os.path.join(AUDIO, "src") + os.sep
PROJ = os.path.join(AUDIO, "reaper") + os.sep
RENDER = os.path.join(AUDIO, "render") + os.sep
OUT = os.path.join(AUDIO, "out") + os.sep
REAPER = r"C:\Program Files\REAPER (x64)\reaper.exe"


def loop_bed(src, offs, length, fade, gain, label):
    """Two items that make a seamless loop of `length` seconds starting at `offs`."""
    return [
        dict(src=src, label=label, pos=0, offs=offs, len=length, gain=gain, fadeIn=fade, fadeOut=0.01),
        dict(src=src, label=label + " (loop tail)", pos=0, offs=offs + length, len=fade, gain=gain, fadeIn=0.01, fadeOut=fade),
    ]


RECIPE = [
    # Two crows 15 s apart in a 30 s bed, so the loop crows about twice a minute.
    dict(name="ayam", len=30, channels=1, items=[
        dict(src="ayam_a.ogg", label="crow A", pos=1.0, offs=0.5, len=7.3, gain=-6, fadeIn=0.2, fadeOut=0.6),
        dict(src="ayam_b.ogg", label="crow B", pos=16.0, offs=1.8, len=4.6, gain=-6, fadeIn=0.2, fadeOut=0.6),
    ]),
    # Taiko phrase slowed to 0.84x (about three semitones lower), so it sits closer to a bedug.
    dict(name="bedug", len=30, channels=1, items=[
        dict(src="bedug.ogg", label="taiko slowed", pos=0.5, offs=0.6, len=17.4 / 0.84, rate=0.84, gain=4, fadeIn=0.05, fadeOut=2.0),
    ]),
    # Wooden slit drum, the busiest stretch of the recording, looped.
    dict(name="kentongan", len=24, channels=2, items=loop_bed("kentongan.mp3", 20, 24, 1.5, -2, "slit drum")),
    # Crickets on top, a frog chorus underneath, both looped over 27 s.
    dict(name="jangkrik", len=27, channels=2, items=
         loop_bed("jangkrik.ogg", 1, 27, 2.0, 10, "crickets") +
         loop_bed("kodok.ogg", 10, 27, 2.0, -5, "frogs")),
    dict(name="adzan", len=85, channels=2, items=[
        dict(src="adzan.mp3", label="adzan", pos=0, offs=0, len=84.5, gain=-2.5, fadeIn=0.3, fadeOut=1.5),
    ]),
    dict(name="music_sawah", len=133.5, channels=2, items=[
        dict(src="music_sawah.ogg", label="gamelan Kraton (angka 1)", pos=0, offs=0, len=133.5, gain=3, fadeIn=0.5, fadeOut=3),
    ]),
    dict(name="music_hutan", len=183, channels=2, items=[
        dict(src="music_hutan.ogg", label="Ketawang Suka Sukur", pos=0, offs=0, len=183, gain=-3, fadeIn=0.5, fadeOut=3),
    ]),
]


def lua_value(v):
    if isinstance(v, dict):
        return "{" + ",".join(f"{k}={lua_value(x)}" for k, x in v.items()) + "}"
    if isinstance(v, list):
        return "{" + ",".join(lua_value(x) for x in v) + "}"
    if isinstance(v, str):
        return json.dumps(v)
    return repr(v)


def write_recipe():
    lua = "return " + lua_value(dict(srcDir=SRC, projectDir=PROJ, renderDir=RENDER, sounds=RECIPE)) + "\n"
    with open(os.path.join(os.path.dirname(__file__), "recipe.lua"), "w", encoding="utf-8") as f:
        f.write(lua)


def run_reaper():
    done = os.path.join(RENDER, "_done.txt")
    # An existing render makes REAPER ask before overwriting, which stalls the run.
    for name in os.listdir(RENDER):
        os.remove(os.path.join(RENDER, name))
    script = os.path.join(os.path.dirname(os.path.abspath(__file__)), "reaper_build.lua")
    proc = subprocess.Popen([REAPER, "-nosplash", "-new", script])
    deadline = time.time() + 300
    while time.time() < deadline and proc.poll() is None and not os.path.exists(done):
        time.sleep(2)
    time.sleep(5)
    if proc.poll() is None:
        proc.kill()  # the quit command can stop on a "save changes?" prompt; work is saved already
    if not os.path.exists(done):
        sys.exit("REAPER did not finish within 300 s (a dialog may be open)")


def measure(path):
    err = subprocess.run(["ffmpeg", "-hide_banner", "-i", path, "-af", "ebur128=peak=true", "-f", "null", "-"],
                         capture_output=True, text=True).stderr
    summary = err[err.rfind("Summary:"):]
    lufs = peak = None
    for line in summary.splitlines():
        s = line.strip()
        if s.startswith("I:"):
            lufs = float(s.split()[1])
        if s.startswith("Peak:"):
            peak = float(s.split()[1])
    return lufs, peak


def encode():
    report = {}
    for s in RECIPE:
        wav = RENDER + s["name"] + ".wav"
        ogg = OUT + s["name"] + ".ogg"
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", wav, "-c:a", "libvorbis", "-q:a", "5", ogg], check=True)
        lufs, peak = measure(ogg)
        report[s["name"]] = dict(seconds=s["len"], lufs=lufs, true_peak=peak, bytes=os.path.getsize(ogg))
        print(f"{s['name']:12} {s['len']:6.1f}s  {lufs} LUFS  peak {peak} dBTP  {os.path.getsize(ogg)//1024} KB")
    with open(OUT + "_report.json", "w", encoding="utf-8") as f:
        json.dump(report, f, indent=1)


if __name__ == "__main__":
    for d in (PROJ, RENDER, OUT):
        os.makedirs(d, exist_ok=True)
    if "--encode" not in sys.argv:
        write_recipe()
        run_reaper()
    encode()
