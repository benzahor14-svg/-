"""assets/logos/<Club>.png -> src/shared/logos/<Club>.luau  (python3 build/logos.py)
Format: colours-1, RGBA palette, then bytes of (index << 3 | run-1), all base64."""
import base64, glob, os
from PIL import Image
SIZE = 192
for f in sorted(glob.glob("assets/logos/*.png")):
    club = os.path.basename(f)[:-4]
    im = Image.open(f).convert("RGBA").resize((SIZE, SIZE), Image.LANCZOS)
    q = im.quantize(32, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE)
    px = list(q.getdata()); pal = q.getpalette("RGBA"); n = max(px) + 1
    out = bytearray([n - 1]) + bytes(pal[: n * 4])
    i = 0
    while i < len(px):
        run = 1
        while run < 8 and i + run < len(px) and px[i + run] == px[i]: run += 1
        out.append(px[i] << 3 | run - 1); i += run
    s = base64.b64encode(out).decode(); assert len(s) < 190000
    open(f"src/shared/logos/{club}.luau", "w").write(f'return "{s}"\n')
    print(club, len(s))
