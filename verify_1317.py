"""1.31.7: STROMBOLI SysEx type 4, the Korg pattern of a slot in 16 blocks
of 120 bytes (for MIDI interfaces that lose long SysEx, e.g. Zoom L6max).

Request F0 7D 53 54 01 02 04 slot blk F7 -> answer F0 7D 53 54 01 01 04 slot
blk [120 bytes packed 7-in-8] F7 (148 bytes). The 16 blocks put together are
the 1920 bytes of the Korg pattern dump 0x4C of the same slot (RAM bank).
Out of range slot / block, missing block byte, type 4 data: ignored. The
other STROMBOLI requests and the Korg dumps still work."""
import sys
sys.path.insert(0, 'baseline'); sys.path.insert(0, '.')
import reverse_checks as native
from reverse_checks import audio_machine
from arm_checks import REGS


def need(ok, msg):
    if not ok: raise AssertionError(msg)


def machine(img):
    a = audio_machine(img)
    a.put32(native.ROOT, 0x20020000)
    a.hook(0x20015180, lambda: a.return_(native.SCRATCH)); a.hook(0x200151B0, lambda: a.return_(0))
    out = []
    a.hook(0x20015378, lambda: (out.append(a.u.reg_read(REGS[1])), a.return_(1)))
    a.hook(0x20014F58, lambda: a.return_(4096))
    send = lambda msg: [a.call(0x200146EC, (1, x)) for x in msg]
    def ask(msg):
        out.clear(); send(msg)
        need(out == [], '1.31.9: answer sent from the MIDI receive instead of the poll')
        from verify_129 import native_poll
        native_poll(a)                       # 1.31.9: answers leave from the Korg MIDI poll
        r = bytes(out)
        for ack in (bytes.fromhex('f0423000012f23f7'), bytes.fromhex('f0423000012f24f7')):
            r = r.replace(ack, b'')          # Korg DATA LOAD COMPLETED/ERROR of the dumps sent before
        return r
    a.out = out
    return a, send, ask


def verify_pattern_blocks(original, patched):
    a, send, ask = machine(patched)
    pats = {}
    for slot, seed in ((0, 11), (7, 37), (15, 90)):
        p = native.pattern_fixture(a, seed)
        send(bytes.fromhex('f0423000012f4c') + bytes([slot]) + native.pack7(p) + b'\xf7')
        need(a.data(0x20020000 + slot * 1920, 1920) == p, 'Korg dump slot %d' % slot)
        pats[slot] = p
    sizes = set()
    for slot, p in pats.items():
        got = b''
        for blk in range(16):
            r = ask(bytes([0xF0, 0x7D, 0x53, 0x54, 1, 2, 4, slot, blk, 0xF7]))
            need(r[:9] == bytes([0xF0, 0x7D, 0x53, 0x54, 1, 1, 4, slot, blk]) and r[-1] == 0xF7,
                 'Header slot %d blk %d: %s' % (slot, blk, r[:12].hex()))
            need(all(x < 0x80 for x in r[1:-1]), 'Status byte inside the answer')
            sizes.add(len(r))
            got += native.unpack7(r[9:-1])[:120]
        need(got == p, 'Pattern %d put together differs from the bank' % slot)
    need(sizes == {148}, 'Answer size %s' % sizes)
    # ignored: slot 16, block 16, no block byte, type 4 data
    for msg in ([0xF0, 0x7D, 0x53, 0x54, 1, 2, 4, 16, 0, 0xF7], [0xF0, 0x7D, 0x53, 0x54, 1, 2, 4, 0, 16, 0xF7],
                [0xF0, 0x7D, 0x53, 0x54, 1, 2, 4, 0, 0xF7]):
        r_ = ask(bytes(msg)); need(r_ == b'', 'Not ignored: %s -> %s' % (bytes(msg).hex(), r_.hex()))
    before = a.data(0x20020000, 1920)
    send(bytes([0xF0, 0x7D, 0x53, 0x54, 1, 1, 4, 0, 0]) + native.pack7(bytes(120)) + b'\xf7')
    need(a.data(0x20020000, 1920) == before, 'Type 4 data changed the bank')
    # the Korg pattern dump 0x1C of the same slot = the 16 blocks
    # (Korg 0x20013FA4 fills its dump buffer with 0x200134D0(buffer, slot))
    a.call(0x200134D0, (native.SCRATCH, 7))
    need(a.data(native.SCRATCH, 1920) == pats[7], 'Source of the Korg dump 0x4C differs from the blocks')
    # 1.31.9: the real Korg dump 0x1C of the same slot, from the same poll, equals the blocks
    korg = ask(bytes.fromhex('f0423000012f1c07f7'))
    need(korg[:8] == bytes.fromhex('f0423000012f4c07') and korg[-1] == 0xF7, 'Korg dump: %s' % korg[:10].hex())
    need(native.unpack7(korg[8:-1])[:1920] == pats[7], 'Korg dump 0x4C differs from the blocks')
    # 1.31.9: Korg request and STROMBOLI request back to back (dump pump busy): both answered, in order
    out = a.out; out.clear(); send(bytes.fromhex('f0423000012f1c0ff7')); send(bytes([0xF0, 0x7D, 0x53, 0x54, 1, 2, 4, 15, 2, 0xF7]))
    from verify_129 import native_poll
    for _ in range(4): native_poll(a)
    both = bytes(out)
    i = both.find(bytes([0xF0, 0x7D, 0x53, 0x54, 1, 1, 4, 15, 2]))
    k = both.find(bytes.fromhex('f0423000012f4c0f'))
    need(i >= 0 and k >= 0 and len(both) >= 2204 + 148, 'Back to back: %d %d %d' % (len(both), i, k))
    korg2 = both[k:k + 2204]
    need(korg2[-1] == 0xF7 and native.unpack7(korg2[8:-1])[:1920] == pats[15], 'Korg dump back to back')
    need(native.unpack7(both[i + 9:i + 147])[:120] == pats[15][240:360], 'Block after the Korg dump')
    # the other STROMBOLI requests still answer, a block request right after a Korg program request
    r = ask(bytes([0xF0, 0x7D, 0x53, 0x54, 1, 2, 2, 7, 0xF7]))
    need(r[:8] == bytes([0xF0, 0x7D, 0x53, 0x54, 1, 1, 2, 7]) and r[-1] == 0xF7, 'Type 2 request')
    r = ask(bytes([0xF0, 0x7D, 0x53, 0x54, 1, 2, 4, 15, 3, 0xF7]))
    need(native.unpack7(r[9:-1])[:120] == pats[15][360:480], 'Block after type 2')
    # a SysEx parser left clean: a Korg pattern dump received after the requests
    q = native.pattern_fixture(a, 5)
    send(bytes.fromhex('f0423000012f4c03') + native.pack7(q) + b'\xf7')
    need(a.data(0x20020000 + 3 * 1920, 1920) == q, 'Korg dump after the block requests')
    return {'slots': sorted(pats), 'blocks': 16, 'answer_bytes': 148, 'korg_dump_equal': True, 'ignored': 4}


TASKS = [('v1317/pattern_blocks', verify_pattern_blocks)]

if __name__ == '__main__':
    from build_patch import build
    o, p, *_ = build()
    for n, f in TASKS: print(n, f(o, p))
