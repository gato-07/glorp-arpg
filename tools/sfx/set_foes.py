"""Enemigos y jefes: rugidos, ataques y muertes.

Amenaza = más grave y más sucio que el héroe. Cada jefe tiene su materia y no la comparte:
Matriarca baba y esporas · Coloso piedra y horno · Serafín hielo y coro · Anguila agua y arco ·
Bonewright latón y hueso · Arconte vacío y cinta · Escorpión vidrio y arena · Reina ala y cera ·
Bibliotecario papel, madera y tinta. Avisos: crecen o laten. Impactos: secos y con escombros."""
from lab import *  # noqa: F401,F403
import numpy as np
from lab import (BELL, GLASS, PLATE, SR, STEEL, TAU, WOOD, arc, bell, bp, burst, click, crack, crackle, curve, decay, drive, flesh,
                 grains, growl, hp, lp, modes, n, norm, osc, pink, shimmer, struck, sweep_bp, thump, tilt, tt, voices, wander, white, whoosh)


# --- Ladrillos propios ---------------------------------------------------------------

def lay(*layers, warm=1.25):
    """Como mix, pero cada capa entra a pico 1: la ganancia escrita es la que se oye."""
    total = max(int(at * SR) + len(x) for x, at, _ in layers)
    out = np.zeros(total)
    for x, at, g in layers:
        i = int(at * SR)
        out[i:i + len(x)] += norm(x) * g
    return drive(out, warm)


def swell(x, peak=0.8, up=1.6, floor=0.22):
    """Crece hacia el golpe, pero ya se oye desde el primer instante."""
    e = bell(len(x) / SR, peak, up, 1.0)[:len(x)]
    return x[:len(e)] * (floor * (1 - np.linspace(0, 1, len(e)) ** 6) + (1 - floor) * e)


def hit(r, body=130, end=42, dur=0.45, bite=3.0, dust=1800):
    """Mordida, cuerpo y polvo: base de los golpes que caen."""
    return lay((crack(r, 0.05, bite), 0, 0.55), (click(r, 0.008, 900, 6000), 0, 0.4), (thump(dur, body, end, dur * 0.3, 0.035, 2.6), 0, 1.0),
               (burst(r, dur, dust, 160, dur * 0.2, 0.6), 0.004, 0.6))


def smooth_edge(x, attack=0.003, release=0.032):
    """Suaviza arranque (3 ms) y cola (25-40 ms) para evitar clics y cortes secos."""
    y = x.copy()
    a = min(len(y) // 4, max(2, n(attack)))
    b = min(len(y) // 3, max(2, n(release)))
    y[:a] *= 0.5 - 0.5 * np.cos(np.linspace(0, np.pi, a))
    y[-b:] *= 0.5 + 0.5 * np.cos(np.linspace(0, np.pi, b))
    return y


def body_band(r, dur, lo=150, hi=300, tau=None):
    """Cuerpo cálido en 150-300 Hz sin glide caricaturesco."""
    return bp(pink(r, dur, 0.7), lo, hi, 2) * decay(dur, tau or dur * 0.28, 0.003)


def dry_punch(r, dur=0.14, lo=90, hi=180):
    """Golpe seco en 90-180 Hz sin barrido tonal limpio."""
    return bp(pink(r, dur, 0.8), lo, hi, 2) * decay(dur, dur * 0.22, 0.0025)


def wet_pop(r, lo=240, hi=1200, q=2.6):
    """Micro-estallido bandpass (Q <= 3) en lugar de burbuja senoidal."""
    f = np.exp(r.uniform(np.log(lo), np.log(hi)))
    d = r.uniform(0.02, 0.065)
    return sweep_bp(pink(r, d, 0.35), f * (1 + wander(r, d, 30, 0.14)), min(q, 3.0)) * bell(d, 0.28, 1.2, 1.6)


def wet_pops(r, dur, count, lo=240, hi=1200, q=2.6, spread=1.1, falloff=0.6):
    return grains(r, dur, count, lambda qg: wet_pop(qg, lo, hi, q), spread, falloff)


def jitter_env(r, dur, rate, depth=0.82, jitter=0.25):
    """Modulador suave con jitter ±25% en periodo de pulsos (sin trino mecánico)."""
    c = n(dur)
    rv = np.full(c, float(rate)) if np.isscalar(rate) else np.asarray(rate, dtype=float)
    env = np.zeros(c)
    t = r.uniform(0.0, 0.012)
    while t < dur:
        idx = min(c - 1, int(t * SR))
        per = (1.0 / max(2.0, rv[idx])) * r.uniform(1.0 - jitter, 1.0 + jitter)
        w = max(8, int(per * r.uniform(0.75, 1.08) * SR))
        i0 = int(t * SR)
        i1 = min(c, i0 + w)
        if i1 > i0:
            win = 0.5 - 0.5 * np.cos(TAU * np.linspace(0, 1, i1 - i0))
            env[i0:i1] = np.maximum(env[i0:i1], win * r.uniform(0.72, 1.0))
        t += per
    return (1.0 - depth) + depth * env


def cut_nasal(x, lo=2000.0, hi=4000.0, amt=0.65):
    """Recorta nasalidad en 2-4 kHz para que los rugidos no suenen a vocoder."""
    s = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    mid = np.sqrt(lo * hi)
    bw = np.log2(hi / lo) * 0.65
    dip = 1.0 - amt * np.exp(-0.5 * ((np.log2(np.maximum(f, 20.0) / mid)) / bw) ** 2)
    return np.fft.irfft(s * dip, len(x))


def inhale(r, dur=0.16, lo=260, hi=1400):
    """Inhalación breve de aire entre sílabas."""
    f = curve(dur, (0, lo), (1, hi)) * (1 + wander(r, dur, 18, 0.16))
    x = sweep_bp(pink(r, dur, 0.45), f, 1.8) + bp(white(r, dur), 850, 2200, 1) * 0.16
    return smooth_edge(x * bell(dur, 0.72, 1.4, 2.2), 0.012, 0.025)


def syllable(r, dur, f0, f1, formants, rough=0.8, size=1.0):
    """Sílaba de bestia con formantes y tono propios, sin rigidez de vocoder."""
    f = curve(dur, (0, f0), (0.3, f0 * r.uniform(1.04, 1.18)), (1, f1)) * (1 + wander(r, dur, 13, 0.09 * rough))
    sub = np.sign(np.sin(TAU * np.cumsum(f * 0.5) / SR + wander(r, dur, 8, 1.3)))
    src = osc(f, kind="saw") * (1 + rough * sub * 0.42) + pink(r, dur, 0.45) * (0.55 + rough * 0.5)
    x = sum(sweep_bp(src, fo / size * (1 + wander(r, dur, 6, 0.18)), 3.2) * g for fo, g in formants)
    x = drive(x * 1.8 + lp(src, 240 / size) * 0.85, 1.45)
    return smooth_edge(cut_nasal(x) * bell(dur, r.uniform(0.18, 0.34), 0.8, 1.5), 0.008, 0.035)


def bubble(r, lo=180, hi=620):
    return wet_pop(r, lo, hi, 2.8)


def bubbles(r, dur, count, lo=180, hi=620, spread=1.0, falloff=0.6):
    return wet_pops(r, dur, count, lo, hi, 2.8, spread, falloff)


def slime(r, dur, f0=700, f1=180, rate=26.0):
    """Baba que se estira: ruido por dos bocas que se abren y cierran a tirones."""
    g = np.clip(0.45 + wander(r, dur, rate, 0.9), 0, 1.4)
    a = sweep_bp(pink(r, dur, 0.5), curve(dur, (0, f0), (1, f1)) * (1 + wander(r, dur, rate * 1.4, 0.45)), 5.0)
    b = sweep_bp(pink(r, dur, 0.3), curve(dur, (0, f0 * 2.7), (1, f1 * 3.1)) * (1 + wander(r, dur, rate, 0.4)), 4.0)
    return (a + b * 0.5) * g


def rocks(r, dur, count, lo=160, hi=900, spread=1.7):
    """Pedruscos: golpes opacos con su arenilla."""
    def one(q):
        f = np.exp(q.uniform(np.log(lo), np.log(hi)))
        d = q.uniform(0.03, 0.10)
        return struck(q, d, f, WOOD, 0.012, 0.7, 0.12) + bp(white(q, d), f * 2, f * 9) * decay(d, 0.007, 0.0003) * 1.6
    return grains(r, dur, count, one, spread, 1.2)


def shards(r, dur, count, lo=1300, hi=4200, spread=1.8, tau=0.035):
    """Cristales que caen: cada uno su tono y su canto."""
    def one(q):
        d = q.uniform(0.05, 0.16)
        return struck(q, d, np.exp(q.uniform(np.log(lo), np.log(hi))), GLASS, tau, 0.62, 0.05)
    return grains(r, dur, count, one, spread, 1.3)


def bones(r, dur, count, lo=480, hi=1500, spread=1.5):
    """Huesos: madera hueca muy corta con chasquido."""
    def one(q):
        d = q.uniform(0.035, 0.09)
        x = struck(q, d, np.exp(q.uniform(np.log(lo), np.log(hi))), (1.0, 1.83, 3.1, 4.9), 0.014, 0.7, 0.06)
        x[:n(0.012)] += click(q, 0.002, 1200, 7000)[:n(0.012)] * 0.6
        return x
    return grains(r, dur, count, one, spread, 1.0)


def scrap(r, dur, count, lo=260, hi=1100, spread=1.6):
    """Chapa y tornillos."""
    return grains(r, dur, count, lambda q: struck(q, q.uniform(0.06, 0.18), np.exp(q.uniform(np.log(lo), np.log(hi))), PLATE, 0.035, 0.75, 0.05), spread, 1.2)


def sand(r, dur, lo=900, hi=5200, rate=45.0):
    x = bp(white(r, dur), lo, hi, 1) * np.clip(0.5 + wander(r, dur, rate, 0.6), 0, 1.3)
    return x + crackle(r, dur, 420, lo, hi, 0.0007) * 0.6


def paper(r, dur, rate=30.0, lo=700, hi=7500):
    """Hojas: aletazos de aire con pliegues que crujen."""
    f = np.clip(np.sin(TAU * np.cumsum(rate * (1 + wander(r, dur, 9, 0.35))) / SR), 0, 1) ** 1.5
    x = bp(pink(r, dur, 0.25), lo, hi, 1) * (0.25 + f)
    return x + crackle(r, dur, 160, 1500, 9000, 0.0012) * 0.5


def flap(r, dur=0.07, tone=1800):
    """Una hoja que chasca."""
    return burst(r, dur, tone * 2.4, tone * 0.5, dur * 0.25, 0.3, 1.0) + bp(white(r, dur), tone, tone * 4) * decay(dur, 0.008, 0.0004) * 1.8


def wings(r, dur, f0, f1, bugs=4, body=520):
    """Alas: aire troceado a la cadencia del batir; varias, nunca al unísono."""
    out = np.zeros(n(dur))
    for _ in range(bugs):
        f = curve(dur, (0, f0), (1, f1)) * r.uniform(0.94, 1.07) * (1 + wander(r, dur, 11, 0.035))
        ph = TAU * np.cumsum(f) / SR + r.uniform(0, TAU)
        beat = np.clip(np.sin(ph), 0, 1) ** 2.2
        air = beat * (0.55 + pink(r, dur, 0.3) * 2.2)
        out += (sweep_bp(air, body * r.uniform(0.8, 1.3), 2.0) + sweep_bp(air, body * 3.6, 2.5) * 0.45) * (0.7 + wander(r, dur, 6, 0.3))
    return drive(out, 1.6)


def rubble_growl(r, dur, f0, f1, size, rough):
    return growl(r, dur, f0, f1, rough, size) * bell(dur, 0.16, 0.7, 1.3)


def pulse(x, rate, depth=0.7, r=None):
    """Latido de aviso."""
    d = len(x) / SR
    k = 1 - depth * (0.5 + 0.5 * np.cos(TAU * np.cumsum(np.full(len(x), float(rate)) if np.isscalar(rate) else rate[:len(x)]) / SR + np.pi))
    return x * k * (1 if r is None else 1 + wander(r, d, 20, 0.15)[:len(x)])


def reverse(x):
    return x[::-1].copy()


def zapp(r, dur=0.22, base=80):
    """Descarga: latigazo, arco y golpe de aire."""
    return lay((crack(r, 0.06, 6.0), 0, 1.0), (arc(r, dur, base, 420) * decay(dur, dur * 0.35), 0.004, 0.7), (thump(dur, 170, 55, dur * 0.22, 0.02, 2.5), 0, 0.7))


# --- Matriarca Fúngica: baba, esporas, bolsas que se hinchan ------------------------------

def roar_matriarch(r, v):
    # Arcadas irregulares con formantes distintos, inhalaciones húmedas y recorte nasal 2-4 kHz
    s1 = syllable(r, 0.36, 132, 86, ((440, 1.0), (980, 0.55), (1650, 0.25)), 1.05, 1.25)
    s2 = syllable(r, 0.44, 114, 72, ((360, 1.0), (840, 0.6), (1480, 0.2)), 1.15, 1.32)
    s3 = syllable(r, 0.52, 98, 58, ((310, 1.0), (720, 0.55), (1320, 0.2)), 1.2, 1.35)
    g1 = lay((wet_pops(r, 0.28, 10, 160, 620, 2.6, 0.9, 0.3), 0, 0.9), (slime(r, 0.28, 340, 760, 20) * bell(0.28, 0.55), 0, 0.7))
    g2 = lay((wet_pops(r, 0.34, 12, 140, 540, 2.5, 0.85, 0.3), 0, 0.85), (slime(r, 0.34, 420, 220, 18) * bell(0.34, 0.5), 0, 0.65))
    return lay((flesh(r, 0.18, 0.95), 0, 0.85), (s1, 0.0, 1.0), (inhale(r, 0.16, 220, 1050), 0.34, 0.55), (g1, 0.39, 0.7),
               (s2, 0.56, 0.95), (inhale(r, 0.18, 190, 920), 0.96, 0.5), (s3, 1.12, 0.92), (g2, 1.24, 0.65),
               (sand(r, 0.55, 1200, 4200, 14) * bell(0.55, 0.35, 1.2, 1.6), 1.08, 0.25))


def matriarch_spiral(r, v):
    # Escupitajos irregulares en espiral (sin ritmo uniforme)
    times = [0.0, 0.052, 0.138, 0.186, 0.305, 0.418, 0.545]
    puffs = []
    for i, t0 in enumerate(times):
        jit = t0 + (0.0 if i == 0 else r.uniform(-0.012, 0.022))
        p = lay((flesh(r, r.uniform(0.075, 0.11), 0.8), 0, 0.95), (burst(r, 0.10, r.uniform(1900, 2800), 420, 0.026), 0, 0.55),
                (wet_pop(r, 180 + i * 25, 480 + i * 40, 2.6), 0.008, 0.65))
        puffs.append((p, max(0.0, jit), r.uniform(0.72, 0.98) * (1.0 - i * 0.06)))
    return lay((dry_punch(r, 0.22, 100, 190), 0, 0.7), (slime(r, 0.65, 860, 280, 28) * decay(0.65, 0.24), 0, 0.45), *puffs)


def matriarch_pustules(r, v):
    d = 0.85
    skin = sweep_bp(pink(r, d, 0.4), curve(d, (0, 240), (1, 720)) * (1 + wander(r, d, 30, 0.2)), 6.0)
    return lay((flesh(r, 0.14, 1.0), 0, 0.8), (swell(skin, 0.86), 0, 0.8), (bubbles(r, d, 26, 130, 520, 0.7, 0.0), 0, 0.8), (swell(lp(pink(r, d, 0.9), 160), 0.9), 0, 0.7))


def matriarch_burst(r, v):
    return lay((flesh(r, 0.3, 1.0), 0, 1.0), (hit(r, 125, 40, 0.5, 2.5, 1400), 0, 0.9), (slime(r, 0.55, 1100, 190, 38) * decay(0.55, 0.16), 0.01, 0.7),
               (bubbles(r, 0.5, 14, 220, 900, 1.4), 0.05, 0.45), (sand(r, 0.6, 2200, 7000, 20) * decay(0.6, 0.18, 0.02), 0.03, 0.2))


def matriarch_lunge(r, v):
    return lay((growl(r, 0.6, 150, 80, 1.0, 1.2) * bell(0.6, 0.2, 0.7, 1.2), 0, 0.9), (whoosh(r, 0.55, 160, 900, 0.3, 1.1, 1.0, 0.5, 0.0), 0, 0.9), (slime(r, 0.5, 1200, 260, 45) * decay(0.5, 0.2), 0, 0.6), (thump(0.3, 120, 48, 0.1), 0, 0.8))


# --- Coloso de Escoria: roca, horno, plancha -----------------------------------------------

def furnace(r, dur, c0=1500, c1=240):
    x = sweep_bp(pink(r, dur, 0.7), curve(dur, (0, c0), (1, c1)) * (1 + wander(r, dur, 24, 0.4)), 0.9, "low")
    return x * (1 + wander(r, dur, 17, 0.5)) + crackle(r, dur, 60, 500, 5000, 0.004) * 0.35


def roar_colossus(r, v):
    # Se yergue la mole, muele, y a los 0,75 s abre la boca del horno
    d = 1.15
    return lay((hit(r, 105, 34, 0.6, 3, 1200), 0, 0.8), (pulse(rocks(r, 0.9, 60, 90, 460, 0.8), 13, 0.6), 0.04, 0.7), (growl(r, 0.9, 56, 48, 1.0, 2.2) * bell(0.9, 0.4), 0, 0.7), (rubble_growl(r, d, 74, 38, 1.8, 1.0), 0.72, 1.0),
               (furnace(r, d, 3600, 300) * bell(d, 0.12, 0.6, 1.4), 0.72, 0.9), (struck(r, 1.2, 94, PLATE, 0.4, 0.75), 0.72, 0.45))


def colossus_magma(r, v):
    return lay((rocks(r, 0.14, 5, 150, 420), 0, 0.7), (thump(0.32, 150, 52, 0.09, 0.025, 2.6), 0, 0.9), (furnace(r, 0.5, 3000, 300) * decay(0.5, 0.13, 0.004), 0, 1.0), (slime(r, 0.35, 420, 140, 30) * decay(0.35, 0.12), 0.03, 0.4))


def colossus_leap(r, v):
    # Arranca del suelo, queda el aire solo, y la mole vuelve creciendo
    return lay((rocks(r, 0.35, 16, 150, 800, 1.5), 0, 0.8), (thump(0.25, 120, 50, 0.07), 0, 0.5), (whoosh(r, 0.42, 130, 700, 0.16, 1.0, 0.8, 0.4, 0.0), 0, 0.8), (whoosh(r, 0.5, 90, 480, 0.9, 1.0, 1.2, 0.5, 0.0), 0.45, 1.0), (swell(furnace(r, 0.45, 500, 1600), 0.95), 0.5, 0.5))


def colossus_slam(r, v):
    return lay((hit(r, 120, 27, 1.1, 4.5, 2400), 0, 1.0), (thump(1.0, 62, 26, 0.4, 0.12, 2.2), 0.012, 0.9), (rocks(r, 1.1, 48, 110, 1100, 1.9), 0.015, 0.8), (struck(r, 0.7, 74, PLATE, 0.2, 0.72), 0, 0.35), (furnace(r, 0.9, 2600, 180) * decay(0.9, 0.25), 0.03, 0.45))


def colossus_cross(r, v):
    # Pisotón y grieta irregular que se abre a tirones desiguales
    times = [0.11, 0.19, 0.34, 0.46, 0.66]
    run = []
    for i, t0 in enumerate(times):
        jit = t0 + r.uniform(-0.015, 0.025)
        rd = r.uniform(0.09, 0.15)
        seg = lay((rocks(r, rd, r.integers(5, 10), 150 + 20 * i, 780 + 80 * i), 0, 1.0),
                  (crack(r, 0.03, r.uniform(2.0, 3.0)), 0, 0.5),
                  (dry_punch(r, 0.11, 95, 175), 0, 0.65))
        run.append((seg, max(0.06, jit), r.uniform(0.75, 1.0) * (1.0 - 0.05 * i)))
    return lay((crack(r, 0.04, 3), 0, 0.5), (thump(0.22, 140, 48, 0.06, 0.03, 2.6), 0, 0.9), (rocks(r, 0.14, 8, 150, 700), 0, 0.6), (furnace(r, 0.92, 500, 1650) * bell(0.92, 0.82, 1.6, 0.9), 0, 0.5), *run)


def colossus_erupt(r, v):
    # Tres bocanadas
    gush = lambda c, d: furnace(r, d, c, 300) * decay(d, d * 0.24, 0.006)
    return lay((crack(r, 0.05, 3), 0, 0.5), (thump(0.35, 112, 40, 0.1, 0.05, 2.4), 0, 0.7), (gush(4200, 0.3), 0, 0.85), (gush(5200, 0.35), 0.14, 0.9), (thump(0.3, 96, 38, 0.1), 0.14, 0.5), (gush(3600, 0.75), 0.31, 1.0), (rocks(r, 0.7, 20, 200, 1300, 1.1), 0.12, 0.6))


# --- Serafín Criogénico: hielo que canta, coro torcido --------------------------------------

def roar_seraph(r, v):
    d = 1.75
    # Deriva lenta de tono (2-6 Hz), vocal fry irregular en sub-octava y aire respirando (400-2500 Hz)
    v_src = np.zeros(n(d))
    for base_f, drift_r in ((294.0, 2.6), (440.0, 4.1), (587.0, 5.4)):
        f = curve(d, (0, base_f * 1.03), (0.45, base_f), (1, base_f * 0.93)) * (1 + wander(r, d, drift_r, 0.035))
        v_src += osc(f, kind="saw", phase=r.uniform(0, TAU)) * 0.35
    choir = (sweep_bp(v_src, curve(d, (0, 620), (0.5, 980), (1, 520)), 4.0) +
             sweep_bp(v_src, curve(d, (0, 1450), (0.55, 2100), (1, 1200)), 5.0) * 0.55) * bell(d, 0.24, 0.8, 1.3)
    # Vocal fry irregular en sub-octava (~72-88 Hz con pulsos desiguales)
    fry_src = osc(curve(d, (0, 86), (0.6, 74), (1, 66)) * (1 + wander(r, d, 5.2, 0.08)), kind="saw") + pink(r, d, 0.6) * 0.5
    fry = sweep_bp(fry_src, 340 * (1 + wander(r, d, 4.0, 0.25)), 2.5) * jitter_env(r, d, curve(d, (0, 19), (0.5, 13), (1, 9)), 0.85, 0.28) * bell(d, 0.32, 0.9, 1.2)
    # Capa de aire respirando (400-2500 Hz)
    breath = sweep_bp(pink(r, d, 0.35), curve(d, (0, 620), (0.35, 1900), (0.7, 1350), (1, 480)) * (1 + wander(r, d, 3.8, 0.22)), 1.5)
    breath = bp(breath, 400, 2500, 1) * (0.45 + 0.55 * bell(d, 0.42, 0.7, 1.1)) * bell(d, 0.35, 0.6, 1.2)
    return lay((crack(r, 0.05, 3.5), 0, 0.5), (shards(r, 0.55, 18, 950, 3400), 0, 0.6), (cut_nasal(choir, amt=0.4), 0, 0.9),
               (drive(fry, 1.6), 0.06, 0.85), (breath, 0.0, 0.8), (crack(r, 0.04, 3.5), 0.58, 0.4), (shards(r, 0.85, 14, 1300, 3900, 1.3), 0.58, 0.38))


def seraph_prism(r, v):
    return lay((click(r, 0.005, 1500, 8000), 0, 0.5), (struck(r, 0.7, 640, GLASS, 0.16, 0.6), 0, 0.8), (struck(r, 0.6, 905, GLASS, 0.12, 0.55), 0.06, 0.55), (whoosh(r, 0.45, 500, 2200, 0.25, 2.2, 0.4, 0.3, 0.2), 0, 0.6), (thump(0.25, 180, 80, 0.07), 0, 0.6),
               (voices(r, 0.7, (311, 466), "e", 0.4) * bell(0.7, 0.3), 0, 0.35))


def seraph_star(r, v):
    d = 1.0
    # Cristalización pura de hielo (sin parche sci-fi): escarcha que cruje, viento helado y vidrio frío
    frost = swell(crackle(r, d, 240, 1100, 7200, 0.0025), 0.86, 1.35)
    wind = swell(sweep_bp(pink(r, d, 0.3), curve(d, (0, 800), (1, 2400)) * (1 + wander(r, d, 5, 0.2)), 2.0), 0.85, 1.2)
    ice_ring = shards(r, d, 20, 1500, 4600, 0.65, 0.045)
    return lay((shards(r, 0.28, 9, 850, 2100), 0, 0.75), (dry_punch(r, 0.22, 120, 240), 0, 0.6), (frost, 0, 0.85), (wind, 0, 0.65), (swell(ice_ring, 0.88), 0, 0.7))


def seraph_blink(r, v):
    suck = reverse(whoosh(r, 0.13, 400, 3000, 0.12, 1.6, 0.3, 0.3, 0.5))
    return lay((shards(r, 0.14, 6, 1200, 3000), 0, 0.6), (thump(0.12, 200, 90, 0.035), 0, 0.5), (suck, 0, 0.8), (crack(r, 0.05, 4), 0.11, 0.7), (shards(r, 0.5, 20, 1300, 4600), 0.11, 0.55), (thump(0.4, 210, 55, 0.12, 0.04), 0.11, 0.8), (voices(r, 0.6, (466, 622), "a", 0.7) * decay(0.6, 0.2, 0.01), 0.1, 0.4))


def seraph_shatter(r, v):
    return lay((crack(r, 0.05, 5), 0, 0.7), (hit(r, 140, 44, 0.4, 3, 2600), 0, 0.8), (shards(r, 0.75, 38, 900, 4400, 2.0, 0.045), 0, 0.8), (struck(r, 0.4, 410, GLASS, 0.09, 0.6), 0, 0.5), (burst(r, 0.6, 5000, 700, 0.15, 0.2), 0.01, 0.35))


# --- Anguila Madre: agua, lomo, alto voltaje -------------------------------------------------

def water(r, dur, c0=2600, c1=350, tau=None):
    x = sweep_bp(pink(r, dur, 0.35), curve(dur, (0, c0), (1, c1)) * (1 + wander(r, dur, 30, 0.35)), 0.8, "low") * decay(dur, tau or dur * 0.3, 0.004)
    return x * (1 + wander(r, dur, 40, 0.45)) + wet_pops(r, dur, max(4, int(dur * 24)), 240, 1050, 2.5, 1.0) * 0.18


def roar_eel(r, v):
    # Ladridos eléctricos irregulares, formantes distintos por sílaba, inhalaciones y recorte nasal 2-4 kHz
    b1 = syllable(r, 0.27, 162, 108, ((480, 1.0), (1120, 0.6), (1750, 0.25)), 0.95, 0.92)
    b2 = syllable(r, 0.33, 198, 122, ((580, 1.0), (1280, 0.55), (1850, 0.2)), 1.0, 0.86)
    b3 = syllable(r, 0.82, 238, 118, ((640, 1.0), (1380, 0.55), (1720, 0.25)), 1.05, 0.9)
    return lay((zapp(r, 0.20, 62), 0, 0.72), (b1, 0.0, 0.88), (inhale(r, 0.14, 300, 1300), 0.25, 0.5),
               (zapp(r, 0.20, 70), 0.37, 0.62), (b2, 0.38, 0.92), (inhale(r, 0.15, 280, 1250), 0.68, 0.48),
               (b3, 0.81, 1.0), (arc(r, 0.85, 58, 300) * bell(0.85, 0.22, 0.6, 1.3), 0.81, 0.5),
               (water(r, 0.85, 3200, 320, 0.24), 0.95, 0.55))


def boss_dive(r, v):
    # Lomo que se hunde: salpicadura abierta, lecho grave y micro-estallidos aleatorios (Q <= 3.5) sin LFO
    bed = lp(pink(r, 0.85, 0.85), 280) * bell(0.85, 0.36, 0.8, 1.5)
    pops = wet_pops(r, 0.78, 24, 180, 920, 2.7, 0.85, 0.55)
    return lay((water(r, 0.42, 5800, 780, 0.10), 0, 0.95), (flesh(r, 0.1, 0.55), 0, 0.4),
               (dry_punch(r, 0.24, 90, 180), 0, 0.65), (bed, 0.10, 0.85), (pops, 0.16, 0.75))


def eel_emerge(r, v):
    return lay((crack(r, 0.05, 3), 0, 0.5), (thump(0.5, 130, 38, 0.14, 0.04, 2.4), 0, 0.6), (water(r, 0.9, 7000, 700, 0.24), 0, 1.0), (growl(r, 0.5, 230, 130, 0.9, 0.8) * bell(0.5, 0.15, 0.6), 0, 0.7), (water(r, 0.6, 4200, 900, 0.18), 0.36, 0.75), (bubbles(r, 0.6, 26, 400, 1400), 0.4, 0.3))


def eel_coil(r, v):
    d = 0.62
    return lay((flesh(r, 0.1, 0.9), 0, 0.6), (swell(slime(r, d, 260, 620, 18), 0.92), 0, 0.9), (swell(whoosh(r, d, 90, 330, 0.9, 1.4, 1.0, 0.5, 0.0), 0.9), 0, 0.7), (swell(arc(r, d, 62, 90), 0.95), 0, 0.25))


def eel_tail(r, v):
    return lay((whoosh(r, 0.42, 200, 1500, 0.16, 1.1, 1.0, 0.5, 0.1), 0, 0.9), (crack(r, 0.05, 5), 0.028, 0.8), (flesh(r, 0.2, 0.8), 0.028, 0.7), (thump(0.4, 135, 40, 0.13, 0.04, 2.4), 0.025, 0.9), (water(r, 0.5, 4200, 500, 0.13), 0.03, 0.5))


def eel_flood(r, v):
    d = 1.0
    # Agua electrificada sin senos limpios: ruido bandpass irregular (Q <= 3) en ráfagas desiguales + base de agua grave
    deep = lp(pink(r, d, 0.9), 250) * bell(d, 0.55, 0.7, 1.1)
    surge = sweep_bp(pink(r, d, 0.4), curve(d, (0, 280), (0.6, 620), (1, 920)) * (1 + wander(r, d, 16, 0.32)), 2.3)
    surge *= jitter_env(r, d, curve(d, (0, 6), (1, 16)), 0.78, 0.28)
    pops = wet_pops(r, d, 28, 220, 1050, 2.6, 0.75, 0.1)
    zap_bed = bp(arc(r, d, 68, 160), 400, 2600, 1) * jitter_env(r, d, 11, 0.7, 0.28) * bell(d, 0.7, 1.0, 1.2)
    return lay((water(r, 0.48, 2400, 380, 0.14), 0, 0.78), (deep, 0, 0.9), (swell(surge, 0.88, 1.1, 0.3), 0, 0.85), (pops, 0, 0.65), (zap_bed, 0.05, 0.45))


def eel_charge(r, v):
    d = 0.78
    # Pasabajos dinámico 5 kHz -> 800 Hz, saturación suave tanh y cuerpo 120-300 Hz, con carácter eléctrico distinto a burrow
    sparks = sweep_bp(crackle(r, d, 190, 1200, 5400, 0.0022) + arc(r, d, 118, 280) * 0.7, curve(d, (0, 5000), (1, 800)), 0.85, "low")
    sparks = drive(swell(sparks, 0.9, 1.3, 0.25), 1.2)
    body = drive(swell(bp(pink(r, d, 0.7), 130, 300, 2), 0.9, 1.1, 0.3), 1.15)
    hum = drive(swell(sweep_bp(arc(r, d, 145, 220), curve(d, (0, 420), (1, 1350)) * (1 + wander(r, d, 16, 0.14)), 2.8), 0.94, 1.4, 0.2), 1.15)
    return smooth_edge(lay((dry_punch(r, 0.12, 130, 260), 0, 0.48), (sparks, 0, 0.92), (body, 0, 0.78), (hum, 0, 0.95), warm=1.1), 0.004, 0.032)


def eel_zap(r, v):
    d = 0.45
    return lay((zapp(r, 0.32, 55), 0, 1.0), (arc(r, d, 110, 500) * decay(d, 0.13), 0.02, 0.5), (water(r, 0.4, 5200, 900, 0.09), 0.01, 0.4))


def eel_bolt(r, v):
    d = 0.9
    return lay((crack(r, 0.07, 7), 0, 1.0), (crack(r, 0.05, 6), 0.035, 0.6), (crack(r, 0.05, 6), 0.08, 0.45), (thump(0.8, 120, 30, 0.26, 0.05, 2.6), 0, 0.9), (arc(r, 0.5, 70, 600) * decay(0.5, 0.12), 0, 0.6), (burst(r, d, 3800, 140, 0.26, 0.7), 0.02, 0.6))


# --- Relojero de Hueso: latón, trinquete, campana rajada --------------------------------------

def ratchet(r, dur, rate0, rate1, base=900):
    out = np.zeros(n(dur) + n(0.05))
    t = 0.0
    while t < dur - 0.02:
        g = struck(r, 0.05, base * r.uniform(0.94, 1.06), PLATE, 0.010, 0.7)
        i = int(t * SR)
        g = g[:len(out) - i]
        out[i:i + len(g)] += g * r.uniform(0.7, 1.0)
        t += 1.0 / (rate0 * (rate1 / rate0) ** (t / dur))
    return out


def roar_bonewright(r, v):
    # Campanada rajada, mandíbula que castañetea y un resuello seco
    d = 1.6
    out = [(bones(r, 0.10, 3, 330, 900), 0.16 + 0.105 * i, 0.85 - 0.03 * i) for i in range(10)]
    return lay((struck(r, 1.8, 98, BELL, 0.65, 0.8), 0, 0.8), (crack(r, 0.05, 3), 0, 0.5), (struck(r, 0.3, 420, PLATE, 0.05), 0, 0.4), (growl(r, d, 92, 60, 1.2, 0.8) * bell(d, 0.45, 0.9, 1.2), 0, 0.4), (ratchet(r, 0.6, 40, 12, 620), 1.0, 0.3), *out)


def boss_tick(r, v):
    return lay((click(r, 0.003, 1200, 7000), 0, 0.5), (struck(r, 0.16, (430, 340)[v % 2], WOOD, 0.028, 0.6), 0, 1.0), (struck(r, 0.16, (1150, 890)[v % 2], PLATE, 0.022, 0.6), 0.004, 0.5), (thump(0.12, 150, 75, 0.035), 0, 0.5))


def boss_gear(r, v):
    # Engranaje sin barrido senoidal: pulso atenuado con jitter de pitch + fricción metálica / aire rasgado
    d = 0.36
    base = (210, 232, 194)[v % 3]
    f = base * (1 + wander(r, d, 34, 0.09))
    pulse_tr = np.maximum(0.0, np.sin(TAU * np.cumsum(f) / SR)) ** 4
    pulse_tr = (pulse_tr - np.mean(pulse_tr)) * decay(d, 0.09, 0.004)
    mech = sweep_bp(pulse_tr, 520 * (1 + wander(r, d, 28, 0.2)), 2.4) * 0.65
    scrape = sweep_bp(pink(r, d, 0.35), curve(d, (0, 1350), (1, 460)) * (1 + wander(r, d, 48, 0.28)), 2.0) * decay(d, 0.12, 0.005)
    teeth = grains(r, 0.24, 9, lambda q: bp(white(q, 0.022), 900, 3200, 1) * decay(0.022, 0.006, 0.001), 1.1, 0.8)
    return smooth_edge(lay((dry_punch(r, 0.13, 100, 185), 0, 0.8), (mech, 0, 0.72), (scrape, 0, 0.95), (teeth, 0.015, 0.65), warm=1.15), 0.004, 0.032)


def bonewright_hands(r, v):
    d = 0.96
    return lay((ratchet(r, d, 9, 30, 480), 0, 0.8), (struck(r, 0.5, 156, PLATE, 0.14, 0.7), 0, 0.7), (swell(sweep_bp(pink(r, d, 0.5), curve(d, (0, 300), (1, 760)), 7.0), 0.9), 0, 0.6), (thump(0.3, 110, 50, 0.1), 0, 0.7))


def bonewright_snap(r, v):
    # Las agujas saltan: muelle de reloj y filo de latón
    d = 0.7
    spring = osc(curve(d, (0, 310), (0.3, 190), (1, 150)) * (1 + 0.05 * np.sin(TAU * 27 * tt(d)))) * decay(d, 0.16)
    return lay((crack(r, 0.04, 4), 0, 0.6), (struck(r, 0.6, 288, STEEL, 0.14, 0.6), 0, 0.7), (drive(spring, 3), 0, 0.5), (thump(0.45, 125, 40, 0.14, 0.04, 2.3), 0, 0.9), (whoosh(r, 0.5, 220, 1100, 0.2, 1.4, 0.7, 0.4, 0.3), 0.01, 0.6))


def bonewright_raise(r, v):
    d = 0.95
    return lay((rocks(r, 0.2, 7, 140, 420), 0, 0.7), (bones(r, d, 36, 380, 1300, 0.7), 0, 0.9), (swell(growl(r, d, 58, 74, 0.8, 1.1), 0.8), 0, 0.5), (sand(r, d, 500, 2600, 22) * bell(d, 0.6), 0, 0.35))


def bonewright_shards(r, v):
    # Astillas de hueso seco: chasquido quebradizo y entrechocar hueco (sin vidrio ni splat)
    snap = bp(white(r, 0.045), 900, 4200, 1) * decay(0.045, 0.011, 0.002)
    clatter = bones(r, 0.48, 22, 460, 1650, 1.75)
    hollow = grains(r, 0.36, 9, lambda q: bp(pink(q, 0.04, 0.4), 500, 1300, 2) * decay(0.04, 0.010, 0.0015), 1.4, 1.0)
    return smooth_edge(lay((snap, 0, 0.7), (dry_punch(r, 0.14, 115, 210), 0, 0.75), (clatter, 0, 1.0), (hollow, 0.015, 0.65)), 0.003, 0.032)


def bonewright_toll(r, v):
    # Campana rajada: la quinta no cuadra y zumba el borde
    d = 1.5
    b = modes(r, d, [73, 146, 176, 222, 293, 371, 446, 611], [0.7, 0.5, 0.42, 0.35, 0.3, 0.2, 0.15, 0.1], None, 0.012)
    return lay((struck(r, 0.12, 380, WOOD, 0.02), 0, 0.6), (crack(r, 0.04, 2.5), 0, 0.35), (b, 0, 1.0), (thump(0.8, 82, 36, 0.3, 0.05), 0, 0.8), (hp(drive(b * 3, 6), 900) * decay(d, 0.16), 0, 0.22))


# --- Arconte Crono-Viscoso: vacío, cinta que se frena, tecnología enferma ------------------------

def tape(r, dur, f0, f1, notes=(1.0, 1.498, 2.03)):
    """Cinta que se arrastra: acorde hueco con lloro."""
    f = curve(dur, (0, f0), (1, f1)) * (1 + 0.05 * np.sin(TAU * 6.5 * tt(dur)) + wander(r, dur, 9, 0.05))
    src = sum(osc(f * k, kind="saw") for k in notes) * 0.4 + pink(r, dur, 0.5) * 0.4
    return sweep_bp(src, curve(dur, (0, 900), (1, 320)) * (1 + wander(r, dur, 7, 0.25)), 2.2)


def roar_archon(r, v):
    d = 1.8
    x = voices(r, d, (92.5, 98, 138.6), "o", 0.25)
    stop = np.interp(np.cumsum(curve(d, (0, 1.25), (0.45, 1.0), (1, 0.42))), np.arange(len(x)), x)
    return lay((crack(r, 0.05, 3), 0, 0.4), (thump(1.0, 105, 27, 0.4, 0.1), 0, 0.9), (stop * bell(d, 0.2, 0.6, 1.2), 0, 1.0), (tape(r, d, 130, 46) * bell(d, 0.3, 0.8), 0, 0.6), (arc(r, 1.2, 43, 60) * bell(1.2, 0.3), 0.3, 0.25))


def archon_void(r, v):
    d = 0.75
    return lay((click(r, 0.006, 500, 3500), 0, 0.5), (thump(0.5, 190, 38, 0.16, 0.06, 2.6), 0, 1.0), (tape(r, d, 210, 72) * decay(d, 0.22), 0, 0.8), (whoosh(r, 0.5, 130, 700, 0.2, 1.8, 0.8, 0.5, 0.0), 0, 0.6), (voices(r, 0.6, (98, 146.8), "u", 0.6) * decay(0.6, 0.2, 0.02), 0.02, 0.45))


def archon_rings(r, v):
    d = 0.88
    # Cinta magnética oscura que late irregularmente (separado del hielo cristalino de Serafín)
    warp = tape(r, d, 72, 136, (1.0, 1.414, 1.88)) * jitter_env(r, d, curve(d, (0, 5), (1, 14)), 0.85, 0.25)
    mag = lp(pink(r, d, 0.85), 290) * jitter_env(r, d, curve(d, (0, 5), (1, 14)), 0.7, 0.25)
    hiss = bp(pink(r, d, 0.35), 420, 1800, 1) * (0.4 + 0.6 * wander(r, d, 9, 0.5))
    return smooth_edge(lay((dry_punch(r, 0.18, 90, 170), 0, 0.65), (swell(warp, 0.9, 1.1, 0.35), 0, 0.95), (swell(mag, 0.9), 0, 0.8), (swell(hiss, 0.85), 0, 0.45)), 0.005, 0.035)


def archon_zap(r, v):
    d = 0.55
    # Rebobinado que revienta: la cinta sube chillando y se corta en seco
    up = tape(r, 0.16, 90, 520) * bell(0.16, 0.9, 0.5, 0.6)
    return lay((crack(r, 0.04, 5), 0, 0.7), (up, 0, 1.0), (thump(0.3, 170, 46, 0.09, 0.04, 2.8), 0, 0.6), (crack(r, 0.05, 6), 0.155, 0.8), (pulse(tape(r, 0.4, 300, 70), curve(0.4, (0, 34), (1, 11)), 1.0) * decay(0.4, 0.13), 0.16, 0.9), (arc(r, d, 36, 220) * decay(d, 0.16), 0.02, 0.35))


def archon_pulse(r, v):
    d = 1.5
    waves = [(thump(0.45, 120 - 14 * i, 32, 0.16, 0.07, 2.4), 0.36 * i, 1.0 - 0.2 * i) for i in range(3)]
    return lay((crack(r, 0.05, 3), 0, 0.5), (tape(r, d, 260, 48) * decay(d, 0.5), 0, 0.7), (voices(r, d, (92.5, 130.8, 138.6), "a", 0.3) * bell(d, 0.12, 0.7, 1.4), 0, 0.6), (burst(r, 0.9, 3000, 130, 0.25, 0.7), 0, 0.6), *waves)


# --- Escorpión de Vidrio: arena que corre, vidrio que canta, luz que quema ------------------------

def roar_scorpion(r, v):
    d = 1.62
    # Estridulación orgánica: jitter ±25% en pulsos, modulador suave y formantes que se abren al bramido
    env = jitter_env(r, d, curve(d, (0, 8), (0.55, 25), (1, 10)), 0.8, 0.25)
    f1 = curve(d, (0, 420), (0.48, 920), (0.8, 1180), (1, 560)) * (1 + wander(r, d, 9, 0.14))
    f2 = curve(d, (0, 1050), (0.52, 2150), (0.82, 2400), (1, 1250)) * (1 + wander(r, d, 11, 0.14))
    rub = (sweep_bp(pink(r, d, 0.25), f1, 3.8) * 1.4 + sweep_bp(white(r, d), f2, 4.2) * 0.8) * env * bell(d, 0.46, 0.5, 1.25)
    throat = cut_nasal(growl(r, d, 84, 56, 0.95, 0.95) * (0.4 + 0.6 * env) * bell(d, 0.48, 0.65, 1.3))
    return lay((shards(r, 0.38, 12, 750, 2200), 0, 0.62), (rub, 0, 1.0), (throat, 0, 0.72), (sand(r, d, 650, 3600, 14) * bell(d, 0.5), 0, 0.48), (dry_punch(r, 0.24, 95, 180), 0, 0.55))


def boss_burrow(r, v):
    d = 1.1
    # Pasabajos dinámico 5 kHz -> 800 Hz, saturación suave tanh y cuerpo 120-300 Hz
    earth = sweep_bp(sand(r, d, 350, 4800, 24) + rocks(r, d, 18, 140, 620, 1.1) * 0.6, curve(d, (0, 5000), (1, 800)), 0.85, "low")
    earth = drive(earth * bell(d, 0.32, 0.7, 1.1), 1.2)
    body = drive(bp(pink(r, d, 0.85), 120, 300, 2) * jitter_env(r, d, curve(d, (0, 9), (1, 18)), 0.55, 0.25) * bell(d, 0.35, 0.7, 1.1), 1.15)
    return smooth_edge(lay((rocks(r, 0.26, 7, 120, 380), 0, 0.55), (dry_punch(r, 0.22, 110, 220), 0, 0.65), (earth, 0, 0.95), (body, 0, 0.92), warm=1.1), 0.005, 0.035)


def scorpion_emerge(r, v):
    return lay((hit(r, 122, 31, 0.8, 4, 2200), 0, 1.0), (sand(r, 1.0, 600, 5200, 26) * decay(1.0, 0.28, 0.004), 0, 0.8), (shards(r, 0.7, 22, 650, 2600, 1.5, 0.05), 0.02, 0.5), (rocks(r, 0.5, 12, 150, 600), 0.03, 0.4))


def boss_glass(r, v):
    # Una octava más grave, ruido + pulso estrecho con 2 formantes vítreos (700/1900 Hz), jitter y ataque suave 15 ms
    d = 0.38
    base = 345.0 * (1.0, 1.11, 0.89)[v % 3]
    f = base * (1 + wander(r, d, 26, 0.06))
    ph = TAU * np.cumsum(f) / SR + r.uniform(0, TAU)
    narrow = np.maximum(0.0, np.sin(ph)) ** 7
    narrow = narrow - np.mean(narrow)
    src = narrow * 0.75 + bp(pink(r, d, 0.35), 350, 4200, 1) * 0.65
    f1 = sweep_bp(src, 700.0 * (1 + wander(r, d, 18, 0.08)), 3.8)
    f2 = sweep_bp(src, 1900.0 * (1 + wander(r, d, 22, 0.08)), 4.2) * 0.72
    glass_body = (f1 + f2) * decay(d, 0.13, 0.015)
    tinkle = shards(r, 0.34, 8, 950, 2800, 1.8, 0.03) * np.minimum(1.0, tt(0.34) / 0.015)
    return smooth_edge(lay((glass_body, 0, 1.0), (tinkle, 0.005, 0.48), (body_band(r, 0.22, 150, 300, 0.07), 0, 0.55), warm=1.12), 0.015, 0.035)


def scorpion_shards(r, v):
    # Dardos de vidrio lanzados al aire: silbido cortante + esquirlas finas en ráfaga desigual
    times = [0.0, 0.056 + r.uniform(-0.008, 0.012), 0.132 + r.uniform(-0.01, 0.015)]
    vol = []
    for i, t0 in enumerate(times):
        dart = lay((whoosh(r, 0.14, 700, 3200, 0.18, 1.7, 0.2, 0.35, 0.45), 0, 0.95),
                   (struck(r, 0.16, (880, 1180, 1420)[i] * r.uniform(0.95, 1.05), GLASS, 0.032, 0.55), 0.004, 0.8),
                   (bp(white(r, 0.03), 2400, 7500, 1) * decay(0.03, 0.007, 0.002), 0, 0.4))
        vol.append((dart, max(0.0, t0), 0.92 - 0.10 * i))
    return smooth_edge(lay((body_band(r, 0.16, 160, 300, 0.05), 0, 0.42), *vol), 0.003, 0.032)


def scorpion_lance(r, v):
    d = 0.82
    # Vidrio bajo tensión sin trino mecánico: jitter ±25%, modulador suave y formantes que se abren
    env = jitter_env(r, d, curve(d, (0, 10), (1, 28)), 0.76, 0.25)
    f1 = curve(d, (0, 390), (0.55, 580), (1, 860)) * (1 + wander(r, d, 18, 0.07))
    f2 = curve(d, (0, 1050), (0.55, 1650), (1, 2350)) * (1 + wander(r, d, 22, 0.07))
    ring = (sweep_bp(pink(r, d, 0.25), f1, 5.5) + 0.68 * sweep_bp(white(r, d), f2, 6.0)) * env
    return smooth_edge(lay((struck(r, 0.26, 480, GLASS, 0.045, 0.55), 0, 0.5), (swell(ring, 0.92, 1.2, 0.35), 0, 1.0),
                           (swell(bp(pink(r, d, 0.8), 130, 320, 2), 0.9), 0, 0.65), (swell(crackle(r, d, 75, 900, 5200, 0.003), 0.94), 0, 0.45),
                           (shards(r, 0.48, 6, 950, 2500, 0.7), 0.24, 0.32), warm=1.15), 0.005, 0.035)


def scorpion_beam(r, v):
    d = 0.8
    sizz = sweep_bp(pink(r, d, 0.2), curve(d, (0, 4200), (1, 900)) * (1 + wander(r, d, 60, 0.3)), 1.6) * bell(d, 0.03, 0.5, 1.6) * (1 + wander(r, d, 70, 0.7))
    molten = sweep_bp(pink(r, d, 0.4), curve(d, (0, 900), (1, 300)) * (1 + wander(r, d, 40, 0.3)), 3.5) * decay(d, 0.2)
    return lay((crack(r, 0.05, 5), 0, 0.8), (sizz, 0, 1.0), (molten, 0, 0.8), (struck(r, 0.35, 610, GLASS, 0.05, 0.6), 0, 0.4), (thump(0.3, 180, 60, 0.07, 0.03, 2.8), 0, 0.6), (crackle(r, 0.7, 150, 1500, 6500) * decay(0.7, 0.3, 0.02), 0.04, 0.5))


def scorpion_mirrors(r, v):
    d = 0.95
    # Láminas que brotan en momentos, tamaños y tonos desiguales (sin rebotes uniformes)
    specs = [(0.05, 0.14, 340, 0.72), (0.21, 0.22, 490, 0.88), (0.36, 0.16, 410, 0.78), (0.62, 0.24, 560, 0.96)]
    grow = []
    for at, rise, f0, gain in specs:
        jit = max(0.0, at + r.uniform(-0.02, 0.03))
        f = f0 * r.uniform(0.92, 1.09)
        pane = lay((sand(r, rise + 0.08, 650, 3400, r.uniform(35, 60)) * bell(rise + 0.08, 0.65), 0, 0.75),
                   (crack(r, 0.028, r.uniform(2.2, 3.2)), rise * 0.7, 0.55),
                   (struck(r, r.uniform(0.22, 0.34), f, GLASS, r.uniform(0.038, 0.06), 0.6, 0.05), rise * 0.7, 0.82),
                   (dry_punch(r, 0.13, 100, 190), rise * 0.7, 0.62),
                   (shards(r, 0.22, r.integers(3, 7), 1100, 3000), rise * 0.75, 0.42))
        grow.append((pane, jit, gain))
    return lay((rocks(r, 0.2, 6, 160, 500), 0, 0.55), (dry_punch(r, 0.24, 90, 175), 0, 0.6), (swell(crackle(r, d, 140, 1100, 6200, 0.003), 0.9), 0, 0.35), *grow)


# --- Reina de Ámbar: enjambre, cera, miel ---------------------------------------------------------

def roar_queen(r, v):
    d = 1.75
    # Enjambre creciendo + canto irregular de reina con formantes distintos, inhalaciones y recorte nasal 2-4 kHz
    p1 = syllable(r, 0.19, 218, 186, ((540, 1.0), (1180, 0.6), (1780, 0.2)), 0.65, 0.82)
    p2 = syllable(r, 0.25, 246, 202, ((640, 1.0), (1320, 0.55), (1860, 0.2)), 0.72, 0.78)
    p3 = syllable(r, 0.78, 268, 174, ((590, 1.0), (1240, 0.58), (1720, 0.22)), 0.75, 0.84)
    return lay((bones(r, 0.18, 5, 700, 1500), 0, 0.45), (wings(r, d, 88, 150, 6, 510) * bell(d, 0.58, 0.6, 1.0), 0, 0.95),
               (p1, 0.02, 0.78), (inhale(r, 0.13, 380, 1450), 0.20, 0.48),
               (p2, 0.34, 0.85), (inhale(r, 0.15, 340, 1380), 0.57, 0.45),
               (p3, 0.73, 0.98), (wings(r, d, 48, 60, 2, 250) * bell(d, 0.55), 0, 0.5))


def boss_buzz(r, v):
    d = 0.8
    return lay((wings(r, d, 118, 168, 6, 560) * bell(d, 0.35, 0.45, 1.3), 0, 1.0), (wings(r, d, 62, 78, 2, 260) * bell(d, 0.4, 0.5, 1.2), 0, 0.6), (click(r, 0.006, 700, 3500), 0, 0.3))


def queen_pour(r, v):
    d = 0.9
    glug = [(bubble(r, 95, 190), 0.08 + 0.14 * i + r.uniform(0, 0.04), 0.7) for i in range(5)]
    return lay((flesh(r, 0.15, 0.9), 0, 0.8), (slime(r, d, 330, 150, 9) * bell(d, 0.4, 0.6, 1.0), 0, 0.9), (whoosh(r, 0.6, 120, 380, 0.5, 1.2, 0.9, 0.2, 0.0), 0, 0.5), *glug)


def boss_honey(r, v):
    # Plasta espesa: cae, se aplasta y tira
    glop = [(lay((bubble(r, 110 + 25 * i, 190 + 30 * i), 0, 1), (flesh(r, 0.1, 1.0), 0, 0.7)), 0.17 + 0.15 * i, 0.8 - 0.15 * i) for i in range(3)]
    return lay((flesh(r, 0.14, 1.0), 0, 1.0), (thump(0.25, 125, 52, 0.07, 0.05), 0, 0.8), (slime(r, 0.65, 480, 130, 10) * decay(0.65, 0.22), 0.03, 0.8), *glop)


def queen_comb(r, v):
    d = 0.98
    # Celdas selladas que se tensan: tictac de cera cada vez más junto, sobre zumbido
    wax = grains(r, d, 30, lambda q: struck(q, 0.06, q.uniform(260, 620), WOOD, 0.012, 0.5, 0.1), 0.6, 0.0)
    return lay((struck(r, 0.15, 210, WOOD, 0.03), 0, 0.7), (swell(wax, 0.95), 0, 0.9), (swell(wings(r, d, 70, 128, 3, 380), 0.92), 0, 0.7), (thump(0.25, 120, 60, 0.08), 0, 0.5))


def queen_cells(r, v):
    # Las celdas saltan en hilera: hueco, hueco, hueco
    pops = [(lay((struck(r, 0.11, 330 * 0.89 ** i, WOOD, 0.02, 0.5), 0, 1), (flesh(r, 0.09, 0.7), 0, 0.8), (thump(0.1, 150, 70, 0.03), 0, 0.6)), 0.055 * i + r.uniform(0, 0.01), 1.0 - 0.07 * i) for i in range(7)]
    return lay((crack(r, 0.03, 2.4), 0, 0.4), (thump(0.35, 118, 44, 0.09), 0, 0.6), (slime(r, 0.6, 560, 170, 14) * bell(0.6, 0.4), 0.1, 0.5), *pops)


def queen_sting(r, v):
    d = 0.22
    dart = whoosh(r, d, 900, 3800, 0.16, 2.0, 0.15, 0.25, 0.4)
    return smooth_edge(lay((struck(r, 0.07, 860, WOOD, 0.010, 0.6), 0, 0.65), (dart, 0, 1.0),
                           (wings(r, d, 310, 190, 1, 1350) * decay(d, 0.055, 0.003), 0, 0.75),
                           (body_band(r, 0.13, 175, 300, 0.045), 0, 0.58)), 0.003, 0.030)


def queen_flight(r, v):
    d = 0.8
    # Embala: el batir se dispara y el cuerpo desaparece
    w = wings(r, d, 52, 230, 3, 420) * (0.18 + 0.82 * np.linspace(0, 1, n(d)) ** 2.0)
    return lay((struck(r, 0.08, 520, WOOD, 0.014), 0, 0.5), (tilt(w, 6), 0, 1.0), (swell(whoosh(r, d, 200, 1500, 0.93, 1.6, 0.2, 0.3, 0.0), 0.95), 0, 0.5))


def queen_swoop(r, v):
    return lay((wings(r, 0.6, 250, 88, 5, 700) * decay(0.6, 0.2, 0.004), 0, 1.0), (whoosh(r, 0.42, 180, 1100, 0.14, 1.0, 0.9, 0.3, 0.0), 0, 0.7), (thump(0.3, 145, 48, 0.08, 0.04, 2.2), 0, 0.7), (crack(r, 0.04, 2.5), 0, 0.3))


# --- Bibliotecario sin Fondo: papel, madera vieja, tinta ------------------------------------------

def roar_librarian(r, v):
    # Portazo, un silencio lleno de susurros, y el libro que se cierra
    d = 1.15
    hiss = sweep_bp(white(r, d), 1800 * (1 + wander(r, d, 13, 0.4)), 3.0) * np.clip(wander(r, d, 12, 1.5), 0, 1) * bell(d, 0.8, 0.9, 0.7)
    slam = lambda f: lay((thump(0.5, f, 36, 0.12, 0.05, 2.4), 0, 0.9), (struck(r, 0.35, f, WOOD, 0.06, 0.65), 0, 1), (paper(r, 0.4, 24) * decay(0.4, 0.1), 0.01, 0.5))
    return lay((slam(120), 0, 0.85), (voices(r, d, (73.4, 77.8, 110), "u", 1.4) * bell(d, 0.8, 0.9, 0.7), 0.1, 0.9), (hiss, 0.12, 0.55), (paper(r, 0.8, 15) * bell(0.8, 0.7), 0.35, 0.45), (slam(98), 1.12, 1.0))


def boss_shelf(r, v):
    books = grains(r, 0.6, 9, lambda q: struck(q, 0.10, q.uniform(110, 260), WOOD, 0.018, 0.5, 0.1) + burst(q, 0.10, 1300, 300, 0.02), 1.3, 0.8)
    return lay((crack(r, 0.04, 2.4), 0, 0.4), (thump(0.6, 108, 34, 0.18, 0.04, 2.4), 0, 1.0), (struck(r, 0.5, 98, WOOD, 0.09, 0.62), 0, 0.8), (books, 0.05, 0.6), (paper(r, 0.4, 26) * decay(0.4, 0.13), 0.05, 0.25))


def librarian_shelves(r, v):
    # Madera arrastrada: agarra y suelta
    d = 0.95
    stick = pulse(sweep_bp(pink(r, d, 0.5), 340 * (1 + wander(r, d, 14, 0.3)), 5.0), curve(d, (0, 22), (1, 48)), 0.9)
    creak = sweep_bp(osc(curve(d, (0, 74), (0.5, 92), (1, 120)) * (1 + wander(r, d, 18, 0.12)), kind="saw"), curve(d, (0, 480), (1, 900)), 5.0)
    return lay((struck(r, 0.2, 140, WOOD, 0.04), 0, 0.7), (swell(stick, 0.88, 0.8, 0.5), 0, 0.9), (swell(creak, 0.8), 0, 0.5), (swell(lp(pink(r, d, 0.9), 140), 0.9), 0, 0.7))


def boss_pages(r, v):
    # El libro escupe: las hojas se aprietan y suben hasta ser un solo aleteo
    flaps, t = [], 0.0
    for i in range(12):
        flaps.append((flap(r, 0.06, 1000 * 1.09 ** i * r.uniform(0.9, 1.1)), t, 0.55 + 0.04 * i))
        t += 0.085 * 0.86 ** i
    return lay((struck(r, 0.12, 150, WOOD, 0.03), 0, 0.6), (thump(0.12, 140, 70, 0.035), 0, 0.5), (whoosh(r, 0.75, 260, 1900, 0.6, 1.0, 0.4, 0.8, 0.0), 0, 0.7), (paper(r, 0.45, 44) * bell(0.45, 0.35), 0.38, 0.8), *flaps)


def librarian_leaf(r, v):
    # Pliega y suelta: suavizado con rampa 3 ms, release 32 ms y cuerpo 150-300 Hz
    return smooth_edge(lay((flap(r, 0.06, 980), 0, 0.78), (body_band(r, 0.18, 150, 290, 0.06), 0, 0.68),
                           (flap(r, 0.10, 1650), 0.082, 0.95), (whoosh(r, 0.34, 340, 1450, 0.2, 1.6, 0.45, 0.75, 0.0), 0.078, 0.82)), 0.003, 0.034)


def nib(r, dur, f0, f1):
    """Plumín que rasga: roce estrecho con vibración."""
    x = sweep_bp(white(r, dur), curve(dur, (0, f0), (1, f1)) * (1 + wander(r, dur, 55, 0.18)), 3.5)
    return x * np.clip(0.6 + wander(r, dur, 85, 0.7), 0, 1.4)


def librarian_redact(r, v):
    # Un trazo largo, y las líneas que aprietan hasta el tachón
    d = 1.1
    return lay((flap(r, 0.07, 900), 0, 0.5), (nib(r, 0.32, 900, 2200) * bell(0.32, 0.25, 0.6), 0, 0.9), (nib(r, 0.28, 1100, 2500) * bell(0.28, 0.25, 0.7), 0.36, 0.65), (nib(r, 0.26, 1300, 2800) * bell(0.26, 0.3, 0.7), 0.68, 0.7), (swell(slime(r, d, 170, 330, 9), 0.92), 0, 0.6), (thump(0.25, 100, 52, 0.09), 0, 0.6))


def librarian_archive(r, v):
    # Cuatro muebles: cuatro golpes de cerrojo que rodean
    locks = [(lay((struck(r, 0.22, 128 * k, WOOD, 0.045, 0.6), 0, 1), (struck(r, 0.2, 390 * k, PLATE, 0.03, 0.6), 0.012, 0.5), (thump(0.2, 115, 46, 0.06), 0, 0.8)), 0.2 * i, 0.7 + 0.09 * i) for i, k in enumerate((1.0, 0.94, 0.88, 0.8))]
    return lay((lp(pink(r, 1.0, 0.8), 240) * bell(1.0, 0.7), 0, 0.5), (voices(r, 1.1, (69.3, 73.4), "u", 0.8) * bell(1.1, 0.6), 0, 0.45), *locks)


def librarian_cross(r, v):
    d = 1.0
    drip = [(bubble(r, 130, 330), 0.12 * i, 0.5 + 0.04 * i) for i in range(8)]
    return lay((nib(r, 0.2, 700, 1700) * bell(0.2, 0.2, 0.5), 0, 0.7), (nib(r, 0.2, 1700, 700) * bell(0.2, 0.2, 0.5), 0.19, 0.6), (swell(slime(r, d, 150, 420, 14), 0.93), 0, 0.9), (swell(voices(r, d, (110, 116.5), "o", 0.9), 0.9), 0, 0.4), *drip)


def boss_ink(r, v):
    # Tachón: la pluma cruza, el tintero revienta y salpica en micro-estallidos aleatorios (Q <= 3.5) sobre lecho grave
    bed = lp(pink(r, 0.55, 0.85), 250) * decay(0.55, 0.2, 0.008)
    pops = wet_pops(r, 0.52, 18, 280, 1350, 2.8, 1.0, 0.65)
    return lay((flap(r, 0.08, 1100), 0, 0.75), (nib(r, 0.2, 600, 2500) * bell(0.2, 0.25, 0.4), 0, 0.95),
               (dry_punch(r, 0.16, 95, 180), 0, 0.55), (flesh(r, 0.16, 0.95), 0.12, 0.88),
               (bed, 0.12, 0.75), (pops, 0.15, 0.78))


# --- Comunes de jefe --------------------------------------------------------------------------

def boss_roar(r, v):
    d = 1.6
    return lay((flesh(r, 0.12, 0.6), 0, 0.5), (thump(0.5, 105, 40, 0.16, 0.06), 0, 0.6), (rubble_growl(r, d, 96, 50, 1.4, 0.8), 0, 1.0), (growl(r, d, 145, 74, 0.9, 1.0) * bell(d, 0.22, 0.7, 1.4) * (1 + 0.35 * np.sin(TAU * 23 * tt(d))), 0.02, 0.8), (burst(r, 1.0, 3200, 320, 0.4, 0.4), 0, 0.5))


def boss_die(r, v):
    # Estalla, se tambalea ahogándose, y se desploma entero
    fall = growl(r, 1.0, 150, 40, 1.1, 1.2) * bell(1.0, 0.14, 0.6, 1.2) * (1 + 0.6 * np.sin(TAU * 9 * tt(1.0)))
    return lay((crack(r, 0.06, 5), 0, 0.8), (thump(0.4, 130, 40, 0.1), 0, 0.6), (burst(r, 0.5, 5200, 500, 0.12, 0.3), 0, 0.5), (fall, 0, 0.8), (hit(r, 95, 27, 1.1, 4, 2600), 0.72, 1.0), (rocks(r, 1.3, 46, 90, 900, 1.6), 0.73, 0.75), (struck(r, 1.4, 110, BELL, 0.5, 0.75), 0.72, 0.45), (burst(r, 1.4, 4600, 160, 0.4, 0.5), 0.72, 0.6),
               (voices(r, 1.5, (73.4, 110, 146.8), "o", 0.4) * bell(1.5, 0.35), 0.72, 0.4))


# --- Enemigos -----------------------------------------------------------------------------------

def crawler_atk(r, v):
    # Mandíbula blanda: suavizado (3 ms arranque, 32 ms cola) + cuerpo 150-300 Hz, más húmeda y ágil
    jaw = lambda f: lay((struck(r, 0.06, f, WOOD, 0.011, 0.6), 0, 0.75), (flesh(r, 0.10, 1.0), 0, 0.95), (slime(r, 0.14, 1350, 420, 48) * decay(0.14, 0.048, 0.003), 0, 0.9))
    return smooth_edge(lay((jaw(390 + 35 * v), 0, 0.85), (jaw(290 + 25 * v), 0.095, 1.0), (body_band(r, 0.22, 160, 300, 0.07), 0, 0.62),
                           (wet_pops(r, 0.26, 7, 500, 1900, 2.6, 1.1), 0.02, 0.5)), 0.003, 0.034)


def acolyte_atk(r, v):
    return smooth_edge(lay((body_band(r, 0.30, 150, 270, 0.11), 0, 0.75), (tape(r, 0.44, 185, 76) * decay(0.44, 0.15, 0.006), 0, 0.78),
                           (voices(r, 0.46, (108.0, 116.5), "u", 0.7) * decay(0.46, 0.16, 0.005), 0, 0.92),
                           (whoosh(r, 0.40, 140, 640, 0.22, 2.0, 0.65, 0.45, 0.0), 0, 0.65)), 0.003, 0.036)


def drone_atk(r, v):
    # Relé metálico, bobina aguda y escupitajo eléctrico suavizado + cuerpo 150-300 Hz
    d = 0.32
    return smooth_edge(lay((struck(r, 0.14, 540 + 35 * v, PLATE, 0.03, 0.7), 0, 0.82), (bp(white(r, 0.038), 1800, 7200, 1) * decay(0.038, 0.011, 0.003), 0.003, 0.7),
                           (arc(r, d, 138 + 12 * v, 320) * decay(d, 0.085, 0.004), 0.004, 0.75), (body_band(r, 0.20, 165, 300, 0.06), 0, 0.68)), 0.003, 0.034)


def leech_atk(r, v):
    return smooth_edge(lay((flesh(r, 0.15, 0.95), 0, 0.85), (zapp(r, 0.26, 66), 0.004, 0.75),
                           (body_band(r, 0.28, 150, 290, 0.09), 0, 0.88), (water(r, 0.34, 2400, 480, 0.08), 0, 0.52)), 0.003, 0.034)


def leech_leap(r, v):
    # Salto limpio del agua: barrido ascendente y salpicadura ligera (sin splat de muerte)
    d = 0.42
    lift = sweep_bp(pink(r, d, 0.35), curve(d, (0, 220), (0.65, 1650), (1, 900)) * (1 + wander(r, d, 22, 0.2)), 1.6) * bell(d, 0.42, 0.7, 1.3)
    spray = wet_pops(r, 0.36, 12, 500, 2200, 2.4, 1.3, 0.8)
    return smooth_edge(lay((lift, 0, 1.0), (whoosh(r, 0.38, 190, 980, 0.35, 1.3, 0.5, 0.4, 0.0), 0, 0.75),
                           (spray, 0.02, 0.62), (bp(arc(r, 0.28, 84, 70), 900, 3600, 1) * bell(0.28, 0.55), 0.06, 0.22)), 0.004, 0.035)


def sentinel_atk(r, v):
    return lay((crack(r, 0.04, 3), 0, 0.45), (thump(0.42, 135, 40, 0.12, 0.035, 2.6), 0, 1.0), (struck(r, 0.3, 175, PLATE, 0.06, 0.7), 0, 0.55), (bones(r, 0.35, 10, 420, 1100, 1.8), 0.01, 0.6), (rocks(r, 0.35, 9, 160, 600), 0.02, 0.5))


def scarab_atk(r, v):
    # Bola que arranca: vidrio que rueda, vuelta a vuelta
    d = 0.6
    roll = pulse(sweep_bp(white(r, d), 850, 1.4), curve(d, (0, 17), (1, 27)), 0.85) * decay(d, 0.3)
    return lay((struck(r, 0.2, 520, GLASS, 0.035, 0.6), 0, 0.6), (roll, 0, 0.9), (thump(0.25, 140, 60, 0.08), 0, 0.7), (pulse(lp(pink(r, d, 0.8), 260), curve(d, (0, 17), (1, 27)), 0.8) * decay(d, 0.3), 0, 0.8), (shards(r, 0.5, 9, 1100, 2600, 1.0), 0, 0.25))


def scarab_crash(r, v):
    return lay((crack(r, 0.04, 3.5), 0, 0.6), (hit(r, 145, 48, 0.3, 3, 1600), 0, 0.9), (struck(r, 0.35, 430, GLASS, 0.06, 0.65), 0, 0.6), (shards(r, 0.4, 14, 900, 3000, 1.9), 0.01, 0.55), (rocks(r, 0.35, 8, 180, 700), 0.02, 0.4))


def wasp_atk(r, v):
    d = 0.32
    return smooth_edge(lay((struck(r, 0.07, 540 + 45 * v, WOOD, 0.011, 0.55), 0, 0.72), (wings(r, d, 220, 160, 2, 780) * decay(d, 0.10, 0.003), 0, 1.0),
                           (body_band(r, 0.18, 155, 300, 0.06), 0, 0.74), (bp(white(r, 0.032), 1300, 5400, 1) * decay(0.032, 0.009, 0.003), 0, 0.48)), 0.003, 0.034)


def wasp_dive(r, v):
    d = 0.4
    return lay((wings(r, d, 125, 235, 2, 620) * bell(d, 0.72, 0.6, 0.9), 0, 1.0), (whoosh(r, d, 220, 800, 0.75, 1.6, 0.4, 0.3, 0.0), 0, 0.4), (click(r, 0.004, 800, 4000), 0, 0.3))


def tome_atk(r, v):
    fan = [(flap(r, 0.08, 1350 - 170 * i), 0.02 + 0.065 * i, 1.0 - 0.08 * i) for i in range(3)]
    return lay((struck(r, 0.12, 175, WOOD, 0.028, 0.6), 0, 0.8), (thump(0.13, 140, 70, 0.04), 0, 0.5), (nib(r, 0.2, 700, 1600) * bell(0.2, 0.4), 0.02, 0.4), *fan)


def tome_glide(r, v):
    return lay((flap(r, 0.07, 800), 0, 0.5), (slime(r, 0.5, 480, 150, 16) * bell(0.5, 0.2, 0.6, 1.2), 0, 1.0), (bubbles(r, 0.45, 8, 130, 380), 0.05, 0.5))


def guardian_atk(r, v):
    # Doble: el puño y la campana de su rango
    return lay((hit(r, 118, 38, 0.4, 3.4, 1700), 0, 0.85), (hit(r, 104, 33, 0.6, 3.0, 1300), 0.12, 1.0), (struck(r, 0.9, 131, BELL, 0.26, 0.78), 0.12, 0.7), (rocks(r, 0.6, 18, 140, 800), 0.13, 0.6))


# --- Muertes: de qué estaba hecho -----------------------------------------------------------------

def enemy_die(r, v):
    return lay((flesh(r, 0.2, 0.9), 0, 1.0), (thump(0.2, 165, 60, 0.05), 0, 0.7), (growl(r, 0.42, 215 - 14 * v, 88, 0.9, 0.85) * decay(0.42, 0.15), 0, 0.9), (slime(r, 0.3, 800, 240, 30) * decay(0.3, 0.09), 0.02, 0.5))


def die_spore(r, v):
    return lay((flesh(r, 0.24, 1.0), 0, 1.0), (thump(0.25, 160, 52, 0.07), 0, 0.8), (slime(r, 0.4, 1200, 220, 40) * decay(0.4, 0.11), 0.01, 0.6), (bubbles(r, 0.35, 8, 240, 800, 1.3), 0.04, 0.5), (sand(r, 0.4, 2400, 6500, 25) * decay(0.4, 0.12, 0.01), 0.02, 0.18))


def die_acolyte(r, v):
    # El hueco de la túnica se traga a sí mismo y exhala
    suck = reverse(burst(r, 0.12, 2400, 300, 0.05, 0.5))
    return lay((click(r, 0.005, 600, 3500), 0, 0.5), (thump(0.2, 230, 100, 0.06), 0, 0.6), (suck, 0, 0.6), (thump(0.4, 130, 36, 0.13, 0.05), 0.11, 1.0), (voices(r, 0.55, (155.6 - 8 * v, 164.8), "a", 1.0) * decay(0.55, 0.17, 0.01), 0.1, 0.8), (whoosh(r, 0.45, 160, 600, 0.2, 1.6, 0.5, 0.6, 0.0), 0.11, 0.5))


def die_drone(r, v):
    # Chapa + descarga de bobina que se apaga (diferenciado de die_tin por el chisporroteo eléctrico)
    wind_down = sweep_bp(arc(r, 0.45, 95 + 10 * v, 240), curve(0.45, (0, 2600), (1, 380)), 2.2) * decay(0.45, 0.16, 0.004)
    return smooth_edge(lay((scrap(r, 0.48, 12, 420, 1600, 1.5), 0, 0.88), (dry_punch(r, 0.15, 110, 200), 0, 0.65),
                           (wind_down, 0.01, 0.95), (crackle(r, 0.42, 110, 1800, 7500) * decay(0.42, 0.15), 0.03, 0.55)), 0.003, 0.032)


def die_champion(r, v):
    return lay((hit(r, 122, 30, 0.9, 4, 2600), 0, 1.0), (struck(r, 1.2, 116, BELL, 0.4, 0.72), 0, 0.55), (growl(r, 0.8, 105, 45, 0.9, 1.5) * bell(0.8, 0.15, 0.6), 0, 0.6), (rocks(r, 0.8, 18, 130, 700), 0.05, 0.45), (burst(r, 0.9, 2600, 160, 0.26, 0.6), 0.02, 0.4))


def die_leech(r, v):
    # Plasma/arco que chisporrotea y se vaporiza en agua (sin splat clónico)
    plasma = drive(arc(r, 0.46, 120 + 12 * v, 360) * decay(0.46, 0.14, 0.003), 1.5)
    steam = sweep_bp(white(r, 0.5), curve(0.5, (0, 5200), (1, 1100)) * (1 + wander(r, 0.5, 28, 0.25)), 1.3) * decay(0.5, 0.16, 0.006)
    return smooth_edge(lay((plasma, 0, 0.95), (steam, 0.01, 0.85), (wet_pops(r, 0.36, 10, 300, 1200, 2.5, 1.2), 0.04, 0.48),
                           (body_band(r, 0.20, 140, 260, 0.06), 0, 0.55)), 0.003, 0.035)


def die_bone(r, v):
    # Sin glide tonal limpio: 3 ráfagas desfasadas de ruido óseo con pasabajos 2.5 kHz -> 350 Hz + golpe seco 90-180 Hz
    bursts = []
    for i, t0 in enumerate((0.0, 0.062 + r.uniform(-0.008, 0.014), 0.148 + r.uniform(-0.01, 0.02))):
        bd = r.uniform(0.14, 0.20)
        raw = bp(white(r, bd), 500, 3800, 1) * decay(bd, 0.04, 0.002) + bones(r, bd, r.integers(4, 8), 420, 1400, 1.5)
        b = sweep_bp(raw, curve(bd, (0, 2500), (1, 350)), 0.9, "low")
        bursts.append((b, max(0.0, t0), 0.95 - 0.14 * i))
    return smooth_edge(lay((dry_punch(r, 0.14, 105, 180), 0, 0.88), *bursts, (bones(r, 0.45, 11, 460, 1350, 1.5), 0.02, 0.62)), 0.003, 0.032)


def die_scarab(r, v):
    # Vidrio quebradizo que se hace añicos sobre arena seca (sin thump húmedo)
    shat = shards(r, 0.54, 24, 1350, 4600, 1.9, 0.028)
    crk = bp(white(r, 0.035), 2000, 8500, 1) * decay(0.035, 0.008, 0.002)
    return smooth_edge(lay((crk, 0, 0.72), (struck(r, 0.24, 620 + 50 * v, GLASS, 0.038, 0.55), 0, 0.62),
                           (shat, 0.003, 1.0), (sand(r, 0.44, 1400, 5200, 38) * decay(0.44, 0.14), 0.02, 0.55)), 0.003, 0.035)


def die_wasp(r, v):
    d = 0.5
    # Ala rota: el zumbido tartamudea y se hunde
    w = pulse(wings(r, d, 210, 70, 1, 900), curve(d, (0, 26), (1, 8)), 1.0) * decay(d, 0.26, 0.003)
    return lay((struck(r, 0.06, 520 + 40 * v, WOOD, 0.010, 0.6), 0, 1.0), (bones(r, 0.12, 4, 900, 1900), 0, 0.5), (flesh(r, 0.07, 0.5), 0, 0.5), (w, 0, 1.0), (thump(0.1, 180, 85, 0.03), 0, 0.5))


def die_tome(r, v):
    # Tapa que cae y hojas en ráfaga irregular (sin metrónomo)
    times = [0.055, 0.108, 0.205, 0.268, 0.382, 0.525]
    flaps = [(flap(r, r.uniform(0.055, 0.095), 1450 * r.uniform(0.68, 1.35)), max(0.02, t0 + r.uniform(-0.012, 0.018)), r.uniform(0.62, 0.92) * (1.0 - 0.07 * i)) for i, t0 in enumerate(times)]
    return smooth_edge(lay((struck(r, 0.12, 165, WOOD, 0.03, 0.6), 0, 0.78), (nib(r, 0.16, 2300, 780) * decay(0.16, 0.05), 0, 0.72),
                           (dry_punch(r, 0.13, 110, 190), 0, 0.58), *flaps), 0.003, 0.034)


def die_ice(r, v):
    # Bloque macizo: parte, cede y se desmigaja
    return lay((crack(r, 0.04, 5), 0, 0.8), (thump(0.2, 165, 60, 0.05), 0, 0.6), (crack(r, 0.04, 5), 0.07, 0.6), (rocks(r, 0.5, 22, 520, 2000, 1.2), 0, 1.0), (shards(r, 0.55, 18, 1700, 4200, 1.1, 0.022), 0.06, 0.55))


def die_wax(r, v):
    # Cera blanda y densa: golpe apagado, masa oscura < 1.3 kHz que cede y se desmorona
    d = 0.44
    squish = lp(slime(r, d, 320, 110, 9), 1100) * decay(d, 0.16, 0.008)
    clumps = grains(r, 0.36, 9, lambda q: lp(bp(pink(q, 0.055, 0.7), 160, 620, 2) * decay(0.055, 0.018, 0.004), 900), 1.15, 0.9)
    return smooth_edge(lay((dry_punch(r, 0.18, 95, 175), 0, 0.95), (lp(flesh(r, 0.2, 0.65), 950), 0, 0.92), (squish, 0.02, 0.85), (clumps, 0.04, 0.72)), 0.005, 0.038)


def die_stone(r, v):
    return lay((crack(r, 0.03, 2.2), 0, 0.45), (thump(0.34, 128, 40, 0.1), 0, 1.0), (rocks(r, 0.6, 22, 130, 620, 1.7), 0, 1.0), (sand(r, 0.5, 600, 2600, 30) * decay(0.5, 0.15, 0.01), 0.03, 0.4))


def die_ember(r, v):
    hiss = bp(white(r, 0.6), 1800, 6000, 1) * decay(0.6, 0.2, 0.03) * (1 + wander(r, 0.6, 25, 0.5))
    return lay((thump(0.3, 140, 44, 0.09), 0, 0.9), (furnace(r, 0.5, 3200, 320) * decay(0.5, 0.12), 0, 1.0), (rocks(r, 0.35, 9, 220, 900), 0, 0.6), (hiss, 0.04, 0.3), (crackle(r, 0.55, 70, 900, 5000, 0.004) * decay(0.55, 0.25), 0.03, 0.4))


def die_tin(r, v):
    # Chapa sin glide caricaturesco: 3 ráfagas desfasadas de ruido metálico con pasabajos 2.5 kHz -> 350 Hz + golpe seco 90-180 Hz
    bursts = []
    for i, t0 in enumerate((0.0, 0.078 + r.uniform(-0.01, 0.015), 0.175 + r.uniform(-0.012, 0.022))):
        bd = r.uniform(0.16, 0.24)
        metal = bp(white(r, bd), 350, 3200, 1) * decay(bd, 0.055, 0.003) + scrap(r, bd, r.integers(3, 6), 220, 950, 1.2) * 0.75
        b = sweep_bp(metal, curve(bd, (0, 2500), (1, 350)), 0.95, "low")
        bursts.append((b, max(0.0, t0), 0.95 - 0.12 * i))
    return smooth_edge(lay((dry_punch(r, 0.15, 90, 170), 0, 0.92), *bursts, (burst(r, 0.36, 4200, 1400, 0.12, 0.15), 0.06, 0.24)), 0.003, 0.035)


def die_cloth(r, v):
    # Tela fibrosa que se rasga y cae vacía (sin chapoteo ni splat clónico)
    rip1 = bp(white(r, 0.17), 700, 3200, 1) * np.clip(0.3 + wander(r, 0.17, 95, 1.2), 0, 1.5) * decay(0.17, 0.07, 0.004)
    rip2 = bp(white(r, 0.14), 550, 2400, 1) * np.clip(0.3 + wander(r, 0.14, 80, 1.2), 0, 1.5) * decay(0.14, 0.06, 0.004)
    flop = lp(whoosh(r, 0.36, 160, 560, 0.28, 1.0, 0.55, 0.7, 0.0), 1200)
    return smooth_edge(lay((rip1, 0, 1.0), (rip2, 0.09, 0.72), (flop, 0.04, 0.85), (dry_punch(r, 0.15, 95, 175), 0.10, 0.62)), 0.004, 0.038)


def die_reed(r, v):
    snap = grains(r, 0.3, 12, lambda q: struck(q, 0.03, q.uniform(700, 1700), WOOD, 0.006, 0.6), 1.6, 0.9)
    return lay((snap, 0, 1.0), (paper(r, 0.4, 24, 500, 4200) * decay(0.4, 0.13), 0, 0.7), (thump(0.18, 150, 62, 0.05), 0, 0.7), (crackle(r, 0.35, 80, 1500, 8000) * decay(0.35, 0.12), 0.05, 0.4), (flesh(r, 0.1, 0.5), 0, 0.5))


# --- Catálogo -------------------------------------------------------------------------------------

HALL = {"loud": -10.0, "room": (0.75, 0.26, 2600)}   # rugidos
CAST = {"loud": -13.0, "room": (0.45, 0.18, 3000)}   # avisos y lanzamientos
BLOW = {"loud": -11.0, "room": (0.55, 0.20, 2800)}   # estallidos
QUICK = {"loud": -14.0, "room": (0.28, 0.14, 3200)}  # lo que se repite
FOE = {"loud": -15.0, "room": (0.25, 0.13, 2800)}
DIE = {"loud": -14.0, "room": (0.28, 0.15, 3200)}

SOUNDS = {
    "boss_roar": (boss_roar, 1, HALL),
    "boss_die": (boss_die, 1, {"loud": -9.5, "room": (0.95, 0.30, 2600)}),
    "boss_roar_matriarch": (roar_matriarch, 1, HALL),
    "boss_roar_colossus": (roar_colossus, 1, HALL),
    "boss_roar_seraph": (roar_seraph, 1, HALL),
    "boss_roar_eel": (roar_eel, 1, HALL),
    "boss_roar_bonewright": (roar_bonewright, 1, {"loud": -11.0, "room": (0.75, 0.26, 2600)}),
    "boss_roar_archon": (roar_archon, 1, HALL),
    "boss_roar_scorpion": (roar_scorpion, 1, HALL),
    "boss_roar_queen": (roar_queen, 1, HALL),
    "boss_roar_librarian": (roar_librarian, 1, HALL),

    "boss_matriarch_spiral": (matriarch_spiral, 2, CAST),
    "boss_matriarch_pustules": (matriarch_pustules, 2, CAST),
    "boss_matriarch_burst": (matriarch_burst, 2, BLOW),
    "boss_matriarch_lunge": (matriarch_lunge, 1, CAST),

    "boss_colossus_magma": (colossus_magma, 3, QUICK),
    "boss_colossus_leap": (colossus_leap, 1, CAST),
    "boss_colossus_slam": (colossus_slam, 2, {"loud": -10.0, "room": (0.7, 0.24, 2600)}),
    "boss_colossus_cross": (colossus_cross, 1, CAST),
    "boss_colossus_erupt": (colossus_erupt, 2, BLOW),

    "boss_seraph_prism": (seraph_prism, 2, CAST),
    "boss_seraph_star": (seraph_star, 1, CAST),
    "boss_seraph_blink": (seraph_blink, 1, CAST),
    "boss_seraph_shatter": (seraph_shatter, 2, BLOW),

    "boss_dive": (boss_dive, 2, CAST),
    "boss_eel_emerge": (eel_emerge, 2, BLOW),
    "boss_eel_coil": (eel_coil, 1, CAST),
    "boss_eel_tail": (eel_tail, 2, BLOW),
    "boss_eel_flood": (eel_flood, 1, CAST),
    "boss_eel_charge": (eel_charge, 1, CAST),
    "boss_eel_zap": (eel_zap, 3, QUICK),
    "boss_eel_bolt": (eel_bolt, 2, BLOW),

    "boss_tick": (boss_tick, 2, {"loud": -16.0, "room": (0.3, 0.16, 3000)}),
    "boss_gear": (boss_gear, 3, QUICK),
    "boss_bonewright_hands": (bonewright_hands, 1, CAST),
    "boss_bonewright_snap": (bonewright_snap, 1, BLOW),
    "boss_bonewright_raise": (bonewright_raise, 1, CAST),
    "boss_bonewright_shards": (bonewright_shards, 3, QUICK),
    "boss_bonewright_toll": (bonewright_toll, 1, {"loud": -10.0, "room": (0.8, 0.24, 2600)}),

    "boss_archon_void": (archon_void, 2, CAST),
    "boss_archon_rings": (archon_rings, 1, CAST),
    "boss_archon_zap": (archon_zap, 2, BLOW),
    "boss_archon_pulse": (archon_pulse, 1, BLOW),

    "boss_burrow": (boss_burrow, 1, CAST),
    "boss_glass": (boss_glass, 3, QUICK),
    "boss_scorpion_emerge": (scorpion_emerge, 1, BLOW),
    "boss_scorpion_shards": (scorpion_shards, 2, QUICK),
    "boss_scorpion_lance": (scorpion_lance, 1, CAST),
    "boss_scorpion_beam": (scorpion_beam, 2, BLOW),
    "boss_scorpion_mirrors": (scorpion_mirrors, 1, CAST),

    "boss_buzz": (boss_buzz, 2, CAST),
    "boss_honey": (boss_honey, 2, BLOW),
    "boss_queen_pour": (queen_pour, 1, CAST),
    "boss_queen_comb": (queen_comb, 1, CAST),
    "boss_queen_cells": (queen_cells, 2, BLOW),
    "boss_queen_sting": (queen_sting, 3, QUICK),
    "boss_queen_flight": (queen_flight, 1, CAST),
    "boss_queen_swoop": (queen_swoop, 2, BLOW),

    "boss_shelf": (boss_shelf, 2, BLOW),
    "boss_pages": (boss_pages, 2, CAST),
    "boss_ink": (boss_ink, 2, BLOW),
    "boss_librarian_shelves": (librarian_shelves, 1, CAST),
    "boss_librarian_leaf": (librarian_leaf, 3, QUICK),
    "boss_librarian_redact": (librarian_redact, 1, CAST),
    "boss_librarian_archive": (librarian_archive, 1, CAST),
    "boss_librarian_cross": (librarian_cross, 1, CAST),

    "foe_spore_crawler_atk": (crawler_atk, 3, FOE),
    "foe_void_acolyte_atk": (acolyte_atk, 3, FOE),
    "foe_coil_drone_atk": (drone_atk, 3, FOE),
    "foe_volt_leech_atk": (leech_atk, 3, FOE),
    "foe_volt_leech_leap": (leech_leap, 2, FOE),
    "foe_bone_sentinel_atk": (sentinel_atk, 3, FOE),
    "foe_glass_scarab_atk": (scarab_atk, 2, FOE),
    "foe_glass_scarab_crash": (scarab_crash, 2, FOE),
    "foe_amber_wasp_atk": (wasp_atk, 3, FOE),
    "foe_amber_wasp_dive": (wasp_dive, 2, FOE),
    "foe_ink_tome_atk": (tome_atk, 3, FOE),
    "foe_ink_tome_glide": (tome_glide, 2, FOE),
    "foe_guardian_atk": (guardian_atk, 2, {"loud": -12.0, "room": (0.5, 0.2, 2800)}),

    "enemy_die": (enemy_die, 3, DIE),
    "die_spore_crawler": (die_spore, 3, DIE),
    "die_void_acolyte": (die_acolyte, 3, DIE),
    "die_coil_drone": (die_drone, 3, DIE),
    "die_champion": (die_champion, 2, {"loud": -11.0, "room": (0.7, 0.24, 2800)}),
    "die_volt_leech": (die_leech, 3, DIE),
    "die_bone_sentinel": (die_bone, 3, DIE),
    "die_glass_scarab": (die_scarab, 3, DIE),
    "die_amber_wasp": (die_wasp, 3, DIE),
    "die_ink_tome": (die_tome, 3, DIE),
    "die_ice": (die_ice, 3, DIE),
    "die_wax": (die_wax, 3, DIE),
    "die_stone": (die_stone, 3, DIE),
    "die_ember": (die_ember, 3, DIE),
    "die_tin": (die_tin, 3, DIE),
    "die_cloth": (die_cloth, 3, DIE),
    "die_reed": (die_reed, 3, DIE),
}


def _clear(fn, keep):
    """Aligera el retumbe por debajo de 110 Hz: con muchos a la vez, los graves se amontonan."""
    def f(r, v):
        x = fn(r, v)
        return x - lp(x, 110, 1) * (1 - keep)
    return f


HEAVY = ("boss_colossus_slam", "boss_die", "boss_bonewright_toll", "boss_shelf", "die_champion", "foe_guardian_atk")
SOUNDS = {k: (_clear(f, 0.85 if k in HEAVY else 0.55), c, o) for k, (f, c, o) in SOUNDS.items()}
