#!/usr/bin/env python3
"""MOBA WAFFLE asset pipeline.

Deterministically regenerates every processed image under ``assets/images/``
from the JPEG sources in ``art_source/``.

Run from anywhere:   python3 -I tools/asset_pipeline/process_assets.py
Requires Pillow and numpy.  scipy is used for connected-component labelling
when available (a slower pure-python fallback is included).

Outputs are RGBA PNGs.  Background removal is ALWAYS "border flood fill":
only pixels that are (a) close to the sampled background colour and (b)
connected to the image border are made transparent, so light areas inside
objects (cup highlights, bottle glare ...) are never eaten.
"""
import os
import sys
from collections import deque

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

try:  # optional, only speeds up labelling
    from scipy import ndimage as _ndi
except Exception:  # pragma: no cover
    _ndi = None

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(ROOT, "art_source")
OUT = os.path.join(ROOT, "assets", "images")

FONT_CANDIDATES = [
    "/System/Library/Fonts/Supplemental/Arial Unicode.ttf",
    "/System/Library/Fonts/Supplemental/Arial.ttf",
    "/Library/Fonts/Arial Unicode.ttf",
    "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
    "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
]


# --------------------------------------------------------------------------
# generic helpers
# --------------------------------------------------------------------------
def load(name):
    return Image.open(os.path.join(SRC, name + ".jpeg")).convert("RGB")


def save(im, rel):
    path = os.path.join(OUT, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im.convert("RGBA").save(path, "PNG", optimize=True)
    print("wrote", rel, im.size)


def label(mask):
    """Connected components (4-neighbourhood). Returns (labels, n)."""
    if _ndi is not None:
        return _ndi.label(mask)
    h, w = mask.shape
    lab = np.zeros((h, w), np.int32)
    n = 0
    for y in range(h):
        for x in range(w):
            if mask[y, x] and lab[y, x] == 0:
                n += 1
                lab[y, x] = n
                dq = deque([(y, x)])
                while dq:
                    cy, cx = dq.popleft()
                    for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
                        if 0 <= ny < h and 0 <= nx < w and mask[ny, nx] and lab[ny, nx] == 0:
                            lab[ny, nx] = n
                            dq.append((ny, nx))
    return lab, n


def border_connected(cand):
    lab, n = label(cand)
    if n == 0:
        return np.zeros_like(cand)
    edge = np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]])
    ids = np.unique(edge)
    ids = ids[ids > 0]
    return np.isin(lab, ids)


def border_median(arr):
    b = np.concatenate([arr[0], arr[-1], arr[:, 0], arr[:, -1]])
    return np.median(b, axis=0)


def fill_small_holes(fg, max_frac):
    """Fill transparent holes of ``fg`` smaller than max_frac * fg area."""
    lab, n = label(~fg)
    if n == 0:
        return fg
    sizes = np.bincount(lab.ravel())
    limit = max_frac * fg.sum()
    edge = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]])))
    out = fg.copy()
    for i in range(1, n + 1):
        if i not in edge and sizes[i] < limit:
            out[lab == i] = True
    return out


def keep_big_components(fg, min_frac=0.01):
    lab, n = label(fg)
    if n <= 1:
        return fg
    sizes = np.bincount(lab.ravel())
    sizes[0] = 0
    keep = [i for i in range(1, n + 1) if sizes[i] >= min_frac * sizes.max()]
    return np.isin(lab, keep)


def make_alpha(fg, erode=1, feather=0.8):
    a = Image.fromarray((fg * 255).astype(np.uint8), "L")
    for _ in range(erode):
        a = a.filter(ImageFilter.MinFilter(3))
    if feather:
        a = a.filter(ImageFilter.GaussianBlur(feather))
    return a


def remove_bg(img, tol=18, ref=None, trim=0, dark_extra=0, chroma_max=14,
              pockets=0.0, pocket_tol=None, min_comp=0.01, erode=1, feather=0.8,
              hole_fill=0.0, paint=None, ref_box=None):
    """Border-connected background removal -> RGBA image.

    tol        max per-channel distance to the background colour
    dark_extra additionally treat NEUTRAL (low-chroma) pixels up to this much
               darker than the background as background (drop shadows)
    pockets    if > 0: also remove enclosed bg-coloured pockets smaller than
               this fraction of the foreground (uses pocket_tol)
    trim       pixels cut from every side first (kills JPEG edge lines)
    paint      list of (x0,y0,x1,y1) rectangles (source px) painted with the
               background colour before keying (watermark / bar removal)
    """
    if trim:
        w, h = img.size
        img = img.crop((trim, trim, w - trim, h - trim))
    arr = np.asarray(img).astype(np.int32)
    if ref is None:
        ref = border_median(arr)
    ref = np.asarray(ref, dtype=np.float64)
    if paint:
        arr = arr.copy()
        for (x0, y0, x1, y1) in paint:
            arr[y0:y1, x0:x1] = ref.astype(np.int32)
        img = Image.fromarray(arr.astype(np.uint8), "RGB")
    d = np.abs(arr - ref).max(axis=2)
    cand = d <= tol
    if dark_extra:
        lum = arr.mean(axis=2)
        chroma = arr.max(axis=2) - arr.min(axis=2)
        cand |= (lum < ref.mean()) & (lum >= ref.mean() - dark_extra) & (chroma <= chroma_max)
    bg = border_connected(cand)
    if pockets:
        ptol = pocket_tol if pocket_tol is not None else tol
        pcand = (d <= ptol) & ~bg
        lab, n = label(pcand)
        if n:
            sizes = np.bincount(lab.ravel())
            lim = pockets * (~bg).sum()
            for i in range(1, n + 1):
                if sizes[i] < lim:
                    bg[lab == i] = True
    fg = ~bg
    fg = keep_big_components(fg, min_comp)
    if hole_fill:
        fg = fill_small_holes(fg, hole_fill)
    alpha = make_alpha(fg, erode, feather)
    out = img.convert("RGBA")
    out.putalpha(alpha)
    return out


def bbox_of(im, thr=8):
    a = np.asarray(im.getchannel("A"))
    ys, xs = np.where(a > thr)
    return (int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1)


def crop_content(im, bbox=None):
    return im.crop(bbox or bbox_of(im))


def scale_to(im, scale):
    w, h = im.size
    return im.resize((max(1, round(w * scale)), max(1, round(h * scale))), Image.LANCZOS)


def on_canvas(im, cw, ch, scale=None, soft_alpha=0.6):
    """Place bottom-centred on a transparent cw x ch canvas. If scale is None
    the content is scaled to fit (cw, ch)."""
    w, h = im.size
    if scale is None:
        scale = min(cw / w, ch / h)
    im = scale_to(im, scale)
    if soft_alpha:
        a = im.getchannel("A").filter(ImageFilter.GaussianBlur(soft_alpha))
        im = im.copy()
        im.putalpha(a)
    cv = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    x = (cw - im.size[0]) // 2
    y = ch - im.size[1]
    cv.paste(im, (x, y), im)
    return cv


def center_crop_aspect(img, aspect):
    w, h = img.size
    if w / h > aspect:
        nw = round(h * aspect)
        x = (w - nw) // 2
        return img.crop((x, 0, x + nw, h))
    nh = round(w / aspect)
    y = (h - nh) // 2
    return img.crop((0, y, w, y + nh))


def get_font(size):
    for p in FONT_CANDIDATES:
        if os.path.exists(p):
            try:
                return ImageFont.truetype(p, size)
            except Exception:
                pass
    return ImageFont.load_default()


def draw_centered(d, box, text, font, fill):
    x0, y0, x1, y1 = box
    bb = d.multiline_textbbox((0, 0), text, font=font, align="center", spacing=4)
    tw, th = bb[2] - bb[0], bb[3] - bb[1]
    d.multiline_text(((x0 + x1 - tw) / 2 - bb[0], (y0 + y1 - th) / 2 - bb[1]), text,
                     font=font, fill=fill, align="center", spacing=4)


# --------------------------------------------------------------------------
# customers
# --------------------------------------------------------------------------
CUSTOMER_W, CUSTOMER_H = 360, 512


def do_customers():
    for i in range(1, 19):
        name = "customer_%02d" % i
        img = load(name)
        arr = np.asarray(img).astype(int)
        bg = border_median(arr)
        # keep the white sticker outline: tolerance must stay below the
        # distance between background and white.  Light backgrounds
        # (customer_02, ~237) need a very small tolerance.
        gap = 255 - float(np.median(bg))
        tol = int(max(6, min(22, gap * 0.45)))
        im = remove_bg(img, tol=tol, trim=4, dark_extra=70, chroma_max=10,
                       erode=2, feather=1.0)
        im = crop_content(im)
        w, h = im.size
        scale = CUSTOMER_H / h
        if w * scale > CUSTOMER_W:
            scale = CUSTOMER_W / w
        save(on_canvas(im, CUSTOMER_W, CUSTOMER_H, scale), "customers/%s.png" % name)


# --------------------------------------------------------------------------
# machines / waffle / cups
# --------------------------------------------------------------------------
def do_machines():
    kw = dict(tol=16, trim=3, dark_extra=40, chroma_max=14, erode=1, feather=0.8, hole_fill=0.0)
    empty = remove_bg(load("machine_open_empty"), **kw)
    cooked = remove_bg(load("machine_open_cooked"), **kw)
    closed = remove_bg(load("machine_closed"), **kw)
    # the two open states share one crop box so they stay registered
    b1, b2 = bbox_of(empty), bbox_of(cooked)
    union = (min(b1[0], b2[0]), min(b1[1], b2[1]), max(b1[2], b2[2]), max(b1[3], b2[3]))
    s = 512 / max(union[2] - union[0], union[3] - union[1])
    save(on_canvas(empty.crop(union), 512, 512, s), "machine/machine_open_empty.png")
    save(on_canvas(cooked.crop(union), 512, 512, s), "machine/machine_open_cooked.png")
    save(on_canvas(crop_content(closed), 512, 512), "machine/machine_closed_cooking.png")
    return cooked


def do_machine_front_empty():
    """Front-view EMPTY machine, derived from ``machine_open_cooked.png``.

    The golden waffle on the lower plate is covered with the upper plate's
    grid texture (flipped vertically, stretched to the lower ellipse) so the
    game uses a single, consistent front perspective for every machine state.
    """
    path = os.path.join(OUT, "machine", "machine_open_cooked.png")
    im = Image.open(path).convert("RGBA")
    a = np.asarray(im).astype(np.float64) / 255.0
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    mx, mn = a[..., :3].max(axis=2), a[..., :3].min(axis=2)
    sat = (mx - mn) / np.maximum(mx, 1e-6)
    gold = (r > 0.55) & (sat > 0.35) & (r > b * 1.4) & (g > b * 1.15) & (a[..., 3] > 0.9)
    gold[:200] = False  # lower plate only
    ys, xs = np.where(gold)
    x0, x1 = int(np.percentile(xs, 0.2)), int(np.percentile(xs, 99.8))
    y0, y1 = int(np.percentile(ys, 0.2)), int(np.percentile(ys, 99.8))
    # upper plate grid area (inner ellipse), flipped to become the lower grid
    tex = im.crop((124, 114, 358, 210)).transpose(Image.FLIP_TOP_BOTTOM)
    pad = 7
    box = (x0 - pad, y0 - pad, x1 + pad + 1, y1 + pad + 1)
    bw, bh = box[2] - box[0], box[3] - box[1]
    tex = tex.resize((bw, bh), Image.LANCZOS)
    # darken a touch so the lower plate reads as the same dark steel
    tex_arr = np.asarray(tex).astype(np.float64)
    tex_arr[..., :3] *= 0.92
    tex = Image.fromarray(tex_arr.clip(0, 255).astype(np.uint8), "RGBA")
    ss = 4
    m = Image.new("L", (bw * ss, bh * ss), 0)
    ImageDraw.Draw(m).ellipse((1 * ss, 1 * ss, (bw - 1) * ss, (bh - 1) * ss), fill=255)
    m = m.resize((bw, bh), Image.LANCZOS).filter(ImageFilter.GaussianBlur(1.2))
    tex.putalpha(m)
    out = im.copy()
    out.alpha_composite(tex, (box[0], box[1]))
    # soft inner rim shadow so the grid sits inside the plate
    rim = Image.new("RGBA", im.size, (0, 0, 0, 0))
    ImageDraw.Draw(rim).ellipse((box[0], box[1], box[2], box[3]), outline=(30, 30, 34, 150), width=3)
    rim = rim.filter(ImageFilter.GaussianBlur(1.5))
    out.alpha_composite(rim)
    save(out, "machine/machine_front_empty.png")


def do_waffle():
    img = load("machine_open_cooked")
    arr = np.asarray(img).astype(np.float64) / 255.0
    r, g, b = arr[..., 0], arr[..., 1], arr[..., 2]
    mx, mn = arr.max(axis=2), arr.min(axis=2)
    sat = (mx - mn) / np.maximum(mx, 1e-6)
    # hue in degrees (only where max is r or g which holds for orange/gold)
    delta = np.maximum(mx - mn, 1e-6)
    hue = np.where(mx == r, ((g - b) / delta) % 6, np.where(mx == g, (b - r) / delta + 2, (r - g) / delta + 4)) * 60
    gold = (hue >= 22) & (hue <= 48) & (sat >= 0.38) & (mx >= 0.55)
    h, w = gold.shape
    gold[: int(h * 0.42)] = False  # lower plate only
    gold = keep_big_components(gold, 0.5)
    gold = fill_small_holes(gold, 0.5)
    ys, xs = np.where(gold)
    # robust extents (trim 0.5% outliers) to fit the ellipse
    x0, x1 = np.percentile(xs, [0.3, 99.7])
    y0, y1 = np.percentile(ys, [0.3, 99.7])
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    rx, ry = (x1 - x0) / 2, (y1 - y0) / 2
    pad = 0.0
    box = (int(cx - rx - pad), int(cy - ry - pad), int(cx + rx + pad), int(cy + ry + pad))
    crop = img.crop(box)
    cw, ch = crop.size
    # elliptical mask, supersampled for a clean edge, slightly inset
    ss = 4
    m = Image.new("L", (cw * ss, ch * ss), 0)
    ImageDraw.Draw(m).ellipse((1 * ss, 1 * ss, (cw - 1) * ss, (ch - 1) * ss), fill=255)
    m = m.resize((cw, ch), Image.LANCZOS).filter(ImageFilter.GaussianBlur(0.8))
    out = crop.convert("RGBA")
    out.putalpha(m)
    tw = 400
    out = out.resize((tw, round(ch * tw / cw)), Image.LANCZOS)
    save(out, "waffle/waffle_cooked.png")


def do_cups():
    im = remove_bg(load("cups"), tol=14, trim=3, dark_extra=45, chroma_max=22, erode=1, feather=0.8)
    a = np.asarray(im.getchannel("A")) > 8
    lab, n = label(a)
    sizes = np.bincount(lab.ravel())
    sizes[0] = 0
    ids = [i for i in np.argsort(sizes)[::-1][:2]]
    parts = []
    for i in ids:
        ys, xs = np.where(lab == i)
        parts.append((sizes[i], (int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1), i))
    parts.sort(key=lambda p: p[1][0])  # by x: left -> right
    # large cup is the taller one
    parts.sort(key=lambda p: p[1][3] - p[1][1], reverse=True)
    large, small = parts[0], parts[1]
    outs = {}
    for nm, p in (("large", large), ("small", small)):
        _, bb, i = p
        sub = im.crop(bb)
        # drop anything that belongs to the other cup
        m = Image.fromarray(((lab[bb[1]:bb[3], bb[0]:bb[2]] == i) * 255).astype(np.uint8), "L")
        m = m.filter(ImageFilter.GaussianBlur(0.8))
        sub = sub.copy()
        sub.putalpha(Image.fromarray(np.minimum(np.asarray(sub.getchannel("A")), np.asarray(
            m.filter(ImageFilter.MaxFilter(3)))).astype(np.uint8), "L"))
        outs[nm] = sub
    scale = 384 / max(outs["large"].size)
    for nm in ("large", "small"):
        save(scale_to(outs[nm], scale), "ui/cup_%s.png" % nm)


# --------------------------------------------------------------------------
# bins (trays)
# --------------------------------------------------------------------------
BINS = [
    ("bin_muz", "fruits/muz.png"),
    ("bin_cilek", "fruits/cilek.png"),
    ("bin_kivi", "fruits/kivi.png"),
    ("bin_yaban_mersini", "fruits/yaban_mersini.png"),
    ("bin_pasta_susu", "toppings/pasta_susu.png"),
    ("bin_bonibon", "toppings/bonibon.png"),
    ("bin_oreo", "toppings/oreo.png"),
    ("bin_cakil_tasi", "toppings/cakil_tasi.png"),
    ("bin_lotus", "toppings/lotus.png"),
    ("bin_antep_parca", "toppings/antep_parca.png"),
]
BIN_SIZE = (512, 288)


def do_bins():
    for src, rel in BINS:
        im = center_crop_aspect(load(src), BIN_SIZE[0] / BIN_SIZE[1])
        save(im.resize(BIN_SIZE, Image.LANCZOS), rel)


# --------------------------------------------------------------------------
# sauces
# --------------------------------------------------------------------------
SAUCE_IDS = [["cikolata_sos", "beyaz_cikolata_sos", "visne_sos"],
             ["karamel_sos", "antep_sos", "limon_sos"]]
SAUCE_W, SAUCE_H = 160, 384


def runs(profile, min_gap):
    """Index ranges of non-empty stretches, merging gaps shorter than min_gap."""
    idx = np.where(profile > 0.03 * profile.max())[0]
    out = []
    start = prev = idx[0]
    for v in idx[1:]:
        if v - prev > min_gap:
            out.append((start, prev + 1))
            start = v
        prev = v
    out.append((start, prev + 1))
    return out


def do_sauces():
    sheet = remove_bg(load("sauces_sheet"), tol=16, trim=3, dark_extra=30, chroma_max=18,
                      erode=1, feather=0.8, min_comp=0.002)
    a = np.asarray(sheet.getchannel("A")) > 8
    rows = runs(a.sum(axis=1), 2)
    if len(rows) != 2:
        raise SystemExit("sauce sheet: expected 2 rows, found %s" % rows)
    cells = []
    for (y0, y1) in rows:
        cols = runs(a[y0:y1].sum(axis=0), 2)
        if len(cols) != 3:
            raise SystemExit("sauce sheet: expected 3 columns in row %d-%d, found %s" % (y0, y1, cols))
        for (x0, x1) in cols:
            cells.append((x0, y0, x1, y1))
    crops = [crop_content(sheet.crop(c)) for c in cells]
    scale = min(SAUCE_H / max(c.size[1] for c in crops), SAUCE_W / max(c.size[0] for c in crops))
    flat = [n for r in SAUCE_IDS for n in r]
    for name, c in zip(flat, crops):
        save(on_canvas(c, SAUCE_W, SAUCE_H, scale), "sauces/%s.png" % name)


# --------------------------------------------------------------------------
# drinks / stations / menu
# --------------------------------------------------------------------------
DRINK_W, DRINK_H = 320, 384

# per-drink options.  "bar": a dark/gray overlay (AI-watermark label or gray
# bar) sits in the bottom-left corner and overlaps the cup's bottom edge, so
# it is replaced by the mirrored right half of the cup (cups are symmetric).
# "crop_bottom": rows trimmed from the bottom edge (thin gray line).
DRINKS = [
    ("drink_limonata", "limonata", dict(bar=True)),
    ("drink_su", "su", dict(crop_bottom=8)),
    ("drink_gazoz", "gazoz", dict(tol=12, dark_extra=40, chroma_max=14)),
    ("drink_matcha", "matcha", dict(bar=True)),
    ("drink_kahve", "kahve", dict(tol=12)),
    ("drink_cilekli_limonata", "cilekli_limonata", dict(bar=True)),
]


def mirror_fix_bar(img, ref):
    """Detect the bottom-left overlay by walking up the left edge while pixels
    differ from the background, then overwrite the left half of that zone with
    the mirror of the (clean) right half around the cup axis."""
    arr = np.asarray(img).astype(int).copy()
    h, w, _ = arr.shape
    y = h - 1
    while y > h // 2 and np.abs(arr[y, 2:6] - ref).max() > 25:
        y -= 1
    y_top = y + 1
    if y_top >= h - 1:
        return img, None
    # cup axis from the rows just above the overlay
    band = arr[max(0, y_top - 40):y_top - 4]
    nonbg = (np.abs(band - ref).max(axis=2) > 40).any(axis=0)
    xs = np.where(nonbg)[0]
    cx = (xs.min() + xs.max()) / 2.0
    xr = np.arange(int(cx))
    src = np.clip(np.round(2 * cx - xr).astype(int), 0, w - 1)
    arr[y_top - 2:, : int(cx)] = arr[y_top - 2:, src]
    print("   bar fix: overlay from y=%d, mirrored around x=%.1f" % (y_top, cx))
    return Image.fromarray(arr.astype(np.uint8), "RGB"), y_top


def do_drinks():
    for src, rid, opts in DRINKS:
        img = load(src)
        w, h = img.size
        if opts.get("crop_bottom"):
            img = img.crop((0, 0, w, h - opts["crop_bottom"]))
        arr = np.asarray(img).astype(int)
        ref = border_median(arr[: int(img.size[1] * 0.6)])
        if opts.get("bar"):
            img, _ = mirror_fix_bar(img, ref)
        im = remove_bg(img, tol=opts.get("tol", 16), ref=ref, trim=2,
                       dark_extra=opts.get("dark_extra", 0),
                       chroma_max=opts.get("chroma_max", 14), erode=1, feather=0.8)
        im = crop_content(im)
        save(on_canvas(im, DRINK_W, DRINK_H), "drinks/%s.png" % rid)


def do_cay():
    img = load("drink_cay_glass")
    ok = False
    try:
        arr = np.asarray(img).astype(int)
        lum = arr.mean(axis=2)
        # background is near black; keep everything brighter than ~55 or coloured
        sat = arr.max(axis=2) - arr.min(axis=2)
        cand = (lum < 45) & (sat < 45)
        bg = border_connected(cand)
        fg = ~bg
        fg = keep_big_components(fg, 0.05)
        fg = fill_small_holes(fg, 0.15)
        cov = fg.mean()
        # quality gate: glass must be a compact, mostly solid shape
        edge_noise = (Image.fromarray((fg * 255).astype(np.uint8)).filter(ImageFilter.FIND_EDGES)
                      .point(lambda v: 255 if v > 0 else 0))
        perim = np.asarray(edge_noise).astype(bool).sum()
        compact = perim / (4.0 * np.sqrt(max(fg.sum(), 1)))  # ~1-1.6 for clean blobs
        print("   cay quality: coverage %.2f perimeter-ratio %.2f" % (cov, compact))
        ok = USE_REAL_CAY and 0.15 < cov < 0.9 and compact < 2.2
        if ok:
            im = img.convert("RGBA")
            im.putalpha(make_alpha(fg, 1, 0.8))
            save(on_canvas(crop_content(im), DRINK_W, DRINK_H), "drinks/cay.png")
    except Exception as e:  # pragma: no cover
        print("   cay isolation failed:", e)
    if not ok:
        placeholder_cay()


USE_REAL_CAY = True  # isolation reviewed visually (thr 45 gives a clean cut); False -> placeholder


def do_stations():
    for src, rid in (("station_kahve", "station_kahve"), ("station_cay", "station_cay")):
        # enclosed bg pockets (inside the kettle handle) are removed too
        im = remove_bg(load(src), tol=14, trim=2, dark_extra=0, erode=1, feather=0.8,
                       pockets=0.5 if src == "station_cay" else 0.0, pocket_tol=10)
        im = crop_content(im)
        s = 384 / max(im.size)
        save(scale_to(im, s), "drinks/%s.png" % rid)


def do_menu():
    im = load("menu_background")
    if im.size[0] > 1920:
        im = im.resize((1920, round(im.size[1] * 1920 / im.size[0])), Image.LANCZOS)
    save(im, "menu/menu_background.png")


# --------------------------------------------------------------------------
# placeholders
# --------------------------------------------------------------------------
def placeholder_tray(rel, title, base, text_fill):
    w, h = BIN_SIZE
    im = Image.new("RGBA", (w, h), (24, 24, 28, 255))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((10, 10, w - 10, h - 10), 18, fill=base, outline=(70, 70, 76), width=6)
    # diagonal stripes so it can never be mistaken for a real asset
    for k in range(-h, w, 36):
        d.line((k, h, k + h, 0), fill=tuple(max(0, c - 18) for c in base), width=10)
    draw_centered(d, (10, 10, w - 10, h - 10), "PLACEHOLDER\n" + title, get_font(34), text_fill)
    save(im, rel)


def placeholder_sauce(rel, title, body):
    w, h = SAUCE_W, SAUCE_H
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    cx = w // 2
    d.rounded_rectangle((cx - 12, 4, cx + 12, 40), 6, fill=(235, 235, 230), outline=(60, 40, 30), width=2)  # nozzle
    d.polygon([(cx - 26, 40), (cx + 26, 40), (cx + 52, 96), (cx - 52, 96)], fill=body, outline=(40, 25, 18))
    d.rounded_rectangle((cx - 52, 92, cx + 52, h - 6), 22, fill=body, outline=(40, 25, 18), width=3)
    d.rounded_rectangle((cx - 46, 150, cx + 46, 300), 10, fill=(236, 226, 205), outline=(40, 25, 18), width=2)
    draw_centered(d, (cx - 46, 150, cx + 46, 300), title, get_font(15), (60, 30, 20))
    draw_centered(d, (cx - 52, 96, cx + 52, 148), "PLACE-\nHOLDER", get_font(14), (255, 235, 215))
    save(im, rel)


def placeholder_cay():
    w, h = DRINK_W, DRINK_H
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse((30, h - 70, w - 30, h - 8), fill=(235, 235, 232), outline=(150, 40, 40), width=4)  # saucer
    d.polygon([(95, 70), (w - 95, 70), (w - 115, h - 55), (115, h - 55)], fill=(190, 30, 30),
              outline=(120, 20, 20))  # tea
    d.line((95, 70, 115, h - 55), fill=(235, 235, 235), width=4)
    d.line((w - 95, 70, w - 115, h - 55), fill=(235, 235, 235), width=4)
    draw_centered(d, (95, 120, w - 95, 260), "PLACEHOLDER\nÇay", get_font(24), (255, 255, 255))
    save(im, "drinks/cay.png")


def placeholder_logo():
    im = Image.new("RGBA", (256, 256), (240, 240, 240, 255))
    d = ImageDraw.Draw(im)
    d.rectangle((4, 4, 251, 251), outline=(40, 90, 200), width=6)
    draw_centered(d, (8, 8, 248, 248), "mobilab\nlogo\nPLACEHOLDER", get_font(30), (40, 90, 200))
    save(im, "ui/mobilab_logo.png")


def do_placeholders():
    placeholder_tray("toppings/damla_cikolata.png", "Damla Çikolata", (92, 54, 34), (255, 240, 225))
    placeholder_tray("toppings/hindistan_cevizi.png", "Hindistan Cevizi", (214, 204, 186), (70, 50, 35))
    placeholder_sauce("sauces/bitter_sos.png", "BİTTER\nSOS", (70, 38, 26))
    placeholder_logo()


# --------------------------------------------------------------------------
def main():
    do_customers()
    do_machines()
    do_machine_front_empty()
    do_waffle()
    do_cups()
    do_bins()
    do_sauces()
    do_drinks()
    do_cay()
    do_stations()
    do_menu()
    do_placeholders()


if __name__ == "__main__":
    main()
