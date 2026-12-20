"""STROMBOLI 1.31.4: the 8 Casio CZ shapes of the Pd (OP1, OP2), the noise
modulation of OP3, OPERATOR +/- skipping the operators an engine does not
use. Software checks on the ARM fixture of the project (not the instrument)."""
import sys
from pathlib import Path

BASE = Path(__file__).resolve().parent
sys.path.insert(0, str(BASE / 'baseline'))
sys.path.insert(0, str(BASE))
import numpy as np
import build_patch
from verify_129 import E, ENGINE, LIVE, audio_panel, edit, levels, mono, text, va

NAMES = ['SA', 'Sq', 'PU', 'rE', 'dS', 'SP', 'r2', 'r3']


def need(ok, msg):
    if not ok:
        raise AssertionError(msg)


def pd_prog(a, waves1, on, alg=0, wave2=0):
    w = [0] * 6
    w[5] = waves1
    w[4] = wave2
    p = bytearray(levels(va(a.data(LIVE, 128), w, alg=alg), on))
    p[110] |= 0x40
    return p


def render(img, prog, n=1500, notes=(48,)):
    a = audio_panel(img)
    a.u.mem_write(LIVE, bytes(prog))
    for i, nn in enumerate(notes):
        a.call(0x20E864, (i, nn, 100))
    return np.array(mono(a, n), dtype=float), a


def verify_shapes(original, patched):
    res = {}
    a = audio_panel(patched)
    outs = {}
    for wave in range(8):
        # DCW closed (OP4 off): every non-resonant shape is the sine
        closed, b = render(patched, pd_prog(a, wave, (1,)))
        need(b.get32(ENGINE + 0x90 + 5 * 0x50 + 0x14) == wave + 6, 'OSC1 record of %s' % NAMES[wave])
        opened, _ = render(patched, pd_prog(a, wave, (1, 4)))
        need(np.abs(opened).max() > 1e6 and np.abs(opened).max() < (1 << 27), '%s level %d' % (NAMES[wave], np.abs(opened).max()))
        outs[wave] = (closed, opened)
    sine = outs[0][0]
    for wave in (1, 2, 4, 5):
        d = np.abs(outs[wave][0] - sine).max() / np.abs(sine).max()
        need(d < 0.01, '%s with DCW 0 is not the sine (%.4f)' % (NAMES[wave], d))
    for i in range(8):
        for j in range(i + 1, 8):
            d = np.abs(outs[i][1] - outs[j][1]).max() / np.abs(outs[i][1]).max()
            need(d > 0.05, '%s and %s open sound the same (%.4f)' % (NAMES[i], NAMES[j], d))
    spec = lambda x: np.abs(np.fft.rfft(x[500:1500] * np.hanning(1000)))
    centroid = lambda h: (h * np.arange(len(h))).sum() / h.sum()
    for wave in range(8):
        c, o = outs[wave]
        cc, co = centroid(spec(c)), centroid(spec(o))
        res[NAMES[wave]] = 'centroid %.1f -> %.1f' % (cc, co)
        # resonant shapes (rE r2 r3) are bright already at DCW 0 (the window)
        need(co > (1.1 if wave in (3, 6, 7) else 1.5) * cc,
             '%s: DCW does not brighten (%.1f -> %.1f)' % (NAMES[wave], cc, co))
    # OSC2: the same 8 shapes (record = wave + 1)
    for wave in range(8):
        _, b = render(patched, pd_prog(a, 0, (1, 2, 4), wave2=wave))
        need(b.get32(ENGINE + 0x90 + 4 * 0x50 + 0x14) == wave + 1, 'OSC2 record %d' % wave)
    return res


def verify_noise(original, patched):
    a = audio_panel(patched)
    # OP3 off: identical to 1.31.3 (no noise reaches the phase)
    base, _ = render(patched, pd_prog(a, 0, (1, 2, 4)))
    noisy, _ = render(patched, pd_prog(a, 0, (1, 2, 3, 4)))
    need(np.abs(noisy - base).max() > 0.02 * np.abs(base).max(), 'OP3 changes nothing')
    # noise spreads the spectrum: more energy away from the harmonics
    spec = lambda x: np.abs(np.fft.rfft(x[500:1500] * np.hanning(1000)))
    hb, hn = spec(base), spec(noisy)
    floor = lambda h: np.median(h) / h.max()
    need(floor(hn) > 3 * floor(hb), 'noise floor %.5f -> %.5f' % (floor(hb), floor(hn)))
    # two runs of OP3 off are identical (no hidden noise)
    again, _ = render(patched, pd_prog(a, 0, (1, 2, 4)))
    need(np.array_equal(base, again), 'OP3 off not deterministic')
    return {'floor_off': round(floor(hb), 5), 'floor_on': round(floor(hn), 5)}


def op_after(img, engine, start, step):
    a = audio_panel(img)
    p = bytearray(a.data(LIVE, 128))
    p[110] = (p[110] & 0x3F) | {'FM': 0, 'VA': 0x80, 'Pd': 0xC0}[engine]
    a.u.mem_write(LIVE, bytes(p))
    a.u.mem_write(E + 4, bytes([start]))
    a.call(0x200129B4, (E, step & 0xFFFFFFFF))
    return a.data(E + 4, 1)[0]


def verify_operator_skip(original, patched):
    # 0..5 = OP1..OP6, 6 = page A; going round (1.31.2)
    want = {'FM': [0, 1, 2, 3, 4, 5, 6], 'VA': [0, 1, 2, 3, 4, 6], 'Pd': [0, 1, 2, 3, 6]}
    res = {}
    for eng, ring in want.items():
        for i, op in enumerate(ring):
            nxt, prv = ring[(i + 1) % len(ring)], ring[i - 1]
            need(op_after(patched, eng, op, 1) == nxt, '%s + from %d' % (eng, op))
            need(op_after(patched, eng, op, -1) == prv, '%s - from %d' % (eng, op))
        res[eng] = ' '.join('A' if o == 6 else str(o + 1) for o in ring)
    # standing on an unused operator (engine changed under it): the next one is used
    need(op_after(patched, 'Pd', 5, 1) == 6 and op_after(patched, 'Pd', 4, -1) == 3, 'Pd from OP5/OP6')
    return res


def verify_edit_names(original, patched):
    a = audio_panel(patched)
    p = bytearray(a.data(LIVE, 128)); p[110] |= 0xC0
    a.u.mem_write(LIVE, bytes(p))
    got = {}
    for op, slider, want in ((0, 64, 'dS'), (0, 127, 'r3'), (1, 80, 'SP'), (2, 127, 'no'), (3, 127, 'dC')):
        edit(a, op, 0x16)
        a.call(0x20012A2C, (E, slider))
        t = text(a)
        need(t.endswith(want), 'Pd OP%d wave %d: %r' % (op + 1, slider, t))
        got['OP%d/%d' % (op + 1, slider)] = t
    # OP3, OP4 of the Pd have no wave: the value stays 0
    for op in (2, 3):
        blk = a.data(LIVE + (5 - op) * 17, 17)
        need(not any(blk[k] & 0x80 for k in (11, 12, 13)), 'Pd OP%d wave stored' % (op + 1))
    # VA unchanged
    p[110] = (p[110] & 0x3F) | 0x80
    a.u.mem_write(LIVE, bytes(p))
    edit(a, 0, 0x16); a.call(0x20012A2C, (E, 127))
    need(text(a).endswith('Si'), 'VA OP1 wave: %r' % text(a))
    return got


TASKS = [('v1314/shapes', verify_shapes), ('v1314/noise', verify_noise),
         ('v1314/operator_skip', verify_operator_skip), ('v1314/edit_names', verify_edit_names)]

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
