"""Genera los efectos de glorp/assets/sfx. Hace falta: pip install numpy scipy soundfile

  python tools/sfx/build.py                 todos
  python tools/sfx/build.py weapons         un módulo (tools/sfx/set_weapons.py)
  python tools/sfx/build.py weapons atk_    solo los id que empiezan así
  python tools/sfx/build.py --out carpeta   en otro sitio (también deja .wav y espectrogramas con --look)

Cada módulo set_*.py tiene SOUNDS: id -> (función, variantes, opciones). La función recibe (r, v): su
azar y el número de variante. Opciones: loud (dB, ver lab.loudness), room=(tamaño, mezcla, brillo).
Mismo id = mismo sonido siempre. Con varias variantes salen id_1.ogg, id_2.ogg... y el juego las alterna.
"""
import glob
import importlib
import os
import sys
import zlib
from concurrent.futures import ProcessPoolExecutor

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import lab  # noqa: E402

DEST = os.path.join(HERE, "..", "..", "glorp", "assets", "sfx")


def render(mod, sid, v):
    fn, count, opt = importlib.import_module(mod).SOUNDS[sid]
    r = np.random.default_rng(zlib.crc32(f"{sid}:{v}".encode()))
    x = fn(r, v)
    if x.ndim == 1:
        size, wet, dark = opt.get("room", (0.3, 0.16, 4000))
        x = lab.room(r, x, size, wet, dark)
    return lab.master(x, opt.get("loud", -13.0))


def job(args):
    import soundfile as sf
    mod, sid, v, count, out, look = args
    x = render(mod, sid, v)
    name = sid if count == 1 else f"{sid}_{v + 1}"
    sf.write(os.path.join(out, name + ".ogg"), x.astype(np.float32), lab.SR, format="OGG", subtype="VORBIS", compression_level=0.55)
    if look:
        sf.write(os.path.join(out, name + ".wav"), x, lab.SR, subtype="PCM_16")
    m = x.mean(1)
    sp = np.abs(np.fft.rfft(m)) ** 2
    f = np.fft.rfftfreq(len(m), 1 / lab.SR)
    return name, len(x) / lab.SR, lab.loudness(x), 20 * np.log10(np.abs(x).max()), (sp * f).sum() / sp.sum()


def main():
    av = sys.argv[1:]
    look = "--look" in av
    out = av[av.index("--out") + 1] if "--out" in av else DEST
    rest = [a for i, a in enumerate(av) if not a.startswith("--") and (i == 0 or av[i - 1] != "--out")]
    mods = ["set_" + rest[0]] if rest else sorted(os.path.basename(p)[:-3] for p in glob.glob(HERE + "/set_*.py"))
    os.makedirs(out, exist_ok=True)
    jobs = [(m, sid, v, c, out, look) for m in mods for sid, (_, c, _o) in importlib.import_module(m).SOUNDS.items()
            if len(rest) < 2 or sid.startswith(tuple(rest[1:])) for v in range(c)]
    with ProcessPoolExecutor(max_workers=4) as ex:
        for name, dur, loud, peak, cen in ex.map(job, jobs, chunksize=2):
            print(f"{name:34s} {dur:5.2f} s  vol {loud:6.1f}  pico {peak:5.1f}  centro {cen:6.0f} Hz")


if __name__ == "__main__":
    main()
