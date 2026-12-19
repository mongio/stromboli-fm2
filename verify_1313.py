"""STROMBOLI 1.31.3: Program Change reception switch (global parameter 10,
power-on with FUNC), Program Change equal to the program in use ignored.
Software checks on the ARM fixture of the project (not the instrument)."""
import struct
import sys
from pathlib import Path

BASE = Path(__file__).resolve().parent
sys.path.insert(0, str(BASE / 'baseline'))
sys.path.insert(0, str(BASE))
import reverse_checks as native
from arm_checks import REGS
import verify_122_more as m

GWORD = 0x2001D098          # Korg global word (parameters 1..9 in bits 0..8)
GVALID = 0x20002D9C + 0xA0  # globals read from flash
KEYS = 0x200029FC           # key event of the panel: +0 key 1..16 / 0xFF, +4 REC / PLAY
PROG = 0x20002A08


def need(ok, msg):
    if not ok:
        raise AssertionError(msg)


def global_menu(img, word, presses, finish=2):
    """Run the native global parameter menu (power-on with FUNC) with the
    stored word, press the keys, then REC (finish = 2) or PLAY (1).
    Returns the stored word, the texts shown and the LEDs of the keys."""
    a = native.audio_machine(img)
    a.u.mem_write(GVALID, b'\1')
    a.u.mem_write(GWORD, struct.pack('<H', word))
    events = [k for k in presses] + ['end']
    texts, leds, shown = [], {}, {}
    a.u.mem_write(KEYS, b'\xff\0\0\0\0')

    def wait():
        if events:
            e = events.pop(0)
            if e == 'end':
                shown.update(leds)
                a.u.mem_write(KEYS + 4, bytes([finish]))
            else:
                a.u.mem_write(KEYS, bytes([e]))
        a.return_(0)
    a.hook(0x20015108, wait)
    a.hook(0x200150E8, lambda: (texts.append(a.string(a.u.reg_read(REGS[1]))), a.return_(0)))
    a.hook(0x20015430, lambda: a.return_(0))

    def led():
        bank, idx, on = (a.u.reg_read(r) for r in REGS[:3])
        if bank == 0: leds[idx] = on
        a.return_(0)
    a.hook(0x200150A8, led)
    a.hook(0x20015020, lambda: a.return_(0))
    a.hook(0x20015370, lambda: a.return_(1))
    a.hook(0x20015200, lambda: a.return_(0))
    a.hook(0x200151D8, lambda: a.return_(0))
    a.call(0x20012390, limit=400000)
    return struct.unpack('<H', a.data(GWORD, 2))[0], texts, shown


def verify_global_menu(original, patched):
    res = {}
    # Korg 1.12: key 10 does nothing, the word keeps 9 bits
    w, t, l = global_menu(original, 0x61, [10])
    need(w == 0x61 and not l.get(9), 'Korg 1.12 reacted to key 10: %x %s' % (w, t))
    # default word (no bit 9) = Program Change ON: LED 10 lit
    w, t, l = global_menu(patched, 0x61, [], finish=1)
    need(l.get(9) == 1, 'LED of key 10 not lit with PC ON: %s' % l)
    need(l.get(0) == 1 and l.get(5) == 1 and l.get(6) == 1 and not l.get(1), 'Korg LEDs changed: %s' % l)
    # key 10 -> OFF, REC stores bit 9
    w, t, l = global_menu(patched, 0x61, [10])
    need(w == 0x261, 'Stored word with PC OFF: %x' % w)
    need('PrgCh Off' in t and l.get(9) == 0, 'Readout / LED of PC OFF: %s %s' % (t, l))
    res['off'] = (hex(w), t[-1])
    # key 10 again -> ON, bit 9 cleared
    w, t, l = global_menu(patched, 0x261, [10])
    need(w == 0x61 and 'PrgCh  On' in t and l.get(9) == 1, 'PC ON again: %x %s %s' % (w, t, l))
    res['on'] = (hex(w), t[-1])
    # PLAY = cancel: nothing stored
    w, t, l = global_menu(patched, 0x61, [10], finish=1)
    need(w == 0x61, 'PLAY stored the word: %x' % w)
    # other keys as before (key 7 = MIDI RX ShortMessage), bit 9 kept
    w, t, l = global_menu(patched, 0x261, [7])
    need(w == 0x221, 'Key 7 with PC OFF: %x' % w)
    wo, to, lo = global_menu(original, 0x61, [7])
    need(wo == 0x21 and to[-1] == t[-1], 'Key 7 differs from Korg: %s %s' % (to, t))
    res['key7'] = (hex(w), t[-1])
    # Korg 1.12 reading a word with bit 9: masked, stores 9 bits on REC
    w, t, l = global_menu(original, 0x261, [7])
    need(w == 0x21, 'Korg 1.12 with bit 9: %x' % w)
    return res


def midi(img, word=None, valid=1):
    a = m.midi_machine(img)
    a.u.mem_write(GVALID, bytes([valid]))
    if word is not None:
        a.u.mem_write(GWORD, struct.pack('<H', word))
    loads = []
    a.hook(0x200133A4, lambda: loads.append(a.u.reg_read(REGS[1])))
    return a, loads


def verify_pc(original, patched):
    res = {}
    a, loads = midi(patched, 0x61)
    for pc in (5, 5, 63, 64, 70, 127, 0, 0):
        m.send(a, [0xC0, pc])
    got = a.data(PROG, 1)[0]
    need(loads == [5, 63, 0, 6, 63, 0], 'Loads with PC ON: %s' % loads)
    need(got == 0, 'Program after the sequence: %d' % got)
    res['on_loads'] = loads
    # the live program is the bank slot
    m.send(a, [0xB0, 0, 0, 0xB0, 32, 1, 0xC0, 10])
    bank = a.get32(0x2001D090)
    need(a.data(PROG, 1)[0] == 10 and a.data(0x20004F5C, 128) == a.data(bank + 10 * 128, 128), 'Program 10 not loaded')
    # PC OFF: ignored, notes still play
    a, loads = midi(patched, 0x261)
    m.send(a, [0xC0, 5]); m.send(a, [0xC0, 20])
    need(loads == [] and a.data(PROG, 1)[0] == 0, 'PC OFF loaded: %s' % loads)
    m.send(a, [0x90, 60, 100])
    need(any(a.data(0x20003C6C + i * 16, 1)[0] for i in range(6)), 'Notes broken with PC OFF')
    res['off'] = 'ignored, notes ok'
    # globals never read from flash (fresh unit): default 0x61 = ON
    a, loads = midi(patched, 0x261, valid=0)
    m.send(a, [0xC0, 7])
    need(loads == [7], 'Default globals: %s' % loads)
    # other channel ignored
    a, loads = midi(patched, 0x61)
    m.send(a, [0xC3, 9])
    need(loads == [], 'Other channel accepted')
    return res


TASKS = [('v1313/global_menu', verify_global_menu),
         ('v1313/program_change', verify_pc)]

if __name__ == '__main__':
    from build_patch import build
    o, p, *_ = build()
    failed = 0
    for name, fn in TASKS:
        try:
            print(name, 'PASS', fn(o, p), flush=True)
        except Exception as e:
            failed += 1
            import traceback; traceback.print_exc()
            print(name, 'FAIL', type(e).__name__, e, flush=True)
    raise SystemExit(1 if failed else 0)
