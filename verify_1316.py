"""1.31.6: in EDIT, PARAMETER +/- only reaches the parameters the engine uses.

VA: OP3 (sub / noise) has no frequency parameters, OP4 (PWM) and OP5 (pitch
of OSC2) neither frequency nor wave; Pd: OP3 (noise) and OP4 (DCW) neither
frequency nor wave; VA and Pd: no FdbK on page A. FM unchanged. OPERATOR
onto an operator where the parameter is not used moves it to OLvL."""
import sys
sys.path.insert(0, 'baseline'); sys.path.insert(0, '.')
from verify_129 import E, LIVE, audio_panel, text

FREQ = {0x12, 0x13, 0x14, 0x15}
FREQ_WAVE = FREQ | {0x16}
SKIP = {
    'FM': {op: set() for op in range(7)},
    'VA': {0: set(), 1: set(), 2: FREQ, 3: FREQ_WAVE, 4: FREQ_WAVE, 6: {0x1E}},
    'Pd': {0: set(), 1: set(), 2: FREQ_WAVE, 3: FREQ_WAVE, 6: {0x1E}},
}


def need(ok, msg):
    if not ok: raise AssertionError(msg)


def engine(a, eng):
    p = bytearray(a.data(LIVE, 128))
    p[110] = (p[110] & 0x3F) | {'FM': 0, 'VA': 0x80, 'Pd': 0xC0}[eng]
    a.u.mem_write(LIVE, bytes(p))


def walk(img, eng, op, step):
    a = audio_panel(img)
    engine(a, eng)
    lo, hi, at = (0x16, 0x41, 3) if op == 6 else (0, 0x16, 2)
    a.u.mem_write(E + 4, bytes([op]))
    a.u.mem_write(E + at, bytes([lo]))
    seen = [lo]
    for _ in range(hi - lo + 1):
        a.call(0x20012978, (E, step & 0xFFFFFFFF))
        seen.append(a.data(E + at, 1)[0])
    return a, seen


def verify_parameter_skip(original, patched):
    res = {}
    for eng, ops in SKIP.items():
        for op, skip in ops.items():
            lo, hi = (0x16, 0x41) if op == 6 else (0, 0x16)
            ring = [i for i in range(lo, hi + 1) if i not in skip]
            for step in (1, -1):
                a, seen = walk(patched, eng, op, step)
                want = [ring[(k * step) % len(ring)] for k in range(len(seen))]
                need(seen == want, '%s op %d step %d: %s' % (eng, op, step, [hex(x) for x in seen]))
            res['%s %s' % (eng, 'A' if op == 6 else 'OP%d' % (op + 1))] = len(ring)
    # readout follows (e.g. Pd OP4 from OLvL goes round to ON)
    a = audio_panel(patched); engine(a, 'Pd')
    a.u.mem_write(E + 2, bytes([0x11, 0, 3]))
    a.call(0x20012978, (E, 1))
    t = text(a)
    need(a.data(E + 2, 1)[0] == 0 and 'ON' in t, 'Pd OP4 after OLvL: %r' % t)
    # FM: the native behaviour of 1.31.2 (every parameter)
    for op in (0, 6):
        _, s1 = walk(patched, 'FM', op, 1)
        need(len(set(s1)) == (0x17 if op < 6 else 0x2C), 'FM op %d' % op)
    return res


def verify_operator_param(original, patched):
    got = {}
    for eng, op_from, step, op_to, par, want in (
            ('Pd', 1, 1, 2, 0x13, 0x11), ('Pd', 1, 1, 2, 0x16, 0x11), ('Pd', 6, -1, 3, 0x14, 0x11),
            ('VA', 1, 1, 2, 0x16, 0x16), ('VA', 1, 1, 2, 0x15, 0x11), ('VA', 2, 1, 3, 0x16, 0x11),
            ('FM', 2, 1, 3, 0x13, 0x13), ('Pd', 3, 1, 6, 0x13, 0x13), ('Pd', 2, -1, 1, 0x05, 0x05)):
        a = audio_panel(patched); engine(a, eng)
        a.u.mem_write(E + 2, bytes([par]))
        a.u.mem_write(E + 4, bytes([op_from]))
        a.call(0x200129B4, (E, step & 0xFFFFFFFF))
        need(a.data(E + 4, 1)[0] == op_to, '%s op %d -> %d' % (eng, op_from, op_to))
        p = a.data(E + 2, 1)[0]
        need(p == want, '%s OP%d param %#x -> %#x' % (eng, op_to + 1, par, p))
        got['%s %s %#x' % (eng, 'A' if op_to == 6 else 'OP%d' % (op_to + 1), par)] = text(a).strip()
    return got


TASKS = [('v1316/parameter_skip', verify_parameter_skip), ('v1316/operator_param', verify_operator_param)]

if __name__ == '__main__':
    from build_patch import build
    o, p, *_ = build()
    for n, f in TASKS: print(n, f(o, p))
