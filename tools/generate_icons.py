"""Generates Android launcher icons (adaptive, monochrome, legacy) and assets/logo.png.

Run from the repository root:
    python tools/generate_icons.py
"""

from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
FONT_PATH = ROOT / "assets" / "fonts" / "Roboto-Bold.ttf"
RES_DIR = ROOT / "android" / "app" / "src" / "main" / "res"

INDIGO = (0x2C, 0x3E, 0x7B, 255)
SAFFRON = (0xE3, 0x8B, 0x1C, 255)
WHITE = (255, 255, 255, 255)
TRANSPARENT = (0, 0, 0, 0)

LEGACY_DENSITIES = {
    "mipmap-mdpi": 48,
    "mipmap-hdpi": 72,
    "mipmap-xhdpi": 96,
    "mipmap-xxhdpi": 144,
    "mipmap-xxxhdpi": 192,
}

ADAPTIVE_DENSITIES = {
    "mipmap-mdpi": 108,
    "mipmap-hdpi": 162,
    "mipmap-xhdpi": 216,
    "mipmap-xxhdpi": 324,
    "mipmap-xxxhdpi": 432,
}


def draw_monogram(
    size: int,
    *,
    bg: tuple[int, int, int, int] | None,
    fg: tuple[int, int, int, int],
    accent: tuple[int, int, int, int],
    scale: float,
    circle_bg: bool = False,
) -> Image.Image:
    """Renders at 4x supersampling and downscales with LANCZOS for crisp edges."""
    hi = size * 4
    img = Image.new("RGBA", (hi, hi), bg if (bg and not circle_bg) else TRANSPARENT)
    draw = ImageDraw.Draw(img)

    if bg and circle_bg:
        margin = int(hi * 0.02)
        draw.ellipse((margin, margin, hi - margin, hi - margin), fill=bg)
        ring_inset = int(hi * 0.065)
        draw.ellipse(
            (ring_inset, ring_inset, hi - ring_inset, hi - ring_inset),
            outline=accent,
            width=max(4, int(hi * 0.022)),
        )

    # Fit "GH" cleanly inside the requested scale of the canvas.
    font_size = int(hi * 0.42 * scale / 0.56)
    font = ImageFont.truetype(str(FONT_PATH), font_size)
    bbox = draw.textbbox((0, 0), "GH", font=font)
    tw = bbox[2] - bbox[0]
    th = bbox[3] - bbox[1]

    bar_h = max(4, int(hi * 0.055 * scale / 0.56))
    gap = max(3, int(hi * 0.045 * scale / 0.56))
    total_h = th + gap + bar_h

    tx = (hi - tw) / 2 - bbox[0]
    ty = (hi - total_h) / 2 - bbox[1]
    draw.text((tx, ty), "GH", font=font, fill=fg)

    bar_w = tw * 0.72
    bx0 = (hi - bar_w) / 2
    by0 = (hi - total_h) / 2 + th + gap
    draw.rounded_rectangle(
        (bx0, by0, bx0 + bar_w, by0 + bar_h),
        radius=bar_h / 2,
        fill=accent,
    )

    return img.resize((size, size), Image.Resampling.LANCZOS)


def main() -> None:
    # 1. Legacy launcher icons (full indigo background, 72% monogram scale).
    for folder, px in LEGACY_DENSITIES.items():
        out = RES_DIR / folder / "ic_launcher.png"
        out.parent.mkdir(parents=True, exist_ok=True)
        draw_monogram(px, bg=INDIGO, fg=WHITE, accent=SAFFRON, scale=0.68).save(out)

    # 2. Adaptive foreground & monochrome (kept inside central 66% safe zone).
    for folder, px in ADAPTIVE_DENSITIES.items():
        fg_out = RES_DIR / folder / "ic_launcher_foreground.png"
        fg_out.parent.mkdir(parents=True, exist_ok=True)
        draw_monogram(px, bg=None, fg=WHITE, accent=SAFFRON, scale=0.52).save(fg_out)

        mono_out = RES_DIR / folder / "ic_launcher_monochrome.png"
        draw_monogram(px, bg=None, fg=WHITE, accent=WHITE, scale=0.52).save(mono_out)

    # 3. 512x512 store / WhatsApp icon.
    store_icon = ROOT / "assets" / "icon" / "app_icon_512.png"
    store_icon.parent.mkdir(parents=True, exist_ok=True)
    draw_monogram(512, bg=INDIGO, fg=WHITE, accent=SAFFRON, scale=0.68).save(store_icon)

    # 4. In-app circular logo (512x512 RGBA, matching previous assets/logo.png dimensions).
    logo_out = ROOT / "assets" / "logo.png"
    draw_monogram(
        512,
        bg=INDIGO,
        fg=WHITE,
        accent=SAFFRON,
        scale=0.56,
        circle_bg=True,
    ).save(logo_out)
    print("Generated all icons and assets/logo.png successfully.")


if __name__ == "__main__":
    main()
