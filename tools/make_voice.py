#!/usr/bin/env python3
"""Records story lines with ElevenLabs.

  python3 tools/make_voice.py                          estimate every missing line, spend nothing
  python3 tools/make_voice.py --scene bala_tataka --go record that scene's missing lines
  python3 tools/make_voice.py --kanda bala --redo --go record its lines again where data/delivery has a direction
  python3 tools/make_voice.py --prune --go             delete recordings of lines no longer in the story
  python3 tools/make_voice.py --level                  bring every recording to the same loudness (needs ffmpeg)

data/delivery/*.txt says how each line is acted: "Speaker | [tag] words", with eleven_v4 audio tags in square
brackets. The words must be the story's own; only tags may be added. A line without a direction is read plainly.
Speakers under "denoise" in data/voices.json go through ElevenLabs' voice isolator (needs ffmpeg).

The key is read from ELEVENLABS_API_KEY and is never stored in the project."""
import argparse, glob, hashlib, json, os, re, subprocess, sys, time, urllib.error, urllib.request
from concurrent.futures import ThreadPoolExecutor
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = ROOT + "/assets/audio/voice"
CAST = json.load(open(ROOT + "/data/voices.json"))

def path_for(who, text):  # must match scripts/core/voice.gd
    return f"{OUT}/{hashlib.sha1((who + '|' + text).encode()).hexdigest()[:16]}.mp3"

def directions():
    found = {}
    for p in sorted(glob.glob(ROOT + "/data/delivery/*.txt")):
        for n, row in enumerate(open(p, encoding="utf-8"), 1):
            if not row.strip(): continue
            who, _, acted = row.strip().partition(" | ")
            found[who, words(re.sub(r"\[[^\]]*\]", " ", acted))] = (acted, f"{os.path.basename(p)}:{n}")
    return found

def words(text): return " ".join(re.findall(r"[^\W_]+", text.lower()))

def direction(who, text): return DIRECTIONS.get((who, words(text)), (text, ""))[0]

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

def send(url, body, kind):
    req = urllib.request.Request("https://api.elevenlabs.io/v1/" + url, body, {"xi-api-key": os.environ.get("ELEVENLABS_API_KEY", ""), "Content-Type": kind})
    for attempt in range(6):
        try: return urllib.request.urlopen(req, timeout=90).read()
        except urllib.error.HTTPError as e:
            if e.code not in (409, 429) or attempt == 5: raise RuntimeError(f"HTTP {e.code} {e.read()[:200]}")
            time.sleep(2 ** attempt)

def convert(data, *args):
    return subprocess.run(["ffmpeg", "-v", "error", "-i", "pipe:0", *args, "pipe:1"], input=data, capture_output=True, check=True).stdout

def denoise(data):
    pcm = convert(data, "-ac", "1", "-ar", "44100", "-f", "s16le")
    padded = pcm.ljust(5 * 88200, b"\0")  # the isolator refuses anything under 4.6 seconds
    wav = subprocess.run(["ffmpeg", "-v", "error", "-f", "s16le", "-ar", "44100", "-ac", "1", "-i", "pipe:0", "-f", "wav", "pipe:1"], input=padded, capture_output=True, check=True).stdout
    mark = "shastrabhrit-voice"
    form = f'--{mark}\r\nContent-Disposition: form-data; name="audio"; filename="line.wav"\r\nContent-Type: audio/wav\r\n\r\n'.encode() + wav + f"\r\n--{mark}--\r\n".encode()
    return convert(send("audio-isolation", form, "multipart/form-data; boundary=" + mark), "-t", f"{len(pcm) / 88200:.3f}", "-c:a", "libmp3lame", "-b:a", "192k", "-f", "mp3")

def record(job):
    who, text = job
    body = json.dumps({"text": direction(who, text), "model_id": CAST["model"], "voice_settings": {"stability": 0.35, "similarity_boost": 0.8}}).encode()
    try:
        data = send(f"text-to-speech/{voice_for(who)}?output_format=mp3_44100_192", body, "application/json")
        if who in CAST["denoise"]: data = denoise(data)
    except (RuntimeError, OSError, subprocess.CalledProcessError) as e: return f"{who}: {e}: {text[:50]}"
    dest = path_for(who, text)
    with open(dest + ".tmp", "wb") as f: f.write(data)
    os.replace(dest + ".tmp", dest)
    level(dest)

def seconds(path):
    return float(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", path], capture_output=True, text=True, check=True).stdout)

def level(path):
    """The voices differ by 10 dB. Raise or lower a file to -19 LUFS, holding peaks below -1.5 dB."""
    def ffmpeg(*args): return subprocess.run(["ffmpeg", "-hide_banner", "-y", "-i", path, *args], capture_output=True, text=True, check=True).stderr
    gain = -19 - float(re.findall(r"I:\s+(-?[\d.]+) LUFS", ffmpeg("-af", "ebur128", "-f", "null", "-"))[-1])
    if abs(gain) < 1 and os.path.getsize(path) * 8 / 1000 < 140 * seconds(path): return False
    ffmpeg("-af", f"volume={gain:.2f}dB,alimiter=limit=0.84:level=false", "-c:a", "libmp3lame", "-b:a", "128k", "-f", "mp3", path + ".tmp")
    os.replace(path + ".tmp", path)
    return True

ap = argparse.ArgumentParser(); ap.add_argument("--level", action="store_true"); ap.add_argument("--scene", action="append"); ap.add_argument("--kanda"); ap.add_argument("--hold", default="", help="speakers to leave out, joined by commas")
ap.add_argument("--only", help="record just these speakers, joined by commas"); ap.add_argument("--redo", action="store_true"); ap.add_argument("--go", action="store_true"); ap.add_argument("--prune", action="store_true")
a = ap.parse_args(); os.makedirs(OUT, exist_ok=True)
DIRECTIONS = directions()
scenes = [(k["id"], s) for p in sorted(glob.glob(ROOT + "/data/kandas/*.json")) for k in [json.load(open(p))] for s in k["scenes"]]
known = {(w, words(t)) for _, s in scenes for w, t in lines(s)}
lost = [place for key, (_, place) in DIRECTIONS.items() if key not in known]
if lost: sys.exit("These directions do not match the story's words: " + ", ".join(lost))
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
    new = [l for l in lines(s) if l not in todo and l[0] not in a.hold.split(",") and (not a.only or l[0] in a.only.split(","))
        and (not os.path.exists(path_for(*l)) or (a.redo and direction(*l) != l[1]))]
    chars = sum(len(direction(*l)) for l in new); total += chars
    todo.update(dict.fromkeys(new))
    if new: print(f"{s['id']:<34}{len(new):>4} lines {chars:>7} characters")
print(f"Total: {len(todo)} lines, {total} characters")
if a.go and todo:
    with ThreadPoolExecutor(4) as pool: bad = [e for e in pool.map(record, todo) if e]
    print(f"Recorded {len(todo) - len(bad)}"); print(*bad, sep="\n"); sys.exit(bool(bad))
