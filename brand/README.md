# flutter-keel brand

<img src="banner.svg" alt="flutter-keel banner" width="100%">

The mark is a horizon with a keel below it. The part of a boat that keeps it steady sits under the surface, out of sight. Architecture does the same for an app.

## Logo files

| File | Use it for |
|---|---|
| [`logo/mark.svg`](logo/mark.svg) | The default mark: avatars, app icons, the dashboard header |
| [`logo/mark-flat.svg`](logo/mark-flat.svg) | Small sizes and print, where gradients turn muddy |
| [`logo/glyph-ink.svg`](logo/glyph-ink.svg) | Mark without its tile, on light backgrounds |
| [`logo/glyph-foam.svg`](logo/glyph-foam.svg) | Mark without its tile, on dark backgrounds |
| [`logo/glyph-sea.svg`](logo/glyph-sea.svg) | Mark without its tile, in brand blue |
| [`logo/lockup-on-light.svg`](logo/lockup-on-light.svg) | Mark and name, on light backgrounds |
| [`logo/lockup-on-dark.svg`](logo/lockup-on-dark.svg) | Mark and name, on dark backgrounds |
| [`logo/wordmark-on-light.svg`](logo/wordmark-on-light.svg), [`logo/wordmark-on-dark.svg`](logo/wordmark-on-dark.svg) | The name alone |
| [`logo/favicon.svg`](logo/favicon.svg), [`png/favicon-32.png`](png/favicon-32.png) | Browser tab |
| [`png/apple-touch-icon.png`](png/apple-touch-icon.png) | iOS home screen (180 × 180) |
| [`png/mark-512.png`](png/mark-512.png) | Anywhere that needs a raster mark |
| [`banner.svg`](banner.svg) | Top of the README |
| [`png/social-preview.png`](png/social-preview.png) | GitHub social preview and link cards (1280 × 640) |

<p>
<img src="logo/mark.svg" width="96" alt="mark">&nbsp;&nbsp;
<img src="logo/glyph-ink.svg" width="96" alt="glyph on light">&nbsp;&nbsp;
<img src="logo/glyph-sea.svg" width="96" alt="glyph in brand blue">&nbsp;&nbsp;
<img src="logo/lockup-on-light.svg" height="64" alt="lockup on light">
</p>

## Using the mark

- **Clear space:** keep empty space around the mark at least the width of the keel's root (one sixth of the mark's width) on every side.
- **Minimum size:** 16 px for `mark-flat.svg`, 24 px for `mark.svg`, 48 px wide for a glyph, 24 px tall for a lockup.
- **Tile or glyph:** use the tiled mark wherever the mark stands alone (avatars, icons). Use a glyph only next to the name or inside a layout that already gives it a frame, such as the dashboard header.
- **Banner:** the banner is the mark at full width. Its horizon is the mark's horizon, the keel hangs from it, the name sits above the surface and the promise below.

Do not:

- stretch, rotate, or skew the mark;
- recolour parts of it outside the palette below;
- put the tiled mark on a busy photo;
- add effects (drop shadows, outlines, glows);
- redraw the keel; change it in `source/build.py` so every asset follows.

## Colour

| Token | Hex | Role |
|---|---|---|
| `--keel-ink` | `#0B1A30` | Night sky, tile background, text on light |
| `--keel-deep` | `#0F2A4D` | Raised surfaces on dark, top of the sky gradient |
| `--keel-sea` | `#1E4FD8` | Primary brand blue, water |
| `--keel-sky` | `#38BDF8` | Highlights and links on dark |
| `--keel-foam` | `#F8FAFC` | Horizon, keel, text on dark |
| `--keel-mist` | `#94A3B8` | Secondary text on dark |
| `--keel-slate` | `#475569` | Secondary text on light |
| `--keel-amber` | `#F5B544` | Accent, used sparingly (warnings, one highlight per view) |

The tokens ship as [`tokens.css`](tokens.css) (CSS custom properties) and [`tokens.json`](tokens.json).

Text contrast, WCAG 2.x:

| Text | Background | Ratio | Normal text |
|---|---|---|---|
| foam | sea | 6.34 | pass |
| foam at 85% | sea | 5.02 | pass |
| mist | ink | 6.80 | pass |
| sky | ink | 8.14 | pass |
| slate | white | 7.58 | pass |

## Type

[Inter](https://github.com/rsms/inter) (SIL Open Font License). SemiBold for the name and headings, Regular for body text. The name is always lowercase, `flutter-keel`, with a hyphen and tracking of −2%. In the SVGs the type is converted to outlines, so they render the same without the font installed.

## Regenerating

Every asset comes from one file. To change the keel, a colour, or the banner copy, edit [`source/build.py`](source/build.py), then:

```bash
python3 brand/source/build.py --inter /path/to/Inter/extras/ttf   # SVGs and tokens
brand/source/export-png.sh                                        # PNGs, needs Google Chrome
```

`build.py` needs `fontTools` (`pip install fonttools`) and the Inter release from https://github.com/rsms/inter/releases.
