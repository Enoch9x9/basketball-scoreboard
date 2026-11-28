# -*- coding: utf-8 -*-
"""Generate launcher icons for the basketball scoreboard app."""
import os
import sys
from PIL import Image, ImageDraw, ImageChops

HERE = os.path.dirname(os.path.abspath(__file__))
RES = sys.argv[1] if len(sys.argv) > 1 else os.path.abspath(os.path.join(HERE, "..", "res"))

BALL = (255, 107, 61, 255)
SEAM = (11, 15, 22, 255)
DARK = (15, 26, 40, 255)

DENSITIES = {
    "mdpi": 1.0,
    "hdpi": 1.5,
    "xhdpi": 2.0,
    "xxhdpi": 3.0,
    "xxxhdpi": 4.0,
}


def draw_ball(size, ball_ratio=0.30):
    """Transparent canvas with a centered basketball."""
    cx = cy = size / 2.0
    r = size * ball_ratio
    w = max(2, int(round(size * 0.024)))

    # ball body
    ball = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    bd = ImageDraw.Draw(ball)
    bd.ellipse([cx - r, cy - r, cx + r, cy + r], fill=BALL)

    # seams (drawn on a layer, then clipped by the ball)
    seams = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    sd = ImageDraw.Draw(seams)
    sd.line([cx, cy - r, cx, cy + r], fill=SEAM, width=w)
    sd.line([cx - r, cy, cx + r, cy], fill=SEAM, width=w)
    r2 = r * 0.58
    sd.arc([cx - r2, cy - r, cx + r2, cy + r], 90, 270, fill=SEAM, width=w)
    sd.arc([cx - r2, cy - r, cx + r2, cy + r], 270, 90, fill=SEAM, width=w)

    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).ellipse([cx - r, cy - r, cx + r, cy + r], fill=255)

    # clip the seams to the ball, then stack body + seams
    seams.putalpha(ImageChops.multiply(seams.getchannel("A"), mask))
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    out.alpha_composite(ball)
    out.alpha_composite(seams)
    return out


def rounded_bg(size, radius_ratio=0.22):
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    rad = int(size * radius_ratio)
    d.rounded_rectangle([0, 0, size - 1, size - 1], radius=rad, fill=DARK)
    return img


def main():
    preview = None
    for name, scale in DENSITIES.items():
        folder = os.path.join(RES, "mipmap-" + name)
        os.makedirs(folder, exist_ok=True)

        # adaptive foreground: 108dp canvas, ball inside the 72dp safe zone
        fg_size = int(round(108 * scale))
        fg = draw_ball(fg_size, ball_ratio=0.245)
        fg.save(os.path.join(folder, "ic_fg.png"))

        # legacy square icon
        legacy_size = int(round(48 * scale))
        base = rounded_bg(legacy_size)
        ball = draw_ball(legacy_size, ball_ratio=0.34)
        base.alpha_composite(ball)
        base.save(os.path.join(folder, "ic_launcher.png"))

        if name == "xxxhdpi":
            preview = base.resize((512, 512), Image.LANCZOS)
            preview.save(os.path.join(HERE, "icon-preview.png"))

    print("icons written to", RES)


if __name__ == "__main__":
    main()
