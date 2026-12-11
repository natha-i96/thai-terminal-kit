"""Build Anuphan Terminal (Thai monospace font tuned for Geist Mono / Windows Terminal).

Usage:
    pip install fonttools
    python scripts/build_anuphan_terminal.py --input Anuphan[wght].ttf --output fonts/AnuphanTerminal
"""

import argparse
import os
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.pens.transformPen import TransformPen

CELL_W = 600
SCALE_Y = 0.94

LEADING_VOWELS = {
    "uni0E40",       # เ
    "uni0E42",       # โ
    "uni0E43",       # ใ
    "uni0E43.ss01",
    "uni0E44",       # ไ
}
TRAILING_VOWELS = {
    "uni0E30",       # ะ
    "uni0E32",       # า
    "uni0E45",       # ๅ
}
KEEP_ORIGIN_SPACING = {
    "uni0E33",       # ำ (pre-composed glyph with negative xMin nikhahit overhang)
}


def transform_glyph(glyph_set, glyf_table, gname, sx, sy, dx, dy=0.0):
    g = glyf_table[gname]
    if g.numberOfContours == 0:
        return
    pen = TTGlyphPen(glyph_set)
    tpen = TransformPen(pen, (sx, 0, 0, sy, dx, dy))
    glyph_set[gname].draw(tpen)
    new_g = pen.glyph()
    new_g.recalcBounds(glyf_table)
    glyf_table[gname] = new_g


def transform_anchor(anchor, sx, sy, dx, dy=0.0):
    if anchor is None:
        return
    anchor.XCoordinate = int(round(anchor.XCoordinate * sx + dx))
    anchor.YCoordinate = int(round(anchor.YCoordinate * sy + dy))


def update_name_table(font, family_name, subfamily_name):
    ps_name = (family_name + "-" + subfamily_name).replace(" ", "")
    full_name = family_name if subfamily_name == "Regular" else f"{family_name} {subfamily_name}"
    unique_id = f"1.000;CUST;{ps_name}"
    name_table = font["name"]
    replacements = {
        1: family_name,
        2: subfamily_name,
        3: unique_id,
        4: full_name,
        6: ps_name,
        16: family_name,
        17: subfamily_name,
    }
    for rec in list(name_table.names):
        if rec.nameID in replacements:
            name_table.setName(
                replacements[rec.nameID],
                rec.nameID,
                rec.platformID,
                rec.platEncID,
                rec.langID,
            )


def build_variant(src_path, out_dir, wght, subfamily, out_filename):
    font = instantiateVariableFont(TTFont(src_path), {"wght": wght})
    cmap = font.getBestCmap()
    hmtx = font["hmtx"]
    glyf = font["glyf"]

    thai_gnames = set(g for cp, g in cmap.items() if 0x0E00 <= cp <= 0x0E7F)
    for g in font.getGlyphOrder():
        if g.startswith("uni0E") or "thai" in g.lower():
            thai_gnames.add(g)

    transforms = {}
    for gname in font.getGlyphOrder():
        adv, _ = hmtx[gname]
        g = glyf[gname]
        if hasattr(g, "recalcBounds") and g.numberOfContours != 0:
            g.recalcBounds(glyf)
        xmin = getattr(g, "xMin", 0) if g.numberOfContours != 0 else 0
        xmax = getattr(g, "xMax", 0) if g.numberOfContours != 0 else 0
        bw = xmax - xmin

        if gname not in thai_gnames:
            transforms[gname] = (1.0, SCALE_Y, 0.0, CELL_W if adv > 0 else 0)
            continue

        if adv == 0:
            transforms[gname] = (SCALE_Y, SCALE_Y, 0.0, 0)
            continue

        if gname in KEEP_ORIGIN_SPACING:
            transforms[gname] = (SCALE_Y, SCALE_Y, 0.0, CELL_W)
        elif gname in LEADING_VOWELS:
            if gname == "uni0E40":
                # เ is a single thin stroke: slight horizontal presence (1.05x) + gentle center-right
                # so both เ+พ (เพ, เกม) and า+เ (มาเล่น, สาเหตุ) stay balanced
                sx = 1.05
                new_xmin = xmin * sx
                new_xmax = xmax * sx
                dx = 419.0 - new_xmax
                if new_xmin + dx < 100.0:
                    dx = 100.0 - new_xmin
            else:
                sx = SCALE_Y
                new_xmin = xmin * sx
                new_xmax = xmax * sx
                target_right = 475.0 if gname == "uni0E44" else 465.0
                dx = target_right - new_xmax
                if new_xmin + dx < 100.0:
                    dx = 100.0 - new_xmin
            transforms[gname] = (sx, SCALE_Y, dx, CELL_W)
        elif gname in TRAILING_VOWELS:
            sx = SCALE_Y
            new_xmin = xmin * sx
            target_left = 165.0 if gname == "uni0E30" else 85.0
            dx = target_left - new_xmin
            transforms[gname] = (sx, SCALE_Y, dx, CELL_W)
        else:
            scaled_bw = bw * SCALE_Y
            if bw > 680:
                # Extra-wide Thai consonants (ฌ ญ ฒ ณ etc.): 548/600 (L=26, R=26 -> 52u gap on ญญ/ณณ)
                # with 0.88x height so aspect ratio stays natural (~0.80x) without feeling squished or tight
                sx = 548.0 / bw
                sy = 0.88
            elif scaled_bw > 535.0:
                # Moderately wide glyphs (พ ฟ ฬ, Thai digits)
                sx = 535.0 / bw
                sy = SCALE_Y
            else:
                sx = SCALE_Y
                sy = SCALE_Y
            new_xmin = xmin * sx
            new_bw = bw * sx
            dx = (CELL_W - new_bw) / 2.0 - new_xmin
            transforms[gname] = (sx, sy, dx, CELL_W)

    orig_font = instantiateVariableFont(TTFont(src_path), {"wght": wght})
    orig_glyph_set = orig_font.getGlyphSet()

    for gname, (sx, sy, dx, new_adv) in transforms.items():
        if gname in thai_gnames and glyf[gname].numberOfContours != 0:
            transform_glyph(orig_glyph_set, glyf, gname, sx, sy, dx, 0.0)
            g = glyf[gname]
            new_lsb = g.xMin if g.numberOfContours != 0 else 0
            hmtx[gname] = (new_adv, new_lsb)
        else:
            _, old_lsb = hmtx[gname]
            hmtx[gname] = (new_adv, old_lsb)

    # Tune uni0E33 (ำ) for 2-cell wcswidth rendering:
    # keep า inside cell 2 and tuck ํ ring cleanly over the preceding consonant
    if "uni0E33" in glyf and glyf["uni0E33"].numberOfContours >= 2:
        g33 = glyf["uni0E33"]
        coords = list(g33.coordinates)
        start = 0
        for end in g33.endPtsOfContours:
            cxs = [coords[i][0] for i in range(start, end + 1)]
            if max(cxs) < 0:
                for i in range(start, end + 1):
                    coords[i] = (coords[i][0] - 45, coords[i][1] - 15)
            else:
                for i in range(start, end + 1):
                    coords[i] = (coords[i][0] + 25, coords[i][1])
            start = end + 1
        g33.coordinates = type(g33.coordinates)(coords)
        g33.recalcBounds(glyf)
        hmtx["uni0E33"] = (CELL_W, g33.xMin)

    # Disable uni0E33 -> [uni0E4D, uni0E32] GSUB decomposition so cell 2 renders unified ำ cleanly
    if "GSUB" in font:
        for lk in font["GSUB"].table.LookupList.Lookup:
            if lk.LookupType == 2:
                for st in lk.SubTable:
                    if hasattr(st, "mapping") and "uni0E33" in st.mapping:
                        del st.mapping["uni0E33"]

    # Transform GPOS mark anchors and neutralize PairPos kerning
    if "GPOS" in font:
        gpos = font["GPOS"].table
        for lookup in gpos.LookupList.Lookup:
            if lookup.LookupType == 2:
                for st in lookup.SubTable:
                    if st.Format == 1:
                        for ps in st.PairSet:
                            ps.PairValueRecord = []
                    elif st.Format == 2:
                        for c1 in st.Class1Record:
                            for c2 in c1.Class2Record:
                                if c2.Value1:
                                    if hasattr(c2.Value1, "XAdvance"):
                                        c2.Value1.XAdvance = 0
                                    if hasattr(c2.Value1, "XPlacement"):
                                        c2.Value1.XPlacement = 0
                                if c2.Value2:
                                    if hasattr(c2.Value2, "XAdvance"):
                                        c2.Value2.XAdvance = 0
                                    if hasattr(c2.Value2, "XPlacement"):
                                        c2.Value2.XPlacement = 0
            elif lookup.LookupType == 4:
                for st in lookup.SubTable:
                    for gname, mrec in zip(st.MarkCoverage.glyphs, st.MarkArray.MarkRecord):
                        sx, sy, dx, _ = transforms.get(gname, (1.0, 1.0, 0.0, 0))
                        transform_anchor(mrec.MarkAnchor, sx, sy, dx)
                    for gname, brec in zip(st.BaseCoverage.glyphs, st.BaseArray.BaseRecord):
                        sx, sy, dx, _ = transforms.get(gname, (1.0, 1.0, 0.0, 0))
                        for anc in brec.BaseAnchor:
                            transform_anchor(anc, sx, sy, dx)
            elif lookup.LookupType == 6:
                for st in lookup.SubTable:
                    for gname, mrec in zip(st.Mark1Coverage.glyphs, st.Mark1Array.MarkRecord):
                        sx, sy, dx, _ = transforms.get(gname, (1.0, 1.0, 0.0, 0))
                        transform_anchor(mrec.MarkAnchor, sx, sy, dx)
                    for gname, m2rec in zip(st.Mark2Coverage.glyphs, st.Mark2Array.Mark2Record):
                        sx, sy, dx, _ = transforms.get(gname, (1.0, 1.0, 0.0, 0))
                        for anc in m2rec.Mark2Anchor:
                            transform_anchor(anc, sx, sy, dx)

    font["post"].isFixedPitch = 1
    font["OS/2"].panose.bProportion = 9
    font["OS/2"].xAvgCharWidth = CELL_W
    font["hhea"].ascent = 1005
    font["hhea"].descent = -295
    font["OS/2"].usWinAscent = 1050
    font["OS/2"].usWinDescent = 320
    font["OS/2"].sTypoAscender = 1005
    font["OS/2"].sTypoDescender = -295

    update_name_table(font, "Anuphan Terminal", subfamily)

    os.makedirs(out_dir, exist_ok=True)
    out_path = os.path.join(out_dir, out_filename)
    font.save(out_path)
    print(f"Built: {out_path}")


def main():
    parser = argparse.ArgumentParser(description="Build Anuphan Terminal Thai monospace fonts.")
    parser.add_argument("--input", required=True, help="Path to Anuphan variable TTF (Anuphan[wght].ttf)")
    parser.add_argument("--output", default="fonts/AnuphanTerminal", help="Output directory")
    args = parser.parse_args()

    build_variant(args.input, args.output, 400, "Regular", "AnuphanTerminal-Regular.ttf")
    build_variant(args.input, args.output, 700, "Bold", "AnuphanTerminal-Bold.ttf")


if __name__ == "__main__":
    main()
