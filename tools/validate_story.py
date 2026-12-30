#!/usr/bin/env python3
"""Rejects story data that is uncited, malformed, or outside its stated sarga range. Usage: validate_story.py [file...]"""
import glob, json, os, re, sys
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SARGAS = {1: 77, 2: 119, 3: 75, 4: 67, 5: 68, 6: 128}
FILES = {1: "bala", 2: "ayodhya", 3: "aranya", 4: "kishkindha", 5: "sundara", 6: "yuddha"}
S = lambda s: set(s.split())
MODELS = {os.path.basename(p)[:-4] for p in glob.glob(ROOT + "/assets/characters/*.glb")}
PROPS = {os.path.basename(p)[:-4] for p in glob.glob(ROOT + "/assets/props/*.glb") + glob.glob(ROOT + "/assets/world/*.glb")} | {"couch", "flames"}
HELD = S("rama_bow lakshmana_bow gada sword spear parashu fists")
MOODS = S("calm joy love sorrow weep anger scorn fear surprise resolve pain closed")
PLAYER_WEAPONS = S("bow gada fists sword agneya varuna vayavya naga brahma manava aindra")
ATTACKS = S("melee charge ranged stone_rain dust fire_arrows serpent_arrows tree_throw grab")
ANIMS = S("idle walk run bow_draw bow_shoot mace_swing punch throw hit fall sleep bow_down kneel sit pray speak leap grieve embrace roar")
ENVS = S("ashram palace_hall palace_chamber city forest forest_dark river lakeside mountain cave seashore ocean_sky causeway sky_chariot sacrifice_ground cremation_ground nandigrama lanka_city lanka_hall ashoka_grove battlefield")
TIMES, WEATHER = S("dawn day dusk night"), S("clear dust rain storm mist")
ENDS = S("defeat flee survive fall subdue")
NEED = {"narration": ["text"], "say": ["who", "text"], "goto": ["to", "objective"], "act": ["objective", "prompt"],
        "hold": ["objective", "prompt", "seconds"], "move": ["who", "to"], "enter": ["actor"], "exit": ["who"],
        "anim": ["who", "anim"], "set": [], "dress": ["who"], "turn": ["who", "to"], "fight": ["objective", "enemies", "weapons", "end"]}
BANNED = [r"lakshmana.?rekha", r"ahiravana", r"mahiravana", r"\bnavel\b", r"squirrel", r"maya sita", r"chaya sita"]
errors, ids = [], set()

def check(path):
    try: d = json.load(open(path, encoding="utf-8"))
    except Exception as e: errors.append(f"{path}: {e}"); return
    n = d.get("number"); name = os.path.basename(path)
    err = lambda where, m: errors.append(f"{name} {where}: {m}")
    if n not in SARGAS or d.get("id") != FILES[n]: return err("", "bad kanda id or number")
    last = 0; fights = beats = 0
    for sc in d["scenes"]:
        sid = sc.get("id", "?"); lo, hi = sc["source"]["from"], sc["source"]["to"]
        if sid in ids or not sid.startswith(d["id"] + "_"): err(sid, "duplicate or wrongly prefixed id")
        ids.add(sid)
        if not 1 <= lo <= hi <= SARGAS[n]: err(sid, f"sarga range {lo}-{hi} does not exist")
        if lo < last: err(sid, "scene is out of the text's order")
        last = lo
        def envcheck(x, w):
            for k, allowed in (("environment", ENVS), ("time", TIMES), ("weather", WEATHER)):
                if k in x and x[k] not in allowed: err(w, f"unknown {k} {x[k]}")
        for k in ("title", "environment", "time", "weather", "player"):
            if k not in sc: err(sid, f"missing {k}")
        envcheck(sc, sid)
        cast = set()
        def ref(b, w):
            m = re.fullmatch(r"(\d)\.(\d+)(\.\d+(-\d+)?)?", str(b.get("ref", "")))
            if not m: return err(w, f"missing or malformed ref {b.get('ref')!r}")
            if int(m[1]) != n or not lo <= int(m[2]) <= hi: err(w, f"ref {b['ref']} lies outside {n}.{lo}-{hi}")
        def pos(p, w):
            if not (isinstance(p, list) and len(p) == 2 and p[0]**2 + p[1]**2 <= 35**2): err(w, f"bad position {p}")
        def actor(a, w):
            if a.get("model") not in MODELS: err(w, f"unknown model {a.get('model')}")
            for k in ("weapon", "back"):
                if (a.get(k) or "fists") not in HELD: err(w, f"unknown held weapon {a[k]}")
            for x in a.get("carry", []):
                if x.removesuffix("@head") not in PROPS: err(w, f"unknown prop {x}")
            if a.get("model") != a.get("id") and "name" not in a: err(w, f"{a.get('id')} needs a display name")
        def props(x, w):
            for a in x.get("props", []):
                if a.get("model") not in PROPS: err(w, f"unknown prop {a.get('model')}")
                pos(a.get("at"), w)
        props(sc, sid)
        for a in sc["cast"]:
            actor(a, sid); pos(a.get("at"), sid); cast.add(a["id"])
        if sc.get("player") not in cast: err(sid, "player is not in the cast")
        if not sc["beats"]: err(sid, "no beats")
        for i, b in enumerate(sc["beats"]):
            w = f"{sid}[{i}]"; t = b.get("type"); beats += 1
            if t not in NEED: err(w, f"unknown beat {t}"); continue
            ref(b, w)
            for k in NEED[t]:
                if k not in b: err(w, f"{t} needs {k}")
            if t == "enter" and "actor" in b: actor(b["actor"], w); pos(b["actor"].get("at"), w); cast.add(b["actor"]["id"])
            for k in ("who", "target"):
                if k in b and b[k] not in cast: err(w, f"{b[k]} is not on stage")
            if t in ("turn", "move") and isinstance(b.get("to"), str):
                if b["to"] not in cast: err(w, f"{b['to']} is not on stage")
            elif t == "say" and "to" in b:
                if b["to"] and b["to"] not in cast: err(w, f"{b['to']} is not on stage")
            elif "to" in b: pos(b["to"], w)
            for a, m in b.get("faces", {}).items():
                if a not in cast: err(w, f"{a} is not on stage")
                if m not in MOODS: err(w, f"unknown mood {m}")
            if len(b.get("look", [])) > 4: err(w, "look takes at most 4")
            for a in b.get("look", []):
                if a not in cast: err(w, f"{a} is not on stage")
            if "anim" in b and b["anim"] not in ANIMS: err(w, f"unknown anim {b['anim']}")
            if t == "exit": cast.discard(b.get("who"))
            if t == "set":
                envcheck(b, w); props(b, w)
                if b.get("lead", next(iter(cast))) not in cast: err(w, f"lead {b['lead']} is not on stage")
                for x, p in b.get("place", {}).items():
                    if x not in cast: err(w, f"{x} is placed but not on stage")
                    pos(p.get("at"), w)
            if t == "dress" and "model" in b and b["model"] not in MODELS: err(w, f"unknown model {b.get('model')}")
            for x in b.get("carry", []):
                if x not in PROPS: err(w, f"unknown prop {x}")
            for k in ("weapon", "back"):
                if t == "dress" and (b.get(k) or "fists") not in HELD: err(w, f"unknown held weapon {b[k]}")
            limit = {"narration": 320, "say": 280}.get(t)
            if limit and len(b.get("text", "")) > limit: err(w, f"text is {len(b['text'])} chars, max {limit}")
            if t == "fight":
                fights += 1; foes = set()
                for e in b.get("enemies", []):
                    foes.add(e.get("id")); actor(e, w)
                    if e.get("attack") not in ATTACKS: err(w, f"unknown attack {e.get('attack')}")
                    if not 1 <= e.get("count", 1) <= 12: err(w, "count must be 1-12")
                    for k in ("hp", "speed", "damage"):
                        if not isinstance(e.get(k), (int, float)): err(w, f"enemy needs {k}")
                if not foes: err(w, "no enemies")
                for x in b.get("weapons", []):
                    if x not in PLAYER_WEAPONS: err(w, f"unknown player weapon {x}")
                for a in b.get("allies", []):
                    if a not in cast: err(w, f"ally {a} is not on stage")
                for p in b.get("phases", []):
                    ref(p, w + " phase")
                    if p.get("enemy") not in foes: err(w, "phase names an unknown enemy")
                    if "attack" in p and p["attack"] not in ATTACKS: err(w, f"unknown attack {p['attack']}")
                if "finisher" in b: ref(b["finisher"], w + " finisher")
                if b.get("end") not in ENDS: err(w, f"unknown end {b.get('end')}")
                if b.get("end") == "survive" and "seconds" not in b: err(w, "survive needs seconds")
        blob = json.dumps(sc).lower()
        for p in BANNED:
            if re.search(p, blob): err(sid, f"later tradition, not Valmiki: {p}")
    print(f"{name}: {len(d['scenes'])} scenes, {beats} beats, {fights} fights")

for p in sys.argv[1:] or sorted(glob.glob(ROOT + "/data/kandas/*.json")): check(p)
for e in errors: print("ERROR", e)
sys.exit(1 if errors else 0)
