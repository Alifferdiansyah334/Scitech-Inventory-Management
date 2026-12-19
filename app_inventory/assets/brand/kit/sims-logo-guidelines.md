# SIMS — Logo Guidelines (one page)

## 1. The logo
- **Idea — Folded Prism**: three congruent 45° geometric parallelogram facets alternating (`/` `\` `/`) in 3D space. Together they form an abstract folded **S** ribbon and a modular three-tier equipment rack in a single, razor-sharp geometric mark. The light rises from the bottom facet to the top one: Scitech navy at the base, cobalt in the middle, bright blue at the top. SIMS is an endorsed Scitech sub-brand.
- **Construction** (256 grid, symbol 168 × 200 centred on `(128, 128)`, 27 anchor points, 100/100 SVG audit): three 60-unit-high parallelograms with 108-unit horizontal edges and exact 45° diagonal sides (`dx = 60, dy = 60`), separated by 10-unit horizontal negative-space channels (`y = 28..88, 98..158, 168..228`). Outer obtuse corners use `r = 14` circular arcs; acute 45° tips use `r = 10` arcs. The reversed white cut is thinned by 1 unit on each edge (12-unit channels) to compensate for irradiation on dark backgrounds. The small-size cut uses 56-unit-high facets and 16-unit channels (`y = 28..84, 100..156, 172..228`) so the gaps stay crisp down to 16 px.
- **Two expressions**:
  - **Flat** (everywhere): full colour (three flat steps), navy, black or white. This is the master logo.
  - **Planar Glow** (screens only, on the dark Night tile): the three angled planes lit with clean directional linear gradients from ice-cyan at the top canopy (`#38BDF8 → #E0F2FE`), electric blue in the middle (`#3B82F6 → #2563EB`), to deep royal at the base (`#1E3A8A → #2563EB`). No blur filters or fake neon halos.
- **Versions**: horizontal lockup (primary) · stacked lockup · symbol · small-size symbol · dark-tile app icon. There is no separate wordmark-only file. The "SIMS" wordmark is Poppins ExtraBold outlined to paths.

| Use | File (`assets/brand/`) |
|---|---|
| Full colour on light surfaces | `sims-symbol.svg`, `sims-horizontal.svg`, `sims-stacked.svg` |
| On navy or dark surfaces (thinned for irradiation) | `sims-symbol-white.svg`, `sims-horizontal-white.svg`, `sims-stacked-white.svg` |
| One-colour navy / black | `*-navy.svg`, `*-black.svg` |
| 24 px and below | `sims-symbol-small.svg`, `sims-symbol-small-white.svg` |
| Planar glow app icon (Night tile) | `sims-icon-glow.svg`; 40 px and below `sims-icon-glow-small.svg` |
| Planar glow mark without tile | `sims-symbol-glow.svg` (on Night / dark), `sims-symbol-glow-light.svg` (on a light plate, deeper bands) |
| Flutter (raster) | `sims-symbol.png` (1024 × 1024, light-plate planar gradient), `sims-symbol-glow.png` (768 × 768, dark-surface planar gradient used by the splash on `#141E36`), `sims-symbol-white.png` (1024 × 1024, pure white + alpha, tinted in code), `sims-symbol-small.png` (256 × 256) |

## 2. Clear space
Keep a clear zone of **1 × X** on all sides, where **X** is the height of one facet (60/200 of the symbol height, about 30 % of it). In the lockups the gap between symbol and wordmark scales proportionally with the logo. Never use a fixed distance.

## 3. Minimum size
| Version | Screen | Print |
|---|---|---|
| Horizontal lockup | 96 px wide | 25 mm wide |
| Stacked lockup | 48 px wide | 15 mm wide |
| Symbol (master) | 25 px | 7 mm |
| Small-size symbol | 16–24 px (favicon, small icons) | 5 mm |
| App icon (Night tile) | 41 px and up; `sims-icon-glow-small.svg` at 40 px and below | screens only |

## 4. Colour
| Name | HEX | RGB | CMYK* | Role |
|---|---|---|---|---|
| Navy Scitech | `#0F2C59` | 15 44 89 | 83 51 0 65 | bottom facet, wordmark, one-colour logo |
| Cobalt | `#1E4FC0` | 30 79 192 | 84 59 0 25 | middle facet (full colour) |
| Signal Blue | `#2E7CF6` | 46 124 246 | 81 50 0 4 | top facet (full colour) |
| Night | `#0B1220` | 11 18 32 | 66 44 0 87 | app-icon tile, launcher background, Android splash, PWA background |
| White | `#FFFFFF` | 255 255 255 | 0 0 0 0 | reversed logo |

Planar glow ramp (screen only, RGB): bottom `#1E3A8A → #2563EB`, middle `#3B82F6 → #2563EB`, top `#38BDF8 → #E0F2FE`, tile gradient `#131C31 → #070B14`. The light-plate planar ramp uses `#0F2C59 → #1D4ED8`, `#2563EB → #3B82F6`, `#0B93D6 → #38BDF8`.

\*CMYK values are straight conversions, not proofed. Match Pantone on a printed proof before any print run.

**Approved logo/background pairs**: full colour on white, `#F5F7FB` or sky `#D2E4FF` · navy or black one-colour on white · white on navy, Night or black · planar glow on the Night tile.
**Not approved**: the full-colour logo on navy or Night (the navy facet disappears; use white or the planar glow).

## 5. Typography
- Wordmark: Poppins ExtraBold, outlined (supplied as artwork). App UI: Poppins (Regular/Medium/SemiBold/Bold).
- Licence: Poppins is SIL Open Font License 1.1 (`assets/fonts/Poppins-OFL.txt`), which allows logo use.

## 6. Platform icons
- Android: legacy `mipmap-*/ic_launcher.png` (rounded Night tile with the planar glow mark). Adaptive `mipmap-anydpi-v26/ic_launcher.xml` uses `@color/ic_launcher_background` (Night `#0B1220`), the planar glow mark `ic_launcher_foreground` (inside the 66 dp safe zone) and the flat white `ic_launcher_monochrome` for themed icons.
- Android splash: `drawable-*/splash_icon.png` on `@color/splash_background` (Night) for Android 12+ and pre-12 `launch_background.xml`.
- Web: `favicon.png` (small cut on the Night tile), `Icon-192/512` (rounded Night tile), `Icon-maskable-*` (full-bleed Night, mark inside the 80 % safe circle); `manifest.json` background is Night.
- iOS: `AppIcon.appiconset` is the full-bleed Night tile with the planar glow mark; icons 40 px and smaller use the small cut.

## 7. Don'ts
Don't stretch, squash, rotate or change the 45° angle of the facets. Don't separate, reorder or recolour the three facets outside the palette. Don't add drop shadows, neon blur halos, outlines or cartoon elements. Don't close the 10-unit channels between facets. Don't use the master symbol below 25 px; use the small cut. Don't recreate the wordmark by typing "SIMS" in a font.
