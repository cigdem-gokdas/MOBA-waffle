# ASSET MANIFEST (Milestone 0b)

All processed images under `assets/images/` are generated from `art_source/` by
`tools/asset_pipeline/process_assets.py`. Do not edit the PNGs by hand: change the script or replace the source JPEG and re-run.

Status: **REAL** = owner's art used essentially as-is, **DERIVED** = owner's art, cropped/background-keyed/resized, **PLACEHOLDER** = generated stand-in, must be replaced.

## Regenerate

```
python3 -I tools/asset_pipeline/process_assets.py      # rebuild assets/images/**
python3 -I tools/asset_pipeline/make_preview.py        # contact sheets -> tools/asset_pipeline/preview/*.jpg
```
Needs Python 3, Pillow, numpy (scipy is used if installed, otherwise a slower pure-python labeller). Placeholder text uses
`/System/Library/Fonts/Supplemental/Arial Unicode.ttf` (falls back to other fonts, then PIL default).
Background removal is border flood fill only (light areas inside objects are never removed). Previews: `tools/asset_pipeline/preview/`
(`*_magenta.jpg` and `*_checker.jpg` show the alpha edges).

## Outputs (54 PNG, RGBA)

| Path | ID | Source (`art_source/`) | Processing | Status |
|---|---|---|---|---|
| `assets/images/customers/customer_01.png` | customer_01 | customer_01.jpeg | Border flood-fill of gray bg (tolerance adapted to bg brightness, white sticker outline kept), 2px erode + 1px feather, crop, height 512, bottom-center on 360x512 | REAL/DERIVED |
| `assets/images/customers/customer_02.png` | customer_02 | customer_02.jpeg | Border flood-fill of gray bg (tolerance adapted to bg brightness, white sticker outline kept), 2px erode + 1px feather, crop, height 512, bottom-center on 360x512 | REAL/DERIVED |
| `assets/images/customers/customer_03.png` | customer_03 | customer_03.jpeg | Border flood-fill of gray bg (tolerance adapted to bg brightness, white sticker outline kept), 2px erode + 1px feather, crop, height 512, bottom-center on 360x512 | REAL/DERIVED |
| `assets/images/customers/customer_04.png` | customer_04 | customer_04.jpeg | Border flood-fill of gray bg (tolerance adapted to bg brightness, white sticker outline kept), 2px erode + 1px feather, crop, height 512, bottom-center on 360x512 | REAL/DERIVED |
| `assets/images/customers/customer_05.png` | customer_05 | customer_05.jpeg | Border flood-fill of gray bg (tolerance adapted to bg brightness, white sticker outline kept), 2px erode + 1px feather, crop, height 512, bottom-center on 360x512 | REAL/DERIVED |
| `assets/images/customers/customer_06.png` | customer_06 | customer_06.jpeg | Border flood-fill of gray bg (tolerance adapted to bg brightness, white sticker outline kept), 2px erode + 1px feather, crop, height 512, bottom-center on 360x512 | REAL/DERIVED |
| `assets/images/customers/customer_07.png` | customer_07 | customer_07.jpeg | Border flood-fill of gray bg (tolerance adapted to bg brightness, white sticker outline kept), 2px erode + 1px feather, crop, height 512, bottom-center on 360x512 | REAL/DERIVED |
| `assets/images/customers/customer_08.png` | customer_08 | customer_08.jpeg | Border flood-fill of gray bg (tolerance adapted to bg brightness, white sticker outline kept), 2px erode + 1px feather, crop, height 512, bottom-center on 360x512 | REAL/DERIVED |
| `assets/images/customers/customer_09.png` | customer_09 | customer_09.jpeg | Border flood-fill of gray bg (tolerance adapted to bg brightness, white sticker outline kept), 2px erode + 1px feather, crop, height 512, bottom-center on 360x512 | REAL/DERIVED |
| `assets/images/customers/customer_10.png` | customer_10 | customer_10.jpeg | Border flood-fill of gray bg (tolerance adapted to bg brightness, white sticker outline kept), 2px erode + 1px feather, crop, height 512, bottom-center on 360x512 | REAL/DERIVED |
| `assets/images/customers/customer_11.png` | customer_11 | customer_11.jpeg | Border flood-fill of gray bg (tolerance adapted to bg brightness, white sticker outline kept), 2px erode + 1px feather, crop, height 512, bottom-center on 360x512 | REAL/DERIVED |
| `assets/images/customers/customer_12.png` | customer_12 | customer_12.jpeg | Border flood-fill of gray bg (tolerance adapted to bg brightness, white sticker outline kept), 2px erode + 1px feather, crop, height 512, bottom-center on 360x512 | REAL/DERIVED |
| `assets/images/customers/customer_13.png` | customer_13 | customer_13.jpeg | Border flood-fill of gray bg (tolerance adapted to bg brightness, white sticker outline kept), 2px erode + 1px feather, crop, height 512, bottom-center on 360x512 | REAL/DERIVED |
| `assets/images/customers/customer_14.png` | customer_14 | customer_14.jpeg | Border flood-fill of gray bg (tolerance adapted to bg brightness, white sticker outline kept), 2px erode + 1px feather, crop, height 512, bottom-center on 360x512 | REAL/DERIVED |
| `assets/images/customers/customer_15.png` | customer_15 | customer_15.jpeg | Border flood-fill of gray bg (tolerance adapted to bg brightness, white sticker outline kept), 2px erode + 1px feather, crop, height 512, bottom-center on 360x512 | REAL/DERIVED |
| `assets/images/customers/customer_16.png` | customer_16 | customer_16.jpeg | Border flood-fill of gray bg (tolerance adapted to bg brightness, white sticker outline kept), 2px erode + 1px feather, crop, height 512, bottom-center on 360x512 | REAL/DERIVED |
| `assets/images/customers/customer_17.png` | customer_17 | customer_17.jpeg | Border flood-fill of gray bg (tolerance adapted to bg brightness, white sticker outline kept), 2px erode + 1px feather, crop, height 512, bottom-center on 360x512 | REAL/DERIVED |
| `assets/images/customers/customer_18.png` | customer_18 | customer_18.jpeg | Border flood-fill of gray bg (tolerance adapted to bg brightness, white sticker outline kept), 2px erode + 1px feather, crop, height 512, bottom-center on 360x512 | REAL/DERIVED |
| `assets/images/machine/machine_open_empty.png` | machine_open_empty | machine_open_empty.jpeg | white bg removed; shared crop box with `machine_open_cooked`; 512x512 canvas, bottom-center | DERIVED |
| `assets/images/machine/machine_open_cooked.png` | machine_open_cooked | machine_open_cooked.jpeg | same as above | DERIVED |
| `assets/images/machine/machine_front_empty.png` | machine_front_empty | derived from `machine/machine_open_cooked.png` | golden waffle on the lower plate covered with the upper plate's grid (flipped, stretched, ellipse-masked) by `do_machine_front_empty()`; the ONLY empty/cooking machine art used in game (front view) | DERIVED |
| `assets/images/machine/machine_closed_cooking.png` | machine_closed_cooking | machine_closed.jpeg | white bg removed, crop, fit 512x512 bottom-center | DERIVED |
| `assets/images/waffle/waffle_cooked.png` | waffle_cooked | machine_open_cooked.jpeg | golden pixels (hue/saturation) of the lower plate -> bbox -> elliptical alpha mask, 400 px wide | DERIVED |
| `assets/images/ui/cup_small.png` | cup_small | cups.jpeg | bg removed, split by connected component, scaled with cup_large (max side 384) | DERIVED |
| `assets/images/ui/cup_large.png` | cup_large | cups.jpeg | same | DERIVED |
| `assets/images/fruits/muz.png` | muz | bin_muz.jpeg | tray kept with dark background, center-crop 16:9, resize 512x288 | DERIVED |
| `assets/images/fruits/cilek.png` | cilek | bin_cilek.jpeg | tray kept with dark background, center-crop 16:9, resize 512x288 | DERIVED |
| `assets/images/fruits/kivi.png` | kivi | bin_kivi.jpeg | tray kept with dark background, center-crop 16:9, resize 512x288 | DERIVED |
| `assets/images/fruits/yaban_mersini.png` | yaban_mersini | bin_yaban_mersini.jpeg | tray kept with dark background, center-crop 16:9, resize 512x288 | DERIVED |
| `assets/images/toppings/pasta_susu.png` | pasta_susu | bin_pasta_susu.jpeg | tray kept with dark background, center-crop 16:9, resize 512x288 | DERIVED |
| `assets/images/toppings/bonibon.png` | bonibon | bin_bonibon.jpeg | tray kept with dark background, center-crop 16:9, resize 512x288 | DERIVED |
| `assets/images/toppings/oreo.png` | oreo | bin_oreo.jpeg | tray kept with dark background, center-crop 16:9, resize 512x288 | DERIVED |
| `assets/images/toppings/cakil_tasi.png` | cakil_tasi | bin_cakil_tasi.jpeg | tray kept with dark background, center-crop 16:9, resize 512x288 | DERIVED |
| `assets/images/toppings/lotus.png` | lotus | bin_lotus.jpeg | tray kept with dark background, center-crop 16:9, resize 512x288 | DERIVED |
| `assets/images/toppings/antep_parca.png` | antep_parca | bin_antep_parca.jpeg | tray kept with dark background, center-crop 16:9, resize 512x288 | DERIVED |
| `assets/images/sauces/cikolata_sos.png` | cikolata_sos | sauces_sheet.jpeg (row1 col1) | bg removed on whole sheet, split by detected empty columns/rows (asserts 2x3), common scale, 160x384 canvas bottom-center | DERIVED |
| `assets/images/sauces/beyaz_cikolata_sos.png` | beyaz_cikolata_sos | sauces_sheet.jpeg (row1 col2) | bg removed on whole sheet, split by detected empty columns/rows (asserts 2x3), common scale, 160x384 canvas bottom-center | DERIVED |
| `assets/images/sauces/visne_sos.png` | visne_sos | sauces_sheet.jpeg (row1 col3) | bg removed on whole sheet, split by detected empty columns/rows (asserts 2x3), common scale, 160x384 canvas bottom-center | DERIVED |
| `assets/images/sauces/karamel_sos.png` | karamel_sos | sauces_sheet.jpeg (row2 col1) | bg removed on whole sheet, split by detected empty columns/rows (asserts 2x3), common scale, 160x384 canvas bottom-center | DERIVED |
| `assets/images/sauces/antep_sos.png` | antep_sos | sauces_sheet.jpeg (row2 col2) | bg removed on whole sheet, split by detected empty columns/rows (asserts 2x3), common scale, 160x384 canvas bottom-center | DERIVED |
| `assets/images/sauces/limon_sos.png` | limon_sos | sauces_sheet.jpeg (row2 col3) | bg removed on whole sheet, split by detected empty columns/rows (asserts 2x3), common scale, 160x384 canvas bottom-center | DERIVED |
| `assets/images/drinks/limonata.png` | limonata | drink_limonata.jpeg | white bg removed; gray bottom-left bar replaced by mirrored right half of cup, then keyed; 320x384 canvas bottom-center | DERIVED |
| `assets/images/drinks/su.png` | su | drink_su.jpeg | bottom 8 px gray line cropped; white bg removed; 320x384 canvas bottom-center | DERIVED |
| `assets/images/drinks/gazoz.png` | gazoz | drink_gazoz.jpeg | white sticker outline/shadow removed (tol 12 + neutral shadow); 320x384 canvas bottom-center | DERIVED |
| `assets/images/drinks/matcha.png` | matcha | drink_matcha.jpeg | 'Yapay zeka ile degistirildi' label removed (mirror fix) then keyed; 320x384 canvas bottom-center | DERIVED |
| `assets/images/drinks/kahve.png` | kahve | drink_kahve.jpeg | off-white bg removed; 320x384 canvas bottom-center | DERIVED |
| `assets/images/drinks/cilekli_limonata.png` | cilekli_limonata | drink_cilekli_limonata.jpeg | gray bottom bar removed (mirror fix) then keyed; 320x384 canvas bottom-center | DERIVED |
| `assets/images/drinks/cay.png` | cay | drink_cay_glass.jpeg | dark bg removed (border flood, lum<45); glass interior above tea stays dark; 320x384 canvas bottom-center | DERIVED |
| `assets/images/drinks/station_kahve.png` | station_kahve | station_kahve.jpeg | white bg removed, max side 384 | DERIVED |
| `assets/images/drinks/station_cay.png` | station_cay | station_cay.jpeg | pink bg removed incl. enclosed pocket inside handle, max side 384 (faint steam partly lost) | DERIVED |
| `assets/images/menu/menu_background.png` | menu_background | menu_background.jpeg | full image, converted to PNG (1376 px wide, no upscale) | REAL |
| `assets/images/toppings/damla_cikolata.png` | damla_cikolata | (generated) | 512x288 brown tray, text PLACEHOLDER Damla Çikolata | PLACEHOLDER |
| `assets/images/toppings/hindistan_cevizi.png` | hindistan_cevizi | (generated) | 512x288 off-white tray, text PLACEHOLDER Hindistan Cevizi | PLACEHOLDER |
| `assets/images/sauces/bitter_sos.png` | bitter_sos | (generated) | 160x384 dark brown bottle drawn in code | PLACEHOLDER |
| `assets/images/ui/mobilab_logo.png` | mobilab_logo | (generated) | 256x256 box 'mobilab logo PLACEHOLDER' | PLACEHOLDER |

Customers canvas 360x512 (anchor bottom-center); machines 512x512; bins 512x288; sauces 160x384; drinks 320x384 (anchor bottom-center).
Note: PLACEHOLDER ids are final; replace the PNG in place (same size) when real art arrives.

## Notes (visual polish pass)

- In game the machine is always the front view: `machine_front_empty.png` (empty + cooking, with a code-drawn batter waffle that browns) and `machine_open_cooked.png`. `machine_open_empty.png` and `machine_closed_cooking.png` are **UNUSED** (kept on disk).
- Toppings/sauces on the waffle and in the order bubbles' mini preview are code-drawn (`lib/game/topping_painters.dart`), no PNGs. If the owner supplies piece sprites later (e.g. `assets/images/overlays/<id>.png`), the per-id painter in that file is the place to wire them in (not implemented yet).

## Source mapping (original in `/Users/cigdemgokdas/Desktop/images` -> `art_source/`)

Customers are numbered by sorting the original names (stem, plain name before ` (1)`, ` (2)` ...).

| Original | art_source |
|---|---|
| `antep fıstığı .jpeg` | `bin_antep_parca.jpeg` |
| `bonibon.jpeg` | `bin_bonibon.jpeg` |
| `çakıl taşı süsleme.jpeg` | `bin_cakil_tasi.jpeg` |
| `çilek.jpeg` | `bin_cilek.jpeg` |
| `kivi.jpeg` | `bin_kivi.jpeg` |
| `lotus süsleme.jpeg` | `bin_lotus.jpeg` |
| `muz.jpeg` | `bin_muz.jpeg` |
| `oreo.jpeg` | `bin_oreo.jpeg` |
| `pasta süsü.jpeg` | `bin_pasta_susu.jpeg` |
| `yaban mersini.jpeg` | `bin_yaban_mersini.jpeg` |
| `waffle kovası.jpeg` | `cups.jpeg` |
| `WhatsApp Image 2026-12-01 at 23.08.25.jpeg` | `customer_01.jpeg` |
| `WhatsApp Image 2026-12-01 at 23.08.25 (1).jpeg` | `customer_02.jpeg` |
| `WhatsApp Image 2026-12-01 at 23.08.25 (2).jpeg` | `customer_03.jpeg` |
| `WhatsApp Image 2026-12-01 at 23.08.25 (3).jpeg` | `customer_04.jpeg` |
| `WhatsApp Image 2026-12-01 at 23.08.25 (4).jpeg` | `customer_05.jpeg` |
| `WhatsApp Image 2026-12-01 at 23.08.26.jpeg` | `customer_06.jpeg` |
| `WhatsApp Image 2026-12-01 at 23.08.26 (1).jpeg` | `customer_07.jpeg` |
| `WhatsApp Image 2026-12-01 at 23.08.26 (2).jpeg` | `customer_08.jpeg` |
| `WhatsApp Image 2026-12-01 at 23.08.26 (3).jpeg` | `customer_09.jpeg` |
| `WhatsApp Image 2026-12-01 at 23.08.26 (4).jpeg` | `customer_10.jpeg` |
| `WhatsApp Image 2026-12-01 at 23.08.26 (5).jpeg` | `customer_11.jpeg` |
| `WhatsApp Image 2026-12-01 at 23.08.26 (6).jpeg` | `customer_12.jpeg` |
| `WhatsApp Image 2026-12-01 at 23.08.26 (7).jpeg` | `customer_13.jpeg` |
| `WhatsApp Image 2026-12-01 at 23.08.26 (8).jpeg` | `customer_14.jpeg` |
| `WhatsApp Image 2026-12-01 at 23.08.27.jpeg` | `customer_15.jpeg` |
| `WhatsApp Image 2026-12-01 at 23.08.27 (1).jpeg` | `customer_16.jpeg` |
| `WhatsApp Image 2026-12-01 at 23.08.27 (2).jpeg` | `customer_17.jpeg` |
| `WhatsApp Image 2026-12-01 at 23.08.27 (3).jpeg` | `customer_18.jpeg` |
| `WhatsApp Image 2026-12-01 at 22.29.37.jpeg` | `drink_cay_glass.jpeg` |
| `çilekli limonata.jpeg` | `drink_cilekli_limonata.jpeg` |
| `gazoz.jpeg` | `drink_gazoz.jpeg` |
| `kahve.jpeg` | `drink_kahve.jpeg` |
| `limonata.jpeg` | `drink_limonata.jpeg` |
| `matcha.jpeg` | `drink_matcha.jpeg` |
| `su.jpeg` | `drink_su.jpeg` |
| `WhatsApp Image 2026-12-01 at 22.29.57.jpeg` | `machine_closed.jpeg` |
| `waffle makinesi dolu.jpeg` | `machine_open_cooked.jpeg` |
| `waffle makinesi boş .jpeg` | `machine_open_empty.jpeg` |
| `ana ekran şablon.jpeg` | `menu_background.jpeg` |
| `giriş ekranı buton şablon.jpeg` | `ref_main_menu.jpeg` |
| `setting şablon.jpeg` | `ref_settings.jpeg` |
| `dükkan içi şablon.jpeg` | `ref_shop_layout.jpeg` |
| `soslar.jpeg` | `sauces_sheet.jpeg` |
| `çaydanlık.jpeg` | `station_cay.jpeg` |
| `kahve makinesi.jpeg` | `station_kahve.jpeg` |

## MISSING assets (plan section 4)

- Damla çikolata tray, Hindistan cevizi tray (placeholders), Bitter çikolata sauce bottle (placeholder)
- Waffle topping overlay sprites (fruit slices, sprinkles, etc. on the waffle) - to be drawn in code for now
- Sauce drizzle overlays
- Shop background, counter, drink fridge, batter bowl (to be flat-colour placeholders / drawn in code; `ref_shop_layout.jpeg` is layout reference only)
- Customer expressions (happy/angry) and "eating, mouth with chocolate" images
- mobilab logo (placeholder), Flutter logo (FlutterLogo widget), Turkish flag (drawn in code)
- Audio: SFX and music
- App icon
- Not needed: money icon, buttons, receipt, timer (drawn by Flutter/Flame)

## Style consistency notes

- Trays/bins: semi-realistic painterly on dark metal pan (background kept).
- Drinks: flat cartoon with thick outlines; gazoz is a sticker-style can with a Uludag logo.
- Tea glass (`cay.png`): photographic/3D-ish glossy style, clashes with flat drinks; the glass above the tea level is dark (the original photo background seen through it).
- Teapot station: pastel hand-drawn style; coffee machine: flat vector. Faint steam of the teapot is mostly lost by keying.
- Customers: chibi sticker style with white outline and a soft gray sticker shadow remnant on some (barely visible).
- Sauce bottles and machines/cups: flat cartoon.
- AI-generated sources: `matcha` and `limonata`/`çilekli limonata` carried editor overlays, removed by the pipeline.

## Trademark / licensing note

`drinks/gazoz.png` shows the Uludag logo; tray images show Oreo and Lotus (Biscoff) products and names. They are used as-is by owner
decision. This is a risk if the game is published to app stores; replace with generic art before a store release.

## Reference-only sources (not processed)
`ref_shop_layout.jpeg`, `ref_main_menu.jpeg`, `ref_settings.jpeg`.
