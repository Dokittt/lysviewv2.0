#!/usr/bin/env python3
"""Lysview - makes the letters for view/gauge.c, which has no Qt to write with: view/gauge.png and view/gauge_font.h.

  python art/gauge.py <folder with Inter's .otf files>         needs pillow; https://rsms.me/inter/ (SIL Open Font License 1.1)"""
import os
import sys

from PIL import Image, ImageDraw, ImageFont

VIEW = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "view")
ASCII = "".join(map(chr, range(32, 127)))
SIZES = (("InterDisplay-Light.otf", 84, "0123456789.-"), ("InterDisplay-Light.otf", 60, "0123456789.-"), ("Inter-Regular.otf", 38, ASCII), ("Inter-Regular.otf", 23, ASCII))
WIDE = 1024

pic, at, out = Image.new("L", (WIDE, 1024)), 0, []
for name, size, chars in SIZES:
    font = ImageFont.truetype(os.path.join(sys.argv[1], name), size); up, down = font.getmetrics(); high, x, cells = up + down, 0, [(0, 0, 0)] * 95
    for c in chars:
        step = round(font.getlength(c)); wide = step + 4
        if x + wide > WIDE: x, at = 0, at + high
        ImageDraw.Draw(pic).text((x + 2, at), c, fill=255, font=font)
        cells[ord(c) - 32] = (x, at, step); x += wide
    out.append((high, cells)); at += high
pic.crop((0, 0, WIDE, at)).save(os.path.join(VIEW, "gauge.png"), optimize=True)
with open(os.path.join(VIEW, "gauge_font.h"), "w") as f:
    f.write("/* gauge_font.h - where each letter is in gauge.png: x, y, how far to the next. Made by art/gauge.py */\n#pragma once\nenum { FONT_WIDE = %d, FONT_HIGH = %d };\n" % (WIDE, at))
    f.write("static const struct { int high; short cell[95][3]; } FONT[%d] = {\n" % len(out))
    for high, cells in out: f.write("  { %d, {%s} },\n" % (high, ",".join("{%d,%d,%d}" % c for c in cells)))
    f.write("};\n")
