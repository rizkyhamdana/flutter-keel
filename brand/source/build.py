#!/usr/bin/env python3
"""Builds every flutter-keel brand asset from one set of geometry and tokens.

Usage:
    python3 brand/source/build.py --inter /path/to/Inter/extras/ttf

Needs fontTools (pip install fonttools) and the Inter typeface
(https://github.com/rsms/inter, SIL Open Font License). Text is converted
to outlines, so the SVGs render the same everywhere without the font.
PNG exports are made separately with brand/source/export-png.sh.
"""
import argparse
import json
import pathlib

from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.ttLib import TTFont

ROOT = pathlib.Path(__file__).resolve().parent.parent  # brand/

# Colour tokens. The dashboard and every asset read these.
TOKENS = {
    "ink": "#0B1A30",       # night sky, tile background, text on light
    "deep": "#0F2A4D",      # raised surfaces on dark
    "sea": "#1E4FD8",       # primary brand blue, water
    "sky": "#38BDF8",       # highlight, links on dark
    "foam": "#F8FAFC",      # horizon, keel, text on dark
    "mist": "#94A3B8",      # secondary text on dark
    "slate": "#475569",     # secondary text on light
    "amber": "#F5B544",     # accent, used sparingly (warnings, highlights)
}

# Mark geometry on a 256 grid. The horizon runs edge to edge; only the keel
# shows below it. The leading edge (right) curves gently back, the trailing
# edge is nearly upright, and the rounded tip sits just behind the root: a
# fin keel with some motion, not a blade and not a tooth.
TILE_RADIUS = 56
HORIZON_Y = 108
HORIZON_H = 8
KEEL = ("M106 116H150"
        "C149 148 143 178 130 204"
        "C126 212 117 213 114 206"
        "C113 176 111 146 106 116Z")


def mark_svg(size=256, flat=False):
    water = "url(#water)" if not flat else TOKENS["sea"]
    sky = "url(#sky)" if not flat else TOKENS["ink"]
    defs = "" if flat else (
        '<linearGradient id="water" x1="0" y1="0" x2="0" y2="1">'
        f'<stop offset="0" stop-color="{TOKENS["sea"]}"/>'
        f'<stop offset="1" stop-color="{TOKENS["ink"]}"/></linearGradient>'
        '<linearGradient id="sky" x1="0" y1="0" x2="0" y2="1">'
        f'<stop offset="0" stop-color="{TOKENS["deep"]}"/>'
        f'<stop offset="1" stop-color="{TOKENS["ink"]}"/></linearGradient>')
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" viewBox="0 0 256 256" role="img" aria-label="flutter-keel">'
        f'<defs>{defs}<clipPath id="tile"><rect width="256" height="256" rx="{TILE_RADIUS}"/></clipPath></defs>'
        '<g clip-path="url(#tile)">'
        f'<rect width="256" height="256" fill="{sky}"/>'
        f'<rect y="{HORIZON_Y + HORIZON_H}" width="256" height="{256 - HORIZON_Y - HORIZON_H}" fill="{water}"/>'
        f'<rect y="{HORIZON_Y}" width="256" height="{HORIZON_H}" fill="{TOKENS["foam"]}"/>'
        '</g>'
        f'<path d="{KEEL}" fill="{TOKENS["foam"]}"/></svg>')


def glyph_svg(color, size=256):
    """The mark without its tile, in one colour: a tapered horizon and the keel."""
    horizon = "M20 112Q128 104 236 112Q128 120 20 112Z"
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" viewBox="0 0 256 256" role="img" aria-label="flutter-keel">'
        f'<path d="{horizon}" fill="{color}"/><path d="{KEEL}" fill="{color}"/></svg>')


class Text:
    def __init__(self, font_path):
        self.font = TTFont(font_path)
        self.glyphs = self.font.getGlyphSet()
        self.cmap = self.font.getBestCmap()
        self.upm = self.font["head"].unitsPerEm
        self.hmtx = self.font["hmtx"]

    def path(self, text, size, x=0.0, baseline=0.0, tracking=0.0):
        """Returns (svg path d, advance width) for text at a pixel size."""
        scale = size / self.upm
        pen = SVGPathPen(self.glyphs)
        cursor = 0.0
        for ch in text:
            name = self.cmap[ord(ch)]
            t = TransformPen(pen, (scale, 0, 0, -scale, x + cursor, baseline))
            self.glyphs[name].draw(t)
            cursor += self.hmtx[name][0] * scale + tracking * size
        return pen.getCommands(), cursor - tracking * size


def wordmark(text_font, color, size=96):
    d, width = text_font.path("flutter-keel", size, x=0, baseline=size * 0.78, tracking=-0.02)
    height = size
    return width, height, f'<path d="{d}" fill="{color}"/>'


def lockup_svg(text_font, text_color, mark_px=96):
    gap = mark_px * 0.32
    wsize = mark_px * 0.62
    ww, _, wpath = wordmark(text_font, text_color, wsize)
    width = mark_px + gap + ww
    inner_mark = mark_svg(mark_px).replace('<svg ', f'<svg x="0" y="0" ', 1)
    ty = (mark_px - wsize) / 2 + wsize * 0.06
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{width:.0f}" height="{mark_px}" viewBox="0 0 {width:.1f} {mark_px}" role="img" aria-label="flutter-keel">'
        f'{inner_mark}<g transform="translate({mark_px + gap:.1f} {ty:.1f})">{wpath}</g></svg>')


def banner_svg(semibold, regular, width=1280, height=320, horizon=172,
               scale=0.92, left=96, name_px=84, tag_px=28):
    """The banner is the mark at full width: one horizon across the frame,
    the name above the surface, the keel and the promise below it."""
    keel_x = left - 110 * scale  # keel root starts where the wordmark starts
    keel_y = horizon + HORIZON_H / 2 - 116 * scale
    _, _, wpath = wordmark(semibold, TOKENS["foam"], name_px)
    tag, _ = regular.path("Keeps your Flutter app's architecture steady.", tag_px, 0, 0)
    tag2, _ = regular.path("Architecture debt only goes down. No rewrite.", tag_px, 0, 0)
    tx = left + 40 * scale + tag_px * 1.7
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" viewBox="0 0 {width} {height}" role="img" aria-label="flutter-keel: keeps your Flutter app\'s architecture steady">'
        '<defs>'
        f'<clipPath id="frame"><rect width="{width}" height="{height}" rx="24"/></clipPath>'
        '<linearGradient id="sky" x1="0" y1="0" x2="0" y2="1">'
        f'<stop offset="0" stop-color="{TOKENS["deep"]}"/><stop offset="1" stop-color="{TOKENS["ink"]}"/></linearGradient>'
        '<linearGradient id="sea" x1="0" y1="0" x2="0" y2="1">'
        f'<stop offset="0" stop-color="{TOKENS["sea"]}"/><stop offset="1" stop-color="{TOKENS["ink"]}"/></linearGradient>'
        '</defs>'
        '<g clip-path="url(#frame)">'
        f'<rect width="{width}" height="{horizon}" fill="url(#sky)"/>'
        f'<rect y="{horizon}" width="{width}" height="{height - horizon}" fill="url(#sea)"/>'
        f'<rect y="{horizon - HORIZON_H / 2}" width="{width}" height="{HORIZON_H}" fill="{TOKENS["foam"]}"/>'
        f'<path transform="translate({keel_x:.1f} {keel_y:.1f}) scale({scale})" d="{KEEL}" fill="{TOKENS["foam"]}"/>'
        '</g>'
        f'<g transform="translate({left - name_px * 0.05:.1f} {horizon - name_px * 1.24:.1f})">{wpath}</g>'
        f'<g transform="translate({tx:.1f} {horizon + tag_px * 2.07:.1f})"><path d="{tag}" fill="{TOKENS["foam"]}"/></g>'
        f'<g transform="translate({tx:.1f} {horizon + tag_px * 3.5:.1f})"><path d="{tag2}" fill="{TOKENS["foam"]}" opacity=".85"/></g>'
        '</svg>')


def write(rel, text):
    p = ROOT / rel
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(text + "\n")
    print("wrote", p.relative_to(ROOT.parent))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--inter", required=True, help="folder holding Inter-SemiBold.ttf and Inter-Regular.ttf")
    a = ap.parse_args()
    inter = pathlib.Path(a.inter)
    semibold = Text(inter / "Inter-SemiBold.ttf")
    regular = Text(inter / "Inter-Regular.ttf")

    write("logo/mark.svg", mark_svg())
    write("logo/mark-flat.svg", mark_svg(flat=True))
    write("logo/glyph-ink.svg", glyph_svg(TOKENS["ink"]))
    write("logo/glyph-foam.svg", glyph_svg(TOKENS["foam"]))
    write("logo/glyph-sea.svg", glyph_svg(TOKENS["sea"]))
    write("logo/favicon.svg", mark_svg(32, flat=True))
    for name, color in (("on-light", TOKENS["ink"]), ("on-dark", TOKENS["foam"])):
        ww, wh, wpath = wordmark(semibold, color, 96)
        write(f"logo/wordmark-{name}.svg",
              f'<svg xmlns="http://www.w3.org/2000/svg" width="{ww:.0f}" height="{wh}" viewBox="0 0 {ww:.1f} {wh}" role="img" aria-label="flutter-keel">{wpath}</svg>')
        write(f"logo/lockup-{name}.svg", lockup_svg(semibold, color))
    write("banner.svg", banner_svg(semibold, regular))
    write("social-preview.svg", banner_svg(semibold, regular, width=1280, height=640, horizon=330,
                                           scale=1.3, left=120, name_px=120, tag_px=38))
    write("tokens.json", json.dumps(TOKENS, indent=2))
    write("tokens.css", ":root {\n" + "\n".join(f"  --keel-{k}: {v};" for k, v in TOKENS.items()) + "\n}")


if __name__ == "__main__":
    main()
