# SIMS — Logo Guidelines (one page)

## 1. The logo
- **Idea — Rack S**: an S built from three shelves. The shelves are joined by alternating turns and their ends are cut flush, so the letter S and the rack that holds the kit become one compact mark. The light rises from the bottom shelf to the top one: Scitech navy at the base, bright blue at the top. SIMS is an endorsed Scitech sub-brand.
- **Construction** (256 grid): shelves 38 units thick on a 65-unit pitch; turns are half-ellipses (outer 54 × 51.5, inner 12 × 13.5) that overshoot the flat ends by 2 units; the turn stems (42) are about 10 % heavier than the shelves so the horizontals look equal. The small cut uses 34-unit shelves and 33-unit slots.
- **Two expressions**:
  - **Flat** (everywhere): full colour (three flat steps), navy, black or white. This is the logo.
  - **Glow** (screens only, on the dark Night tile): the three bands lit blue → cyan with a specular highlight and a soft halo. It is the app-icon expression, not a second logo.
- **Versions**: horizontal lockup (primary) · stacked lockup · symbol · small-size symbol · glow app icon. There is no separate wordmark-only file. The "SIMS" wordmark is Poppins ExtraBold outlined to paths.

| Use | File (`assets/brand/`) |
|---|---|
| Full colour on light surfaces | `sims-symbol.svg`, `sims-horizontal.svg`, `sims-stacked.svg` |
| On navy or dark surfaces (thinned 1/256 for irradiation) | `sims-symbol-white.svg`, `sims-horizontal-white.svg`, `sims-stacked-white.svg` |
| One-colour navy / black | `*-navy.svg`, `*-black.svg` |
| 24 px and below | `sims-symbol-small.svg`, `sims-symbol-small-white.svg` |
| Glow app icon (Night tile) | `sims-icon-glow.svg`; 40 px and below `sims-icon-glow-small.svg` |
| Glow mark without tile | `sims-symbol-glow.svg` (on Night / dark), `sims-symbol-glow-light.svg` (on a light plate, deeper bands) |
| Flutter (raster) | `sims-symbol.png` (1024 × 883, glow on a light plate, used by the splash), `sims-symbol-white.png` (1024 × 883, pure white + alpha, tinted in code), `sims-symbol-small.png` (256 × 221) |
| Old Kit Case identity | `archive/kit-case/` (do not use) |
| Concept round v2 (A Rack S, B Borrowed Arc, C Keeper) | `concepts/v2/` |

## 2. Clear space
Keep a clear zone of **1 × X** on all sides, where **X** is the thickness of one shelf (38/168 of the symbol height, about ¼ of it). In the lockups the gap between symbol and wordmark is 48 units (≈ 1.25 X) and scales with the logo. Never use a fixed distance.

## 3. Minimum size
| Version | Screen | Print |
|---|---|---|
| Horizontal lockup | 96 px wide | 25 mm wide |
| Stacked lockup | 48 px wide | 15 mm wide |
| Symbol (master) | 25 px | 7 mm |
| Small-size symbol | 16–24 px (favicon, small icons) | 5 mm |
| Glow app icon | 41 px and up; `sims-icon-glow-small.svg` at 40 px and below | screens only |

## 4. Colour
| Name | HEX | RGB | CMYK* | Role |
|---|---|---|---|---|
| Navy Scitech | `#0F2C59` | 15 44 89 | 83 51 0 65 | bottom shelf, wordmark, one-colour logo |
| Cobalt | `#1E4FC0` | 30 79 192 | 84 59 0 25 | middle shelf (full colour) |
| Signal Blue | `#2E7CF6` | 46 124 246 | 81 50 0 4 | top shelf (full colour) |
| Night | `#0B1220` | 11 18 32 | 66 44 0 87 | app-icon tile, launcher background, Android splash, PWA background |
| White | `#FFFFFF` | 255 255 255 | 0 0 0 0 | reversed logo |

Glow ramp (screen only, RGB): bottom `#1E4FD8 → #2C64EE`, middle `#2F86F5 → #3AA2F8`, top `#45C4F6 → #B4F3FD`, halo `#3B82F6`, tile gradient `#141D34 → #05080F`. The light-plate glow uses `#1E3A8A → #1D4ED8`, `#2563EB → #3B82F6`, `#0B93D6 → #38BDF8`.

\*CMYK values are straight conversions, not proofed. Match Pantone on a printed proof before any print run.

Contrast: navy on white 13.8:1 · Cobalt on white 7.2:1 · Signal Blue on white 3.9:1 (the lightest part of the full-colour mark still clears 3:1) · navy on sky `#D2E4FF` 10.7:1 · white on Night 18.7:1 · white on navy 13.8:1. Glow on Night: top band 9.3:1, bottom band 2.8:1 (the halo carries the edge, which is why the glow stays on the tile).

**Approved logo/background pairs**: full colour on white, `#F5F7FB` or sky `#D2E4FF` · navy or black one-colour on white · white on navy, Night or black · glow only on the Night tile.
**Not approved**: the full-colour logo on navy or Night (the navy shelf disappears; use white). On photos, use the white or navy version on a calm area, or the glow app icon as a tile.

## 5. The glow expression (rules)
- The shine lives **only** on the dark Night tile and the app surfaces that stand in for it: launcher icons, Android/iOS/PWA splash and icons, the in-app splash plate (`sims-symbol.png`). Everywhere else (headers, documents, print, merch, signage) use the flat mark.
- The glow is built from gradients and layered translucent shapes, never SVG filters, so it renders the same everywhere. Don't redraw it with blur or drop-shadow effects.
- Light always comes from the top: brightest band on top, specular highlight on the top third. Don't flip, rotate or recolour the ramp.
- The flat mark must always stand on its own; never use the glow to rescue a size or background where the flat mark fails (use the small cut instead).

## 6. Typography
- Wordmark: Poppins ExtraBold, outlined (supplied as artwork). App UI: Poppins (Regular/Medium/SemiBold/Bold).
- Licence: Poppins is SIL Open Font License 1.1 (`assets/fonts/Poppins-OFL.txt`), which allows logo use.

## 7. Platform icons (generated by the brand build)
- Android: legacy `mipmap-*/ic_launcher.png` (rounded Night tile with the glow mark). Adaptive `mipmap-anydpi-v26/ic_launcher.xml` uses `@color/ic_launcher_background` (Night `#0B1220`), the glow mark `ic_launcher_foreground` (42 dp wide, inside the 66 dp safe zone) and the flat white `ic_launcher_monochrome` for themed icons.
- Android splash: `drawable-*/splash_icon.png` (glow mark, 102 dp wide inside the 160 dp circle) on `@color/splash_background` (Night) for Android 12+ (`values-v31`, `values-night-v31`) and the pre-12 `launch_background.xml`.
- Web: `favicon.png` (small cut on the Night tile), `Icon-192/512` (rounded Night tile), `Icon-maskable-*` (full-bleed Night, mark inside the 80 % safe circle); `manifest.json` background is Night, theme colour stays navy.
- iOS: `AppIcon.appiconset` is the full-bleed Night tile with the glow mark, no alpha; icons 40 px and smaller use the small cut.

## 8. Don'ts
Don't stretch, squash or rotate the logo. Don't separate, reorder or recolour the three shelves outside the palette. Don't put the glow on light backgrounds, print, documents or merch, and don't add other shadows, outlines or effects. Don't round the flush shelf ends or close the slots. Don't use the master symbol below 25 px; use the small cut. Don't rearrange or resize the parts of a lockup. Don't place the logo on a busy background without a container. Don't recreate the wordmark by typing "SIMS" in a font.

## 9. Contact
Master files are in `assets/brand/` (SVG masters) and `assets/brand/kit/` (presentation, overview, test sheet). A trademark search has not been done; do one before external use.
