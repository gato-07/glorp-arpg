"""Armas cuerpo a cuerpo (atk_*), impactos (imp_*), capas de elemento (elem_*) y golpes comunes."""
from lab import *

import lab

K = (1.0, 0.93, 1.07)       # talla de cada variante: el mismo objeto, otro golpe


# --- Ladrillos propios ---------------------------------------------------------------

def thump(*a, **k):
    """El cuerpo grave, contenido: si manda él, todas las armas suenan a bombo y se pierde el material."""
    return lab.thump(*a, **k) * 0.58


def cut(r, dur, lo, hi, weight=0.5, edge=0.4, flutter=0.35, at=0.10):
    """Tajo de aire en tres planos: filo, cuerpo y estela rota. Llega ya rápido (el máximo, antes de 60 ms)."""
    front = min(0.85, at * 0.36 / dur)
    main = whoosh(r, dur, lo, hi, front, 1.1, weight, flutter, edge)
    wake = whoosh(r, dur * 0.8, lo * 0.6, hi * 0.45, 0.2, 0.8, weight * 0.6, flutter * 1.4, 0)
    puffs = grains(r, dur, 9, lambda q: burst(q, q.uniform(0.012, 0.035), hi * q.uniform(0.7, 1.5), lo * 1.5), 1.4, 1.2)
    snap = bp(white(r, 0.03), lo * 2, min(hi * 1.6, 9000)) * decay(0.03, 0.007, 0.0008)
    return mix((main, 0, 1.0), (wake, 0.028, 0.45), (puffs, 0.004, 0.22), (snap, 0, 0.7))


def chain(r, dur, count, base=1500, spread=1.3):
    """Eslabones que chocan: racimos de toques metálicos cortos."""
    def link(q):
        f = base * q.uniform(0.7, 1.6)
        return mix((struck(q, 0.09, f, PLATE, q.uniform(0.010, 0.026), 0.7, 0.05), 0, 0.5), (click(q, 0.003, 2000, 8000), 0, 0.25))
    return grains(r, dur, count, link, spread, 0.9)


def bones(r, dur, count, base=950, spread=1.2):
    return grains(r, dur, count, lambda q: struck(q, 0.05, base * q.uniform(0.7, 1.7), WOOD, q.uniform(0.005, 0.011), 0.8, 0.06)
                  + bp(white(q, 0.05), 900, 6000) * decay(0.05, 0.003) * 0.8, spread, 0.8)


def stones(r, dur, count, base=420, spread=1.8):
    """Cascotes: toques sordos, sin nota, cada vez más pequeños."""
    return grains(r, dur, count, lambda q: bp(white(q, 0.06), base * q.uniform(0.6, 1.4), base * q.uniform(4, 9)) * decay(0.06, q.uniform(0.004, 0.013), 0.0005) * 3
                  + struck(q, 0.06, base * q.uniform(0.9, 2.6), (1, 1.83, 2.71), 0.008, 0.7, 0.08) * 0.6, spread, 1.3)


def bubbles(r, dur, count, lo=300, hi=1300, spread=1.0):
    """Gotas y burbujas: nota corta que sube."""
    def drop(q):
        d = q.uniform(0.025, 0.06)
        f = q.uniform(lo, hi)
        return osc(curve(d, (0, f), (1, f * q.uniform(1.3, 1.9)))) * decay(d, d * 0.25, 0.002)
    return grains(r, dur, count, drop, spread, 0.7)


def splash(r, dur, bright=5000, size=1.0):
    """Agua o baba que revienta: cortina de gotas sobre una bofetada."""
    slap = burst(r, dur * 0.5, bright, 350, 0.018 * size, 0.35, 0.9)
    veil = bp(white(r, dur), 900, bright * 1.4) * decay(dur, dur * 0.20, 0.006) * np.clip(0.5 + wander(r, dur, 90, 0.9), 0, 2)
    return mix((slap, 0, 1.0), (veil, 0.008, 0.9), (bubbles(r, dur, int(16 * size)), 0.02, 0.35))


def ground(r, f0, f1, dur=0.4, dust=0.4):
    """El suelo recibe: chasquido, golpe hondo, segundo rebote y polvo."""
    return mix((click(r, 0.010, 500, 5000), 0, 0.8), (burst(r, 0.12, 2600, 160, 0.022, 0.6), 0, 1.0),
               (thump(dur, f0, f1, dur * 0.20, 0.028, 2.4), 0, 1.0), (thump(dur * 0.6, f0 * 0.8, f1, 0.04, 0.02, 2.0), 0.055, 0.3),
               (bp(pink(r, dur, 0.5), 250, 2200) * decay(dur, dur * 0.22, 0.02), 0.02, dust))


def cloth(r, dur, rate=26.0, lo=250, hi=2600):
    """Tela que restalla y ondea."""
    flap = np.clip(np.sin(TAU * rate * tt(dur) * (1 + wander(r, dur, 9, 0.12))), 0, 1) ** 2 + 0.2
    return bp(pink(r, dur, 0.4), lo, hi) * flap * decay(dur, dur * 0.3, 0.003) * 3


def scrape(r, dur, base, lo=1500, hi=7000):
    """Hoja que muerde el suelo: roce granulado que excita el metal."""
    grit = crackle(r, dur, 900, lo, hi, 0.0009) + bp(white(r, dur), lo, hi) * 0.4
    body = sum(sweep_bp(grit, base * m * (1 + wander(r, dur, 14, 0.02)), 22.0) * a for m, a in zip(STEEL[:4], (1, 0.8, 0.5, 0.3)))
    return (grit * 0.5 + body * 1.6) * bell(dur, 0.07, 0.7, 1.9)


def suck(r, dur, f0, f1):
    """Vacío: aire que se va hacia dentro; crece y se corta."""
    return sweep_bp(pink(r, dur, 0.6), curve(dur, (0, f0), (1, f1)), 2.4) * bell(dur, 0.72, 1.3, 0.7) * 2.2


# Materias: (Hz, cuánto dura, fuerza). Ruido que excita bandas anchas: suena a cosa, no a nota.
MEAT = ((165, 0.034, 1.0), (290, 0.026, 1.0), (560, 0.015, 0.7), (1300, 0.007, 0.45))
LEATHER = ((230, 0.020, 0.7), (480, 0.017, 1.0), (980, 0.011, 0.8), (2100, 0.005, 0.5))
BONE = ((260, 0.018, 0.8), (640, 0.012, 1.0), (1450, 0.008, 0.9), (2700, 0.004, 0.6))
WOODY = ((185, 0.030, 0.9), (370, 0.024, 1.0), (810, 0.012, 0.7), (1700, 0.005, 0.5))
MASS = ((120, 0.045, 1.0), (215, 0.034, 1.0), (410, 0.020, 0.7), (900, 0.008, 0.4))


def stuff(r, dur, matter, size=1.0):
    """Contacto con una materia: transitorio sucio y cada banda muriendo a su aire."""
    x = bp(white(r, dur), 400, 5000) * decay(dur, 0.003, 0.0002) * 1.6
    for hz, tau, g in matter:
        x += sweep_bp(pink(r, dur, 0.3), hz * size * r.uniform(0.92, 1.08), r.uniform(1.6, 2.6)) * decay(dur, tau * r.uniform(0.85, 1.2), 0.0006) * g * 4.0
    return drive(x, 1.5)


def clash(r, dur, base, table, tau, touches=4):
    """Choque de verdad: varios contactos en 30 ms, cada uno excitando el cuerpo de otra manera."""
    out = [(bp(white(r, 0.03), 700, 4200) * decay(0.03, 0.005, 0.0002), 0, 1.4)]
    for i in range(touches):
        at = 0.0 if i == 0 else r.uniform(0.003, 0.030)
        f = base * r.uniform(0.90, 1.12)
        out.append((struck(r, dur, f, table, tau * r.uniform(0.5, 1.0), 0.66, 0.06), at, 1.0 if i == 0 else r.uniform(0.3, 0.7)))
    grit = bp(white(r, dur), base * 1.2, min(base * 9, 4800)) * np.clip(wander(r, dur, 420, 1.6), 0, None) * decay(dur, min(tau, 0.022), 0.0005)
    return lp(mix(*out, (grit, 0, 1.3)), 6500, 1)


def slap(x, amount=0.2):
    """Reflexión corta: el golpe ocurre en un sitio."""
    return mix((x, 0, 1.0), (lp(x, 1900, 1), 0.031, amount), (lp(x, 1000, 1), 0.053, amount * 0.6))


# --- Tajo ligero ---------------------------------------------------------------------

def iron_blade(r, v):
    k = K[v]
    return mix((clash(r, 0.24, 430 * k, STEEL, 0.050, 4), 0, 1.0), (cut(r, 0.22, 420 * k, 2300 * k, 0.2, 0.1, at=0.08), 0, 0.42),
               (stuff(r, 0.10, LEATHER, k), 0, 0.45), (thump(0.10, 200 * k, 105, 0.024), 0, 0.35))


def cleaver(r, v):
    """Tajadera en dos tiempos: el tajo parte hueso y la carne cede después."""
    k = K[v]
    return mix((bones(r, 0.05, 7, 760 * k, 2.6), 0, 1.7), (stuff(r, 0.08, BONE, k), 0, 0.8), (clash(r, 0.10, 330 * k, PLATE, 0.016, 2), 0, 0.40), (thump(0.10, 170 * k, 85, 0.026), 0, 0.7),
               (flesh(r, 0.16, 2.4), 0.062, 1.15), (bubbles(r, 0.17, 9, 240, 620), 0.075, 0.45))


def claws(r, v):
    """Zarpazos sueltos, contables: cada uno rasga con su propio grano."""
    k = K[v]
    out = []
    at = 0.0
    for i in range(4):
        d = r.uniform(0.045, 0.060)
        rasp = bp(white(r, d), (900 + 260 * i) * k, (3000 + 450 * i) * k) * (np.clip(wander(r, d, 330, 1.7), 0, None) + 0.35) * decay(d, d * 0.24, 0.0015)
        out += [(norm(rasp), at, (1.0, 0.72, 0.58, 0.42)[i]), (norm(stuff(r, 0.05, LEATHER, k * (1.0 + 0.12 * i))), at, (0.30, 0.2, 0.15, 0.1)[i])]
        at += r.uniform(0.042, 0.052)
    return mix(*out)


def tuna(r, v):
    k = K[v]
    slap = mix((burst(r, 0.06, 4200, 500, 0.009, 0.3), 0, 1.1), (flesh(r, 0.13, 2.4), 0, 1.1), (stuff(r, 0.13, MEAT, 1.25 * k), 0, 0.9))
    return mix((slap, 0, 1.0), (splash(r, 0.24, 3400, 1.0), 0.004, 0.75), (lp(slap, 2600), 0.118 + 0.012 * v, 0.55), (bubbles(r, 0.26, 16, 380, 1000, 0.8), 0.040, 0.55),
               (thump(0.12, 230 * k, 120, 0.030, 0.018, 2.0), 0, 0.55))


def solar_mace(r, v):
    """Maza maciza que arrastra una llamarada: el metal abre, el fuego respira detrás."""
    k = K[v]
    d = 0.40
    fire = bp(pink(r, d, 0.5), 240, 2300) * (np.clip(0.45 + wander(r, d, 24, 0.75), 0, None)) * bell(d, 0.28, 0.8, 1.5) * 3
    return mix((clash(r, 0.24, 205 * k, (1, 1.47, 2.09, 2.9, 3.7), 0.060, 3), 0, 1.0), (stuff(r, 0.12, MASS, k), 0, 0.6), (fire, 0.012, 1.0),
               (crackle(r, 0.36, 130, 900, 4800, 0.002) * decay(0.36, 0.13, 0.004), 0.040, 0.65))


def katana(r, v):
    """Corte seco de acero fino y, detrás, la sombra que lo sigue."""
    k = K[v]
    shear = bp(white(r, 0.07), 1000 * k, 4200 * k) * decay(0.07, 0.013, 0.001) * (1 + wander(r, 0.07, 160, 0.7)) * 2.2
    ghost = lp(voices(r, 0.28, [98 * k, 104 * k, 147 * k], "u", 0.7), 1100) * bell(0.28, 0.30, 1.2, 1.5)
    return mix((shear, 0, 1.0), (clash(r, 0.16, 520 * k, STEEL, 0.030, 3), 0, 0.62), (stuff(r, 0.08, LEATHER, k), 0, 0.40), (ghost, 0.050, 0.75),
               (suck(r, 0.22, 240, 620), 0.070, 0.60), (thump(0.10, 160, 78, 0.026), 0, 0.45))


def bone_whip(r, v):
    k = K[v]
    run = mix(*[(struck(r, 0.04, (700 + 130 * i) * k, WOOD, 0.007, 0.8, 0.05), 0.042 * (1 - (1 - i / 7) ** 1.7), 0.35 + 0.05 * i) for i in range(7)])
    return mix((run, 0, 0.75), (whoosh(r, 0.09, 260, 2500, 0.5, 1.6, 0.4, 0.4, 0.3), 0, 0.55),
               (crack(r, 0.055, 5.0), 0.045, 0.85), (thump(0.10, 260 * k, 110, 0.02), 0.045, 0.45),
               (bones(r, 0.26, 13, 820 * k, 1.1), 0.075, 0.50), (lp(voices(r, 0.22, [138 * k], "o", 0.7), 1200) * bell(0.22, 0.3), 0.07, 0.12))


def fist(r, v):
    k = K[v]
    return tilt(mix((stuff(r, 0.09, MEAT, 1.1 * k), 0, 1.0), (bones(r, 0.03, 2, 420 * k, 2.0), 0, 0.35), (thump(0.10, 185 * k, 92, 0.026, 0.012, 1.8), 0, 1.1),
                    (lp(cloth(r, 0.14, 24, 200, 1000), 1100), 0.030, 0.75)), -7, 500)


# --- Tajo pesado ---------------------------------------------------------------------

def greatsword(r, v):
    k = K[v]
    return mix((cut(r, 0.40, 105 * k, 1500 * k, 1.0, 0.1, 0.4, 0.10), 0, 0.85), (whoosh(r, 0.30, 420 * k, 2900 * k, 0.12, 1.6, 0, 0.3, 0.1), 0.004, 0.34),
               (struck(r, 0.62, 236 * k, STEEL, 0.14, 0.84), 0.002, 1.05), (thump(0.24, 120 * k, 50, 0.050, 0.03, 2.0), 0, 0.85),
               (struck(r, 0.10, 340, PLATE, 0.014), 0, 0.22))


def war_axe(r, v):
    k = K[v]
    teeth = whoosh(r, 0.36, 150 * k, 1350 * k, 0.15, 0.9, 1.0, 0.8, 0) * (0.55 + 0.45 * np.sign(np.sin(TAU * 41 * tt(0.36) * (1 + wander(r, 0.36, 8, 0.08)))))
    return mix((lp(teeth, 5000), 0, 1.0), (growl(r, 0.30, 92 * k, 58 * k, 0.9, 1.5) * bell(0.30, 0.16, 1, 1.8), 0, 0.30),
               (thump(0.26, 155 * k, 50, 0.055, 0.022, 3.0), 0, 1.0), (struck(r, 0.26, 196 * k, PLATE, 0.060, 0.84), 0.002, 0.60),
               (struck(r, 0.08, 265 * k, WOOD, 0.017), 0, 0.55), (chain(r, 0.20, 6, 1100), 0.05, 0.16), (flesh(r, 0.12, 0.8), 0.06, 0.18))


def chain_saw(r, v):
    d = 0.50
    k = K[v]
    rev = curve(d, (0, 96 * k), (0.07, 158 * k), (0.55, 138 * k), (1, 66 * k)) * (1 + wander(r, d, 24, 0.05))
    ph = np.cumsum(rev) / SR
    fire = np.exp(-(ph % 1.0) * 5.5)                      # explosión de cada carrera
    pops = fire * (0.7 + 0.5 * np.sin(np.pi * np.floor(ph))) + fire * wander(r, d, 60, 0.3)
    engine = drive(sum(sweep_bp(pops - pops.mean() + pink(r, d, 0.5) * fire * 1.2, f, 3.0) * g for f, g in ((190, 0.6), (690, 1.3), (1750, 1.1))) * 3, 2.2)
    bite = (0.25 + 0.75 * np.clip(np.sin(TAU * ph * 3.0), 0, 1) ** 3) * (1 + wander(r, d, 70, 0.4))
    links = bp(white(r, d), 1500, 6200) * bite
    guide = sweep_bp(white(r, d) * bite, rev * 11.7, 16.0) + sweep_bp(white(r, d) * bite, rev * 17.3, 18.0) * 0.6
    env = bell(d, 0.05, 0.25, 1.35)
    return mix((engine * env * (1 + 0.6 * decay(d, 0.04, 0.004)), 0, 0.85), (links * env, 0, 0.85), (guide * env, 0.004, 1.1), (thump(0.16, 170, 62, 0.04, 0.02, 2.5), 0, 0.7),
               (click(r, 0.006, 900, 5000), 0, 0.55), (chain(r, 0.26, 9, 1700), 0.20, 0.12), (cut(r, 0.32, 160, 1000, 0.8, 0), 0, 0.35))


# --- Estocada ------------------------------------------------------------------------

def void_dagger(r, v):
    """Pinchazo corto y, acto seguido, el aire que se lo traga."""
    k = K[v]
    gulp = suck(r, 0.15, 1300 * k, 230)
    hush = lp(voices(r, 0.20, [185 * k, 196 * k], "u", 1.6), 1800) * bell(0.20, 0.45, 1.2, 1.2)
    return mix((stuff(r, 0.07, LEATHER, 1.5 * k), 0, 1.3), (clash(r, 0.07, 780 * k, STEEL, 0.012, 2), 0, 0.75), (gulp, 0.035, 1.25), (hush, 0.040, 0.45),
               (thump(0.07, 150 * k, 70, 0.016), 0.165, 0.50))


def astral_rapier(r, v):
    k = K[v]
    return mix((clash(r, 0.20, 860 * k, STEEL, 0.042, 3), 0, 0.90), (stuff(r, 0.06, LEATHER, 1.7 * k), 0, 0.5), (whoosh(r, 0.09, 900 * k, 2900 * k, 0.24, 1.6, 0, 0.3, 0.1), 0, 0.45),
               (shimmer(r, 0.24, [883 * k, 1186 * k, 1775 * k, 2210 * k], 34, 0.02, 0.055), 0.02, 0.24), (thump(0.08, 260 * k, 140, 0.018), 0, 0.35))


def umbrella(r, v):
    """La tela se abre de golpe: tres o cuatro gualdrapazos y las varillas que encajan."""
    k = K[v]
    flaps = []
    at = 0.0
    for i in range(5):
        d = 0.055
        flaps.append((bp(pink(r, d, 0.35), 230 * k, 1700 * k) * decay(d, 0.013, 0.003) * 4, at, (1.0, 0.85, 0.6, 0.4, 0.25)[i]))
        at += r.uniform(0.034, 0.050)
    ribs = mix(*[(clash(r, 0.04, r.uniform(900, 1900) * k, STEEL, 0.006, 1), 0.012 + 0.011 * i + r.uniform(0, 0.005), 0.6) for i in range(6)])
    return mix(*flaps, (ribs, 0, 0.55), (stuff(r, 0.09, WOODY, 1.2 * k), 0, 0.55), (thump(0.09, 165 * k, 120, 0.024, 0.02, 1.4), 0, 0.55))


# --- Lanza ---------------------------------------------------------------------------

def coil_halberd(r, v):
    k = K[v]
    d = 0.32
    zap = mix(*[(norm(lp(tilt(arc(r, 0.13, (105 + 24 * i) * k, 300), -9, 1200), 4500)) * decay(0.13, 0.040, 0.0008), at, g) for i, (at, g) in enumerate(((0, 1.0), (0.062, 0.75), (0.105, 0.5), (0.175, 0.35)))])
    return mix((drive(zap, 2.5), 0, 0.95), (clash(r, 0.20, 290 * k, STEEL, 0.045, 3), 0, 0.50), (thump(0.15, 150 * k, 68, 0.036, 0.02, 2.2), 0, 0.65),
               (lp(osc(118 * k * (1 + wander(r, d, 30, 0.05)), kind="saw"), 900) * decay(d, 0.09, 0.004), 0, 0.40), (whoosh(r, 0.18, 240, 1100, 0.2, 1, 0.6, 0.4, 0), 0, 0.18))


def ashen_spear(r, v):
    """Asta de fresno: el golpe la dobla y se queda temblando."""
    k = K[v]
    d = 0.36
    quiver = 0.2 + 0.8 * np.clip(np.cos(TAU * curve(d, (0, 25 * k), (1, 36 * k)) * tt(d)), 0, 1) ** 1.5
    shaft = lp(struck(r, d, 168 * k, WOOD, 0.130, 0.50, 0.02), 1100) * quiver
    return mix((norm(shaft), 0, 1.0), (norm(stuff(r, 0.06, WOODY, 0.8 * k)), 0, 0.30), (norm(whoosh(r, 0.20, 420 * k, 1700 * k, 0.17, 1.3, 0, 0.3, 0)), 0, 0.42))


def harpoon(r, v):
    k = K[v]
    return mix((burst(r, 0.14, 1900, 170, 0.026, 0.6, 1.4), 0, 0.8), (thump(0.20, 135 * k, 52, 0.045, 0.03, 2.4), 0, 0.85), (clash(r, 0.20, 240 * k, PLATE, 0.045, 3), 0, 0.65),
               (chain(r, 0.32, 24, 900 * k, 0.9), 0.012, 0.95), (splash(r, 0.28, 2300, 0.8), 0.030, 0.42), (bubbles(r, 0.26, 8, 120, 330), 0.07, 0.45))


# --- Impacto en el suelo -------------------------------------------------------------

def crag_maul(r, v):
    k = K[v]
    return mix((ground(r, 125 * k, 40, 0.45, 0.6), 0, 1.0), (crack(r, 0.05, 3.0), 0, 0.40), (struck(r, 0.12, 390 * k, (1, 1.83, 2.71, 3.6), 0.020, 0.8, 0.04), 0, 0.55),
               (stones(r, 0.60, 38, 290 * k, 1.4), 0.022, 1.35), (bp(pink(r, 0.5, 0.8), 60, 420) * decay(0.5, 0.10, 0.02), 0.02, 0.9))


def anchor(r, v):
    k = K[v]
    hull = clash(r, 0.32, 128 * k, (1, 1.53, 2.2, 2.71, 3.4, 4.6), 0.052, 4)
    return mix((ground(r, 102 * k, 36, 0.32, 0.3), 0, 0.95), (hull, 0, 1.0), (chain(r, 0.38, 30, 620 * k, 1.0), 0.022, 1.7), (splash(r, 0.36, 3000, 1.4), 0.018, 1.15))


def eclipse_hammer(r, v):
    k = K[v]
    d = 0.52
    ring = modes(r, 0.36, [146 * k, 207 * k, 293 * k, 439 * k], [0.09, 0.05, 0.07, 0.03], (1, 0.8, 0.6, 0.35), 0.012)
    choir = lp(voices(r, d, [73 * k, 77.5 * k, 110 * k, 155 * k], "o", 0.4), 1500) * bell(d, 0.24, 1.1, 1.5)
    return mix((thump(0.42, 88 * k, 30, 0.10, 0.05, 2.8), 0, 1.0), (burst(r, 0.16, 1100, 130, 0.028, 0.8), 0, 0.75), (click(r, 0.008, 500, 3000), 0, 0.6),
               (ring, 0.004, 0.36), (choir, 0.02, 0.85), (suck(r, 0.32, 1500, 150), 0.07, 1.15), (stones(r, 0.3, 8, 260), 0.05, 0.22))


def grim_scythe(r, v):
    k = K[v]
    souls = sum(np.roll(voices(r, 0.60, [f * k], "u", 0.9), 0) * bell(0.60, p, 1.5, 1.5) for f, p in ((392, 0.25), (466, 0.4), (370, 0.55)))
    return mix((cut(r, 0.32, 240 * k, 2300 * k, 0.6, 0.5, at=0.08), 0, 0.90), (scrape(r, 0.42, 530 * k, 1400, 6500), 0, 0.55),
               (struck(r, 0.55, 470 * k, STEEL, 0.13, 0.55), 0.008, 0.20), (souls, 0.05, 0.17), (thump(0.24, 118 * k, 48, 0.05), 0, 0.70), (click(r, 0.005, 1300, 6000), 0, 0.5))


def mop_staff(r, v):
    k = K[v]
    swab = sweep_bp(pink(r, 0.28, 0.3), curve(0.28, (0, 520), (0.4, 1100), (1, 380)) * (1 + wander(r, 0.28, 40, 0.3)), 3.0) * bell(0.28, 0.3, 1, 1.4) * 2
    return mix((flesh(r, 0.22, 1.6), 0, 1.0), (splash(r, 0.50, 4600, 1.6), 0, 1.30), (thump(0.20, 150 * k, 68, 0.036, 0.02, 2.0), 0, 0.65),
               (struck(r, 0.14, 330 * k, WOOD, 0.024), 0, 0.50), (struck(r, 0.12, 330 * k, WOOD, 0.018), 0.085 + 0.01 * v, 0.24), (swab, 0.10, 0.75),
               (bubbles(r, 0.45, 26, 220, 900, 0.8), 0.07, 0.95))


def dawn_censer(r, v):
    """Campana golpeada con rabia: parciales desiguales y cortos; detrás, cadena y brasas."""
    k = K[v]
    fr = [262, 514, 632, 795, 1075, 1430, 1920]
    toll = modes(r, 0.38, [f * k * (1 + r.uniform(-0.016, 0.016)) for f in fr], [0.068, 0.042, 0.024, 0.038, 0.018, 0.025, 0.012], (0.65, 1.0, 0.7, 0.55, 0.5, 0.35, 0.25), 0.012)
    return mix((toll, 0, 0.78), (clash(r, 0.09, 560 * k, PLATE, 0.014, 3), 0, 0.75), (ground(r, 135 * k, 64, 0.22, 0.2), 0, 0.65), (chain(r, 0.36, 24, 1700, 1.0), 0.014, 1.10),
               (crackle(r, 0.40, 130, 900, 4800, 0.002) * decay(0.40, 0.14, 0.01), 0.025, 0.85))


def judgment_hammer(r, v):
    k = K[v]
    d = 0.38
    gavel = mix((stuff(r, 0.10, WOODY, k), 0, 1.0), (clash(r, 0.08, 300 * k, WOOD, 0.014, 2), 0, 1.0), (burst(r, 0.07, 3000, 300, 0.010), 0, 0.8))
    choir = lp(voices(r, d, [196 * k, 294 * k, 392 * k, 587 * k], "a", 0.65), 2200) * bell(d, 0.10, 0.6, 2.6)
    return mix((gavel, 0, 1.0), (thump(0.28, 112 * k, 44, 0.055, 0.035, 2.4), 0, 0.90), (choir, 0.002, 0.95), (clash(r, 0.18, 265 * k, (1, 1.47, 2.31, 3.2, 4.3), 0.032, 3), 0, 0.35),
               (gavel, 0.135, 0.65), (stones(r, 0.32, 10, 620), 0.04, 0.35))


# --- Impactos ------------------------------------------------------------------------

def imp_blade(r, v):
    """Hoja que abre carne: rasgón fino que se alarga, con el cuerpo justo."""
    k = K[v]
    rip = bp(pink(r, 0.14, 0.1), 1000 * k, 4200) * (np.clip(wander(r, 0.14, 260, 1.6), 0, None) + 0.2) * decay(0.14, 0.045, 0.002)
    return slap(mix((norm(rip), 0.001, 1.0), (norm(stuff(r, 0.12, MEAT, 1.1 * k)), 0, 0.62), (norm(clash(r, 0.05, 620 * k, STEEL, 0.010, 2)), 0, 0.40), (norm(flesh(r, 0.12, 1.5)), 0.030, 0.35)), 0.14)


def imp_cleave(r, v):
    """Tajo hondo en dos tiempos: entra la hoja ancha y, después, parte."""
    k = K[v]
    return slap(mix((norm(stuff(r, 0.14, MEAT, 0.72 * k)), 0, 1.0), (thump(0.20, 140 * k, 56, 0.044, 0.02, 2.6), 0, 0.9), (norm(clash(r, 0.12, 230 * k, PLATE, 0.022, 2)), 0, 0.45),
                    (norm(bones(r, 0.08, 10, 420 * k, 1.6)), 0.050, 0.85), (norm(stuff(r, 0.10, BONE, 0.7 * k)), 0.056, 0.70), (thump(0.14, 120 * k, 60, 0.035), 0.056, 0.6)), 0.15)


def imp_pierce(r, v):
    k = K[v]
    pull = sweep_bp(pink(r, 0.09, 0.4), curve(0.09, (0, 330), (1, 900)) * (1 + wander(r, 0.09, 70, 0.3)), 2.6) * bell(0.09, 0.6, 1.2, 0.8) * 3.4
    return slap(mix((stuff(r, 0.09, BONE, 1.3 * k), 0, 0.9), (stuff(r, 0.13, MEAT, 1.5 * k), 0.002, 0.8), (thump(0.10, 300 * k, 140, 0.026, 0.010, 2.0), 0, 0.70), (pull, 0.055, 0.85)), 0.15)


def imp_crush(r, v):
    """Peso que aplasta: hundido y sordo, con crujido lento de huesos."""
    k = K[v]
    return tilt(mix((stuff(r, 0.26, MASS, 0.8 * k), 0, 1.0), (thump(0.28, 112 * k, 40, 0.068, 0.030, 3.0), 0, 1.4), (bones(r, 0.28, 22, 260 * k, 0.9), 0.020, 1.5), (stones(r, 0.26, 10, 220), 0.03, 0.5)), -8, 400)


def imp_bullet(r, v):
    """Plomo en cuero: un solo restallido corto, sordo, y esquirlas que caen aparte."""
    k = K[v]
    smack = bp(white(r, 0.04), 500, 2600) * decay(0.04, 0.0045, 0.0002)
    return mix((norm(smack), 0, 1.0), (thump(0.10, 340 * k, 120, 0.022, 0.010, 3.0), 0, 1.6), (norm(stuff(r, 0.06, LEATHER, 0.75 * k)), 0, 0.65),
               (norm(stones(r, 0.10, 6, 900, 1.0)), 0.058, 0.30), (lp(norm(smack), 1200), 0.036, 0.25))


def imp_beam(r, v):
    """Quemadura: chamusca y burbujea; sin nota."""
    k = K[v]
    d = 0.34
    fry = crackle(r, d, 420, 900, 5000, 0.0018) * decay(d, 0.130, 0.002)
    steam = bp(pink(r, d, 0.25), 600, 3800) * (np.clip(0.4 + wander(r, d, 120, 1.0), 0, None)) * decay(d, 0.095, 0.003) * 2
    return slap(mix((stuff(r, 0.13, MEAT, 1.2 * k), 0, 0.45), (fry, 0, 1.3), (steam, 0.002, 0.95), (burst(r, 0.12, 1500, 260, 0.024, 0.5), 0, 0.55)), 0.14)


def imp_phys(r, v):
    k = K[v]
    return slap(mix((stuff(r, 0.15, MEAT, k), 0, 1.0), (stuff(r, 0.08, LEATHER, 1.2 * k), 0, 1.3), (thump(0.15, 195 * k, 88, 0.038, 0.016, 2.4), 0, 0.75), (flesh(r, 0.12, 0.6), 0.004, 0.40)), 0.2)


def imp_white(r, v):
    """Luz con masa: fogonazo que se abre, un acorde de aliento y polvo que cae."""
    k = K[v]
    d = 0.30
    flash = bp(pink(r, d, 0.15), 700, 4600) * bell(d, 0.07, 0.5, 2.4) * (0.7 + wander(r, d, 50, 0.4))
    breath = voices(r, d, [220 * k, 330 * k, 440 * k, 494 * k], "a", 0.6) * bell(d, 0.09, 0.6, 1.7)
    dust = grains(r, 0.26, 30, lambda q: bp(white(q, 0.02), q.uniform(1400, 2600), q.uniform(3200, 5600)) * decay(0.02, 0.003, 0.0004), 0.9, 0.8)
    return mix((norm(flash), 0, 0.60), (norm(breath), 0, 0.90), (norm(stuff(r, 0.12, MASS, 1.9 * k)), 0, 0.70), (norm(dust), 0.030, 0.22), (thump(0.12, 250 * k, 135, 0.030), 0, 0.60))


def imp_dark(r, v):
    """Golpe hueco que traga: entra, se apaga de golpe y cierra con un segundo latido."""
    k = K[v]
    hollow = sum(sweep_bp(pink(r, 0.16, 0.5), f * k, 5.0) * decay(0.16, t, 0.001) * g for f, t, g in ((138, 0.050, 1.4), (246, 0.036, 1.2), (395, 0.022, 0.8))) * 4
    moan = lp(voices(r, 0.22, [87 * k, 92 * k, 131 * k], "o", 0.6), 900) * bell(0.22, 0.35, 1.2, 1.2)
    return mix((hollow, 0, 1.0), (thump(0.20, 128 * k, 42, 0.050, 0.04, 2.4), 0, 1.0), (bp(white(r, 0.04), 350, 1500) * decay(0.04, 0.007), 0, 1.2), (moan, 0.020, 0.70),
               (hollow[::-1] * bell(0.16, 0.8, 2.0, 0.6), 0.035, 0.45), (thump(0.10, 92 * k, 48, 0.026, 0.02, 2.0), 0.180, 0.80))


def imp_tech(r, v):
    k = K[v]
    zap = mix(*[(norm(lp(tilt(arc(r, 0.07, (120 + 30 * i) * k, 420), -4, 1500), 6500)) * decay(0.07, 0.022, 0.0005), at, g) for i, (at, g) in enumerate(((0, 1.0), (0.058, 0.95), (0.120, 0.75)))])
    return slap(mix((drive(zap, 2.5), 0, 1.3), (norm(clash(r, 0.10, 330 * k, PLATE, 0.016, 3)), 0, 0.50), (norm(stuff(r, 0.10, MASS, 1.2 * k)), 0, 0.50), (thump(0.10, 170 * k, 85, 0.028), 0, 0.70)), 0.14)


def imp_block(r, v):
    """Acero contra acero y el brazo detrás: choque caótico en chapa gruesa y tablón; nada queda cantando."""
    k = K[v]
    plate = mix((norm(struck(r, 0.20, 372 * k, PLATE, 0.060, 0.92, 0.05)), 0, 1.0), (norm(struck(r, 0.16, 455 * k, PLATE, 0.036, 0.8, 0.06)), 0.013, 0.7), (norm(struck(r, 0.12, 251 * k, PLATE, 0.026, 0.8, 0.06)), 0.027, 0.5))
    return slap(mix((lp(plate, 5000), 0, 1.4), (norm(clash(r, 0.06, 300 * k, PLATE, 0.008, 4)), 0, 0.5), (norm(stuff(r, 0.12, WOODY, 0.9 * k)), 0, 0.45), (thump(0.12, 175 * k, 110, 0.030), 0, 0.4)), 0.18)


def imp_crit(r, v):
    """Se suma al impacto: rotura (hueso y armadura que ceden) con un empujón debajo."""
    k = K[v]
    tear = bp(pink(r, 0.16, 0.15), 700, 4200) * (np.clip(wander(r, 0.16, 200, 1.8), 0, None) + 0.1) * decay(0.16, 0.060, 0.0006)
    return slap(mix((crack(r, 0.05, 3.5), 0, 0.45), (norm(tear), 0.004, 0.75), (norm(bones(r, 0.16, 16, 560 * k, 1.1)), 0.004, 0.65), (norm(stuff(r, 0.16, MASS, 0.9 * k)), 0, 0.55),
                    (thump(0.26, 125 * k, 40, 0.075, 0.022, 3.4), 0, 1.7)), 0.3)


def hit(r, v):
    """Golpe seco sin carne: también lo usan cajas, urnas y barriles."""
    k = K[v]
    knock = lp(struck(r, 0.14, 245 * k, WOOD, 0.045, 0.7, 0.04), 2200)
    return mix((norm(knock), 0, 1.0), (norm(stuff(r, 0.08, WOODY, 1.1 * k)), 0, 0.60), (thump(0.10, 160 * k, 96, 0.026, 0.014, 2.2), 0, 0.4), (norm(stones(r, 0.24, 18, 420 * k, 0.9)), 0.028, 0.40))


def crit(r, v):
    return mix((imp_phys(r, v), 0, 0.7), (imp_crit(r, v), 0, 0.9))


# --- Héroe y golpes comunes ----------------------------------------------------------

def player_hurt(r, v):
    """Me han dado: armadura propia, aire que se escapa y el pulso detrás."""
    k = K[v]
    gasp = sum(sweep_bp(pink(r, 0.24, 0.3), f * k * (1 + wander(r, 0.24, 12, 0.06)), 5.0) * g for f, g in ((520, 1.0), (1080, 0.8), (2300, 0.3))) * bell(0.24, 0.16, 0.9, 1.7) * 4
    return mix((stuff(r, 0.16, MEAT, 0.9 * k), 0, 0.75), (clash(r, 0.14, 340 * k, PLATE, 0.022, 4), 0, 0.60), (chain(r, 0.18, 12, 1200), 0.008, 0.70), (gasp, 0.022, 1.45),
               (thump(0.16, 150 * k, 66, 0.038, 0.020, 2.8), 0, 0.85), (thump(0.14, 88, 52, 0.040), 0.150, 1.0))


def dash(r, v):
    """Impulso, no golpe: ráfaga que arranca ya y ropa que ondea."""
    k = K[v]
    d = 0.34
    gust = bp(pink(r, d, 0.35), 330 * k, 2100 * k) * bell(d, 0.10, 0.8, 1.7) * (1 + wander(r, d, 45, 0.45)) * 2.2
    return mix((gust, 0, 0.9), (whoosh(r, 0.32, 420 * k, 1500 * k, 0.13, 0.7, 0.15, 0.4, 0), 0, 0.9), (cloth(r, d, 33 * k, 480, 2600), 0.004, 1.3),
               (bp(white(r, 0.05), 700, 2600) * bell(0.05, 0.3, 1, 1.5), 0, 0.5))


def swing(r, v):
    """Torbellino: aire ancho en dos pasadas."""
    k = K[v]
    return mix((whoosh(r, 0.24, 150 * k, 950 * k, 0.13, 0.8, 1.1, 0.5, 0), 0, 1.0), (whoosh(r, 0.20, 230 * k, 1500 * k, 0.24, 1.0, 0.7, 0.5, 0), 0.120, 0.72),
               (bp(pink(r, 0.06, 0.4), 260, 1800) * decay(0.06, 0.012), 0, 1.0), (thump(0.10, 125 * k, 80, 0.026), 0, 0.35))


def thrust(r, v):
    """Estocada genérica: cuero que tira, soplo seco y punta que para. Sin barrido."""
    k = K[v]
    puff = bp(pink(r, 0.16, 0.2), 700 * k, 2700 * k) * bell(0.16, 0.18, 0.8, 1.9) * (1 + wander(r, 0.16, 70, 0.6))
    return mix((norm(puff), 0, 1.0), (norm(stuff(r, 0.08, LEATHER, 1.2 * k)), 0, 0.55), (norm(clash(r, 0.08, 470 * k, STEEL, 0.014, 2)), 0.040, 0.42), (thump(0.08, 215 * k, 130, 0.022), 0, 0.4))


def slam(r, v):
    k = K[v]
    return mix((ground(r, 118 * k, 42, 0.42, 0.6), 0, 1.0), (struck(r, 0.12, 215 * k, WOOD, 0.028), 0, 0.35), (stones(r, 0.34, 13, 300 * k, 1.6), 0.03, 0.42), (struck(r, 0.2, 190 * k, PLATE, 0.04), 0, 0.20))


# --- Capas de elemento: van por debajo del arma ---------------------------------------

def elem_white(r, v):
    """Resplandor: soplo cálido con coro muy adentro, sin tintineo."""
    k = K[v]
    glow = bp(pink(r, 0.30, 0.25), 420, 3600) * np.clip(0.5 + wander(r, 0.30, 34, 0.7), 0, None) * bell(0.30, 0.10, 0.8, 1.8) * 2
    return mix((glow, 0, 1.0), (voices(r, 0.32, [131 * k, 196 * k, 262 * k, 294 * k], "o", 0.9) * bell(0.32, 0.14, 0.9, 1.7), 0, 0.95), (stuff(r, 0.10, MASS, 1.9 * k), 0, 0.45))


def elem_dark(r, v):
    k = K[v]
    moan = voices(r, 0.36, [174 * k, 185 * k], "o", 0.9) * bell(0.36, 0.14, 0.9, 1.5)
    return mix((moan, 0, 1.0), (suck(r, 0.28, 420, 1500 * k)[::-1], 0, 0.7), (struck(r, 0.2, 610 * k, GLASS, 0.03, 0.4), 0, 0.12))


def elem_tech(r, v):
    k = K[v]
    d = 0.24
    hum = lp(osc(104 * k * (1 + wander(r, d, 40, 0.08)), kind="saw"), 1100) * np.clip(0.3 + wander(r, d, 55, 1.0), 0, None) * decay(d, 0.08, 0.001)
    return mix((norm(lp(tilt(arc(r, d, 124 * k, 260), -9, 1300), 4500)) * decay(d, 0.055, 0.001), 0, 0.8), (hum, 0, 0.9), (stuff(r, 0.08, MASS, 1.8 * k), 0, 0.5), (crackle(r, 0.22, 60, 900, 3800, 0.002), 0.03, 0.4))


# --- Tabla ---------------------------------------------------------------------------

LIGHT = {"loud": -17, "room": (0.22, 0.13, 4200)}
STAB = {"loud": -17, "room": (0.20, 0.12, 4500)}
HEAVY = {"loud": -14, "room": (0.34, 0.16, 3600)}
LANCE = {"loud": -15, "room": (0.28, 0.15, 3800)}
SLAM = {"loud": -13, "room": (0.45, 0.20, 3000)}
IMPACT = {"loud": -12.5, "room": (0.18, 0.10, 3600)}

SOUNDS = {
    "atk_fist": (fist, 3, LIGHT), "atk_iron_blade_1h": (iron_blade, 3, LIGHT), "atk_cleaver_1h": (cleaver, 3, LIGHT), "atk_claws_1h": (claws, 3, LIGHT),
    "atk_tuna_1h": (tuna, 3, LIGHT), "atk_solar_mace_1h": (solar_mace, 3, {**LIGHT, "loud": -16}), "atk_katana_shadow_1h": (katana, 3, LIGHT), "atk_bone_whip_1h": (bone_whip, 3, LIGHT),
    "atk_greatsword_2h": (greatsword, 3, HEAVY), "atk_war_axe_orc_2h": (war_axe, 3, HEAVY), "atk_chain_saw_2h": (chain_saw, 3, {**HEAVY, "loud": -15}),
    "atk_void_dagger_1h": (void_dagger, 3, STAB), "atk_astral_rapier_1h": (astral_rapier, 3, STAB), "atk_umbrella_1h": (umbrella, 3, STAB),
    "atk_coil_halberd_2h": (coil_halberd, 3, LANCE), "atk_ashen_spear_2h": (ashen_spear, 3, LANCE), "atk_harpoon_2h": (harpoon, 3, LANCE),
    "atk_crag_maul_2h": (crag_maul, 3, SLAM), "atk_anchor_2h": (anchor, 3, SLAM), "atk_eclipse_hammer_2h": (eclipse_hammer, 3, SLAM), "atk_grim_scythe_2h": (grim_scythe, 3, SLAM),
    "atk_mop_staff_2h": (mop_staff, 3, SLAM), "atk_dawn_censer_2h": (dawn_censer, 3, SLAM), "atk_judgment_hammer_2h": (judgment_hammer, 3, SLAM),
    "imp_blade": (imp_blade, 3, IMPACT), "imp_cleave": (imp_cleave, 3, IMPACT), "imp_pierce": (imp_pierce, 3, IMPACT), "imp_crush": (imp_crush, 3, {**IMPACT, "loud": -13}),
    "imp_bullet": (imp_bullet, 3, IMPACT), "imp_beam": (imp_beam, 3, {**IMPACT, "loud": -14}), "imp_phys": (imp_phys, 3, IMPACT), "imp_white": (imp_white, 3, {**IMPACT, "loud": -13}),
    "imp_dark": (imp_dark, 3, IMPACT), "imp_tech": (imp_tech, 3, {**IMPACT, "loud": -13}), "imp_block": (imp_block, 3, IMPACT), "imp_crit": (imp_crit, 3, {**IMPACT, "loud": -12}),
    "hit": (hit, 3, {**IMPACT, "loud": -13.5}), "crit": (crit, 3, {**IMPACT, "loud": -13.5}),
    "player_hurt": (player_hurt, 3, {**IMPACT, "loud": -13}), "dash": (dash, 3, LIGHT), "swing": (swing, 3, {**LIGHT, "loud": -16}), "thrust": (thrust, 3, STAB), "slam": (slam, 3, SLAM),
    "elem_white": (elem_white, 2, LIGHT), "elem_dark": (elem_dark, 2, LIGHT), "elem_tech": (elem_tech, 2, LIGHT),
}
