#!/usr/bin/env python3
"""Synthesise an original, gentle piano piece (no third-party music, no licensing issues).

Usage: python3 make_music.py <duration_seconds> <out.wav>
"""
import sys
import numpy as np
import wave

SR = 48000
BPM = 66
BEAT = 60.0 / BPM


def midi_hz(m):
    return 440.0 * 2 ** ((m - 69) / 12)


def piano_note(m, dur, vel):
    """Additive piano-like tone: slightly inharmonic partials, hammer attack, two-stage decay."""
    f0 = midi_hz(m)
    n = int(SR * (dur + 2.5))
    t = np.arange(n) / SR
    B = 0.0004  # inharmonicity
    out = np.zeros(n)
    for k in range(1, 12):
        fk = k * f0 * np.sqrt(1 + B * k * k)
        if fk > SR / 2 - 1000:
            break
        amp = (1.0 / k ** 1.3) * (1.0 if k < 4 else 0.6)
        decay = (1.2 + 0.25 * k) * (f0 / 260) ** 0.35
        detune = 1 + 0.0007 * np.sin(k)
        env = 0.65 * np.exp(-t * decay) + 0.35 * np.exp(-t * decay * 0.18)
        out += amp * env * (np.sin(2 * np.pi * fk * t) + 0.3 * np.sin(2 * np.pi * fk * detune * t))
    attack = np.minimum(1, t / 0.006)
    release_start = dur
    rel = np.where(t > release_start, np.exp(-(t - release_start) * 3.0), 1.0)
    return out * attack * rel * vel


def reverb(x, seconds=3.2, mix=0.32):
    n = int(SR * seconds)
    t = np.arange(n) / SR
    rng = np.random.default_rng(7)
    ir = rng.standard_normal(n) * np.exp(-t * 2.2)
    ir[: int(0.02 * SR)] *= np.linspace(0, 1, int(0.02 * SR))
    ir /= np.sqrt((ir ** 2).sum())
    L = len(x) + n
    N = 1 << int(np.ceil(np.log2(L)))
    wet = np.fft.irfft(np.fft.rfft(x, N) * np.fft.rfft(ir, N), N)[:L]
    dry = np.pad(x, (0, n))
    return (1 - mix) * dry + mix * wet * 0.9


def compose(total):
    # A-minor / C-major: Am  F  C  G | Am  F  C  E  ... (4 beats per chord)
    prog = [
        (57, [57, 64, 69, 72]),  # Am
        (53, [53, 60, 65, 69]),  # F
        (48, [55, 60, 64, 67]),  # C
        (55, [55, 62, 67, 71]),  # G
        (57, [57, 64, 69, 72]),  # Am
        (53, [53, 60, 65, 69]),  # F
        (48, [55, 60, 64, 67]),  # C
        (52, [52, 59, 64, 68]),  # E
    ]
    melody = [  # (beat offset within 8-bar loop, midi, length in beats)
        (0, 76, 2), (2, 74, 1), (3, 72, 1), (4, 72, 3), (7, 69, 1),
        (8, 67, 2), (10, 69, 1), (11, 71, 1), (12, 74, 4),
        (16, 76, 2), (18, 77, 1), (19, 76, 1), (20, 74, 3), (23, 72, 1),
        (24, 72, 2), (26, 71, 1), (27, 69, 1), (28, 68, 4),
    ]
    events = []
    loop_beats = 32
    beat = 0.0
    loop_i = 0
    while beat * BEAT < total:
        for ci, (bass, arp) in enumerate(prog):
            b0 = beat + ci * 4
            if b0 * BEAT >= total:
                break
            events.append((b0 * BEAT, bass - 12, 4 * BEAT, 0.55))
            pattern = [0, 1, 2, 3, 2, 1, 2, 3]
            for j, p in enumerate(pattern):
                events.append(((b0 + j * 0.5) * BEAT, arp[p], 1.2 * BEAT, 0.20 + 0.04 * (j % 2 == 0)))
        if loop_i >= 1:  # melody enters on the second pass, the first pass stays sparse
            for off, m, ln in melody:
                tt = (beat + off) * BEAT
                if tt < total:
                    events.append((tt, m, ln * BEAT, 0.42))
        beat += loop_beats
        loop_i += 1
    return events


def main():
    total = float(sys.argv[1])
    out = sys.argv[2]
    n = int(SR * (total + 4))
    mix = np.zeros(n)
    rng = np.random.default_rng(3)
    for t0, m, dur, vel in compose(total):
        t0 += rng.uniform(-0.008, 0.008)  # humanise
        x = piano_note(m, dur, vel * rng.uniform(0.9, 1.05))
        i = max(0, int(t0 * SR))
        j = min(n, i + len(x))
        mix[i:j] += x[: j - i]
    mix = reverb(mix)[:n]
    # fade in / fade out, trim to the exact length
    mix = mix[: int(SR * total)]
    fi = int(SR * 2.0)
    fo = int(SR * 4.0)
    mix[:fi] *= np.linspace(0, 1, fi) ** 2
    mix[-fo:] *= np.linspace(1, 0, fo) ** 1.5
    mix /= np.max(np.abs(mix)) + 1e-9
    mix *= 0.7
    # gentle stereo widening via tiny delay
    d = int(0.011 * SR)
    left = mix
    right = np.concatenate([np.zeros(d), mix[:-d]]) * 0.92 + mix * 0.08
    st = np.stack([left, right], 1)
    pcm = (np.clip(st, -1, 1) * 32767).astype(np.int16)
    with wave.open(out, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    print("wrote", out, total, "s")


if __name__ == "__main__":
    main()
