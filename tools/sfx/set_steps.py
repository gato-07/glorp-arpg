"""Pasos del héroe (`step_*`) y movimiento de enemigos y jefes (`walk_*`).

Sonidos de fondo: cortos, sin silencio inicial (< 10 ms), cola limpia y volumen claramente
por debajo de los ataques. Cada suelo y cada criatura tiene su materia y su manera de moverse.
"""
import numpy as np
from scipy import signal

from lab import (
    GLASS, PLATE, SR, STEEL, TAU, WOOD,
    bell, bp, burst, crackle, curve, decay, drive, flesh, grains,
    hp, lp, modes, n, norm, osc, pink, struck, sweep_bp, thump, tt, wander, white,
)
from set_foes import bones, flap, lay, paper, rocks, sand, scrap, shards, slime, smooth_edge, wet_pop, wet_pops

STONE_M = (1.0, 1.43, 2.31, 3.17, 4.77)
CLAY_M = (1.0, 1.72, 2.48, 3.85)
CHITIN_M = (1.0, 2.12, 3.64, 5.42)


# --- Ayudas propias ------------------------------------------------------------------

def eq_peak(x, freq, q=1.0, db=0.0):
    """Recorte o realce paramétrico suave para domar estridencias sin matar el timbre."""
    if abs(db) < 0.1 or len(x) < 8:
        return x
    a_lin = 10.0 ** (db / 40.0)
    w0 = TAU * np.clip(freq, 30.0, SR * 0.45) / SR
    alpha = np.sin(w0) / (2.0 * max(q, 0.25))
    c = np.cos(w0)
    b = np.array([1.0 + alpha * a_lin, -2.0 * c, 1.0 - alpha * a_lin])
    a = np.array([1.0 + alpha / a_lin, -2.0 * c, 1.0 - alpha / a_lin])
    return signal.lfilter(b / a[0], a / a[0], x)


def soft_tame(x, cut_hi=5200.0, dip_db=-4.5, hp_hz=55.0):
    """Limpia graves sobrantes y suaviza agudos ásperos para aguantar cientos de pasos por minuto."""
    y = hp(x, hp_hz, 1)
    y = eq_peak(y, 4300.0, 0.85, dip_db)
    return lp(y, cut_hi, 1)


def heel(r, dur=0.055, lo=85, hi=260, tau=0.015, grit=1.25):
    """Apoyo de talón o pisada física sin barrido tonal caricaturesco."""
    body = bp(pink(r, dur, 0.85), lo, hi, 2) * decay(dur, tau, 0.0012) * 3.0
    tap = bp(pink(r, dur, 0.35), hi * 1.4, min(hi * 6.0, 3200), 1) * decay(dur, tau * 0.42, 0.0008) * 1.4
    return drive(body + tap, grit)


def sole(r, dur=0.085, lo=160, hi=900, tau=0.022):
    """Peso de la planta al apoyar después del talón."""
    x = bp(pink(r, dur, 0.65), lo, hi, 2) * decay(dur, tau, 0.003)
    return x * (0.85 + wander(r, dur, 40, 0.25))


def grit_scuff(r, dur=0.10, lo=900, hi=3800, rate=220.0, tau=0.0014):
    """Arenilla o fricción seca al apoyar y despegar."""
    s = bp(white(r, dur), lo, hi, 1) * bell(dur, 0.28, 1.1, 1.8)
    c = crackle(r, dur, rate, lo, hi, tau) * bell(dur, 0.32, 1.0, 1.7)
    return s * 0.62 + c * 0.58


def fast_env(dur, peak=0.22, up=0.75, down=1.7, punch_tau=0.028, punch_amt=0.48):
    """Envolvente que garantiza arranque inmediato (< 8 ms) sin clic digital."""
    e = np.maximum(bell(dur, peak, up, down), decay(dur, punch_tau, 0.0025) * punch_amt)
    return e


def air_brush(r, dur=0.22, lo=280, hi=1400, peak=0.22, flutter=0.28):
    """Soplo de tela o aire para criaturas que flotan: arranca enseguida (< 8 ms) sin golpe duro."""
    env = fast_env(dur, peak, 0.75, 1.8, 0.026, 0.45)
    f = curve(dur, (0, lo * 1.35), (0.35, hi), (1, lo * 0.8)) * (1 + wander(r, dur, 22, 0.14))
    a = sweep_bp(pink(r, dur, 0.45), f, 1.25)
    b = bp(white(r, dur), hi * 0.7, min(hi * 2.4, 4800), 1) * 0.26
    mod = 1.0 + wander(r, dur, 32, flutter)
    return smooth_edge((a + b) * env * mod, 0.0025, 0.032)


def dry_tick(r, dur=0.024, lo=1100, hi=4200, tau=0.0045):
    """Chasquido mecánico/óseo/metálico seco sin resonancia musical de marimba."""
    x = bp(white(r, dur), lo, hi, 2) * decay(dur, tau, 0.0005)
    return x


def dry_knock(r, dur=0.055, base=360, table=STONE_M, tau=0.007, noise_amt=0.95):
    """Golpe seco y opaco de piedra, barro cocido, hueso o chapa: sin ring tonal."""
    m = struck(r, dur, base * r.uniform(0.88, 1.14), table, tau, 0.34, 0.09)
    n_hit = bp(pink(r, dur, 0.2), base * 1.1, min(base * 5.5, 4400), 1) * decay(dur, tau * 0.9, 0.0006)
    return lp(m * 0.55 + n_hit * noise_amt, 4600)


def paw_tap(r, dur=0.050, base=260, hi=1300, soft=0.55):
    """Patita ligera de criatura."""
    t = heel(r, dur, base * 0.55, base * 1.5, dur * 0.26, 1.12)
    sc = bp(pink(r, dur, 0.3), base * 1.7, hi, 1) * decay(dur, dur * 0.22, 0.001)
    return t * (1.0 - soft * 0.35) + sc * (0.45 + soft * 0.4)


def chain_jingle(r, dur=0.22, count=9, lo=2400, hi=6400):
    """Eslabones finos de cadena muy cortos y secos, sin sonar a campanillas."""
    def link(q):
        d = q.uniform(0.016, 0.032)
        f = np.exp(q.uniform(np.log(lo), np.log(hi)))
        m = struck(q, d, f, PLATE, q.uniform(0.004, 0.008), 0.28, 0.09)
        cl = dry_tick(q, d, f * 0.8, min(f * 2.1, 8200), 0.003)
        return m * 0.55 + cl * 0.75
    return lp(grains(r, dur, count, link, 1.05, 0.8), 7600)


def wing_stroke(r, dur=0.22, rate=22.0, body=360, hi=1800):
    """Batida de ala orgánica: aire troceado suave con ataque inmediato."""
    env = fast_env(dur, 0.24, 0.8, 1.7, 0.024, 0.48)
    f = rate * curve(dur, (0, 1.12), (1, 0.86)) * (1 + wander(r, dur, 14, 0.08))
    ph = TAU * np.cumsum(f) / SR + r.uniform(0, 0.7)
    chop = 0.28 + 0.72 * (0.5 + 0.5 * np.sin(ph)) ** 1.7
    air = pink(r, dur, 0.38) * 1.6 + white(r, dur) * 0.35
    x = sweep_bp(air, body * (1 + wander(r, dur, 16, 0.16)), 1.45) + bp(air, body * 2.2, hi, 1) * 0.42
    return smooth_edge(x * chop * env, 0.0025, 0.030)


def step_var(r, v):
    """Desplazamiento ligero de tono/peso según variante (pie izq/der y micro-azar)."""
    side = 0.96 if v % 2 == 0 else 1.04
    return side * r.uniform(0.95, 1.05)


# --- Pasos del héroe (`step_*`, 4 variantes, 0.08..0.22 s de cuerpo) -----------------

def step_stone(r, v):
    """Bastión de Petrichor: losa seca y firme, muy corta y nítida (talón + suela + arenilla)."""
    p = step_var(r, v)
    h = heel(r, 0.048, 130 * p, 390 * p, 0.011, 1.25)
    tap = dry_knock(r, 0.045, 580 * p, STONE_M, 0.0055, 0.95)
    s = sole(r, 0.068, 280 * p, 1250 * p, 0.016)
    g = grit_scuff(r, 0.078, 1600, 4200, 140, 0.0010)
    x = lay((h, 0.0, 1.0), (tap, 0.0, 0.55), (s, r.uniform(0.015, 0.022), 0.52), (g, 0.008, 0.28), warm=1.12)
    return smooth_edge(soft_tame(x, 4600, -5.0, 85), 0.0015, 0.020)


def step_moss(r, v):
    """Páramo de Esporas: musgo mullido, pisada sorda corta y suave roce vegetal con esporas."""
    p = step_var(r, v)
    pad = heel(r, 0.068, 65 * p, 175 * p, 0.019, 1.08)
    cushion = bp(pink(r, 0.10, 0.72), 130 * p, 460 * p, 2) * decay(0.10, 0.028, 0.003)
    leaf = bp(pink(r, 0.12, 0.18), 1150, 3100, 1) * bell(0.12, 0.42, 1.1, 1.7) * (0.7 + wander(r, 0.12, 32, 0.35))
    x = lay((pad, 0.0, 0.92), (cushion, 0.004, 0.72), (leaf, 0.024, 0.62), warm=1.08)
    return smooth_edge(soft_tame(x, 3400, -5.5, 50), 0.0025, 0.024)


def step_ash(r, v):
    """Forja Cenicienta: hollín blando que se hunde + rescoldo seco de gravilla fina."""
    p = step_var(r, v)
    sink = bp(pink(r, 0.16, 0.45), 290 * p, 1180 * p, 2) * fast_env(0.16, 0.25, 0.85, 1.6, 0.032, 0.45)
    cinder = crackle(r, 0.17, 260, 2400, 6600, 0.0010) * bell(0.17, 0.38, 1.0, 1.6)
    base = heel(r, 0.075, 80 * p, 210 * p, 0.022, 1.08)
    x = lay((base, 0.0, 0.62), (sink, 0.0, 1.0), (cinder, 0.014, 0.66), warm=1.1)
    return smooth_edge(soft_tame(x, 6600, -4.5, 62), 0.0025, 0.032)


def step_snow(r, v):
    """Cumbre de los Refrigeradores: nieve seca en dos crujidos granulares (sin silbido de filtro)."""
    p = step_var(r, v)
    d = 0.17
    # Crujido ancho sin pico resonante (Q=0.95) + lluvia densa de micro-granos secos
    c1 = bp(pink(r, 0.095, 0.18), 750 * p, 3400 * p, 1) * decay(0.095, 0.030, 0.0025)
    c2 = bp(pink(r, 0.105, 0.22), 580 * p, 2600 * p, 1) * bell(0.105, 0.35, 0.9, 1.6)
    grains_s = crackle(r, d, 680, 1100, 4200, 0.0012) * fast_env(d, 0.32, 0.85, 1.6, 0.028, 0.45)
    th = heel(r, 0.075, 82 * p, 220 * p, 0.020, 1.08)
    x = lay((th, 0.0, 0.65), (c1, 0.0, 0.92), (grains_s, 0.0, 0.82), (c2, r.uniform(0.052, 0.068), 0.72), warm=1.1)
    return smooth_edge(soft_tame(x, 4400, -5.0, 68), 0.002, 0.030)


def step_ice(r, v):
    """Páramo Cristalino: suela firme sobre hielo macizo + raspón afilado y micro-grieta."""
    p = step_var(r, v)
    h = heel(r, 0.050, 150 * p, 480 * p, 0.011, 1.2)
    crack_i = dry_tick(r, 0.030, 2600 * p, 7200 * p, 0.0045)
    scrape = bp(white(r, 0.095), 2900, 7400, 2) * decay(0.095, 0.024, 0.0012) * (0.7 + wander(r, 0.095, 60, 0.38))
    x = lay((h, 0.0, 0.95), (crack_i, 0.0, 0.72), (scrape, 0.006, 0.68), warm=1.1)
    return smooth_edge(soft_tame(x, 7600, -4.5, 95), 0.0015, 0.022)


def step_mud(r, v):
    """Ciénaga Voltaica: pisada húmeda inmediata en barro espeso + chapoteo y burbujas al soltar."""
    p = step_var(r, v)
    d = 0.21
    plop = flesh(r, 0.095, 0.82)
    # Ruido filtrado ancho (Q=1.6, sin efecto 'wah' de sintetizador)
    f_sq = curve(d, (0, 420 * p), (0.45, 760 * p), (1, 260 * p)) * (1 + wander(r, d, 26, 0.20))
    squelch = sweep_bp(pink(r, d, 0.50), f_sq, 1.65) * fast_env(d, 0.36, 0.9, 1.5, 0.028, 0.45)
    pops = wet_pops(r, 0.17, 5, 340, 1450, 2.2, 1.0, 0.4)
    x = lay((plop, 0.0, 0.95), (squelch, 0.006, 0.85), (pops, 0.042, 0.72), warm=1.15)
    return smooth_edge(soft_tame(x, 2600, -5.5, 58), 0.002, 0.034)


def step_wet(r, v):
    """Vías Anegadas: palmada en charco somero + salpicadura viva de gotas sobre piedra mojada."""
    p = step_var(r, v)
    base = heel(r, 0.060, 110 * p, 340 * p, 0.014, 1.18)
    slap = burst(r, 0.085, 2400 * p, 420 * p, 0.020, 0.32, 0.9)
    spray = bp(white(r, 0.21), 1500, 7200, 1) * decay(0.21, 0.062, 0.002) * (0.62 + wander(r, 0.21, 48, 0.48))
    drops = wet_pops(r, 0.22, 8, 950, 3400, 2.0, 1.15, 0.65)
    x = lay((base, 0.0, 0.72), (slap, 0.0, 0.95), (spray, 0.006, 0.80), (drops, 0.024, 0.56), warm=1.1)
    return smooth_edge(soft_tame(x, 7400, -4.0, 75), 0.0015, 0.036)


def step_bone(r, v):
    """Osario Mecánico: gravilla seca de hueso calizo (sin marimba) + breve chasquido de latón."""
    p = step_var(r, v)
    h = heel(r, 0.048, 125 * p, 320 * p, 0.012, 1.15)
    chalk = dry_knock(r, 0.048, 920 * p, (1.0, 1.83, 3.1, 4.9), 0.0045, 1.15)
    chips = grains(r, 0.11, 4, lambda q: dry_tick(q, 0.022, 1200 * p, 3600 * p, 0.0038), 1.3, 0.8)
    cog = dry_tick(r, 0.028, 2800 * p, 5600 * p, 0.005)
    x = lay((h, 0.0, 0.72), (chalk, 0.0, 0.95), (chips, 0.012, 0.78), (cog, r.uniform(0.036, 0.052), 0.52), warm=1.12)
    return smooth_edge(soft_tame(x, 5800, -4.5, 95), 0.0015, 0.024)


def step_nave(r, v):
    """Catedral de la Bobina Oscura: bota dura (talón + puntera) con eco breve de nave de obsidiana."""
    p = step_var(r, v)
    h1 = heel(r, 0.058, 90 * p, 310 * p, 0.015, 1.28)
    st1 = dry_knock(r, 0.055, 620 * p, STONE_M, 0.009, 0.90)
    h2 = heel(r, 0.048, 145 * p, 480 * p, 0.011, 1.20)
    st2 = dry_knock(r, 0.045, 780 * p, STONE_M, 0.007, 0.85)
    t2 = r.uniform(0.048, 0.060)
    x = lay((h1, 0.0, 1.0), (st1, 0.0, 0.65), (h2, t2, 0.62), (st2, t2, 0.48), warm=1.14)
    return smooth_edge(soft_tame(x, 4200, -5.0, 62), 0.0015, 0.026)


def step_sand(r, v):
    """Dunas de Vidrio: pisada suave que desliza en arena suelta con silbido vítreo sedoso."""
    p = step_var(r, v)
    d = 0.16
    # Arranque más blando y sedoso (sin golpe seco percusivo)
    sh = sand(r, d, 1900 * p, 6400 * p, 32.0) * fast_env(d, 0.34, 0.85, 1.7, 0.026, 0.42)
    pad = bp(pink(r, 0.075, 0.7), 110 * p, 340 * p, 2) * decay(0.075, 0.022, 0.003)
    x = lay((pad, 0.0, 0.48), (sh, 0.0, 1.0), warm=1.06)
    return smooth_edge(soft_tame(x, 6800, -4.5, 95), 0.003, 0.032)


def step_wax(r, v):
    """Colmena de Ámbar: dos tiempos — apoyo muy sordo en cera tibia y despegue pegajoso breve."""
    p = step_var(r, v)
    press = heel(r, 0.062, 65 * p, 185 * p, 0.018, 1.12)
    peel = bp(pink(r, 0.085, 0.35), 520 * p, 1950 * p, 2) * bell(0.085, 0.45, 1.2, 1.6)
    tack = crackle(r, 0.085, 190, 850, 2900, 0.0018) * bell(0.085, 0.50, 1.2, 1.6)
    x = lay((press, 0.0, 1.0), (peel, r.uniform(0.072, 0.088), 0.68), (tack, r.uniform(0.078, 0.096), 0.62), warm=1.1)
    return smooth_edge(soft_tame(x, 3000, -5.5, 48), 0.0025, 0.028)


def step_paper(r, v):
    """Archivo sin Fondo: crujido seco y cortísimo de pergamino y hojas arrugadas bajo la suela."""
    p = step_var(r, v)
    fl1 = flap(r, 0.048, 1650 * p)
    fl2 = flap(r, 0.052, 2250 * p)
    cr = paper(r, 0.115, 34 * p, 1250, 4800) * decay(0.115, 0.038, 0.002)
    x = lay((fl1, 0.0, 0.92), (cr, 0.004, 0.95), (fl2, r.uniform(0.042, 0.054), 0.68), warm=1.08)
    return smooth_edge(soft_tame(x, 5200, -4.5, 180), 0.0015, 0.022)


# --- Enemigos: reptadores y patas (`walk_*`, 3 variantes) ----------------------------

def walk_spore(r, v):
    """Reptador de Esporas: trote rápido de 3 patitas fúngicas blandas y esponjosas."""
    p = step_var(r, v)
    p1 = paw_tap(r, 0.042, 260 * p, 1350, 0.68)
    p2 = paw_tap(r, 0.042, 320 * p, 1550, 0.68)
    p3 = paw_tap(r, 0.042, 240 * p, 1250, 0.68)
    x = lay((p1, 0.0, 0.95), (p2, r.uniform(0.044, 0.054), 0.85), (p3, r.uniform(0.088, 0.104), 0.72), warm=1.1)
    return smooth_edge(soft_tame(x, 2400, -6.0, 95), 0.002, 0.022)


def walk_cinder(r, v):
    """Reptador de Lava: 4 patas de basalto que repiquetean + chisporroteo largo de brasa."""
    p = step_var(r, v)
    r1 = dry_knock(r, 0.055, 360 * p, STONE_M, 0.007, 1.0)
    r2 = dry_knock(r, 0.050, 470 * p, STONE_M, 0.006, 1.0)
    sizz = crackle(r, 0.21, 220, 2400, 7200, 0.0011) * decay(0.21, 0.072, 0.003)
    x = lay((r1, 0.0, 0.95), (r2, r.uniform(0.062, 0.078), 0.75), (sizz, 0.010, 0.68), warm=1.15)
    return smooth_edge(soft_tame(x, 7400, -4.5, 95), 0.0015, 0.030)


def walk_fridge(r, v):
    """Neverita Mordedora: caja hueca de hojalata, tubos de cobre secos y traqueteo de hielo."""
    p = step_var(r, v)
    box = heel(r, 0.075, 110 * p, 290 * p, 0.018, 1.2) + dry_knock(r, 0.075, 250 * p, PLATE, 0.010, 0.85) * 0.8
    pipe1 = dry_tick(r, 0.028, 1100 * p, 2800 * p, 0.005)
    ice_r = grains(r, 0.20, 7, lambda q: dry_tick(q, 0.022, 2900 * p, 7200 * p, 0.0042), 1.05, 0.65)
    x = lay((box, 0.0, 1.0), (pipe1, 0.004, 0.55), (ice_r, 0.045, 0.78), warm=1.15)
    return smooth_edge(soft_tame(x, 7400, -4.5, 85), 0.0015, 0.030)


def walk_rime(r, v):
    """Rastrero de Escarcha: trote rápido y quebradizo de patitas de carámbano (agudo y seco)."""
    p = step_var(r, v)
    t1 = dry_tick(r, 0.026, 3200 * p, 8200 * p, 0.004)
    t2 = dry_tick(r, 0.026, 3600 * p, 8600 * p, 0.004)
    t3 = dry_tick(r, 0.026, 2900 * p, 7800 * p, 0.004)
    cr = crackle(r, 0.13, 300, 3000, 8400, 0.0009) * decay(0.13, 0.042, 0.001)
    x = lay((t1, 0.0, 0.95), (t2, r.uniform(0.036, 0.046), 0.85), (t3, r.uniform(0.076, 0.092), 0.78), (cr, 0.005, 0.58), warm=1.1)
    return smooth_edge(soft_tame(x, 8600, -4.0, 240), 0.0015, 0.022)


def walk_toad(r, v):
    """Sapo de Junco: salto-chapoteo húmedo y rechoncho en barro + latigazo de juncos."""
    p = step_var(r, v)
    plop = flesh(r, 0.12, 0.88)
    mud = sweep_bp(pink(r, 0.18, 0.58), curve(0.18, (0, 360 * p), (1, 145 * p)), 1.8) * decay(0.18, 0.055, 0.002)
    reed = bp(white(r, 0.13), 1800, 4600, 1) * bell(0.13, 0.42, 1.1, 1.7) * 0.48
    x = lay((plop, 0.0, 1.0), (mud, 0.006, 0.88), (reed, 0.048, 0.48), warm=1.16)
    return smooth_edge(soft_tame(x, 4200, -5.5, 55), 0.002, 0.032)


def walk_gargoyle(r, v):
    """Gárgola de Nave: garras pesadas de obsidiana que rascan la piedra al pisar."""
    p = step_var(r, v)
    th = heel(r, 0.075, 95 * p, 270 * p, 0.020, 1.28)
    claw1 = dry_knock(r, 0.060, 310 * p, STONE_M, 0.009, 1.0)
    scrape = bp(pink(r, 0.14, 0.18), 1400 * p, 4200 * p, 2) * decay(0.14, 0.044, 0.002) * (0.7 + wander(r, 0.14, 58, 0.42))
    claw2 = dry_knock(r, 0.055, 420 * p, STONE_M, 0.008, 1.0)
    x = lay((th, 0.0, 0.90), (claw1, 0.0, 0.85), (scrape, 0.008, 0.72), (claw2, r.uniform(0.068, 0.084), 0.65), warm=1.18)
    return smooth_edge(soft_tame(x, 4600, -5.0, 68), 0.0015, 0.028)


def walk_amphora(r, v):
    """Ermitaño de Ánfora: golpe hueco seco de barro cocido (sin bongó) + patitas de cangrejo en arena."""
    p = step_var(r, v)
    pot = dry_knock(r, 0.095, 430 * p, CLAY_M, 0.014, 0.72)
    legs = grains(r, 0.16, 4, lambda q: dry_tick(q, 0.022, 1300 * p, 3200 * p, 0.004), 1.1, 0.7)
    grit = bp(sand(r, 0.18, 900, 2600, 30), 750, 2500, 1) * decay(0.18, 0.055, 0.003)
    x = lay((pot, 0.0, 1.0), (legs, 0.005, 0.78), (grit, 0.020, 0.56), warm=1.12)
    return smooth_edge(soft_tame(x, 3400, -5.5, 110), 0.0015, 0.028)


def walk_grub(r, v):
    """Oruga de Panal: arrastre lento, muy grave y sordo a pliegues carnosos sobre cera."""
    p = step_var(r, v)
    d = 0.28
    f_dr = curve(d, (0, 175 * p), (0.50, 290 * p), (1, 130 * p)) * (1 + wander(r, d, 18, 0.20))
    drag = sweep_bp(pink(r, d, 0.78), f_dr, 1.8) * fast_env(d, 0.36, 0.85, 1.5, 0.032, 0.45)
    fold = bp(pink(r, 0.18, 0.62), 260 * p, 720 * p, 2) * bell(0.18, 0.48, 1.1, 1.6)
    x = lay((drag, 0.0, 1.0), (fold, 0.060, 0.58), warm=1.12)
    return smooth_edge(soft_tame(x, 1250, -6.5, 45), 0.003, 0.038)


# --- Acólitos flotantes (`walk_*`, 3 variantes) --------------------------------------

def walk_cloak(r, v):
    """Acólito del Vacío / Escarchado: soplo aéreo puro de túnica flotante (sin golpe ni chispa)."""
    p = step_var(r, v)
    a = air_brush(r, 0.27, 460 * p, 1750 * p, 0.28, 0.28)
    silk = bp(pink(r, 0.22, 0.15), 950, 2200, 2) * bell(0.22, 0.34, 0.9, 1.8) * 0.48
    x = lay((a, 0.0, 1.0), (silk, 0.012, 0.52), warm=1.06)
    return smooth_edge(soft_tame(x, 2600, -6.0, 180), 0.003, 0.038)


def walk_stoker(r, v):
    """Fogonero de Brasas: bocanada grave de chimenea de horno y rescoldo chisporroteante."""
    p = step_var(r, v)
    draft = air_brush(r, 0.29, 145 * p, 580 * p, 0.26, 0.38)
    coal = crackle(r, 0.25, 160, 2200, 6200, 0.0014) * bell(0.25, 0.34, 0.9, 1.7)
    x = lay((draft, 0.0, 1.0), (coal, 0.012, 0.62), warm=1.16)
    return smooth_edge(soft_tame(x, 6200, -4.5, 58), 0.003, 0.040)


def walk_buried(r, v):
    """Heladero Enterrado: zumbido sucio de motor viejo de nevera + chorro de vaho helado."""
    p = step_var(r, v)
    d = 0.29
    env = fast_env(d, 0.26, 0.8, 1.6, 0.032, 0.45)
    # Vibración ruidosa de mueble metálico (nada de órgano limpio)
    mod = 0.65 + 0.35 * np.sin(TAU * 52.0 * p * tt(d) + wander(r, d, 18, 0.6))
    motor = bp(pink(r, d, 0.85), 80 * p, 240 * p, 2) * mod * env * 2.2
    mist = bp(white(r, d), 2800, 7600, 1) * env * (0.65 + wander(r, d, 28, 0.35))
    x = lay((motor, 0.0, 0.92), (mist, 0.0, 0.82), warm=1.12)
    return smooth_edge(soft_tame(x, 7800, -4.5, 55), 0.003, 0.040)


def walk_reeds(r, v):
    """Junquero Voltaico: roce seco y vivo de juncos altos al pasar (brillante y orgánico)."""
    p = step_var(r, v)
    d = 0.20
    rustle = bp(pink(r, d, 0.15), 1400 * p, 4800 * p, 1) * fast_env(d, 0.26, 0.8, 1.7, 0.024, 0.45)
    stalks = grains(r, 0.17, 7, lambda q: bp(white(q, 0.030), 2100, 5800, 2) * decay(0.030, 0.007, 0.0008), 1.15, 0.8)
    x = lay((rustle, 0.0, 0.90), (stalks, 0.006, 0.82), warm=1.08)
    return smooth_edge(soft_tame(x, 6000, -4.5, 220), 0.0025, 0.030)


def walk_drowned(r, v):
    """Farolero Anegado: gotas nítidas de impermeable empapado y leve balanceo húmedo."""
    p = step_var(r, v)
    slick = air_brush(r, 0.22, 480 * p, 1500 * p, 0.22, 0.30)
    drips = wet_pops(r, 0.29, 8, 950, 3400, 2.1, 0.90, 0.40)
    creak = bp(pink(r, 0.08, 0.2), 2100 * p, 4200 * p, 2) * bell(0.08, 0.45, 1.2, 1.6) * 0.45
    x = lay((slick, 0.0, 0.52), (drips, 0.0, 1.0), (creak, 0.085, 0.48), warm=1.1)
    return smooth_edge(soft_tame(x, 5600, -4.5, 140), 0.0025, 0.036)


def walk_deacon(r, v):
    """Diácono de Cuerda: tic-tac mecánico muy seco de escape de reloj + ligero roce de hábito."""
    p = step_var(r, v)
    tick1 = dry_tick(r, 0.028, 1900 * p, 5200 * p, 0.0045)
    tick2 = dry_tick(r, 0.026, 1450 * p, 4200 * p, 0.0045)
    robe = air_brush(r, 0.19, 250 * p, 920 * p, 0.24, 0.22)
    x = lay((tick1, 0.0, 1.0), (robe, 0.0, 0.48), (tick2, r.uniform(0.098, 0.118), 0.88), warm=1.1)
    return smooth_edge(soft_tame(x, 5600, -4.5, 105), 0.0015, 0.026)


def walk_candle(r, v):
    """Cirio Goteante: aleteo blando de llama tibia y gota gorda de cera al final."""
    p = step_var(r, v)
    d = 0.24
    env = fast_env(d, 0.25, 0.8, 1.7, 0.028, 0.46)
    flame = bp(pink(r, d, 0.68), 110 * p, 460 * p, 2) * env * (0.65 + wander(r, d, 24, 0.48))
    drip = wet_pop(r, 420 * p, 820 * p, 2.3)
    x = lay((flame, 0.0, 1.0), (drip, r.uniform(0.110, 0.145), 0.72), warm=1.12)
    return smooth_edge(soft_tame(x, 2000, -6.0, 50), 0.003, 0.036)


def walk_scribe(r, v):
    """Escriba Plegado: doble aleteo ligero y seco de papel doblado en origami."""
    p = step_var(r, v)
    f1 = flap(r, 0.058, 1420 * p)
    f2 = flap(r, 0.052, 1850 * p)
    sh = paper(r, 0.16, 20 * p, 950, 4200) * bell(0.16, 0.34, 0.85, 1.6)
    x = lay((f1, 0.0, 0.88), (sh, 0.010, 0.82), (f2, r.uniform(0.072, 0.090), 0.80), warm=1.08)
    return smooth_edge(soft_tame(x, 4600, -5.0, 140), 0.002, 0.028)


# --- Drones flotantes (`walk_*`, 3 variantes) ----------------------------------------

def walk_coil(r, v):
    """Dron de Bobina: hélice rápida troceando el aire a 28 Hz + leve zumbido de bobina."""
    p = step_var(r, v)
    d = 0.24
    rot = wing_stroke(r, d, 28.0 * p, 360 * p, 1650)
    coil_h = bp(osc(215 * p, d, "saw") * 0.45 + osc(432 * p, d) * 0.35, 190, 920, 2) * fast_env(d, 0.28, 0.8, 1.6, 0.024, 0.45)
    x = lay((rot, 0.0, 1.0), (coil_h, 0.0, 0.52), warm=1.16)
    return smooth_edge(soft_tame(x, 3200, -5.5, 110), 0.0025, 0.030)


def walk_boiler(r, v):
    """Caldera Volante: golpe de vapor a presión (soplo agudo) + bufido grave de caldera."""
    p = step_var(r, v)
    d = 0.26
    steam = burst(r, d, 5200 * p, 1200 * p, 0.075, 0.22, 0.85) * (0.72 + wander(r, d, 38, 0.35))
    chug = heel(r, 0.10, 95 * p, 290 * p, 0.032, 1.3)
    clank = dry_knock(r, 0.065, 390 * p, PLATE, 0.008, 0.9)
    x = lay((chug, 0.0, 0.82), (steam, 0.0, 1.0), (clank, 0.025, 0.45), warm=1.18)
    return smooth_edge(soft_tame(x, 6400, -4.5, 72), 0.002, 0.036)


def walk_compressor(r, v):
    """Compresor Errante: ventilador grave + 3 golpes secos de latas vacías colgando."""
    p = step_var(r, v)
    d = 0.22
    fan = bp(pink(r, d, 0.55), 150 * p, 520 * p, 2) * fast_env(d, 0.24, 0.8, 1.6, 0.025, 0.45) * (0.65 + 0.35 * np.sin(TAU * 32 * tt(d)))
    cans = grains(r, 0.18, 4, lambda q: dry_knock(q, 0.042, q.uniform(680, 1380) * p, PLATE, 0.007, 0.95), 1.15, 0.75)
    x = lay((fan, 0.0, 0.75), (cans, 0.0, 1.0), warm=1.14)
    return smooth_edge(soft_tame(x, 5200, -5.0, 88), 0.002, 0.030)


def walk_prism(r, v):
    """Prisma del Glaciar: susurro gélido muy aireado con brillo cristalino sutil (sin campana)."""
    p = step_var(r, v)
    d = 0.27
    env = fast_env(d, 0.28, 0.8, 1.7, 0.026, 0.42)
    air = bp(white(r, d), 2800, 7400, 2) * env * 0.85
    # Parciales muy apagados y cortos para sugerir cristal sin sonar a timbre musical
    gl = modes(r, d, [1680 * p, 2740 * p, 3920 * p], [0.034, 0.022, 0.014], [0.45, 0.35, 0.22], 0.014, 0.004)
    x = lay((air, 0.0, 1.0), (gl, 0.0, 0.42), warm=1.06)
    return smooth_edge(soft_tame(x, 7800, -5.0, 320), 0.003, 0.038)


def walk_bulb(r, v):
    """Bombilla de Ciénaga: zumbido irregular de filamento sucio + chispita eléctrica aguda."""
    p = step_var(r, v)
    d = 0.23
    env = fast_env(d, 0.26, 0.8, 1.6, 0.028, 0.46)
    f_hum = 118.0 * p * (1 + wander(r, d, 24, 0.05))
    fil = bp(osc(f_hum, kind="saw") * 0.5 + pink(r, d, 0.4) * 1.1, 160, 1150, 2) * env * (0.65 + wander(r, d, 42, 0.45))
    sp = crackle(r, 0.17, 150, 2900, 7600, 0.0010) * bell(0.17, 0.34, 0.9, 1.6)
    x = lay((fil, 0.0, 0.90), (sp, 0.012, 0.72), warm=1.2)
    return smooth_edge(soft_tame(x, 7600, -4.5, 85), 0.0025, 0.032)


def walk_signal(r, v):
    """Semáforo Errante: doble chasquido mecánico de brazos de señal + toque mínimo de bronce."""
    p = step_var(r, v)
    arm1 = dry_knock(r, 0.048, 560 * p, WOOD, 0.007, 1.0)
    arm2 = dry_knock(r, 0.044, 720 * p, WOOD, 0.006, 1.0)
    tiny_bell = modes(r, 0.13, [1580 * p, 2890 * p], [0.024, 0.013], [0.6, 0.3], 0.008, 0.002)
    x = lay((arm1, 0.0, 1.0), (arm2, r.uniform(0.064, 0.078), 0.85), (tiny_bell, 0.028, 0.32), warm=1.12)
    return smooth_edge(soft_tame(x, 5200, -5.0, 120), 0.0015, 0.028)


def walk_skull(r, v):
    """Cráneo de Cuerda: chasquido seco de mandíbula y ráfaga rapidísima de trinquete de cuerda."""
    p = step_var(r, v)
    jaw = dry_knock(r, 0.038, 680 * p, (1.0, 1.83, 3.1, 4.9), 0.005, 1.05)
    t0 = 0.018
    teeth = []
    for k in range(7):
        teeth.append((dry_tick(r, 0.015, 2800 * p, 7400 * p, 0.0028), t0, 0.85 - 0.06 * k))
        t0 += r.uniform(0.012, 0.017)
    x = lay((jaw, 0.0, 0.78), *teeth, warm=1.14)
    return smooth_edge(soft_tame(x, 7600, -4.0, 180), 0.0015, 0.020)


def walk_censer(r, v):
    """Incensario Oscuro: eslabones finos de cadena dorada muy agudos y humo tenue de incienso."""
    p = step_var(r, v)
    ch = chain_jingle(r, 0.27, 10, 3400 * p, 8200 * p)
    sw = air_brush(r, 0.26, 360 * p, 1100 * p, 0.30, 0.22)
    x = lay((sw, 0.0, 0.36), (ch, 0.0, 1.0), warm=1.08)
    return smooth_edge(soft_tame(x, 8600, -4.0, 320), 0.002, 0.036)


def walk_obelisk(r, v):
    """Obelisco Errante: ronroneo grave y pedregoso de levitación + polvo vítreo suspendido."""
    p = step_var(r, v)
    d = 0.30
    env = fast_env(d, 0.30, 0.8, 1.6, 0.036, 0.45)
    # Piedra levitando: ruido marrón filtrado + leve resonancia inestable, sin órgano
    hum = (bp(pink(r, d, 0.95), 75 * p, 210 * p, 2) * 2.2 + osc(112 * p * (1 + wander(r, d, 12, 0.03))) * 0.25) * env
    dust = sand(r, d, 2400, 6200, 22) * env * 0.48
    x = lay((hum, 0.0, 1.0), (dust, 0.010, 0.56), warm=1.14)
    return smooth_edge(soft_tame(x, 6400, -5.0, 52), 0.003, 0.040)


def walk_lantern(r, v):
    """Farolillo de Tinta: dos aleteos suaves y cálidos de hojas de papel (más lentos y graves que el escriba)."""
    p = step_var(r, v)
    w1 = bp(flap(r, 0.075, 920 * p), 320, 2600, 1)
    w2 = bp(flap(r, 0.070, 1080 * p), 360, 2800, 1)
    br = air_brush(r, 0.24, 240 * p, 880 * p, 0.32, 0.26)
    x = lay((w1, 0.0, 0.95), (br, 0.005, 0.62), (w2, r.uniform(0.105, 0.125), 0.86), warm=1.08)
    return smooth_edge(soft_tame(x, 3200, -5.5, 85), 0.002, 0.032)


# --- Sanguijuelas y rastreros (`walk_*`, 3 variantes) --------------------------------

def walk_leech(r, v):
    """Sanguijuela Voltaica / de Riel: arrastre húmedo grave serpenteando con burbujas en limo."""
    p = step_var(r, v)
    d = 0.28
    env = fast_env(d, 0.28, 0.8, 1.6, 0.028, 0.52)
    slith = slime(r, d, 460 * p, 175 * p, 18) * env
    rip = wet_pops(r, 0.25, 6, 260, 1150, 2.2, 1.0, 0.45)
    dip = flesh(r, 0.075, 0.82)
    x = lay((dip, 0.0, 0.78), (slith, 0.0, 1.0), (rip, 0.025, 0.68), warm=1.14)
    return smooth_edge(soft_tame(x, 2400, -5.5, 55), 0.002, 0.038)


def walk_spring(r, v):
    """Espinazo de Muelle: roce metálico tenso de espiral (sin boing ni silbido) + vértebras secas."""
    p = step_var(r, v)
    d = 0.19
    # Fricción metálica áspera y modulada de espiral doblándose
    rasp = bp(white(r, d), 950 * p, 3400 * p, 2) * fast_env(d, 0.25, 0.8, 1.6, 0.024, 0.5)
    rasp *= 0.45 + 0.55 * np.sin(TAU * 46.0 * p * tt(d) + wander(r, d, 30, 0.8)) ** 2
    coil_hit = dry_knock(r, 0.068, 440 * p, PLATE, 0.011, 0.90)
    vert = grains(r, 0.14, 4, lambda q: dry_tick(q, 0.020, 1500 * p, 3800 * p, 0.0038), 1.15, 0.7)
    x = lay((coil_hit, 0.0, 0.82), (rasp, 0.0, 0.95), (vert, 0.012, 0.75), warm=1.16)
    return smooth_edge(soft_tame(x, 4800, -5.0, 110), 0.002, 0.028)


def walk_worm(r, v):
    """Lombriz de Biblioteca: chapoteo blando y viscoso en tinta densa (burbujas más vivas)."""
    p = step_var(r, v)
    d = 0.25
    env = fast_env(d, 0.30, 0.85, 1.5, 0.028, 0.5)
    squirm = sweep_bp(pink(r, d, 0.45), curve(d, (0, 520 * p), (0.5, 920 * p), (1, 340 * p)), 1.9) * env
    pops = wet_pops(r, 0.21, 6, 420, 1750, 2.3, 0.95, 0.45)
    x = lay((squirm, 0.0, 0.88), (pops, 0.006, 0.88), warm=1.12)
    return smooth_edge(soft_tame(x, 3000, -5.5, 68), 0.0025, 0.036)


# --- Centinelas pesados (`walk_*`, 3 variantes) --------------------------------------

def walk_sentinel(r, v):
    """Centinela de Hueso: zancada seca y corta de esqueleto blindado y entrechocar de costillas."""
    p = step_var(r, v)
    th = heel(r, 0.078, 88 * p, 260 * p, 0.019, 1.3)
    sh = dry_knock(r, 0.060, 440 * p, WOOD, 0.008, 0.95)
    bn = grains(r, 0.13, 4, lambda q: dry_tick(q, 0.022, 1050 * p, 3100 * p, 0.004), 1.35, 0.8)
    x = lay((th, 0.0, 1.0), (sh, 0.0, 0.68), (bn, 0.014, 0.82), warm=1.18)
    return smooth_edge(soft_tame(x, 4200, -5.0, 65), 0.002, 0.024)


def walk_gatekeeper(r, v):
    """Guardabarreras: bota pesada de hierro en charco profundo + golpe de chapa de palanca."""
    p = step_var(r, v)
    stomp = heel(r, 0.11, 65 * p, 200 * p, 0.030, 1.35)
    clank = dry_knock(r, 0.11, 270 * p, PLATE, 0.017, 0.85)
    splash = bp(white(r, 0.25), 1100, 6200, 1) * decay(0.25, 0.076, 0.0025) * 0.90
    drops = wet_pops(r, 0.24, 5, 700, 2400, 2.1, 1.1, 0.55)
    x = lay((stomp, 0.0, 0.95), (clank, 0.004, 0.78), (splash, 0.008, 0.82), (drops, 0.035, 0.55), warm=1.2)
    return smooth_edge(soft_tame(x, 6600, -4.5, 48), 0.002, 0.038)


def walk_stained(r, v):
    """Custodio de Vidriera: paso pesado de armadura de obsidiana + breve crujido alto de vidriera."""
    p = step_var(r, v)
    plate = heel(r, 0.095, 74 * p, 235 * p, 0.025, 1.32)
    obs = dry_knock(r, 0.072, 330 * p, STONE_M, 0.010, 0.92)
    glass = grains(r, 0.18, 5, lambda q: dry_tick(q, 0.024, 3200 * p, 7400 * p, 0.006), 1.2, 0.75)
    x = lay((plate, 0.0, 1.0), (obs, 0.0, 0.65), (glass, 0.028, 0.72), warm=1.18)
    return smooth_edge(soft_tame(x, 7600, -4.5, 55), 0.002, 0.032)


def walk_sandstone(r, v):
    """Coloso de Arenisca: pisada lenta y maciza de estatua rota que muele grava y arena."""
    p = step_var(r, v)
    stomp = heel(r, 0.18, 46 * p, 145 * p, 0.052, 1.42)
    grind = rocks(r, 0.30, 9, 130 * p, 520 * p, 1.45)
    dust = sand(r, 0.29, 750, 2600, 20) * decay(0.29, 0.095, 0.005)
    x = lay((stomp, 0.0, 1.0), (grind, 0.010, 0.85), (dust, 0.030, 0.52), warm=1.24)
    return smooth_edge(soft_tame(x, 2800, -5.5, 38), 0.0025, 0.044)


def walk_waxguard(r, v):
    """Guardia de Cera: bota pesada de quitina + despegue tardío y pegajoso de panal."""
    p = step_var(r, v)
    stomp = heel(r, 0.10, 62 * p, 185 * p, 0.026, 1.3)
    chitin = dry_knock(r, 0.055, 490 * p, CHITIN_M, 0.006, 0.95)
    wax_peel = bp(pink(r, 0.14, 0.45), 320 * p, 1280 * p, 2) * bell(0.14, 0.52, 1.3, 1.6)
    x = lay((stomp, 0.0, 1.0), (chitin, 0.0, 0.55), (wax_peel, 0.095, 0.72), warm=1.18)
    return smooth_edge(soft_tame(x, 2600, -6.0, 45), 0.0025, 0.036)


# --- Enemigos tardíos propios (`walk_*`, 3 variantes) --------------------------------

def walk_scarab(r, v):
    """Escarabajo de Vidrio: trote veloz en trípode de 6 patitas + chasquido seco del caparazón."""
    p = step_var(r, v)
    trips = grains(r, 0.14, 6, lambda q: dry_tick(q, 0.020, 1600 * p, 4800 * p, 0.0035), 1.05, 0.55)
    dome = dry_knock(r, 0.055, 1380 * p, GLASS, 0.0065, 0.9)
    gr = sand(r, 0.14, 2200, 6200, 46) * decay(0.14, 0.042, 0.002)
    x = lay((trips, 0.0, 1.0), (dome, 0.005, 0.62), (gr, 0.010, 0.44), warm=1.1)
    return smooth_edge(soft_tame(x, 6600, -4.5, 150), 0.0015, 0.024)


def walk_wasp(r, v):
    """Avispa de Ámbar: batir ligero y rapidísimo de alas de insecto (más aire, menos kazoo)."""
    p = step_var(r, v)
    d = 0.20
    env = fast_env(d, 0.26, 0.75, 1.6, 0.024, 0.46)
    f = 138.0 * p * curve(d, (0, 1.06), (1, 0.94)) * (1 + wander(r, d, 18, 0.05))
    ph = TAU * np.cumsum(f) / SR + r.uniform(0, TAU)
    beat = 0.25 + 0.75 * (0.5 + 0.5 * np.sin(ph)) ** 2.0
    air = beat * (pink(r, d, 0.22) * 1.6 + white(r, d) * 0.65)
    x = (bp(air, 620 * p, 2200 * p, 2) + bp(air, 2200 * p, 5200 * p, 1) * 0.45) * env
    return smooth_edge(soft_tame(drive(x, 1.15), 5400, -5.0, 160), 0.0025, 0.028)


def walk_tome(r, v):
    """Tomo de Tinta: golpe de tapa de cuero sobre charco de tinta y abanico de páginas."""
    p = step_var(r, v)
    cover = heel(r, 0.075, 100 * p, 290 * p, 0.019, 1.2) + dry_knock(r, 0.075, 240 * p, WOOD, 0.009, 0.9) * 0.6
    ink = wet_pops(r, 0.14, 3, 360, 1250, 2.3, 1.05, 0.5)
    pages = paper(r, 0.13, 30 * p, 1200, 4800) * bell(0.13, 0.40, 1.0, 1.7)
    x = lay((cover, 0.0, 0.95), (ink, 0.014, 0.58), (pages, 0.058, 0.78), warm=1.12)
    return smooth_edge(soft_tame(x, 5200, -5.0, 72), 0.002, 0.030)


# --- Jefes (`walk_*`, 3 variantes, peso y presencia, <= 0.50 s) ----------------------

def walk_matriarch(r, v):
    """Matriarca Fúngica: zancada pesada de patas arácnidas de quitina + chapoteo de sacos de esporas."""
    p = step_var(r, v)
    th = heel(r, 0.18, 50 * p, 160 * p, 0.048, 1.38)
    leg1 = dry_knock(r, 0.065, 420 * p, CHITIN_M, 0.008, 1.0)
    leg2 = dry_knock(r, 0.060, 540 * p, CHITIN_M, 0.007, 1.0)
    sac = slime(r, 0.27, 480 * p, 185 * p, 16) * decay(0.27, 0.088, 0.008)
    x = lay((th, 0.0, 1.0), (leg1, 0.0, 0.72), (sac, 0.025, 0.65), (leg2, r.uniform(0.088, 0.112), 0.68), warm=1.25)
    return smooth_edge(soft_tame(x, 3600, -5.0, 42), 0.0025, 0.042)


def walk_colossus(r, v):
    """Coloso de Escoria: pisada monumental de pilar de hierro, chapa de horno y escoria que cede."""
    p = step_var(r, v)
    sub = thump(0.32, 92 * p, 44 * p, 0.095, 0.028, 1.65)
    stomp = heel(r, 0.22, 48 * p, 155 * p, 0.065, 1.45)
    iron = dry_knock(r, 0.14, 215 * p, PLATE, 0.022, 0.9)
    slag = rocks(r, 0.34, 10, 160 * p, 720 * p, 1.45)
    sizz = crackle(r, 0.26, 95, 1800, 5200, 0.0014) * decay(0.26, 0.08, 0.005)
    x = lay((stomp, 0.0, 1.0), (sub, 0.0, 0.85), (iron, 0.004, 0.68), (slag, 0.024, 0.65), (sizz, 0.030, 0.34), warm=1.32)
    return smooth_edge(soft_tame(x, 4200, -5.0, 36), 0.0025, 0.048)


def walk_seraph(r, v):
    """Serafín Criogénico: golpe amplio y aéreo de grandes alas de hielo + ráfaga cristalina."""
    p = step_var(r, v)
    d = 0.37
    env = fast_env(d, 0.26, 0.72, 1.7, 0.032, 0.55)
    f_air = curve(d, (0, 360 * p), (0.30, 880 * p), (1, 220 * p)) * (1 + wander(r, d, 18, 0.14))
    wing = sweep_bp(pink(r, d, 0.42), f_air, 1.2) * env
    frost = bp(white(r, 0.33), 3400, 8400, 1) * fast_env(0.33, 0.28, 0.8, 1.7, 0.028, 0.45) * (0.65 + wander(r, 0.33, 36, 0.4))
    crys = grains(r, 0.30, 6, lambda q: dry_tick(q, 0.024, 3800 * p, 8200 * p, 0.006), 1.15, 0.75)
    x = lay((wing, 0.0, 0.95), (frost, 0.0, 0.68), (crys, 0.012, 0.52), warm=1.12)
    return smooth_edge(soft_tame(x, 8600, -4.5, 90), 0.0025, 0.040)


def walk_eel(r, v):
    """Anguila Madre: oleada honda de cuerpo sumergido en agua densa y chispazo eléctrico en superficie."""
    p = step_var(r, v)
    d = 0.37
    env = fast_env(d, 0.26, 0.75, 1.65, 0.036, 0.52)
    surge = sweep_bp(pink(r, d, 0.80), curve(d, (0, 175 * p), (0.35, 480 * p), (1, 125 * p)), 1.6) * env
    bubbles_w = wet_pops(r, 0.32, 7, 260, 1100, 2.2, 1.0, 0.45)
    zap = crackle(r, 0.26, 95, 2600, 6800, 0.0012) * bell(0.26, 0.38, 1.0, 1.7)
    x = lay((surge, 0.0, 1.0), (bubbles_w, 0.012, 0.68), (zap, 0.034, 0.45), warm=1.22)
    return smooth_edge(soft_tame(x, 6800, -5.0, 38), 0.0025, 0.042)


def walk_bonewright(r, v):
    """Relojero de Hueso: zanco de compás (latón + hueso seco) y escape mecánico de reloj de pie."""
    p = step_var(r, v)
    stilt = heel(r, 0.13, 64 * p, 205 * p, 0.034, 1.35) + dry_knock(r, 0.13, 350 * p, PLATE, 0.011, 0.9) * 0.75
    bone_c = grains(r, 0.16, 4, lambda q: dry_tick(q, 0.025, 850 * p, 2400 * p, 0.0045), 1.3, 0.8)
    tick1 = dry_tick(r, 0.030, 1800 * p, 4800 * p, 0.0055)
    tick2 = dry_tick(r, 0.028, 1350 * p, 3900 * p, 0.0050)
    creak = sweep_bp(pink(r, 0.19, 0.45), curve(0.19, (0, 290 * p), (1, 470 * p)), 2.4) * bell(0.19, 0.45, 1.1, 1.6)
    x = lay((stilt, 0.0, 1.0), (bone_c, 0.008, 0.62), (tick1, 0.015, 0.72), (creak, 0.045, 0.48), (tick2, r.uniform(0.140, 0.168), 0.76), warm=1.22)
    return smooth_edge(soft_tame(x, 5200, -5.0, 44), 0.002, 0.038)


def walk_archon(r, v):
    """Arconte Crono-Viscoso: pulso grave y oscuro de vacío, zarcillos húmedos y tic de reloj."""
    p = step_var(r, v)
    d = 0.37
    env = fast_env(d, 0.25, 0.75, 1.65, 0.040, 0.52)
    void_p = (bp(pink(r, d, 0.95), 48 * p, 145 * p, 2) * 2.4 + osc(68 * p * (1 + wander(r, d, 10, 0.03))) * 0.40) * env
    tendril = slime(r, 0.30, 480 * p, 175 * p, 14) * bell(0.30, 0.36, 0.9, 1.7)
    clock = dry_tick(r, 0.032, 1650 * p, 4200 * p, 0.0065)
    x = lay((void_p, 0.0, 1.0), (tendril, 0.018, 0.62), (clock, 0.006, 0.52), warm=1.22)
    return smooth_edge(soft_tame(x, 4200, -5.5, 38), 0.0025, 0.044)


def walk_scorpion(r, v):
    """Escorpión de Vidrio: pisadas pesadas de patas vítreas sobre arena profunda + placas secas."""
    p = step_var(r, v)
    th = heel(r, 0.14, 62 * p, 195 * p, 0.035, 1.32)
    gl1 = dry_knock(r, 0.075, 1050 * p, GLASS, 0.0085, 0.95)
    gl2 = dry_knock(r, 0.068, 1340 * p, GLASS, 0.0080, 0.95)
    dune = sand(r, 0.30, 1200, 4600, 32) * decay(0.30, 0.092, 0.004)
    x = lay((th, 0.0, 0.92), (gl1, 0.0, 0.78), (dune, 0.008, 0.80), (gl2, r.uniform(0.088, 0.118), 0.68), warm=1.2)
    return smooth_edge(soft_tame(x, 5600, -5.0, 45), 0.002, 0.042)


def walk_queen(r, v):
    """Reina de Ámbar: batida grave y potente de alas gigantes (aire cálido) + miel espesa."""
    p = step_var(r, v)
    d = 0.35
    env = fast_env(d, 0.25, 0.75, 1.6, 0.035, 0.50)
    f = 74.0 * p * curve(d, (0, 1.08), (1, 0.90)) * (1 + wander(r, d, 14, 0.06))
    ph = TAU * np.cumsum(f) / SR + r.uniform(0, TAU)
    beat = 0.25 + 0.75 * (0.5 + 0.5 * np.sin(ph)) ** 2.0
    air = beat * (pink(r, d, 0.65) * 1.9 + white(r, d) * 0.25)
    buzz = (bp(air, 95 * p, 340 * p, 2) + bp(air, 360 * p, 1150 * p, 1) * 0.55) * env
    honey = wet_pops(r, 0.26, 4, 230, 820, 2.3, 1.05, 0.5)
    x = lay((buzz, 0.0, 1.0), (honey, 0.042, 0.54), warm=1.22)
    return smooth_edge(soft_tame(x, 2600, -6.0, 42), 0.0025, 0.042)


def walk_librarian(r, v):
    """Bibliotecario sin Fondo: zancada de escalera de madera crujiente + libros y hojas en estantería."""
    p = step_var(r, v)
    stomp = heel(r, 0.15, 58 * p, 195 * p, 0.040, 1.35)
    wood = dry_knock(r, 0.11, 210 * p, WOOD, 0.015, 0.95)
    creak = sweep_bp(pink(r, 0.19, 0.45), curve(0.19, (0, 340 * p), (1, 610 * p)) * (1 + wander(r, 0.19, 26, 0.16)), 2.8) * bell(0.19, 0.42, 1.1, 1.6)
    books = paper(r, 0.23, 20 * p, 850, 4200) * bell(0.23, 0.46, 1.0, 1.7)
    x = lay((stomp, 0.0, 1.0), (wood, 0.0, 0.85), (creak, 0.024, 0.68), (books, 0.062, 0.62), warm=1.22)
    return smooth_edge(soft_tame(x, 4600, -5.0, 42), 0.0025, 0.042)


# --- Catálogo ------------------------------------------------------------------------

STEP = {"loud": -21.0, "room": (0.08, 0.04, 2200)}
STONE_OPT = {"loud": -21.0, "room": (0.06, 0.03, 2000)}
NAVE = {"loud": -20.5, "room": (0.17, 0.10, 2400)}
FOE_L = {"loud": -22.0, "room": (0.08, 0.04, 2200)}
FOE_F = {"loud": -22.5, "room": (0.10, 0.05, 2200)}
FOE_H = {"loud": -20.5, "room": (0.11, 0.06, 2100)}
BOSS = {"loud": -18.5, "room": (0.16, 0.08, 2100)}

SOUNDS = {
    # Suelos del héroe (4 variantes)
    "step_stone": (step_stone, 4, STONE_OPT),
    "step_moss": (step_moss, 4, STEP),
    "step_ash": (step_ash, 4, STEP),
    "step_snow": (step_snow, 4, STEP),
    "step_ice": (step_ice, 4, STEP),
    "step_mud": (step_mud, 4, STEP),
    "step_wet": (step_wet, 4, STEP),
    "step_bone": (step_bone, 4, STEP),
    "step_nave": (step_nave, 4, NAVE),
    "step_sand": (step_sand, 4, STEP),
    "step_wax": (step_wax, 4, STEP),
    "step_paper": (step_paper, 4, STEP),

    # Enemigos: reptadores y patas (3 variantes)
    "walk_spore": (walk_spore, 3, FOE_L),
    "walk_cinder": (walk_cinder, 3, FOE_L),
    "walk_fridge": (walk_fridge, 3, FOE_L),
    "walk_rime": (walk_rime, 3, FOE_L),
    "walk_toad": (walk_toad, 3, FOE_L),
    "walk_gargoyle": (walk_gargoyle, 3, FOE_L),
    "walk_amphora": (walk_amphora, 3, FOE_L),
    "walk_grub": (walk_grub, 3, FOE_L),

    # Enemigos: acólitos flotantes (3 variantes)
    "walk_cloak": (walk_cloak, 3, FOE_F),
    "walk_stoker": (walk_stoker, 3, FOE_F),
    "walk_buried": (walk_buried, 3, FOE_F),
    "walk_reeds": (walk_reeds, 3, FOE_F),
    "walk_drowned": (walk_drowned, 3, FOE_F),
    "walk_deacon": (walk_deacon, 3, FOE_F),
    "walk_candle": (walk_candle, 3, FOE_F),
    "walk_scribe": (walk_scribe, 3, FOE_F),

    # Enemigos: drones flotantes (3 variantes)
    "walk_coil": (walk_coil, 3, FOE_F),
    "walk_boiler": (walk_boiler, 3, FOE_F),
    "walk_compressor": (walk_compressor, 3, FOE_F),
    "walk_prism": (walk_prism, 3, FOE_F),
    "walk_bulb": (walk_bulb, 3, FOE_F),
    "walk_signal": (walk_signal, 3, FOE_F),
    "walk_skull": (walk_skull, 3, FOE_F),
    "walk_censer": (walk_censer, 3, FOE_F),
    "walk_obelisk": (walk_obelisk, 3, FOE_F),
    "walk_lantern": (walk_lantern, 3, FOE_F),

    # Enemigos: sanguijuelas y rastreros (3 variantes)
    "walk_leech": (walk_leech, 3, FOE_L),
    "walk_spring": (walk_spring, 3, FOE_L),
    "walk_worm": (walk_worm, 3, FOE_L),

    # Enemigos: centinelas pesados (3 variantes)
    "walk_sentinel": (walk_sentinel, 3, FOE_H),
    "walk_gatekeeper": (walk_gatekeeper, 3, FOE_H),
    "walk_stained": (walk_stained, 3, FOE_H),
    "walk_sandstone": (walk_sandstone, 3, FOE_H),
    "walk_waxguard": (walk_waxguard, 3, FOE_H),

    # Enemigos tardíos propios (3 variantes)
    "walk_scarab": (walk_scarab, 3, FOE_L),
    "walk_wasp": (walk_wasp, 3, FOE_F),
    "walk_tome": (walk_tome, 3, FOE_L),

    # Jefes (3 variantes)
    "walk_matriarch": (walk_matriarch, 3, BOSS),
    "walk_colossus": (walk_colossus, 3, BOSS),
    "walk_seraph": (walk_seraph, 3, BOSS),
    "walk_eel": (walk_eel, 3, BOSS),
    "walk_bonewright": (walk_bonewright, 3, BOSS),
    "walk_archon": (walk_archon, 3, BOSS),
    "walk_scorpion": (walk_scorpion, 3, BOSS),
    "walk_queen": (walk_queen, 3, BOSS),
    "walk_librarian": (walk_librarian, 3, BOSS),
}
