"""Cuts the game trailer together from the shots tools/record_trailer.gd recorded (one .avi + .log each).

Picture: the shots in order, cards on black, a white flash on the big hits, a 2:1 letterbox, a warm grade.
Sound (mixed here with numpy): each shot's own game sound under the trailer music, the narrator, and the
trailer sound design (braams, impacts, whooshes, riser, drone, heartbeat).

  python tools/make_trailer.py <shots folder> <sound folder> <out.mp4>
    shots folder: <shot>.avi and <shot>.log from record_trailer.gd
    sound folder: vo/take.mp3 (the Turkish narration) and sfx/*.wav (the sound design)
"""
import os
import re
import subprocess
import sys

import numpy as np
from scipy.io import wavfile
from scipy.signal import resample

import imageio_ffmpeg

FFMPEG = imageio_ffmpeg.get_ffmpeg_exe()
GAME = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FPS = 30
SR = 48000
FONT = os.path.join(GAME, "ui", "fonts", "EBGaramond.ttf").replace("\\", "/").replace(":", "\\:")

# The narration take (Turkish, an old storyteller): where each line sits in it (seconds). Its first two lines
# ("Devlerle periler arasındaki savaş…", "Yoksa… öyle mi?") play inside the "page" shot (tools/trailer_page.gd).
VO = {"dive": (8.70, 10.05), "solve": (10.05, 11.50), "discover": (11.55, 14.45), "title": (14.60, 16.00)}

# (shot or None for a card, start (seconds after the shot's action; "abs:x" = x seconds into the movie),
#  length on screen, slow-down, game-sound dB, extras)
# Starts and lengths keep only the moving part of each shot (motion measured frame to frame), at most 2 s.
CUTS = [
    ("page", "abs:0.10", 9.4, 1, 0, {}),          # the legend page, with the narrator
    ("cold", "abs:12.78", 2.8, 1, 0, {}),         # page 1's room: "Bu… gerçek mi?"
    (None, 0, 1.1, 1, None, {"text": "BİR DEV", "flash": True}),
    ("kaya_hero", 0.9, 1.6, 1, -5, {}),
    (None, 0, 1.0, 1, None, {"text": "BİR PERİ"}),
    ("lira_hero", 0.4, 1.8, 1, -5, {}),
    (None, 0, 1.0, 1, None, {"text": "YALNIZCA BİRLİKTE"}),
    ("throw", 0.0, 1.5, 1, -6, {}),
    ("spirit", 0.4, 1.6, 1, -6, {}),
    ("push", 0.0, 1.5, 1, -6, {}),
    ("runes", 0.5, 1.6, 1, -6, {}),
    ("fly", 0.3, 1.5, 1, -6, {}),
    ("brace", 1.4, 1.05, 1, -6, {}),
    ("stomp", 0.4, 1.3, 1, -5, {}),
    ("split", 0.4, 1.5, 1, -7, {}),
    ("doors", 0.3, 2.0, 1, -5, {}),
    (None, 0, 1.3, 1, None, {"text": "İBLİS SİZİ BEKLİYOR", "red": True, "flash": True}),
    ("king", 1.6, 1.6, 1, -4, {}),
    ("bolts", 0.4, 1.6, 1, -5, {}),
    ("punch", 0.4, 1.7, 1, -4, {}),
    ("swing", 1.2, 0.8, 1, -4, {}),
    ("swing", 2.0, 0.8, 1, -4, {"flash": True}),   # the sword lands: white
    ("bolts", 2.9, 0.7, 1, -5, {}),
    ("punch", 1.2, 0.7, 1, -4, {}),
    ("king", 0.6, 0.7, 1, -4, {}),
    ("comet", 0.7, 1.1, 1, -3, {}),               # he cracks with light...
    ("comet", 4.1, 2.2, 1, -3, {"flash": True}),  # ...and bursts
    ("burn", 2.2, 2.6, 1.6, -1, {}),   # slowed: the page burns in about a second on screen
    ("logo", 0.3, 7.5, 1, None, {"line": "Şimdi itch.io’da", "line_at": 3.2}),
]


def action_times(folder):
    times = {}
    for name in os.listdir(folder):
        if name.endswith(".log"):
            text = open(os.path.join(folder, name), encoding="utf-8", errors="ignore").read()
            m = re.search(r"RECORD: action ([0-9.]+)", text)
            if m:
                times[name[:-4]] = float(m.group(1))
    return times


def frames(seconds):
    return int(round(seconds * FPS))


UNLIT = ("page", "burn", "logo")   # drawn pages and black: keep their own light


def lift(src, at, length, target=58.0):
    """Gamma that brings a dark gameplay cut up to a readable mean brightness (1 = as recorded, at most 1.45)."""
    raw = subprocess.run([FFMPEG, "-v", "error", "-ss", f"{at:.2f}", "-t", f"{length:.2f}", "-i", src,
                          "-vf", "fps=4,scale=160:90,format=gray", "-f", "rawvideo", "-"], capture_output=True, check=True).stdout
    mean = np.frombuffer(raw, np.uint8).reshape(-1, 90, 160)[:, 8:82].mean()   # inside the letterbox
    return float(np.clip(np.log(max(mean, 1.0) / 255.0) / np.log(target / 255.0), 1.0, 1.45))


def build_picture(folder, out):
    acts = action_times(folder)
    args = [FFMPEG, "-v", "error", "-y"]
    filters = []
    labels = []
    for i, (shot, start, length, slow, _gain, extra) in enumerate(CUTS):
        n = frames(length)
        if shot is None:
            args += ["-f", "lavfi", "-t", f"{length + 0.5}", "-i", f"color=c=black:s=1920x1080:r={FPS}"]
            chain = f"[{i}:v]trim=end_frame={n},setpts=PTS-STARTPTS,format=yuv420p"
            if extra.get("text"):
                spaced = "  ".join(" ".join(word) for word in extra["text"].split(" "))
                colour = "0xE8503A" if extra.get("red") else "0xFFD98A"
                fade = f"if(lt(t,0.18),t/0.18,if(gt(t,{length - 0.18}),({length}-t)/0.18,1))"
                chain += (f",drawtext=fontfile='{FONT}':text='{spaced}':fontsize=92:fontcolor={colour}:borderw=2:"
                          f"bordercolor={colour}@0.35:x=(w-tw)/2:y=(h-th)/2:alpha='{fade}'")
        else:
            src = os.path.join(folder, f"{shot}.avi")
            at = float(start[4:]) if isinstance(start, str) else acts[shot] + start
            args += ["-ss", f"{at:.3f}", "-t", f"{length / slow + 0.6:.3f}", "-i", src]
            chain = f"[{i}:v]setpts=(PTS-STARTPTS)*{slow},fps={FPS},trim=end_frame={n},setpts=PTS-STARTPTS,format=yuv420p,tpad=stop_mode=clone:stop_duration=1,trim=end_frame={n}"
            if shot not in UNLIT:
                chain += f",eq=gamma={lift(src, at, length):.2f}"
        if extra.get("flash"):
            chain += ",fade=in:st=0:d=0.25:color=white"
        if extra.get("line"):   # a line under the logo, fading in
            t0 = extra["line_at"]
            chain += (f",drawtext=fontfile='{FONT}':text='{extra['line']}':fontsize=34:fontcolor=0xD9E2F2:"
                      f"x=(w-tw)/2:y=950:alpha='clip((t-{t0})/0.8,0,1)'")
        filters.append(chain + f"[v{i}]")
        labels.append(f"[v{i}]")
    total = sum(c[2] for c in CUTS)
    look = (f"concat=n={len(CUTS)}:v=1:a=0,eq=contrast=1.07:saturation=1.12:gamma=0.98,vignette=PI/5,"
            f"drawbox=x=0:y=0:w=iw:h=60:color=black:t=fill,drawbox=x=0:y=ih-60:w=iw:h=60:color=black:t=fill,"
            f"fade=out:st={total - 1.2}:d=1.2[v]")
    graph = ";".join(filters) + ";" + "".join(labels) + look
    args += ["-filter_complex", graph, "-map", "[v]", "-c:v", "libx264", "-crf", "17", "-preset", "medium",
             "-pix_fmt", "yuv420p", "-r", str(FPS), out]
    subprocess.run(args, check=True)
    return acts


def load(path, start=0.0, length=None):
    cmd = [FFMPEG, "-v", "error", "-ss", f"{start:.3f}"]
    if length:
        cmd += ["-t", f"{length:.3f}"]
    cmd += ["-i", path, "-f", "f32le", "-ac", "2", "-ar", str(SR), "-"]
    raw = subprocess.run(cmd, check=True, capture_output=True).stdout
    return np.frombuffer(raw, np.float32).reshape(-1, 2).copy()


def db(x):
    return 10 ** (x / 20.0)


class Mix:
    def __init__(self, seconds):
        self.buf = np.zeros((int(seconds * SR) + SR, 2), np.float32)
        self.music = np.zeros_like(self.buf)

    def add(self, at, sound, gain_db=0.0, fade_in=0.0, fade_out=0.0, music=False):
        s = sound * db(gain_db)
        if fade_in:
            k = min(int(fade_in * SR), len(s))
            s[:k] *= np.linspace(0, 1, k)[:, None]
        if fade_out:
            k = min(int(fade_out * SR), len(s))
            s[len(s) - k:] *= np.linspace(1, 0, k)[:, None]
        i = int(at * SR)
        j = min(i + len(s), len(self.buf))
        (self.music if music else self.buf)[i:j] += s[:j - i]


def build_sound(folder, sounds, acts, out):
    total = sum(c[2] for c in CUTS)
    mix = Mix(total)
    starts = []
    t = 0.0
    for shot, start, length, slow, gain, extra in CUTS:
        starts.append(t)
        if shot is not None and gain is not None:
            at = float(start[4:]) if isinstance(start, str) else acts[shot] + start
            a = load(os.path.join(folder, f"{shot}.avi"), at, length / slow)
            if slow != 1 and len(a):
                a = resample(a, int(len(a) * slow)).astype(np.float32)   # slowed: deeper, like the picture
            mix.add(t, a, gain, 0.02, 0.05)
        t += length
    s = lambda name: load(os.path.join(sounds, "sfx", name + ".wav"))
    g = lambda name: load(os.path.join(GAME, "audio", "sfx", name + ".ogg"))
    take = os.path.join(sounds, "vo", "take.mp3")
    vo = {k: load(take, a, b - a) for k, (a, b) in VO.items()}
    def at(key, nth=1):
        """Where the nth cut of a shot (or the card with that text) starts."""
        hits = [t0 for t0, c in zip(starts, CUTS) if key in (c[0], c[5].get("text"))]
        return hits[nth - 1]

    giant, montage, king = at("BİR DEV"), at("throw"), at("İBLİS SİZİ BEKLİYOR")
    comet, burst, burn, logo = at("comet"), at("comet", 2), at("burn"), at("logo")

    # cold open: the page plays with its own sounds and narrator (its "Yoksa" flash at 5.63 s, line 2 at 6.87 s);
    # a drone under it, an impact on the flash, a heartbeat under "Yoksa… öyle mi?"
    mix.add(0.0, s("drone"), -11, 2.0, 1.5)
    mix.add(5.63, s("impact"), -4)
    mix.add(6.3, s("heartbeat"), -4)
    mix.add(7.7, s("heartbeat"), -7)
    mix.add(at("cold") - 0.5, s("swell"), -9)
    # the music comes in with the braam on "BİR DEV" (its kick at 14.38 s)
    mix.add(giant - 1.0, s("swell"), -4)
    mix.add(giant, s("braam"), 0)
    mix.add(giant, s("impact"), -5)
    music = load(os.path.join(GAME, "audio", "music", "epic_orchestral.mp3"), 14.38 - 0.4, burn - giant + 0.4)
    mix.add(giant - 0.4, music, -3, 0.35, 0.6, music=True)
    for card in ("BİR PERİ", "YALNIZCA BİRLİKTE"):
        mix.add(at(card), s("hit"), -7)
        mix.add(at(card) - 0.35, s("whoosh"), -12)
    i0, i1 = starts.index(montage), starts.index(comet)
    for k in range(i0 + 1, i1, 2):   # a whoosh into every other cut of the montage and the fight
        mix.add(starts[k] - 0.3, s("whoosh"), -15)
    # the narrator over the puzzles; "keşfet!" lands on the rising doors
    lines = {"dive": montage + 0.6, "solve": at("runes") + 0.1, "discover": at("doors") - 1.6}
    for name, t0 in lines.items():
        mix.add(t0, vo[name], 3)
    mix.add(king, s("braam"), -1)
    mix.add(king, s("impact"), -6)
    mix.add(burst - 4.0, s("riser"), -9)
    mix.add(comet, s("hit"), -8)
    mix.add(burst, s("impact"), -1)
    mix.add(burst, s("hit"), -6)
    mix.add(at("swing", 2), s("impact"), -6)
    # the paper burns in silence, then the logo lands and the narrator names the game
    mix.add(logo + 0.15, s("impact"), 0)
    mix.add(logo + 0.15, s("braam"), -4)
    mix.add(logo + 0.15, s("hit"), -9)
    mix.add(logo + 0.6, s("drone")[: int(6.5 * SR)], -12, 0.5, 2.5)
    mix.add(logo + 1.3, vo["title"], 3)

    # music ducks under the narrator, fades out before the burn
    duck = np.ones(len(mix.buf), np.float32)
    for name, at in lines.items():
        a, b = int(at * SR), int((at + len(vo[name]) / SR) * SR)
        duck[a:b] = db(-6)
    duck = np.convolve(duck, np.ones(4800) / 4800, mode="same").astype(np.float32)
    k0, k1 = int((burn - 0.5) * SR), int(burn * SR)
    duck[k0:k1] *= np.linspace(1, 0, k1 - k0)
    duck[k1:] = 0
    out_mix = mix.buf + mix.music * duck[:, None]
    end = int(total * SR)
    out_mix = out_mix[:end]
    out_mix[end - int(1.2 * SR):] *= np.linspace(1, 0, int(1.2 * SR))[:, None]
    peak = np.max(np.abs(out_mix)) + 1e-9
    out_mix = np.tanh(out_mix / peak * 1.4) / np.tanh(1.4) * 0.84   # soft limit (AAC overshoots a little): loud, no clipping
    wavfile.write(out, SR, (out_mix * 32767).astype(np.int16))


def main():
    folder, sounds, out = sys.argv[1], sys.argv[2], sys.argv[3]
    pic = out + ".picture.mp4"
    snd = out + ".sound.wav"
    acts = build_picture(folder, pic)
    build_sound(folder, sounds, acts, snd)
    subprocess.run([FFMPEG, "-v", "error", "-y", "-i", pic, "-i", snd, "-map", "0:v", "-map", "1:a", "-c:v", "copy",
                    "-c:a", "aac", "-b:a", "256k", "-movflags", "+faststart", "-shortest", out], check=True)
    os.remove(pic)
    os.remove(snd)
    print("trailer:", out, "%.1f s" % sum(c[2] for c in CUTS))


if __name__ == "__main__":
    main()
