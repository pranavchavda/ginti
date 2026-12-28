"""Generates Ginti's placeholder sound effects from scratch. Run: python3 tools/make_sounds.py
A real recording saved as sounds/recorded/<name>.wav/.ogg/.mp3 replaces the generated one."""
import wave, pathlib
import numpy as np
R = 44100
rng = np.random.default_rng(1992)
out = pathlib.Path(__file__).parent.parent / "sounds"
T = lambda s: np.arange(int(R * s)) / R

def save(name, x, peak=0.8):
    x = x - x.mean()
    x = x / (np.abs(x).max() + 1e-9) * peak
    with wave.open(str(out / f"{name}.wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R)
        w.writeframes((x * 32767).astype("<i2").tobytes())

def noise(s, shape):
    """Noise with a given spectrum. It is periodic, so it loops without a click."""
    n = int(R * s)
    f = np.fft.rfftfreq(n, 1 / R)
    x = np.fft.irfft(shape(f) * np.exp(2j * np.pi * rng.random(f.size)), n)
    return x / np.abs(x).max()

band = lambda lo, hi: lambda f: np.exp(-(np.log(np.maximum(f, 1) / np.sqrt(lo * hi)) / np.log(hi / lo) * 1.6) ** 2)
env = lambda t, a, d: np.minimum(t / a, 1) * np.exp(-t / d)

def engine(name, fire, s, rough, tones, hiss, body):
    """Repeating combustion pulses through a resonant body; whole cycles only, so it loops."""
    n = int(R * s); x = np.zeros(n); count = round(fire * s)
    k = T(0.12)
    for i in range(count):
        at = int(i * n / count + rng.normal(0, rough * R * 0.0006)) % n
        p = sum(a * np.sin(2 * np.pi * f * k + rng.random()) * np.exp(-k * d) for f, a, d in tones)
        p = p * (1 + rng.normal(0, rough)) * (1.0 if i % 4 else 1.18)
        x[(at + np.arange(k.size)) % n] += p
    x = x / np.abs(x).max()
    save(name, np.tanh(1.8 * x) + hiss * noise(s, body))

engine("engine_car", 27, 3, 0.10, [(62, 1, 34), (118, .7, 45), (240, .3, 70), (610, .10, 120)], 0.10, band(300, 2500))
engine("engine_auto", 34, 3, 0.22, [(95, .8, 60), (210, 1, 85), (480, .6, 130), (1150, .28, 200)], 0.14, band(700, 5000))
engine("engine_bus", 19, 4, 0.12, [(38, 1, 20), (74, .9, 28), (155, .5, 50), (900, .16, 170), (1700, .08, 260)], 0.16, band(200, 3000))

def horn(name, freqs, s, bright, wobble=0.0):
    t = T(s); x = 0
    for f in freqs:
        ph = 2 * np.pi * f * t + wobble * np.sin(2 * np.pi * 23 * t)
        x = x + sum(np.sin(ph * h) / h ** bright for h in range(1, 16) if f * h < 16000)
    gate = np.minimum(t / 0.012, 1) * np.minimum((s - t) / 0.04, 1)
    save(name, np.tanh(x * 0.9) * gate, 0.7)

horn("horn_car", [392, 494], 0.42, 0.9)
horn("horn_auto", [610], 0.22, 0.55, 0.9)
horn("horn_bus", [233, 294, 349], 0.75, 0.7)
horn("horn_train", [311, 370], 2.4, 1.0, 0.1)

t = T(0.9)
for i in range(4):
    k = T(0.24)
    thud = np.sin(2 * np.pi * (85 + 8 * i) * k) * env(k, .002, .022)
    grit = noise(.24, band(900, 5000)) * env(k, .004, .03) * .5
    wet = noise(.24, band(2500, 9000)) * env(np.maximum(k - .03, 0), .015, .045) * .42
    save(f"step_{i}", thud + grit + wet, 0.6)
save("door", np.sin(2 * np.pi * 72 * t) * env(t, .002, .06) + noise(.9, band(200, 2200)) * env(t, .001, .035) + .25 * np.sin(2 * np.pi * 1240 * t) * env(t, .001, .02))
t = T(1.1)
crank = np.sin(2 * np.pi * 95 * t) * (0.55 + 0.45 * np.sign(np.sin(2 * np.pi * 8.5 * t)))
save("starter", (crank + .6 * noise(1.1, band(400, 2600)) * (0.5 + 0.5 * np.sin(2 * np.pi * 8.5 * t))) * np.minimum(t / .03, 1) * np.minimum((1.1 - t) / .08, 1), 0.6)
t = T(0.7)
save("crash", noise(.7, band(150, 3500)) * env(t, .001, .10) + .5 * np.sin(2 * np.pi * 58 * t) * env(t, .001, .12) + .15 * np.sin(2 * np.pi * 2100 * t) * env(t, .001, .2))
t = T(1.0)
save("skid", (sum(np.sin(2 * np.pi * f * t + 3 * np.sin(2 * np.pi * 7 * t)) for f in (870, 1130, 1420)) * .3 + noise(1, band(700, 3000))) * np.minimum(t / .05, 1) * np.minimum((1 - t) / .25, 1), 0.5)
save("splash", noise(1, band(700, 7000)) * env(t, .03, .22), 0.6)

drops = np.zeros(R * 8)
for _ in range(2600):
    k = T(.012); a = rng.integers(0, drops.size); f = rng.uniform(1800, 6500)
    drops[(a + np.arange(k.size)) % drops.size] += rng.random() ** 3 * np.sin(2 * np.pi * f * k) * np.exp(-k * 500)
save("rain", noise(8, lambda f: band(900, 9000)(f) + .25 * band(150, 900)(f)) + .8 * drops, 0.6)
tin = np.zeros(R * 6)
for _ in range(1500):
    k = T(.05); a = rng.integers(0, tin.size); f = rng.uniform(500, 2400)
    tin[(a + np.arange(k.size)) % tin.size] += rng.random() ** 2 * np.sin(2 * np.pi * f * k) * np.exp(-k * 130)
save("rain_roof", tin / np.abs(tin).max() + .3 * noise(6, band(300, 2500)), 0.6)
save("city", noise(10, lambda f: 1 / np.maximum(f, 40) ** .9 * (f < 1400)) * (1 + .25 * np.sin(2 * np.pi * T(10) / 5)), 0.6)
t = T(7)
save("thunder", noise(7, lambda f: 1 / np.maximum(f, 25) ** 1.1 * (f < 700)) * np.minimum(t / .25, 1) * np.exp(-t / 2.1) * (1 + .6 * np.sin(2 * np.pi * .9 * t + 2 * np.sin(2 * np.pi * .37 * t))))
pops = np.zeros(R * 4)
for _ in range(420):
    k = T(.006); a = rng.integers(0, pops.size)
    pops[(a + np.arange(k.size)) % pops.size] += rng.random() ** 4 * rng.normal(size=k.size) * np.exp(-k * 700)
save("frying", noise(4, band(2500, 11000)) * .5 + pops, 0.5)

def voice(s, pitch, pace):
    """Wordless speech: a buzzing source, vowel resonances and syllable rhythm."""
    n = int(R * s); x = np.zeros(n); at = int(rng.random() * .4 * R)
    vowels = [(700, 1150), (320, 2200), (480, 900), (520, 1800), (350, 800)]
    while at < n - R // 2:
        L = rng.uniform(.09, .24) / pace; k = T(L); f1, f2 = vowels[rng.integers(5)]
        p = pitch * rng.uniform(.88, 1.2); ph = 2 * np.pi * np.cumsum(p * (1 - .12 * k / L)) / R
        y = sum(np.sin(h * ph) / h * (np.exp(-((h * p - f1) / 130) ** 2) + .55 * np.exp(-((h * p - f2) / 190) ** 2) + .05) for h in range(1, 28))
        x[at:at + k.size] += y * np.sin(np.pi * k / L) ** .7
        at += int(R * (L * .92 + (rng.uniform(.3, 1.1) if rng.random() < .13 else 0)))
    return x
save("crowd", sum(np.roll(voice(9, rng.choice([105, 120, 135, 195, 220]) * rng.uniform(.9, 1.1), rng.uniform(.9, 1.2)), rng.integers(R * 9)) * rng.uniform(.3, 1) for _ in range(16)), 0.6)
for i in range(3):
    save(f"chatter_{i}", voice(2.2, [112, 128, 205][i], 1.05), 0.5)
t = T(.42)
for i in range(2):
    f = (560 + 60 * i) * (1 - .18 * t / .42)
    ph = 2 * np.pi * np.cumsum(f) / R + 1.3 * np.sin(2 * np.pi * 62 * t)
    save(f"crow_{i}", (sum(np.sin(h * ph) * w for h, w in ((1, .4), (2, .9), (3, 1), (4, .6), (5, .35))) + .5 * noise(.42, band(900, 3500))) * np.sin(np.pi * t / .42) ** .5, 0.5)
t = T(1.3)
ring = sum(np.sin(2 * np.pi * f * t) * a for f, a in ((2650, 1), (4210, .5), (6100, .25)))
save("cycle_bell", ring * (np.exp(-t * 7) + .8 * (t > .16) * np.exp(-np.maximum(t - .16, 0) * 6)), 0.4)
print(len(list(out.glob("*.wav"))), "sounds written")
