#!/usr/bin/env python3
"""NZ:P weapon_stats.qc -> Animations data module (frames, timings, models). usage: anims2lua.py <quakec>"""
import re, sys

OUT = "EditedScripts/ServerScriptService/NZP/Animations.lua"
SKIP = ("/ray", "/tesla", "/monkey")

def function(src, name):
    start = re.search(r"^\S+\([^)]*\) " + name + r" =", src, re.M).start()
    end = src.index("\n};", start)
    return re.sub(r"//[^\n]*", "", src[start:end])

def groups(body):
    """(weapon labels, code) for each run of `case W_X:` labels."""
    parts = re.split(r"((?:case\s+W_\w+\s*:\s*)+)", body)
    for labels, code in zip(parts[1::2], parts[2::2]):
        yield re.findall(r"case\s+W_(\w+)", labels), code

def main(root):
    src = open(root + "/source/shared/weapon_stats.qc", encoding="utf-8", errors="replace").read()
    weapons = {}
    def of(w):
        return weapons.setdefault(w, {"frames": {}, "seconds": {}})
    for names, code in groups(function(src, "GetFrame")):
        for labels, value in re.findall(r"((?:case\s+\w+\s*:\s*)+)return\s+(\d+)\s*;", code):
            for w in names:
                for label in re.findall(r"case\s+(\w+)", labels):
                    of(w)["frames"][label] = int(value)
    for names, code in groups(function(src, "getWeaponDelay")):
        for label, value in re.findall(r"delaytype\s*==\s*(\w+)\s*\)\s*\{?\s*return\s+([\d.]+)", code):
            for w in names:
                of(w)["seconds"].setdefault(label, float(value))
    for names, code in groups(function(src, "GetWeaponModel")):
        for kind in ("v", "g"):
            found = re.search(r'"models/([^"]*/' + kind + r'_[^"/]+)\.mdl"', code)
            if found:
                for w in names:
                    of(w).setdefault(kind, found.group(1))  # first one is the base model
    def lua(d):
        return "{ " + ", ".join(f"{k} = {lua(v) if isinstance(v, dict) else repr(v).replace(chr(39), chr(34))}"
                                for k, v in sorted(d.items())) + " }"
    lines = []
    for w, d in sorted(weapons.items()):
        if any(s in "/" + d.get(k, "") for k in ("v", "g") for s in SKIP) or w in ("RAY", "PORTER", "TESLA", "DG3", "MONKEY"):
            continue
        for k in ("v", "g"):
            if k in d:
                d[k] = d[k].split("/")[-1]
        lines.append(f'["{w}"] = {lua(d)},')
    open(OUT, "w").write("-- Ported from nzp-team/quakec weapon_stats.qc, GPL-2.0-or-later.\nreturn {\n" + "\n".join(lines) + "\n}\n")
    print("weapons", len(lines), "with frames", sum('frames = {  }' not in l for l in lines))

if __name__ == "__main__":
    main(sys.argv[1])
