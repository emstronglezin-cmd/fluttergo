#!/usr/bin/env python3
"""Genere l'identite visuelle FLUTTER GO (marque + icones).

Concept « Comet Link » : un rayon amber relie deux appareils (desktop / mobile).
- Badge : carre arrondi bleu nuit (navy) avec degrade vertical subtil.
- Nœud desktop (bas-gauche) : cadre blanc arrondi.
- Nœud mobile (haut-droite) : cadre amber arrondi.
- Rayon : barre amber avec degrade, extremites rondes.

Usage : python3 brand/tools/generate_brand.py
Sorties : brand/*.svg (manuscrit), brand/png/*.png, brand/fluttergo.ico,
          brand/fluttergo_256.png, brand/lockup_h_dark.png, brand/lockup_h_light.png
"""
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import math, os

S = 2048                       # super-echantillonnage
OY = S / 1024.0
NAVY_TOP    = (22, 38, 74)     # #16264A
NAVY_BOT    = (10, 20, 40)     # #0A1428
NAVY        = (16, 32, 64)     # #102040 (marque documentee)
AMBER_HI    = (255, 208, 92)   # #FFD05C
AMBER       = (255, 176, 32)   # #FFB020 (marque documentee)
AMBER_DEEP  = (224, 154, 0)    # #E09A00
WHITE       = (248, 250, 255)

def lerp(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3))

def vgradient(size, top, bot):
    img = Image.new("RGB", (1, size))
    for y in range(size):
        img.putpixel((0, y), lerp(top, bot, y / (size - 1)))
    return img.resize((size, size))

def hbeam(draw, p0, p1, w, color):
    draw.line([p0, p1], fill=color, width=int(w))
    for p in (p0, p1):
        r = w / 2
        draw.ellipse([p[0] - r, p[1] - r, p[0] + r, p[1] + r], fill=color)

def rounded_square_outline(d, center, size, stroke, radius, color):
    x, y = center
    half = size / 2.0
    box_out = [x - half, y - half, x + half, y + half]
    d.rounded_rectangle(box_out, radius=radius, outline=color, width=int(stroke))

def render_mark(size):
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    # ---- badge : degrade vertical + leger lisere interne ----
    grad = vgradient(S, NAVY_TOP, NAVY_BOT).convert("RGBA")
    mask = Image.new("L", (S, S), 0)
    md = ImageDraw.Draw(mask)
    md.rounded_rectangle([80, 80, S - 80, S - 80], radius=430, fill=255)
    img.paste(grad, (0, 0), mask)
    d.rounded_rectangle([80, 80, S - 80, S - 80], radius=430, outline=(255, 255, 255, 38), width=6)

    # ---- rayon ambre : dessine d'abord (les appareils le masquent) ----
    d.line([(S * 0.27, S * 0.73), (S * 0.73, S * 0.27)], fill=AMBER, width=int(S * 0.115))
    d.ellipse([S * 0.27 - S * 0.0575, S * 0.73 - S * 0.0575, S * 0.27 + S * 0.0575, S * 0.73 + S * 0.0575], fill=AMBER)
    d.ellipse([S * 0.73 - S * 0.0575, S * 0.27 - S * 0.0575, S * 0.73 + S * 0.0575, S * 0.27 + S * 0.0575], fill=AMBER)

    # ---- ecran desktop (bas-gauche) : cadre blanc sur fond badge ----
    mon_c = (S * 0.285, S * 0.685)
    mon_w, mon_h = S * 0.275, S * 0.205
    mon_r = S * 0.045
    x0, y0 = mon_c[0] - mon_w / 2, mon_c[1] - mon_h / 2
    d.rounded_rectangle([x0, y0, x0 + mon_w, y0 + mon_h], radius=mon_r,
                        fill=NAVY, outline=WHITE, width=int(S * 0.046))
    foot_w = S * 0.165
    foot_y = y0 + mon_h + S * 0.038
    d.rounded_rectangle([mon_c[0] - foot_w / 2, foot_y,
                         mon_c[0] + foot_w / 2, foot_y + S * 0.026],
                        radius=S * 0.013, fill=WHITE)

    # ---- telephone (haut-droite) : cadre blanc, fente haut-parleur ----
    ph_c = (S * 0.715, S * 0.275)
    ph_w, ph_h = S * 0.175, S * 0.270
    ph_r = S * 0.082
    x0, y0 = ph_c[0] - ph_w / 2, ph_c[1] - ph_h / 2
    d.rounded_rectangle([x0, y0, x0 + ph_w, y0 + ph_h], radius=ph_r,
                        fill=NAVY, outline=WHITE, width=int(S * 0.046))
    slot_w = S * 0.070
    slot_y = y0 + S * 0.038
    d.rounded_rectangle([ph_c[0] - slot_w / 2, slot_y, ph_c[0] + slot_w / 2, slot_y + S * 0.018],
                        radius=S * 0.009, fill=WHITE)

    img = img.resize((size, size), Image.LANCZOS)
    return img

def render_lockup(background, wordmark_color, sub_color, out):
    icon_size = 360
    mark = render_mark(icon_size)
    font_big = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 168)
    font_small = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 54)
    tmp = Image.new("RGBA", (10, 10))
    probe = ImageDraw.Draw(tmp)
    w1 = probe.textlength("FLUTTER GO", font=font_big)
    w2 = probe.textlength("D E S K T O P", font=font_small)
    text_w = int(max(w1, w2))
    pad = 48
    W = icon_size + 90 + text_w + pad
    H = icon_size
    canvas = Image.new("RGB", (W, H), background)
    canvas.paste(mark, (0, 0), mark)
    d = ImageDraw.Draw(canvas)
    x = icon_size + 90
    d.text((x, 78), "FLUTTER GO", font=font_big, fill=wordmark_color)
    d.text((x, 268), "D E S K T O P", font=font_small, fill=sub_color)
    canvas.save(out)

def main():
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    png_dir = os.path.join(root, "png")
    os.makedirs(png_dir, exist_ok=True)
    for size in (16, 24, 32, 48, 64, 128, 256, 512, 1024):
        render_mark(size).save(os.path.join(png_dir, f"fluttergo_{size}.png"))
    render_mark(1024).save(os.path.join(root, "fluttergo_mark.png"))
    # multi-resolution ICO (Windows) — une seule source 256 px, Pillow la
    # redimensionne pour chaque taille cible (rendu super-échantillonné)
    render_mark(256).save(os.path.join(root, "fluttergo.ico"), format="ICO",
                          sizes=[(s, s) for s in (16, 24, 32, 48, 64, 128, 256)])
    render_lockup((255, 255, 255), (16, 32, 64), (90, 104, 140), os.path.join(root, "lockup_h_light.png"))
    render_lockup((10, 20, 40), (255, 255, 255), (168, 180, 208), os.path.join(root, "lockup_h_dark.png"))
    print("brand: OK ->", root)

if __name__ == "__main__":
    main()
