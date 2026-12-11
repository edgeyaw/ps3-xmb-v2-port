#!/usr/bin/env python3
"""Re-extract the textures this port uses from your own Wallpaper Engine install.

  tools/extract-assets.py [STEAM_DIR]      (default: ~/.local/share/Steam)

Needs Wallpaper Engine installed and the "PS3 XMB V2" Workshop item (2538713679) subscribed.
Writes Day.png, Night.png and halo_6.png into package/contents/ui/ (uses ImageMagick's `magick`).
"""
import os, struct, subprocess, sys, tempfile

steam = sys.argv[1] if len(sys.argv) > 1 else os.path.expanduser("~/.local/share/Steam")
pkg = os.path.join(steam, "steamapps/workshop/content/431960/2538713679/scene.pkg")
halo = os.path.join(steam, "steamapps/common/wallpaper_engine/assets/materials/particle/halo_6.tex")
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "package", "contents", "ui")

def lz4_block(src):
    out, i = bytearray(), 0
    while i < len(src):
        tok = src[i]; i += 1; n = tok >> 4
        if n == 15:
            while True:
                b = src[i]; i += 1; n += b
                if b != 255: break
        out += src[i:i + n]; i += n
        if i >= len(src): break
        off = src[i] | src[i + 1] << 8; i += 2; m = tok & 15
        if m == 15:
            while True:
                b = src[i]; i += 1; m += b
                if b != 255: break
        m += 4; s = len(out) - off
        for k in range(m): out.append(out[s + k])
    return bytes(out)

def tex_to_png(data, dest):
    """Decode a Wallpaper Engine .tex (TEXV0005 / TEXB0003, first mip only) to PNG."""
    p = 0
    def cstr():
        nonlocal p
        e = data.index(b"\0", p); s = data[p:e]; p = e + 1; return s
    def ints(n):
        nonlocal p
        v = struct.unpack_from("<" + "i" * n, data, p); p += 4 * n; return v
    cstr(); cstr(); ints(7); cstr(); _, fif = ints(2); ints(1)
    w, h, comp, dsz, sz = ints(5)
    raw = data[p:p + sz]
    if raw[:4] == b"\x89PNG":
        open(dest, "wb").write(raw); return
    if comp: raw = lz4_block(raw)
    with tempfile.NamedTemporaryFile(suffix=".rgba") as f:
        f.write(raw); f.flush()
        subprocess.run(["magick", "-size", f"{w}x{h}", "-depth", "8", "rgba:" + f.name, dest], check=True)

def pkg_files(path):
    d = open(path, "rb").read(); p = 0
    def s():
        nonlocal p
        n = struct.unpack_from("<I", d, p)[0]; p += 4; v = d[p:p + n]; p += n; return v.decode()
    s(); count = struct.unpack_from("<I", d, p)[0]; p += 4
    entries = []
    for _ in range(count):
        name = s(); off, size = struct.unpack_from("<II", d, p); p += 8; entries.append((name, off, size))
    return {name: d[p + off:p + off + size] for name, off, size in entries}

files = pkg_files(pkg)
tex_to_png(files["materials/Day.tex"], os.path.join(out, "Day.png"))
tex_to_png(files["materials/Night.tex"], os.path.join(out, "Night.png"))
tex_to_png(open(halo, "rb").read(), os.path.join(out, "halo_6.png"))
print("wrote Day.png, Night.png, halo_6.png to", os.path.normpath(out))
