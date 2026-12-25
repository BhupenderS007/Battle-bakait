"""Every character the game can show must exist in the bundled fonts (phones and PCs differ in fallback fonts)."""
import glob, re, sys, json
from fontTools.ttLib import TTFont
cm = {f: set(TTFont(f"assets/fonts/{f}.ttf").getBestCmap()) for f in ("Baloo2", "Modak")}; bad = 0; n = 0
def walk(o):
    if isinstance(o, str): return [o]
    v = [x for k, x in o.items() if k != "_doc"] if isinstance(o, dict) else o if isinstance(o, list) else []
    return [t for x in v for t in walk(x)]
S = [(f, s) for f in glob.glob("scripts/**/*.gd", recursive=True) for l in open(f) for s in re.findall(r'"((?:[^"\\\\]|\\\\.)*)"', l.split("## ")[0])]
S += [(f, s) for f in glob.glob("data/*.json") for s in walk(json.load(open(f)))]
for f, s in S:
    if s == '₹': continue  # drawn with Baloo 2 only, which has it
    for c in s.replace("\\n", ""):
        if ord(c) < 128 or ord(c) in (0x200c, 0x200d): continue
        n += 1
        for name in cm:
            if ord(c) not in cm[name]: bad += 1; print("FAIL", name, "lacks", repr(c), "in", f, s[:50])
print(n, "characters checked,", bad, "missing"); sys.exit(bool(bad))
