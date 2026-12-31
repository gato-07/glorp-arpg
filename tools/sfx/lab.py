"""Taller de sonido de GLORP: ladrillos para sintetizar efectos de combate en alta calidad.

Todo sale de aquí: ninguna grabación ajena. Trabaja en float64 mono a 44,1 kHz; `room` abre el estéreo.
Cada sonido es una función `f(r)` que recibe su propio azar (np.random.Generator) y devuelve muestras.
"""
import numpy as np
from scipy import signal

SR = 44100
TAU = 2.0 * np.pi


# --- Tiempo y envolventes ------------------------------------------------------------

def n(dur):
    return max(8, int(round(dur * SR)))


def tt(dur):
    return np.arange(n(dur)) / SR


def decay(dur, tau, attack=0.001):
    """Caída exponencial (tau en segundos), con ataque y final limpios."""
    t = tt(dur)
    e = np.exp(-t / tau) * np.minimum(1.0, t / max(attack, 1e-5))
    return e * fade_tail(len(e))


def bell(dur, peak=0.45, up=2.0, down=2.0):
    """Subida y bajada: máximo en `peak` (0..1) con cada ladera a su exponente."""
    u = np.linspace(0.0, 1.0, n(dur))
    a = np.clip(u / peak, 0, 1) ** up
    b = np.clip((1 - u) / (1 - peak), 0, 1) ** down
    return a * b


def fade_tail(count, frac=0.12):
    w = np.ones(count)
    k = max(2, int(count * frac))
    w[-k:] = 0.5 + 0.5 * np.cos(np.linspace(0, np.pi, k))
    return w


def curve(dur, *points):
    """Curva por tramos en escala logarítmica: (u, valor)... con u de 0 a 1. Para frecuencias."""
    u = np.linspace(0.0, 1.0, n(dur))
    p = np.array(points, dtype=float)
    return np.exp(np.interp(u, p[:, 0], np.log(np.maximum(p[:, 1], 1e-6))))


# --- Fuentes -------------------------------------------------------------------------

def white(r, dur):
    return r.standard_normal(n(dur)) * 0.33


def pink(r, dur, slope=0.5):
    """Ruido con pendiente: 0.5 = rosa, 1.0 = marrón."""
    c = n(dur)
    s = np.fft.rfft(r.standard_normal(c))
    f = np.maximum(np.fft.rfftfreq(c, 1 / SR), 20.0)
    x = np.fft.irfft(s / f ** slope, c)
    return x / (np.std(x) + 1e-9) * 0.33


def osc(freq, dur=None, kind="sine", phase=0.0):
    """freq: número (con dur) o curva muestra a muestra. saw y square salen sin aliasing (aditivas)."""
    f = np.full(n(dur), float(freq)) if np.isscalar(freq) else np.asarray(freq, dtype=float)
    ph = TAU * np.cumsum(f) / SR + phase
    if kind == "sine":
        return np.sin(ph)
    out = np.zeros(len(f))
    top = int(min(60, SR * 0.45 / max(20.0, f.min())))
    for k in range(1, top + 1):
        if kind == "square" and k % 2 == 0:
            continue
        out += np.sin(ph * k) / k * (f * k < SR * 0.45)
    return out * (0.6 if kind == "saw" else 0.8)


def wander(r, dur, rate=8.0, depth=1.0):
    """Azar lento y suave en -depth..depth: para que nada sea recto."""
    c = n(dur)
    k = max(4, int(dur * rate) + 4)
    return np.interp(np.linspace(0, k - 1, c), np.arange(k), r.uniform(-1, 1, k)) * depth


# --- Filtros -------------------------------------------------------------------------

def lp(x, hz, order=2):
    return signal.sosfilt(signal.butter(order, min(hz, SR * 0.45), "low", fs=SR, output="sos"), x)


def hp(x, hz, order=2):
    return signal.sosfilt(signal.butter(order, max(hz, 10.0), "high", fs=SR, output="sos"), x)


def bp(x, lo, hi, order=2):
    return hp(lp(x, hi, order), lo, order)


def sweep_bp(x, freq, q=1.5, mode="band"):
    """Filtro de estado con frecuencia variable (número o curva). mode: band, low o high."""
    f = np.full(len(x), float(freq)) if np.isscalar(freq) else np.interp(np.linspace(0, 1, len(x)), np.linspace(0, 1, len(freq)), freq)
    g = np.tan(np.pi * np.clip(f, 20, SR * 0.45) / SR)
    k = 1.0 / q
    a1 = 1.0 / (1.0 + g * (g + k))
    a2 = g * a1
    a3 = g * a2
    ic1 = ic2 = 0.0
    out = np.empty(len(x))
    pick = {"band": 0, "low": 1, "high": 2}[mode]
    xs, l1, l2, l3 = x.tolist(), a1.tolist(), a2.tolist(), a3.tolist()
    for i, v0 in enumerate(xs):
        v3 = v0 - ic2
        v1 = l1[i] * ic1 + l2[i] * v3
        v2 = ic2 + l2[i] * ic1 + l3[i] * v3
        ic1 = 2 * v1 - ic1
        ic2 = 2 * v2 - ic2
        out[i] = v1 * k if pick == 0 else (v2 if pick == 1 else v0 - k * v1 - v2)
    return out


def drive(x, amount=2.0):
    """Saturación cálida: da cuerpo y armónicos sin recortar."""
    return np.tanh(x * amount) / np.tanh(amount)


def tilt(x, db, pivot=1000.0):
    """Aclara (db > 0) u oscurece (db < 0) girando el espectro alrededor de pivot."""
    s = np.fft.rfft(x)
    f = np.maximum(np.fft.rfftfreq(len(x), 1 / SR), 30.0)
    return np.fft.irfft(s * 10 ** (np.clip(np.log2(f / pivot), -4, 4) * db / 4 / 20), len(x))


# --- Ladrillos de combate ------------------------------------------------------------

def whoosh(r, dur, lo, hi, peak=0.3, q=1.2, weight=0.5, flutter=0.35, edge=0.4):
    """Algo que corta el aire: el tono sube con la velocidad y cae al pasar. weight = masa grave;
    edge = filo: un silbido estrecho con peine que insinúa el material. Sube de golpe y se va despacio."""
    env = bell(dur, peak, 2.6, 1.8)
    f = lo * (hi / lo) ** env * (1 + wander(r, dur, 30, 0.10))
    x = _torn(r, dur, f, q) * 1.5
    if edge > 0:
        e = sweep_bp(white(r, dur), np.minimum(f * 4.2, 14000), 9.0)
        d = r.integers(18, 46)
        e[d:] += e[:-d] * 0.7
        x += e * env ** 1.5 * edge * 1.6
    if weight > 0:
        x += drive(sweep_bp(pink(r, dur, 0.8), f * 0.32, 1.0) * 2.0, 1.6) * weight
    rough = 1.0 + wander(r, dur, 38.0, flutter) + lp(white(r, dur), 220) * 3.0 * flutter
    return drive(x * env * rough, 1.3)


def _torn(r, dur, f, q):
    """Aire desgarrado: remolinos que pasan cada uno a su tiempo. Un solo filtro suena a sintetizador."""
    x = np.zeros(n(dur))
    for k in range(7):
        ratio = 2 ** r.uniform(-1.1, 1.9)
        late = int(r.normal(0, 0.05) * len(x))
        src = pink(r, dur, r.uniform(0.2, 0.6)) * np.clip(0.55 + wander(r, dur, r.uniform(25, 90), 0.75), 0, None)
        x += sweep_bp(src, np.minimum(np.roll(f, late) * ratio, 15000), q * r.uniform(0.7, 2.0)) / ratio ** 0.35
    return x * 0.55


def crack(r, dur=0.05, bite=4.0):
    """Latigazo de disparo o de rayo: onda de choque y ruido comprimido. Violencia en los primeros 20 ms."""
    t = tt(dur)
    shock = np.sin(TAU * 420 * t) * np.exp(-t / 0.0016) * 1.6
    body = bp(white(r, dur), 700, 14000) * np.exp(-t / (dur * 0.16)) * 3.0
    return drive(shock + body, bite) * fade_tail(len(t))


def thump(dur, f0, f1, tau=None, punch=0.03, grit=1.5):
    """Golpe de cuerpo: seno que cae de f0 a f1."""
    t = tt(dur)
    f = f1 + (f0 - f1) * np.exp(-t / punch)
    return drive(osc(f), grit) * decay(dur, tau or dur * 0.28, 0.0015)


def click(r, dur=0.006, lo=1500, hi=9000):
    """Transitorio: lo que hace que un golpe se note."""
    x = bp(white(r, dur + 0.01), lo, hi)
    return x * decay(dur + 0.01, dur * 0.35, 0.0002) * 3.0


def burst(r, dur, c0, c1, tau=None, slope=0.4, q=0.8):
    """Estallido de aire: ruido con filtro que se cierra de c0 a c1 Hz."""
    x = sweep_bp(pink(r, dur, slope), curve(dur, (0, c0), (1, c1)), q, "low")
    return x * decay(dur, tau or dur * 0.25, 0.0008) * 2.0


def modes(r, dur, freqs, taus, amps=None, spread=0.004, attack=0.0008):
    """Cuerpo que resuena: suma de modos amortiguados, cada uno batiendo con su gemelo."""
    t = tt(dur)
    out = np.zeros(len(t))
    taus = [taus * (freqs[0] / f) ** 0.6 for f in freqs] if np.isscalar(taus) else taus
    amps = amps if amps is not None else [1.0 / (i + 1) ** 0.6 for i in range(len(freqs))]
    for f, tau, a in zip(freqs, taus, amps):
        for s in (0.0, r.uniform(-spread, spread)):
            if f * (1 + s) < SR * 0.45:
                out += np.sin(TAU * f * (1 + s) * t + r.uniform(0, TAU)) * np.exp(-t / tau) * a * 0.5
    return out * np.minimum(1.0, t / attack) * fade_tail(len(t))


STEEL = (1.0, 2.76, 5.40, 8.93, 13.3)      # barra libre: hojas
PLATE = (1.0, 1.59, 2.14, 2.65, 3.16, 4.15, 5.07)  # chapa, escudos, chatarra
BELL = (0.5, 1.0, 1.19, 1.5, 2.0, 2.52, 3.0, 4.1)
GLASS = (1.0, 2.32, 4.25, 6.63, 9.38)
WOOD = (1.0, 2.57, 4.1)


def struck(r, dur, base, table=STEEL, tau=0.12, bright=0.6, jitter=0.01):
    """Objeto golpeado de un material: base en Hz, tau del modo grave. Salvo la campana, que se queda
    afinada, cada modo lleva satélites desiguales, cede un poco de tono al recibir el golpe y se excita
    con un contacto sucio: modos puros y limpios suenan a sintetizador."""
    fr = [base * m * (1 + r.uniform(-jitter, jitter)) for m in table]
    clean = modes(r, dur, fr, tau, [bright ** i for i in range(len(fr))])
    if table is BELL:
        return clean
    t = tt(dur)
    short = dur < 0.12
    sag = np.cumsum(1 + 0.02 * np.exp(-t / 0.008)) / SR
    out = np.zeros(len(t))
    for i, f in enumerate(fr):
        for k in range(2 if short else 4):
            g = f * (1 + (r.normal(0, 0.035) if k else 0))
            if g < SR * 0.45:
                life = tau * (fr[0] / g) ** 0.75 * r.uniform(0.35, 1.1)
                out += np.sin(TAU * g * sag + r.uniform(0, TAU)) * np.exp(-t / life) * bright ** i * (0.6 if k else 1.0) * r.uniform(0.5, 1)
    for _ in range(0 if short else 16):
        g = min(base * np.exp(r.uniform(0.5, 3.2)), 12500)
        out += np.sin(TAU * g * sag + r.uniform(0, TAU)) * np.exp(-t / (tau * r.uniform(0.08, 0.35))) * r.uniform(0.05, 0.3)
    c = n(r.uniform(0.0015, 0.004))
    hit = r.standard_normal(c) * np.exp(-np.arange(c) / (c * 0.3))
    hit[0] += 2.0
    out = signal.fftconvolve(out, hit)[:len(t)] * fade_tail(len(t))
    return out * (np.sqrt(np.mean(clean ** 2)) / (np.sqrt(np.mean(out ** 2)) + 1e-9))


def grains(r, dur, count, make, spread=1.0, falloff=1.5):
    """Lluvia de granos: `make(r)` da cada uno. Se apiñan al principio si spread > 1. Escombros, chispas, astillas."""
    out = np.zeros(n(dur))
    for _ in range(count):
        u = r.random() ** spread
        g = make(r)
        at = int(u * len(out))
        g = g[:len(out) - at]
        out[at:at + len(g)] += g * (1 - u) ** falloff * r.uniform(0.35, 1.0)
    return out


def crackle(r, dur, rate=180.0, lo=1200, hi=11000, tau=0.0016):
    """Chasquidos sueltos: arcos, brasas, hielo que cede. rate = chasquidos por segundo."""
    x = np.zeros(n(dur))
    k = r.poisson(rate * dur)
    x[r.integers(0, len(x), k)] = r.normal(0, 1, k)
    h = np.exp(-np.arange(int(tau * 8 * SR)) / (tau * SR)) * r.standard_normal(int(tau * 8 * SR))
    return bp(signal.fftconvolve(x, h)[:len(x)], lo, hi) * 1.2


def arc(r, dur, base=95.0, rate=260.0):
    """Arco eléctrico: zumbido roto en ráfagas más chasquidos."""
    gate = np.clip(wander(r, dur, 70.0, 1.6), 0, 1)
    buzz = osc(base * (1 + wander(r, dur, 45.0, 0.12)), kind="saw")
    buzz = drive(buzz + 0.6 * osc(base * 2.02 * (1 + wander(r, dur, 60.0, 0.2)), kind="saw"), 3.0)
    return (hp(buzz, 500) * gate * 0.55 + crackle(r, dur, rate, 1800, 14000) * (0.35 + gate))


def flesh(r, dur=0.12, wet=0.6):
    """Impacto blando: carne, baba. wet = cuánto chapotea."""
    x = burst(r, dur, 1900, 240, dur * 0.22, 0.5, 1.1)
    f = 420 * (1 + wander(r, dur, 60, 0.45)) * curve(dur, (0, 1.4), (1, 0.55))
    return x + sweep_bp(pink(r, dur, 0.4), f, 5.0) * decay(dur, dur * 0.35) * wet * 4.0


def shimmer(r, dur, freqs, rate=9.0, attack=0.02, tau=None):
    """Brillo mágico: parciales que titilan cada uno a su aire."""
    out = np.zeros(n(dur))
    for f in freqs:
        for d in (1.0, 1.0 + r.uniform(0.002, 0.007)):
            out += osc(f * d * (1 + wander(r, dur, 5, 0.002)), phase=r.uniform(0, TAU)) * (0.5 + wander(r, dur, rate, 0.5))
    return out / len(freqs) * decay(dur, tau or dur * 0.35, attack)


def voices(r, dur, notes, vowel="a", breath=0.15):
    """Coro sin palabras. vowel: a, o, u, e."""
    form = {"a": (730, 1090, 2440), "o": (500, 850, 2400), "u": (320, 800, 2240), "e": (530, 1840, 2480)}[vowel]
    src = np.zeros(n(dur))
    for f in notes:
        for _ in range(3):
            vib = 1 + 0.006 * np.sin(TAU * r.uniform(4.6, 5.8) * tt(dur) + r.uniform(0, TAU)) + r.uniform(-0.006, 0.006)
            src += osc(f * vib, kind="saw", phase=r.uniform(0, TAU))
    src = src / (len(notes) * 3) + white(r, dur) * breath
    return sum(sweep_bp(src, fo, 9.0) * g for fo, g in zip(form, (1.0, 0.7, 0.35))) * 3.0


def growl(r, dur, f0, f1, rough=0.6, size=1.0):
    """Garganta grande: rugidos. size > 1 = bestia mayor."""
    f = curve(dur, (0, f0), (0.25, f0 * 1.15), (1, f1)) * (1 + wander(r, dur, 26, 0.10 * rough))
    src = osc(f, kind="saw") * (1 + rough * np.sign(np.sin(TAU * np.cumsum(f * 0.5) / SR)) * 0.5) + pink(r, dur, 0.4) * rough
    x = sum(sweep_bp(src, fo / size * (1 + wander(r, dur, 7, 0.15)), 4.0) * g for fo, g in ((520, 1.0), (1150, 0.6), (2500, 0.3)))
    return drive(x * 2.0 + lp(src, 260 / size) * 0.7, 1.8)


# --- Montaje -------------------------------------------------------------------------

def mix(*layers):
    """mix((x, retraso_s, ganancia), ...). El sonido mide lo que haga falta."""
    total = max(int(at * SR) + len(x) for x, at, _ in layers)
    out = np.zeros(total)
    for x, at, g in layers:
        i = int(at * SR)
        out[i:i + len(x)] += x * g
    return out


def norm(x, peak=1.0):
    return x / (np.max(np.abs(x)) + 1e-9) * peak


def room(r, x, size=0.35, wet=0.18, dark=3500, predelay=0.008):
    """Sala: primeras reflexiones y cola difusa distinta en cada oído. Devuelve estéreo (N, 2)."""
    c = n(size * 1.6)
    t = np.arange(c) / SR
    out = np.zeros((len(x) + c + int(predelay * SR), 2))
    for ch in range(2):
        ir = lp(r.standard_normal(c), dark, 1) * np.exp(-t / (size * 0.28)) * np.minimum(1, t / 0.012)
        for _ in range(7):
            ir[r.integers(int(0.004 * SR), int(0.045 * SR))] += r.choice([-1, 1]) * r.uniform(2, 6)
        ir /= np.sqrt(np.sum(ir ** 2)) + 1e-9
        y = signal.fftconvolve(hp(x, 140), ir)
        i = int(predelay * SR)
        out[:len(x), ch] += x
        out[i:i + len(y), ch] += y * wet
    return out


def master(x, loud=-13.0, peak=-1.0, tail_db=-55.0):
    """Cierra un sonido: quita continua, iguala el volumen percibido (dB del tramo de 50 ms más fuerte),
    contiene los picos sin recortar y corta el silencio final. Siempre devuelve estéreo."""
    if x.ndim == 1:
        x = np.stack([x, x], 1)
    x = np.stack([hp(x[:, c], 28) for c in range(2)], 1)
    x = x * 10 ** ((loud - loudness(x)) / 20)
    ceil = 10 ** (peak / 20)
    for _ in range(3):
        need = np.max(np.abs(x), 1) / ceil
        if need.max() <= 1:
            break
        w = int(0.0015 * SR)
        g = 1 / np.maximum(1, np.convolve(_hold(need, w), np.hanning(w * 2 + 1) / w, "same"))
        x = x * g[:, None]
    x = np.clip(x, -ceil, ceil)
    e = np.max(np.abs(x), 1)
    alive = np.nonzero(e > e.max() * 10 ** (tail_db / 20))[0]
    x = x[:min(len(x), alive[-1] + n(0.01))]
    k = min(len(x) // 6, n(0.03))
    x[-k:] *= np.linspace(1, 0, k)[:, None]
    x[:16] *= np.linspace(0, 1, 16)[:, None]
    return x


def _hold(v, w):
    from scipy.ndimage import maximum_filter1d
    return maximum_filter1d(v, w * 2 + 1)


def loudness(x):
    """dB RMS del tramo de 50 ms más fuerte, con el oído en cuenta (los graves pesan menos)."""
    m = x.mean(1) if x.ndim == 2 else x
    y = hp(m, 110, 1) + hp(m, 1800, 1) * 0.45
    w = n(0.05)
    p = np.convolve(np.pad(y * y, (0, w)), np.ones(w) / w, "same")
    return 10 * np.log10(p.max() + 1e-12)
