"""Ingeniero, Ninja y Orco: habilidades, sus pasivas con sonido y las bombas consumibles.

Ingeniero = arco con cuerpo, relé, pistón, chapa, vapor y pólvora. Ninja = filo, tela, aire y corte seco.
Orco = garganta, tambor de guerra, piedra y tierra. Los tiempos de cada mezcla siguen a los del juego.
"""
from lab import *

DRUM = (1.0, 1.59, 2.14, 2.30, 2.65, 2.92)
STONE = (1.0, 1.43, 2.31, 3.17, 4.77)


# --- Piezas comunes ------------------------------------------------------------------

def eq_peak(x, freq, q=1.0, db=0.0):
    """Filtro paramétrico biquad: doma estridencias (3-8 kHz), limpia barro (150-350 Hz) o da colchón."""
    if abs(db) < 0.1 or len(x) < 8:
        return x
    A = 10.0 ** (db / 40.0)
    w0 = TAU * np.clip(freq, 30.0, SR * 0.45) / SR
    alpha = np.sin(w0) / (2.0 * max(q, 0.2))
    c = np.cos(w0)
    b = np.array([1.0 + alpha * A, -2.0 * c, 1.0 - alpha * A])
    a = np.array([1.0 + alpha / A, -2.0 * c, 1.0 - alpha / A])
    return signal.lfilter(b / a[0], a / a[0], x)


def tame_hi(x, db=-7.5, freq=4800.0, q=0.75):
    """Recorta la franja chillona de 3-8 kHz sin apagar el cuerpo."""
    return eq_peak(x, freq, q, db)


def phys_thud(r, dur=0.18, lo=55, hi=210, tau=None, grit=1.6):
    """Golpe físico con peso real sin pitch-bend de seno (cero boing arcade)."""
    t = tt(dur)
    body = bp(pink(r, dur, 0.9), lo, hi) * 3.8 * decay(dur, tau or dur * 0.28, 0.0012)
    punch = lp(pink(r, dur, 0.7), hi * 1.4) * np.exp(-t / 0.014) * 2.2
    return drive(body + punch, grit) * fade_tail(len(t))


def dirty_buzz(r, dur, lo=1100, hi=2800, rate=48.0):
    """Zumbador mecánico/eléctrico sucio en 1-3 kHz: sin tonos puros ni pitidos 8-bit."""
    f = rate * (1.0 + wander(r, dur, 34, 0.14))
    ph = np.cumsum(f) / SR
    chop = np.clip(np.sin(TAU * ph) + 0.45 * np.sin(TAU * ph * 2.03 + 0.7), 0.0, 1.0) ** 1.6
    src = drive(bp(white(r, dur), lo, hi) * 2.8 + bp(pink(r, dur, 0.35), lo * 0.85, hi * 0.95) * 1.8, 2.2)
    return bp(src * (0.28 + 1.15 * chop), lo, hi) * decay(dur, dur * 0.38, 0.001)


def slaps(r, x, count=3, gap=0.055, dark=1800, drop=0.42):
    """Rebotes contra paredes: cada uno más sordo y a destiempo."""
    layers, at = [(x, 0.0, 1.0)], 0.0
    for i in range(count):
        at += gap * r.uniform(0.7, 1.5)
        layers.append((lp(x, dark / (1 + i * 0.6)), at, drop ** (i + 1)))
    return mix(*layers)


def rumble(r, dur, top=130, tau=None):
    """Suelo que tiembla: grave irregular con empujones."""
    x = lp(pink(r, dur, 0.9), top) * 3.0 * (1 + wander(r, dur, 17, 0.7))
    return drive(x, 1.8) * decay(dur, tau or dur * 0.35, 0.006)


def pebble(r):
    """China seca e inarmónica sin brillo de campanilla."""
    d = r.uniform(0.018, 0.045)
    x = bp(white(r, d), r.uniform(280, 750), r.uniform(1300, 2700)) * decay(d, d * 0.18, 0.0004) * 3.2
    x += struck(r, d, r.uniform(220, 680), STONE, r.uniform(0.003, 0.007), 0.38) * 0.45
    return lp(x, 2900)


def debris(r, dur, count=22, heavy=0.4):
    """Escombros: chinas secas y trozos gordos que ruedan."""
    x = grains(r, dur, count, pebble, 1.6, 1.2)
    big = grains(r, dur, max(2, int(count * 0.25)), lambda q: phys_thud(q, 0.09, 65, q.uniform(180, 290), 0.022), 1.4, 1.0)
    return lp(x + big * heavy, 3000)


def scrap(r, dur, count=12, lo=280, hi=1450):
    """Chapas y tuercas secas que caen sin sonar a lluvia de campanillas."""
    def one(q):
        d = q.uniform(0.025, 0.085)
        hit = struck(q, d, q.uniform(lo, hi), PLATE, q.uniform(0.006, 0.016), 0.36, 0.06)
        snap = bp(white(q, d), 600, 2600) * decay(d, 0.005, 0.0003) * 1.4
        return lp(hit * 0.75 + snap * 0.55, 2900)
    return grains(r, dur, count, one, 1.45, 1.2)


def stone_crack(r, dur=0.4, size=1.0):
    """Piedra que se parte: fractura seca, crujido y arenilla sin peine digital."""
    s1 = drive(bp(pink(r, 0.055, 0.25), 220 / size, 2800) * decay(0.055, 0.008, 0.0003) * 4.0, 2.8)
    s2 = drive(bp(white(r, 0.045), 420 / size, 3200) * decay(0.045, 0.011, 0.0004) * 3.0, 2.4)
    core = struck(r, 0.14, 175 / size, STONE, 0.016, 0.5, 0.05)
    x = mix((s1, 0, 1.0), (s2, r.uniform(0.026, 0.048), 0.65), (core, 0, 0.8),
            (phys_thud(r, 0.16, 55, 200, 0.04), 0, 0.75))
    return mix((lp(x, 3200), 0, 1.0), (debris(r, dur, int(18 * dur / 0.4)), 0.02, 0.55))


def drum(r, dur, f, tau=0.16, slap=0.5):
    """Tambor de guerra: parche tenso sin boing exagerado, caja honda y golpe de maza."""
    t = tt(dur)
    bend = 1 + 0.12 * np.exp(-t / 0.010)
    x = sum(osc(f * m * bend * (1 + r.uniform(-0.015, 0.015))) * np.exp(-t / (tau / m ** 0.85)) / (m ** 1.1) for m in DRUM)
    x = drive(x, 1.5) * fade_tail(len(t)) * np.minimum(1, t / 0.0015)
    skin = bp(pink(r, dur, 0.45), 80, 320) * decay(dur, tau * 0.55) * 1.4
    return mix((x, 0, 0.85), (burst(r, 0.07, 2600, 260, 0.014), 0, slap), (skin, 0.002, 0.75))


def boom(r, dur=1.0, size=1.0, bright=4400, bite=3.6):
    """Explosión: frente de choque, puño grave físico y bola de gas sin boing."""
    x = mix((crack(r, 0.055, bite), 0, 0.85),
            (phys_thud(r, min(dur, 0.48) * size ** 0.4, 42 / size ** 0.25, 175 / size ** 0.2, 0.12, 2.2), 0.001, 1.3),
            (burst(r, dur * 0.68, min(bright, 4200), 170, dur * 0.10, 0.4), 0.002, 0.9),
            (burst(r, dur * 0.78, 1300, 85, dur * 0.17, 0.8) * (1 + wander(r, dur * 0.78, 24, 0.5)), r.uniform(0.03, 0.05), 0.75),
            (rumble(r, dur, 115, dur * 0.28), 0.02, 0.55))
    return tame_hi(drive(x, 1.45), -5.0)


def relay(r, base=1200, body=1.0):
    """Relé mecánico: cerrojo seco de dos tiempos y caja metálica, sin tono puro."""
    c1 = bp(white(r, 0.012), 1100, 3600) * decay(0.012, 0.0022, 0.0002) * 3.2
    c2 = bp(white(r, 0.010), 850, 2900) * decay(0.010, 0.0020, 0.0002) * 2.4
    case = struck(r, 0.035, min(base, 950), PLATE, 0.005, 0.35, 0.06)
    knock = phys_thud(r, 0.055, 110, 290, 0.012, 1.4)
    return mix((c1, 0, 0.85), (case, 0, 0.45), (c2, r.uniform(0.008, 0.014), 0.6), (knock, 0, 0.75 * body))


def clank(r, dur=0.26, base=240, tau=0.028, weight=0.8):
    """Chapa gruesa que encaja con golpe físico seco."""
    return mix((lp(struck(r, dur, base, PLATE, tau, 0.48, 0.05), 3200), 0, 0.7),
               (bp(white(r, 0.016), 700, 3400) * decay(0.016, 0.003, 0.0002) * 3.0, 0, 0.75),
               (phys_thud(r, min(dur, 0.18), 75, 230, 0.04, 1.8), 0, weight),
               (burst(r, 0.045, 2200, 360, 0.010), 0, 0.5))


def piston(r, dur=0.24, teeth=7, tone=750):
    """Pistón y trinquete mecánico real: dientes secos y escape neumático, sin pitch-bend."""
    layers = [(steam(r, dur, 2900, 1200, dur * 0.35), 0.0, 0.45),
              (phys_thud(r, dur * 0.7, 90, 260, dur * 0.22, 1.4), 0.0, 0.5)]
    at = 0.0
    for i in range(teeth):
        dt = (dur * 0.78 / teeth) * r.uniform(0.75, 1.25)
        at += dt
        if at >= dur:
            break
        d = 0.028
        tick = bp(white(r, d), tone * 0.8, min(tone * 3.2, 3400)) * decay(d, 0.0032, 0.0002) * 2.6
        tooth = struck(r, d, tone * r.uniform(0.75, 1.15), PLATE, 0.0045, 0.35, 0.07)
        layers.append((tick * 0.7 + tooth * 0.5, at, 0.6 + 0.06 * (i % 3)))
    return lp(mix(*layers), 3600)


def steam(r, dur, c0=3800, c1=1400, tau=None):
    """Escape de presión: chorro turbulento, no un barrido liso."""
    turb = 1 + wander(r, dur, 55, 0.45) + lp(white(r, dur), 160) * 2.0
    x = sweep_bp(white(r, dur), curve(dur, (0, c0), (1, c1)) * (1 + wander(r, dur, 25, 0.18)), 1.1) * 1.5
    x += bp(pink(r, dur, 0.5), 180, 750) * 0.75
    return tame_hi(x * turb * decay(dur, tau or dur * 0.3, 0.003), -4.5)


def volt(r, dur, base=70.0, rate=240.0, tau=None, body=1.0):
    """Arco Tesla con cuerpo grave 150-300 Hz y 3-8 kHz domados."""
    a = lp(arc(r, dur, base, rate), 3800)
    gate = np.clip(wander(r, dur, 44, 1.5), 0.08, 1.0)
    cushion = bp(drive(pink(r, dur, 0.65) * 2.4 + osc(base * (1 + wander(r, dur, 28, 0.06)), kind="saw") * 0.7, 2.2), 130, 310) * 2.2 * gate
    sizz = bp(white(r, dur), 1300, 3100) * (0.4 + 0.7 * gate) * 0.85
    x = (a * 0.72 + cushion * 0.95 * body + sizz * 0.65) * decay(dur, tau or dur * 0.32, 0.001)
    return tame_hi(x, -8.0, 5000.0, 0.7)


def edge(r, dur=0.28, base=1250, tau=0.06, bright=0.52):
    """Canto de acero fino vibrando, con textura de hoja real."""
    x = struck(r, dur, base, STEEL, tau, bright, 0.03) + struck(r, dur, base * 1.08, STEEL, tau * 0.6, bright, 0.04) * 0.55
    return tame_hi(x * (1 + lp(white(r, dur), 240) * 1.4), -4.5, 5200.0)


def slice_(r, dur=0.2, lo=600, hi=2900, weight=0.4, bite=1.0, steel_hz=1100):
    """Tajo: acero y tela dominan sobre el aire; nada de ruido blanco plano."""
    blade = edge(r, min(dur * 1.1, 0.24), steel_hz, dur * 0.22, 0.52)
    air = whoosh(r, dur, lo, hi, 0.18, 1.5, weight, 0.35, 0.55)
    fab = cloth(r, min(dur, 0.18), 2, lo * 1.2)
    snick = bp(pink(r, 0.045, 0.2), 1100, 3800) * decay(0.045, 0.009, 0.0004) * 2.2 * bite
    return tame_hi(mix((air, 0, 0.75), (blade, 0.003, 0.78 * bite), (fab, 0.0, 0.55), (snick, 0.002, 0.7)), -4.0)


def cloth(r, dur, flaps=3, tone=900):
    """Tela que restalla: aletazos desiguales con cuerpo de aire."""
    layers = []
    for i in range(flaps):
        d = r.uniform(0.06, 0.11)
        f = bp(pink(r, d, 0.45), tone * 0.32, min(tone * r.uniform(2.6, 3.8), 3800)) * decay(d, d * 0.22, 0.002) * 2.4
        layers.append((f, dur * 0.8 * (i / flaps) ** 1.2 + (r.uniform(0, 0.012) if i else 0), 0.85 ** i))
    layers.append((sweep_bp(pink(r, dur, 0.55), tone * (1 + wander(r, dur, 28, 0.5)), 1.2) * bell(dur, 0.2, 0.8, 1.6), 0, 0.7))
    return mix(*layers)


def suck(r, dur, lo=160, hi=1400):
    """Aire que se recoge hacia dentro y se corta en seco."""
    u = np.linspace(0, 1, n(dur))
    x = sweep_bp(pink(r, dur, 0.55), lo * (hi / lo) ** (u ** 1.6) * (1 + wander(r, dur, 32, 0.2)), 1.4) * 2.0
    x += drive(bp(pink(r, dur, 0.8), 65, 220) * 2.4, 1.8) * 0.5
    return x * (0.25 + 0.75 * u ** 1.8) * np.minimum(1, (1 - u) / 0.05) * np.minimum(1, u / 0.01)


def dark_air(r, dur, tau=None):
    """Sombra: soplo hueco con formantes que respiran. Nada afinado."""
    p = pink(r, dur, 0.5)
    x = sum(sweep_bp(p, f * (1 + wander(r, dur, 9, 0.22)), 5.0) * g for f, g in ((220, 1.3), (520, 1.0), (1180, 0.6)))
    return x * decay(dur, tau or dur * 0.35, 0.01) * 1.8


def throat(r, dur, f0, f1, size=1.5, rough=0.9):
    """Rugido orco: jitter orgánico en tono y formantes, pecho limpio sin barro en 150-350 Hz."""
    t = tt(dur)
    # Jitter glótico rápido + deriva orgánica
    jitter = 1.0 + wander(r, dur, 48, 0.09 * rough) + wander(r, dur, 95, 0.045 * rough)
    f = curve(dur, (0, f0), (0.22, f0 * 1.12), (0.7, (f0 + f1) * 0.52), (1, f1)) * jitter
    sub = osc(f * 0.5 * (1 + wander(r, dur, 36, 0.08)), kind="saw")
    glott = osc(f, kind="saw") * (1.0 + 0.55 * rough * np.tanh(sub * 2.5)) + pink(r, dur, 0.4) * (0.9 * rough)
    # Formantes vivos con apertura de boca y jitter independiente
    open_mouth = curve(dur, (0, 0.85), (0.3, 1.18), (1, 0.92))
    x = np.zeros(len(t))
    for fo, q, g in ((540, 3.8, 1.0), (1180, 4.4, 0.85), (2350, 5.0, 0.42)):
        ff = (fo / size) * open_mouth * (1.0 + wander(r, dur, r.uniform(11, 24), 0.19))
        x += sweep_bp(glott, ff, q) * g
    chest = lp(glott, 135) * 0.65
    spit = bp(pink(r, dur, 0.3), 1200, 3600) * (0.5 + np.clip(wander(r, dur, 55, 1.1), 0, 1.3)) * 0.48
    env = np.minimum(1, t / 0.010) * bell(dur, 0.22, 0.25, 1.1)
    out = drive((x * 1.85 + chest + spit) * env, 1.65)
    # Limpiar barro en 150-350 Hz
    return eq_peak(out, 235.0, 1.05, -7.5)


def ground_hit(r, dur=0.6, size=1.0):
    """Mole contra tierra: golpe grave 80-200 Hz, suelo que cede y terrones."""
    return mix((bp(white(r, 0.014), 350, 3000) * decay(0.014, 0.0028, 0.0002) * 2.8, 0, 0.8),
               (phys_thud(r, min(0.45, dur), 48, 195 / size ** 0.2, 0.11, 2.2), 0, 1.35),
               (burst(r, dur * 0.58, 2100, 130, dur * 0.09, 0.6), 0, 0.95),
               (rumble(r, dur, 135), 0.01, 0.55),
               (debris(r, dur, int(24 * dur)), 0.03, 0.42))


# --- Ingeniero -----------------------------------------------------------------------

def tesla(r, v):
    """Tres saltos de la cadena: colchón grave 150-300 Hz y arco domado."""
    cush = phys_thud(r, 0.24, 130, 290, 0.075, 1.9)
    x = mix((tame_hi(crack(r, 0.045, 3.6), -6.0), 0, 0.75), (cush, 0, 1.05), (volt(r, 0.5, 74, 240, 0.14, 1.2), 0, 1.0))
    for i, at in enumerate((0.088, 0.175, 0.28)):
        x = mix((x, 0, 1.0), (tame_hi(crack(r, 0.03, 2.6), -6.0), at + r.uniform(-0.01, 0.01), 0.5 * 0.78 ** i),
                (volt(r, 0.15, 90 + 16 * i, 260, 0.045, 0.9), at, 0.55 * 0.82 ** i))
    return eq_peak(slaps(r, x, 2, 0.068, 1400, 0.28), 210.0, 1.0, 3.5)


def tesla_charge(r, v):
    """El condensador revienta: carcasa metálica que cede y descarga densa con colchón grave."""
    swell = sweep_bp(pink(r, 0.09, 0.5), curve(0.09, (0, 260), (1, 920)), 1.8) * bell(0.09, 0.85, 2.0, 0.5) * 1.4
    return eq_peak(mix((swell, 0, 0.7), (phys_thud(r, 0.34, 95, 270, 0.09, 2.0), 0.01, 1.15),
                       (clank(r, 0.28, 220, 0.04, 0.9), 0.012, 0.85),
                       (volt(r, 0.58, 58, 250, 0.19, 1.35), 0.015, 1.2),
                       (volt(r, 0.16, 78, 240, 0.05, 0.9), 0.23, 0.65),
                       (scrap(r, 0.36, 7, 300, 1200), 0.05, 0.45)), 220.0, 1.0, 3.0)


def turret(r, v):
    """Sale de la mano, se clava (0,20 s) y despliega pistones y trinquete sin boings."""
    return mix((relay(r, 850), 0, 0.6), (whoosh(r, 0.22, 240, 820, 0.4, 1.1, 0.65, 0.3, 0.0), 0, 0.55),
               (clank(r, 0.32, 165, 0.035, 1.25), 0.20, 1.15),
               (piston(r, 0.25, 7, 680), 0.22, 0.95),
               (clank(r, 0.16, 330, 0.022, 0.5), 0.38, 0.65),
               (relay(r, 920, 0.9), 0.46, 0.7),
               (steam(r, 0.22, 2800, 1100), 0.47, 0.45))


def turret_shot(r, v):
    """Perno de aire comprimido: 360-400 ms, golpe de recámara 150-280 Hz y retroceso de cerrojo."""
    chamber = phys_thud(r, 0.22, 145, 285, 0.06, 1.8)
    air = burst(r, 0.25, 1900, 340, 0.055, 0.45)
    bolt_back = mix((relay(r, 680 + 40 * v, 0.85), 0, 0.85),
                    (bp(pink(r, 0.22, 0.5), 180, 760) * decay(0.22, 0.068, 0.002) * 1.15, 0.01, 0.75))
    return mix((relay(r, 780 + 45 * v, 0.9), 0, 0.75), (chamber, 0, 1.15), (air, 0.003, 0.75),
               (bolt_back, 0.125 + 0.01 * v, 0.85))


def mines(r, v):
    """Tres minas lanzadas con rebotes físicos desacelerando y timbre metálico/rocoso distinto en cada bote."""
    layers = [(clank(r, 0.13, 310, 0.018, 0.6), 0, 0.65)]
    # Tres arcos lanzados con ligeros desfases
    for i in range(3):
        layers.append((whoosh(r, 0.15, 280, 920 + 130 * i, 0.3, 1.2, 0.45, 0.3, 0.0), 0.018 + 0.055 * i, 0.42))
    # Curva física de rebotes desacelerando (intervalos que se acortan al perder altura) y timbres distintos
    bounces = [
        (0.24, 210, 1.0, 0.95, 2400),
        (0.33, 255, 0.9, 0.85, 2100),
        (0.415, 190, 0.8, 0.78, 1900),
        (0.48, 285, 0.62, 0.65, 1650),
        (0.535, 235, 0.50, 0.52, 1450),
        (0.578, 315, 0.38, 0.42, 1300),
    ]
    for at, hz, w, g, cut in bounces:
        hit = mix((clank(r, 0.14, hz, 0.016, w), 0, 0.8),
                  (lp(struck(r, 0.09, hz * 1.35, STONE, 0.012, 0.4, 0.06), cut), 0.002, 0.55),
                  (debris(r, 0.12, 4, 0.3), 0.006, 0.35))
        layers.append((lp(hit, cut), at, g))
    # Armado mecánico final asimétrico
    layers.append((relay(r, 860, 0.8), 0.64, 0.65))
    layers.append((dirty_buzz(r, 0.14, 1200, 2400, 52), 0.67, 0.45))
    return mix(*layers)


def mine_trigger(r, v):
    """Clic mecánico de relé/cerrojo/engranaje + zumbador sucio pasa-banda 1-3 kHz (cero pitido 8-bit)."""
    latch = mix((relay(r, 980, 1.0), 0, 0.95),
                (piston(r, 0.12, 4, 880), 0.025, 0.8),
                (clank(r, 0.13, 320, 0.016, 0.9), 0.11, 1.0))
    buzz = dirty_buzz(r, 0.19, 1150, 2750, 58.0)
    return mix((latch, 0, 1.0), (buzz, 0.045, 0.85))


def mine_blast(r, v):
    """Mina enterrada: estallido seco de tierra y pólvora con tornillería, sin estridencia Tesla."""
    return mix((boom(r, 0.58, 0.78, 3200, 4.2), 0, 1.0),
               (ground_hit(r, 0.45, 0.95), 0.003, 0.75),
               (clank(r, 0.22, 260, 0.025, 0.4), 0, 0.5),
               (scrap(r, 0.48, 10, 260, 1300), 0.055, 0.65))


def rotor(r, dur, f0, f1):
    """Aspas: golpes de aire a su ritmo y un motor pequeño."""
    f = curve(dur, (0, f0), (0.55, f1), (1, f1 * 1.02)) * (1 + wander(r, dur, 20, 0.04))
    ph = np.cumsum(f) / SR
    chop = np.maximum(0, np.sin(TAU * ph)) ** 2 + 0.5 * np.maximum(0, np.sin(TAU * ph * 1.02 + 1)) ** 2
    air = sweep_bp(pink(r, dur, 0.4), 700 + 500 * chop, 1.0) * chop * 1.8
    buzz = sweep_bp(osc(f * 2, kind="saw"), 520, 2.0) * 0.35
    return air + buzz + lp(osc(f, kind="saw"), 320) * 0.4


def drone(r, v):
    d = 0.95
    return mix((relay(r, 850), 0, 0.9), (clank(r, 0.2, 340, 0.025, 0.8), 0.03, 0.6), (steam(r, 0.25, 3400, 1400), 0.05, 0.35),
               (rotor(r, d, 24, 92) * bell(d, 0.45, 0.7, 1.0), 0.02, 1.1), (relay(r, 1100, 0.5), 0.34, 0.4),
               (whoosh(r, 0.5, 260, 1200, 0.4, 1.1, 0.6, 0.6, 0.0), 0.38, 0.45))


def drone_shot(r, v):
    """Aguijón compacto: 350-400 ms, cuerpo ligero 180-310 Hz y silbido de dardo neumático."""
    pop = bp(pink(r, 0.26, 0.45), 175, 340) * decay(0.26, 0.075, 0.001) * 2.8
    whiz = sweep_bp(pink(r, 0.34, 0.35), curve(0.34, (0, 2100 + 220 * v), (0.5, 1100), (1, 520)), 2.2) * decay(0.34, 0.095, 0.002) * 1.6
    return mix((bp(white(r, 0.010), 1300, 3600) * decay(0.010, 0.002, 0.0002) * 2.4, 0, 0.65),
               (pop, 0, 1.0), (whiz, 0.003, 1.15), (dirty_buzz(r, 0.14, 1400, 2600, 64 + 8 * v), 0.004, 0.45))


def drone_intercept(r, v):
    """Pulso interceptor: 360-410 ms, chispazo EMP direccional y añicos secos en 1-3 kHz."""
    body = bp(pink(r, 0.25, 0.6), 155, 295) * decay(0.25, 0.07, 0.002) * 2.6
    bits = grains(r, 0.28, 12, lambda q: bp(white(q, 0.022), 1200, 2950) * decay(0.022, 0.005, 0.0002) * 2.8, 1.2, 1.0)
    return mix((suck(r, 0.035, 420, 1800), 0, 0.75), (body, 0.010, 1.0),
               (volt(r, 0.25, 125, 280, 0.068, 0.8), 0.012, 0.9), (bits, 0.025, 1.05))


def hook(r, v):
    """Lanzaarpones mecánico: patada neumática 150-300 Hz, hierro y cadena pesada corriendo."""
    chain = grains(r, 0.44, 24, lambda q: lp(struck(q, 0.04, q.uniform(460, 1250), PLATE, 0.007, 0.42, 0.06), 2800), 1.0, 0.7)
    return eq_peak(mix((phys_thud(r, 0.24, 120, 290, 0.065, 2.0), 0, 1.2),
                       (piston(r, 0.16, 4, 620), 0, 0.7),
                       (steam(r, 0.30, 2900, 820, 0.075), 0.004, 0.75),
                       (clank(r, 0.18, 360, 0.025, 0.5), 0.005, 0.6),
                       (chain, 0.035, 0.95),
                       (whoosh(r, 0.36, 300, 1150, 0.25, 1.3, 0.45, 0.55, 0.1), 0.02, 0.5)), 210.0, 1.0, 3.0)


def hook_catch(r, v):
    """Garra magnética de doble mordaza que cierra en carne y fija el imán."""
    mag = bp(drive(osc(64 + 6 * v, 0.34, kind="saw") + pink(r, 0.34, 0.6) * 1.4, 2.2), 120, 290) * bell(0.34, 0.32, 1.5, 1.8) * 1.6
    return mix((clank(r, 0.16, 260, 0.022, 0.95), 0, 1.0), (flesh(r, 0.14, 0.65), 0.002, 0.9),
               (clank(r, 0.18, 420 + 30 * v, 0.022, 0.5), 0.068, 0.85), (mag, 0.055, 1.05),
               (volt(r, 0.22, 68, 160, 0.06, 0.9), 0.072, 0.55))


def hook_wall(r, v):
    """Garfio de hierro hincado en mampostería: cuña de acero seca y cascote que cae."""
    spike = lp(struck(r, 0.30, 510, STEEL, 0.042, 0.48, 0.05), 2900)
    plaster = grains(r, 0.38, 14, pebble, 1.1, 0.8)
    return eq_peak(mix((stone_crack(r, 0.28, 0.85), 0, 1.05),
                       (spike, 0.002, 0.95),
                       (bp(pink(r, 0.18, 0.55), 145, 290) * decay(0.18, 0.05, 0.001) * 2.2, 0, 0.9),
                       (plaster, 0.06, 0.85)), 215.0, 1.0, 2.5)


def fence(r, v):
    """Dos postes clavados (0,12 s) y alta tensión con cuerpo grave entre ellos."""
    hum_ = volt(r, 0.78, 54, 95, 0.28, 1.5) * np.clip(tt(0.78) / 0.10, 0.0, 1)
    return mix((relay(r, 700), 0, 0.7), (whoosh(r, 0.14, 240, 760, 0.6, 1.1, 0.8, 0.2, 0), 0, 0.5),
               (clank(r, 0.32, 145, 0.04, 1.3), 0.12, 1.0),
               (clank(r, 0.32, 168, 0.04, 1.15), 0.165, 0.85),
               (tame_hi(crack(r, 0.035, 2.6), -6.0), 0.29, 0.45), (hum_, 0.25, 0.95))


def fence_zap(r, v):
    """Latigazo contra la valla: 350-410 ms con colchón 150-280 Hz y arco domado."""
    kick = phys_thud(r, 0.28, 130, 275, 0.085, 2.0)
    hum_tail = bp(drive(osc(55 + 5 * v, 0.35, kind="saw") + pink(r, 0.35, 0.65) * 1.4, 2.0), 130, 320) * decay(0.35, 0.105, 0.004) * 1.3
    return mix((tame_hi(crack(r, 0.03, 2.5), -6.5), 0, 0.45), (kick, 0, 1.2),
               (volt(r, 0.33, 52 + 4 * v, 140, 0.095, 1.7), 0, 1.0),
               (clank(r, 0.16, 220, 0.02, 0.35), 0.004, 0.4), (hum_tail, 0.01, 0.75))


def fence_arc(r, v):
    """Descarga a distancia: 360-405 ms, tres saltos eléctricos con colchón 160-290 Hz."""
    layers = [(bp(pink(r, 0.26, 0.6), 160, 300) * decay(0.26, 0.08, 0.002) * 2.4, 0, 1.0)]
    for i in range(3):
        at = 0.042 * i + (r.uniform(0, 0.010) if i > 0 else 0.0)
        layers.append((volt(r, 0.18, 108 + 18 * i, 260, 0.052, 0.85), at, 0.9 - 0.15 * i))
    return mix(*layers, (dirty_buzz(r, 0.18, 1400, 2850, 72 + 8 * v), 0.01, 0.55))


def fence_mirror(r, v):
    """Devuelve el disparo: rebote elástico eléctrico y silbido de vuelta."""
    u = tt(0.28)
    twang = sweep_bp(struck(r, 0.28, 175, STEEL, 0.045, 0.65, 0.04), 680 + 420 * np.exp(-u / 0.03), 1.4)
    return mix((lp(twang, 3200), 0, 0.95), (volt(r, 0.18, 80, 220, 0.05, 0.9), 0, 0.65),
               (whoosh(r, 0.24, 480, 1750, 0.2, 1.4, 0.3, 0.3, 0.1), 0.015, 0.8))


def whistle(r, dur, base=196.0, tau=None):
    """Bocina de vapor/latón ronca con aire turbulento (cero acorde FM noventero)."""
    t = tt(dur)
    # Dos tubos de latón ligeramente desafinados en quinta/tercera sucia + aire de vapor denso
    sag = 1.0 - 0.055 * np.exp(-t / 0.045)
    vib = 1.0 + wander(r, dur, 16, 0.014) + wander(r, dur, 44, 0.007)
    brass = np.zeros(len(t))
    for m, g in ((1.0, 1.0), (1.19, 0.68), (1.49, 0.55)):
        f = base * m * r.uniform(0.99, 1.01) * sag * vib
        tube = drive(osc(f, kind="saw") * 0.65 + osc(f * 0.5, kind="saw") * 0.35, 2.3)
        # Resonancia de bocina de latón ronca
        horn = sweep_bp(tube, f * 2.4 * (1 + wander(r, dur, 12, 0.08)), 2.2) + lp(tube, 720) * 0.55
        brass += horn * g * (0.78 + 0.32 * np.clip(wander(r, dur, 22, 0.9), -0.4, 0.8))
    # Chorro de vapor continuo y golpe de válvula al abrir
    air_jet = bp(pink(r, dur, 0.35), 420, 2600) * (0.7 + 0.5 * wander(r, dur, 38, 0.7)) * 1.55
    valve = bp(white(r, dur), 650, 3100) * np.exp(-t / 0.042) * 1.35
    x = lp(drive(brass * 0.48 + air_jet * 0.52 + valve, 1.45), 2500)
    return eq_peak(x, 220.0, 1.0, -3.0) * np.minimum(1, t / 0.018) * decay(dur, tau or dur * 0.58, 0.006)


def chuff(r, k=0.0):
    d = 0.17 - 0.05 * k
    return mix((burst(r, d, 2200, 240, d * 0.22, 0.45), 0, 1.0),
               (phys_thud(r, 0.12, 55, 165, 0.03, 1.8), 0, 0.9),
               (lp(struck(r, 0.09, 290, PLATE, 0.012, 0.4, 0.06), 2400), 0.02, 0.35))


def express(r, v):
    """Bocina ronca, vía que cae traviesa a traviesa (0,34 s) y tren que coge carrera."""
    layers = [(whistle(r, 0.62, 205), 0, 1.3), (whistle(r, 0.48, 205, 0.18), 0.60, 0.4), (steam(r, 0.5, 3400, 1200), 0.05, 0.4)]
    for i in range(6):
        layers.append((clank(r, 0.15, 200 + 22 * (i % 3), 0.02, 0.8), 0.04 + 0.052 * i, 0.5))
    at = 0.36
    for i in range(10):
        layers.append((chuff(r, i / 10), at, 0.5 + 0.02 * i))
        at += 0.13 * 0.93 ** i
    layers.append((rumble(r, 1.15, 150, 0.7) * np.clip(tt(1.15) / 0.3, 0.1, 1), 0.34, 0.8))
    return mix(*layers)


def express_hit(r, v):
    """Atropello: morro de hierro pesado, cerrojo y rasgado mecánico 1-2,5 kHz."""
    return mix((phys_thud(r, 0.32, 46, 165, 0.095, 2.4), 0, 1.35),
               (clank(r, 0.26, 118 + 16 * v, 0.026, 1.35), 0, 1.1),
               (relay(r, 740, 1.1), 0.004, 0.8),
               (dirty_buzz(r, 0.16, 1050, 2400, 40 + 5 * v), 0.008, 0.9),
               (flesh(r, 0.16, 0.6), 0.002, 0.85),
               (scrap(r, 0.42, 12, 260, 1300), 0.045, 0.95))


def express_blast(r, v):
    """Caldera que revienta: chapa abierta, vapor y chatarra seca (3-8 kHz recortados)."""
    return tame_hi(mix((boom(r, 1.35, 1.3, 4200, 4.4), 0, 1.15),
                       (lp(struck(r, 0.65, 86, PLATE, 0.12, 0.45, 0.06), 1900), 0, 0.75),
                       (steam(r, 0.95, 3600, 800, 0.25), 0.06, 0.7),
                       (boom(r, 0.55, 0.8, 2800, 2.8), 0.14, 0.5),
                       (scrap(r, 1.1, 22, 220, 1250), 0.10, 1.25)), -7.5, 4800.0)


def battery(r, v):
    """Mole que aterriza (0,16 s), palanca y transformador que coge carga."""
    d = 1.05
    f = curve(d, (0, 38), (0.4, 58), (1, 60))
    core = drive(osc(f) + 0.65 * osc(f * 2) + 0.35 * osc(f * 3), 2.3) * (1 + 0.3 * np.sin(TAU * np.cumsum(f * 0.25) / SR))
    core = (lp(core, 650) * 0.75 + bp(pink(r, d, 0.5), 140, 620) * 0.8) * bell(d, 0.4, 0.8, 1.0)
    return mix((relay(r, 620), 0, 0.7), (whoosh(r, 0.18, 180, 600, 0.7, 1.0, 1.0, 0.2, 0), 0, 0.6),
               (clank(r, 0.42, 105, 0.045, 1.5), 0.16, 1.2),
               (core, 0.22, 0.9), (piston(r, 0.18, 5, 580), 0.34, 0.75), (volt(r, 0.35, 60, 200, 0.09, 1.1), 0.42, 0.7))


def battery_plug(r, v):
    """Clavija gorda que entra."""
    return mix((relay(r, 560, 1.8), 0, 1.3), (volt(r, 0.24, 60, 200, 0.07, 1.1), 0.012, 1.0), (clank(r, 0.14, 300, 0.02, 0.5), 0.045, 0.55))


def scrap_blast(r, v):
    """Aparato agotado: estallido hueco de lata y trinquete/muelles cayendo, sin boing."""
    return tame_hi(mix((bp(pink(r, 0.24, 0.45), 130, 320) * decay(0.24, 0.06, 0.001) * 2.5, 0, 0.95),
                       (clank(r, 0.20, 240 + 30 * v, 0.025, 0.65), 0.002, 1.05),
                       (piston(r, 0.24, 7, 780), 0.015, 1.05),
                       (scrap(r, 0.62, 18, 360, 1550), 0.04, 1.25)), -5.5)


def coil(r, v):
    """La bobina suelta lo guardado: relé, carga breve y latigazo eléctrico domado."""
    charge = sweep_bp(pink(r, 0.07, 0.4), curve(0.07, (0, 320), (1, 1450)), 2.2) * bell(0.07, 0.85, 2.0, 0.4) * 1.8
    return mix((relay(r, 980, 1.1), 0, 0.8), (charge, 0.005, 0.9),
               (volt(r, 0.40, 88, 250, 0.11, 1.2), 0.055, 1.15),
               (clank(r, 0.16, 290, 0.022, 0.4), 0.055, 0.45))


def plating(r, v):
    """La coraza devuelve el golpe: cerrojo metálico pesado + zumbador sucio 1-3 kHz (cero pitido)."""
    return mix((clank(r, 0.22, 230 + 25 * v, 0.022, 1.15), 0, 1.1),
               (relay(r, 820, 1.2), 0.005, 0.85),
               (dirty_buzz(r, 0.22, 1150, 2750, 52 + 8 * v), 0.014, 0.9),
               (volt(r, 0.24, 64, 190, 0.065, 0.95), 0.018, 0.65))


# --- Ninja ---------------------------------------------------------------------------

def clones(r, v):
    """El cuerpo se rasga en dos: tela que tira, vacío y pisadas de sombra."""
    return mix((cloth(r, 0.3, 4, 700), 0, 0.9), (suck(r, 0.16, 200, 900), 0, 0.7), (phys_thud(r, 0.24, 52, 165, 0.065, 1.8), 0.16, 1.0),
               (dark_air(r, 0.75, 0.24), 0.15, 1.0), (phys_thud(r, 0.08, 95, 220, 0.018), 0.27, 0.45),
               (phys_thud(r, 0.08, 85, 205, 0.018), 0.36, 0.4), (cloth(r, 0.16, 2, 1100), 0.27, 0.4))


def clone_slash(r, v):
    """Tajo de sombra: tela oscura y filo velado, sin ruido blanco plano."""
    return mix((cloth(r, 0.22, 2, 680 + 90 * v), 0, 1.05),
               (edge(r, 0.18, 690 + 75 * v, 0.032, 0.42), 0.008, 0.48),
               (dark_air(r, 0.25, 0.075), 0.0, 1.25))


def clone_decoy(r, v):
    """El señuelo recibe el golpe: tronco hueco, papel y humo."""
    return mix((lp(struck(r, 0.22, 220, WOOD, 0.032, 0.55, 0.05), 2600), 0, 1.1),
               (phys_thud(r, 0.16, 75, 220, 0.035, 1.7), 0, 0.8),
               (burst(r, 0.28, 2200, 280, 0.055, 0.5), 0.03, 0.65), (cloth(r, 0.35, 5, 1400), 0.05, 0.7))


def star(r, at_hz, d=0.18):
    """Estrella girando: aleteo metálico rítmico y filo de acero, no ruido blanco."""
    t = tt(d)
    spin = 0.25 + 0.75 * np.maximum(0, np.sin(TAU * r.uniform(44, 58) * t + r.uniform(0, TAU))) ** 1.6
    steel = edge(r, d, at_hz * 0.52, d * 0.26, 0.5) * spin
    air = whoosh(r, d, at_hz * 0.35, at_hz * 0.9, 0.22, 2.0, 0.12, 0.2, 0.45) * spin
    return tame_hi(steel * 0.85 + air * 0.65, -4.0)


def shuriken_(r, v):
    """Cinco estrellas en abanico desde la manga."""
    x = [(cloth(r, 0.14, 2, 900), 0, 0.75)]
    for i in range(5):
        at = 0.004 + 0.022 * i
        x += [(star(r, 2100 + 240 * ((i * 2) % 5)), at, 0.82), (edge(r, 0.13, 1050 + 120 * ((i * 3) % 5), 0.02, 0.48), at, 0.42)]
    return mix(*x, (phys_thud(r, 0.09, 95, 220, 0.02), 0, 0.45))


def counter_volley(r, v):
    """Respuesta refleja: quiebro de tela y tres filos."""
    x = [(cloth(r, 0.14, 2, 1250), 0, 0.95)]
    for i in range(3):
        x += [(star(r, 1850 + 320 * i, 0.16), 0.045 + 0.036 * i, 0.85)]
    return mix(*x)


def ambush(r, v):
    """Tajo doble en círculo: capa y dos arcos de acero de distinto peso."""
    return mix((cloth(r, 0.20, 2, 720), 0, 0.85),
               (slice_(r, 0.22, 380, 1950, 0.55, 1.0, 820), 0.005, 1.0),
               (slice_(r, 0.24, 520, 2650, 0.35, 1.15, 1340), 0.082, 0.95),
               (dark_air(r, 0.30, 0.08), 0, 0.55))


def ambush_echo(r, v):
    """Otro donde termina: llega aspirado y cierra con acero."""
    return mix((suck(r, 0.07, 400, 1500), 0, 0.8), (slice_(r, 0.26, 340, 1800, 0.75, 1.0, 920), 0.05, 1.0),
               (edge(r, 0.3, 860, 0.06), 0.055, 0.45), (dark_air(r, 0.35, 0.1), 0.05, 0.8))


def smoke(r, v):
    """Vasija de cerámica que rompe y nube densa de humo suave."""
    d = 1.0
    puff = bp(pink(r, d, 0.55), 180, 950) * (1 + wander(r, d, 13, 0.55)) * decay(d, 0.28, 0.025) * 3.0
    shards = grains(r, 0.14, 10, lambda q: bp(white(q, 0.022), 1100, 2900) * decay(0.022, 0.004, 0.0002) * 2.6, 1.8)
    return mix((shards, 0, 1.05), (lp(struck(r, 0.12, 620, GLASS, 0.014, 0.4, 0.05), 2600), 0, 0.7),
               (burst(r, 0.38, 1750, 180, 0.08, 0.55), 0.012, 1.05), (puff, 0.03, 1.25))


def rush(r, v):
    """Senda ninja: impulso de pie, tela tensa y tres destellos de acero (sin boom)."""
    x = [(phys_thud(r, 0.11, 95, 230, 0.025, 1.6), 0, 0.75),
         (cloth(r, 0.34, 3, 1050), 0, 0.95),
         (whoosh(r, 0.32, 340, 2200, 0.34, 1.3, 0.45, 0.3, 0.35), 0.005, 0.8)]
    for i, at in enumerate((0.045, 0.095, 0.145)):
        x.append((edge(r, 0.14, 980 + 210 * i, 0.026, 0.55), at, 0.6 + 0.1 * i))
        x.append((slice_(r, 0.12, 720, 2500 + 250 * i, 0.18, 0.85, 1180 + 180 * i), at, 0.55 + 0.08 * i))
    return mix(*x)


def rush_echo(r, v):
    """La estela se cierra al revés."""
    return mix((suck(r, 0.12, 300, 2200), 0, 0.9), (slice_(r, 0.2, 560, 2300, 0.45, 1.0, 950), 0.10, 1.0),
               (dark_air(r, 0.3, 0.09), 0.1, 0.8), (edge(r, 0.25, 760, 0.05), 0.11, 0.4))


def swap(r, v):
    """Dos vacíos que se intercambian: aspira aquí, golpea allí."""
    return mix((suck(r, 0.12, 180, 1800), 0, 1.0), (phys_thud(r, 0.2, 65, 220, 0.05, 1.9), 0.115, 1.1),
               (burst(r, 0.2, 2400, 240, 0.035), 0.115, 0.7), (cloth(r, 0.3, 3, 1000), 0.13, 0.8),
               (relay(r, 640), 0.31, 0.5), (dark_air(r, 0.4, 0.12), 0.12, 0.65))


def swap_bomb(r, v):
    """Petardo de papel: seco, corto y con confeti."""
    paper = grains(r, 0.55, 28, lambda q: bp(pink(q, 0.03, 0.2), 850, 3800) * decay(0.03, 0.006) * 2.0, 1.2, 1.4)
    return mix((tame_hi(crack(r, 0.055, 4.4), -5.0), 0, 1.0), (tame_hi(crack(r, 0.045, 3.6), -5.0), 0.028, 0.65),
               (boom(r, 0.42, 0.7, 3600, 3.5), 0.002, 0.8), (paper, 0.05, 0.75))


def swap_back(r, v):
    """Volver al sello: el mismo vacío, corto, y pies que aterrizan."""
    return mix((suck(r, 0.09, 260, 1300), 0, 0.9), (cloth(r, 0.18, 2, 1300), 0.08, 0.85),
               (phys_thud(r, 0.13, 78, 210, 0.03), 0.088, 0.9), (lp(struck(r, 0.10, 360, WOOD, 0.016, 0.45), 2400), 0.088, 0.35))


def thousand(r, v):
    """Culminante: el ninja se disuelve en muchos. Latido, vainas que se abren y murmullo de tela."""
    swords = grains(r, 0.5, 9, lambda q: edge(q, 0.22, q.uniform(700, 1400), 0.05, 0.5), 0.9, 0.5)
    crowd = sum(cloth(r, 0.85, 7, t_)[:n(0.8)] for t_ in (520, 840, 1300)) / 2.0
    return mix((drum(r, 0.4, 58, 0.14, 0.4), 0, 1.0), (suck(r, 0.12, 200, 1600), 0, 0.6), (crowd, 0.05, 0.8),
               (swords, 0.03, 1.05), (dark_air(r, 1.2, 0.4), 0.04, 1.1), (drum(r, 0.35, 52, 0.12, 0.2), 0.20, 0.6))


def thousand_cut(r, v):
    """Un tajo de la danza: acero vivo protagonista con timbre distinto en cada variante."""
    lo, hi, w, b = ((480, 2100, 0.45, 780), (680, 2850, 0.22, 1280), (360, 1650, 0.7, 560))[v]
    return mix((edge(r, 0.16, b, 0.036, 0.58), 0.0, 0.95),
               (slice_(r, 0.14, lo, hi, w, 0.9, b * 1.15), 0.002, 0.85),
               (flesh(r, 0.06, 0.25), 0.006, 0.5))


def sheath(r, dur=0.22):
    """Envainar: roce de hoja que se estrecha y tope de guarda."""
    u = np.linspace(0, 1, n(dur))
    x = sweep_bp(pink(r, dur, 0.2), 1400 + 1800 * u, 4.0) * (0.3 + 0.7 * u) * (1 + wander(r, dur, 60, 0.5)) * 1.6
    return mix((x * np.minimum(1, u / 0.03), 0, 0.7), (clank(r, 0.12, 480, 0.018, 0.6), dur, 1.0),
               (lp(struck(r, 0.09, 290, WOOD, 0.014), 2400), dur, 0.6))


def thousand_end(r, v):
    """Remate: todo se cierra y la hoja entra en la vaina."""
    return mix((cloth(r, 0.16, 2, 800), 0, 0.8), (sheath(r, 0.15), 0.02, 1.1),
               (phys_thud(r, 0.24, 52, 145, 0.065), 0.17, 0.9), (dark_air(r, 0.45, 0.14), 0.12, 0.6))


def onecut(r, v):
    """0,42 s de quietud: roce de abrigo, el aire se retira y el pulgar suelta la guarda."""
    return mix((cloth(r, 0.16, 2, 600), 0, 0.85), (phys_thud(r, 0.18, 48, 125, 0.05), 0, 0.8),
               (suck(r, 0.40, 140, 880), 0, 0.55), (relay(r, 860, 0.6), 0.27, 0.9),
               (edge(r, 0.13, 1020, 0.05, 0.5) * np.linspace(0.2, 1, n(0.13)), 0.285, 0.4))


def single_cut(r, v):
    """Un tajo inmenso y nada más: filo, suelo que cede y hoja que queda vibrando."""
    ring = edge(r, 0.92, 610, 0.24, 0.56)
    air = whoosh(r, 0.42, 240, 4200, 0.10, 1.3, 1.0, 0.3, 0.5)
    return mix((tame_hi(crack(r, 0.04, 3.6), -5.0), 0, 0.75), (slice_(r, 0.24, 650, 3600, 0.5, 1.4, 920), 0, 1.0),
               (air, 0, 1.1), (phys_thud(r, 0.46, 42, 165, 0.11, 2.2), 0.002, 1.2),
               (ring, 0.01, 0.45), (lp(air, 900), 0.10, 0.35), (lp(air, 600), 0.19, 0.2))


def onecut_wounds(r, v):
    """Las heridas se abren a la vez: racimo de cortes en 90 ms, carne y golpe hondo."""
    x = [(phys_thud(r, 0.48, 44, 155, 0.12, 2.3), 0, 1.25), (tame_hi(crack(r, 0.045, 3.6), -5.5), 0, 0.7)]
    for i in range(6):
        at = 0 if i == 0 else r.uniform(0.008, 0.095)
        x += [(slice_(r, r.uniform(0.10, 0.2), r.uniform(420, 820), r.uniform(1700, 3200), 0.3, 0.9, r.uniform(750, 1450)), at, 0.55),
              (flesh(r, 0.13, 0.7), at + 0.008, 0.5)]
    wet = grains(r, 0.5, 14, lambda q: flesh(q, 0.05, 0.9), 1.6, 1.3)
    return mix(*x, (wet, 0.08, 0.5), (edge(r, 0.5, 430, 0.12, 0.6), 0.01, 0.35))


def onecut_rift(r, v):
    """El corte abierto muerde a quien lo cruza: rasgado hueco y tela/sombra, sin ruido blanco."""
    rip = bp(pink(r, 0.14, 0.35), 420, 2100) * (0.4 + 0.8 * np.clip(wander(r, 0.14, 65, 1.3), 0, 1)) * decay(0.14, 0.04, 0.002) * 2.2
    return mix((suck(r, 0.065, 260, 1250), 0, 0.8), (rip, 0.045, 0.95),
               (edge(r, 0.15, 520 + 90 * v, 0.032, 0.45), 0.048, 0.5),
               (dark_air(r, 0.28, 0.09), 0.04, 1.1))


def step(r, v):
    """Se quita el peso: exhalación con colchón 150-300 Hz, dos pasos y aire tenso (sin agudos chillones)."""
    d = 0.68
    breath = sweep_bp(pink(r, d, 0.4), curve(d, (0, 1150), (1, 440)) * (1 + wander(r, d, 14, 0.15)), 1.8) * decay(d, 0.16, 0.012) * 1.9
    warm = bp(pink(r, 0.55, 0.7), 150, 310) * decay(0.55, 0.16, 0.01) * 1.6
    return eq_peak(mix((breath, 0, 1.0), (warm, 0.005, 0.9),
                       (phys_thud(r, 0.11, 100, 250, 0.024), 0, 0.95),
                       (phys_thud(r, 0.11, 115, 265, 0.024), 0.095, 0.75),
                       (cloth(r, 0.24, 2, 1050), 0.085, 0.85)), 215.0, 1.0, 3.0)


def step_dash(r, v):
    """Paso veloz: latigazo de tela y destello fino de acero, sin ruido blanco."""
    return mix((phys_thud(r, 0.07, 110, 250, 0.016), 0, 0.65),
               (cloth(r, 0.19, 2, 1250 + 180 * v), 0, 1.05),
               (edge(r, 0.14, 1450 + 210 * v, 0.022, 0.52), 0.004, 0.55),
               (whoosh(r, 0.16, 620, 2600, 0.22, 1.8, 0.1, 0.2, 0.45), 0, 0.65))


def step_end(r, v):
    """Las marcas estallan una tras otra y cierran juntas."""
    x = []
    for i, at in enumerate((0.0, 0.05, 0.094, 0.132)):
        x += [(slice_(r, 0.15, 520 + 80 * i, 2100 + 360 * i, 0.4, 0.95, 860 + 150 * i), at, 0.7), (flesh(r, 0.08, 0.3), at + 0.004, 0.4)]
    return mix(*x, (phys_thud(r, 0.32, 50, 175, 0.085, 2.1), 0.165, 1.2),
               (tame_hi(crack(r, 0.04, 2.8), -5.5), 0.165, 0.75), (edge(r, 0.38, 720, 0.09), 0.17, 0.45))


# --- Orco ----------------------------------------------------------------------------

def heavy_swing(r, dur, lo, hi, w=1.2):
    """Hachas enormes: aire grave que empuja y zumbido de hierro pesado."""
    return mix((whoosh(r, dur, lo, hi, 0.3, 0.95, w, 0.4, 0.18), 0, 1.0),
               (drive(lp(pink(r, dur, 0.85), 185) * 2.8, 1.7) * bell(dur, 0.3, 1.2, 1.6), 0, 0.75),
               (edge(r, dur * 0.85, 390, dur * 0.22, 0.45), dur * 0.08, 0.35))


def whirlwind(r, v):
    """Planta el pie y tres vueltas de hacha, cada una más rápida y más aguda."""
    x = [(phys_thud(r, 0.12, 65, 185, 0.03, 1.8), 0, 0.8), (throat(r, 0.16, 112, 92, 1.2), 0, 0.38)]
    for i, at in enumerate((0.0, 0.23, 0.42)):
        x += [(whoosh(r, 0.21 - 0.02 * i, 230, 1450 + 400 * i, 0.3, 1.2, 0.45, 0.4, 0.32), at, 1.25 + 0.15 * i),
              (edge(r, 0.2, 500 + 60 * i, 0.04), at + 0.05, 0.35)]
    return mix(*x)


def whirl_spin(r, v):
    """Una vuelta: hacha pesada que pasa."""
    return mix((whoosh(r, 0.24, 170, 780 + 110 * v, 0.17, 0.9, 0.95, 0.4, 0.14), 0, 1.0),
               (edge(r, 0.18, 420 + 45 * v, 0.03, 0.42), 0.015, 0.35),
               (phys_thud(r, 0.10, 70, 175, 0.025), 0, 0.6))


def warcry(r, v):
    """Grito sostenido sobre dos golpes de tambor: formantes vivos y 150-350 Hz limpio."""
    cry = throat(r, 0.88, 148 + 10 * v, 96, 1.12, 0.95)
    return mix((hp(cry, 155), 0, 1.35),
               (drum(r, 0.58, 62, 0.18, 0.65), 0, 0.85),
               (drum(r, 0.48, 76, 0.15, 0.65), 0.21, 1.0),
               (bp(cry, 420, 1900), 0.17, 0.28))


def leap(r, v):
    """Impulso: bufido ascendente limpio, tierra que salta y cuerpo que sube."""
    return mix((phys_thud(r, 0.18, 62, 190, 0.045, 1.8), 0, 0.65),
               (throat(r, 0.34, 132, 198, 0.95, 0.8), 0, 1.1),
               (whoosh(r, 0.46, 180, 1050, 0.55, 1.0, 0.45, 0.55, 0.08), 0, 1.15),
               (debris(r, 0.38, 12, 0.25), 0.03, 0.5))


def leap_land(r, v):
    """Caída corporal pesada: bota + coraza contra tierra, distinta a la roca de boulder_hit."""
    return mix((phys_thud(r, 0.38, 52, 195, 0.085, 2.2), 0, 1.25),
               (flesh(r, 0.16, 0.35), 0, 0.85),
               (clank(r, 0.18, 185, 0.022, 0.65), 0.005, 0.65),
               (drum(r, 0.40, 56, 0.13, 0.6), 0, 0.9),
               (throat(r, 0.22, 98, 70, 1.3), 0.045, 0.55),
               (debris(r, 0.42, 10, 0.4), 0.09, 0.4))


def totem_(r, v):
    """Poste pesado que se hinca (0,18 s) con asentamiento físico desacelerando y tambor tribal."""
    log = mix((lp(struck(r, 0.36, 112, WOOD, 0.055, 0.55, 0.06), 1900), 0, 1.05),
              (ground_hit(r, 0.42, 1.0), 0, 0.95))
    # Asentamiento de piedras/madera con intervalos físicos desacelerando y timbres distintos
    settle = [
        (0.35, 165, STONE, 0.72, 1750),
        (0.495, 138, WOOD, 0.62, 1500),
        (0.59, 195, STONE, 0.48, 1300),
        (0.655, 152, WOOD, 0.35, 1100),
    ]
    layers = [(throat(r, 0.22, 92, 78, 1.3, 0.7), 0, 0.45),
              (whoosh(r, 0.19, 120, 420, 0.75, 1.0, 1.1, 0.3, 0), 0, 0.6),
              (log, 0.18, 1.15),
              (drum(r, 0.55, 60, 0.18, 0.65), 0.40, 0.95),
              (drum(r, 0.65, 52, 0.22, 0.55), 0.62, 1.0)]
    for at, hz, mat, g, cut in settle:
        layers.append((lp(struck(r, 0.14, hz, mat, 0.02, 0.42, 0.06), cut), at, g))
        layers.append((phys_thud(r, 0.10, 65, 180, 0.022), at, g * 0.65))
    return mix(*layers)


def totem_stomp(r, v):
    """Pisotón: madera hueca y tambor sordo."""
    return mix((drum(r, 0.35, 56, 0.11, 0.35), 0, 1.0),
               (lp(struck(r, 0.18, 138, WOOD, 0.032, 0.5, 0.05), 1800), 0, 0.75),
               (burst(r, 0.16, 900, 130, 0.035, 0.7), 0, 0.7))


def fissure(r, v):
    """Puñetazo y desgarro: la tierra se raja alejándose."""
    tear = sweep_bp(pink(r, 0.75, 0.5), curve(0.75, (0, 900), (1, 260)) * (1 + wander(r, 0.75, 45, 0.5)), 1.5) * (0.4 + np.clip(wander(r, 0.75, 38, 1.5), 0, 1.5)) * decay(0.75, 0.28, 0.01)
    x = [(ground_hit(r, 0.3, 0.9), 0, 0.55), (stone_crack(r, 0.35, 0.8), 0.002, 1.1), (tear, 0.03, 2.5)]
    return mix(*x, *[(stone_crack(r, 0.22, 0.8 + 0.2 * i), 0.13 + 0.12 * i, 0.8 * 0.85 ** i) for i in range(4)], (rumble(r, 0.8, 120), 0.03, 0.7))


def fissure_step(r, v):
    """Una erupción: terrón que salta hacia arriba con tierra seca."""
    spray = sweep_bp(pink(r, 0.20, 0.35), curve(0.20, (0, 620), (1, 2100)), 1.5) * decay(0.20, 0.055, 0.002) * 2.2
    return mix((phys_thud(r, 0.11, 58, 155, 0.028, 2.0), 0, 0.85),
               (spray, 0.004, 1.2), (debris(r, 0.28, 14, 0.55), 0.015, 1.0),
               (stone_crack(r, 0.14, 0.7), 0.07, 0.6))


def undying(r, v):
    """Se niega: latido hondo protagonista y gruñido contenido entre dientes."""
    heart = mix((phys_thud(r, 0.18, 38, 105, 0.055, 2.0), 0, 1.3), (phys_thud(r, 0.16, 36, 98, 0.048, 2.0), 0.15, 0.95))
    teeth = bp(throat(r, 0.76, 72, 60, 1.65, 1.05), 380, 2400) * (0.55 + 0.45 * np.sin(TAU * (20 + wander(r, 0.76, 12, 4.0)) * tt(0.76)))
    return mix((heart, 0, 1.35), (heart, 0.42, 1.05), (teeth, 0.06, 0.85), (flesh(r, 0.12, 0.25), 0, 0.4))


def undying_roar(r, v):
    """Lo devuelve todo: rugido roto que sube, suelo y sangre."""
    a = throat(r, 1.42, 76, 48, 1.9, 1.05)
    beat = 0.48 + 0.52 * np.maximum(0, np.cos(TAU * np.cumsum(curve(1.42, (0, 5.0), (1, 9.0))) / SR)) ** 0.7
    a = a * beat[:len(a)]
    b = throat(r, 0.92, 148, 205, 1.1, 1.0)
    return mix((a, 0, 1.2), (b, 0.03, 0.95), (ground_hit(r, 0.8, 1.45), 0, 1.25),
               (burst(r, 0.7, 1500, 110, 0.16, 0.7), 0.02, 0.6), (lp(a, 800), 0.22, 0.2),
               (stone_crack(r, 0.5, 1.4), 0.05, 0.5), (drum(r, 0.6, 46, 0.2, 0.25), 0, 0.8))


def boulder(r, v):
    """Arranca la peña (0,42 s): roca que cruje y se arranca del suelo, gruñido contenido."""
    grind = sweep_bp(pink(r, 0.65, 0.55), 420 * (1 + wander(r, 0.65, 50, 0.6)), 1.4) * (0.35 + np.clip(wander(r, 0.65, 30, 1.5), 0, 1.5)) * bell(0.65, 0.42, 0.4, 1.0)
    return mix((stone_crack(r, 0.42, 1.4), 0, 1.05), (grind, 0, 2.1),
               (throat(r, 0.62, 74, 102, 1.6, 0.95), 0.04, 0.55),
               (stone_crack(r, 0.48, 1.8), 0.24, 1.0), (rumble(r, 0.8, 115, 0.4), 0, 0.85), (debris(r, 0.72, 24, 0.95), 0.22, 0.7))


def boulder_throw(r, v):
    """La lanza: soltarla cuesta y el aire no quiere abrirse."""
    return mix((throat(r, 0.26, 128, 88, 1.3, 0.9), 0, 0.85), (heavy_swing(r, 0.42, 80, 330, 1.5), 0, 1.1), (debris(r, 0.3, 8, 0.4), 0.05, 0.4))


def boulder_hit(r, v):
    """Primer impacto: pura mole de piedra contra piedra y cascotes pesados."""
    return lp(mix((ground_hit(r, 1.15, 1.5), 0, 1.3),
                  (stone_crack(r, 0.85, 1.7), 0, 1.1),
                  (phys_thud(r, 0.65, 38, 135, 0.19, 2.4), 0.002, 1.1),
                  (stone_crack(r, 0.65, 1.25), 0.06, 1.0),
                  (stone_crack(r, 0.5, 1.5), 0.21, 0.7),
                  (debris(r, 1.15, 36, 1.15), 0.08, 1.05)), 2800)


def boulder_hop(r, v):
    """Rebote: golpe seco de piedra rodada en medios-graves, sin cola."""
    return mix((phys_thud(r, 0.16, 62, 175, 0.04, 2.0), 0, 1.0),
               (lp(struck(r, 0.11, 210 + 35 * v, STONE, 0.015, 0.55, 0.06), 2100), 0, 1.1),
               (debris(r, 0.24, 9, 0.45), 0.025, 0.65))


def boulder_break(r, v):
    """La peña se abre en cascotes secos: tres fracturas escalonadas y cascada seca (3-8 kHz recortados)."""
    return tame_hi(lp(mix((stone_crack(r, 0.45, 0.9), 0, 1.2),
                          (stone_crack(r, 0.45, 1.15), 0.088, 1.05),
                          (stone_crack(r, 0.45, 1.4), 0.185, 0.85),
                          (debris(r, 1.0, 38, 1.1), 0.04, 1.25)), 2900), -7.0, 4200.0)


def grudge(r, v):
    """Rencor cumplido: bufido corto, tambor y hombrera."""
    return mix((clank(r, 0.34, 215, 0.035, 0.7), 0, 1.0), (drum(r, 0.3, 82, 0.09, 0.6), 0, 0.8),
               (drum(r, 0.35, 66, 0.12, 0.6), 0.12, 1.1), (throat(r, 0.34, 128, 82, 1.2), 0.12, 0.75))


# --- Bombas --------------------------------------------------------------------------

def bomb_throw(r, v):
    """Brazo, vasija y mecha encendida."""
    return mix((cloth(r, 0.1, 1, 800), 0, 0.8), (whoosh(r, 0.28, 220, 900, 0.3, 1.1, 0.6, 0.3, 0.05), 0, 0.9),
               (tame_hi(crackle(r, 0.42, 120, 1100, 4800), -5.0) * decay(0.42, 0.25), 0.03, 0.5),
               (lp(struck(r, 0.09, 440, GLASS, 0.012, 0.35), 2600), 0, 0.3))


def bomb_fire(r, v):
    """Brea: golpe sordo y llamarada que se pega."""
    d = 1.1
    flame = sweep_bp(pink(r, d, 0.55), curve(d, (0, 1700), (0.2, 1000), (1, 330)) * (1 + wander(r, d, 24, 0.35)), 0.8, "low") * (1 + wander(r, d, 18, 0.65)) * decay(d, 0.3, 0.03) * 2.4
    return mix((boom(r, 0.45, 0.9, 3400, 3.4), 0, 0.8), (flame, 0.02, 1.5), (flesh(r, 0.16, 0.9), 0.01, 0.4),
               (tame_hi(crackle(r, 0.9, 85, 900, 4800, 0.003), -4.5) * decay(0.9, 0.35), 0.08, 0.7))


def bomb_frost(r, v):
    """Bloque de hielo que estalla: impactos inarmónicos secos y escarcha crujiente (cero campanillas FM)."""
    def ice_chunk(q):
        d = q.uniform(0.025, 0.065)
        snap = bp(white(q, d), q.uniform(700, 1400), q.uniform(2100, 3100)) * decay(d, d * 0.16, 0.0003) * 3.0
        dry = struck(q, d, q.uniform(340, 880), STONE, q.uniform(0.004, 0.009), 0.35, 0.07)
        return lp(snap * 0.7 + dry * 0.5, 3100)
    chunks = grains(r, 0.65, 24, ice_chunk, 1.65, 1.25)
    creep = lp(crackle(r, 0.65, 160, 1000, 3400, 0.0022), 3200) * decay(0.65, 0.22, 0.03)
    return tame_hi(mix((tame_hi(crack(r, 0.045, 3.0), -6.5), 0, 0.75),
                       (phys_thud(r, 0.26, 72, 210, 0.065, 1.9), 0, 1.0),
                       (chunks, 0.004, 1.05),
                       (creep, 0.055, 0.85),
                       (steam(r, 0.58, 2500, 950), 0.04, 0.45)), -8.0, 4800.0)


def bomb_tesla(r, v):
    """Pila EMP que se abre: chispazo domado, colchón grave 150-300 Hz y tres coletazos."""
    x = [(tame_hi(crack(r, 0.05, 3.6), -7.0), 0, 0.8),
         (phys_thud(r, 0.32, 90, 260, 0.09, 2.1), 0, 1.15),
         (volt(r, 0.75, 50, 210, 0.21, 1.6), 0.004, 1.15),
         (clank(r, 0.22, 320, 0.025, 0.5), 0, 0.55)]
    return eq_peak(mix(*x, *[(volt(r, 0.14, 60 - 5 * i, 210, 0.038, 1.0), 0.34 + 0.13 * i, 0.58 * 0.78 ** i) for i in range(3)]), 210.0, 1.0, 3.0)


def bomb_tax(r, v):
    """Inspección fiscal: doble sello de caucho, resorte de caja y ráfaga de folios (distinto a sísmicos)."""
    pages = grains(r, 0.92, 42, lambda q: bp(pink(q, 0.055, 0.25), 750, 3600) * decay(0.055, 0.012, 0.002) * 2.1, 1.0, 0.95)
    stamp = mix((phys_thud(r, 0.22, 75, 220, 0.055, 1.9), 0, 1.1),
                (lp(struck(r, 0.16, 175, WOOD, 0.028, 0.55, 0.05), 2200), 0, 1.0),
                (relay(r, 920, 0.8), 0, 0.75))
    return mix((stamp, 0, 1.05), (stamp, 0.165, 0.85),
               (cloth(r, 0.42, 5, 1300), 0.17, 0.85),
               (dark_air(r, 0.72, 0.24), 0.16, 0.75),
               (pages, 0.18, 1.05))


# --- Ids compartidos -----------------------------------------------------------------

def tesla_zap(r, v):
    """Descarga suelta: enemigos y ruinas también la usan."""
    return mix((tame_hi(crack(r, 0.032, 2.8), -6.5), 0, 0.65),
               (volt(r, 0.32, 78, 240, 0.075, 1.15), 0, 1.0),
               (phys_thud(r, 0.18, 125, 265, 0.05), 0, 0.8))


def turret_deploy(r, v):
    """Despliegue mecánico: golpe físico, pistón/trinquete y cerrojo sin boing."""
    return mix((clank(r, 0.3, 180, 0.03, 1.15), 0, 1.05),
               (piston(r, 0.26, 6, 640), 0.045, 0.95),
               (clank(r, 0.18, 360, 0.022, 0.45), 0.27, 0.7),
               (relay(r, 880, 0.9), 0.35, 0.6))


def mine_beep(r, v):
    """Aviso mecánico de mina: relé y zumbador sucio 1-3 kHz."""
    return mix((relay(r, 980, 1.0), 0, 1.0), (relay(r, 820, 0.85), 0.072, 0.8),
               (dirty_buzz(r, 0.15, 1200, 2700, 54), 0.04, 0.75),
               (clank(r, 0.12, 340, 0.016, 0.6), 0.13, 0.7))


def explosion(r, v):
    return mix((boom(r, 1.05, 1.1, 4400, 4.0), 0, 1.0), (debris(r, 0.85, 20, 0.7), 0.08, 0.55))


def train_horn(r, v):
    """Bocina de vapor/latón ronca con chorro de aire y retumbe de vías."""
    return mix((whistle(r, 0.92, 188, 0.52), 0, 1.1),
               (steam(r, 0.55, 3000, 1000, 0.22), 0.015, 0.55),
               (rumble(r, 0.85, 125), 0.04, 0.45))


def ninja_clone(r, v):
    return mix((cloth(r, 0.2, 2, 800), 0, 0.9), (phys_thud(r, 0.2, 62, 175, 0.055), 0.03, 0.9), (dark_air(r, 0.5, 0.15), 0.02, 1.0))


def shuriken_one(r, v):
    """Estrella única: aleteo giratorio sostenido de acero cortando aire."""
    return mix((cloth(r, 0.10, 1, 1000), 0, 0.45), (star(r, 2350 + 180 * v, 0.30), 0.015, 1.15))


def smoke_bomb(r, v):
    return mix((phys_thud(r, 0.25, 55, 165, 0.07), 0, 1.0),
               (burst(r, 0.7, 1700, 150, 0.15, 0.6) * (1 + wander(r, 0.7, 14, 0.5)), 0, 1.1),
               (bp(white(r, 0.010), 650, 3200) * decay(0.010, 0.002, 0.0002) * 2.4, 0, 0.55))


def blade_flurry(r, v):
    """Ráfaga de tres cuchillas: acero vivo de tonos distintos y látigo de tela."""
    pitches = (960, 1320, 780)
    layers = [(cloth(r, 0.26, 3, 1050), 0, 0.65)]
    for i, hz in enumerate(pitches):
        at = 0.068 * i
        layers.append((edge(r, 0.15, hz + 70 * v, 0.028, 0.55), at, 0.75 + 0.08 * i))
        layers.append((slice_(r, 0.14, 580, 2250 + 280 * (i % 2), 0.28, 0.9, hz), at, 0.78))
    return mix(*layers)


def orc_whirlwind(r, v):
    """Hacha pesada de guerra girando: viento grave y canto de acero ancho."""
    return mix((heavy_swing(r, 0.38, 115, 620, 1.25), 0, 1.05),
               (edge(r, 0.32, 340 + 35 * v, 0.065, 0.5), 0.02, 0.55),
               (heavy_swing(r, 0.30, 130, 520, 1.0), 0.17, 0.65))


def orc_warcry(r, v):
    """Rugido corto de clan: jitter orgánico y 150-350 Hz limpio."""
    return mix((throat(r, 0.78, 108 + 8 * v, 74, 1.42, 0.95), 0, 1.15), (drum(r, 0.5, 60, 0.17, 0.6), 0, 0.75))


def heavy_slam(r, v):
    """Golpe grave 80-200 Hz + roca y acero sólido (cero filtro peine digital)."""
    low = phys_thud(r, 0.52, 72, 200, 0.14, 2.1)
    steel = lp(struck(r, 0.32, 168 + 18 * v, PLATE, 0.038, 0.45, 0.06), 2100)
    rock = drive(bp(pink(r, 0.075, 0.35), 180, 2200) * decay(0.075, 0.015, 0.0004) * 3.4, 2.2)
    return mix((low, 0, 1.3), (steel, 0.002, 0.7), (rock, 0, 0.85), (debris(r, 0.55, 14, 0.7), 0.035, 0.55))


def totem_old(r, v):
    """Poste de madera clavado con impacto físico real, sin boing."""
    return mix((lp(struck(r, 0.32, 122, WOOD, 0.048, 0.52, 0.06), 1900), 0, 1.05),
               (phys_thud(r, 0.36, 58, 195, 0.095, 2.0), 0, 1.05),
               (debris(r, 0.38, 10, 0.5), 0.03, 0.45),
               (drum(r, 0.45, 74, 0.14, 0.55), 0.16, 0.8))


IN, DRY, OPEN, HUGE = (0.3, 0.14, 3200), (0.18, 0.10, 3000), (0.5, 0.20, 2800), (0.8, 0.24, 2400)


def o(loud, space=IN):
    return {"loud": loud, "room": space}


SOUNDS = {
    # Ingeniero
    "sk_tesla": (tesla, 2, o(-13.5)), "sk_tesla_charge": (tesla_charge, 1, o(-13.5)),
    "sk_turret": (turret, 1, o(-13.5)), "sk_turret_shot": (turret_shot, 3, o(-16.0, DRY)),
    "sk_mines": (mines, 1, o(-14.0)), "sk_mine_trigger": (mine_trigger, 1, o(-15.0, DRY)), "sk_mine_blast": (mine_blast, 2, o(-12.5)),
    "sk_drone": (drone, 1, o(-14.0)), "sk_drone_shot": (drone_shot, 3, o(-16.0, DRY)), "sk_drone_intercept": (drone_intercept, 1, o(-15.0, DRY)),
    "sk_hook": (hook, 1, o(-13.5)), "sk_hook_catch": (hook_catch, 2, o(-14.0)), "sk_hook_wall": (hook_wall, 1, o(-14.0)),
    "sk_fence": (fence, 1, o(-13.5)), "sk_fence_zap": (fence_zap, 3, o(-15.5, DRY)), "sk_fence_arc": (fence_arc, 2, o(-16.0, DRY)), "sk_fence_mirror": (fence_mirror, 1, o(-15.0, DRY)),
    "sk_express": (express, 1, o(-12.0, OPEN)), "sk_express_hit": (express_hit, 2, o(-13.0)), "sk_express_blast": (express_blast, 1, o(-11.5, HUGE)),
    "sk_battery": (battery, 1, o(-12.5)), "sk_battery_plug": (battery_plug, 2, o(-15.5, DRY)),
    "sk_scrap_blast": (scrap_blast, 2, o(-13.5)), "sk_coil": (coil, 1, o(-14.0)), "sk_plating": (plating, 2, o(-14.5)),
    # Ninja
    "sk_clones": (clones, 1, o(-13.5)), "sk_clone_slash": (clone_slash, 3, o(-16.0, DRY)), "sk_clone_decoy": (clone_decoy, 1, o(-14.0)),
    "sk_shuriken": (shuriken_, 2, o(-14.0)), "sk_counter_volley": (counter_volley, 1, o(-14.5)),
    "sk_ambush": (ambush, 1, o(-14.0)), "sk_ambush_echo": (ambush_echo, 1, o(-14.0)),
    "sk_smoke": (smoke, 1, o(-13.5)), "sk_rush": (rush, 2, o(-13.5)), "sk_rush_echo": (rush_echo, 1, o(-14.0)),
    "sk_swap": (swap, 1, o(-13.5)), "sk_swap_bomb": (swap_bomb, 1, o(-13.0)), "sk_swap_back": (swap_back, 1, o(-14.0)),
    "sk_thousand": (thousand, 1, o(-12.0, OPEN)), "sk_thousand_cut": (thousand_cut, 3, o(-15.0, DRY)), "sk_thousand_end": (thousand_end, 1, o(-13.5, OPEN)),
    "sk_onecut": (onecut, 1, o(-14.5, DRY)), "single_cut": (single_cut, 1, o(-11.5, HUGE)), "sk_onecut_wounds": (onecut_wounds, 1, o(-11.5, OPEN)), "sk_onecut_rift": (onecut_rift, 2, o(-16.0, DRY)),
    "sk_step": (step, 1, o(-14.0)), "sk_step_dash": (step_dash, 3, o(-15.5, DRY)), "sk_step_end": (step_end, 1, o(-12.5, OPEN)),
    # Orco
    "sk_whirlwind": (whirlwind, 1, o(-13.5)), "sk_whirl_spin": (whirl_spin, 3, o(-15.5, DRY)),
    "sk_warcry": (warcry, 2, o(-12.5, OPEN)), "sk_leap": (leap, 1, o(-13.5)), "sk_leap_land": (leap_land, 2, o(-12.5, OPEN)),
    "sk_totem": (totem_, 1, o(-13.0, OPEN)), "sk_totem_stomp": (totem_stomp, 2, o(-15.0, DRY)),
    "sk_fissure": (fissure, 1, o(-13.0, OPEN)), "sk_fissure_step": (fissure_step, 3, o(-15.5, DRY)),
    "sk_undying": (undying, 1, o(-12.5)), "sk_undying_roar": (undying_roar, 1, o(-11.5, HUGE)),
    "sk_boulder": (boulder, 1, o(-12.5, OPEN)), "sk_boulder_throw": (boulder_throw, 1, o(-13.5)), "sk_boulder_hit": (boulder_hit, 1, o(-11.5, HUGE)),
    "sk_boulder_hop": (boulder_hop, 3, o(-14.0)), "sk_boulder_break": (boulder_break, 1, o(-12.0, OPEN)),
    "sk_grudge": (grudge, 1, o(-14.0)),
    # Bombas
    "sk_bomb_throw": (bomb_throw, 2, o(-15.5, DRY)), "sk_bomb_fire": (bomb_fire, 1, o(-12.0, OPEN)), "sk_bomb_frost": (bomb_frost, 1, o(-12.5)),
    "sk_bomb_tesla": (bomb_tesla, 1, o(-12.0)), "sk_bomb_tax": (bomb_tax, 1, o(-12.5, OPEN)),
    # Compartidos
    "tesla_zap": (tesla_zap, 3, o(-14.0, DRY)), "turret_deploy": (turret_deploy, 1, o(-14.0)), "mine_beep": (mine_beep, 1, o(-15.0, DRY)),
    "explosion": (explosion, 2, o(-12.0, OPEN)), "train_horn": (train_horn, 1, o(-12.0, OPEN)), "ninja_clone": (ninja_clone, 1, o(-14.0)),
    "shuriken": (shuriken_one, 2, o(-15.0, DRY)), "smoke_bomb": (smoke_bomb, 1, o(-14.0)), "blade_flurry": (blade_flurry, 2, o(-14.0)),
    "orc_whirlwind": (orc_whirlwind, 2, o(-13.5)), "orc_warcry": (orc_warcry, 2, o(-12.5, OPEN)), "heavy_slam": (heavy_slam, 3, o(-13.0)), "totem": (totem_old, 1, o(-13.0)),
}
