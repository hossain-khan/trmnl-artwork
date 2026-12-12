# Daily Museum Artwork for TRMNL

> **Adaptive, modern, museum-grade daily art for ePaper — pairing timeless public-domain masterpieces with a delightful, user-configurable gallery UI.**

**Daily Museum Artwork** is a [TRMNL](https://trmnl.com) plugin built on **[TRMNL Framework 3.4](https://trmnl.com/framework/docs/3.4)** that turns any TRMNL display (OG, TRMNL X, Frame, color & grayscale, landscape & portrait) into a quiet, thoughtfully framed daily art gallery.

While showing daily museum art isn't a new idea, this plugin focuses on delivering the **best possible ePaper presentation**: crisp Floyd-Steinberg dithering (`image-dither`), balanced gallery typography, zero visual clutter, full responsiveness across all four mashup views, and flexible layout controls so you can showcase each piece the way you prefer.

## Powered by Open-Access Daily Art API

Data and cached public-domain images are served by [`artwork.gohk.xyz`](https://artwork.gohk.xyz/openapi.json) using strict daily rotation (one curated masterpiece per UTC day):

- **The Metropolitan Museum of Art** (`met`)
- **The Cleveland Museum of Art** (`cma`)
- **Victoria and Albert Museum** (`vam`)

## Configurable Gallery Experience

Customize the presentation in your TRMNL plugin settings (`src/settings.yml`):

| Setting | Options | Description |
|---|---|---|
| **Museum Collection** (`museum_source`) | `all`, `met`, `cma`, `vam` | Rotate across all museums daily or pin a single collection |
| **Gallery Layout Style** (`layout_style`) | `gallery_split`, `museum_placard`, `minimalist` | Switch between side-by-side artwork + curatorial placard, large framed artwork + bottom caption strip, or full-frame minimalist focus |
| **Preferred Orientation** (`image_orientation`) | `any`, `landscape`, `portrait` | Match artwork aspect ratio to your mounted screen |
| **Image Fit Mode** (`image_fit`) | `contain`, `cover` | Fit the whole piece without cropping or fill the frame edge-to-edge |
| **Show Curatorial Details** (`show_details`) | `true` / `false` | Toggle medium, culture, department, and floating caption metadata |
| **Show Bottom Title Bar** (`show_title_bar`) | `true` / `false` | Toggle the museum attribution bar along the bottom edge |

## Adaptive Across Every View & Device

All four TRMNL view templates adapt cleanly across **TRMNL OG** (1-bit/2-bit), **TRMNL OG BWRY** (4-color), **TRMNL X / V2** (4-bit grayscale), and **TRMNL Frame** (`2560×1440`, 6-color), in both **landscape** and **portrait** orientations:

| Template | Viewport (OG) | Adaptation |
|---|---|---|
| [`src/full.liquid`](src/full.liquid) | `800×480` (`1040×780` X) | Full gallery presentation; `gallery_split` stacks vertically in portrait |
| [`src/half_horizontal.liquid`](src/half_horizontal.liquid) | `800×240` | Wide horizontal strip with framed print + concise placard |
| [`src/half_vertical.liquid`](src/half_vertical.liquid) | `400×480` | Tall museum poster layout with artwork above curatorial card |
| [`src/quadrant.liquid`](src/quadrant.liquid) | `400×240` | Compact postcard; stacks vertically on narrow portrait quadrants |

See [`tests/LAYOUT_TESTS.md`](tests/LAYOUT_TESTS.md) for the full 160-render visual test gallery across devices, orientations, and edge cases.

## Local Development & Verification

Prerequisites: **Docker** (via [`bin/trmnlp`](bin/trmnlp)) or Ruby 4.0+ (`gem install trmnl_preview`).

```bash
# Live-reload preview at http://localhost:4567
./bin/trmnlp serve

# Run all 36 official TRMNL static lint checks
./bin/trmnlp lint

# Run headless Firefox RSpec suite (261 checks across OG, BWRY, X, Frame, portrait, dark mode)
./bin/trmnlp test --report report

# Regenerate tests/LAYOUT_TESTS.md visual gallery
npm run layout:report

# Render static HTML + palette-accurate PNG screenshots into _build/
./bin/trmnlp build --png
npm run build:color    # 4-color BWRY (color-4bwry)
npm run build:frame    # TRMNL Frame (2560x1440, color-6a)
```

## Roadmap / Upcoming Enhancements

- Optional built-in QR code (`qr_code` Liquid filter) linking directly to the museum's `sourceUrl`
- Configurable frame / gallery mat border styles
- Custom `512×512` marketplace artwork icon ([`assets/icon.svg`](assets/icon.svg) & [`assets/icon.png`](assets/icon.png))

## License

MIT — see [`LICENSE`](LICENSE).
