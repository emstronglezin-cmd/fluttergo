#!/usr/bin/env python3
"""Flutter Go — générateur de l'identité visuelle.

Concept « Link Go » :

  Un anneau hexagonal — la forme d'un maillon, donc du lien entre deux
  appareils (votre PC et votre téléphone) — posé sur un badge bleu nuit.
  Au centre, un chevron ambre : le « go », l'action, l'impulsion d'un
  rechargement à chaud.

  Le chevron pointe vers le haut, comme le maillon monte vers l'écran réel ;
  l'anneau ouvert garde un vide central qui empêche la forme de devenir une
  tache lorsque l'icône tombe à 16 px (barre des tâches, menu Démarrer).

Une seule source de vérité : ce script décrit le tracé en SVG, puis
rasterise chaque déclinaison. Rien n'est retouché à la main : relancer le
script reproduit exactement les mêmes fichiers.

Dépendances : Python 3, Pillow, CairoSVG.

Usage :
    python3 brand/tools/generate_brand.py

Sorties :
    brand/fluttergo_mark.svg          source vectorielle de référence
    brand/fluttergo_mark.png          1024 px, badge (fond transparent)
    brand/fluttergo_mark_on_light.png marque seule, tracé navy, fond clair
    brand/fluttergo_mark_on_dark.png  marque seule, tracé blanc, fond sombre
    brand/png/fluttergo_{16..1024}.png
    brand/fluttergo.ico               icône Windows multi-résolution
    brand/lockup_h_light.png          logo horizontal, fond clair
    brand/lockup_h_dark.png           logo horizontal, fond sombre
    web/public/favicon.svg            favicon du site public
    web/public/brand-mark.png         marque du site public
"""

from __future__ import annotations

import os
from io import BytesIO

import cairosvg
from PIL import Image, ImageDraw, ImageFont

# ---------------------------------------------------------------------------
# Palette — source unique, reprise par brand/GUIDELINES.md et
# gui/lib/src/brand.dart. Toute modification se fait ici.
# ---------------------------------------------------------------------------
NAVY_TOP = "#1B2E58"      # haut du dégradé du badge
NAVY_BOT = "#0A1428"      # bas du dégradé du badge
NAVY = "#102040"          # navy de marque (texte, fonds)
AMBER = "#FFB020"         # accent unique
WHITE = "#F8FAFF"         # tracé
SUB_LIGHT = "#5A6B92"     # baseline sur fond clair
SUB_DARK = "#A8B4D0"      # baseline sur fond sombre
INK = "#0B1830"           # fond du lockup sombre

# ---------------------------------------------------------------------------
# Géométrie (grille 1024, centre 512,512)
# ---------------------------------------------------------------------------
BADGE_INSET = 88
BADGE_RADIUS = 214
HEX_POINTS = [
    (256, 206), (768, 206), (902, 512),
    (768, 818), (256, 818), (122, 512),
]
HEX_STROKE = 96
CHEVRON_HALF_WIDTH = 205
CHEVRON_TOP_Y = 510
CHEVRON_BOTTOM_Y = 640
CHEVRON_STROKE = 112

# Le maillon rentre dans le badge avec une marge optique régulière.
HEX_FIT = 0.93

# Marque seule (sans badge) : agrandie pour occuper le cadre.
BARE_SCALE = 1.30


def _points(points) -> str:
    return " ".join(f"{x:g},{y:g}" for x, y in points)


def _chevron_d(half_width: float, top_y: float, bottom_y: float) -> str:
    return (f"M {512 - half_width:g} {top_y:g} "
            f"L 512 {bottom_y:g} "
            f"L {512 + half_width:g} {top_y:g}")


def mark_svg(*, badge: bool, scale: float = 1.0, ink: str = WHITE) -> str:
    """SVG complet du logo, viewBox 0 0 1024 1024.

    `ink` : couleur du tracé de l'anneau (blanc sur fond sombre, navy sur fond
    clair). Le chevron ambre ne change jamais.
    """
    total = scale * HEX_FIT
    hexagon = [(512 + (x - 512) * total, 512 + (y - 512) * total) for x, y in HEX_POINTS]
    parts = [
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" '
        'width="1024" height="1024" role="img" aria-label="Flutter Go">',
        "  <defs>",
        '    <linearGradient id="badge" x1="0" y1="0" x2="0" y2="1">',
        f'      <stop offset="0" stop-color="{NAVY_TOP}"/>',
        f'      <stop offset="1" stop-color="{NAVY_BOT}"/>',
        "    </linearGradient>",
        "  </defs>",
    ]
    if badge:
        size = 1024 - 2 * BADGE_INSET
        parts.append(
            f'  <rect x="{BADGE_INSET}" y="{BADGE_INSET}" width="{size}" height="{size}" '
            f'rx="{BADGE_RADIUS}" fill="url(#badge)"/>')
    parts.append(
        f'  <polygon points="{_points(hexagon)}" fill="none" stroke="{ink}" '
        f'stroke-width="{HEX_STROKE * total:g}" stroke-linejoin="round"/>')
    parts.append(
        f'  <path d="{_chevron_d(CHEVRON_HALF_WIDTH * total, CHEVRON_TOP_Y, CHEVRON_BOTTOM_Y)}" '
        f'fill="none" stroke="{AMBER}" stroke-width="{CHEVRON_STROKE * total:g}" '
        'stroke-linecap="round" stroke-linejoin="round"/>')
    parts.append("</svg>")
    return "\n".join(parts) + "\n"


def rasterize(svg: str, size: int) -> Image.Image:
    """Rasterise le SVG à `size` px (fond transparent)."""
    data = cairosvg.svg2png(bytestring=svg.encode("utf-8"),
                            output_width=size, output_height=size)
    return Image.open(BytesIO(data)).convert("RGBA")


def _font(size: int, *, bold: bool) -> ImageFont.FreeTypeFont:
    face = "DejaVuSans-Bold.ttf" if bold else "DejaVuSans.ttf"
    return ImageFont.truetype(f"/usr/share/fonts/truetype/dejavu/{face}", size)


def write_lockup(mark: Image.Image, path: str, *, dark: bool) -> None:
    """Lockup horizontal : marque + wordmark + mention produit."""
    word_size, sub_size, icon_size = 160, 44, 288
    f_word, f_sub = _font(word_size, bold=True), _font(sub_size, bold=False)
    word, sub = "Flutter Go", " ".join("DESKTOP")

    probe = ImageDraw.Draw(Image.new("RGB", (8, 8)))
    text_w = int(max(probe.textlength(word, font=f_word), probe.textlength(sub, font=f_sub)))
    pad, gap = 56, 56
    width = pad + icon_size + gap + text_w + pad
    height = icon_size + 2 * pad

    canvas = Image.new("RGB", (width, height), INK if dark else "#FFFFFF")
    icon = mark.resize((icon_size, icon_size), Image.LANCZOS)
    canvas.paste(icon, (pad, (height - icon_size) // 2), icon)

    draw = ImageDraw.Draw(canvas)
    x = pad + icon_size + gap
    block_h = word_size + 16 + sub_size
    y = (height - block_h) // 2 - 6
    draw.text((x, y), word, font=f_word, fill=WHITE if dark else NAVY)
    draw.text((x + 6, y + word_size + 16), sub, font=f_sub,
              fill=SUB_DARK if dark else SUB_LIGHT)
    canvas.save(path)


def main() -> None:
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    repo = os.path.dirname(root)
    png_dir = os.path.join(root, "png")
    os.makedirs(png_dir, exist_ok=True)

    badge_svg = mark_svg(badge=True)
    with open(os.path.join(root, "fluttergo_mark.svg"), "w", encoding="utf-8") as fh:
        fh.write(badge_svg)

    # --- icônes applicatives, chaque taille rasterisée depuis le vecteur ---
    sizes = (16, 24, 32, 48, 64, 128, 256, 512, 1024)
    mark_1024 = None
    for size in sizes:
        image = rasterize(badge_svg, size)
        image.save(os.path.join(png_dir, f"fluttergo_{size}.png"))
        if size == 1024:
            mark_1024 = image
    assert mark_1024 is not None
    mark_1024.save(os.path.join(root, "fluttergo_mark.png"))

    # --- icône Windows : une image par taille, sinon l'entaille se bouche ---
    ico_sizes = (16, 24, 32, 48, 64, 128, 256)
    frames = [rasterize(badge_svg, s) for s in ico_sizes]
    frames[-1].save(os.path.join(root, "fluttergo.ico"), format="ICO",
                    sizes=[(s, s) for s in ico_sizes], append_images=frames[:-1])

    # --- variantes de contexte ---
    rasterize(mark_svg(badge=False, scale=BARE_SCALE, ink=NAVY), 1024).save(
        os.path.join(root, "fluttergo_mark_on_light.png"))
    rasterize(mark_svg(badge=False, scale=BARE_SCALE), 1024).save(
        os.path.join(root, "fluttergo_mark_on_dark.png"))
    write_lockup(mark_1024, os.path.join(root, "lockup_h_light.png"), dark=False)
    write_lockup(mark_1024, os.path.join(root, "lockup_h_dark.png"), dark=True)

    # --- site public : même géométrie, fond transparent ---
    site_public = os.path.join(repo, "web", "public")
    if os.path.isdir(site_public):
        with open(os.path.join(site_public, "favicon.svg"), "w", encoding="utf-8") as fh:
            fh.write(badge_svg)
        rasterize(badge_svg, 512).save(os.path.join(site_public, "brand-mark.png"))

    print("brand: OK ->", root)


if __name__ == "__main__":
    main()
