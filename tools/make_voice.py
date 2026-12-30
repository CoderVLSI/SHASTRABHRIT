#!/usr/bin/env python3
"""Records story lines with ElevenLabs.

  python3 tools/make_voice.py                          estimate every missing line, spend nothing
  python3 tools/make_voice.py --scene bala_tataka --go record that scene's missing lines
  python3 tools/make_voice.py --prune --go             delete recordings of lines no longer in the story
  python3 tools/make_voice.py --level                  bring every recording to the same loudness (needs ffmpeg)

The key is read from ELEVENLABS_API_KEY and is never stored in the project."""
import argparse, glob, hashlib, json, os, re, subprocess, sys, time, urllib.error, urllib.request
from concurrent.futures import ThreadPoolExecutor
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = ROOT + "/assets/audio/voice"
CAST = json.load(open(ROOT + "/data/voices.json"))

def path_for(who, text):  # must match scripts/core/voice.gd
    return f"{OUT}/{hashlib.sha1((who + '|' + text).encode()).hexdigest()[:16]}.mp3"

def lines(scene):
    for b in scene["beats"]:
        if b["type"] == "narration": yield "Narrator", b["text"]
        elif b["type"] == "say": yield b["who"], b["text"]
        elif b["type"] == "fight":
            for p in b.get("phases", []):
                if p.get("who") and p.get("text"): yield p["who"], p["text"]
            if "finisher" in b: yield "Narrator", b["finisher"]["text"]

def voice_for(who):
    return CAST["voices"].get(who) or CAST["fallback"]["female" if who in CAST["female"] else "male"]

def record(job):
    who, text = job
    voice = voice_for(who)
    model = CAST["models"].get(voice, CAST["model"])  # some voices are trained for one model only
    settings = {"stability": 0.5, "similarity_boost": 0.8}
    if model == "eleven_multilingual_v2": settings["style"] = 0.25
    body = json.dumps({"text": text, "model_id": model, "voice_settings": settings}).encode()
    req = urllib.request.Request(f"https://api.elevenlabs.io/v1/text-to-speech/{voice}?output_format=mp3_44100_128",
        body, {"xi-api-key": os.environ.get("ELEVENLABS_API_KEY", ""), "Content-Type": "application/json"})
    for attempt in range(6):
        try:
            data = urllib.request.urlopen(req, timeout=60).read(); break
        except urllib.error.HTTPError as e:
            if e.code not in (409, 429) or attempt == 5: return f"{who}: HTTP {e.code} {e.read()[:200]}"
            time.sleep(2 ** attempt)
    dest = path_for(who, text)
    with open(dest + ".tmp", "wb") as f: f.write(data)
    os.replace(dest + ".tmp", dest)

def level(path):
    """The voices differ by 10 dB. Raise or lower a file to -19 LUFS, holding peaks below -1.5 dB."""
    def ffmpeg(*args): return subprocess.run(["ffmpeg", "-hide_banner", "-y", "-i", path, *args], capture_output=True, text=True, check=True).stderr
    gain = -19 - float(re.findall(r"I:\s+(-?[\d.]+) LUFS", ffmpeg("-af", "ebur128", "-f", "null", "-"))[-1])
    if abs(gain) < 1: return False
    ffmpeg("-af", f"volume={gain:.2f}dB,alimiter=limit=0.84:level=false", "-c:a", "libmp3lame", "-b:a", "128k", "-f", "mp3", path + ".tmp")
    os.replace(path + ".tmp", path)
    return True

ap = argparse.ArgumentParser(); ap.add_argument("--level", action="store_true"); ap.add_argument("--scene", action="append"); ap.add_argument("--kanda"); ap.add_argument("--hold", default="", help="speakers to leave out, joined by commas")
ap.add_argument("--go", action="store_true"); ap.add_argument("--prune", action="store_true")
a = ap.parse_args(); os.makedirs(OUT, exist_ok=True)
scenes = [(k["id"], s) for p in sorted(glob.glob(ROOT + "/data/kandas/*.json")) for k in [json.load(open(p))] for s in k["scenes"]]
if a.level:
    with ThreadPoolExecutor(4) as pool: print(sum(pool.map(level, glob.glob(OUT + "/*.mp3"))), "recordings levelled")
    sys.exit()
if a.prune:
    keep = {path_for(*l) for _, s in scenes for l in lines(s)}
    old = [p for p in glob.glob(OUT + "/*.mp3") if p not in keep]
    print(f"{len(old)} unused recordings")
    if a.go:
        for p in old:
            os.remove(p)
            if os.path.exists(p + ".import"): os.remove(p + ".import")
    sys.exit()
todo, total = {}, 0
for kid, s in scenes:
    if (a.scene and s["id"] not in a.scene) or (a.kanda and kid != a.kanda): continue
    new = [l for l in lines(s) if l not in todo and l[0] not in a.hold.split(",") and not os.path.exists(path_for(*l))]
    chars = sum(len(t) for _, t in new); total += chars
    todo.update(dict.fromkeys(new))
    if new: print(f"{s['id']:<34}{len(new):>4} lines {chars:>7} characters")
print(f"Total: {len(todo)} lines, {total} characters")
if a.go and todo:
    with ThreadPoolExecutor(4) as pool: bad = [e for e in pool.map(record, todo) if e]
    print(f"Recorded {len(todo) - len(bad)}"); print(*bad, sep="\n"); sys.exit(bool(bad))
