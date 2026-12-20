"""STROMBOLI 1.31.5: the Pd modes of ALGORITHM (MIX, OCT, RING, N2) and the
ALGORITHM knob limited to the modes of VA (8) and Pd (4). Software checks on
the ARM fixture of the project (not the instrument)."""
import sys
from pathlib import Path

BASE = Path(__file__).resolve().parent
sys.path.insert(0, str(BASE / 'baseline'))
sys.path.insert(0, str(BASE))
import numpy as np
import build_patch
from verify_129 import LIVE, audio_panel, levels, mono, va


def need(ok, msg):
    if not ok:
        raise AssertionError(msg)


def knob(img, engine, value):
    a = audio_panel(img)
    p = bytearray(a.data(LIVE, 128))
    p[110] = (p[110] & 0x20) | {'FM': 0, 'VA': 0x80, 'Pd': 0xC0}[engine]
    a.u.mem_write(LIVE, bytes(p))
    a.call(0x20014AF0, (value,))
    return a.data(LIVE + 110, 1)[0] & 0x1F, a.data(LIVE + 110, 1)[0] & 0xC0


def verify_knob(original, patched):
    res = {}
    for eng, n in (('FM', 32), ('VA', 8), ('Pd', 4)):
        seen = []
        for v in range(32):
            alg, bits = knob(patched, eng, v)
            need(bits == {'FM': 0, 'VA': 0x80, 'Pd': 0xC0}[eng], 'engine bits changed')
            need(alg == (v if eng == 'FM' else v * n // 32), '%s knob %d -> %d' % (eng, v, alg))
            if not seen or seen[-1] != alg:
                seen.append(alg)
        need(seen == list(range(n)), '%s positions %s' % (eng, seen))
        res[eng] = '%d positions' % len(seen)
    # Korg 1.12 untouched by the hook: FM is identical
    for v in (0, 7, 31):
        need(knob(original, 'FM', v)[0] == knob(patched, 'FM', v)[0], 'FM differs from Korg')
    return res


def render(img, alg, on, waves=(0, 0), n=1500):
    a = audio_panel(img)
    w = [0] * 6
    w[5], w[4] = waves
    p = bytearray(levels(va(a.data(LIVE, 128), w, alg=alg), on))
    p[110] |= 0x40
    a.u.mem_write(LIVE, bytes(p))
    a.call(0x20E864, (0, 48, 100))
    return np.array(mono(a, n), dtype=float)


def f0(x):
    seg = x[500:] * np.hanning(len(x) - 500)
    h = np.abs(np.fft.rfft(seg, 1 << 16))
    return float(np.argmax(h[8:]) + 8) * 50000 / (1 << 16)


def verify_pd_modes(original, patched):
    res = {}
    # OCT: line 2 alone (OP1 off) sounds an octave up
    mix2, oct2 = render(patched, 0, (2,), n=4000), render(patched, 1, (2,), n=4000)
    r = f0(oct2) / f0(mix2)
    need(abs(r - 2) < 0.02, 'OCT: %.1f Hz vs %.1f Hz' % (f0(oct2), f0(mix2)))
    res['OCT'] = 'line 2 %.1f Hz -> %.1f Hz' % (f0(mix2), f0(oct2))
    # line 1 is not moved by OCT
    need(np.array_equal(render(patched, 0, (1, 4)), render(patched, 1, (1, 4))), 'OCT moved line 1')
    # N2: the noise of OP3 leaves line 1 clean, still reaches line 2
    clean = render(patched, 0, (1, 4))
    need(np.array_equal(render(patched, 3, (1, 3, 4)), clean), 'N2: noise on line 1')
    need(not np.array_equal(render(patched, 3, (2, 3, 4)), render(patched, 3, (2, 4))), 'N2: no noise on line 2')
    need(not np.array_equal(render(patched, 0, (1, 3, 4)), clean), 'MIX: no noise on line 1')
    # RING (2, and 6 of older programs) multiplies, MIX (0, 4) sums
    ring = render(patched, 2, (1, 2, 4))
    need(np.array_equal(ring, render(patched, 6, (1, 2, 4))), 'RING 6 differs from 2')
    need(not np.array_equal(ring, render(patched, 0, (1, 2, 4))), 'RING equals MIX')
    need(np.array_equal(render(patched, 4, (1, 2, 4)), render(patched, 0, (1, 2, 4))), 'mode 4 is not MIX')
    res['N2'] = 'line 1 clean, line 2 noisy'
    return res


TASKS = [('v1315/knob', verify_knob), ('v1315/pd_modes', verify_pd_modes)]

if __name__ == '__main__':
    o, p, *_ = build_patch.build()
    failed = 0
    for name, fn in TASKS:
        try:
            print(name, 'PASS', fn(o, p), flush=True)
        except Exception as e:
            failed += 1
            import traceback; traceback.print_exc()
            print(name, 'FAIL', type(e).__name__, e, flush=True)
    raise SystemExit(1 if failed else 0)
