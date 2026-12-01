#!/usr/bin/env python3
"""Builds contact sheets (assets composited on magenta/checker) so alpha edges
can be reviewed.  Run: python3 -I tools/asset_pipeline/make_preview.py"""
import os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
IMG = os.path.join(ROOT, "assets", "images")
OUT = os.path.join(ROOT, "tools", "asset_pipeline", "preview")

GROUPS = {
    "customers": ["customers/customer_%02d.png" % i for i in range(1, 19)],
    "machines_cups": ["machine/machine_open_empty.png", "machine/machine_open_cooked.png",
                      "machine/machine_closed_cooking.png", "waffle/waffle_cooked.png",
                      "ui/cup_small.png", "ui/cup_large.png", "ui/mobilab_logo.png"],
    "bins": ["fruits/%s.png" % n for n in ("muz", "cilek", "kivi", "yaban_mersini")] +
            ["toppings/%s.png" % n for n in ("pasta_susu", "bonibon", "oreo", "cakil_tasi", "lotus",
                                             "antep_parca", "damla_cikolata", "hindistan_cevizi")],
    "sauces_drinks": ["sauces/%s.png" % n for n in ("cikolata_sos", "beyaz_cikolata_sos", "visne_sos",
                                                     "karamel_sos", "antep_sos", "limon_sos", "bitter_sos")] +
                     ["drinks/%s.png" % n for n in ("limonata", "su", "gazoz", "matcha", "kahve",
                                                    "cilekli_limonata", "cay", "station_kahve", "station_cay")],
    "menu": ["menu/menu_background.png"],
}


def checker(size, s=16):
    im = Image.new("RGB", size, (200, 200, 200))
    d = ImageDraw.Draw(im)
    for y in range(0, size[1], s):
        for x in range(0, size[0], s):
            if (x // s + y // s) % 2:
                d.rectangle((x, y, x + s - 1, y + s - 1), fill=(150, 150, 150))
    return im


def sheet(paths, name, cell=(300, 380), cols=6, bgs=("magenta", "checker")):
    for bgname in bgs:
        rows = (len(paths) + cols - 1) // cols
        sh = Image.new("RGB", (cols * cell[0], rows * cell[1]), (255, 0, 255))
        for i, p in enumerate(paths):
            full = os.path.join(IMG, p)
            if not os.path.exists(full):
                continue
            im = Image.open(full).convert("RGBA")
            bg = Image.new("RGB", cell, (255, 0, 255)) if bgname == "magenta" else checker(cell)
            t = im.copy()
            t.thumbnail((cell[0] - 8, cell[1] - 22))
            bg.paste(t, ((cell[0] - t.size[0]) // 2, cell[1] - 20 - t.size[1]), t)
            ImageDraw.Draw(bg).text((4, cell[1] - 16), "%s %dx%d" % (os.path.basename(p), *im.size), fill=(0, 0, 0))
            sh.paste(bg, ((i % cols) * cell[0], (i // cols) * cell[1]))
        os.makedirs(OUT, exist_ok=True)
        sh.save(os.path.join(OUT, "%s_%s.jpg" % (name, bgname)), quality=88)


if __name__ == "__main__":
    sheet(GROUPS["customers"], "customers", (240, 380), 6)
    sheet(GROUPS["machines_cups"], "machines_cups", (340, 380), 4)
    sheet(GROUPS["bins"], "bins", (340, 220), 4)
    sheet(GROUPS["sauces_drinks"], "sauces_drinks", (200, 340), 8)
    sheet(GROUPS["menu"], "menu", (960, 560), 1, bgs=("magenta",))
