"""Mide los .ogg y avisa de lo que un oído notaría: volumen, picos, arranque tardío, cortes y parecidos.

  python tools/sfx/check.py [prefijo...] [--dir carpeta]
Parecido: 0 = idénticos. Por debajo de 1.0 entre dos id distintos, cuesta distinguirlos jugando."""
import glob
import os
import sys

import numpy as np
import soundfile as sf
from scipy import signal

import lab

av = sys.argv[1:]
d = av[av.index("--dir") + 1] if "--dir" in av else os.path.join(lab.__file__, "../../../glorp/assets/sfx")
want = tuple(a for i, a in enumerate(av) if not a.startswith("--") and (i == 0 or av[i - 1] != "--dir"))
feats, bad = {}, 0
edges = np.geomspace(50, 16000, 25)
for p in sorted(glob.glob(os.path.join(d, "*.ogg"))):
    name = os.path.basename(p)[:-4]
    if want and not name.startswith(want):
        continue
    x, sr = sf.read(p)
    m = x.mean(1)
    e = np.sqrt(np.convolve(m * m, np.ones(441) / 441, "same"))
    top = e.argmax() / sr
    first = np.nonzero(e > e.max() * 0.1)[0][0] / sr
    warn = []
    if np.abs(x).max() > 0.999: warn.append("RECORTA")
    if first > 0.03: warn.append(f"silencio inicial {first * 1000:.0f} ms")
    if e[-441:].max() > e.max() * 0.05: warn.append("final cortado")
    if abs(m.mean()) > 0.01: warn.append("continua")
    f, t, S = signal.stft(np.pad(m, (0, sr))[:int(1.2 * sr)], sr, nperseg=1024, noverlap=768)
    P = np.abs(S) ** 2
    band = np.stack([P[(f >= a) & (f < max(b, a + 45))].sum(0) for a, b in zip(edges[:-1], edges[1:])])
    slots = [(0, .03), (.03, .08), (.08, .18), (.18, .4), (.4, 1.1)]
    v = np.stack([band[:, (t >= a) & (t < b)].mean(1) for a, b in slots], 1)
    v = 10 * np.log10(v / v.max() + 1e-5)
    feats[name] = np.maximum(v, -45)
    bad += bool(warn)
    print(f"{name:34s} {len(x) / sr:5.2f} s  vol {lab.loudness(x):6.1f}  golpe a {top * 1000:4.0f} ms  {'  '.join(warn)}")
base = lambda s: s.rsplit("_", 1)[0] if s.rsplit("_", 1)[-1].isdigit() else s
ks = list(feats)
pairs = sorted((np.sqrt(np.mean((feats[a] - feats[b]) ** 2)) / 5.0, a, b) for i, a in enumerate(ks) for b in ks[i + 1:] if base(a) != base(b))
print("\nMás parecidos entre sí:")
for s, a, b in pairs[:15]:
    print(f"  {s:4.2f}  {a}  ~  {b}")
print(f"\n{len(ks)} archivos, {bad} con avisos, {sum(s < 1.0 for s, *_ in pairs)} parejas demasiado parecidas")
