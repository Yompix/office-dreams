#!/usr/bin/env python3
"""Шрифты Yompix (8 дек 2026, владелец: «шрифт свой сделаем, чтоб всё наше, чтоб вау»).
   Пиксельные, собраны на своей сетке: форма букв снимается с DejaVu Sans Bold (лицензия Bitstream Vera/DejaVu разрешает
   производные шрифты под другим именем) крупным растром и раскладывается по клеткам; каждая клетка — «пиксель Yompix»:
   квадрат с зазором и срезанным верхним правым углом (фирменная деталь).
     Yompix Display — заголовки и логотип: высота прописной 9 клеток.
     Yompix Pixel   — подписи и кнопки: узкий (×0,62), высота прописной 11 клеток.
   python3 tools/font/yompix_font.py ПАПКА  →  ПАПКА/YompixDisplay.woff2, YompixPixel.woff2 (+ .otf, образец sample.png)
   Покрытие: латиница с расширенной A (польский, турецкий, чешский…), кириллица (русский, украинский, казахский, белорусский…),
   греческий, цифры, знаки (— « » ₴ € ★ → ✓ …). Китайский/японский/корейский — системным шрифтом (font-family с запасным)."""
import os, sys
from PIL import Image, ImageDraw, ImageFont
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.t2CharStringPen import T2CharStringPen

SRC = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
OUT = sys.argv[1] if len(sys.argv) > 1 else '.'
CHARS = [c for r in [(0x20, 0x7E), (0xA0, 0xFF), (0x100, 0x17F), (0x218, 0x21B), (0x391, 0x3A9), (0x3B1, 0x3C9), (0x400, 0x45F), (0x490, 0x491), (0x492, 0x4FF)] for c in range(r[0], r[1] + 1)]
CHARS += [0x2010, 0x2013, 0x2014, 0x2018, 0x2019, 0x201A, 0x201C, 0x201D, 0x201E, 0x2022, 0x2026, 0x2030, 0x2039, 0x203A, 0x20AC, 0x20B4, 0x20BD, 0x2116, 0x2122,
          0x2190, 0x2191, 0x2192, 0x2193, 0x2197, 0x2605, 0x2606, 0x2713, 0x2715, 0x2764, 0x25CF, 0x25B6, 0x25C0, 0x00B7, 0x2212]
UPM = 1000

def build(name, cap_cells, sx, cell_units, gap, notch, style='Regular'):
    R = 10                                   # пикселей растра на клетку (форма снимается крупно, потом — по клеткам)
    src = ImageFont.truetype(SRC, 400); asc, desc = src.getmetrics()
    capH = src.getbbox('H')[3] - src.getbbox('H')[1]
    k = cap_cells * R / capH                 # масштаб так, чтобы прописная H заняла cap_cells клеток
    font = ImageFont.truetype(SRC, max(8, round(400 * k)))
    fasc, fdesc = font.getmetrics(); base = fasc   # базовая линия в растре
    cmap, glyphs, adv = {}, {'.notdef': None, 'space': None}, {'.notdef': 6 * cell_units, 'space': 0}
    sq = cell_units - gap
    def pix_path(pen, x0, y0):               # пиксель Yompix: квадрат со срезанным верхним правым углом
        n = notch
        pen.moveTo((x0, y0)); pen.lineTo((x0 + sq, y0)); pen.lineTo((x0 + sq, y0 + sq - n)); pen.lineTo((x0 + sq - n, y0 + sq)); pen.lineTo((x0, y0 + sq)); pen.closePath()
    cs = {}
    for cp in CHARS:
        ch = chr(cp)
        if cp == 0x20 or cp == 0xA0:
            w = round(font.getlength(' ') * sx / R + .5); adv['space'] = max(3, w) * cell_units; cmap[cp] = 'space'; continue
        aw = font.getlength(ch)
        if aw <= 0: continue
        Wpx = int(aw + R * 4); Hpx = fasc + fdesc + R * 2
        im = Image.new('L', (Wpx, Hpx), 0); ImageDraw.Draw(im).text((R, R), ch, font=font, fill=255)
        if sx != 1: im = im.resize((max(1, int(Wpx * sx)), Hpx), Image.LANCZOS)
        bb = im.getbbox()
        if not bb: continue
        cols = (im.width + R - 1) // R; rows = (Hpx + R - 1) // R
        cells = []
        for cy in range(rows):
            for cx in range(cols):
                m = R // 5   # смотрим на середину клетки (без краёв) — буквы получаются ровнее и симметричнее
                box = im.crop((cx * R + m, cy * R + m, cx * R + R - m, cy * R + R - m)); h = box.histogram(); n = (R - 2 * m) ** 2
                cover = sum(i * v for i, v in enumerate(h)) / (255 * n)
                if cover >= .5: cells.append((cx, cy))
        if not cells: continue
        minx = min(c[0] for c in cells)
        name_g = 'uni%04X' % cp
        pen = T2CharStringPen(0, None)
        brow = (R + base) / R                # базовая линия в клетках (сверху)
        for cx, cy in cells:
            x0 = (cx - minx + 1) * cell_units   # поле слева — 1 клетка
            y0 = round((brow - cy - 1) * cell_units)
            pix_path(pen, x0, y0)
        maxx = max(c[0] for c in cells)
        adv[name_g] = (maxx - minx + 3) * cell_units   # поле слева 1 и справа 1
        cs[name_g] = pen; cmap[cp] = name_g; glyphs[name_g] = None
    order = ['.notdef', 'space'] + [g for g in glyphs if g not in ('.notdef', 'space')]
    charstrings = {}
    for g in order:
        if g in cs: charstrings[g] = cs[g].getCharString()
        else:
            p = T2CharStringPen(adv.get(g, 0), None)
            if g == '.notdef': p.moveTo((cell_units, 0)); p.lineTo((5 * cell_units, 0)); p.lineTo((5 * cell_units, cap_cells * cell_units)); p.lineTo((cell_units, cap_cells * cell_units)); p.closePath()
            charstrings[g] = p.getCharString()
    for g in cs: charstrings[g].width = adv[g]   # ширина символа
    ascent = round((cap_cells + 3) * cell_units); descent = round(4 * cell_units)
    fb = FontBuilder(UPM, isTTF=False)
    fb.setupGlyphOrder(order); fb.setupCharacterMap(cmap)
    fam = name.replace('Yompix', 'Yompix ')
    fb.setupCFF(name + '-' + style, {'FullName': fam, 'FamilyName': fam, 'Weight': style}, charstrings, {})
    fb.setupHorizontalMetrics({g: (adv.get(g, 0), 0) for g in order})
    fb.setupHorizontalHeader(ascent=ascent, descent=-descent)
    fb.setupNameTable({'familyName': fam, 'styleName': style, 'uniqueFontIdentifier': name + ' 1.0', 'fullName': fam, 'psName': name + '-' + style, 'version': 'Version 1.000',
                       'copyright': '© 2026 Yompix Games. Glyph shapes derived from DejaVu Sans Bold (Bitstream Vera license).', 'licenseDescription': 'Yompix Games — all projects. Derived from DejaVu Sans (Bitstream Vera / Arev license).'})
    fb.setupOS2(sTypoAscender=ascent, sTypoDescender=-descent, usWinAscent=ascent, usWinDescent=descent, sxHeight=round(cap_cells * .72 * cell_units), sCapHeight=cap_cells * cell_units, fsType=0)
    fb.setupPost(); fb.setupHead(unitsPerEm=UPM)
    otf = os.path.join(OUT, name + '.otf'); fb.save(otf)
    from fontTools.ttLib import TTFont
    f = TTFont(otf); f.flavor = 'woff2'; f.save(os.path.join(OUT, name + '.woff2'))
    print(name, 'символов:', len(cmap), 'woff2:', os.path.getsize(os.path.join(OUT, name + '.woff2')) // 1024, 'КБ')
    return otf

os.makedirs(OUT, exist_ok=True)
d = build('YompixDisplay', 9, 1.0, 70, 9, 22)
p = build('YompixPixel', 11, .62, 58, 7, 16)
# образец
img = Image.new('RGB', (1500, 620), (8, 9, 12)); dr = ImageDraw.Draw(img)
for i, (f, sz, lines) in enumerate([(d, 64, ['YOMPIX GAMES', 'Hush Till Six — ДУБЛЯЖ ₴ € ★']), (d, 34, ['Zażółć gęślą jaźń · Ğüşiöç · Їжак ґанок · Ωmega']), (p, 54, ['ПРОЕКТЫ · PROJECTS · ПІДТРИМАТИ → 1.2.20'])]):
    F = ImageFont.truetype(f, sz)
    for j, t in enumerate(lines): dr.text((40, 30 + i * 190 + j * (sz + 14)), t, font=F, fill=(238, 234, 224) if i != 2 else (255, 80, 96))
img.save(os.path.join(OUT, 'sample.png'))
