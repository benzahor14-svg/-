#!/usr/bin/env python3
"""Lirit Balaban memorial video: render engine.

Reads project/timeline.json and renders a 1080x1920, 30fps, H.264 + AAC MP4,
with Hebrew subtitles (burned into the picture and as a soft subtitle track) and a separate SRT file.

  python3 project/render.py              # full render -> output/lirit_balaban_memorial.mp4
  python3 project/render.py --preview T  # one frame at second T -> output/preview_T.png
"""
import json
import math
import os
import subprocess
import sys
import wave
from functools import lru_cache
from multiprocessing import Pool

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
P = lambda *a: os.path.join(ROOT, *a)
TL = json.load(open(P("project", "timeline.json")))
W, H, FPS = TL["width"], TL["height"], TL["fps"]
FONT_SERIF = P("assets", "fonts", "FrankRuhlLibre.ttf")
FONT_SANS = P("assets", "fonts", "Heebo.ttf")
FONT_EMOJI = "/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf"
CLEAN_WAV = P("audio", "original_audio_clean.wav")
INK = (52, 44, 42)


# ----------------------------------------------------------------------------- helpers
def ease(x):
    x = min(1.0, max(0.0, x))
    return x * x * (3 - 2 * x)


def ease_out(x):
    x = min(1.0, max(0.0, x))
    return 1 - (1 - x) ** 3


def fade(t, a, b, c, d):
    """0 before a, ramps up a..b, 1 until c, ramps down c..d."""
    if t < a or t > d:
        return 0.0
    if t < b:
        return ease((t - a) / (b - a))
    if t <= c:
        return 1.0
    return 1 - ease((t - c) / (d - c))


def wav_len(path):
    with wave.open(path) as w:
        return w.getnframes() / w.getframerate()


def over(dst, rgba, x=0, y=0, alpha=1.0):
    """Alpha-composite straight-alpha RGBA float image onto dst (float32 HxWx3, 0..1) at (x, y)."""
    if alpha <= 0.001:
        return
    h, w = rgba.shape[:2]
    x0, y0 = max(0, x), max(0, y)
    x1, y1 = min(dst.shape[1], x + w), min(dst.shape[0], y + h)
    if x1 <= x0 or y1 <= y0:
        return
    src = rgba[y0 - y: y1 - y, x0 - x: x1 - x]
    a = src[..., 3:4] * alpha
    d = dst[y0:y1, x0:x1]
    d *= 1 - a
    d += src[..., :3] * a


def over_premul(dst, rgb_premul, a, alpha=1.0):
    dst *= 1 - a * alpha
    dst += rgb_premul * alpha


# ----------------------------------------------------------------------------- timeline
def build_schedule():
    clips = {c["id"]: c for c in TL.get("voice_clips", [])}
    sched, t = [], 0.0
    for s in TL["sections"]:
        s = dict(s)
        if s["type"] == "narration":
            a = P(s["audio"]) if s.get("audio") else None
            s["has_audio"] = bool(a and os.path.exists(a))
            s["dur"] = max(5.6, wav_len(a) + 1.6) if s["has_audio"] else 5.6
        elif s["type"] == "voice":
            c = clips[s["clip"]]
            if not c.get("verified_by_human"):
                raise SystemExit(f"voice clip {c['id']}: transcript not marked as checked (verified_by_human)")
            s["clip_data"] = c
            s["dur"] = (c["src_end"] - c["src_start"]) + 1.4
        s["start"] = t
        t += s["dur"]
        sched.append(s)
    return sched, t


SCHED, TOTAL = build_schedule()
NFRAMES = int(round(TOTAL * FPS))


def section_at(t):
    for i, s in enumerate(SCHED):
        if t < s["start"] + s["dur"] or i == len(SCHED) - 1:
            return i, s, t - s["start"]


# ----------------------------------------------------------------------------- static assets
def make_background():
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    r = np.sqrt(((xx - W / 2) / W) ** 2 + ((yy - H * 0.38) / (H * 0.75)) ** 2)
    k = np.clip(r / 0.85, 0, 1)[..., None] ** 1.6
    center = np.array([1.0, 0.995, 0.985], np.float32)        # warm white
    edge = np.array([0.905, 0.925, 0.95], np.float32)         # pale sky
    return center * (1 - k) + edge * k


def make_clouds(seed, width, height, base_y, spread, scale):
    """Soft cumulus band: fractal noise shaped by a vertical band, lit from above."""
    rng = np.random.default_rng(seed)
    fbm = np.zeros((height, width), np.float32)
    amp, tot = 1.0, 0.0
    for octave in range(6):
        cell = int(420 * scale / (2 ** octave)) + 4
        g = rng.random((height // cell + 3, width // cell + 3)).astype(np.float32)
        g[:, -2:] = g[:, :2]  # horizontal wrap
        up = cv2.resize(g, ((g.shape[1]) * cell, (g.shape[0]) * cell), interpolation=cv2.INTER_CUBIC)
        fbm += amp * up[:height, :width]
        tot += amp
        amp *= 0.55
    fbm /= tot
    yv = np.arange(height, dtype=np.float32)[:, None]
    band = np.exp(-((yv - base_y) / spread) ** 2)
    d = fbm * 0.9 + band * 0.55 - 0.55
    d = np.clip((d - 0.0) / 0.30, 0, 1)
    d = d * d * (3 - 2 * d)
    d = cv2.GaussianBlur(d, (0, 0), 6 * scale)
    shade = np.clip(d - np.roll(d, -int(30 * scale), axis=0), -1, 1)
    lit = np.clip(0.6 + shade * 2.2, 0, 1)[..., None]
    top = np.array([1.0, 1.0, 1.0], np.float32)
    under = np.array([0.84, 0.87, 0.92], np.float32)
    rgb = under * (1 - lit) + top * lit
    alpha = (d * 0.9)[..., None]
    return np.concatenate([rgb, alpha], -1).astype(np.float32)


def make_rays():
    S = 2600
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32) - S / 2
    ang = np.arctan2(yy, xx)
    rays = 0.5 + 0.5 * np.sin(ang * 13) * np.sin(ang * 7 + 1.3)
    rays = np.clip(rays, 0, 1) ** 3
    rad = np.sqrt(xx ** 2 + yy ** 2) / (S / 2)
    rays *= np.clip(1 - rad, 0, 1) ** 1.2
    rays = cv2.GaussianBlur(rays, (0, 0), 6)
    return rays.astype(np.float32)


def make_subject():
    im = Image.open(P("assets", "lirit_cutout.png")).convert("RGBA")
    w0 = 1300
    im = im.resize((w0, int(im.height * w0 / im.width)), Image.LANCZOS)
    a = np.asarray(im).astype(np.float32) / 255
    rgb = a[..., :3]
    # mild sharpening after the upscale
    blur = cv2.GaussianBlur(rgb, (0, 0), 1.6)
    rgb = np.clip(rgb + 0.45 * (rgb - blur), 0, 1)
    alpha = a[..., 3]
    h, w = alpha.shape
    # the photo is cropped at the bottom and the sides: fade those edges softly into the scene
    yv = np.linspace(0, 1, h)[:, None]
    xv = np.linspace(0, 1, w)[None, :]
    alpha = alpha * np.clip((1 - yv) / 0.30, 0, 1) ** 1.4
    alpha = alpha * np.clip(xv / 0.07, 0, 1) * np.clip((1 - xv) / 0.07, 0, 1)
    # warm, very gentle grade: lift shadows a touch, soften contrast for a dreamy portrait look
    rgb = 0.92 * rgb + 0.06
    rgb = rgb * np.array([1.0, 0.985, 0.965], np.float32) + np.array([0.01, 0.008, 0.0], np.float32)
    pad = 160
    def padded(x):
        return np.pad(x, ((pad, pad), (pad, pad)) + (((0, 0),) if x.ndim == 3 else ()))
    alpha_p = padded(alpha)
    rgb_p = padded(rgb)
    glow = cv2.GaussianBlur(cv2.dilate(alpha_p, np.ones((25, 25), np.uint8)), (0, 0), 55)
    shadow = cv2.GaussianBlur(alpha_p, (0, 0), 30)
    premul = np.dstack([rgb_p * alpha_p[..., None], alpha_p]).astype(np.float32)
    return premul, glow.astype(np.float32), shadow.astype(np.float32), (w, h), pad


def particle_sprite(r):
    S = int(r * 6) | 1
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32) - S // 2
    d = np.sqrt(xx ** 2 + yy ** 2)
    core = np.exp(-(d / (r * 0.55)) ** 2)
    halo = np.exp(-(d / (r * 1.9)) ** 2) * 0.55
    a = np.clip(core + halo, 0, 1)
    t = np.clip(core * 1.4, 0, 1)[..., None]
    warm = np.array([1.0, 0.86, 0.62], np.float32)
    white = np.array([1.0, 1.0, 1.0], np.float32)
    rgb = warm * (1 - t) + white * t
    return np.dstack([rgb, a]).astype(np.float32)


def make_tear(scale=1.0):
    """A transparent glass teardrop: refraction rim, inner highlight, specular sparkle."""
    w, h = int(70 * scale), int(104 * scale)
    S = 4
    im = Image.new("RGBA", (w * S, h * S), (0, 0, 0, 0))
    dr = ImageDraw.Draw(im)
    cx, cy, r = w * S / 2, h * S - w * S / 2 - 2 * S, w * S / 2 - 3 * S
    pts = []
    for i in range(181):
        th = math.pi * i / 180
        pts.append((cx + r * math.cos(th), cy + r * math.sin(th)))
    tip = (cx, 3 * S)
    poly = [tip] + [(cx + r * math.cos(math.pi * i / 180), cy + r * math.sin(math.pi * i / 180)) for i in range(-10, 191)] + [tip]
    mask = Image.new("L", im.size, 0)
    ImageDraw.Draw(mask).polygon(poly, fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(S))
    m = np.asarray(mask).astype(np.float32) / 255
    inner = np.asarray(mask.filter(ImageFilter.GaussianBlur(7 * S))).astype(np.float32) / 255
    rim = np.clip(m - inner * 0.9, 0, 1)
    yy, xx = np.mgrid[0:m.shape[0], 0:m.shape[1]].astype(np.float32)
    # body: barely-there blue tint, darker toward the bottom edge (refraction)
    body_a = m * (0.10 + 0.20 * (yy / m.shape[0]))
    rgb = np.zeros(m.shape + (3,), np.float32) + np.array([0.70, 0.80, 0.90], np.float32)
    a = np.clip(body_a + rim * 0.55, 0, 1)
    rgb = rgb * (1 - rim[..., None] * 0.35)
    # highlight crescent and sparkle
    hl = np.exp(-(((xx - cx + r * 0.42) / (r * 0.16)) ** 2 + ((yy - cy + r * 0.25) / (r * 0.42)) ** 2))
    sp = np.exp(-(((xx - cx + r * 0.35) / (r * 0.09)) ** 2 + ((yy - cy - r * 0.45) / (r * 0.09)) ** 2))
    glint = np.clip(hl * 0.9 + sp, 0, 1) * m
    rgb = rgb * (1 - glint[..., None]) + glint[..., None]
    a = np.clip(a + glint * 0.85, 0, 1)
    out = np.dstack([rgb, a])
    out = cv2.resize(out, (w, h), interpolation=cv2.INTER_AREA)
    return out.astype(np.float32)


# ----------------------------------------------------------------------------- text
def _font(path, size, weight):
    f = ImageFont.truetype(path, size, layout_engine=ImageFont.Layout.RAQM)
    try:
        f.set_variation_by_axes([weight])
    except Exception:
        pass
    return f


@lru_cache(maxsize=16)
def emoji_img(ch, height):
    f = ImageFont.truetype(FONT_EMOJI, 109)
    im = Image.new("RGBA", (180, 160), (0, 0, 0, 0))
    ImageDraw.Draw(im).text((10, 10), ch.replace("\ufe0f", ""), font=f, embedded_color=True)
    im = im.crop(im.getbbox())
    k = height / 112.0  # same scale for every emoji, so the tall candle keeps its true proportions
    im = im.resize((max(1, int(im.width * k)), max(1, int(im.height * k))), Image.LANCZOS)
    return im


def wrap_rtl(text, font, max_w):
    words, lines, cur = text.split(), [], ""
    for wd in words:
        trial = (cur + " " + wd).strip()
        if font.getlength(trial, direction="rtl") <= max_w or not cur:
            cur = trial
        else:
            lines.append(cur)
            cur = wd
    if cur:
        lines.append(cur)
    if len(lines) == 2:  # balance two lines so no word is left alone
        best = None
        for k in range(1, len(words)):
            a, b = " ".join(words[:k]), " ".join(words[k:])
            wa, wb = font.getlength(a, direction="rtl"), font.getlength(b, direction="rtl")
            score = abs(wa - wb) - (400 if a.endswith(",") else 0)  # prefer breaking at a comma
            if max(wa, wb) <= max_w and (best is None or score < best[0]):
                best = (score, [a, b])
        if best:
            lines = best[1]
    return lines


@lru_cache(maxsize=64)
def text_block(text, font_path, size, weight, emojis=(), max_w=900, line_gap=1.35, color=INK):
    """Hebrew (RTL) text block with a soft white halo for legibility. Emojis sit at the end of the
    sentence, i.e. on its left, as in Hebrew typesetting. Returns a float RGBA array."""
    font = _font(font_path, size, weight)
    lines = wrap_rtl(text, font, max_w)
    lh = int(size * line_gap)
    em = [emoji_img(e, int(size * 0.82)) for e in emojis]
    em_w = sum(e.width for e in em) + (int(size * 0.25) * (len(em) + 1) if em else 0)
    widths = [font.getlength(l, direction="rtl") for l in lines]
    bw = int(max(widths[i] + (em_w if i == len(lines) - 1 else 0) for i in range(len(lines)))) + 120
    bh = lh * len(lines) + 120
    im = Image.new("RGBA", (bw, bh), (255, 255, 255, 0))
    dr = ImageDraw.Draw(im)
    positions = []
    for i, l in enumerate(lines):
        lw = widths[i] + (em_w if i == len(lines) - 1 else 0)
        x = (bw - lw) / 2 + (em_w if i == len(lines) - 1 else 0)
        y = 60 + i * lh
        positions.append((x, y, l))
    halo = Image.new("RGBA", im.size, (255, 255, 255, 0))
    hd = ImageDraw.Draw(halo)
    for x, y, l in positions:
        hd.text((x, y), l, font=font, fill=(255, 255, 255, 255), direction="rtl", stroke_width=max(6, size // 7),
                stroke_fill=(255, 255, 255, 255))
    halo = halo.filter(ImageFilter.GaussianBlur(size / 5))
    ha = np.asarray(halo).astype(np.float32)
    ha[..., 3] *= 0.85
    halo = Image.fromarray(ha.astype(np.uint8))
    im.alpha_composite(halo)
    for x, y, l in positions:
        dr.text((x, y), l, font=font, fill=color + (255,), direction="rtl")
    if em:
        x, y, l = positions[-1]
        ex = x - int(size * 0.25)
        for e in em:
            ex -= e.width
            im.alpha_composite(e, (int(ex), int(y + size * 0.95 - e.height)))
            ex -= int(size * 0.25)
    return (np.asarray(im).astype(np.float32) / 255)


def put_text(frame, block, cy, alpha, rise=0.0):
    h, w = block.shape[:2]
    over(frame, block, (W - w) // 2, int(cy - h / 2 + rise), alpha)


# ----------------------------------------------------------------------------- assets (loaded once, shared by forked workers)
BG = make_background()
CLOUD_BACK = make_clouds(11, 2600, 900, 330, 210, 1.0)
CLOUD_FRONT = make_clouds(23, 2600, 900, 600, 240, 1.0)
RAYS = make_rays()
SUBJ, GLOW, SHADOW, SUBJ_WH, PAD = make_subject()
TEAR = make_tear(1.35)
RNG = np.random.default_rng(5)
PARTS = [dict(x=RNG.uniform(0, W), y=RNG.uniform(0, H), z=RNG.uniform(0.3, 1.0), r=RNG.uniform(3, 9),
              sp=RNG.uniform(14, 40), ph=RNG.uniform(0, 6.28), tw=RNG.uniform(0.6, 1.6)) for _ in range(85)]
SPRITES = {r: particle_sprite(r) for r in range(3, 10)}

VOICE = None
if os.path.exists(CLEAN_WAV):
    import scipy.signal  # noqa: F401
    with wave.open(CLEAN_WAV) as w_:
        _sr = w_.getframerate()
        _x = np.frombuffer(w_.readframes(w_.getnframes()), np.int16).astype(np.float32) / 32768
    _hop = _sr // FPS
    _n = len(_x) // _hop
    VOICE = np.sqrt((_x[: _n * _hop].reshape(_n, _hop) ** 2).mean(1))
    VOICE = VOICE / (np.percentile(VOICE, 98) + 1e-6)


# ----------------------------------------------------------------------------- per-frame
def subject_state(t):
    """Where the portrait is and how visible: returns (alpha, blur, cx, top, width, halo_boost)."""
    i, s, lt = section_at(t)
    main = (540.0, 250.0, 1060.0)
    end = (540.0, 360.0, 880.0)
    if s["type"] == "opening":
        return 0.0, 0, *main, 0.0
    if s["type"] == "reveal":
        p = ease_out(lt / 2.6)
        cx, top, w = main
        return p, (1 - p) * 22, cx, top - (1 - p) * 40, w * (1.10 - 0.10 * p), 0.0
    if s["type"] == "ending":
        p = ease(lt / 2.0)
        cx = main[0] + (end[0] - main[0]) * p
        top = main[1] + (end[1] - main[1]) * p
        w = main[2] + (end[2] - main[2]) * p
        a = 1 - ease((lt - (s["dur"] - 2.2)) / 1.6)
        return a, 0, cx, top, w, p
    return 1.0, 0, *main, 0.0


def render_frame(fi):
    t = fi / FPS
    i, s, lt = section_at(t)
    frame = BG.copy()
    prog = t / TOTAL
    zoom = 1.0 + 0.07 * ease(prog)             # slow push-in across the whole film
    panx = 22 * math.sin(2 * math.pi * t / 23)  # gentle drift for parallax
    pany = 10 * math.sin(2 * math.pi * t / 31 + 1)

    # light rays from above
    ang = 8 * math.sin(t / 9)
    M = cv2.getRotationMatrix2D((1300, 1300), ang, 1.0)
    M[0, 2] += W / 2 - 1300
    M[1, 2] += -350 - 1300 + 300
    rays = cv2.warpAffine(RAYS, M, (W, H))
    ray_a = 0.32 * rays[..., None]
    frame[:] = frame * (1 - ray_a) + np.array([1.0, 0.975, 0.93], np.float32) * ray_a

    # back clouds (far, slow)
    def cloud_layer(tex, depth, y0, speed, alpha):
        sc = 1 + (zoom - 1) * depth
        off = int((t * speed + panx * depth) % (tex.shape[1] - W - 50))
        crop = tex[:, off: off + int(W / sc) + 2]
        crop = cv2.resize(crop, (W, int(tex.shape[0] * sc)), interpolation=cv2.INTER_LINEAR)
        over(frame, crop, 0, int(y0 + pany * depth - (sc - 1) * 300), alpha)

    open_dim = 0.55 if s["type"] == "opening" else 1.0
    cloud_layer(CLOUD_BACK, 0.35, -260, 9, 0.85 * open_dim)

    # portrait with 3D depth: perspective sway, floating shadow, warm glow
    sa, blur, cx, top, sw, halo_boost = subject_state(t)
    if sa > 0.002:
        w0, h0 = SUBJ_WH
        sc = sw / w0 * (1 + (zoom - 1) * 1.6)
        yaw = 0.028 * math.sin(2 * math.pi * t / 15)
        pitch = 0.012 * math.sin(2 * math.pi * t / 19 + 0.7)
        cxp, cyp = cx + panx * 1.3, top + h0 * sw / w0 / 2 + pany * 1.3
        hw, hh = (w0 / 2 + PAD) * sc, (h0 / 2 + PAD) * sc
        dst = np.float32([
            [cxp - hw * (1 - yaw), cyp - hh * (1 - yaw) * (1 + pitch)],
            [cxp + hw * (1 + yaw), cyp - hh * (1 + yaw) * (1 + pitch)],
            [cxp + hw * (1 + yaw), cyp + hh * (1 + yaw) * (1 - pitch)],
            [cxp - hw * (1 - yaw), cyp + hh * (1 - yaw) * (1 - pitch)],
        ])
        sh, sw_ = SUBJ.shape[:2]
        src = np.float32([[0, 0], [sw_, 0], [sw_, sh], [0, sh]])
        Hm = cv2.getPerspectiveTransform(src, dst)
        glow = cv2.warpPerspective(GLOW, Hm, (W, H))[..., None]
        ga = glow * (0.55 + 0.35 * halo_boost) * sa
        frame[:] = frame * (1 - ga) + np.array([1.0, 0.90, 0.74], np.float32) * ga
        Hs = Hm.copy()
        Hs[0, 2] += 26
        Hs[1, 2] += 38
        shadow = cv2.warpPerspective(SHADOW, Hs, (W, H))[..., None] * 0.20 * sa
        frame[:] = frame * (1 - shadow) + np.array([0.42, 0.42, 0.50], np.float32) * shadow
        img = cv2.warpPerspective(SUBJ, Hm, (W, H), flags=cv2.INTER_CUBIC)
        if blur > 0.5:
            img = cv2.GaussianBlur(img, (0, 0), blur)
        over_premul(frame, np.clip(img[..., :3], 0, 1), np.clip(img[..., 3:4], 0, 1), sa)

    # front cloud bank (closer than the portrait: depth cue)
    cloud_layer(CLOUD_FRONT, 1.5, 1330, 16, 0.95 * open_dim)

    # light particles
    for pt in PARTS:
        z = pt["z"]
        x = (pt["x"] + 18 * math.sin(t * 0.4 + pt["ph"]) + panx * z * 1.6) % (W + 60) - 30
        y = (pt["y"] - t * pt["sp"] * z) % (H + 60) - 30
        x = W / 2 + (x - W / 2) * (1 + (zoom - 1) * 2 * z)
        tw = 0.55 + 0.45 * math.sin(t * pt["tw"] * 2 + pt["ph"])
        spr = SPRITES[int(min(9, max(3, round(pt["r"] * (0.6 + 0.6 * z)))))]
        over(frame, spr, int(x - spr.shape[1] / 2), int(y - spr.shape[0] / 2), 0.9 * tw * (0.5 + 0.5 * z))

    # ------------------------------------------------ section content
    if s["type"] == "opening":
        a = fade(lt, 1.0, 2.4, 5.9, 6.8)
        blk = text_block(s["title"], FONT_SERIF, 96, 500, (s.get("emoji", ""),) if s.get("emoji") else ())
        put_text(frame, blk, 860, a, rise=(1 - ease((lt - 1.0) / 1.6)) * 18)
        # two soft glass tears
        for k, (tx, t0) in enumerate([(395, 2.6), (690, 3.4)]):
            u = (lt - t0) / 3.0
            if 0 <= u <= 1:
                ta = fade(u, 0.0, 0.18, 0.72, 1.0)
                ty = 980 + 330 * (u ** 1.7)
                sc = 0.75 + 0.25 * ease(u / 0.25)
                tear = cv2.resize(TEAR, (int(TEAR.shape[1] * sc * 0.9), int(TEAR.shape[0] * sc * (1 + 0.08 * u))))
                over(frame, tear, int(tx - tear.shape[1] / 2), int(ty), ta)

    elif s["type"] == "narration":
        a = fade(lt, 0.25, 1.0, s["dur"] - 0.9, s["dur"] - 0.15)
        blk = text_block(s["text"], FONT_SERIF, 76, 520, max_w=920)
        put_text(frame, blk, 1585, a, rise=(1 - ease((lt - 0.25) / 1.0)) * 14)

    elif s["type"] == "voice":
        c = s["clip_data"]
        ct = lt - 0.7  # her clip starts 0.7s into the section
        lbl = text_block("לירית, בקולה", FONT_SANS, 38, 400, ("🎙️",), color=(120, 100, 92))
        put_text(frame, lbl, 1440, fade(lt, 0.2, 0.8, s["dur"] - 0.8, s["dur"] - 0.2))
        for cue in c["cues"]:
            if cue["s"] - 0.1 <= ct <= cue["e"] + 0.25:
                ca = fade(ct, cue["s"] - 0.1, cue["s"] + 0.12, cue["e"], cue["e"] + 0.25)
                blk = text_block(cue["text"], FONT_SANS, 56, 500, max_w=920)
                put_text(frame, blk, 1600, ca)
        # soft glow around the portrait that breathes with her voice
        if VOICE is not None:
            vi = int((c["src_start"] + max(0.0, ct)) * FPS)
            v = float(VOICE[min(vi, len(VOICE) - 1)]) if 0 <= ct <= c["src_end"] - c["src_start"] else 0.0
            ga = np.float32(0.05 * min(1.0, v))
            frame[:] = frame * (1 - ga) + np.array([1.0, 0.93, 0.82], np.float32) * ga

    elif s["type"] == "ending":
        a1 = fade(lt, 2.0, 3.2, s["dur"] - 2.6, s["dur"] - 1.6)
        a2 = fade(lt, 4.3, 5.6, s["dur"] - 2.6, s["dur"] - 1.6)
        b1 = text_block(s["line1"], FONT_SERIF, 78, 500, max_w=960)
        b2 = text_block(s["line2"], FONT_SERIF, 70, 450, tuple(s.get("line2_emoji", ())), max_w=960)
        put_text(frame, b1, 1480, a1, rise=(1 - ease((lt - 2.0) / 1.2)) * 14)
        put_text(frame, b2, 1610, a2, rise=(1 - ease((lt - 4.3) / 1.3)) * 14)

    # ------------------------------------------------ cinematic transitions
    flash = 0.0
    for k, sec in enumerate(SCHED):
        st = sec["start"]
        if k > 0:
            # soft white light-dissolve across every section boundary
            strength = 0.95 if sec["type"] in ("reveal", "ending") else 0.28
            w_ = 0.9 if sec["type"] in ("reveal", "ending") else 0.55
            flash = max(flash, strength * math.exp(-((t - st) / w_) ** 2))
    # opening fades up from pure white, the film ends on white
    flash = max(flash, 1 - ease(t / 1.2), ease((t - (TOTAL - 1.4)) / 1.2))
    if flash > 0.001:
        frame[:] = frame * (1 - flash) + flash
    # warm light leak sweeping across at section changes
    for sec in SCHED[1:]:
        u = (t - sec["start"] + 0.8) / 1.8
        if 0 < u < 1:
            xs = -400 + u * (W + 800)
            xx = np.arange(W, dtype=np.float32)
            leak = np.exp(-((xx - xs) / 260) ** 2)[None, :, None] * 0.16 * math.sin(math.pi * u)
            frame[:] = frame * (1 - leak) + np.array([1.0, 0.84, 0.62], np.float32) * leak

    # gentle vignette + film grain
    frame *= VIG
    frame += GRAIN[fi % len(GRAIN)]
    return (np.clip(frame, 0, 1) * 255 + 0.5).astype(np.uint8)


_yy, _xx = np.mgrid[0:H, 0:W].astype(np.float32)
VIG = (1 - 0.06 * np.clip(((_xx - W / 2) / (W / 2)) ** 2 + ((_yy - H / 2) / (H / 2)) ** 2 - 0.35, 0, 1))[..., None]
GRAIN = [np.random.default_rng(i).normal(0, 0.006, (H, W, 1)).astype(np.float32) for i in range(6)]
del _yy, _xx


# ----------------------------------------------------------------------------- subtitles
def srt_time(x):
    ms = int(round(x * 1000))
    return f"{ms // 3600000:02}:{ms // 60000 % 60:02}:{ms // 1000 % 60:02},{ms % 1000:03}"


def write_srt(path):
    cues = []
    for s in SCHED:
        st = s["start"]
        if s["type"] == "opening":
            cues.append((st + 1.0, st + 6.8, s["title"] + " " + s.get("emoji", "")))
        elif s["type"] == "narration":
            cues.append((st + 0.25, st + s["dur"] - 0.15, s["text"]))
        elif s["type"] == "voice":
            for c in s["clip_data"]["cues"]:
                cues.append((st + 0.7 + c["s"], st + 0.7 + c["e"], "לירית: " + c["text"]))
        elif s["type"] == "ending":
            cues.append((st + 2.0, st + s["dur"] - 1.6, s["line1"]))
            cues.append((st + 4.3, st + s["dur"] - 1.6, s["line2"] + " " + "".join(s.get("line2_emoji", []))))
    cues.sort()
    with open(path, "w", encoding="utf-8") as f:
        for n, (a, b, txt) in enumerate(cues, 1):
            f.write(f"{n}\n{srt_time(a)} --> {srt_time(b)}\n‫{txt}‬\n\n")


# ----------------------------------------------------------------------------- audio
def build_audio(out_wav):
    music = P("audio", "music_piano.wav")
    subprocess.run([sys.executable, P("project", "make_music.py"), f"{TOTAL:.3f}", music], check=True)
    inputs, speech_parts = ["-i", music], []
    idx = 1
    for s in SCHED:
        if s["type"] == "narration" and s["has_audio"]:
            inputs += ["-i", P(s["audio"])]
            d = int((s["start"] + 0.5) * 1000)
            speech_parts.append(f"[{idx}:a]aresample=48000,aformat=channel_layouts=stereo,"
                                f"loudnorm=I=-16:TP=-2,adelay={d}|{d}[s{idx}]")
            idx += 1
        elif s["type"] == "voice":
            c = s["clip_data"]
            inputs += ["-ss", str(c["src_start"]), "-t", str(c["src_end"] - c["src_start"]), "-i", CLEAN_WAV]
            d = int((s["start"] + 0.7) * 1000)
            L = c["src_end"] - c["src_start"]
            speech_parts.append(f"[{idx}:a]aresample=48000,aformat=channel_layouts=stereo,"
                                f"afade=t=in:d=0.12,afade=t=out:st={max(0, L - 0.25):.2f}:d=0.25,"
                                f"volume={c.get('gain', 1.0)},adelay={d}|{d}[s{idx}]")
            idx += 1
    if not speech_parts:
        fc = f"[0:a]volume=0.85,apad,atrim=0:{TOTAL:.3f},loudnorm=I=-16:TP=-1.5:LRA=11[out]"
    else:
        labels = "".join(f"[s{k}]" for k in range(1, idx))
        fc = ";".join(speech_parts) + ";" + \
            f"{labels}amix=inputs={idx - 1}:normalize=0,apad,atrim=0:{TOTAL:.3f},asplit=2[sp][key];" \
            f"[0:a]volume=0.8[m];" \
            f"[m][key]sidechaincompress=threshold=0.04:ratio=2.5:attack=60:release=900:makeup=1[duck];" \
            f"[duck][sp]amix=inputs=2:normalize=0,alimiter=limit=0.89,loudnorm=I=-16:TP=-1.5:LRA=11[out]"
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", *inputs, "-filter_complex", fc, "-map", "[out]",
                    "-ar", "48000", "-ac", "2", out_wav], check=True)


# ----------------------------------------------------------------------------- main
def main():
    os.makedirs(P("output"), exist_ok=True)
    if len(sys.argv) > 2 and sys.argv[1] == "--preview":
        for tt in sys.argv[2:]:
            Image.fromarray(render_frame(int(float(tt) * FPS))).save(P("output", f"preview_{tt}.png"))
        return
    print(f"duration {TOTAL:.2f}s, {NFRAMES} frames")
    for s in SCHED:
        print(f"  {s['start']:6.2f}s  {s['type']:9s} {s['dur']:.2f}s")
    tmp_audio = P("output", "_mix.wav")
    build_audio(tmp_audio)
    srt = P("output", "lirit_balaban_memorial.he.srt")
    write_srt(srt)
    tmp_video = P("output", "_video.mp4")
    enc = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24",
                            "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
                            "-c:v", "libx264", "-preset", "slow", "-crf", "17", "-profile:v", "high",
                            "-pix_fmt", "yuv420p", "-r", str(FPS), tmp_video], stdin=subprocess.PIPE)
    with Pool(os.cpu_count()) as pool:
        for k, fr in enumerate(pool.imap(render_frame, range(NFRAMES), chunksize=4)):
            enc.stdin.write(fr.tobytes())
            if k % 150 == 0:
                print(f"  frame {k}/{NFRAMES}", flush=True)
    enc.stdin.close()
    enc.wait()
    out = P("output", "lirit_balaban_memorial.mp4")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp_video, "-i", tmp_audio, "-i", srt,
                    "-map", "0:v", "-map", "1:a", "-map", "2:s", "-c:v", "copy",
                    "-c:a", "aac", "-b:a", "256k", "-c:s", "mov_text",
                    "-metadata:s:s:0", "language=heb", "-metadata:s:a:0", "language=heb",
                    "-metadata", "title=לזכרה של לירית בלבן",
                    "-movflags", "+faststart", "-t", f"{TOTAL:.3f}", out], check=True)
    os.remove(tmp_video)
    os.remove(tmp_audio)
    print("done:", out)


if __name__ == "__main__":
    main()
