"""מייצר את קובצי הקול של הרכבים לתיקייה sounds/ (כולם נוצרים בחישוב, בלי הקלטות).

    python3 build/sounds.py        # צריך numpy, scipy ו-ffmpeg
"""
import pathlib
import subprocess

import numpy as np
from scipy.signal import butter, iirpeak, sosfilt, tf2sos

OUT = pathlib.Path(__file__).resolve().parent.parent / "sounds"
SR = 48000
CT = 1000
rng = np.random.default_rng(7)
nz = lambda n: rng.standard_normal(n)
rms = lambda x: np.sqrt(np.mean(x * x) + 1e-12)
step = lambda x: np.clip(x, 0, 1) ** 2 * (3 - 2 * np.clip(x, 0, 1))


def bp(x,lo,hi,o=2): return sosfilt(butter(o,[lo,min(hi,SR*.49)],'band',fs=SR,output='sos'),x)
def lp(x,f,o=2): return sosfilt(butter(o,f,'low',fs=SR,output='sos'),x)
def hp(x,f,o=2): return sosfilt(butter(o,f,'high',fs=SR,output='sos'),x)
def res(x,modes):
    y=np.zeros_like(x)
    for f,q,g in modes:
        b,a=iirpeak(f,q,fs=SR); y+=g*sosfilt(tf2sos(b,a),x)
    return y
def up(x,n): return np.interp(np.arange(n)/SR,np.arange(len(x))/CT,x)
def combust(k,r,load,start):
    n=int(len(r)*SR/CT); R=up(r,n); L=np.clip(up(load,n),0,1.2)
    cyc=np.cumsum(R/120/SR)
    fire={'tmaxa':[(0,1.),(.5,.93)],'policecar':[(i/6+[0,.006,-.004,.004,-.006,.003][i],[1,.86,.95,.9,1,.84][i]) for i in range(6)],'police':[(0,1.),(.5,.9)]}[k]
    w={'tmaxa':.022,'policecar':.016,'police':.018}[k]
    ex=np.zeros(n); gate=np.zeros(n); jit=1+.16*rng.standard_normal((len(fire),int(cyc[-1])+3))
    for j,(o,a) in enumerate(fire):
        c=cyc-o+1; i=np.floor(c).astype(int); p=c-i; e=(p/w)*np.exp(1-p/w); ex+=e*a*jit[j][i]; gate+=e
    lit=np.ones(n) if not start else step((np.arange(n)/SR-.6)/.06)
    ex=hp(ex,25)*lit
    # צינור פליטה
    M={'tmaxa':[(95,2.2,1.3),(190,3,1.),(410,4,.7),(860,5,.45),(1650,5,.28),(2900,5,.14)],
       'policecar':[(72,1.8,1.3),(150,2.5,1.1),(310,3,.7),(640,4,.38),(1250,4,.22),(2300,4,.1)],
       'police':[(115,2.2,1.2),(240,3,1.1),(520,4,.85),(1050,5,.6),(1950,5,.4),(3300,5,.2)]}[k]
    dark=lp(ex,420)+.35*res(ex,M[:3]); hot=np.tanh(1.7*(ex*.5+res(ex*1.6,M)))
    roar=bp(nz(n),250,2600)*gate*(.12+.75*L)*(.35+R/7000)*lit
    tick=hp(nz(n),3200)*(np.mod(cyc*8,1)<.12)*.10*lit
    y=dark*(.55+.35*L)+hot*(.16+.75*L)+roar*.32+tick*.5
    # איזון: בשרני אבל נשמע גם ברמקול של טלפון
    lo,m1,m2,hi=lp(y,140),bp(y,140,420),bp(y,420,1500),hp(y,1500); n1,n2,n3=bp(nz(n),140,420),bp(nz(n),420,1500),bp(nz(n),1500,7000); G=gate/gate.mean()
    env=lambda q: np.sqrt(np.maximum(lp(q*q,4,1),0))+1e-5
    E0=env(lo+m1); y=lo*.75+m1*1.15*np.clip(E0*.8/env(m1),.5,2.5)+m2*np.clip(E0*(.32+.33*L)/env(m2),.5,9)+hi*np.clip(E0*(.10+.15*L)/env(hi),.3,9)+E0*G*(.06*n2+.035*n3)*(.5+L)
    y=np.tanh(y/rms(y)*.45)*rms(y)/.45
    y*=(.34+.66*np.minimum(L,1))*(.72+.5*R/8000)
    if k=='tmaxa': # רצועת הינע
        ph=np.cumsum(R/60*9.3/SR); y+=.05*np.sin(2*np.pi*ph)*(R/6000)**1.5
    if k!='policecar': # שיניים/שרשרת
        ph=np.cumsum(R/60*23/SR); y+=.022*np.sin(2*np.pi*ph)*(R/7000)
    if start: # מתנע
        T=np.arange(n)/SR; g=step((T-.12)/.03)*(1-step((T-.68)/.05)); chug=.55+.45*np.sin(2*np.pi*(8.5 if k=='policecar' else 11)*T)
        ph=np.cumsum((330+90*chug)/SR); st=sum(np.sin(2*np.pi*ph*h+h)/h for h in (1,2,3,5,7)); y+=g*(chug*(.17*st+.2*bp(nz(n),500,3500)))
        y+=.6*bp(nz(n),900,3000)*np.exp(-np.maximum(T-.11,0)/.008)*(T>.11)
    return y


LEAD = SR  # שנייה של הרצה לפני הלולאה, כדי שהמסננים יתייצבו


def seam(y, n):
    """לולאה בלי קליק: סוף ההקלטה מתמזג לתוך ההתחלה. n הוא מספר שלם של מחזורים."""
    fade = SR // 4
    a = y[LEAD:LEAD + n].copy()
    k = np.linspace(0, 1, fade)
    a[:fade] = a[:fade] * k + y[LEAD + n:LEAD + n + fade] * (1 - k)
    return a


def petrol(kind, rpm, load, seconds):
    """מנוע בנזין בסל"ד קבוע. 40 סיבובים הם מספר שלם של מחזורים לכל הצלילים."""
    blocks = max(1, round(seconds * rpm / 60 / 40))
    n = round(blocks * 40 * 60 / rpm * SR)
    exact = blocks * 40 * 60 * SR / n
    m = int((n + LEAD + SR // 2) / SR * CT) + 2
    return seam(combust(kind, np.full(m, exact), np.full(m, load), False), n)


def electric(kind, seconds=3.0):
    """מנוע חשמלי במהירות נסיעה; המשחק משנה את הגובה לפי המהירות."""
    n = round(seconds * SR)
    t = np.arange(n + LEAD + SR // 2) / SR
    tone = lambda hz: 2 * np.pi * round(hz * seconds) / seconds * t
    motors, harmonics = {
        "inoko": ([(350, 1)], [(1, .5), (2, .28), (3, .22), (6, .5), (12, .12)]),
        "nami": ([(400, 1), (409, .85)], [(1, .55), (2, .3), (3, .2), (6, .55), (12, .2)]),
        "soron": ([(560, 1)], [(1, .6), (2, .45), (4, .3), (6, .38), (8, .15)]),
    }[kind]
    y = np.zeros(len(t))
    for hz, gain in motors:
        p = tone(hz)
        for h, g in harmonics:
            y += gain * g * np.sin(h * p + h * 1.3 + .25 * np.sin(p))
    if kind == "soron":  # שרשרת
        c = tone(640)
        y += .3 * np.sin(c) + .18 * np.sin(2 * c) + .5 * bp(nz(len(t)), 1400, 5200) * (.35 + .65 * (np.sin(c / 2) > .3))
    else:
        y += .3 * bp(nz(len(t)), 900, 3800)
    return seam(lp(y + .5 * bp(nz(len(t)), 110, 900), 7500), n)


def start_petrol():
    t = np.arange(int(1.9 * CT)) / CT
    f = step((t - .62) / .12)
    r = 230 * (1 - f) + 1250 * f + np.exp(-np.maximum(t - .72, 0) / .22) * (t > .72) * 1700
    load = .15 + (t > .62) * np.exp(-np.maximum(t - .62, 0) / .3) * .6
    y = combust("tmaxa", r, load, True)
    n = len(y)
    return y * (1 - step((np.arange(n) / SR - 1.3) / .55))


def start_electric():
    t = np.arange(int(.75 * SR)) / SR
    y = .4 * bp(nz(len(t)), 1200, 4200) * np.exp(-np.maximum(t - .03, 0) / .006) * (t > .03)
    for at, hz in ((.12, 1320), (.28, 1760), (.44, 2640)):
        e = step((t - at) / .006) * (1 - step((t - at - .09) / .05))
        y += .3 * e * (np.sin(2 * np.pi * hz * t) + .25 * np.sin(6 * np.pi * hz * t))
    return y


def siren(kind):
    """סירנה אלקטרונית: יללה ארוכה, מהיר, לייזר, וצופר. לולאות שנסגרות בדיוק"""
    seconds, sweep, low, high = {"wail": (4.4, 4.4, 560, 1480), "yelp": (3.3, .33, 640, 1560), "phaser": (2.0, .08, 720, 1700), "horn": (1.0, 1, 0, 0)}[kind]
    n = round(seconds * SR)
    t = np.arange(n) / SR
    if kind == "horn":  # שני צופרים צורמים יחד. תדרים שלמים, אז הלולאה נסגרת
        x = sum(np.tanh(3 * np.sin(2 * np.pi * f * t) + 1.2 * np.sin(4 * np.pi * f * t + .7)) for f in (311, 392)) * .5
        x *= .85 + .15 * np.sin(2 * np.pi * 60 * t)
    else:
        c = np.mod(t / sweep, 1)
        rise = .4 if kind == "wail" else .45
        shape = np.where(c < rise, np.sin(np.minimum(c / rise, 1) * np.pi / 2), np.cos(np.clip((c - rise) / (1 - rise), 0, 1) * np.pi / 2) ** 1.3)
        f = low * (high / low) ** shape
        f *= round(f.sum() / SR) / (f.sum() / SR)  # מספר שלם של תנודות
        p = 2 * np.pi * np.cumsum(f) / SR
        x = np.tanh(2.6 * (np.sin(p) + .5 * np.sin(2 * p + .4) + .35 * np.sin(3 * p)))
    # הרמקול של הניידת: צר וצורם. ואז החזרות מהבניינים ברחוב
    x = np.tile(x, 3)
    x = .45 * x + res(x, [(900, 2.5, .5), (1500, 3, .6), (2700, 3, .5)])
    x = lp(hp(x, 300 if kind == "horn" else 420), 5600)[n:2 * n]
    y = x.copy()
    for delay, gain in ((.061, .22), (.113, .17), (.187, .12), (.29, .08)):
        y += gain * np.roll(lp(np.tile(x, 2), 2400)[n:], round(delay * SR))
    return y


def suspension():
    """בולם שנסגר: חבטה עמומה וחריקה קצרה של קפיץ"""
    t = np.arange(int(.42 * SR)) / SR
    thud = np.sin(2 * np.pi * (62 * t + 1.6 * (1 - np.exp(-t / .03)))) * np.exp(-t / .07)
    click = bp(nz(len(t)), 500, 2600) * np.exp(-t / .012)
    coil = sum(g * np.sin(2 * np.pi * f * t) * np.exp(-t / d) for f, g, d in ((410, .1, .1), (873, .07, .07), (1390, .04, .05)))
    hiss = bp(nz(len(t)), 1500, 5000) * step(t / .05) * np.exp(-t / .1) * .12
    return (thud + .6 * click + coil + hiss) * step(t / .002) * (1 - step((t - .32) / .1))


def skid(seconds=2.0):
    """צמיג שמחליק: לולאה"""
    n = round(seconds * SR)
    t = np.arange(n + LEAD + SR // 2) / SR
    wob = 2 * np.pi * (1050 * t) + 9 * np.sin(2 * np.pi * 3 * t) + 3 * np.sin(2 * np.pi * 11 * t)
    y = np.tanh(1.5 * np.sin(wob) + .8 * np.sin(1.5 * wob)) * (.7 + .3 * np.sin(2 * np.pi * 23 * t))
    return seam(lp(.5 * y + bp(nz(len(t)), 700, 2600), 6000), n)


def save(name, y, level):
    y = y / rms(y[np.abs(y) > np.abs(y).max() * .02]) * 10 ** (level / 20)
    peak = np.abs(y).max()
    if peak > .85:
        y = np.tanh(y / .85) * .85
    raw = (y * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "-",
                    "-map_metadata", "-1", "-fflags", "+bitexact", "-c:a", "libvorbis", "-q:a", "6", str(OUT / f"{name}.ogg")], input=raw, check=True)
    print(f"{name:16} {len(y) / SR:.2f}s peak {np.abs(y).max():.2f}")


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    for kind in ("inoko", "nami", "soron"):
        save(f"{kind}_run", electric(kind), -17)
    # הסל"ד כאן חייב להתאים ל-Rpm ב-Config.Engines
    save("tmaxa_run", petrol("tmaxa", 5000, .85, 3), -14)
    save("policecar_run", petrol("policecar", 3600, .85, 3), -14)
    save("police_run", petrol("police", 5600, .85, 3), -14)
    save("bike_idle", petrol("tmaxa", 1250, .12, 4), -16)
    save("car_idle", petrol("policecar", 780, .12, 6), -16)
    save("start_petrol", start_petrol(), -15)
    save("start_electric", start_electric(), -17)
    save("suspension", suspension(), -14)
    save("skid", skid(), -17)
    for kind in ("wail", "yelp", "phaser", "horn"):
        save(f"siren_{kind}", siren(kind), -15)
