#!/usr/bin/env python3
"""Rebuild the particle lifetime tables (colortable.png, opacity_sparkle.png, opacity_bokeh.png).

They bake the original particle operators into images Qt's ImageParticle can use:
  colorchange    (0.537, 0.741, 1.0) until 35% of life, blending to (1.0, 0.753, 0.639) by 65%
  alphafade      30% fade in, 30% fade out
  oscillatealpha opacity between 0.5 and 1 (sparkles 0-2 Hz, out-of-focus dots 1-7 Hz, over ~5 s of life)
Uses ImageMagick's `magick`.
"""
import math, os, subprocess, tempfile

out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "package", "contents", "ui")
N = 256

def save(header, data, dest, alpha_from_grey=False):
    with tempfile.NamedTemporaryFile(suffix=".pnm") as f:
        f.write(header + bytes(data)); f.flush()
        cmd = ["magick", f.name]
        if alpha_from_grey: cmd += ["-alpha", "copy", "-fill", "white", "-colorize", "100"]
        subprocess.run(cmd + [dest], check=True)

a, b = (0.5372549, 0.7411765, 1.0), (1.0, 0.7529412, 0.6392157)
rgb = []
for i in range(N):
    k = min(max((i / (N - 1) - 0.35) / 0.30, 0), 1)
    rgb += [round((x + (y - x) * k) * 255) for x, y in zip(a, b)]
save(b"P6 %d 1 255\n" % N, rgb, os.path.join(out, "colortable.png"))

for name, cycles in (("sparkle", 5), ("bokeh", 20)):
    v = []
    for i in range(N):
        t = i / (N - 1)
        v.append(round(min(t / 0.3, 1) * min((1 - t) / 0.3, 1) * (0.75 + 0.25 * math.cos(2 * math.pi * cycles * t)) * 255))
    save(b"P5 %d 1 255\n" % N, v, os.path.join(out, f"opacity_{name}.png"), alpha_from_grey=True)
print("wrote colortable.png, opacity_sparkle.png, opacity_bokeh.png")
