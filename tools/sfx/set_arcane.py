"""Habilidades de Clérigo, Mago y Brujo, y los id compartidos de magia.

Clérigo: bronce, coro humano y luz con peso. Mago: cristal, aire comprimido, fuego, hielo, espacio que se dobla.
Brujo: vacío grave, carne, susurros, coro invertido, succión y mordisco."""
import numpy as np

from lab import *


# --- Ladrillos propios ---------------------------------------------------------------


def dip(x, center=3400.0, octaves=0.9, db=-6.0):
    """Recorte suave en campana para domar asperezas (2-6 kHz) sin apagar el sonido."""
    s = np.fft.rfft(x)
    f = np.maximum(np.fft.rfftfreq(len(x), 1 / SR), 20.0)
    g = 10 ** (db * np.exp(-0.5 * (np.log2(f / center) / octaves) ** 2) / 20.0)
    return np.fft.irfft(s * g, len(x))


def shelf_lo(x, hz=72.0, db=-4.5):
    """Atenúa subgrave excesivo por debajo de hz sin quitar pegada."""
    s = np.fft.rfft(x)
    f = np.maximum(np.fft.rfftfreq(len(x), 1 / SR), 10.0)
    w = 1.0 / (1.0 + (f / hz) ** 3)
    return np.fft.irfft(s * 10 ** (db * w / 20.0), len(x))


def soft_edges(x, att=0.005, rel=0.018):
    """Bordes en coseno para evitar clics al principio o al final."""
    y = x.copy()
    a = min(len(y) // 4, max(2, n(att)))
    b = min(len(y) // 3, max(2, n(rel)))
    y[:a] *= 0.5 - 0.5 * np.cos(np.linspace(0, np.pi, a))
    y[-b:] *= 0.5 + 0.5 * np.cos(np.linspace(0, np.pi, b))
    return y


def wet_burst(r, dur=0.14, lo=160, hi=1400, wet=0.7):
    """Ráfaga húmeda irregular de Q bajo: carne y humedad sin squelch gomoso."""
    base = burst(r, dur, hi, lo, dur * 0.28, 0.55, 0.9)
    drops = grains(r, dur, max(5, int(dur * 55)),
                   lambda q: sweep_bp(pink(q, 0.045, 0.45), q.uniform(lo * 1.4, hi * 0.9), 1.3) * decay(0.045, 0.012, 0.002) * 2.5,
                   1.2, 0.8)
    return soft_edges(base + drops * wet * 1.3, 0.003, 0.012)


def damped_shards(r, dur, count, lo, hi, tau=0.022, spread=1.8):
    """Astillas de cristal/hielo con decaimiento rápido de agudos: sin campanillas punzantes."""
    def chip(q):
        f = np.exp(q.uniform(np.log(lo), np.log(hi)))
        raw = struck(q, 0.14, f, GLASS, tau * q.uniform(0.4, 1.3), 0.35, 0.08)
        return sweep_bp(raw, curve(0.14, (0, 2900), (1, 750)), 0.8, "low")
    return dip(grains(r, dur, count, chip, spread), 4200.0, 0.85, -7.0)


def bowed_metal(r, dur, freqs, amps, rough=0.35):
    """Metal/cuerda grave frotada con resina: armónicos orgánicos y saturación suave, sin sierra cruda."""
    t = tt(dur)
    rosin = pink(r, dur, 0.55) * (0.65 + wander(r, dur, 7.0, 0.35)) + bp(white(r, dur), 400, 2200) * rough * 0.22
    out = np.zeros(len(t))
    for f, g in zip(freqs, amps):
        drift = f * (1 + wander(r, dur, 3.5, 0.004) + 0.002 * np.sin(TAU * r.uniform(3.2, 4.8) * t + r.uniform(0, TAU)))
        # Resonador excitado por fricción + fundamental cálida con modulación lenta de arco
        bow_env = np.clip(0.65 + wander(r, dur, 5.5, 0.35), 0.2, 1.2)
        out += (sweep_bp(rosin, drift, 18.0) * 3.5 + osc(drift, phase=r.uniform(0, TAU)) * 0.38) * bow_env * g
    return drive(lp(out, 2100, 2), 1.35)


def lay(*layers, warm=1.25):
    """Mezcla con cada capa a pico 1: las ganancias dicen de verdad quién manda."""
    return drive(mix(*[(norm(x), at, g) for x, at, g in layers]) * 0.7, warm)


def rev(x):
    """Del revés, con los bordes limpios."""
    y = x[::-1].copy()
    k = min(len(y) // 4, n(0.006))
    y[:k] *= np.linspace(0, 1, k)
    y[-k:] *= np.linspace(1, 0, k)
    return y


def swell(dur, up=2.0, cut=0.04):
    """Crece y se corta en seco."""
    e = np.linspace(0, 1, n(dur)) ** up
    k = n(cut)
    e[-k:] *= np.linspace(1, 0, k)
    return e


def bronze(r, dur, base, tau=0.5, strike=1.0, warp=0.0022):
    """Campana de bronce: cada parcial muere a su ritmo y bate con su gemelo; el badajo pega sordo."""
    parts = ((0.5, 1.6, 0.55), (1.0, 1.0, 1.0), (1.19, 0.75, 0.75), (1.5, 0.5, 0.40), (2.0, 0.55, 0.60),
             (2.53, 0.26, 0.34), (3.01, 0.20, 0.28), (4.17, 0.12, 0.22), (5.43, 0.07, 0.16), (6.8, 0.045, 0.12))
    body = modes(r, dur, [base * p[0] * (1 + r.uniform(-0.003, 0.003)) for p in parts], [tau * p[1] for p in parts], [p[2] for p in parts], warp)
    hit = bp(white(r, 0.05), base * 2.5, base * 12) * decay(0.05, 0.007) * 3.0
    return mix((body, 0, 1.0), (hit, 0, 0.5 * strike), (thump(0.12, base * 1.1, base * 0.4, 0.03), 0, 0.6 * strike))


def suck(r, dur, lo, hi, q=1.6, up=1.7):
    """Succión: el aire se va hacia dentro y se corta."""
    c = curve(dur, (0, lo), (0.75, (lo * hi * hi) ** (1 / 3)), (1, hi)) * (1 + wander(r, dur, 24, 0.12))
    x = sweep_bp(pink(r, dur, 0.4), c, q) + 0.4 * sweep_bp(white(r, dur), np.minimum(c * 2.3, 9000), q * 2)
    return x * swell(dur, up) * (1 + wander(r, dur, 34, 0.35))


def fire(r, dur, tau, body=1.0):
    """Llama con cuerpo: rugido que parpadea, lengüetazos y brasas."""
    lick = np.clip(0.55 + wander(r, dur, 17, 0.55) + wander(r, dur, 46, 0.25), 0.05, 2)
    x = sweep_bp(pink(r, dur, 0.55), curve(dur, (0, 1500), (0.15, 900), (1, 260)) * (1 + wander(r, dur, 20, 0.3)), 0.9) * lick * body
    x += bp(white(r, dur), 1400, 7000) * lick ** 2 * 0.10 + crackle(r, dur, 70, 900, 7000, 0.0022) * 0.45
    return x * decay(dur, tau, 0.012)


def shards(r, dur, count, lo, hi, tau=0.03, spread=1.8):
    """Cristales que saltan: cada uno con su tamaño."""
    return grains(r, dur, count, lambda q: struck(q, 0.16, np.exp(q.uniform(np.log(lo), np.log(hi))), GLASS, tau * q.uniform(0.4, 1.6), 0.55, 0.05), spread)


def rubble(r, dur, count, lo=180, hi=900):
    """Cascotes que ruedan."""
    return grains(r, dur, count, lambda q: struck(q, 0.09, q.uniform(lo, hi), WOOD, 0.012, 0.6, 0.2) + bp(white(q, 0.09), lo * 2, hi * 5) * decay(0.09, 0.010) * 1.5, 1.5)


def links(r, dur, count, lo=700, hi=1500):
    """Eslabones de hierro: racimos de golpes cortos, nunca parejos."""
    return grains(r, dur, count, lambda q: struck(q, 0.10, q.uniform(lo, hi), PLATE, 0.020 * q.uniform(0.5, 1.6), 0.62, 0.06), 1.1, 0.5)


def whisper(r, dur, rate=9.0, size=1.0):
    """Susurro de muchas bocas: aire con formantes que hablan sin decir nada."""
    out = np.zeros(n(dur))
    for _ in range(3):
        syl = np.clip(wander(r, dur, rate, 1.4) + 0.15, 0, 1) ** 1.3
        src = white(r, dur)
        a = sweep_bp(src, 900 / size * (1 + wander(r, dur, rate, 0.45)), 6.0)
        b = sweep_bp(src, 2100 / size * (1 + wander(r, dur, rate, 0.30)), 7.0)
        out += (a + b * 0.6 + bp(src, 4200, 7500) * 0.10) * syl
    return out


def gurgle(r, dur, count, lo=110, hi=420):
    """Burbujas y tripas: gotas que suben de tono."""
    def drop(q):
        f, d = q.uniform(lo, hi), q.uniform(0.035, 0.09)
        return osc(curve(d, (0, f), (1, f * q.uniform(1.5, 2.6)))) * decay(d, d * 0.35, 0.004)
    return grains(r, dur, count, drop, 1.0, 0.6)


def bone(r, base=260):
    """Hueso que cruje o encaja: seco, sin cola."""
    return mix((struck(r, 0.12, base * r.uniform(0.9, 1.1), WOOD, 0.018, 0.75, 0.08), 0, 1.0), (click(r, 0.010, 700, 6000), 0, 0.8), (click(r, 0.006, 900, 5000), r.uniform(0.008, 0.018), 0.5))


def tear(r, dur, lo=500, hi=2600):
    """Desgarro: tela y carne que ceden hebra a hebra."""
    snap = grains(r, dur, int(dur * 120), lambda q: bp(white(q, 0.018), lo, hi * 2) * decay(0.018, 0.0035, 0.0003) * 3, 1.0, 0.4)
    return snap + sweep_bp(pink(r, dur, 0.4), curve(dur, (0, hi), (1, lo)), 1.8) * bell(dur, 0.25, 0.6, 1.4) * 1.3


def abyss(r, dur, f0, f1, tau, grime=0.35):
    """Vacío: sub que se hunde, con un batido sucio encima."""
    f = curve(dur, (0, f0), (0.25, (f0 * f1) ** 0.5), (1, f1)) * (1 + wander(r, dur, 6, 0.03))
    x = osc(f) + 0.5 * osc(f * 2.03) + grime * lp(osc(f * 3.02, kind="saw"), 700) * (1 + wander(r, dur, 22, 0.6))
    return drive(x, 1.8) * decay(dur, tau, 0.004)


def dusk(r, dur, notes, vowel="o", breath=0.25):
    """Coro invertido: crece hacia el golpe y desaparece."""
    return rev(voices(r, dur, notes, vowel, breath) * decay(dur, dur * 0.32, 0.01))


def hymn(r, dur, notes, vowel="a", attack=0.05, tau=0.4, breath=0.12):
    return voices(r, dur, notes, vowel, breath) * decay(dur, tau, attack)


# --- Clérigo -------------------------------------------------------------------------


def aegis(r, v):
    # Un escudo de bronce se alza y la luz empuja el aire hacia fuera
    return lay((struck(r, 0.9, 196, PLATE, 0.24, 0.62), 0, 0.75), (thump(0.4, 150, 52, 0.10), 0, 0.9), (click(r, 0.012, 600, 5000), 0, 0.5),
               (whoosh(r, 0.55, 160, 1100, 0.16, 0.9, 0.7, 0.3, 0.1), 0.01, 0.65), (hymn(r, 0.95, [146.8, 220.0], "o", 0.07, 0.30), 0.03, 0.55))


def aegis_nova(r, v):
    # Anillo de luz que se abre dos veces: bronce y coro breve
    ring = lambda k: whoosh(r, 0.42, 420 * k, 2100 * k, 0.10, 0.8, 0.5, 0.6, 0.15)
    return lay((crack(r, 0.04, 3.0), 0, 0.45), (thump(0.24, 240, 82, 0.05), 0, 0.72), (ring(1.0), 0, 0.90), (ring(0.7), 0.14, 0.72),
               (bronze(r, 0.95, 415, 0.28), 0.003, 0.92), (hymn(r, 0.65, [329.6, 440.0], "a", 0.015, 0.20), 0.01, 0.52))


def hammer(r, v):
    # Mango que cruje, cabeza que gira: tres pasadas de aire y el bronce cantando a cada vuelta
    sing = struck(r, 0.62, 330 + 12 * v, PLATE, 0.24, 0.62) * (0.35 + 0.65 * np.abs(np.cos(np.pi * tt(0.62) / 0.165)))
    return lay((whoosh(r, 0.24, 190, 1050, 0.22, 1.0, 0.6, 0.3, 0.3), 0, 0.95), (whoosh(r, 0.22, 170, 820, 0.35, 1.0, 0.6, 0.4, 0.25), 0.17, 0.65),
               (whoosh(r, 0.22, 150, 640, 0.35, 1.0, 0.6, 0.4, 0.2), 0.335, 0.38), (sing, 0.0, 0.65), (thump(0.14, 210, 100, 0.035), 0, 0.6), (bone(r, 260), 0, 0.4))


def hammer_hit(r, v):
    # Yunque de bronce pesado contra piedra: cuerpo grueso en graves/medios, sin brillo de cristal
    ring = dip(lp(struck(r, 0.68, 178 + 11 * v, PLATE, 0.16, 0.48), 2600), 3800, 0.9, -8.0)
    bell_body = lp(bronze(r, 0.55, 178 + 11 * v, 0.14, 0.4), 2200)
    return lay((crack(r, 0.032, 3.0), 0, 0.55), (ring, 0, 0.90), (bell_body, 0.002, 0.55), (thump(0.36, 165, 44, 0.095), 0, 1.0),
               (burst(r, 0.24, 2100, 220, 0.06, 0.55), 0, 0.65), (rubble(r, 0.38, 9, 130, 620), 0.035, 0.32))


def judgment(r, v):
    # El cielo se abre: toque seco, voz que sube y columna que baja durante 0,4 s (agudos 2-5 kHz domados)
    d = 0.42
    fall = sweep_bp(pink(r, d, 0.45), curve(d, (0, 2800), (1, 420)) * (1 + wander(r, d, 24, 0.10)), 1.1) * swell(d, 0.9, 0.03)
    raw = lay((lp(bronze(r, 0.7, 294, 0.14), 3200), 0, 0.55), (thump(0.22, 130, 56, 0.055), 0, 0.50), (fall, 0.0, 0.90),
              (rev(hymn(r, d, [293.7, 440.0], "o", 0.01, 0.16)), 0, 0.60),
              (abyss(r, 0.5, 48, 72, 0.4, 0.2) * bell(0.5, 0.8, 1.5, 1.0), 0, 0.50))
    return dip(raw, 3300.0, 0.9, -6.5)


def judgment_land(r, v):
    # Columna de luz: bronce y voces por encima del golpe, sin cascotes
    return lay((crack(r, 0.05, 4.5), 0, 0.85), (thump(0.35, 230, 62, 0.08), 0, 0.75), (burst(r, 0.45, 9000, 700, 0.10, 0.3), 0, 0.65), (bronze(r, 1.3, 220, 0.42), 0.003, 1.0),
               (hymn(r, 1.1, [293.7, 440.0, 587.3], "a", 0.015, 0.34), 0.01, 0.75), (thump(0.4, 70, 40, 0.12), 0, 0.4))


def judgment_small(r, v):
    # Lanza de luz: fina, bronceada y con destello vocal corto
    return lay((crack(r, 0.028, 3.2), 0, 0.60), (bronze(r, 0.55, 523 + 22 * v, 0.14, 0.7), 0, 0.90), (thump(0.16, 260, 105, 0.035), 0, 0.65),
               (burst(r, 0.22, 4800, 900, 0.045, 0.3), 0, 0.48), (hymn(r, 0.48, [440.0, 659.3], "a", 0.008, 0.15), 0, 0.55))


def sanctuary(r, v):
    # Losa que se asienta, cuatro cirios que prenden y un coro bajo de fondo
    candles = [(fire(r, 0.30, 0.06), 0.10 + 0.105 * i, 0.42 - 0.05 * i) for i in range(4)]
    stone = sweep_bp(pink(r, 0.5, 0.7), 240 * (1 + wander(r, 0.5, 40, 0.5)), 1.2) * bell(0.5, 0.15, 0.5, 1.5)
    return lay((thump(0.45, 105, 42, 0.12), 0, 1.0), (stone, 0, 0.6), (rubble(r, 0.3, 8, 140, 500), 0, 0.35), *candles,
               (hymn(r, 1.5, [110.0, 164.8, 220.0], "o", 0.22, 0.55), 0.04, 0.60), (bronze(r, 1.2, 220, 0.30, 0.3), 0.02, 0.22))


def sanctuary_tick(r, v):
    # La losa consagrada arde bajo los pies: pulso tibio de bronce, coro tenue y brasas
    d = 0.42
    glow = lp(bronze(r, d, 220 + 8 * v, 0.13, 0.32), 2000) * decay(d, 0.14, 0.010)
    choir = lp(hymn(r, d, [220.0, 329.6], "u", 0.015, 0.12, 0.18), 1600)
    embers = lp(crackle(r, 0.30, 75, 550, 3000, 0.003), 2800) * decay(0.30, 0.095, 0.008)
    warmth = sweep_bp(pink(r, d, 0.55), curve(d, (0, 820), (1, 300)), 1.1) * decay(d, 0.11, 0.008)
    return soft_edges(lay((thump(0.18, 165, 76, 0.05), 0, 0.62), (glow, 0, 0.85), (choir, 0.01, 0.55), (warmth, 0, 0.55), (embers, 0.01, 0.42)), 0.008, 0.030)


def sanctuary_end(r, v):
    # Los cirios se apagan: soplido, voces que bajan y un último roce de bronce
    return lay((burst(r, 0.30, 2600, 500, 0.05, 0.3), 0, 0.6), (bronze(r, 1.1, 330, 0.26, 0.4), 0, 0.75), (hymn(r, 1.0, [165.0, 220.0], "u", 0.02, 0.28), 0, 0.8), (thump(0.12, 150, 90, 0.03), 0, 0.35))


def guard(r, v):
    # Cinco vidrieras emplomadas encajan una tras otra alrededor del cuerpo
    pl = [(struck(r, 0.30, 420 * (1 + 0.09 * ((i * 2) % 5)), PLATE, 0.045, 0.6, 0.03), 0.058 * i + r.uniform(0, 0.008), 0.55 + 0.06 * i) for i in range(5)]
    return lay(*pl, (whoosh(r, 0.42, 240, 1300, 0.5, 1.0, 0.5, 0.3, 0.2), 0, 0.5), (thump(0.25, 150, 62, 0.06), 0.29, 0.85), (thump(0.12, 190, 90, 0.03), 0, 0.5), (click(r, 0.014, 400, 2600), 0.29, 0.5))


def guard_block(r, v):
    # Parada: escudo de bronce que desvía el golpe con resonancia clara y cola limpia sin corte brusco
    shield = lp(bronze(r, 1.25, 365 + 18 * v, 0.26, 0.9), 3400)
    deflect = lp(struck(r, 0.65, 520 + 20 * v, PLATE, 0.12, 0.50), 3200)
    return soft_edges(lay((crack(r, 0.035, 3.6), 0, 0.70), (shield, 0, 1.0), (deflect, 0.018, 0.55),
                          (thump(0.30, 210, 68, 0.075), 0, 0.75), (hymn(r, 0.55, [365.0], "o", 0.01, 0.16, 0.15), 0.01, 0.32),
                          (damped_shards(r, 0.48, 8, 650, 1600, 0.018), 0.035, 0.16)), 0.002, 0.055)


def chains(r, v):
    # Tres latigazos de hierro unidos por una tensión ascendente hasta el tirón que las clava
    out = []
    for i, at in enumerate((0.0, 0.10, 0.20)):
        out += [(links(r, 0.28, 12, 460 - 40 * i, 1100), at, 0.58),
                (whoosh(r, 0.24, 180, 1100, 0.3, 1.0, 0.6, 0.35, 0.15), at, 0.48),
                (thump(0.14, 165 - 12 * i, 68, 0.035), at, 0.42)]
    # Transición ascendente de arrastre y tensión que une los latigazos con el golpe final a 0,36 s
    drag = sweep_bp(pink(r, 0.40, 0.5), curve(0.40, (0, 220), (0.85, 780), (1, 1100)) * (1 + wander(r, 0.40, 22, 0.18)), 1.3) * swell(0.40, 1.3, 0.03)
    tension = links(r, 0.36, 18, 380, 950) * swell(0.36, 1.1, 0.02)
    groan = lp(sweep_bp(pink(r, 0.45, 0.6), curve(0.45, (0, 380), (1, 160)), 2.2) + osc(74 * (1 + wander(r, 0.45, 22, 0.06)), kind="saw") * 0.25, 950) * decay(0.45, 0.13, 0.01)
    return lay(*out, (drag, 0.02, 0.72), (tension, 0.04, 0.55), (thump(0.44, 145, 44, 0.11), 0.36, 1.0),
               (lp(struck(r, 0.68, 174, PLATE, 0.16, 0.60), 2800), 0.36, 0.78),
               (links(r, 0.46, 16, 380, 980), 0.37, 0.52), (groan, 0.36, 0.42))


def chains_tug(r, v):
    # Tirón de cadena con cuerpo en 100-250 Hz, eslabones metálicos claros y cola natural corta
    d = 0.42
    iron_body = lp(struck(r, d, 215 + 16 * v, PLATE, 0.10, 0.55), 2600)
    rattle1 = links(r, 0.24, 10, 540, 1350) * decay(0.24, 0.09, 0.005)
    rattle2 = links(r, 0.28, 12, 460, 1180) * decay(0.28, 0.11, 0.005)
    strain = sweep_bp(pink(r, 0.32, 0.55), curve(0.32, (0, 260), (1, 140)), 1.5) * decay(0.32, 0.095, 0.006)
    return soft_edges(lay((rattle1, 0, 0.82), (thump(0.22, 195, 82, 0.06), 0.055, 0.78),
                          (iron_body, 0.055, 0.90), (rattle2, 0.06, 0.85), (strain, 0.04, 0.60)), 0.004, 0.028)


def chains_rehook(r, v):
    return lay((links(r, 0.24, 12, 560, 1300), 0, 0.7), (whoosh(r, 0.22, 300, 1500, 0.4, 1.2, 0.3, 0.4, 0.2), 0, 0.5), (struck(r, 0.3, 250, PLATE, 0.06, 0.6), 0.19, 0.8), (thump(0.15, 170, 70, 0.035), 0.19, 0.8), (click(r, 0.012, 600, 4000), 0, 0.5))


def bell_fall(r, v):
    # Toneladas de bronce que caen del cielo: 0,55 s hasta el suelo
    d = 0.60
    air = sweep_bp(pink(r, d, 0.5), curve(d, (0, 1700), (1, 260)) * (1 + wander(r, d, 26, 0.14)), 1.1) * swell(d, 0.8, 0.05)
    moan = modes(r, d, [98, 117, 147, 196, 247], [2.0] * 5, None, 0.01) * swell(d, 1.4, 0.05) * (1 + 0.5 * np.sin(TAU * curve(d, (0, 5), (1, 13)) * tt(d)))
    return lay((bronze(r, 0.5, 247, 0.10), 0, 0.50), (whoosh(r, 0.30, 200, 1200, 0.2, 0.9, 0.7, 0.4, 0.1), 0, 0.5), (air, 0, 1.0), (moan, 0, 0.6), (hymn(r, 0.55, [196.0, 293.7], "a", 0.03, 0.30), 0.02, 0.35))


def bell_land(r, v):
    # Aplasta: suelo que se parte y bronce ahogado contra la tierra
    clonk = mix((struck(r, 0.7, 156, PLATE, 0.16, 0.8), 0, 1.0), (struck(r, 0.5, 196, BELL, 0.10, 0.8), 0, 1.0))
    return lay((crack(r, 0.06, 3.5), 0, 0.5), (thump(0.7, 105, 30, 0.17), 0, 0.9), (burst(r, 0.4, 1700, 130, 0.08, 0.6), 0, 0.55), (clonk, 0, 0.95), (bone(r, 120), 0.03, 0.4), (rubble(r, 1.0, 44, 130, 700), 0.05, 0.70))


def bell_toll(r, v):
    # Tañido enorme: hum grave, tercera menor y batidos lentos; el badajo abre
    return lay((bronze(r, 2.1, 220, 0.62, 1.2, 0.0035), 0, 1.0), (bronze(r, 1.5, 440, 0.34, 0.8, 0.0025), 0.001, 0.50), (bronze(r, 1.6, 110.4, 0.5, 0.4), 0.002, 0.28),
               (thump(0.35, 130, 56, 0.09), 0, 0.45), (burst(r, 0.4, 2600, 260, 0.08), 0, 0.35), (crack(r, 0.025, 2.0), 0, 0.3))


def choir_cast(r, v):
    # Muchos toman aire a la vez y abren la boca: de la u a la a
    d = 1.3
    inh = bp(white(r, 0.26), 700, 4200) * bell(0.26, 0.7, 0.7, 1.5) * (1 + wander(r, 0.26, 40, 0.3))
    k = np.linspace(0, 1, n(d)) ** 0.6
    sing = voices(r, d, [130.8, 196.0], "u", 0.12) * (1 - k) + voices(r, d, [130.8, 196.0, 261.6], "a", 0.10) * k
    return lay((inh, 0, 0.5), (sing * decay(d, 0.50, 0.12), 0.10, 1.0), (bronze(r, 1.0, 261.6, 0.22, 0.6), 0.0, 0.35), (thump(0.4, 100, 50, 0.10), 0.0, 0.7))


def choir_wave(r, v):
    """Onda del Coro: do, mi y sol afinados. El juego la transporta con DawnChoir.KEYS."""
    d = 1.35
    t = tt(d)
    sing = np.zeros(len(t))
    for f, g in ((130.81, 0.8), (196.0, 0.7), (261.63, 1.0), (329.63, 0.9), (392.0, 0.8), (523.25, 0.45)):
        for _ in range(3):
            vib = 1 + 0.0035 * np.sin(TAU * r.uniform(4.6, 5.6) * t + r.uniform(0, TAU)) + r.uniform(-0.002, 0.002)
            # El tercer y quinto armónico de mi y sol caen fuera del acorde: casi callados
            root = f in (130.81, 261.63, 523.25)
            for k in range(1, 11):
                sing += osc(f * vib * k, phase=r.uniform(0, TAU)) * g / k * (1.0 if root or k in (1, 2, 4, 8) else 0.12) * (k not in (7, 9))
    sing = sing / 12 + white(r, d) * 0.06
    sing = sum(sweep_bp(sing, fo, 4.0) * g for fo, g in ((680, 1.0), (1080, 0.6), (2500, 0.15))) + lp(sing, 420) * 0.5
    ring = modes(r, d, [261.63, 523.25, 784.0, 1046.5], [0.5, 0.36, 0.22, 0.12], [0.7, 1.0, 0.5, 0.3], 0.0015)
    puff = burst(r, 0.22, 2400, 300, 0.035)
    return lay((sing * decay(d, 0.42, 0.018), 0, 1.0), (ring, 0, 0.38), (puff, 0, 0.35), (modes(r, 0.35, [65.4, 130.8], [0.09, 0.07]), 0, 0.7), warm=0.6)


# --- Mago ----------------------------------------------------------------------------


def bolt(r, v):
    # Tapón de aire que salta y una astilla de cristal que se va
    return lay((crack(r, 0.03, 3.0), 0, 0.65), (struck(r, 0.22, 640 + 45 * v, GLASS, 0.035, 0.5, 0.02), 0, 0.50), (thump(0.16, 300, 85, 0.035), 0, 0.95),
               (whoosh(r, 0.32, 380, 2300, 0.14, 1.3, 0.5, 0.4, 0.3), 0.004, 0.75), (burst(r, 0.16, 2800, 500, 0.03), 0, 0.5))


def bolt_split(r, v):
    # Doble rebote cristalino y aéreo: dos chispazos amortiguados separados y cola de viento breve
    a = dip(lp(struck(r, 0.22, 680 + 35 * v, GLASS, 0.030, 0.38, 0.05), 3200), 4200, 0.85, -7.0)
    b = dip(lp(struck(r, 0.24, 540 + 30 * v, GLASS, 0.035, 0.38, 0.05), 3000), 4200, 0.85, -7.0)
    zip_air = whoosh(r, 0.30, 420, 1900, 0.22, 1.1, 0.3, 0.35, 0.12)
    return soft_edges(lay((a, 0, 0.75), (b, 0.058, 0.68), (zip_air, 0.01, 0.65),
                          (thump(0.12, 260, 115, 0.03), 0, 0.60), (burst(r, 0.18, 2200, 480, 0.04), 0.055, 0.45)), 0.004, 0.025)


def nova(r, v):
    # Impulso gravitatorio grave + chasquido metálico/astral (sin barrido láser agudo)
    d = 0.95
    grav = abyss(r, d, 115, 42, 0.26, 0.25)
    press = whoosh(r, 0.78, 85, 460, 0.14, 0.9, 1.0, 0.35, 0.0)
    snap_metal = dip(lp(struck(r, 0.55, 235 + 16 * v, STEEL, 0.12, 0.42, 0.03), 3000), 3800, 0.9, -7.0)
    astral = dip(lp(struck(r, 0.65, 348 + 18 * v, GLASS, 0.14, 0.38, 0.04), 2800), 4000, 0.9, -7.5)
    shatter = damped_shards(r, 0.55, 10, 520, 1350, 0.022)
    return lay((crack(r, 0.038, 3.0), 0, 0.50), (thump(0.45, 155, 44, 0.12), 0, 1.0), (grav, 0, 0.75),
               (press, 0.008, 0.95), (snap_metal, 0, 0.68), (astral, 0.015, 0.50), (shatter, 0.04, 0.22))


def nova_back(r, v):
    # Lo mismo al revés: se contrae y se cierra con un chasquido
    d = 0.34
    return lay((thump(0.16, 95, 150, 0.05), 0, 0.7), (suck(r, d, 180, 2400, 1.1, 1.0), 0, 1.0), (rev(struck(r, d, 330, GLASS, 0.10, 0.5)), 0, 0.40), (click(r, 0.012, 500, 4000), 0, 0.45),
               (crack(r, 0.03, 3.0), d, 0.6), (thump(0.25, 210, 55, 0.06), d, 0.9))


def meteor(r, v):
    # Prende allá arriba y baja rugiendo: 0,75 s hasta el suelo
    d = 0.80
    roar = sweep_bp(pink(r, d, 0.6), curve(d, (0, 420), (0.7, 700), (1, 1100)) * (1 + wander(r, d, 30, 0.22)), 0.9) * swell(d, 1.2, 0.05) * (1 + wander(r, d, 40, 0.4))
    scream = sweep_bp(white(r, d), curve(d, (0, 2300), (1, 850)) * (1 + wander(r, d, 18, 0.05)), 5.0) * swell(d, 1.6, 0.05)
    return lay((burst(r, 0.3, 2600, 260, 0.06), 0, 0.65), (fire(r, 0.8, 0.30), 0, 0.65), (thump(0.25, 140, 60, 0.06), 0, 0.6), (roar, 0, 1.0), (scream, 0, 0.35), (abyss(r, d, 38, 62, 2.0, 0.4) * swell(d, 1.0, 0.05), 0, 0.6))


def meteor_land(r, v):
    return lay((crack(r, 0.07, 5.0), 0, 0.55), (thump(1.1, 105, 27, 0.32), 0, 1.0), (burst(r, 1.2, 2600, 90, 0.28, 0.7), 0, 1.0), (burst(r, 0.6, 1100, 160, 0.16), 0.08, 0.7),
               (fire(r, 1.6, 0.50), 0.04, 0.80), (rubble(r, 1.2, 34, 110, 700), 0.05, 0.50), (struck(r, 0.3, 190, WOOD, 0.05, 0.8, 0.1), 0.0, 0.4))


def meteor_crater(r, v):
    # Cráter humeante: cama grave de viento/calor en 150-400 Hz, brasas suaves y agudos 4-8 kHz recortados
    d = 1.55
    bed = sweep_bp(pink(r, d, 0.72), 240 * (1 + wander(r, d, 4.5, 0.30)), 0.95) * (0.65 + wander(r, d, 6.0, 0.35)) * decay(d, 0.60, 0.015)
    warm_fire = lp(fire(r, d, 0.52, 0.9), 2600)
    embers = lp(crackle(r, d, 32, 420, 2600, 0.0045), 2800) * decay(d, 0.55, 0.010)
    raw = lay((thump(0.45, 125, 48, 0.14), 0, 0.85), (bed, 0, 1.0), (warm_fire, 0, 0.72),
              (embers, 0.02, 0.35), (gurgle(r, 1.1, 7, 75, 165), 0.06, 0.32))
    return lp(dip(raw, 5200.0, 1.0, -10.0), 3400, 2)


def blizzard(r, v):
    # Un crujido de lago helado abre paso al viento, que aúlla en dos gargantas (aspereza 2-5 kHz domada)
    d = 1.6
    wind = sum(sweep_bp(pink(r, d, 0.45), f * (1 + wander(r, d, 5, 0.32)), q) * (0.6 + wander(r, d, 6, 0.4)) * g for f, q, g in ((390, 4.2, 1.0), (710, 5.2, 0.65), (1650, 1.4, 0.22)))
    ice = lp(struck(r, 0.25, 165, WOOD, 0.035, 0.80, 0.08), 2600) + lp(crackle(r, 0.25, 180, 600, 3600, 0.003), 3400) * decay(0.25, 0.05) * 0.65
    raw = lay((ice, 0, 0.90), (crack(r, 0.035, 2.6), 0, 0.45), (thump(0.32, 120, 48, 0.075), 0, 0.82),
              (wind * bell(d, 0.22, 0.5, 1.6), 0, 1.0), (damped_shards(r, 1.0, 14, 620, 1500, 0.018, 0.9), 0.10, 0.18),
              (lp(crackle(r, 0.85, 45, 900, 3400), 3200), 0.1, 0.14))
    return dip(raw, 3400.0, 0.9, -7.0)


def blizzard_tick(r, v):
    # Ráfaga helada con granizo menudo y cola de viento frío, sin clics en los bordes
    d = 0.38
    gust = sweep_bp(pink(r, d, 0.45), curve(d, (0, 520 + 60 * v), (0.35, 980), (1, 420)) * (1 + wander(r, d, 14, 0.28)), 1.6) * bell(d, 0.20, 0.7, 1.7)
    sleet = lp(crackle(r, 0.26, 95, 900, 3800, 0.0022), 3400) * decay(0.26, 0.075, 0.006)
    frost_chip = dip(lp(struck(r, 0.16, 460 + 55 * v, GLASS, 0.018, 0.35, 0.06), 2800), 4000, 0.85, -7.0)
    return soft_edges(lay((gust, 0, 0.92), (sleet, 0.008, 0.50), (frost_chip, 0.01, 0.32), (thump(0.10, 145, 80, 0.025), 0, 0.35)), 0.006, 0.028)


def blizzard_freeze(r, v):
    # El hielo se cierra: crujidos secos de hielo grueso con inarmónicos amortiguados (sin campanillas)
    c1 = lp(bone(r, 240), 2800)
    c2 = lp(bone(r, 310), 2800)
    c3 = lp(bone(r, 380), 2800)
    lock = sweep_bp(struck(r, 0.36, 440 + 25 * v, GLASS, 0.048, 0.35, 0.06), curve(0.36, (0, 2600), (1, 650)), 0.8, "low")
    raw = lay((c1, 0, 0.75), (c2, 0.055, 0.65), (c3, 0.095, 0.82),
              (lp(crackle(r, 0.24, 170, 700, 3600, 0.003), 3200), 0, 0.50), (lock, 0.09, 0.55), (thump(0.18, 175, 72, 0.042), 0.09, 0.78))
    return dip(raw, 4000.0, 0.9, -7.5)


def blink(r, v):
    # El cuerpo se parte en tres láminas, hueco, y reaparece con un golpe de aire
    cut = [(dip(lp(struck(r, 0.14, f, GLASS, 0.020, 0.42, 0.04), 3200), 4200, 0.85, -6.5), at, g) for f, at, g in ((860, 0.0, 0.6), (720, 0.028, 0.5), (600, 0.054, 0.45))]
    return lay(*cut, (click(r, 0.006, 1200, 5000), 0, 0.45), (suck(r, 0.15, 280, 2100, 1.4, 0.9), 0, 0.75), (thump(0.22, 240, 60, 0.045), 0.155, 1.0),
               (burst(r, 0.25, 2400, 280, 0.045), 0.155, 0.75), (damped_shards(r, 0.25, 6, 750, 1700), 0.17, 0.15))


def blink_return(r, v):
    # Aire invertido que tira desde el primer instante y golpe seco al encajar (sin boing ni silencio inicial)
    d = 0.22
    rev_air = rev(burst(r, d, 2200, 260, 0.11, 0.45, 0.85))
    pull = rev(whoosh(r, d, 240, 1400, 0.30, 1.0, 0.55, 0.35, 0.0))
    start_air = burst(r, 0.09, 1300, 380, 0.035, 0.5, 0.9)
    frame = dip(lp(struck(r, 0.32, 340, GLASS, 0.065, 0.36, 0.05), 2600), 4000, 0.85, -7.0)
    return soft_edges(lay((start_air, 0, 0.55), (rev_air, 0, 0.88), (pull, 0, 0.80), (thump(0.20, 220, 68, 0.045), d - 0.01, 1.0),
                          (bone(r, 200), d - 0.01, 0.72), (burst(r, 0.16, 1800, 240, 0.032), d - 0.01, 0.62), (frame, d, 0.48)), 0.003, 0.025)


def blink_shatter(r, v):
    # Un espejo entero: rotura con cuerpo hueco y lluvia larga en dos oleadas (sin campanillas punzantes)
    pane = sweep_bp(struck(r, 0.44, 285 + 18 * v, GLASS, 0.085, 0.46, 0.05), curve(0.44, (0, 2600), (1, 650)), 0.8, "low")
    raw = lay((crack(r, 0.042, 3.4), 0, 0.72), (pane, 0, 0.82), (thump(0.32, 165, 48, 0.08), 0, 0.82),
              (damped_shards(r, 0.85, 34, 420, 1700, 0.028, 1.3), 0.01, 0.68),
              (damped_shards(r, 0.65, 18, 300, 880, 0.030, 1.0), 0.16, 0.52),
              (whoosh(r, 0.45, 220, 950, 0.25, 1.0, 0.5, 0.3, 0.0), 0.02, 0.42))
    return dip(raw, 4200.0, 0.9, -7.5)


def singularity(r, v):
    # El espacio se hunde: capas irregulares de succión grave orgánica y micro-estallidos de Q bajo (sin LFO periódico)
    d = 1.9
    beat = np.zeros(n(d))
    at, gap = 0.0, 0.36
    while at < d - 0.3:
        p = thump(0.28, 90 * r.uniform(0.92, 1.08), 34, 0.075)
        i = int(at * SR)
        beat[i:i + len(p)] += p[:len(beat) - i] * (1 - 0.32 * at / d)
        at += gap * r.uniform(0.88, 1.14)
        gap *= 0.82 if gap > 0.14 else 1.0
    # Dos capas asíncronas de succión grave orgánica con Q bajo
    suck_lo = sweep_bp(pink(r, d, 0.72), curve(d, (0, 140), (0.55, 290), (1, 95)) * (1 + wander(r, d, 4.2, 0.38)), 1.05) * bell(d, 0.35, 0.6, 1.5)
    suck_mid = sweep_bp(pink(r, d, 0.55), curve(d, (0, 480), (0.4, 210), (1, 340)) * (1 + wander(r, d, 6.5, 0.42)), 1.25) * bell(d, 0.48, 0.8, 1.3)
    # Micro-estallidos irregulares de Q bajo (espacio que cruje)
    micro = grains(r, d * 0.85, 16, lambda q: sweep_bp(pink(q, 0.09, 0.5), q.uniform(160, 720), 1.1) * decay(0.09, 0.025, 0.004) * 2.2, 1.2, 0.6)
    drone = lp(abyss(r, d, 110, 42, 0.75, 0.25), 520)
    return lay((beat, 0, 1.0), (suck_lo, 0, 0.85), (suck_mid, 0.05, 0.62), (drone, 0, 0.58),
               (micro, 0.04, 0.42), (burst(r, 0.32, 1400, 160, 0.06, 0.55), 0, 0.48))


def singularity_tick(r, v):
    # Tirón gravitatorio hacia dentro con cuerpo en 100-250 Hz, succión orgánica y cola corta
    d = 0.46
    inward = rev(burst(r, 0.16, 950, 160, 0.06, 0.55, 0.9))
    pull = sweep_bp(pink(r, d, 0.65), curve(d, (0, 260), (0.65, 130), (1, 88)) * (1 + wander(r, d, 12, 0.22)), 1.2) * bell(d, 0.34, 0.8, 1.8)
    crumble = grains(r, 0.28, 6, lambda q: sweep_bp(pink(q, 0.05, 0.5), q.uniform(220, 650), 1.1) * decay(0.05, 0.015, 0.003) * 2.0, 1.1, 0.8)
    return soft_edges(lay((inward, 0, 0.75), (thump(0.24, 170, 58, 0.075), 0.12, 0.88), (abyss(r, d, 108 + 10 * v, 42, 0.14, 0.22), 0.02, 0.85), (pull, 0, 0.78), (crumble, 0.08, 0.35)), 0.006, 0.032)


def singularity_implode(r, v):
    # Todo cabe en un punto: chasquido, sub que se cae y cristal que vuelve hacia dentro
    d = 0.5
    return lay((crack(r, 0.08, 6.0), 0, 0.9), (abyss(r, 1.4, 170, 24, 0.40, 0.5), 0, 1.0), (burst(r, 0.7, 3200, 90, 0.12, 0.5), 0, 0.8), (suck(r, d, 260, 2400, 1.4, 1.4), 0.10, 0.45), (rev(damped_shards(r, d, 22, 460, 1500, 0.026)), 0.10, 0.25), (crack(r, 0.03, 3.0), 0.10 + d, 0.35), (thump(0.4, 120, 34, 0.10), 0.10 + d, 0.6))


def prism(r, v):
    # Tres lentes encajan, la luz se junta y el haz arranca con cuerpo metálico frotado
    lens = [(dip(lp(struck(r, 0.12, f, STEEL, 0.02, 0.42), 3000), 4000, 0.8, -6.0), at, 0.45) for f, at in ((380, 0.0), (470, 0.055), (580, 0.11))]
    d = 1.35
    beam = bowed_metal(r, d, [110.0, 165.0, 247.5, 370.0], [1.0, 0.65, 0.35, 0.18], 0.30)
    air = sweep_bp(pink(r, d, 0.45), 950 * (1 + wander(r, d, 16, 0.20)), 1.4) * (0.6 + wander(r, d, 22, 0.35))
    e = decay(d, 0.50, 0.015)
    return lay(*lens, (suck(r, 0.17, 360, 2400, 1.4, 0.8), 0, 0.55), (crack(r, 0.045, 3.6), 0.175, 0.75), (thump(0.6, 155, 42, 0.15), 0.175, 1.0),
               (burst(r, 0.5, 3600, 280, 0.09), 0.175, 0.65), (beam * e, 0.18, 0.85), (air * e, 0.18, 0.38))


def prism_tick(r, v):
    # Tramo de haz: metal/cuerda grave frotada con saturación suave (sin sierra/FM cruda)
    d = 0.72
    e = bell(d, 0.24, 0.8, 1.6)
    base = 98.0 + 4.0 * v
    bow = bowed_metal(r, d, [base, base * 1.5, base * 2.32, base * 3.16], [1.0, 0.65, 0.30, 0.16], 0.32)
    halo = sweep_bp(pink(r, d, 0.50), 580 * (1 + wander(r, d, 6.5, 0.18)), 1.6)
    return soft_edges(lay((bow * e, 0, 1.0), (halo * e, 0, 0.45), (thump(0.22, 130, 72, 0.07), 0, 0.35)), 0.012, 0.045)


def twin(r, v):
    """Uno a la izquierda y su reflejo a la derecha: la misma voz, dos cuerpos (cristal amortiguado, sin campanillas)."""
    def self_(q, k):
        body = sweep_bp(struck(q, 0.52, 260 * k, GLASS, 0.09, 0.36, 0.05), curve(0.52, (0, 2400), (1, 650)), 0.8, "low")
        raw = lay((body, 0, 0.58), (thump(0.26, 165 * k, 60 * k, 0.065), 0, 0.92),
                  (sweep_bp(pink(q, 0.48, 0.50), curve(0.48, (0, 1200 * k), (1, 360 * k)), 1.6) * decay(0.48, 0.12, 0.005), 0, 0.72),
                  (hymn(q, 0.58, [196 * k], "u", 0.02, 0.16, 0.45), 0.01, 0.48))
        return dip(raw, 4000.0, 0.9, -7.5)
    a, b = self_(r, 1.0), self_(r, 0.84)
    at = 0.19
    left, right = mix((a, 0, 1.0), (b, at, 0.32)), mix((a, 0, 0.35), (b, at, 0.9))
    return room(r, left, 0.5, 0.22, 2800)[:, :1] * [1, 0] + room(r, right, 0.5, 0.22, 2800)[:, :1] * [0, 1]


def brittle(r, v):
    # El muerto helado revienta: estallido corto y seco de escarcha (rápido, sin cascada larga)
    snap = sweep_bp(struck(r, 0.18, 430 + 25 * v, GLASS, 0.022, 0.34, 0.07), curve(0.18, (0, 2500), (1, 650)), 0.8, "low")
    frost_puff = lp(crackle(r, 0.24, 220, 800, 3200, 0.0020), 3100) * decay(0.24, 0.055, 0.002)
    raw = lay((crack(r, 0.022, 2.8), 0, 0.60), (lp(bone(r, 360), 2600), 0, 0.78), (snap, 0, 0.58),
              (frost_puff, 0.005, 0.72), (thump(0.14, 220, 86, 0.032), 0, 0.80))
    return soft_edges(dip(raw, 4100.0, 0.9, -7.5), 0.002, 0.020)


# --- Brujo ---------------------------------------------------------------------------


def lance(r, v):
    # Lanza que sale de la carne del aire: rasga arriba, ruge abajo y nada en medio
    throat = growl(r, 0.55, 96 - 6 * v, 44, 1.0, 1.6) * decay(0.55, 0.16, 0.003)
    return lay((tear(r, 0.20, 700, 3000), 0, 0.90), (throat, 0, 1.0), (thump(0.3, 120, 34, 0.08), 0, 0.7), (dusk(r, 0.24, [92.5, 98.0, 138.6]), 0, 0.70), (whoosh(r, 0.45, 90, 420, 0.2, 1.6, 1.0, 0.6, 0.0), 0.01, 0.5), (flesh(r, 0.12, 0.9), 0, 0.5))


def lance_hit(r, v):
    # Punzada oscura en carne: golpe con peso en 110-240 Hz, ráfaga húmeda de Q bajo y succión breve
    d = 0.36
    pierce = wet_burst(r, 0.20, 150, 1300, 0.85)
    void_tail = sweep_bp(pink(r, 0.22, 0.6), curve(0.22, (0, 240), (1, 780)), 1.2) * bell(0.22, 0.55, 0.9, 1.8)
    return soft_edges(lay((thump(0.22, 165, 52, 0.055), 0, 0.95), (pierce, 0, 0.88), (bone(r, 215), 0.006, 0.35), (void_tail, 0.10, 0.55)), 0.005, 0.025)


def entropy(r, v):
    # Todo alrededor se pudre a la vez: rugido hondo, bocas y un golpe que se arrastra
    d = 1.3
    return lay((thump(0.6, 118, 32, 0.16), 0, 1.0), (burst(r, 0.9, 1500, 120, 0.20, 0.6), 0, 0.85), (growl(r, 0.9, 74, 40, 0.9, 1.7) * decay(0.9, 0.28, 0.006), 0, 0.70), (whisper(r, d, 11) * bell(d, 0.25, 0.7, 1.3), 0, 0.45),
               (voices(r, 1.0, [103.8, 110.0, 155.6], "o", 0.3) * decay(1.0, 0.30, 0.03), 0.02, 0.40), (crackle(r, 0.7, 60, 300, 2200, 0.006) * decay(0.7, 0.2), 0.03, 0.30))


def agony(r, v):
    # Hierro al rojo contra la piel: golpe grave + ráfagas irregulares húmedas de Q bajo (sin squelch gomoso)
    sear = lp(bp(white(r, 0.55), 850, 3400) * decay(0.55, 0.14, 0.008) * (0.7 + wander(r, 0.55, 38, 0.5)), 3200)
    wet1 = wet_burst(r, 0.18, 160, 1300, 0.85)
    wet2 = wet_burst(r, 0.22, 130, 1050, 0.75)
    breath = sweep_bp(pink(r, 0.75, 0.5), 620 * (1 + wander(r, 0.75, 9, 0.25)), 1.6) * bell(0.75, 0.35, 0.8, 1.3)
    return lay((thump(0.28, 150, 48, 0.075), 0, 0.95), (wet1, 0, 0.82), (wet2, 0.11, 0.65),
               (sear, 0.01, 0.60), (lp(crackle(r, 0.48, 85, 550, 3000, 0.003), 3000) * decay(0.48, 0.13), 0.02, 0.35),
               (breath, 0.03, 0.55), (hymn(r, 0.65, [98.0, 103.8], "u", 0.05, 0.20, 0.28), 0.03, 0.40))


def agony_reap(r, v):
    # Cobro del estigma: tirón inmediato, succión breve y estallido seco que arranca el alma
    return lay((wet_burst(r, 0.09, 180, 1200, 0.65), 0, 0.55), (suck(r, 0.22, 220, 1500, 1.4, 1.1), 0, 0.72),
               (dusk(r, 0.24, [130.8, 138.6, 196.0], "u", 0.24), 0, 0.62), (bone(r, 180), 0.11, 0.85),
               (tear(r, 0.22, 340, 2100), 0.10, 0.82), (wet_burst(r, 0.20, 150, 1250, 0.85), 0.11, 0.75),
               (thump(0.34, 155, 40, 0.09), 0.11, 1.0))


def tentacle(r, v):
    # El suelo se raja y algo mojado se desenrosca hacia arriba (aspereza 2-5 kHz domada)
    d = 0.78
    slime = sweep_bp(pink(r, d, 0.58), curve(d, (0, 190), (0.65, 520), (1, 380)) * (1 + wander(r, d, 18, 0.38)), 1.8) * bell(d, 0.42, 0.8, 1.3)
    raw = lay((crack(r, 0.04, 2.2), 0, 0.45), (thump(0.42, 120, 38, 0.11), 0, 1.0), (lp(rubble(r, 0.5, 18, 120, 520), 2200), 0, 0.52),
              (slime, 0.07, 0.85), (gurgle(r, 0.85, 18, 85, 290), 0.08, 0.55),
              (growl(r, 0.62, 52, 86, 0.65, 1.5) * bell(0.62, 0.4, 0.8, 1.4), 0.10, 0.45), (wet_burst(r, 0.22, 140, 1100, 0.9), 0.48, 0.58))
    return dip(raw, 3300.0, 0.95, -7.0)


def tentacle_lash(r, v):
    # Latigazo carnoso con cuerpo 100-250 Hz, peso de músculo y cola húmeda corta
    whip = whoosh(r, 0.32, 150, 920, 0.24, 1.1, 0.85, 0.40, 0.0)
    slap = wet_burst(r, 0.24, 130, 1150, 0.95)
    body = sweep_bp(pink(r, 0.34, 0.68), curve(0.34, (0, 230), (1, 105)), 1.1) * decay(0.34, 0.09, 0.005)
    return soft_edges(lay((whip, 0, 0.82), (thump(0.24, 185, 58, 0.06), 0.025, 0.95), (slap, 0.025, 0.90), (body, 0.02, 0.68)), 0.005, 0.026)


def tentacle_sweep(r, v):
    slap = [(wet_burst(r, 0.15, 140, 1200, 0.9), at, g) for at, g in ((0.05, 0.65), (0.13, 0.78), (0.21, 0.92))]
    return lay((wet_burst(r, 0.10, 160, 1000, 0.6), 0, 0.5), (whoosh(r, 0.42, 150, 880, 0.36, 1.2, 1.0, 0.5, 0.0), 0, 0.9), *slap,
               (thump(0.22, 140, 48, 0.06), 0.05, 0.8), (thump(0.25, 120, 40, 0.06), 0.21, 0.9), (gurgle(r, 0.35, 8, 100, 280), 0.1, 0.3))


def debt(r, v):
    # Pergamino, tres trazos de pluma y sello unidos por una tensión ascendente en el mismo espacio
    paper = lp(grains(r, 0.18, 30, lambda q: bp(white(q, 0.022), 600, 3200) * decay(0.022, 0.005) * 2.6, 1.0, 0.3), 3200)
    pen = [(lp(sweep_bp(pink(r, d, 0.35), 1150 * k * (1 + wander(r, d, 45, 0.30)), 1.6), 3000) * bell(d, 0.4, 0.7, 0.9), at, 0.42)
           for d, at, k in ((0.08, 0.13, 1.0), (0.06, 0.22, 1.20), (0.10, 0.29, 0.88))]
    # Transición ascendente (aire grave + suspiro sombrío) que enlaza el pergamino con el sello a 0,40 s
    rise = sweep_bp(pink(r, 0.42, 0.60), curve(0.42, (0, 140), (0.75, 420), (1, 780)) * (1 + wander(r, 0.42, 16, 0.15)), 1.2) * swell(0.42, 1.2, 0.03)
    dread = dusk(r, 0.40, [87.3, 92.5], "o", 0.22)
    return lay((paper, 0, 0.62), (thump(0.14, 175, 85, 0.035), 0, 0.48), *pen, (rise, 0.01, 0.75), (dread, 0.02, 0.52),
               (thump(0.40, 130, 40, 0.10), 0.40, 1.0), (bone(r, 150), 0.40, 0.72), (wet_burst(r, 0.14, 140, 1100, 0.8), 0.405, 0.58),
               (hymn(r, 0.55, [87.3, 92.5], "o", 0.02, 0.17, 0.28), 0.41, 0.50))


def debt_pay(r, v):
    # Cobro: el sello revienta, caen monedas de hierro y algo se lo traga (aspereza 2-5 kHz domada)
    coins = lp(grains(r, 0.55, 18, lambda q: struck(q, 0.14, q.uniform(520, 1050), PLATE, 0.026, 0.45, 0.06), 1.3, 0.8), 3200)
    raw = lay((crack(r, 0.045, 3.4), 0, 0.65), (thump(0.6, 140, 35, 0.15), 0, 1.0), (burst(r, 0.5, 2100, 140, 0.11, 0.55), 0, 0.8),
              (coins, 0.03, 0.48), (tear(r, 0.18, 360, 1700), 0, 0.4), (suck(r, 0.38, 170, 1300, 1.5, 1.4), 0.32, 0.55),
              (bone(r, 170), 0.71, 0.55), (thump(0.22, 115, 46, 0.055), 0.71, 0.62))
    return dip(raw, 3300.0, 0.9, -6.5)


def avatar(r, v):
    # Huesos que se recolocan, garganta que se agranda y dos aletazos (subgrave controlado)
    pops = [(bone(r, 280 - 26 * i), at, 0.60) for i, at in enumerate((0.0, 0.15, 0.26, 0.34, 0.40))]
    flap = [(whoosh(r, 0.34, 80, 440, 0.32, 0.8, 0.9, 0.5, 0.0), at, g) for at, g in ((0.62, 0.8), (0.98, 0.6))]
    raw = lay(*pops, (tear(r, 0.45, 280, 1500), 0.02, 0.40), (abyss(r, 1.85, 42, 58, 0.85, 0.45), 0, 0.55),
              (dusk(r, 0.46, [73.4, 110.0, 116.5]), 0, 0.52), (growl(r, 1.2, 92, 42, 1.0, 1.8) * decay(1.2, 0.42, 0.01), 0.45, 1.0),
              (thump(0.55, 125, 36, 0.15), 0.45, 0.90), (burst(r, 0.6, 1800, 120, 0.14), 0.45, 0.60), *flap,
              (whisper(r, 0.9, 10) * bell(0.9, 0.3, 1, 1), 0.7, 0.22))
    return shelf_lo(raw, 72.0, -5.0)


def avatar_tick(r, v):
    # Doble latido cavernoso y sorbo oscuro con cola profunda, sin clics
    d = 0.42
    sip = sweep_bp(pink(r, 0.28, 0.62), curve(0.28, (0, 190), (0.7, 560), (1, 320)), 1.4) * bell(0.28, 0.45, 0.8, 1.6)
    hollow = lp(voices(r, d, [73.4, 110.0], "u", 0.30) * decay(d, 0.14, 0.015), 750)
    return soft_edges(lay((thump(0.20, 96, 46, 0.055), 0, 0.95), (thump(0.18, 84, 42, 0.05), 0.145, 0.68), (sip, 0.02, 0.58), (hollow, 0.01, 0.42)), 0.008, 0.032)


def avatar_rip(r, v):
    # Ráfaga de tres zarpazos bien escalonados (0, 95, 190 ms) con siseo y gruñido
    claws = [(tear(r, 0.12, 480 + 80 * i, 2400 - 120 * i), 0.095 * i, 0.82) for i in range(3)]
    wips = [(whoosh(r, 0.16, 280 + 40 * i, 1500, 0.22, 1.1, 0.45, 0.35, 0.18), 0.095 * i, 0.65) for i in range(3)]
    shred = wet_burst(r, 0.22, 150, 1300, 0.85)
    snarl = growl(r, 0.44, 125, 65, 0.85, 1.30) * decay(0.44, 0.15, 0.008)
    return soft_edges(lay(*claws, *wips, (shred, 0.18, 0.82), (thump(0.18, 150, 56, 0.045), 0.19, 0.78), (snarl, 0.02, 0.58)), 0.005, 0.028)


def avatar_end(r, v):
    # Se desinfla: último aliento y las alas hechas ceniza
    d = 0.9
    out = sweep_bp(pink(r, d, 0.4), curve(d, (0, 1300), (1, 210)) * (1 + wander(r, d, 14, 0.25)), 1.6) * decay(d, 0.22, 0.006)
    return lay((thump(0.3, 100, 36, 0.08), 0, 0.8), (out, 0, 0.9), (growl(r, 0.6, 70, 30, 0.8, 1.6) * decay(0.6, 0.18, 0.005), 0, 0.55), (whisper(r, d, 8, 1.3) * decay(d, 0.3, 0.02), 0, 0.35), (crackle(r, 0.7, 45, 500, 3000, 0.004) * decay(0.7, 0.25), 0.05, 0.25))


def maw(r, v):
    # La tierra abre la boca: piedra que se rasga y una inspiración enorme hasta el primer mordisco (0,70 s)
    d = 0.70
    inhale = suck(r, d, 90, 900, 1.6, 0.9) + growl(r, d, 38, 74, 1.0, 2.0) * swell(d, 0.8) * 0.8
    return lay((crack(r, 0.06, 3.0), 0, 0.55), (thump(0.6, 100, 28, 0.16), 0, 1.0), (rubble(r, 0.6, 26, 110, 520), 0, 0.55), (tear(r, 0.40, 220, 1100), 0.02, 0.60), (inhale, 0, 1.0), (gurgle(r, 0.65, 16, 60, 210), 0.05, 0.45), (dusk(r, d, [65.4, 69.3, 98.0]), 0, 0.40))


def maw_bite(r, v):
    # Dos quijadas de hueso: clac, clac... y lo mojado que queda en medio
    return lay((bone(r, 150 + 8 * v), 0, 1.0), (struck(r, 0.16, 310, WOOD, 0.03, 0.8, 0.05), 0, 0.6), (bone(r, 215), 0.062, 0.95), (crack(r, 0.03, 3.0), 0, 0.4), (thump(0.35, 120, 34, 0.08), 0, 0.75), (thump(0.2, 105, 45, 0.05), 0.062, 0.6),
               (flesh(r, 0.26, 1.0), 0.065, 0.85), (tear(r, 0.22, 280, 1700), 0.075, 0.60), (gurgle(r, 0.35, 9, 90, 260), 0.14, 0.45))


def seam(r, v):
    # Costura que salta puntada a puntada y herida que se abre: ráfagas húmedas de Q bajo + golpe grave
    pops, at = [], 0.0
    for i in range(5):
        snap = mix((click(r, 0.007, 500, 2800), 0, 0.7), (wet_burst(r, 0.065, 180, 1200, 0.65), 0, 0.9), (thump(0.055, 210 - 14 * i, 95, 0.016), 0, 0.65))
        pops.append((snap, at, 0.58 + 0.06 * i))
        at += 0.072 - 0.006 * i
    return lay(*pops, (tear(r, 0.36, 260, 1650), at - 0.02, 0.85), (wet_burst(r, 0.28, 130, 1150, 0.95), at, 0.85),
               (thump(0.36, 135, 42, 0.095), at, 1.0), (thump(0.12, 170, 88, 0.03), 0, 0.52), (hymn(r, 0.52, [116.5, 123.5], "o", 0.03, 0.15, 0.35), at, 0.30))


def tithe(r, v):
    # Un corazón ajeno: pum-pum, y el sorbo que se lleva la sangre
    lub = lambda: lay((thump(0.24, 92, 36, 0.07), 0, 1.0), (flesh(r, 0.09, 0.4), 0, 0.35))
    sip = suck(r, 0.36, 240, 1250, 4.0, 0.9)
    return lay((lub(), 0, 1.0), (lub(), 0.17, 0.75), (sip, 0.24, 0.65), (gurgle(r, 0.36, 12, 150, 480), 0.24, 0.45), (whisper(r, 0.5, 12) * bell(0.5, 0.4, 1, 1), 0.10, 0.22), (lub(), 0.64, 0.5))


# --- Compartidos: pociones, bombas, cofres, santuarios y jefes -----------------------


def holy_smite(r, v):
    return lay((crack(r, 0.045, 3.5), 0, 0.7), (thump(0.35, 200, 58, 0.08), 0, 0.8), (burst(r, 0.4, 5000, 420, 0.08), 0, 0.55), (bronze(r, 1.0, 294, 0.28), 0.002, 1.0), (hymn(r, 0.6, [293.7], "o", 0.02, 0.18), 0.01, 0.35))


def cleric_heal(r, v):
    # Un cuenco de bronce rozado y un coro que suspira: calor, no campanillas
    warmth = sweep_bp(pink(r, 0.8, 0.5), curve(0.8, (0, 300), (0.4, 900), (1, 420)), 1.2) * bell(0.8, 0.3, 0.8, 1.4)
    return lay((bronze(r, 1.1, 174.6, 0.34, 0.35), 0, 0.7), (hymn(r, 1.0, [174.6, 261.6], "u", 0.06, 0.32, 0.25), 0, 0.9), (warmth, 0, 0.5), (thump(0.2, 120, 70, 0.05), 0, 0.4))


def mage_cast(r, v):
    return lay((click(r, 0.010, 700, 5000), 0, 0.5), (struck(r, 0.3, 440, GLASS, 0.06, 0.45), 0, 0.50), (thump(0.25, 200, 66, 0.06), 0, 0.9), (whoosh(r, 0.45, 260, 1500, 0.2, 1.2, 0.6, 0.4, 0.15), 0, 0.8))


def frost(r, v):
    # Escarcha que revienta: hielo grueso primero, polvo después
    return lay((crack(r, 0.04, 3.5), 0, 0.7), (struck(r, 0.35, 520, GLASS, 0.055, 0.6, 0.03), 0, 0.55), (crackle(r, 0.5, 190, 1000, 7000, 0.0028) * decay(0.5, 0.12), 0, 0.45), (shards(r, 0.5, 16, 800, 2500, 0.022), 0.01, 0.35), (thump(0.25, 160, 56, 0.06), 0, 0.85), (burst(r, 0.4, 5000, 900, 0.07), 0, 0.5))


def fire_blast(r, v):
    d = 1.0
    gust = whoosh(r, 0.50, 260, 2000, 0.13, 0.8, 0.5, 0.7, 0.0)
    return lay((crack(r, 0.04, 2.5), 0, 0.4), (thump(0.3, 150, 58, 0.07), 0, 0.6), (gust, 0, 0.9), (burst(r, 0.5, 2400, 240, 0.12), 0.11, 0.75), (fire(r, d, 0.20, 1.2), 0, 1.0), (burst(r, 0.4, 3000, 260, 0.08), 0, 0.5))


def warlock_curse(r, v):
    return lay((flesh(r, 0.12, 0.6), 0, 0.5), (thump(0.3, 125, 42, 0.08), 0, 0.9), (whisper(r, 0.7, 12) * bell(0.7, 0.2, 0.6, 1.3), 0, 0.65), (growl(r, 0.5, 86, 48, 0.8, 1.5) * decay(0.5, 0.15, 0.005), 0, 0.65))


def void_summon(r, v):
    # Algo respira al otro lado y empuja: crece 0,36 s y golpea (subgrave contenido)
    d = 0.36
    raw = lay((thump(0.28, 100, 46, 0.075), 0, 0.55), (dusk(r, d, [98.0, 103.8, 146.8]), 0, 0.78),
              (suck(r, d, 130, 1200, 1.4, 1.0), 0, 0.75), (abyss(r, 0.88, 125, 42, 0.22, 0.42), d, 0.85),
              (burst(r, 0.5, 1700, 140, 0.10), d, 0.62), (growl(r, 0.62, 66, 40, 0.8, 1.65) * decay(0.62, 0.19), d, 0.58))
    return shelf_lo(raw, 72.0, -5.0)


def prism_hum(r, v):
    # Zumbido de prisma con metal/cristal frotado y caída limpia sin corte brusco
    d = 0.95
    e = bell(d, 0.18, 0.8, 2.2)
    bow = bowed_metal(r, d, [165.0, 247.5, 370.0], [1.0, 0.55, 0.25], 0.22)
    glass = dip(lp(struck(r, 0.65, 440, GLASS, 0.11, 0.35, 0.04), 2600), 4000, 0.85, -7.0)
    air = sweep_bp(pink(r, d, 0.45), 780 * (1 + wander(r, d, 8, 0.18)), 1.5)
    return soft_edges(lay((bow * e, 0, 1.0), (air * e, 0, 0.38), (glass, 0, 0.35), (thump(0.18, 160, 82, 0.05), 0, 0.38)), 0.015, 0.060)


def old_bite(r, v):
    return lay((bone(r, 240), 0, 1.0), (bone(r, 330), 0.085, 1.0), (thump(0.18, 170, 60, 0.045), 0, 0.6), (flesh(r, 0.2, 1.0), 0.03, 0.9), (tear(r, 0.12, 500, 2000), 0.05, 0.5))


def old_toll(r, v):
    return lay((bronze(r, 1.6, 262, 0.46), 0, 1.0), (thump(0.3, 130, 58, 0.08), 0, 0.6))


def old_seam(r, v):
    # Desgarro húmedo de Q bajo + golpe grave, sin squelch gomoso
    return lay((wet_burst(r, 0.18, 150, 1350, 0.85), 0, 0.85), (tear(r, 0.24, 280, 1650), 0.14, 0.88),
               (wet_burst(r, 0.24, 130, 1100, 0.90), 0.15, 0.82), (thump(0.30, 145, 46, 0.08), 0.15, 0.95),
               (thump(0.12, 165, 82, 0.03), 0, 0.50), (growl(r, 0.42, 96, 52, 0.7, 1.4) * decay(0.42, 0.13), 0.04, 0.55))


def old_tithe(r, v):
    return lay((thump(0.24, 105, 42, 0.07), 0, 1.0), (thump(0.22, 90, 38, 0.06), 0.17, 0.8), (whisper(r, 0.6, 10) * bell(0.6, 0.3, 1, 1), 0.05, 0.4), (flesh(r, 0.1, 0.5), 0, 0.3))


def portal(r, v):
    # Grieta de portal arcano: succión invertida de aire + resonancia grave de arco + destello de bronce/cristal
    d = 0.88
    suck = whoosh(r, 0.28, 320, 1450, 0.7)[::-1] * bell(0.28, 0.8, 1.0, 2.2)
    bow = bowed_metal(r, 0.78, [110.0, 165.0, 220.0], [1.0, 0.55, 0.30], 0.25) * bell(0.78, 0.22, 1.2, 2.4)
    shimmer = dip(lp(struck(r, 0.58, 392.0, GLASS, 0.12, 0.36, 0.04), 2800), 4200, 0.9, -6.5)
    body = thump(0.32, 128, 48, 0.085)
    air = sweep_bp(pink(r, 0.72, 0.55), 540 * (1 + wander(r, 0.72, 6, 0.24)), 1.6) * bell(0.72, 0.25, 1.0, 2.0)
    raw = lay((suck, 0.0, 0.78), (body, 0.18, 0.95), (bow, 0.10, 0.88), (air, 0.14, 0.48), (shimmer, 0.20, 0.42))
    return soft_edges(shelf_lo(raw, 72.0, -4.0), 0.012, 0.055)


HALL = (0.8, 0.26, 3000)     # nave de piedra
STONE = (0.45, 0.18, 3200)
SHARED = (0.55, 0.24, 2800)  # espacio compartido para efectos en dos fases
CRYSTAL = (0.40, 0.18, 4200)
VOID = (0.75, 0.24, 1500)    # hondo y sin brillo
DRY_VOID = (0.32, 0.16, 1500)
DRY = (0.28, 0.14, 3000)     # cola corta natural, nunca seca de clic

SOUNDS = {
    # Clérigo
    "sk_aegis": (aegis, 2, {"loud": -13.0, "room": HALL}),
    "sk_aegis_nova": (aegis_nova, 1, {"loud": -13.0, "room": STONE}),
    "sk_hammer": (hammer, 2, {"loud": -13.0, "room": STONE}),
    "sk_hammer_hit": (hammer_hit, 2, {"loud": -12.5, "room": STONE}),
    "sk_judgment": (judgment, 1, {"loud": -14.0, "room": HALL}),
    "sk_judgment_land": (judgment_land, 2, {"loud": -11.5, "room": HALL}),
    "sk_judgment_small": (judgment_small, 2, {"loud": -14.0, "room": STONE}),
    "sk_sanctuary": (sanctuary, 1, {"loud": -13.0, "room": HALL}),
    "sk_sanctuary_tick": (sanctuary_tick, 3, {"loud": -17.0, "room": DRY}),
    "sk_sanctuary_end": (sanctuary_end, 1, {"loud": -16.5, "room": HALL}),
    "sk_guard": (guard, 2, {"loud": -13.0, "room": STONE}),
    "sk_guard_block": (guard_block, 2, {"loud": -12.0, "room": STONE}),
    "sk_chains": (chains, 1, {"loud": -13.0, "room": SHARED}),
    "sk_chains_tug": (chains_tug, 3, {"loud": -17.5, "room": DRY}),
    "sk_chains_rehook": (chains_rehook, 1, {"loud": -14.5, "room": STONE}),
    "sk_bell": (bell_fall, 1, {"loud": -13.0, "room": HALL}),
    "sk_bell_land": (bell_land, 1, {"loud": -11.0, "room": STONE}),
    "sk_bell_toll": (bell_toll, 2, {"loud": -11.0, "room": HALL}),
    "sk_choir": (choir_cast, 1, {"loud": -13.0, "room": HALL}),
    "sk_choir_wave": (choir_wave, 1, {"loud": -15.0, "room": HALL}),
    # Mago
    "sk_bolt": (bolt, 3, {"loud": -14.5, "room": CRYSTAL}),
    "sk_bolt_split": (bolt_split, 2, {"loud": -16.0, "room": DRY}),
    "sk_nova": (nova, 2, {"loud": -12.5, "room": STONE}),
    "sk_nova_back": (nova_back, 1, {"loud": -14.0, "room": CRYSTAL}),
    "sk_meteor": (meteor, 1, {"loud": -14.0, "room": STONE}),
    "sk_meteor_land": (meteor_land, 2, {"loud": -10.5, "room": STONE}),
    "sk_meteor_crater": (meteor_crater, 1, {"loud": -16.0, "room": STONE}),
    "sk_blizzard": (blizzard, 1, {"loud": -13.0, "room": CRYSTAL}),
    "sk_blizzard_tick": (blizzard_tick, 3, {"loud": -18.5, "room": DRY}),
    "sk_blizzard_freeze": (blizzard_freeze, 2, {"loud": -14.5, "room": CRYSTAL}),
    "sk_blink": (blink, 2, {"loud": -13.5, "room": CRYSTAL}),
    "sk_blink_return": (blink_return, 1, {"loud": -13.5, "room": CRYSTAL}),
    "sk_blink_shatter": (blink_shatter, 2, {"loud": -13.0, "room": CRYSTAL}),
    "sk_singularity": (singularity, 1, {"loud": -12.0, "room": VOID}),
    "sk_singularity_tick": (singularity_tick, 2, {"loud": -17.5, "room": DRY_VOID}),
    "sk_singularity_implode": (singularity_implode, 1, {"loud": -10.0, "room": STONE}),
    "sk_prism": (prism, 1, {"loud": -11.5, "room": CRYSTAL}),
    "sk_prism_tick": (prism_tick, 3, {"loud": -16.0, "room": CRYSTAL}),
    "sk_twin": (twin, 1, {"loud": -13.0}),
    "sk_brittle": (brittle, 2, {"loud": -14.5, "room": CRYSTAL}),
    # Brujo
    "sk_lance": (lance, 3, {"loud": -14.0, "room": VOID}),
    "sk_lance_hit": (lance_hit, 2, {"loud": -15.0, "room": DRY}),
    "sk_entropy": (entropy, 2, {"loud": -12.5, "room": VOID}),
    "sk_agony": (agony, 2, {"loud": -14.0, "room": STONE}),
    "sk_agony_reap": (agony_reap, 1, {"loud": -13.0, "room": STONE}),
    "sk_tentacle": (tentacle, 1, {"loud": -13.0, "room": VOID}),
    "sk_tentacle_lash": (tentacle_lash, 3, {"loud": -15.0, "room": DRY}),
    "sk_tentacle_sweep": (tentacle_sweep, 1, {"loud": -14.0, "room": STONE}),
    "sk_debt": (debt, 1, {"loud": -13.5, "room": SHARED}),
    "sk_debt_pay": (debt_pay, 1, {"loud": -12.0, "room": VOID}),
    "sk_avatar": (avatar, 1, {"loud": -10.5, "room": VOID}),
    "sk_avatar_tick": (avatar_tick, 2, {"loud": -18.5, "room": DRY_VOID}),
    "sk_avatar_rip": (avatar_rip, 2, {"loud": -13.5, "room": DRY}),
    "sk_avatar_end": (avatar_end, 1, {"loud": -15.0, "room": VOID}),
    "sk_maw": (maw, 1, {"loud": -11.0, "room": VOID}),
    "sk_maw_bite": (maw_bite, 3, {"loud": -11.0, "room": STONE}),
    "sk_seam": (seam, 1, {"loud": -13.5, "room": STONE}),
    "sk_tithe": (tithe, 1, {"loud": -13.0, "room": VOID}),
    # Compartidos
    "holy_smite": (holy_smite, 2, {"loud": -13.0, "room": HALL}),
    "cleric_heal": (cleric_heal, 1, {"loud": -15.0, "room": HALL}),
    "mage_cast": (mage_cast, 1, {"loud": -14.0, "room": CRYSTAL}),
    "frost": (frost, 2, {"loud": -14.0, "room": CRYSTAL}),
    "fire_blast": (fire_blast, 2, {"loud": -12.0, "room": STONE}),
    "warlock_curse": (warlock_curse, 1, {"loud": -14.0, "room": VOID}),
    "curse_seam": (old_seam, 1, {"loud": -14.0, "room": STONE}),
    "curse_tithe": (old_tithe, 1, {"loud": -14.0, "room": VOID}),
    "void_summon": (void_summon, 1, {"loud": -12.5, "room": VOID}),
    "prism_hum": (prism_hum, 1, {"loud": -15.5, "room": CRYSTAL}),
    "maw_bite": (old_bite, 1, {"loud": -13.0, "room": STONE}),
    "bell_toll": (old_toll, 1, {"loud": -12.0, "room": HALL}),
    "portal": (portal, 1, {"loud": -14.0, "room": HALL}),
}
