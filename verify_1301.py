"""Regressions of the 1.30.1 fixes on the compiled payload (1.31: the Pd
oscillator is the ITCM pd_itcm), using the project's ARM fixture."""
import json
from pathlib import Path

import build_patch
from verify_129 import E, ENGINE, LIVE, audio_panel, edit, isym, levels, mono, sym, va
from unicorn.arm_const import UC_ARM_REG_R3, UC_ARM_REG_R4, UC_ARM_REG_R6


def psym(name):
    # 1.31: the Pd oscillator runs from the ITCM (pd_itcm, src/fm2_131_itcm.S);
    # 1.31.4: rE and the other CZ shapes in px_ext / py_ds_sp
    if name == 'pd_re':
        return build_patch.PD_SYMBOLS['px_ext']
    if name.startswith(('px_', 'py_')):
        return build_patch.PD_SYMBOLS[name]
    return build_patch.PD_SYMBOLS[name.replace('pd_', 'p2_') if name != 'pd_osc' else 'pd_itcm']


def check_shapes(image):
    # 1.31.4: the 8 CZ shapes; the routines each wave goes through
    targets = [{'pd_sa'}, {'pd_sq'}, {'pd_pu'}, {'pd_re'}, {'pd_re', 'py_ds'},
               {'pd_re', 'py_sp'}, {'pd_re', 'px_tri'}, {'pd_re'}]
    names = set().union(*targets)
    for wave, expected in enumerate(targets):
        machine = audio_panel(image)
        prog = bytearray(levels(va(machine.data(LIVE, 128), [0]*5+[wave], alg=0), [1, 4]))
        prog[110] |= 0x40
        machine.u.mem_write(LIVE, bytes(prog))
        machine.call(0x20E864, (0, 48, 100))
        assert machine.get32(ENGINE + 0x234) == min(wave, 7) + 6
        seen = set()
        for name in names:
            machine.hook(psym(name), lambda name=name: seen.add(name))
        samples = mono(machine, 128)
        assert any(samples) and seen == expected, (wave, seen, expected)
    return [sorted(t) for t in targets]


def check_dispatch_guard(image):
    machine = audio_panel(image)
    for name in ('pd_sa', 'pd_sq', 'pd_pu', 'pd_re'):
        machine.hook(psym(name), lambda name=name: machine.stop(name))
    inputs = [0, 4, 5, 6, 7, 8, 9, 10, 255, 0xFFFFFFFF]
    expected = {5: 'pd_sa', 6: 'pd_sq', 7: 'pd_pu'}
    for shape in inputs:
        machine.call(psym('pd_osc'), (shape,))
        assert machine.reason == expected.get(shape, 'pd_re'), (shape, machine.reason)
    return len(inputs)


def check_engine_changes(image):
    machine = audio_panel(image)
    machine.call(0x208198, (0, 1))
    edit(machine, 6, 0x27)
    changes = 0
    for cycle in range(12):
        for value, pd in [(0, False), (127, True)]:
            machine.call(0x20012A2C, (E, value))
            assert machine.call(0x20012F78, (E,)) == (2 if pd else 0)
            mono(machine, 64)  # service audio between the edit and the new note
            machine.call(0x20E7C8, (0,))  # key-off
            for _ in range(40):
                mono(machine, 20)
                machine.call(0x20E8C2)  # voice management between notes
            machine.call(0x20E864, (0, 48 + cycle, 100))
            for _ in range(40):
                mono(machine, 20)
                machine.call(0x20E8C2)
            # 1.31.3: Pd has its own light kernel
            assert (machine.get32(ENGINE) == (build_patch.PD_SYMBOLS['pk_kernel'] | 1)) == pd
            changes += 1
    return changes


def check_feedback(image):
    machine = audio_panel(image)
    buf = 0x20031B00
    state = build_patch.FX_STATE
    machine.hook(isym('fc_mix'), lambda: machine.stop('echo stored'))
    for fb in range(101):
        machine.u.mem_write(state + 6, bytes([fb]))
        for sample in range(-128, 128):
            machine.put32(state + 0x24, 0)
            machine.put32(state + 0x44, 1)
            machine.u.mem_write(buf + 15999, bytes([sample & 255]))
            machine.u.reg_write(UC_ARM_REG_R3, buf)
            machine.u.reg_write(UC_ARM_REG_R4, state)
            machine.u.reg_write(UC_ARM_REG_R6, 0)
            machine.call(isym('fc_tick'))
            assert machine.reason == 'echo stored'
            product = (sample * 256 * 327 * fb) // 32768
            expected = (product + (255 if product < 0 and fb < 100 else 0)) // 256
            got = int.from_bytes(machine.data(buf, 1), 'little', signed=True)
            assert got == expected, (fb, sample, got, expected)
    return 101 * 256


if __name__ == '__main__':
    _, image, _, _, _ = build_patch.build()
    result = {'payload_sha256': build_patch.sha(image), 'OSC1_PD_0_to_7': check_shapes(image),
              'PD_direct_dispatch_cases': check_dispatch_guard(image),
              'FM_PD_live_edits': check_engine_changes(image),
              'DLY_REV_feedback_sample_pairs': check_feedback(image)}
    print(json.dumps(result, indent=2))
