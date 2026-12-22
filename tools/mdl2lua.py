#!/usr/bin/env python3
"""NZ:P .mdl (frame 0) + external .pcx skin -> data ModuleScripts. usage: mdl2lua.py <assets>/common/models/weapons"""
import base64, glob, os, struct, sys
from PIL import Image

SKIP = ("ray", "ray2", "tesla", "monkey")  # CoD wonder weapons, stripped
OUT = "EditedScripts/ServerScriptService/NZP"

def convert(path):
    d = open(path, "rb").read()
    assert d[:8] == b"IDPO\x06\0\0\0", path
    h = struct.unpack_from("<ii10f8i", d)
    scale, origin = h[2:5], h[5:8]
    nskins, w, ht, nv, nt = h[12:17]
    o, embedded = 84, None
    for _ in range(nskins):
        group = struct.unpack_from("<i", d, o)[0]; o += 4
        n = 1
        if group:
            n = struct.unpack_from("<i", d, o)[0]; o += 4 + 4 * n
        embedded = embedded or d[o:o + w * ht]; o += n * w * ht
    st = [struct.unpack_from("<3i", d, o + 12 * i) for i in range(nv)]; o += 12 * nv
    tris = [struct.unpack_from("<4i", d, o + 16 * i) for i in range(nt)]; o += 16 * nt
    group = struct.unpack_from("<i", d, o)[0]; o += 4
    if group:
        n = struct.unpack_from("<i", d, o)[0]; o += 12 + 4 * n
    o += 24  # frame bounds and name
    # Quake (forward, left, up) -> Roblox (right, up, back), still in Quake units
    verts = b""
    for i in range(nv):
        x, y, z = (d[o + 4 * i + k] * scale[k] + origin[k] for k in range(3))
        verts += struct.pack("<3f", -y, z, -x)
    corners = b""
    for front, *idx in tris:
        for i in (idx[0], idx[2], idx[1]):  # Quake is clockwise, Roblox is not
            seam, s, t = st[i]
            if seam and not front:
                s += w // 2
            corners += struct.pack("<3H", i, round((s + .5) / w * 65535), round((t + .5) / ht * 65535))
    skin = path + "_0.pcx"
    if os.path.exists(skin):
        img = Image.open(skin).convert("RGBA")
    else:  # skin stored inside the model, in the game palette
        img = Image.frombytes("P", (w, ht), embedded)
        img.putpalette(open(os.path.join(os.path.dirname(__file__), "quake_palette.lmp"), "rb").read())
        img = img.convert("RGBA")
    b64 = lambda b: base64.b64encode(b).decode()
    pal = img.convert("RGB").quantize(256, dither=Image.Dither.NONE)
    return (f'return {{ w = {img.width}, h = {img.height},\nverts = "{b64(verts)}",\ncorners = "{b64(corners)}",\n'
            f'palette = "{b64(bytes(pal.getpalette()[:768]).ljust(768, bytes(1)))}",\npixels = "{b64(pal.tobytes())}" }}\n')

def main(root):
    os.makedirs(OUT + "/Models", exist_ok=True)
    done = 0
    for path in sorted(glob.glob(root + "/*/[vg]_*.mdl")):
        if os.path.basename(os.path.dirname(path)) in SKIP:
            continue
        try:
            src = convert(path)
            assert len(src) < 199000, "over the script size limit"
        except Exception as e:
            print("skipped", os.path.basename(path), e)
            continue
        open(f"{OUT}/Models/{os.path.basename(path)[:-4]}.lua", "w").write(src)
        done += 1
    open(OUT + "/Models.lua", "w").write("-- Weapon model data (c) NZ:P Team, CC BY-SA 4.0; converted from .mdl/.pcx.\nreturn {}\n")
    print("converted", done)

if __name__ == "__main__":
    main(sys.argv[1])
