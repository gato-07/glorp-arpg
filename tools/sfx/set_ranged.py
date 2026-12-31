"""Armas a distancia: una voz por arma (atk_*), los disparos genéricos, y lo que hace el proyectil al
chocar contra la piedra, al estallar o al volver a la mano.
Aquí casi nada son senos: los materiales son resonadores excitados con ruido sucio, el aire va a
rachas sueltas y las colas son rebotes contados, no una sábana de ruido."""
from lab import *


# --- Ladrillos propios ---------------------------------------------------------------

def layers(*parts):
    """Como mix, pero iguala antes el pico de cada capa: la ganancia es lo que se oye."""
    return mix(*[(norm(x), at, g) for x, at, g in parts])


def jag(r, dur, tau, depth=0.6, rate=45.0):
    """Caída a trompicones: exponencial con baches y repuntes."""
    k = np.clip(1 + wander(r, dur, rate, depth) + wander(r, dur, rate * 0.3, depth * 0.7), 0.05, 2.4)
    return decay(dur, tau, 0.0006) * k


def eq(x, *bells):
    """Campanas de ecualizador: (hz, dB, octavas)..."""
    f = np.maximum(np.fft.rfftfreq(len(x), 1 / SR), 10.0)
    db = sum(g * np.exp(-0.5 * (np.log2(f / hz) / (octs / 2)) ** 2) for hz, g, octs in bells)
    return np.fft.irfft(np.fft.rfft(x) * 10 ** (db / 20), len(x))


def solid(r, dur, freqs, tau, contact=0.004, dull=0.75, width=0.03):
    """Cuerpo real: ruido de contacto que entra en un banco de resonancias vecinas y desiguales."""
    c = n(contact)
    push = r.standard_normal(c) * np.exp(-np.arange(c) / (c * r.uniform(0.25, 0.45)))
    for _ in range(3): # el contacto rebota
        push[r.integers(0, c)] += r.choice([-1, 1]) * r.uniform(1.0, 2.5)
    t = tt(dur)
    ir = np.zeros(len(t))
    for i, f in enumerate(freqs):
        for _ in range(5):
            g = f * (1 + r.normal(0, width))
            if 20 < g < SR * 0.45:
                life = tau * (freqs[0] / f) ** 0.6 * r.uniform(0.3, 1.15)
                ir += np.sin(TAU * g * t + r.uniform(0, TAU)) * np.exp(-t / life) * dull ** i * r.uniform(0.3, 1)
    return hp(signal.fftconvolve(push, ir)[:len(t)], max(30, freqs[0] * 0.5), 1) * fade_tail(len(t), 0.3)


def pound(r, dur, f, tau, grit=1.8):
    """Golpe grave corto con piel: membrana excitada, no un seno que cae."""
    x = solid(r, dur, [f, f * 1.47, f * 2.09], tau, 0.007, 0.5, 0.05)
    return drive(norm(lp(x, f * 5) + 0.35 * norm(thump(dur, f * 1.35, f, tau * 0.8, 0.008))), grit)


def bang(r, dur=0.03, hz=9000, hits=4, spread=0.007):
    """Estampido: varios frentes que llegan apelotonados. Sin zumbido dentro."""
    x = np.zeros(n(dur + spread))
    for k in range(hits):
        at = 0 if k == 0 else int(r.uniform(0.0008, spread) * SR)
        g = bp(white(r, dur), r.uniform(250, 700), hz * r.uniform(0.6, 1.0)) * decay(dur, dur * r.uniform(0.08, 0.24), 0.0001)
        x[at:at + len(g)] += g * (1.0 if k == 0 else r.uniform(0.25, 0.8))
    return drive(norm(x) * 1.7, 1.7)


def gusts(r, dur, lo, hi, count, tau, width=0.09, slope=0.5, q=1.0):
    """Aire o fuego a rachas: bocanadas de distinto color que se pisan, cada una con su vida."""
    out = np.zeros(n(dur))
    for k in range(count):
        at = 0 if k < 2 else int(r.random() ** 1.3 * dur * 0.75 * SR)
        d = width * r.uniform(0.5, 1.7)
        f = np.exp(r.uniform(np.log(lo), np.log(hi)))
        g = sweep_bp(pink(r, d, slope), f * (1 + wander(r, d, 50, 0.25)), q * r.uniform(0.7, 1.6))
        g = norm(g) * bell(d, r.uniform(0.06, 0.3) if k >= 2 else 0.05, 0.8, r.uniform(1.2, 2.6))
        g = g[:len(out) - at]
        out[at:at + len(g)] += g * np.exp(-at / SR / tau) * r.uniform(0.45, 1.0)
    return out


def slaps(r, x, times, gains, dark=2600):
    """Rebotes contados y desiguales: cada pared devuelve otro trozo del golpe."""
    parts = [(x, 0.0, 1.0)]
    for at, g in zip(times, gains):
        lo = r.uniform(120, 420)
        y = bp(x, lo, dark * r.uniform(0.5, 1.2), 1)
        parts.append((y * jag(r, len(x) / SR, 0.09, 0.4)[:len(x)], at * r.uniform(0.92, 1.08), g))
    return mix(*parts)


def ticks(r, times, make, fall=0.8):
    """Piezas que suenan una detrás de otra, cada una distinta."""
    return mix(*[(norm(make(r)), at, fall ** i * r.uniform(0.7, 1.0)) for i, at in enumerate(times)])


def cord(r, dur, f, life=0.996, dull=0.5, contact=0.004):
    """Cuerda de verdad: una vuelta de ruido que recorre la cuerda y se gasta (Karplus-Strong)."""
    d = int(SR / f)
    x = np.zeros(n(dur))
    c = min(d, n(contact))
    x[:c] = lp(r.standard_normal(c), 5000)
    a = np.zeros(d + 2)
    a[0], a[d], a[d + 1] = 1.0, -life * (1 - dull), -life * dull
    return hp(signal.lfilter([1.0], a, x), 50) * fade_tail(len(x), 0.3)


def part(r, base, tau=0.010, dur=0.05):
    """Pieza de mecanismo: chapa gruesa que topa, seca."""
    f = base * r.uniform(0.93, 1.07)
    return solid(r, dur, [f, f * 1.63, f * 2.41, f * 3.7], tau, 0.003, 0.72, 0.03)


def spit(r, lo, hi, dur=0.014):
    """Un grano de brasa, chispa o esquirla: ruido, no pitido."""
    f = np.exp(r.uniform(np.log(lo), np.log(hi)))
    return bp(white(r, dur), f * 0.7, f * 1.5) * decay(dur, dur * r.uniform(0.08, 0.25), 0.0002)


def rubble(r, dur, count, lo, hi, spread=1.0, falloff=1.2):
    return grains(r, dur, count, lambda q: norm(spit(q, lo, hi, q.uniform(0.006, 0.022))), spread, falloff)


def leaf(r, dur, heavy=1.0):
    """Hoja gruesa que pasa: fibras que crujen, vela que se hincha y palmada al caer."""
    fib = signal.fftconvolve((r.random(n(dur)) < 0.10) * r.standard_normal(n(dur)), np.exp(-np.arange(60) / 14.0))[:n(dur)]
    sail = sweep_bp(pink(r, dur, 0.5), curve(dur, (0, 420), (0.6, 950), (1, 600)), 0.9)
    e = bell(dur, 0.7, 1.0, 1.1) * np.clip(1 + wander(r, dur, 90, 0.8), 0.1, 2)
    clap = solid(r, 0.05, [205 / heavy, 390, 640], 0.012, 0.005, 0.7, 0.08)
    return layers((bp(fib, 700, 4600) * e, 0, 1.0), (sail * e, 0, 0.5), (clap, dur * 0.72, 0.55 * heavy))


def tight(fn, limit, size=0.16, wet=0.07, dark=3000):
    """Sala corta y final marcado: los básicos rápidos no dejan niebla detrás."""
    def made(r, v):
        x = room(r, fn(r, v), size, wet, dark)[:n(limit)]
        k = n(limit * 0.35)
        if len(x) == n(limit):
            x[-k:] *= (0.5 + 0.5 * np.cos(np.linspace(0, np.pi, k)))[:, None]
        return x
    return made


# --- Lanzadas ------------------------------------------------------------------------

def shuriken_pouch(r, v):
    # Dos estrellas: sale una, sale la otra, y cada una raja el aire a su manera
    def star(f, dur):
        steel = solid(r, dur, [f, f * 1.52, f * 2.3], 0.030, 0.003, 0.6, 0.02)
        cut = whoosh(r, dur, 700, 3000, 0.10, 1.3, 0.25, 0.5, 0.25)
        for at in np.cumsum(r.uniform(0.020, 0.034, 5)): # las puntas pasan una a una
            i = int(at * SR)
            cut[i:i + 260] *= 0.35
        return layers((cut, 0, 1.0), (steel, 0, 0.40))
    gap = r.uniform(0.062, 0.078)
    return layers((solid(r, 0.05, [260, 520, 900], 0.010, 0.004, 0.6, 0.08), 0, 0.5), (star(1240 + 60 * v, 0.15), 0, 1.0),
                  (star(1530 - 50 * v, 0.17), gap, 0.65))


def kunai_set(r, v):
    # Suelta de cuero, hierro largo que hiende y el cordón del mango que flamea detrás
    iron = solid(r, 0.24, [410 + 20 * v, 1130, 2060], 0.075, 0.005, 0.6, 0.012)
    flap = ticks(r, [0.045, 0.072, 0.108, 0.137, 0.176], lambda q: bp(pink(q, 0.030, 0.4), 350, 2400) * bell(0.030, 0.25, 1, 2), 0.82)
    ringlet = ticks(r, [0.010, 0.027, 0.055], lambda q: part(q, 1450, 0.007, 0.03), 0.7)
    return layers((whoosh(r, 0.14, 420, 1900, 0.14, 0.9, 0.2, 0.45, 0.12), 0, 0.60), (rubble(r, 0.03, 12, 500, 2600), 0, 0.55),
                  (iron, 0, 0.85), (ringlet, 0, 0.55), (flap, 0, 0.60))


# --- Bumeranes -----------------------------------------------------------------------

def saw_boomerang(r, v):
    # Los dientes entran uno por uno, cada vez más juntos; la chapa vibra entre medias
    times, at, gap = [], 0.0, 0.034
    while at < 0.31:
        times.append(at)
        at += gap * r.uniform(0.75, 1.25)
        gap = max(0.013, gap * 0.90)
    teeth = ticks(r, times, lambda q: solid(q, 0.035, [q.uniform(820, 1150), 1750, 2600], 0.007, 0.003, 0.85, 0.05), 0.94)
    sheet = solid(r, 0.38, [222 + 12 * v, 505, 733, 1190], 0.09, 0.010, 0.75, 0.02) * jag(r, 0.38, 0.4, 0.7, 40)
    return layers((pound(r, 0.12, 112, 0.028), 0, 0.75), (part(r, 640), 0, 0.7), (teeth, 0, 1.2), (sheet, 0, 0.36),
                  (whoosh(r, 0.34, 300, 1700, 0.13, 1.0, 0.5, 0.45, 0.1), 0, 0.38))


def crescent_glaive(r, v):
    # Cuatro pasadas de una hoja enorme: ninguna mide, pesa ni corta igual
    parts = [(pound(r, 0.13, 96, 0.032), 0, 0.60), (solid(r, 0.46, [330, 585, 917, 1414], 0.13, 0.008, 0.6, 0.012), 0, 0.42)]
    at = 0.0
    for k, g in enumerate((1.0, 0.72, 0.52, 0.30)):
        d = r.uniform(0.09, 0.13)
        top = r.uniform(1500, 3000) * 0.84 ** k
        parts.append((whoosh(r, d, top * 0.12, top, 0.16 if k == 0 else r.uniform(0.35, 0.6), 1.0, 1.3, 0.5, r.uniform(0.05, 0.35)), at, g))
        parts.append((solid(r, 0.09, [r.uniform(560, 900), r.uniform(1300, 1800)], 0.034, 0.012, 0.7, 0.03), at + d * 0.3, 0.34 * g))
        at += r.uniform(0.112, 0.150)
    return layers(*parts)


def frost_sickle(r, v):
    # Placa de hielo que parte en tres crujidos y se desmigaja; debajo, el filo
    def fracture(q):
        f = q.uniform(540, 880)
        return layers((bang(q, 0.016, 5600, 5, 0.010), 0, 0.85), (solid(q, 0.07, [f, f * 1.73, f * 2.68], 0.014, 0.004, 0.72, 0.05), 0, 1.0))
    cracks = ticks(r, [0.0, r.uniform(0.028, 0.045), r.uniform(0.085, 0.115)], fracture, 0.88)
    creak = ticks(r, np.sort(r.uniform(0.01, 0.20, 13)), lambda q: solid(q, 0.02, [q.uniform(900, 2100)], 0.004, 0.003, 0.6, 0.08), 0.93)
    return layers((cracks, 0, 1.0), (pound(r, 0.09, 128, 0.020), 0, 0.60), (creak, 0, 0.62),
                  (whoosh(r, 0.24, 550, 2400, 0.14, 1.1, 0.3, 0.4, 0.2), 0, 0.32), (rubble(r, 0.26, 26, 1800, 4800, 0.9), 0.03, 0.38))


# --- Varitas y bastones --------------------------------------------------------------

def void_wand(r, v):
    # Un hueco en el aire: el sitio se vacía, las paredes ceden y se cierra de un chasquido implosivo
    hollow = solid(r, 0.24, [185 + 9 * v, 312, 495, 760], 0.050, 0.016, 0.72, 0.05)
    pull = gusts(r, 0.155, 320, 1600, 10, 0.4, 0.045, 0.5, 1.2) * np.linspace(0.25, 1.0, n(0.155)) ** 1.7
    shut = layers((pound(r, 0.08, 128, 0.018), 0, 0.90), (bang(r, 0.014, 3400, 3), 0, 0.65),
                  (solid(r, 0.06, [310, 580, 920], 0.012, 0.005, 0.65, 0.07), 0, 0.80))
    return layers((bang(r, 0.016, 3000, 3), 0, 0.42), (pound(r, 0.09, 132, 0.020), 0, 0.45), (hollow, 0, 0.75), (pull, 0.010, 0.82), (shut, 0.155, 0.88))


def tesla_baton(r, v):
    # Hierro que golpea y chispas que saltan cuando quieren, no un zumbido
    def leap(q):
        d = bang(q, q.uniform(0.010, 0.022), q.uniform(3500, 6500), 3, 0.005)
        return slaps(q, d, [0.007, 0.013, 0.024], [0.45, 0.3, 0.16], 3200)
    at = np.concatenate([[0.0], np.cumsum(r.uniform(0.016, 0.062, 6))])
    return layers((pound(r, 0.11, 108, 0.027), 0, 1.0), (solid(r, 0.16, [385 + 25 * v, 690, 1040], 0.030, 0.004, 0.6, 0.02), 0, 0.60),
                  (ticks(r, at, leap, 0.76), 0, 0.85), (rubble(r, 0.26, 24, 1000, 3800, 1.3), 0.01, 0.25))


def grimoire(r, v):
    # Lomo que cruje, un taco de hojas que cae de golpe y tinta soplada
    creak_at = np.cumsum(r.uniform(0.007, 0.017, 7))
    spine = ticks(r, creak_at, lambda q: solid(q, 0.03, [q.uniform(260, 330), 610, 980], 0.007, 0.004, 0.6, 0.06), 0.95)
    parts = [(pound(r, 0.08, 140, 0.016), 0, 0.38), (leaf(r, 0.060, 1.2)[n(0.020):], 0, 1.0), (spine, 0.0, 0.60)]
    at = 0.040
    for k in range(4):
        parts.append((leaf(r, (0.045, 0.040, 0.105, 0.050)[k] * r.uniform(0.9, 1.1), r.uniform(0.7, 1.1)), at, (0.42, 0.30, 0.95, 0.30)[k] * r.uniform(0.85, 1.1)))
        at += (0.034, 0.062, 0.112, 0)[k] * r.uniform(0.9, 1.15)
    parts.append((gusts(r, 0.26, 180, 700, 7, 0.14, 0.08, 0.7), 0.05, 0.38))
    return layers(*parts)


def sun_scepter(r, v):
    # Latigazo solar y llamarada viva: boca de horno y brasas, sin acordes ni campanas
    lick = gusts(r, 0.40, 280, 1500, 20, 0.24, 0.070, 0.5, 0.85)
    return layers((bang(r, 0.024, 4200, 5, 0.008), 0, 0.78), (pound(r, 0.09, 112, 0.020), 0, 0.55), (norm(lick) * jag(r, 0.40, 0.40, 0.6, 28), 0, 1.20),
                  (solid(r, 0.10, [620 + 35 * v, 990, 1510], 0.018, 0.004, 0.6, 0.04), 0, 0.22), (rubble(r, 0.34, 18, 900, 2800, 0.9), 0.03, 0.38))


def stapler(r, v):
    # Percutor de chapa, muelle que rebota y grapa que se clava en madera
    plate = solid(r, 0.09, [330 + 18 * v, 512, 790, 1240, 1870], 0.016, 0.003, 0.8, 0.04)
    wood = solid(r, 0.09, [178, 366, 592], 0.020, 0.005, 0.65, 0.05)
    coil = ticks(r, [0.0, 0.019, 0.035, 0.048, 0.058, 0.066], lambda q: cord(q, 0.045, 155, 0.95, 0.4, 0.002), 0.75)
    prongs = ticks(r, [0.0, 0.006], lambda q: solid(q, 0.02, [q.uniform(1500, 2100), 2700], 0.003, 0.002, 0.5, 0.05), 0.8)
    back = layers((part(r, 420, 0.014, 0.07), 0, 1.0), (pound(r, 0.06, 190, 0.012), 0, 0.5))
    return layers((plate, 0, 0.95), (bang(r, 0.010, 4200, 2, 0.003), 0, 0.45), (wood, 0.016, 1.0), (pound(r, 0.09, 118, 0.020), 0.016, 0.75),
                  (prongs, 0.016, 0.32), (coil, 0.024, 0.55), (back, r.uniform(0.118, 0.134), 0.62))


def arcane_staff(r, v):
    # Pértiga al suelo, cinco empujones de aire y un cielo seco que cruje
    shove = np.cumsum(np.concatenate([[0.0], r.uniform(0.012, 0.030, 4)]))
    air = ticks(r, shove, lambda q: gusts(q, 0.24, 110, 750, 6, 0.10, 0.10, 0.8, 0.8), 0.84)
    knot = [r.uniform(0.02, 0.05), r.uniform(0.08, 0.12), r.uniform(0.17, 0.23)]
    stars = mix(*[(ticks(r, np.sort(r.exponential(0.014, 9)), lambda q: solid(q, 0.02, [q.uniform(520, 1700)], 0.004, 0.004, 0.6, 0.12), 0.94), a, 0.75 ** i) for i, a in enumerate(knot)])
    return layers((solid(r, 0.12, [150, 372, 610], 0.026, 0.005, 0.7, 0.04), 0, 0.85), (pound(r, 0.18, 78, 0.046), 0, 0.85),
                  (bang(r, 0.02, 2800, 4, 0.010), 0, 0.42), (air, 0, 0.95), (stars, 0, 1.0), (bang(r, 0.03, 3600, 6, 0.016), knot[1], 0.45), (rubble(r, 0.34, 26, 600, 2300, 0.8), 0.05, 0.30))


def tuning_fork(r, v):
    # Acero macizo golpeado: dos púas que no casan y el aire que tiembla cada vez más despacio
    d = 0.55
    ph = np.cumsum(curve(d, (0, 21), (1, 8)) * (1 + wander(r, d, 9, 0.25))) / SR
    shake = 0.25 + 0.75 * np.abs(np.cos(np.pi * ph)) ** 1.5
    f = 172 + 7 * v
    fork = solid(r, d, [f, f * 2.71, f * 2.78, f * 4.9, f * 7.3], 0.22, 0.007, 0.92, 0.004)
    push = gusts(r, d, 120, 620, 14, 0.24, 0.12, 0.7, 1.1)
    return layers((bang(r, 0.014, 3200, 3), 0, 0.60), (pound(r, 0.11, 100, 0.024), 0, 0.50), (fork * shake, 0, 1.0), (push * shake, 0, 0.55),
                  (solid(r, 0.08, [620, 1090, 1730], 0.018, 0.003, 0.7, 0.03), 0, 0.60))


# --- Rayos ---------------------------------------------------------------------------

def prism_emitter(r, v):
    # El cristal cede bajo la presión y la luz sale a chorro, abrasando
    def shard(q):
        f = q.uniform(980, 1900)
        return layers((bang(q, 0.010, 4500, 3, 0.004), 0, 0.7), (solid(q, 0.05, [f, f * 1.83, f * 2.7], 0.009, 0.003, 0.6, 0.05), 0, 1.0))
    strain = ticks(r, np.concatenate([[0.0, 0.011, 0.028], np.sort(r.uniform(0.10, 0.36, 9))]), shard, 0.96)
    jet = gusts(r, 0.40, 900, 2400, 26, 0.9, 0.055, 0.45, 1.0)
    return layers((bang(r, 0.02, 5000, 4, 0.006), 0, 0.60), (pound(r, 0.12, 116, 0.028), 0, 0.72), (norm(jet) * bell(0.40, 0.45, 0.7, 0.7), 0, 0.78),
                  (strain, 0, 1.05), (rubble(r, 0.20, 18, 900, 3000), 0.30, 0.22))


def void_siphon(r, v):
    # Pulmón enorme que sorbe en cuatro tragos desiguales y se atraganta
    parts = [(pound(r, 0.18, 72, 0.050), 0, 0.90), (bang(r, 0.018, 2200, 3), 0, 0.38)]
    at = 0.0
    for g in (0.90, 0.75, 0.95, 0.55):
        d = r.uniform(0.09, 0.15)
        sip = gusts(r, d, 130, 620, 7, 0.5, 0.05, 0.7, 1.4) * bell(d, 0.10 if at == 0 else 0.75, 0.9, 0.8)
        cave = solid(r, d + 0.05, [r.uniform(98, 128), 214, 337], 0.035, 0.016, 0.7, 0.05)
        parts += [(sip, at, g), (cave, at + (0 if at == 0 else d * 0.75), 0.55 * g)]
        at += d * r.uniform(0.80, 1.10)
    return layers(*parts)


def star_orb(r, v):
    # Estallido estelar: chispazos agudos y secos sobre un núcleo vítreo breve
    def flare(q):
        d = q.uniform(0.012, 0.032)
        return bp(white(q, d), q.uniform(1600, 2800), q.uniform(4200, 7400)) * bell(d, 0.10, 0.6, 2.4)
    pops = ticks(r, np.concatenate([[0.0], np.sort(r.uniform(0.014, 0.22, 11))]), flare, 0.86)
    core = solid(r, 0.12, [920 + 40 * v, 1540, 2380], 0.022, 0.003, 0.65, 0.03)
    return layers((bang(r, 0.026, 8500, 6, 0.010), 0, 1.0), (pound(r, 0.08, 148, 0.016), 0, 0.45), (core, 0, 0.42),
                  (pops, 0, 1.10), (gusts(r, 0.30, 140, 440, 8, 0.12, 0.07, 0.7), 0, 0.38))


# --- Armas de fuego ------------------------------------------------------------------

def flint_pistol(r, v):
    # Pedernal que raspa, la cazoleta sisea y entonces truena, ronca; queda pólvora chisporroteando
    late = [0.043, 0.047, 0.040][v]
    scrape = layers((ticks(r, [0.0, 0.004, 0.009, 0.013], lambda q: solid(q, 0.025, [q.uniform(1000, 1500), 2300], 0.004, 0.003, 0.7, 0.06), 0.92), 0, 1.0), (rubble(r, 0.03, 22, 1500, 5500), 0, 0.7))
    fizz = gusts(r, 0.055, 1300, 3600, 6, 0.5, 0.022, 0.2)
    shot = layers((bang(r, 0.045, 2800, 6, 0.013), 0, 1.0), (pound(r, 0.13, 104, 0.030, 2.6), 0, 0.95), (gusts(r, 0.15, 350, 1500, 7, 0.06, 0.05, 0.5), 0, 0.55))
    ash = rubble(r, 0.30, 46, 800, 3400, 0.9, 1.0)
    return eq(layers((scrape, 0, 0.62), (fizz, 0.010, 0.42), (slaps(r, shot, [0.031, 0.083], [0.26, 0.15], 1400), late, 1.0), (ash, late + 0.03, 0.36)), (250, -7, 0.9))


def coil_revolver(r, v):
    # Condensador que se vacía de un latigazo, la bobina de cobre que lo acusa y el tambor que rueda
    whip = slaps(r, bang(r, 0.014, 10000, 3, 0.002), [0.0035, 0.009, 0.017], [0.55, 0.30, 0.16], 5000)
    copper = solid(r, 0.16, [455 + 22 * v, 718, 1090, 1610], 0.026, 0.005, 0.8, 0.012)
    turn = ticks(r, np.cumsum(r.uniform(0.019, 0.032, 6)), lambda q: part(q, 880, 0.006, 0.03), 0.93)
    return eq(layers((whip, 0, 1.0), (pound(r, 0.08, 128, 0.018, 2.4), 0, 0.85), (copper, 0.001, 0.62), (turn, 0.085, 0.50), (part(r, 520, 0.014, 0.07), 0.262, 0.52)), (260, -7, 0.9))


def mourning_pistol(r, v):
    # Disparo tapado con terciopelo; lejos, una campana de hierro que nadie toca limpia
    shot = layers((bang(r, 0.030, 1700, 5, 0.012), 0, 0.85), (pound(r, 0.14, 88, 0.034, 2.0), 0, 1.0), (gusts(r, 0.12, 200, 620, 5, 0.05, 0.05, 0.8), 0, 0.5))
    f = 311 + 11 * v
    iron = solid(r, 0.46, [f, f * 1.19, f * 1.51, f * 2.03, f * 2.7], 0.13, 0.012, 0.72, 0.003)
    sigh = gusts(r, 0.32, 380, 1100, 7, 0.5, 0.12, 0.6, 2.0) * bell(0.32, 0.5, 1.0, 1.4)
    return layers((slaps(r, shot, [0.052], [0.20], 800), 0, 1.0), (hp(iron, 260), 0.022, 0.46), (sigh, 0.08, 0.24))


def notary_rifle(r, v):
    # Chasquido seco y fino, dos paredes lejanas, cerrojo... y el sello que cae y da fe
    shot = layers((bang(r, 0.018, 13000, 3, 0.003), 0, 1.0), (pound(r, 0.09, 138, 0.020, 2.6), 0, 0.85), (gusts(r, 0.09, 700, 3000, 5, 0.04, 0.03, 0.3), 0, 0.5))
    bolt = ticks(r, [0.0, 0.038], lambda q: part(q, 700, 0.009, 0.05), 0.9)
    seal = layers((solid(r, 0.11, [142, 318, 545], 0.024, 0.006, 0.65, 0.05), 0, 1.0), (pound(r, 0.10, 92, 0.024), 0, 0.85),
                  (leaf(r, 0.040, 0.8)[n(0.024):], 0, 0.45), (part(r, 940, 0.006, 0.03), 0.030, 0.22))
    return eq(layers((slaps(r, shot, [0.058, 0.147], [0.30, 0.17], 2600), 0, 1.0), (bolt, 0.200, 0.26), (seal, [0.305, 0.320, 0.292][v], 0.36)), (255, -5, 0.8))


def storm_crossbow(r, v):
    # La cuerda pega en las palas y se queda vibrando; el rayo cae después, a su lado
    f = 74 + 4 * v
    string = lp(layers((cord(r, 0.34, f, 0.970, 0.5, 0.006), 0, 1.0), (cord(r, 0.30, f * 1.51, 0.955, 0.5, 0.004), 0.004, 0.6)), 900, 1) 
    string = string * jag(r, len(string) / SR, 0.12, 0.4, 30)
    limbs = layers((solid(r, 0.14, [196, 402, 688], 0.030, 0.005, 0.75, 0.05), 0, 1.0), (solid(r, 0.20, [530, 875, 1420], 0.040, 0.004, 0.6, 0.015), 0.003, 0.5))
    bolt = slaps(r, bang(r, 0.024, 6000, 6, 0.018), [0.021, 0.049, 0.090], [0.45, 0.32, 0.2], 2200)
    return layers((limbs, 0, 1.0), (string, 0, 0.90), (ticks(r, [0.0, 0.011, 0.026], lambda q: part(q, 480, 0.010, 0.05), 0.7), 0.012, 0.35),
                  (bolt, 0.068, 0.55), (gusts(r, 0.28, 90, 340, 8, 0.12, 0.09, 0.9), 0.075, 0.42))


def scrap_shotgun(r, v):
    # Dos bocas que discuten y un cubo de chatarra que se desparrama por el suelo
    gap = r.uniform(0.017, 0.025)
    a = layers((bang(r, 0.045, 5200, 7, 0.016), 0, 1.0), (pound(r, 0.11, 98, 0.026, 2.6), 0, 0.9))
    b = layers((bang(r, 0.040, 3600, 6, 0.016), 0, 1.0), (pound(r, 0.10, 122, 0.022, 2.6), 0, 0.7))
    def bit(q):
        f = q.uniform(420, 1700)
        return solid(q, 0.09, [f, f * 1.59, f * 2.14, f * 2.65], q.uniform(0.008, 0.026), 0.003, 0.8, 0.03)
    # Cada pieza bota dos o tres veces, cada vez más seguido
    spill = []
    for k in range(9):
        at, hop, g = r.uniform(0.05, 0.28), r.uniform(0.05, 0.09), r.uniform(0.5, 1.0)
        for _ in range(3):
            spill.append((norm(bit(r)), at, g))
            at, hop, g = at + hop, hop * 0.62, g * 0.55
    return eq(layers((a, 0, 1.0), (b, gap, 0.80), (mix(*spill), 0, 0.62)), (255, -7, 0.9))


def ember_blunderbuss(r, v):
    # El suelo cede, la boca vomita fuego a borbotones y llueven brasas
    sub = drive(osc(38 + 9 * np.exp(-tt(0.62) / 0.05)) * jag(r, 0.62, 0.17, 0.35, 14), 1.8)
    vomit = gusts(r, 0.55, 140, 800, 22, 0.20, 0.10, 0.6, 0.8)
    coals = layers((rubble(r, 0.62, 30, 600, 2800, 0.75, 0.7), 0, 1.0), (ticks(r, np.sort(r.uniform(0.1, 0.55, 6)), lambda q: bang(q, 0.012, 3000, 3), 0.9), 0, 0.8))
    return eq(layers((bang(r, 0.05, 2400, 7, 0.020), 0, 0.75), (sub, 0, 0.42), (pound(r, 0.24, 72, 0.060, 2.6), 0, 0.95), (vomit, 0, 1.15), (coals, 0.08, 0.70)), (260, -6, 0.9))


# --- Compartidos ---------------------------------------------------------------------

def shoot(r, v):
    # Lanzador de aparato: émbolo, válvula y soplo seco
    tube = solid(r, 0.15, [195 + 10 * v, 368, 615], 0.032, 0.006, 0.6, 0.04)
    return layers((tube, 0, 0.85), (bang(r, 0.011, 4400, 3), 0, 0.65), (pound(r, 0.09, 158, 0.022), 0, 0.52),
                  (gusts(r, 0.14, 950, 2800, 7, 0.06, 0.035, 0.3), 0, 0.90), (part(r, 1180, 0.009, 0.04), 0.018, 0.62))


def gunshot(r, v):
    shot = layers((bang(r, 0.026, 6500, 4, 0.006), 0, 1.0), (pound(r, 0.10, 112, 0.022, 2.5), 0, 0.90))
    slide = layers((part(r, 610, 0.012, 0.06), 0, 1.0), (part(r, 830, 0.009, 0.05), 0.044, 0.85))
    return eq(layers((slaps(r, shot, [0.034, 0.071], [0.34, 0.16], 1900), 0, 1.0), (slide, 0.110, 0.46)), (255, -6, 0.9))


def shotgun(r, v):
    # Un muro de perdigones y, bien separada, la corredera: atrás y adelante
    wall = layers((bang(r, 0.060, 3400, 11, 0.030), 0, 1.0), (pound(r, 0.16, 84, 0.036, 2.6), 0, 0.95), (gusts(r, 0.16, 400, 1700, 9, 0.08, 0.05, 0.4), 0, 0.55))
    rack = ticks(r, [0.0, 0.022, 0.105, 0.121], lambda q: layers((part(q, 390, 0.016, 0.08), 0, 1.0), (rubble(q, 0.03, 9, 700, 2600), 0, 0.5)), 0.97)
    return eq(layers((slaps(r, wall, [0.090], [0.22], 1100), 0, 1.0), (rack, 0.300, 0.50)), (255, -6, 0.9))


def cannon(r, v):
    sub = drive(osc(34 + 8 * np.exp(-tt(0.80) / 0.06)) * jag(r, 0.80, 0.22, 0.3, 10), 1.8)
    shot = layers((bang(r, 0.055, 1900, 7, 0.022), 0, 1.0), (pound(r, 0.24, 60, 0.060, 2.4), 0, 1.0))
    iron = solid(r, 0.5, [118, 197, 301, 466], 0.11, 0.010, 0.75, 0.015)
    return eq(layers((slaps(r, shot, [0.125, 0.270], [0.34, 0.20], 700), 0, 1.0), (sub, 0, 0.45), (iron, 0, 0.62), (gusts(r, 0.4, 110, 480, 9, 0.18, 0.12, 0.8), 0.01, 0.75)), (260, -4, 0.9))


def beam(r, v):
    # Chorro concentrado que arranca de un latigazo y abrasa con presión enfocada
    jet = gusts(r, 0.34, 1150, 3400, 24, 0.5, 0.04, 0.2, 1.6) * bell(0.34, 0.06, 0.5, 0.8) * jag(r, 0.34, 0.26, 0.45, 55)
    return layers((bang(r, 0.018, 6500, 4), 0, 0.80), (pound(r, 0.08, 134, 0.018), 0, 0.42), (jet, 0, 1.15), (rubble(r, 0.30, 30, 1400, 4400, 0.9), 0.02, 0.42))


def boomerang(r, v):
    # Madera curva: golpe seco al soltar y giro rápido de cuatro paladas cortas
    parts = [(solid(r, 0.07, [245, 510, 860], 0.016, 0.004, 0.70, 0.04), 0, 0.95), (pound(r, 0.07, 155, 0.016), 0, 0.22)]
    at = 0.0
    for k, g in enumerate((1.0, 0.80, 0.60, 0.38)):
        d = r.uniform(0.055, 0.072)
        parts.append((whoosh(r, d, 460, r.uniform(1450, 2100), 0.18 if k == 0 else 0.48, 1.2, 1.1, 0.4, 0.0), at, g))
        at += r.uniform(0.066, 0.082)
    return layers(*parts)


def boomerang_catch(r, v):
    # Guante de cuero que cierra: palma, crujido y peso
    palm = solid(r, 0.17, [205 + 9 * v, 285, 418], 0.034, 0.009, 0.6, 0.07)
    creak = ticks(r, np.cumsum(r.uniform(0.008, 0.018, 5)), lambda q: solid(q, 0.02, [q.uniform(420, 760)], 0.005, 0.004, 0.6, 0.1), 0.85)
    return layers((palm, 0, 1.0), (pound(r, 0.12, 152, 0.032), 0, 0.60), (bp(pink(r, 0.05, 0.4), 300, 2200) * decay(0.05, 0.012), 0, 0.60), (creak, 0.020, 0.75), (leaf(r, 0.06, 1.0), 0.015, 0.30))


def imp_wall(r, v):
    # Piedra: masa que acusa el golpe, lasca que salta y arenilla que cae
    stone = solid(r, 0.20, [168 + 11 * v, 257, 391, 644], 0.042, 0.006, 0.72, 0.09)
    flake = ticks(r, [r.uniform(0.018, 0.03), r.uniform(0.06, 0.09), r.uniform(0.12, 0.15)], lambda q: solid(q, 0.03, [q.uniform(700, 1300), 1900], 0.006, 0.003, 0.6, 0.1), 0.7)
    return layers((stone, 0, 1.0), (bang(r, 0.014, 3800, 4), 0, 0.62), (flake, 0, 0.36), (rubble(r, 0.24, 30, 500, 2400, 0.9), 0.008, 0.42))


def shot_blast(r, v):
    # Revienta contra el suelo: dos empujones y tierra que sube y vuelve a caer
    push = layers((bang(r, 0.050, 5500, 9, 0.024), 0, 1.0), (pound(r, 0.17, 76, 0.040, 2.6), 0, 1.0))
    second = layers((bang(r, 0.050, 1500, 6, 0.030), 0, 0.8), (pound(r, 0.15, 58, 0.040, 2.2), 0, 1.0))
    clod = lambda q: solid(q, 0.05, [q.uniform(130, 330), q.uniform(420, 700)], 0.010, 0.006, 0.7, 0.12)
    fallen = ticks(r, np.sort(0.20 + 0.42 * r.beta(2, 2.5, 22)), clod, 0.97)
    return eq(layers((push, 0, 1.0), (second, r.uniform(0.060, 0.075), 0.70), (rubble(r, 0.55, 70, 450, 2600, 0.7, 0.8), 0.03, 0.50), (fallen, 0, 0.55)), (250, -5, 0.8))


GUN = (0.24, 0.09, 2400)

SOUNDS = {
    "atk_shuriken_pouch_1h": (tight(shuriken_pouch, 0.30), 3, {"loud": -15.0}),
    "atk_kunai_set_1h": (tight(kunai_set, 0.32), 3, {"loud": -15.0}),
    "atk_saw_boomerang_1h": (tight(saw_boomerang, 0.44), 3, {"loud": -15.0}),
    "atk_crescent_glaive_1h": (tight(crescent_glaive, 0.52, 0.22, 0.09), 3, {"loud": -15.0}),
    "atk_frost_sickle_1h": (tight(frost_sickle, 0.40, 0.18, 0.08), 3, {"loud": -15.0}),
    "atk_void_wand_1h": (tight(void_wand, 0.40, 0.20, 0.09, 1600), 3, {"loud": -14.5}),
    "atk_tesla_baton_1h": (tight(tesla_baton, 0.38), 3, {"loud": -15.0}),
    "atk_grimoire_1h": (tight(grimoire, 0.44), 3, {"loud": -14.5}),
    "atk_sun_scepter_1h": (tight(sun_scepter, 0.45, 0.20, 0.08, 2400), 3, {"loud": -14.5}),
    "atk_stapler_1h": (tight(stapler, 0.28), 3, {"loud": -14.5}),
    "atk_arcane_staff_2h": (tight(arcane_staff, 0.58, 0.30, 0.10, 2200), 3, {"loud": -14.0}),
    "atk_tuning_fork_2h": (tight(tuning_fork, 0.66, 0.26, 0.09, 2200), 3, {"loud": -14.0}),
    "atk_prism_emitter_2h": (tight(prism_emitter, 0.55, 0.22, 0.08), 3, {"loud": -14.0}),
    "atk_void_siphon_2h": (tight(void_siphon, 0.62, 0.26, 0.09, 1500), 3, {"loud": -14.0}),
    "atk_star_orb_1h": (tight(star_orb, 0.40, 0.18, 0.08), 3, {"loud": -14.5}),
    "atk_flint_pistol_1h": (tight(flint_pistol, 0.45, *GUN), 3, {"loud": -14.0}),
    "atk_coil_revolver_1h": (tight(coil_revolver, 0.36), 3, {"loud": -14.0}),
    "atk_mourning_pistol_1h": (tight(mourning_pistol, 0.60, 0.30, 0.10, 1500), 3, {"loud": -14.0}),
    "atk_notary_rifle_2h": (tight(notary_rifle, 0.52, *GUN), 3, {"loud": -13.5}),
    "atk_storm_crossbow_2h": (tight(storm_crossbow, 0.50, 0.22, 0.08), 3, {"loud": -14.0}),
    "atk_scrap_shotgun_2h": (tight(scrap_shotgun, 0.62, *GUN), 3, {"loud": -13.5}),
    "atk_ember_blunderbuss_2h": (tight(ember_blunderbuss, 0.90, 0.35, 0.09, 1200), 3, {"loud": -13.5}),
    "shoot": (tight(shoot, 0.26), 3, {"loud": -15.5}),
    "gunshot": (tight(gunshot, 0.36, *GUN), 3, {"loud": -14.0}),
    "shotgun": (tight(shotgun, 0.62, *GUN), 2, {"loud": -13.5}),
    "cannon": (tight(cannon, 1.0, 0.40, 0.09, 1000), 2, {"loud": -13.5}),
    "beam": (tight(beam, 0.42), 2, {"loud": -14.5}),
    "boomerang": (tight(boomerang, 0.42), 2, {"loud": -15.0}),
    "boomerang_catch": (tight(boomerang_catch, 0.26), 3, {"loud": -17.5}),
    "imp_wall": (tight(imp_wall, 0.32, 0.20, 0.08), 3, {"loud": -16.0}),
    "shot_blast": (tight(shot_blast, 0.85, 0.30, 0.09, 1600), 3, {"loud": -13.5}),
}
