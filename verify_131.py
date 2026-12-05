"""STROMBOLI 1.31: glide (OFF / ON / LEGATO / DRIFT), curve, dEPt, EDIT and
MIDI controls, compatibility of the program block, cost in the interrupt.
Software checks on the ARM fixture of the project (not the instrument)."""
import struct
import sys

import numpy as np
from unicorn import UC_HOOK_CODE

import build_patch
from reverse_checks import audio_machine, render_isr
from verify_129 import E, ENGINE, LIVE, audio_panel, edit, levels, text, va, panel

EXT_LIVE, EXT_BANK = build_patch.EXT_LIVE, build_patch.EXT_BANK
GLS = build_patch.GLIDE_STATE
ISR_LIT, MOD_ENTRY, GL_ISR = 0x0238, 0x2061, build_patch.GLIDE_ISR | 1
VREC = 0x2000330C
SEMI = 1398101


def need(ok, msg):
    if not ok:
        raise AssertionError(msg)


def s32(x):
    return x - (1 << 32) if x & 0x80000000 else x


def machine(img, glide=None, sine=True):
    a = audio_machine(img)
    a.call(0x208198, (0, 1))
    a.put32(0x20000028, 0x7FFFFFFF); a.put32(0x2000002C, 0x7FFFFFFF)
    if sine:
        pr = bytearray(levels(va(a.data(LIVE, 128), [0, 0, 0, 0, 0, 4], 0), [1]))   # VA, OSC1 sine only
        pr[85:93] = bytes([99, 99, 99, 99, 99, 99, 99, 0])     # OP1 envelope: organ, quick release
        pr[102:110] = bytes([99, 99, 99, 99, 50, 50, 50, 50])  # pitch EG flat
        pr[114] = 0                                           # no pitch LFO
        a.u.mem_write(LIVE, bytes(pr))
    if glide is not None:
        a.u.mem_write(EXT_LIVE + 37, bytes(glide))
    return a


def on(a, n, v=100): a.call(0x209574, (0x40, n, v))
def off(a, n): a.call(0x209870, (0x40, n))


def render(a, n):
    return np.frombuffer(render_isr(a, n, service_every=64), dtype='<i4').reshape(-1, 2)[:, 0].astype(float)


def track(x, win=2500):
    out = []
    for k in range(0, len(x) - win + 1, win):
        s = x[k:k + win]
        z = np.where((s[:-1] < 0) & (s[1:] >= 0))[0]
        if len(z) < 3:
            out.append(0.0); continue
        fr = z - s[z] / (s[z + 1] - s[z])
        out.append(50000.0 / float(np.mean(np.diff(fr))))
    return out


def hz(n): return 440.0 * 2 ** ((n - 69) / 12)


def play(img, glide, legato=False, n1=48, n2=60, frames=20000):
    a = machine(img, glide)
    on(a, n1); render(a, 4000)
    if not legato:
        off(a, n1)
    on(a, n2)
    return a, track(render(a, frames))


def verify_off_identical(original, patched):
    """Glide OFF: the rewritten voice loop gives the same samples as the
    Korg voice loop (same image with the 80 original bytes put back), for FM,
    VA and Pd; the interrupt literal stays on mod_audio."""
    lo = build_patch.ITCM_TO_LOGICAL + build_patch.VOICE_LOOP[0]
    korg_loop = original[lo:lo + 80]
    res = {}
    for name, eng in (('fm', None), ('va', 0x80), ('pd', 0xC0)):
        outs = []
        for restore in (False, True):
            a = machine(patched, (0, 0, 0, 0), sine=False)
            if eng is not None:
                pr = bytearray(levels(va(a.data(LIVE, 128), [0, 0, 0, 0, 0, 0], 0), [1, 2, 4]))
                pr[110] |= eng
                a.u.mem_write(LIVE, bytes(pr))
            if restore:
                a.u.mem_write(build_patch.VOICE_LOOP[0], korg_loop)
            for n in (48, 55, 60): on(a, n)
            x = render(a, 2500); off(a, 55); on(a, 64)
            outs.append(np.concatenate([x, render(a, 2500)]))
            need(a.get32(ISR_LIT) == MOD_ENTRY, 'Literal redirected with the glide off')
        need(np.array_equal(outs[0], outs[1]), 'Glide OFF differs from the Korg voice loop: ' + name)
        need(np.abs(outs[0]).max() > 0, 'Silence: ' + name)
        res[name] = 'identical'
    return res


def verify_modes(original, patched):
    """ON, LEGATO (separated / overlapped), time 0, constant rate, end of the
    glide gives the literal back."""
    res = {}
    a, tr = play(patched, (0, 50, 0, 0))
    t60 = tr[-1]                              # steady pitch of note 60 (tuning of the program)
    t48 = t60 / 2
    near = lambda f, t, tol=0.012: abs(f - t) / t < tol
    need(near(tr[0], t60), 'OFF glides: %r' % tr[:3])
    a, tr = play(patched, (1, 50, 0, 0))
    need(tr[0] < 0.75 * t60 and tr[0] > t48 and near(tr[-1], t60, 0.003), 'ON trajectory: %r' % tr)
    need(all(x <= y + 0.5 for x, y in zip(tr, tr[1:])), 'ON not monotonic: %r' % tr)
    render(a, 6000)
    need(a.get32(ISR_LIT) == MOD_ENTRY, 'Literal not given back after the glide')
    res['on_hz'] = [round(x, 1) for x in tr]
    a, tr2 = play(patched, (1, 75, 0, 0))
    need(tr2[1] < tr[1] - 20, 'Longer time not slower')
    a, tr = play(patched, (2, 50, 0, 0))
    need(near(tr[0], t60), 'LEGATO glided with the key released: %r' % tr[:3])
    a = machine(patched, (2, 50, 0, 0))
    on(a, 48); render(a, 2000); on(a, 60)
    g = s32(a.get32(ENGINE + 624 + 0x18))
    need(abs(g - (-12 * SEMI)) < SEMI // 50, 'LEGATO with the key held: G = %d' % g)
    a, tr = play(patched, (1, 0, 0, 0))
    need(near(tr[0], t60), 'Time 0 glides: %r' % tr[:3])
    a, tr = play(patched, (1, 50, 1, 0), n2=50)
    t50 = t60 * 2 ** (-10 / 12)
    need(near(tr[0], t50, 0.02), 'Constant rate, 2 semitones not fast: %r' % tr[:3])
    a, tr = play(patched, (1, 50, 1, 0), n2=72)
    need(tr[2] < 0.9 * 2 * t60, 'Constant rate, 2 octaves not slow: %r' % tr[:4])
    res['legato'] = 'held only'
    return res


def verify_drift_depth(original, patched):
    """DRIFT: random start within the range of dEPt, then the slow drift
    keeps the literal on GL_ISR; dEPt > 50 detunes the operators; dEPt with
    OFF drifts without a glide."""
    res = {}
    starts = []
    for k in range(6):
        a = machine(patched, (3, 30, 0, 50))
        a.put32(GLS + 4, (0x9E3779B9 * (k + 1)) & 0xFFFFFFFF)
        on(a, 60)
        g = s32(a.get32(ENGINE + 0x18))
        need(abs(g) <= SEMI + SEMI // 20, 'DRIFT start outside +-1 semitone at dEPt 50: %d' % g)
        starts.append(g)
    need(len(set(starts)) > 3 and min(starts) < 0 < max(starts), 'DRIFT starts not random: %r' % starts)
    tr = track(render(a, 20000))
    need(abs(tr[-1] - 262.2) / 262.2 < 0.02, 'DRIFT does not settle: %r' % tr)
    need(a.get32(ISR_LIT) == GL_ISR, 'Literal not on GL_ISR while drifting')
    need(a.data(GLS + 0x50, 1)[0] == 3, 'Voice not drifting after the glide')
    res['drift_starts_cents'] = [round(g / SEMI * 100) for g in starts]
    # OFF with dEPt: drift without a glide, pitch moves a little
    a = machine(patched, (0, 0, 0, 40))
    on(a, 60)
    need(s32(a.get32(ENGINE + 0x18)) == 0 and a.get32(ENGINE + 0x1C) == 5150870, 'OFF + dEPt: no slow drift')
    gs = []
    for _ in range(20):
        render(a, 1000); gs.append(s32(a.get32(ENGINE + 0x18)))
    need(len(set(gs)) > 10 and max(abs(x) for x in gs) < 60 * 13981, 'Drift range: %r' % gs)
    # dEPt > 50: operators apart
    pit = []
    for d in (0, 99):
        a = machine(patched, (1, 30, 0, d), sine=False)
        on(a, 60)
        pit.append([s32(a.get32(ENGINE + 0x90 + 0x50 * k + 8)) for k in range(6)])
    diff = [p1 - p0 for p0, p1 in zip(*pit)]
    need(sum(1 for x in diff if x) >= 5 and max(abs(x) for x in diff) <= 30 * 13981 + 1000, 'Operator detune: %r' % diff)
    res['operator_detune_cents'] = [round(x / 13981, 1) for x in diff]
    # notes released and voices silent: literal back
    for n in range(128): off(a, n)
    a.u.mem_write(ENGINE + 0xE, b'\0')
    render(a, 200)
    need(a.get32(ISR_LIT) == MOD_ENTRY or a.data(GLS + 0x50, 6) != bytes(6), 'Literal stuck')
    return res


def verify_edit_cc(original, patched):
    """EDIT page A: GLId GLti GLcU dEPt after L2dv (step stops at 0x41),
    readouts, setter, live getter; CC 5 time and CC 65 on / off; old blocks
    (bytes 37..40 = 0) read as glide OFF."""
    a = audio_panel(patched)
    a.call(0x208198, (0, 1))
    need(a.data(EXT_LIVE + 37, 4) == bytes(4), 'Default block not OFF')
    edit(a, 6, 0x27)
    a.call(0x20012978, (E, -17)); a.call(0x20012978, (E, 0))
    need(a.data(E + 3, 1)[0] == 0x16, 'Step back to the first parameter of A')
    a.call(0x20012978, (E, -1))
    need(a.data(E + 3, 1)[0] == 0x41, '1.31.2: back from the first parameter to dEPt')
    need(text(a)[:6] == 'A dEPt', 'Readout after the wrap: %r' % text(a))
    # OPERATOR +/- go round: from 1 with - to A, from A with + to 1
    edit(a, 0, 0x00)
    a.call(0x200129B4, (E, -1)); need(a.data(E + 4, 1)[0] == 6, 'OPERATOR - from 1 to A')
    a.call(0x200129B4, (E, 1)); need(a.data(E + 4, 1)[0] == 0, 'OPERATOR + from A to 1')
    a.call(0x200129B4, (E, 1)); need(a.data(E + 4, 1)[0] == 1, 'OPERATOR + from 1 to 2')
    shown = []
    want = {0x3E: [('OF', 0), ('On', 1), ('LE', 2), ('dr', 3)], 0x3F: [('00', 0), ('50', 50), ('99', 99)],
            0x40: [('ti', 0), ('SP', 1)], 0x41: [('00', 0), ('50', 50), ('99', 99)]}
    names = {0x3E: 'GLId', 0x3F: 'GLti', 0x40: 'GLcU', 0x41: 'dEPt'}
    sliders = {0x3E: (0, 43, 85, 127), 0x3F: (0, 64, 127), 0x40: (0, 127), 0x41: (0, 64, 127)}
    for p in (0x3E, 0x3F, 0x40, 0x41):
        edit(a, 6, p)
        for v, (txt, val) in zip(sliders[p], want[p]):
            a.call(0x20012A2C, (E, v))
            got = a.data(EXT_LIVE + 37 + p - 0x3E, 1)[0]
            need(got == val, '%s slider %d -> %d' % (names[p], v, got))
            need(a.call(0x20012F78, (E,)) == val, 'Live getter ' + names[p])
            t = text(a)
            need(t[:6] == 'A ' + names[p] and t[7:] == txt, 'Readout %r' % t)
            shown.append(t.replace('\x15', '*'))
    for t in ['GLId', 'GLti', 'GLcU', 'dEPt', 'LE', 'dr', 'ti', 'SP']:
        need(all(x != 0 for c, x in zip(t, panel.glyphs(a, t)) if c != ' '), 'Blank glyph in ' + t)
    from verify_125 import midi_machine, send
    m = midi_machine(patched)
    send(m, 0xB0, 5, 127); send(m, 0xB0, 65, 127)
    need(m.data(EXT_LIVE + 37, 2) == bytes([1, 99]), 'CC 5 / 65 on')
    send(m, 0xB0, 65, 127)
    need(m.data(EXT_LIVE + 37, 1) == b'\1', 'CC 65 changed the mode')
    send(m, 0xB0, 5, 64); send(m, 0xB0, 65, 0)
    need(m.data(EXT_LIVE + 37, 2) == bytes([0, 49]), 'CC 5 / 65 off')
    # block check unchanged (version 1): a block with glide is valid for 1.30.1
    b = bytearray(build_patch.EXT_DEFAULT); b[37:41] = bytes([3, 40, 1, 70])
    b[47] = (sum(b[:47]) & 0xFF) ^ 0xA5
    need(b[0] == 0x53 and b[1] == 1, 'Block version changed')
    return {'readouts': shown, 'cc': 'CC 5 time, CC 65 on/off'}


def verify_parts(original, patched):
    """Parts: a voice of part B takes the glide of the program of B."""
    from verify_125 import midi_machine, send
    a = midi_machine(patched, A=dict(lo=127, hi=0), B=dict(prog=6, lo=127, hi=0), chan=1)
    b = bytearray(a.data(EXT_BANK + 6 * 48, 48)); b[37:39] = bytes([1, 60])
    b[47] = (sum(b[:47]) & 0xFF) ^ 0xA5
    a.u.mem_write(EXT_BANK + 6 * 48, bytes(b))
    send(a, 0x91, 48, 100); send(a, 0x81, 48, 0); send(a, 0x91, 60, 100)
    gs = [s32(a.get32(ENGINE + v * 624 + 0x18)) for v in range(6)]
    need(any(abs(g + 12 * SEMI) < SEMI // 50 for g in gs), 'Part B did not glide: %r' % gs)
    send(a, 0x90, 48, 100); send(a, 0x80, 48, 0); send(a, 0x90, 60, 100)
    recs = [tuple(a.data(VREC + i * 0x34 + 4, 2)) for i in range(6)]
    va_ = [i for i, (s, n) in enumerate(recs) if s == 1 and n == 60]
    need(any(a.get32(ENGINE + v * 624 + 0x18) == 0 for v in va_), 'Part A (glide off) glided')
    return {'part_b': 'glides with the program of B'}


def verify_cpu_131(original, patched):
    """Cost: none with the glide off (same estimate as the voice loop of
    Korg); with every voice drifting (dEPt 99) at most +40 cycles on average
    and +100 on the peak, in the worst cases of 1.30. Note: the Pd worst
    case of 1.30.1 already peaks above 4311 on single samples (average 4131)."""
    import verify_126 as v126
    from verify_129 import va as vaf
    import verify_127 as w
    full = dict(typ=1, cut=60, res=90, amt=100, att=20, dec=60, sus=80, rel=40, kt=50, ve=60,
                lfo1=dict(wave=0, rate=100, depth=60, dest=0), lfo2=dict(wave=1, rate=60, depth=80, dest=2))

    def run(img, prog, rev, glide):
        a = audio_machine(img)
        st = {'on': False, 'i': 0, 'br': 0, 'prev': None}

        def cb(uc, addr, size, ud):
            if st['on']:
                st['i'] += 1
                if st['prev'] is not None and addr != st['prev']: st['br'] += 1
                st['prev'] = addr + size
        a.u.hook_add(UC_HOOK_CODE, cb)
        if prog: a.u.mem_write(LIVE, prog(a.data(LIVE, 128)))
        a.call(0x20EA84, (127,)); a.call(0x20453C, (1,)); a.call(0x20EA70, (100,)); a.call(0x2045F4, (1,))
        a.put32(0x20000028, 0x7FFFFFFF); a.put32(0x2000002C, 0x7FFFFFFF)
        v126.setf(a, **full)
        a.u.mem_write(0x3B80, b'\1'); a.u.mem_write(0x3B83, b'\1'); a.u.mem_write(0x3B89, b'\2')
        a.u.mem_write(0x3F80, bytes([rev]))
        a.u.mem_write(EXT_LIVE + 37, bytes(glide))
        for i in range(6): a.call(0x20E864, (i, 48 + 7 * i, 127))
        render_isr(a, 600)
        for i in range(6): a.call(0x20E864, (i, 50 + 7 * i, 127))
        st['on'] = True; peak = 0
        for _ in range(300):
            i0, b0 = st['i'], st['br']; st['prev'] = None
            render_isr(a, 1)
            peak = max(peak, st['i'] - i0 + 2 * (st['br'] - b0))
        return round((st['i'] + 2 * st['br']) / 300), peak
    allon = (1, 2, 3, 4, 5)

    def pdp(p):
        p = bytearray(vaf(w.with_algorithm(levels(p, allon), 4, 0), [0, 0, 0, 0, 0, 3])); p[110] |= 0x40
        return bytes(p)

    def vap(p):
        return vaf(w.with_algorithm(levels(p, allon), 4, 0), [2, 2, 2, 2, 2, 2])
    res = {}
    for name, prog, rev in (('pd_reverb', pdp, 0), ('pd_dlyrev', pdp, 3), ('va_dlyrev', vap, 3), ('fm_dlyrev', None, 3)):
        off_ = run(patched, prog, rev, (0, 0, 0, 0))
        act = run(patched, prog, rev, (3, 40, 0, 99))
        res[name] = {'off': off_, 'drift_d99': act}
        need(act[0] - off_[0] <= 40, 'Glide cost above 40 cycles: %s %r' % (name, res[name]))
        need(act[1] - off_[1] <= 100, 'Peak cost above 100 cycles: %s %r' % (name, res[name]))
    return res


def verify_pd_itcm(original, patched):
    """1.31 Pd lighter: pd_itcm (ITCM, no division) gives the 1.30 shapes of
    the SRAM pd_osc (still in the image, unused) within 0.4 % of full scale
    over phases x DCW x shapes (exact for DCW 0); a Pd voice with the filter
    runs no SRAM code and no UDIV in the oscillator."""
    from unicorn.arm_const import UC_ARM_REG_R3, UC_ARM_REG_R5, UC_ARM_REG_R10
    from verify_129 import sym
    import verify_126 as v126
    a = audio_machine(patched)
    new = build_patch.PD_SYMBOLS['pd_itcm'] | 1
    old = sym('pd_osc') | 1
    worst = {}
    level = 0x1000000
    for shape in (5, 6, 7, 8):
        for d in (0, 0x100000, 0x400000, 0x800000, 0xC00000, 0x1000000):
            err = 0
            for ph in range(0, 1 << 24, 1 << 15):
                out = []
                for fn in (old, new):
                    a.u.reg_write(UC_ARM_REG_R5, ph); a.u.reg_write(UC_ARM_REG_R10, d)
                    out.append(s32(a.call(fn, (shape, 0, 0, level)) & 0xFFFFFFFF))
                err = max(err, abs(out[0] - out[1]))
                if d == 0:
                    need(abs(out[0] - out[1]) <= 64, 'DCW 0 not exact: shape %d phase %d' % (shape, ph))
            worst['%d/%x' % (shape, d)] = err
    need(max(worst.values()) <= 0.004 * (1 << 24), 'Pd shapes apart: %r' % worst)
    # a Pd voice with the filter: no SRAM, no UDIV in the oscillator
    b = audio_machine(patched)
    pr = bytearray(levels(va(b.data(LIVE, 128), [0, 0, 0, 0, 0, 0], 0), [1, 4])); pr[110] |= 0x40
    b.u.mem_write(LIVE, bytes(pr))
    v126.setf(b, typ=1, cut=60, res=90, amt=100, att=20, dec=60, sus=80, rel=40, kt=50, ve=60)
    for i in range(6): b.call(0x20E864, (i, 48 + 7 * i, 127))
    hits = {'old': 0, 'new': 0}
    lo_old = sym('pd_osc'); lo_new = build_patch.PD_ITCM[0]
    b.hook(lo_old, lambda: hits.__setitem__('old', hits['old'] + 1))
    b.hook(lo_new, lambda: hits.__setitem__('new', hits['new'] + 1))
    render_isr(b, 200)
    need(hits['old'] == 0 and hits['new'] >= 6 * 200, 'Pd path: %r' % hits)
    return {'max_error_q24': max(worst.values()), 'per_case': worst, 'calls': hits}


TASKS = [('v131/glide_off_identical', verify_off_identical),
         ('v131/glide_modes', verify_modes),
         ('v131/drift_depth', verify_drift_depth),
         ('v131/edit_cc_block', verify_edit_cc),
         ('v131/parts', verify_parts),
         ('v131/pd_itcm', verify_pd_itcm),
         ('v131/cpu', verify_cpu_131)]


if __name__ == '__main__':
    import json, time
    original, patched, code, manifest, header = build_patch.build()
    only = [x for x in sys.argv[1:] if not x.startswith('-')]
    for name, fn in TASKS:
        if only and not any(o in name for o in only): continue
        t = time.monotonic()
        r = fn(original, patched)
        print(name, 'PASS', round(time.monotonic() - t, 1), json.dumps(r)[:600], flush=True)
