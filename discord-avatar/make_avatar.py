"""Turn the STIL logo image into a Discord profile picture.

Steps: AI background removal (BiRefNet via rembg) -> clean the alpha mask ->
crop to the text -> enlarge it to fill the circular Discord frame ->
export a transparent version and a version on a clean blue background.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from rembg import new_session, remove
from scipy import ndimage

HERE = Path(__file__).parent
SIZE = 1024          # Discord accepts any square image; 1024 stays sharp
FILL = 0.97          # how much of the circle's diameter the text block may span


def cutout(src: Image.Image) -> Image.Image:
    out = remove(src.convert("RGB"), session=new_session("birefnet-general"))
    rgba = np.array(out)
    a = rgba[:, :, 3].astype(np.float32) / 255
    # tighten soft, half-transparent leftovers of the background
    a = np.clip((a - 0.15) / 0.7, 0, 1)
    # drop small stray islands that are not part of the text
    lab, n = ndimage.label(a > 0.5)
    sizes = ndimage.sum(np.ones_like(a), lab, range(1, n + 1))
    keep = np.isin(lab, [i + 1 for i, s in enumerate(sizes) if s > 400])
    keep = ndimage.binary_dilation(keep, iterations=3)
    a = a * keep
    rgba[:, :, 3] = (a * 255).astype(np.uint8)
    img = Image.fromarray(rgba, "RGBA")
    return img.crop(img.getbbox())


def fit_in_circle(text: Image.Image) -> Image.Image:
    w, h = text.size
    diag = (w ** 2 + h ** 2) ** 0.5            # the block's corners must stay inside the circle
    scale = SIZE * FILL / diag
    text = text.resize((round(w * scale), round(h * scale)), Image.LANCZOS)
    canvas = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    canvas.alpha_composite(text, ((SIZE - text.width) // 2, (SIZE - text.height) // 2))
    return canvas


def blue_background() -> Image.Image:
    # radial gradient in the logo's own blues: bright cyan centre -> deep navy edge
    y, x = np.mgrid[0:SIZE, 0:SIZE].astype(np.float32)
    r = np.hypot(x - SIZE / 2, y - SIZE / 2) / (SIZE / 2)
    t = np.clip(r, 0, 1)[..., None] ** 1.3
    centre = np.array([70, 160, 245], np.float32)
    edge = np.array([6, 24, 78], np.float32)
    rgb = centre * (1 - t) + edge * t
    return Image.fromarray(rgb.astype(np.uint8), "RGB").convert("RGBA")


def shadow(layer: Image.Image, radius=18, opacity=0.55) -> Image.Image:
    a = layer.split()[3].filter(ImageFilter.GaussianBlur(radius))
    a = a.point(lambda v: int(v * opacity))
    sh = Image.new("RGBA", layer.size, (0, 10, 40, 0))
    sh.putalpha(a)
    return sh


def circle_preview(img: Image.Image, bg=(49, 51, 56)) -> Image.Image:
    """How Discord shows it: a circle on the dark theme."""
    pad = 60
    out = Image.new("RGB", (SIZE + 2 * pad, SIZE + 2 * pad), bg)
    mask = Image.new("L", (SIZE * 4, SIZE * 4), 0)
    ImageDraw.Draw(mask).ellipse((0, 0, SIZE * 4 - 1, SIZE * 4 - 1), fill=255)
    mask = mask.resize((SIZE, SIZE), Image.LANCZOS)
    flat = Image.new("RGBA", (SIZE, SIZE), bg + (255,))
    flat.alpha_composite(img)
    out.paste(flat.convert("RGB"), (pad, pad), mask)
    return out


def main(src_path: Path):
    text = cutout(Image.open(src_path))
    layer = fit_in_circle(text)

    layer.save(HERE / "stil_discord_transparent.png")

    with_bg = blue_background()
    with_bg.alpha_composite(shadow(layer))
    with_bg.alpha_composite(layer)
    with_bg.convert("RGB").save(HERE / "stil_discord_blue.png")

    a = circle_preview(layer)
    b = circle_preview(with_bg)
    prev = Image.new("RGB", (a.width * 2, a.height), (49, 51, 56))
    prev.paste(a, (0, 0)); prev.paste(b, (a.width, 0))
    prev.resize((prev.width // 2, prev.height // 2), Image.LANCZOS).save(HERE / "preview_circle.png")


if __name__ == "__main__":
    main(Path(sys.argv[1]) if len(sys.argv) > 1 else HERE / "original.png")
