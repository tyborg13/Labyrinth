# ach-01b image run r0: achievement icon style lock (frame + four subjects)

Use your built-in image generation tool (real image generation, not code drawing). Make five separate images, one
generation per file. Do NOT draw, composite, recolour, resize, key out, regrid or edit any image with code, scripts or
image libraries: save each raw generated image exactly as generated, and report the path of each raw output file.

## Look (all five)
Pixel art in the same hand, palette and material as the reference icons and portraits (`ref_icon_*.png`,
`ref_portrait_*.png`, shown enlarged with nearest-neighbour scaling so you can see the pixels): chunky square pixels,
a dark outline, a limited palette of muted earthy tones with saturated accents only on the light source (ember orange,
gold, pale cold violet), soft painterly shading built from pixel clusters, no gradients finer than the pixel grid, no
anti-aliased smooth edges, no glossy or 3D-rendered look. Each image is 1024x1024 and reads as a 128x128 pixel sprite
scaled up 8x: every visible pixel is an 8x8 block on one shared grid. Dark, grave mood; nothing cute or cheerful. No
text, letters, numerals or runes anywhere.

## Files
1. `frame.png` — a square achievement plaque filling the whole 1024x1024 image: a dark weathered stone border about 64
   px (8 grid pixels) wide with slightly chipped corners; one thin warm ember-gold hairline just inside the stone; the
   inner field deep near-black with a faint cold violet glow toward the centre. Nothing else in the field. No laurels,
   stars, gems or ornaments that read as a rank.
2. `escape.png` — the subject only, on a perfectly flat #00FF00 background (no shadow, no glow onto the green, nothing
   touching the edges, subject within the central 860x860): a small dark hooded figure seen from behind, stepping out
   through a heavy stone archway into pale dawn light; darkness and stone around the arch.
3. `overkill.png` — subject only, flat #00FF00 as above: a heavy iron warhammer head smashing down into an oversized
   jagged starburst of impact light and stone chips.
4. `every_element.png` — subject only, flat #00FF00: five small element sigils in a ring around a plain round stone,
   each sigil in the same hand as `ref_icon_element_fire.png` and `ref_icon_element_ice.png`: a flame (fire), a
   snowflake crystal (ice), a forked bolt (lightning), a curl of wind (air), a cracked rock (earth).
5. `daily_descent.png` — subject only, flat #00FF00: a weathered stone sundial at dawn, the gnomon's shadow falling on
   one carved mark, a faint warm light on one side.

Each subject must read clearly by silhouette when the image is shrunk to 64x64.
